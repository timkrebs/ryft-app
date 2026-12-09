import UIKit
import UserNotifications

/// What the delegate hands notification events to, once `RyftApp` has built them.
@MainActor
struct PushHandlers {
    let registrar: PushRegistrar
    let router: DeepLinkRouter
    let coordinator: SyncCoordinator
    /// The read record: saved before a silent push's completion handler lets iOS suspend the app.
    let reads: ReadScheduler
    var analytics: Analytics?
    /// The read-model writes submitted so far are readable (`Repository.settledBeforeCompletion`, at most 2 s): awaited
    /// before that completion too.
    var settled: @MainActor () async -> Void = {}
    /// Who is signed in, and whether Demo data is shown: a local notification for another account (or arriving in Demo data,
    /// the wake notification excepted) isn't presented and opens Today only (`PushPresentation`).
    var current: @MainActor () -> (account: String?, demo: Bool) = { (nil, false) }
}

/// UIKit's half of push: APNs token callbacks, the silent refresh, and taps
/// (also the one that launched the app). Events that arrive before `handlers`
/// is set (a cold launch from a notification) wait for it.
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    var handlers: PushHandlers? {
        didSet { flush() }
    }

    private var waiting: [(PushHandlers) async -> Void] = []

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        // Before launch finishes, or the tap that launched the app is lost.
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
        guard case .refresh(let day) = PushMessage(userInfo: userInfo) else {
            completionHandler(.noData)
            return
        }
        perform { handlers in
            completionHandler(await Self.refresh(day: day, handlers: handlers))
        }
    }

    /// A silent push's work: the coordinator's run within `silentPushBudget`, then the read record's
    /// pending save, since iOS may suspend the app as soon as the completion handler is called.
    @MainActor
    static func refresh(day: String, handlers: PushHandlers) async -> UIBackgroundFetchResult {
        let coordinator = handlers.coordinator
        let deadline = Task {
            try? await Task.sleep(for: silentPushBudget)
            await coordinator.cancel()
        }
        // Only the day the platform scored: it may end a wait for that day. Refreshing
        // always takes today along (`AppState.refreshDays`).
        let outcome = await coordinator.run(.silentPush(days: [day]))
        deadline.cancel()
        await handlers.settled()
        handlers.reads.savePendingNow()
        return outcome.error == nil && !outcome.cancelled ? .newData : .failed
    }

    // MARK: UNUserNotificationCenterDelegate

    /// In the foreground: a banner too, since the score is the news; as `PushPresentation` says per category.
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        let request = notification.request
        let category = request.content.categoryIdentifier
        let isLocal = !(request.trigger is UNPushNotificationTrigger)
        let account = PushPresentation.account(in: request.content.userInfo)
        perform { handlers in
            let now = handlers.current()
            let matches = PushPresentation.accountMatches(category: category, isLocal: isLocal, account: account,
                                                          currentAccount: now.account, isDemo: now.demo)
            completionHandler(PushPresentation.options(category: category, isLocal: isLocal, accountMatches: matches))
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
        perform { handlers in
            let now = handlers.current()
            let matches = PushPresentation.accountMatches(category: content.categoryIdentifier, isLocal: isLocal,
                                                          account: account, currentAccount: now.account, isDemo: now.demo)
            Self.trackNotificationOpen(actionIdentifier: actionIdentifier, categoryIdentifier: content.categoryIdentifier,
                                       account: account, currentAccount: now.account, isDemo: now.demo,
                                       analytics: handlers.analytics)
            switch PushPresentation.route(message: message, category: content.categoryIdentifier, accountMatches: matches) {
            case .todayThenSync:
                // No URL: Today, and a sync.
                await handlers.router.open(.day(.now))
                completionHandler()
                await handlers.coordinator.run(.userInitiated)
            case .open(let url):
                await handlers.router.open(url)
                completionHandler()
            case .today:
                await handlers.router.open(.today)
                completionHandler()
            }
        }
    }

    /// Local requests carry their owner. Remote alerts need the same proof even when routing allows an unbound alert.
    @MainActor
    static func trackNotificationOpen(actionIdentifier: String, categoryIdentifier: String,
                                      account: String?, currentAccount: String?, isDemo: Bool, analytics: Analytics?) {
        guard actionIdentifier == UNNotificationDefaultActionIdentifier, !isDemo,
              PushPresentation.boundToCurrentAccount(account, currentAccount: currentAccount),
              let group = AnalyticsNotificationGroup(categoryIdentifier: categoryIdentifier) else { return }
        analytics?.track(.notificationOpened(group))
    }

    // MARK: queue

    private func perform(_ work: @escaping (PushHandlers) async -> Void) {
        if let handlers {
            Task { await work(handlers) }
        } else {
            waiting.append(work)
        }
    }

    private func flush() {
        guard let handlers else { return }
        let queued = waiting
        waiting = []
        for work in queued { Task { await work(handlers) } }
    }
}
