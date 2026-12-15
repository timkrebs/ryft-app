import SwiftUI

struct DirectionWearGate: View {
    let header: DirectionGateHeader
    let title: Text
    let lead: Text
    let options: [DirectionGateOption]
    let selected: [String]
    let phoneID: String
    let phoneHint: Text
    let choicesHint: Text
    let note: Text
    let continueTitle: Text
    let skipTitle: Text
    let toggle: (String) -> Void
    let proceed: () -> Void
    let skip: () -> Void

    var body: some View {
        DirectionOnboardingFrame(route: .wear, title: title, lead: lead, back: header.back, backDisabled: header.backDisabled,
                                 headingID: "direction.gate.heading") {
            VStack(spacing: DirectionSpacing.cardGap) {
                ForEach(options) { option in
                    DirectionSelectRow(text: option.label, kind: .check, selected: selected.contains(option.id)) { toggle(option.id) }
                        .accessibilityHint(option.id == phoneID ? phoneHint : Text(String()))
                        .accessibilityIdentifier("wear.tile.\(option.id)")
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityHint(choicesHint)
            DirectionGateNote(text: note, style: .caption)
        } actions: {
            VStack(spacing: DirectionOnboardingMetrics.smallGap) {
                DirectionGateButton(title: continueTitle, action: proceed)
                    .disabled(selected.isEmpty)
                    .accessibilityIdentifier("wear.continue")
                DirectionGateButton(title: skipTitle, style: .quiet, action: skip)
                    .accessibilityIdentifier("wear.skip")
            }
        }
    }
}

struct DirectionDirectTrackerGate: View {
    struct Provider: Identifiable {
        let id: String
        let title: Text
        let status: String
        let signIn: Text
        let canSignIn: Bool
        let busy: Bool
    }

    let title: Text
    let lead: Text
    let providers: [Provider]
    let disabled: Bool
    let error: DirectionGateError
    let note: Text
    let offline: Text?
    let retry: DirectionGateLink?
    let continueTitle: Text
    let signIn: (String) -> Void
    let proceed: () -> Void
    let back: () -> Void

    private var garmin: Provider? {
        guard providers.count == 1, let provider = providers.first, provider.id == "garmin" else { return nil }
        return provider
    }

    var body: some View {
        DirectionOnboardingFrame(route: .direct, title: title, lead: lead, back: back,
                                 headingID: "direction.gate.heading") {
            if providers.contains(where: { $0.id == "garmin" }) {
                DirectionOnboardingRows(items: DirectionOnboardingCopy.garminPromises)
                    .padding(.bottom, DirectionOnboardingMetrics.rowGap)
            }
            ForEach(garmin?.canSignIn == true ? [] : providers) { provider in
                DirectionCard {
                    VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                        VStack(alignment: .leading, spacing: DirectionOnboardingMetrics.smallGap) {
                            provider.title.directionText(.cardTitle)
                            DirectionGateNote(text: Text(String(provider.status)))
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wear.connect.status.\(provider.id)")
                        if provider.canSignIn {
                            DirectionGateButton(title: provider.signIn, style: .secondary, busy: provider.busy) { signIn(provider.id) }
                                .disabled(disabled)
                                .accessibilityIdentifier("wear.connect.\(provider.id)")
                        }
                    }
                    .padding(DirectionSpacing.controlPadding)
                }
            }
            error
            if let offline { DirectionGateNote(text: offline) }
            retry
            DirectionGateNote(text: note, style: .caption)
        } actions: {
            VStack(spacing: DirectionOnboardingMetrics.smallGap) {
                if let garmin, garmin.canSignIn {
                    DirectionGateButton(title: Text("continue_to_garmin_connect", tableName: "Direction"), busy: garmin.busy) { signIn(garmin.id) }
                        .disabled(disabled)
                        .accessibilityIdentifier("wear.connect.garmin")
                }
                DirectionGateButton(title: continueTitle, style: garmin?.canSignIn == true ? .quiet : .primary, action: proceed)
                    .accessibilityIdentifier("wear.connect.continue")
            }
        }
    }
}

struct DirectionTrackerSetupGate<Cards: View, Check: View>: View {
    let header: DirectionGateHeader
    let title: Text
    let lead: Text?
    let doneTitle: Text
    let laterTitle: Text
    let finish: (Bool) -> Void
    @ViewBuilder let cards: () -> Cards
    @ViewBuilder let check: () -> Check

    var body: some View {
        DirectionGatePage(title: title, lead: lead, header: header) {
            cards()
            check()
            DirectionGateButton(title: doneTitle) { finish(false) }
                .accessibilityIdentifier("trackerSetup.done")
            DirectionGateButton(title: laterTitle, style: .quiet) { finish(true) }
                .accessibilityIdentifier("trackerSetup.later")
        }
    }
}

struct DirectionTrackerSetupCard<Content: View>: View {
    let id: String
    let title: Text
    var verdict: Text?
    var isOpen = true
    var toggle: (() -> Void)?
    @ViewBuilder let content: () -> Content

    var body: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                if let toggle, let verdict {
                    DirectionGateReadout(title: title, detail: verdict, action: toggle)
                        .accessibilityAddTraits(isOpen ? .isSelected : [])
                        .accessibilityIdentifier("tracker.header.\(id)")
                } else {
                    title.directionText(.cardTitle).accessibilityAddTraits(.isHeader)
                }
                if isOpen { content() }
            }
            .padding(DirectionSpacing.cardPadding)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("tracker.card.\(id)")
    }
}

struct DirectionTrackerGuide: View {
    struct Section {
        let title: Text
        var context: Text?
        var lines: [Text] = []
        var numbered = false
    }

    struct Action: Identifiable {
        let id: String
        let title: Text
        let run: () -> Void
    }

    var summary: Text?
    var sections: [Section]
    var guideDate: String?
    var guide: Action?
    var openVendor: Action?
    var deferTracker: Action?
    var checkSync: Action?

    var body: some View {
        VStack(alignment: .leading, spacing: DirectionSpacing.cardPadding) {
            if let summary { DirectionGateNote(text: summary) }
            ForEach(sections.indices, id: \.self) { index in
                let section = sections[index]
                VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                    section.title.directionText(.bodyMStrong).accessibilityAddTraits(.isHeader)
                    if let context = section.context { DirectionGateNote(text: context, style: .caption) }
                    ForEach(section.lines.indices, id: \.self) { line in
                        HStack(alignment: .firstTextBaseline, spacing: DirectionSpacing.cardGap) {
                            if section.numbered { Text(String(line + 1)).directionText(.labelStrong) }
                            DirectionGateNote(text: section.lines[line])
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
            if let guide {
                DirectionGateLink(title: guide.title, action: guide.run)
                    .accessibilityAddTraits(.isLink)
                    .accessibilityIdentifier(guide.id)
                if let guideDate { DirectionGateNote(text: Text(String(guideDate)), style: .caption) }
            }
            if let openVendor {
                DirectionGateButton(title: openVendor.title, style: .secondary, action: openVendor.run)
                    .accessibilityIdentifier(openVendor.id)
            }
            if let deferTracker {
                DirectionGateButton(title: deferTracker.title, style: .quiet, action: deferTracker.run)
                    .accessibilityIdentifier(deferTracker.id)
            }
            if let checkSync {
                DirectionGateLink(title: checkSync.title, action: checkSync.run)
                    .accessibilityIdentifier(checkSync.id)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
