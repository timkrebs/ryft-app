import SwiftUI

struct DirectionSetupInterlude: View {
    let proceed: () -> Void
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        GeometryReader { viewport in
            ScrollView {
                VStack(spacing: 0) {
                    DirectionOnboardingProgress(step: 2).frame(height: DirectionHeight.hitArea)
                    Spacer(minLength: 24)
                    VStack(spacing: 12) {
                        Text("onboarding_setup_title", tableName: "Direction").directionText(.titleLarge)
                            .accessibilityAddTraits(.isHeader)
                        Text("onboarding_setup_lead", tableName: "Direction").directionText(.bodyL)
                            .foregroundStyle(DirectionColor.muted)
                    }
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: size.isAccessibilitySize ? .infinity : 281)
                    .padding(.bottom, size.isAccessibilitySize ? 0 : 80)
                    Spacer(minLength: 24)
                    DirectionPrimaryButton("continue", action: proceed)
                        .accessibilityIdentifier("onboarding.setup.continue")
                }
                .padding(.horizontal, DirectionSpacing.controlPadding)
                .frame(minHeight: viewport.size.height)
            }
        }
        .padding(.top, -DirectionCoverMetrics.headerLift)
        .foregroundStyle(DirectionColor.carbon)
        .background { DirectionPageBackground() }
    }
}

struct DirectionReadingData: View {
    let offline: Bool
    @Environment(\.locale) private var locale
    var loadingMotion = DirectionLoadingMotion()
    // Onboarding runs before DirectionAppShell supplies its power policy.
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled

    var body: some View {
        GeometryReader { viewport in
            ScrollView {
                VStack(spacing: 0) {
                    DirectionOnboardingProgress(step: 5).frame(height: DirectionHeight.hitArea)
                    Spacer(minLength: 24)
                    indicator.padding(.bottom, 24)
                    Text("onboarding_reading_title", tableName: "Direction").directionText(.titleSection)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("onboarding.reading.title")
                    Text("onboarding_reading_lead", tableName: "Direction").directionText(.bodyL)
                        .foregroundStyle(DirectionColor.muted)
                        .padding(.top, 10)
                    if offline {
                        DirectionOfflineLine(label: DirectionUnwiredNotice.localized("live_offline", locale: locale))
                            .padding(.top, 16)
                    }
                    Spacer(minLength: 24)
                }
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
                .padding(.bottom, 140)
                .frame(maxWidth: .infinity, minHeight: viewport.size.height)
            }
        }
        .padding(.top, -DirectionCoverMetrics.headerLift)
        .foregroundStyle(DirectionColor.carbon)
        .background { DirectionPageBackground() }
    }

    private var indicator: some View {
        let arc = Circle().inset(by: 2.5)
        let reduceMotion = loadingMotion.paused || lowPower
        return TimelineView(.animation(paused: reduceMotion)) { tick in
            let turn = reduceMotion ? 0 : tick.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1)
            arc.stroke(DirectionColor.hairline, lineWidth: 5)
                .overlay {
                    arc.trim(from: 0, to: 0.3)
                        .stroke(DirectionColor.carbon, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                        .rotationEffect(.degrees(turn * 360 - 90))
                }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
            lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
        .frame(width: 48, height: 48)
        .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview("Setup") {
    DirectionSetupInterlude {}.directionPresented()
}

#Preview("Reading") {
    DirectionReadingData(offline: false).directionPresented()
}
#endif
