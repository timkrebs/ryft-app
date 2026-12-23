import SwiftUI

struct DirectionAnalyticsGate: View {
    let header: DirectionGateHeader
    let title: Text
    let lead: Text
    let points: [DirectionGatePoint]
    let privacyNote: Text
    let policy: Text
    let share: Text
    let decline: Text
    let openPolicy: () -> Void
    let answer: (Bool) -> Void

    var body: some View {
        DirectionGatePage(title: title, lead: lead, header: header) {
            DirectionGatePoints(points: points)
            DirectionGateNote(text: privacyNote, style: .caption)
            DirectionGateLink(title: policy, action: openPolicy).accessibilityIdentifier("analytics.policy")
            DirectionGateButton(title: share, style: .secondary) { answer(true) }
                .accessibilityIdentifier("analytics.share")
            DirectionGateButton(title: decline, style: .secondary) { answer(false) }
                .accessibilityIdentifier("analytics.decline")
        }
    }
}

struct DirectionCrashReportsChoices: View {
    let title: Text
    let detail: Text
    let share: Text
    let decline: Text
    var selection: Bool?
    var disabled = false
    let answer: (Bool) -> Void

    var body: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                title.directionText(.cardTitle).accessibilityAddTraits(.isHeader)
                DirectionGateNote(text: detail)
                buttons
            }
            .padding(DirectionSpacing.cardPadding)
        }
        .disabled(disabled)
    }

    var buttons: some View {
        VStack(spacing: DirectionSpacing.cardGap) {
            DirectionGateButton(title: share, style: .secondary) { answer(true) }
                .accessibilityAddTraits(selection == true ? .isSelected : [])
                .accessibilityIdentifier("crashReports.share")
            DirectionGateButton(title: decline, style: .secondary) { answer(false) }
                .accessibilityAddTraits(selection == false ? .isSelected : [])
                .accessibilityIdentifier("crashReports.decline")
        }
    }
}

/// The crash-reports question of the first run, in the setup chapter's chrome (S16 `377:5044`, S17 `377:5071`): the question,
/// what a report holds, where to change the answer, and the two answers. Only the drawing differs from the older centred
/// page: the words are `choices`' and `privacyNote`, each answer calls `choices.answer` once, and nothing is chosen until a tap.
struct DirectionCrashReportsGate: View {
    let header: DirectionGateHeader
    let choices: DirectionCrashReportsChoices
    let privacyNote: Text

    var body: some View {
        let metrics = DirectionWearMetrics.self
        DirectionStagePage(indicator: header.isSheet ? nil : (count: metrics.steps, current: metrics.connectionStep),
                           eyebrow: Text("diagnostics", tableName: "Direction"), title: choices.title,
                           titleID: "direction.gate.heading", backID: "firstRun.back", backDisabled: header.backDisabled,
                           back: header.back) {
            VStack(alignment: .leading, spacing: metrics.crashParagraphGap) {
                paragraph(choices.detail).accessibilityIdentifier("crashReports.detail")
                paragraph(privacyNote).accessibilityIdentifier("crashReports.privacyNote")
            }
            .padding(.top, metrics.crashBodyTop)
            .padding(.horizontal, DirectionSpacing.titlePadding)
        } actions: {
            DirectionStageActions(
                primary: DirectionStageAction(choices.share, identifier: "crashReports.share") { choices.answer(true) },
                quiet: DirectionStageAction(choices.decline, identifier: "crashReports.decline") { choices.answer(false) })
        }
    }

    private func paragraph(_ text: Text) -> some View {
        text.directionText(.bodyL, lineHeight: DirectionWeekMetrics.leadLine)
            .foregroundStyle(DirectionColor.muted)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct DirectionHealthGate: View {
    let header: DirectionGateHeader
    let busy: Bool
    let connect: () -> Void
    let notNow: () -> Void

    var body: some View {
        DirectionOnboardingFrame(route: .appleHealth, back: header.back, backDisabled: busy,
                                 showsProgress: !header.isSheet, headingID: "direction.gate.heading") {
            DirectionOnboardingHealth()
        } actions: {
            VStack(spacing: DirectionOnboardingMetrics.smallGap) {
                DirectionGateButton(title: Text("continue", tableName: "Direction"), busy: busy, action: connect)
                    .accessibilityIdentifier("health.continue")
                DirectionQuietButton("not_now", action: notNow)
                    .disabled(busy)
                    .accessibilityIdentifier("health.notNow")
            }
        }
    }
}

struct DirectionNotificationsGate<Example: View>: View {
    let header: DirectionGateHeader
    let title: Text
    let note: Text
    let continueTitle: Text
    let notNowTitle: Text
    let permissionHint: Text
    let busy: Bool
    let allow: () -> Void
    let notNow: () -> Void
    @ViewBuilder let example: () -> Example

    var body: some View {
        DirectionOnboardingFrame(route: .notifications, back: header.back, backDisabled: busy, headingID: "direction.gate.heading") {
            example()
                .padding(.horizontal, DirectionSpacing.controlPadding)
                .accessibilityIdentifier("notifications.example")
        } actions: {
            actions
        }
    }

    var card: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                Label { title.directionText(.cardTitle) } icon: { DirectionIconView(.bell) }
                    .accessibilityAddTraits(.isHeader)
                details
                actions
            }
            .padding(DirectionSpacing.cardPadding)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("push.prePrompt")
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
            example().accessibilityIdentifier("notifications.example")
            DirectionGateNote(text: note, style: .caption)
        }
    }

    private var actions: some View {
        VStack(spacing: DirectionOnboardingMetrics.smallGap) {
            DirectionGateButton(title: continueTitle, busy: busy, action: allow)
                .accessibilityHint(permissionHint)
                .accessibilityIdentifier(header.isSheet ? "push.continue" : "notifications.continue")
            DirectionGateButton(title: notNowTitle, style: .quiet, action: notNow)
                .disabled(busy)
                .accessibilityIdentifier(header.isSheet ? "push.notNow" : "notifications.notNow")
        }
    }
}

struct DirectionAccountHintGate: View {
    let title: Text
    let lead: Text
    let useOtherTitle: Text
    let keepTitle: Text
    let support: Text
    let busy: Bool
    let useOther: () -> Void
    let keep: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        DirectionGatePage(title: title, lead: lead, header: DirectionGateHeader(isSheet: true, reference: .account)) {
            DirectionGateButton(title: useOtherTitle, busy: busy, action: useOther)
                .accessibilityIdentifier("hint.useOther")
            DirectionGateButton(title: keepTitle, style: .secondary, action: keep)
                .accessibilityIdentifier("hint.keep")
            DirectionGateNote(text: support, style: .caption)
        }
        .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [.medium, .large])
        .interactiveDismissDisabled()
    }
}

#if DEBUG
#Preview("Crash reports") {
    DirectionCrashReportsGate(
        header: DirectionGateHeader(back: {}),
        choices: DirectionCrashReportsChoices(
            title: Text(verbatim: "Send crash reports?"),
            detail: Text(verbatim: "If RYFT crashes or hits an error, it sends a report to Sentry in the EU " +
                "with where in the code it failed, the screens just before it (without their contents), the app and iOS version " +
                "and the device model, but nothing about your health, your location or who you are."),
            share: Text(verbatim: "Send crash reports"), decline: Text(verbatim: "Don't send"), answer: { _ in }),
        privacyNote: Text(verbatim: "Change this any time in Profile → Privacy."))
        .directionPresented()
}
#endif
