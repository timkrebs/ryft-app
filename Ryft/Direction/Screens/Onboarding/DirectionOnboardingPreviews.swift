// The onboarding's pages in previews, each with its real Back destinations. Debug only: the Debug root builds them.
#if DEBUG
import SwiftUI
@MainActor
private func directionOnboardingPreview(_ route: DirectionOnboardingRoute) -> some View {
    DirectionRoot(arguments: ["RYFT", "-DirectionStart", "onboarding"], onboardingPath: route.initialPath)
        .preferredColorScheme(DirectionTheme.colorScheme)
}

#Preview("Onboarding · Welcome") {
    directionOnboardingPreview(.welcome)
}

#Preview("Onboarding · Account") {
    directionOnboardingPreview(.account)
}

#Preview("Onboarding · Consent") {
    directionOnboardingPreview(.consent)
}

#Preview("Onboarding · Goal") {
    directionOnboardingPreview(.goal)
}

#Preview("Onboarding · About you") {
    directionOnboardingPreview(.aboutYou)
}

#Preview("Onboarding · Wear") {
    directionOnboardingPreview(.wear)
}

#Preview("Onboarding · Direct") {
    directionOnboardingPreview(.direct)
}

#Preview("Onboarding · No device") {
    directionOnboardingPreview(.noDevice)
}

#Preview("Onboarding · Apple health") {
    directionOnboardingPreview(.appleHealth)
}

#Preview("Onboarding · Connected") {
    directionOnboardingPreview(.connected)
}

@MainActor
private func directionConnectedPreview(complete: Bool) -> some View {
    let counts = DirectionPackageRFixtures.importCounts
    let rows = DirectionConnectedCounts.rows(sleepNights: counts.sleepNights, workouts: counts.workouts,
                                             heartRateDays: counts.heartRateDays, complete: complete)
    return DirectionOnboardingFrame(route: .connected, back: {}) {
        DirectionConnectedCounts(rows: rows, complete: complete)
    } actions: {
        DirectionPrimaryButton("continue") {}
    }
    .directionPresented()
}

#Preview("Onboarding · Connected, still importing") {
    directionConnectedPreview(complete: false)
}

#Preview("Onboarding · Connected, import complete") {
    directionConnectedPreview(complete: true)
}

#Preview("Onboarding · Notifications") {
    directionOnboardingPreview(.notifications)
}

#Preview("Onboarding · All set") {
    directionOnboardingPreview(.allSet)
}

#Preview("Onboarding · GPS before All set") {
    directionOnboardingPreview(.allSet)
        .environment(\.directionOnboardingRecordingAvailable, true)
}
#endif
