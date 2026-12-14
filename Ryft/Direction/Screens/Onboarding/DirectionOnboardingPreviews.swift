// The onboarding's pages in previews, each with its real Back destinations. Debug only: the Debug root builds them.
import SwiftUI

#if DEBUG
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

#Preview("Onboarding · Notifications") {
    directionOnboardingPreview(.notifications)
}

#Preview("Onboarding · All set") {
    directionOnboardingPreview(.allSet)
}
#endif
