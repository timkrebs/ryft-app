import Observation
import UIKit

/// The phone's today and the last day Fitness and Sleep can select.
@MainActor
@Observable
final class PickerDayBoundary {
    private(set) var phoneCalendar: Calendar
    private(set) var today: Date
    private(set) var lastSelectableDay: Date
    var hasAccountTimeZone: Bool { accountTimeZone.flatMap(TimeZone.init(identifier:)) != nil }
    /// Restarts a visible wait when its midnight might have moved.
    private(set) var scheduleRevision = 0

    private weak var state: AppState?
    private let clock: AppClock
    private let currentPhoneCalendar: () -> Calendar
    private var accountTimeZone: String?
    @ObservationIgnored private var timeZoneWatch: ObservationWatch?
    @ObservationIgnored private var timeObservers: [NSObjectProtocol] = []

    init(state: AppState, phoneCalendar: @escaping () -> Calendar = { .current }) {
        self.state = state
        let clock = state.env.clock
        self.clock = clock
        currentPhoneCalendar = phoneCalendar
        let phone = phoneCalendar()
        let now = state.env.daySelectionNow(in: phone)
        self.phoneCalendar = phone
        let zone = state.user?.tz
        accountTimeZone = zone
        let today = phone.startOfDay(for: now)
        self.today = today
        lastSelectableDay = state.env.isDemo ? today
            : AccountClock.lastSelectableDay(at: now, accountTimeZone: zone, phoneCalendar: phone)

        timeZoneWatch = ObservationWatch(read: { [weak state] in _ = state?.user?.tz }, changed: { [weak self] in
            self?.refresh()
        })
        timeObservers = [UIApplication.significantTimeChangeNotification, .NSSystemTimeZoneDidChange].map { name in
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.refresh()
                    self.scheduleRevision += 1
                }
            }
        }
    }

    deinit {
        for observer in timeObservers { NotificationCenter.default.removeObserver(observer) }
    }

    /// Catch up before selecting a day, including when a deep link opens a tab that wasn't visible at midnight.
    func refresh() {
        refresh(phone: currentPhoneCalendar())
    }

    private func refresh(phone: Calendar, liveNow: Date? = nil) {
        let now = state?.env.daySelectionNow(in: phone, liveNow: liveNow) ?? liveNow ?? clock.now()
        let zone = state?.user?.tz
        if zone != accountTimeZone {
            accountTimeZone = zone
            scheduleRevision += 1
        }
        let phoneToday = phone.startOfDay(for: now)
        let lastDay = state?.env.isDemo == true ? phoneToday
            : AccountClock.lastSelectableDay(at: now, accountTimeZone: zone, phoneCalendar: phone)
        if phoneCalendar != phone { phoneCalendar = phone }
        if today != phoneToday { today = phoneToday }
        if lastSelectableDay != lastDay { lastSelectableDay = lastDay }
    }

    /// While a picker is visible, wake at the first midnight in either calendar.
    func followWhileVisible() async {
        while !Task.isCancelled {
            let now = clock.now()
            let phone = currentPhoneCalendar()
            refresh(phone: phone, liveNow: now)
            var account = Calendar(identifier: .gregorian)
            account.timeZone = AccountClock(accountTimeZone: accountTimeZone, phone: phone.timeZone).timeZone
            guard let phoneMidnight = phone.dateInterval(of: .day, for: now)?.end,
                  let accountMidnight = account.dateInterval(of: .day, for: now)?.end else { return }
            let wait = min(phoneMidnight, accountMidnight).timeIntervalSince(now)
            guard wait > 0 else { return }
            do { try await clock.sleep(for: .seconds(wait)) }
            catch { return }
            // A wake without progress must not spin. A time change restarts the task.
            guard clock.now() > now else { return }
        }
    }
}
