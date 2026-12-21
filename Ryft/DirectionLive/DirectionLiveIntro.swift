import Foundation

/// Both entry points read only the current account's cached day. A check-in never fills the measured Recovery ring.
@MainActor
enum DirectionLiveIntro {
    static func values(state: AppState, screens: ScreenModels, locale: Locale) -> DirectionIntroValues {
        let boundary = state.pickerDayBoundary
        let measurements = DirectionLiveMeasurements(state: state, day: boundary.today, calendar: boundary.phoneCalendar, locale: locale)
        let showsReadiness = !DirectionLiveInputs.hasDataSource(state: state, screens: screens)
        guard measurements.canRead else { return DirectionIntroValues(showsReadiness: showsReadiness) }
        let noDevice = DirectionLiveNoDevice(state: state, checkIn: screens.recoveryCheckin, planner: screens.bedtime, locale: locale)
        let key = measurements.key
        let estimate = showsReadiness && screens.recoveryCheckin.ringDay == key ? noDevice.estimate(for: key)?.recoveryScore : nil
        let score = state.repository.latestScore(key).flatMap { $0.day == key ? $0 : nil }
        // Use the same day and withholding rules as Today, without supplying a check-in estimate.
        let today = DirectionLiveMeasurements.todayTiles(screens.today.content, todayKey: key)
        return DirectionIntroValues(showsReadiness: showsReadiness, readiness: estimate, recovery: today.recovery,
                                    sleep: score?.sleepPerformance, sleepEstimated: score?.sleepEstimated == true, strain: score?.strain,
                                    usesDefaultSleepBase: (state.user?.sleepBaseSource ?? .default) == .default)
    }
}
