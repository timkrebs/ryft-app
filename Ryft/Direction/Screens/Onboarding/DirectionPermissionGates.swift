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

struct DirectionCrashReportsGate: View {
    let header: DirectionGateHeader
    let choices: DirectionCrashReportsChoices
    let privacyNote: Text

    var body: some View {
        DirectionGatePage(title: choices.title, lead: choices.detail, header: header) {
            DirectionGateNote(text: privacyNote, style: .caption)
            choices.buttons
        }
    }
}

struct DirectionHealthGate: View {
    let header: DirectionGateHeader
    let title: Text
    let lead: Text
    let points: [DirectionGatePoint]
    let policy: Text
    let continueTitle: Text
    let notNowTitle: Text
    let busy: Bool
    let openPolicy: () -> Void
    let connect: () -> Void
    let notNow: () -> Void

    var body: some View {
        DirectionOnboardingFrame(route: .appleHealth, title: title, lead: lead, back: header.back, backDisabled: busy,
                                 showsProgress: !header.isSheet, headingID: "direction.gate.heading") {
            VStack(spacing: DirectionOnboardingMetrics.rowGap) {
                DirectionOnboardingHealth()
                DisclosureGroup {
                    DirectionGatePoints(points: points)
                } label: {
                    Text("onboarding_what_ryft_reads", tableName: "Direction").directionText(.labelStrong).frame(minHeight: DirectionHeight.hitArea)
                }
                DirectionGateLink(title: policy, action: openPolicy).accessibilityIdentifier("health.privacy")
            }
        } actions: {
            VStack(spacing: DirectionOnboardingMetrics.smallGap) {
                DirectionGateButton(title: continueTitle, busy: busy, action: connect)
                    .accessibilityIdentifier("health.continue")
                DirectionGateButton(title: notNowTitle, style: .quiet, action: notNow)
                    .disabled(busy)
                    .accessibilityIdentifier("health.notNow")
            }
        }
    }
}

struct DirectionNotificationsGate<Example: View>: View {
    let header: DirectionGateHeader
    let title: Text
    let lead: Text
    let note: Text
    let continueTitle: Text
    let notNowTitle: Text
    let permissionHint: Text
    let busy: Bool
    let allow: () -> Void
    let notNow: () -> Void
    @ViewBuilder let example: () -> Example

    var body: some View {
        DirectionOnboardingFrame(route: .notifications, title: title, lead: lead, back: header.back, backDisabled: busy,
                                 headingID: "direction.gate.heading") {
            details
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
