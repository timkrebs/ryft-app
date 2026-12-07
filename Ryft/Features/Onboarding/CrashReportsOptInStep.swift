import SwiftUI

struct CrashReportsOptInStepView: View {
    var progress: FirstRunProgress?
    var back: (() -> Void)?
    var answer: (CrashReporting.OptIn) -> Void = { _ in }
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let inline = typeSize.isAccessibilitySize
        OnboardingScreen(title: CrashReportsPromptCopy.title, lead: CrashReportsPromptCopy.detail,
                         showsLockup: true, progress: progress, back: back) {
            Text("Change this any time in Profile → Privacy.")
                .font(.ryft(.caption))
                .foregroundStyle(Theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
            if inline {
                CrashReportsChoices(answer: answer)
                    .padding(.top, OnboardingSpec.primaryGap)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !inline {
                PinnedActionBar { CrashReportsChoices(answer: answer) }
            }
        }
    }
}

struct CrashReportsConsentCard: View {
    var selection: CrashReporting.OptIn?
    var answer: (CrashReporting.OptIn) -> Void

    var body: some View {
        GroupedCard {
            VStack(alignment: .leading, spacing: OnboardingSpec.actionGap) {
                CrashReportsPromptCopy.title
                    .font(.ryft(.headline))
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                CrashReportsPromptCopy.detail
                    .font(.ryft(.body))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                CrashReportsChoices(selection: selection, answer: answer)
            }
            .padding(ConsentSpec.cardPadding)
        }
    }
}

private enum CrashReportsPromptCopy {
    static var title: Text {
        Text("Send crash reports?", comment: "Heading for the crash reporting opt-in question.")
    }

    static var detail: Text {
        Text("""
             If RYFT crashes or hits an error, it sends a report to Sentry in the EU with where in the code it failed, \
             the screens and requests just before it (without their contents), the app and iOS version and the device model, \
             but nothing about your health, your location or who you are.
             """, comment: "Crash reporting opt-in explanation of what RYFT sends to Sentry.")
    }
}

private struct CrashReportsChoices: View {
    var selection: CrashReporting.OptIn?
    var answer: (CrashReporting.OptIn) -> Void

    var body: some View {
        VStack(spacing: PinnedBarSpec.spacing) {
            pill(Text("Send crash reports", comment: "Accept the crash reporting opt-in."), .optedIn)
                .accessibilityIdentifier("crashReports.share")
            pill(Text("Don't send", comment: "Decline the crash reporting opt-in."), .optedOut)
                .accessibilityIdentifier("crashReports.decline")
        }
    }

    private func pill(_ title: Text, _ choice: CrashReporting.OptIn) -> some View {
        let selected = selection == choice
        return PillButton(title, style: .secondary) { answer(choice) }
            .overlay {
                if selected {
                    Capsule().strokeBorder(Theme.textPrimary, lineWidth: 3)
                        .allowsHitTesting(false)
                }
            }
            .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

#Preview("Crash reports step · dark") {
    CrashReportsOptInStepView(progress: FirstRunProgress(step: 5, count: 7))
        .preferredColorScheme(.dark)
}

#Preview("Crash reports step · AX3 · dark") {
    CrashReportsOptInStepView(progress: FirstRunProgress(step: 5, count: 7))
        .dynamicTypeSize(.accessibility3)
        .preferredColorScheme(.dark)
}

#Preview("Crash reports consent card · unanswered · dark") {
    DarkPreview { CrashReportsConsentCard(selection: nil, answer: { _ in }) }
}

#Preview("Crash reports consent card · answered · dark") {
    DarkPreview { CrashReportsConsentCard(selection: .optedOut, answer: { _ in }) }
}
