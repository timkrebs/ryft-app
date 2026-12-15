import SwiftUI

struct DirectionGateHeader {
    var step: Int?
    var back: (() -> Void)?
    var backDisabled = false
    var isSheet = false
    var dismissible = true
    var reference: DirectionOnboardingRoute?
}

struct DirectionGatePage<Content: View>: View {
    let title: Text
    var lead: Text?
    var header = DirectionGateHeader()
    @ViewBuilder let content: () -> Content

    var body: some View {
        if let route = header.reference {
            DirectionOnboardingFrame(route: route, title: title, lead: lead, back: header.back, backDisabled: header.backDisabled,
                                     showsProgress: !header.isSheet, progressStep: header.step, headingID: "direction.gate.heading") {
                VStack(spacing: DirectionSpacing.cardPadding, content: content)
            } actions: {
                EmptyView()
            }
            .presentationBackground(DirectionColor.cloud)
            .presentationDragIndicator(header.dismissible ? .visible : .hidden)
        } else {
            standardPage
        }
    }

    private var standardPage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DirectionSpacing.cardPadding) {
                if !header.isSheet {
                    HStack(spacing: DirectionSpacing.controlPadding) {
                        if let back = header.back {
                            DirectionCircleButton(.left, label: "back", backdrop: Color.clear, action: back)
                                .disabled(header.backDisabled)
                                .accessibilityIdentifier("firstRun.back")
                        } else {
                            DirectionWordmark()
                                .frame(width: DirectionWordmark.size.width, height: DirectionWordmark.size.height)
                                .accessibilityHidden(true)
                        }
                        Spacer(minLength: 0)
                        if let step = header.step { DirectionOnboardingProgress(step: step) }
                    }
                }
                VStack(alignment: .leading, spacing: DirectionOnboardingMetrics.titleSubtitleGap) {
                    title.directionText(.titleScreen)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("direction.gate.heading")
                    if let lead { DirectionGateNote(text: lead, style: .bodyLParagraph) }
                }
                content()
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: 480, alignment: .leading)
            .padding(.horizontal, DirectionSpacing.controlPadding)
            .padding(.top, header.isSheet ? DirectionSpacing.cardPadding * 2 : DirectionSpacing.cardPadding)
            .padding(.bottom, DirectionSpacing.cardPadding)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .foregroundStyle(DirectionColor.carbon)
        .background { DirectionPageBackground() }
        .presentationBackground(DirectionColor.cloud)
        .presentationDragIndicator(header.dismissible ? .visible : .hidden)
    }
}

struct DirectionGateNote: View {
    let text: Text
    var style = DirectionTextStyle.bodyM

    var body: some View {
        text.directionText(style)
            .foregroundStyle(DirectionColor.muted)
            .fixedSize(horizontal: false, vertical: true)
    }
}

struct DirectionGateButton: View {
    enum Style { case primary, secondary, quiet }

    let title: Text
    var style = Style.primary
    var busy = false
    let action: () -> Void

    var body: some View {
        DirectionActionButton(text: title, fill: fill, ink: style == .quiet ? DirectionColor.muted : DirectionColor.carbon,
                              bordered: style == .secondary, quiet: style == .quiet, busy: busy, action: action)
    }

    private var fill: Color {
        switch style {
        case .primary: DirectionColor.volt
        case .secondary: DirectionColor.pure
        case .quiet: .clear
        }
    }
}

struct DirectionGateLink: View {
    let title: Text
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            title.underline()
                .directionText(.labelStrong)
                .frame(minWidth: DirectionHeight.hitArea, minHeight: DirectionHeight.hitArea, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(DirectionColor.carbon)
    }
}

struct DirectionGatePoint {
    let icon: DirectionIcon
    let title: Text
    let detail: Text
}

struct DirectionGatePoints: View {
    let points: [DirectionGatePoint]

    var body: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: DirectionSpacing.cardPadding) {
                ForEach(points.indices, id: \.self) { index in
                    let point = points[index]
                    HStack(alignment: .top, spacing: DirectionSpacing.controlPadding) {
                        DirectionIconView(point.icon).accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: DirectionOnboardingMetrics.smallGap) {
                            point.title.directionText(.bodyMStrong)
                            DirectionGateNote(text: point.detail)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(DirectionSpacing.cardPadding)
        }
    }
}

struct DirectionGateError: View {
    let message: String?
    var details: String?
    var detailsTitle: Text?

    var body: some View {
        if let message {
            DirectionCard {
                VStack(alignment: .leading, spacing: DirectionOnboardingMetrics.smallGap) {
                    Label { Text(String(message)).directionText(.bodyMStrong) } icon: { DirectionIconView(.info) }
                    if let details, let detailsTitle {
                        DisclosureGroup {
                            DirectionGateNote(text: Text(String(details)))
                        } label: {
                            detailsTitle.directionText(.labelStrong).frame(minHeight: DirectionHeight.hitArea)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(DirectionSpacing.cardPadding)
            }
        }
    }
}
