import UIKit
import UserNotifications

/// What the delegate hands notification events to, once `RyftApp` has built them.
@MainActor
struct PushHandlers {
    let registrar: PushRegistrar
    let router: DeepLinkRouter
    let coordinator: SyncCoordinator
    let binding: @MainActor () -> AccountBinding
    var restoring: @MainActor () -> Bool = { false }
    var awaitRestore: @MainActor () async -> Void = {}
    /// The read record: saved before a silent push's completion handler lets iOS suspend the app.
    let savePendingNow: @MainActor () -> Void
    var analytics: Analytics?
    /// The read-model writes submitted so far are readable (`Repository.settledBeforeCompletion`, at most 2 s): awaited
    /// before that completion too.
    var settled: @MainActor () async -> Void = {}
    /// Who is signed in, and whether Demo data is shown, read when a notification is handled (after a cold launch too):
    /// another account's alert isn't presented and opens Today only, and another account's silent refresh does nothing
    /// (`PushPresentation`).
    var localAccount: @MainActor () -> String? = { nil }
    var current: @MainActor () -> (account: String?, demo: Bool) = { (nil, false) }
}

/// Races one push callback's work against its deadline, including time spent waiting for launch and auth.
@MainActor
private final class PushReceipt<Result> {
    private let clock: AppClock
    private let deadline: Duration
    private var completion: ((Result) -> Void)?
    private var expiredResult: () -> Result
    private var timer: Task<Void, Never>?
    private var work: Task<Void, Never>?

    init(clock: AppClock, deadline: Duration, onExpiry: @escaping () -> Result, completion: @escaping (Result) -> Void) {
        self.clock = clock
        self.deadline = deadline
        expiredResult = onExpiry
        self.completion = completion
        timer = Task {
            do { try await clock.sleep(untilUptime: deadline) } catch { return }
            expire()
        }
    }

    private func expire() {
        guard completion != nil else { return }
        work?.cancel()
        complete(expiredResult())
    }

    /// Check the absolute deadline even if work and the timer became runnable in the same main-actor turn.
    private var hasTime: Bool {
        if clock.uptime() >= deadline { expire() }
        return completion != nil
    }

    func start(_ operation: @escaping @MainActor () async -> Void) {
        guard hasTime else { return }
        work = Task {
            if hasTime { await operation() }
        }
    }

    func finish(_ result: Result) {
        if hasTime { complete(result) }
    }

    private func complete(_ result: Result) {
        guard let completion else { return }
        self.completion = nil
        timer?.cancel()
        timer = nil
        work = nil
        completion(result)
    }
}

private extension PushReceipt where Result == UIBackgroundFetchResult {
    func refresh(day: String, account: String?, handlers: PushHandlers) {
        start { [self] in
            if account != nil, handlers.restoring() { await handlers.awaitRestore() }
            guard hasTime else { return }
            let current = handlers.current()
            guard PushPresentation.refreshAllowed(account: account, currentAccount: current.account, isDemo: current.demo) else {
                finish(.noData)
                return
            }
            let binding = handlers.binding()
            expiredResult = {
                if binding == handlers.binding() { handlers.savePendingNow() }
                return .failed
            }
            let outcome = await handlers.coordinator.run(.silentPush(days: [day], binding: binding), pushBudget: deadline - clock.uptime())
            guard hasTime else { return }
            guard binding == handlers.binding() else {
                finish(.noData)
                return
            }
            await handlers.settled()
            guard hasTime else { return }
            guard binding == handlers.binding() else {
                finish(.noData)
                return
            }
            handlers.savePendingNow()
            expiredResult = { .failed }
            finish(outcome.error == nil && !outcome.cancelled ? .newData : .failed)
        }
    }
}

/// UIKit's half of push: APNs token callbacks, the silent refresh, and taps
/// (also the one that launched the app). Events that arrive before `handlers`
/// is set (a cold launch from a notification) wait for it.
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    private static var launchHandlers: PushHandlers?
    private static weak var launchedDelegate: AppDelegate?
    var clock: AppClock = SystemClock()

    static func installAtLaunch(_ handlers: PushHandlers) {
        if let launchedDelegate {
            launchedDelegate.handlers = handlers
        } else {
            launchHandlers = handlers
        }
    }

    var handlers: PushHandlers? {
        didSet { flush() }
    }

    private var waiting: [(PushHandlers) -> Void] = []

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        // Before launch finishes, or the tap that launched the app is lost.
        Self.launchedDelegate = self
        if let launchHandlers = Self.launchHandlers {
            handlers = launchHandlers
            Self.launchHandlers = nil
        }
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    /// The home-screen quick actions arrive at the scene (`QuickActionSceneDelegate`).
    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        if connectingSceneSession.role == .windowApplication {
            configuration.delegateClass = QuickActionSceneDelegate.self
        }
        return configuration
    }

    // MARK: APNs

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        perform { await $0.registrar.didRegister(deviceToken: deviceToken) }
    }

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        perform { $0.registrar.didFailToRegister(error) }
    }

    /// iOS gives a silent push about 30 s; the refresh is cut off before that.
    static let silentPushBudget: Duration = .seconds(25)

    /// The silent push (`content-available`): refresh the day it names and Today,
    /// within the background budget. The completion handler is always called.
    func application(_ application: UIApplication, didReceiveRemoteNotification userInfo: [AnyHashable: Any],
                     fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void) {
        let deadline = clock.uptime() + Self.silentPushBudget
        guard case .refresh(let day) = PushMessage(userInfo: userInfo) else {
            completionHandler(.noData)
            return
        }
        let account = PushRecipient.account(in: userInfo)
        let receipt = PushReceipt(clock: clock, deadline: deadline, onExpiry: { .failed }, completion: completionHandler)
        whenInstalled { [weak receipt] handlers in receipt?.refresh(day: day, account: account, handlers: handlers) }
    }

    // MARK: UNUserNotificationCenterDelegate

    static let notificationRestoreBudget: Duration = .seconds(3)

    private func withNotificationHandlers(account: String?, _ handle: @escaping @MainActor (PushHandlers?) async -> Void) {
        guard account != nil else {
            perform { await handle($0) }
            return
        }
        let deadline = clock.uptime() + Self.notificationRestoreBudget
        let receipt = PushReceipt<PushHandlers?>(clock: clock, deadline: deadline, onExpiry: { self.handlers }) { handlers in
            Task { await handle(handlers) }
        }
        whenInstalled { [weak receipt] handlers in
            guard let receipt else { return }
            receipt.start {
                if handlers.restoring() { await handlers.awaitRestore() }
                receipt.finish(handlers)
            }
        }
    }

    /// In the foreground: a banner too, since the score is the news; as `PushPresentation` says per category.
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        let request = notification.request
        let category = PushRecipient.appCategory(request.content.categoryIdentifier)
        let isLocal = !(request.trigger is UNPushNotificationTrigger)
        let account = PushPresentation.account(in: request.content.userInfo)
        willPresent(category: category, isLocal: isLocal, account: account, completion: completionHandler)
    }

    func willPresent(category: String, isLocal: Bool, account: String?, completion: @escaping (UNNotificationPresentationOptions) -> Void) {
        withNotificationHandlers(account: account) { handlers in
            guard let handlers else {
                completion([])
                return
            }
            let now = handlers.current()
            let recipient = isLocal ? handlers.localAccount() : now.account
            let matches = PushPresentation.accountMatches(category: category, isLocal: isLocal, account: account,
                                                          currentAccount: recipient, isDemo: now.demo)
            let options = PushPresentation.options(category: category, isLocal: isLocal, accountMatches: matches)
            completion(handlers.registrar.allowsCategory(category) ? options : [])
        }
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let request = response.notification.request
        let content = request.content
        let actionIdentifier = response.actionIdentifier
        let message = PushMessage(userInfo: content.userInfo)
        let isLocal = !(request.trigger is UNPushNotificationTrigger)
        let account = PushPresentation.account(in: content.userInfo)
        didReceive(message: message, action: actionIdentifier, category: PushRecipient.appCategory(content.categoryIdentifier), isLocal: isLocal,
                   account: account, completion: completionHandler)
    }

    func didReceive(message: PushMessage?, action: String, category: String, isLocal: Bool, account: String?, completion: @escaping () -> Void) {
        withNotificationHandlers(account: account) { handlers in
            guard let handlers else {
                completion()
                return
            }
            let now = handlers.current()
            let recipient = isLocal ? handlers.localAccount() : now.account
            let matches = PushPresentation.accountMatches(category: category, isLocal: isLocal,
                                                          account: account, currentAccount: recipient, isDemo: now.demo)
            guard handlers.registrar.allowsCategory(category) else {
                await handlers.router.open(.closedFeature)
                completion()
                return
            }
            Self.trackNotificationOpen(actionIdentifier: action, categoryIdentifier: category,
                                       account: account, currentAccount: recipient, isDemo: now.demo,
                                       isLocal: isLocal, analytics: handlers.analytics)
            switch PushPresentation.route(message: message, category: category, accountMatches: matches) {
            case .todayThenSync:
                // No URL: Today, and a sync.
                await handlers.router.open(.day(.now))
                completion()
                guard handlers.current().account == now.account, !handlers.current().demo else { return }
                await handlers.coordinator.run(.userInitiated)
            case .open(let url):
                await handlers.router.open(url)
                completion()
            case .today:
                await handlers.router.open(.today)
                completion()
            }
        }
    }

    /// Local requests carry their owner. Remote alerts need the same proof even when routing allows an unbound alert.
    @MainActor
    static func trackNotificationOpen(actionIdentifier: String, categoryIdentifier: String,
                                      account: String?, currentAccount: String?, isDemo: Bool, isLocal: Bool = true,
                                      analytics: Analytics?) {
        guard actionIdentifier == UNNotificationDefaultActionIdentifier, !isDemo,
              PushPresentation.boundToCurrentAccount(account, currentAccount: currentAccount, isLocal: isLocal),
              let group = AnalyticsNotificationGroup(categoryIdentifier: categoryIdentifier) else { return }
        analytics?.track(.notificationOpened(group))
    }

    // MARK: queue

    private func perform(_ work: @escaping (PushHandlers) async -> Void) {
        whenInstalled { handlers in Task { await work(handlers) } }
    }

    private func whenInstalled(_ work: @escaping (PushHandlers) -> Void) {
        if let handlers {
            work(handlers)
        } else {
            waiting.append(work)
        }
    }

    private func flush() {
        guard let handlers else { return }
        let queued = waiting
        waiting = []
        for work in queued { work(handlers) }
    }
}
