import SwiftUI

/// The two lines of a white card on the device pages: a title over one line of detail, and a chevron when the card leads
/// somewhere (S14 `377:4978`, S15 `377:5031`). The caller adds the card's ground and its accessibility.
struct DirectionWearCardLabel: View {
    let title: Text
    let detail: Text
    var chevron = false
    var minHeight = DirectionWearMetrics.cardHeight

    var body: some View {
        let metrics = DirectionWearMetrics.self
        HStack(spacing: metrics.chevronGap) {
            VStack(alignment: .leading, spacing: DirectionOnboardingMetrics.smallGap) {
                title.directionText(.headline, lineHeight: metrics.titleLine)
                    .foregroundStyle(DirectionColor.carbon)
                detail.directionText(.bodyMMedium, lineHeight: metrics.pathLine)
                    .foregroundStyle(DirectionColor.muted)
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, metrics.textTop)
            .padding(.bottom, metrics.textBottom)
            if chevron {
                DirectionIconView(.right, size: metrics.chevron)
                    .foregroundStyle(DirectionColor.carbon)
                    .accessibilityHidden(true)
            }
        }
        .padding(.leading, metrics.textInset)
        .padding(.trailing, chevron ? metrics.chevronTrailing : metrics.textInset)
        .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .leading)
    }
}

/// "What do you wear?" (S14 `377:4952`): one card per answer, each with the way its data takes for this account. There is no
/// bottom action: a tap answers. The tapped card gets its outline in the 105 ms step while the next page comes in.
///
/// `rows` come from `DirectionWearRouting.rows(direct:)`; the caller decides what `direct` is for the account. VoiceOver reads
/// each card as one button: its title, then its path line.
struct DirectionWearGate: View {
    private var motion = DirectionInteractionMotion()
    @State private var chosen: DirectionWearable?
    private let rows: [DirectionWearRow]
    private let back: (() -> Void)?
    private let backDisabled: Bool
    private let headingID: String?
    private let select: (DirectionWearable) -> Void

    init(rows: [DirectionWearRow], back: (() -> Void)? = nil, backDisabled: Bool = false, headingID: String? = nil,
         select: @escaping (DirectionWearable) -> Void) {
        self.rows = rows
        self.back = back
        self.backDisabled = backDisabled
        self.headingID = headingID
        self.select = select
    }

    var body: some View {
        let metrics = DirectionWearMetrics.self
        DirectionStagePage(indicator: (count: metrics.steps, current: metrics.sourceStep),
                           eyebrow: Text("wear_eyebrow", tableName: "Direction"), title: Text("wear_title", tableName: "Direction"),
                           lead: Text("wear_lead", tableName: "Direction"), titleLines: metrics.chooserTitleLines,
                           titleID: headingID ?? "direction.onboarding.wear", backID: "firstRun.back", backDisabled: backDisabled,
                           back: back) {
            VStack(spacing: metrics.rowGap) {
                ForEach(rows) { row in card(row) }
            }
            .padding(.horizontal, DirectionSpacing.cardPadding)
        } actions: {
            EmptyView()
        }
    }

    private func card(_ row: DirectionWearRow) -> some View {
        let reduceMotion = motion.reduceMotion
        let shape = RoundedRectangle(cornerRadius: DirectionRadius.card, style: .circular)
        let title = Text(row.choice == .other ? "dawn_other_devices" : row.choice.title, tableName: "Direction")
        let path = Text(LocalizedStringKey(row.path.key), tableName: "Direction")
        return Button {
            chosen = row.choice
            select(row.choice)
        } label: {
            HStack(spacing: 0) {
                DirectionIconView(row.choice == .noDevice ? .pulse : (row.choice == .appleHealth ? .heart : .watch))
                    .frame(width: 44, height: 44)
                    .background((row.choice == .noDevice ? DirectionColor.volt : DirectionColor.sleep).opacity(0.25),
                                in: RoundedRectangle(cornerRadius: 13))
                    .padding(.leading, DirectionSpacing.cardGap)
                    .accessibilityHidden(true)
                DirectionWearCardLabel(title: title, detail: path, chevron: true, minHeight: DirectionWearMetrics.rowHeight)
            }
                .background(DirectionColor.pure, in: shape)
                .overlay {
                    shape.strokeBorder(DirectionColor.carbon, lineWidth: DirectionWeekMetrics.choiceOutline)
                        .opacity(chosen == row.choice ? 1 : 0)
                        .animation(reduceMotion ? nil : DirectionMotion.Week.selection(reduceMotion: false), value: chosen)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(DirectionPressStyle())
        .accessibilityLabel(title)
        .accessibilityValue(path)
        .accessibilityIdentifier(row.identifier)
    }
}

/// The maker's own connection (S23 `378:5022`, S24 `378:5071`): what RYFT reads, and the step to the maker's sign-in.
///
/// A confirmed connection continues setup. Only an unconnected maker offers Apple Health instead.
struct DirectionDirectTrackerGate: View {
    let choice: DirectionWearable
    var busy = false
    var disabled = false
    var stage = DirectionWearConnection.offered
    var readings: Set<DirectionWearReading> = [.sleep, .hrv]
    var failure: String?
    var signIn: (() -> Void)?
    var headingID: String?
    let proceed: () -> Void
    let back: () -> Void

    @Environment(\.locale) private var locale

    private var suunto: Bool { choice == .suunto }

    var body: some View {
        if stage == .full {
            full
        } else {
            DirectionOnboardingFrame(route: .direct, title: title, lead: lead, back: back, headingID: headingID) {
                if stage != .retry {
                    DirectionOnboardingRows(items: DirectionOnboardingCopy.directDataRows(locale: locale, suunto: suunto, readings: readings))
                }
            } actions: {
                actions
            }
            .id(stage == .connected)
        }
    }

    private var title: Text {
        if stage == .connected { return Text(suunto ? "connected" : "garmin_is_connected", tableName: "Direction") }
        if stage == .retry { return Text(choice.title, tableName: "Direction") }
        return Text(suunto ? "connect_suunto_directly" : "connect_garmin_directly", tableName: "Direction")
    }

    private var lead: Text {
        if stage == .connected {
            return Text(suunto ? "history_from_apple_health" : "arrives_on_garmin_schedule", tableName: "Direction")
        }
        switch stage {
        case .checking: return Text("wear_direct_checking", tableName: "Direction")
        case .reconnect: return Text("direct_status_reconnect", tableName: "Direction")
        case .revoked: return Text("direct_status_revoked", tableName: "Direction")
        case .retry:
            if let failure { return Text(String(failure)) }
            return Text("direct_status_not_connected", tableName: "Direction")
        default:
            if suunto { return Text("connect_suunto_lead", tableName: "Direction") }
            let complete = readings.contains(.sleep) && readings.contains(.hrv)
            return Text(complete ? "connect_garmin_lead" : "sign_in_at_garmin_note", tableName: "Direction")
        }
    }

    @ViewBuilder private var actions: some View {
        let key = stage.actionKey(for: choice, failed: failure != nil)
        if stage == .connected {
            DirectionGateButton(title: Text(LocalizedStringKey(key), tableName: "Direction"), action: proceed)
                .accessibilityIdentifier("wear.connect.continue")
        } else {
            VStack(spacing: DirectionOnboardingMetrics.smallGap) {
                if let failure, stage != .retry {
                    Text(String(failure))
                        .directionText(.bodyMMedium)
                        .foregroundStyle(DirectionColor.carbon)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("wear.connect.failure")
                }
                if signIn != nil || stage == .checking {
                    DirectionGateButton(title: Text(LocalizedStringKey(key), tableName: "Direction"),
                                        busy: stage == .checking || busy, action: { signIn?() })
                        .disabled(disabled || stage == .checking || signIn == nil)
                        .accessibilityValue(Text("wear_direct_checking", tableName: "Direction"), isEnabled: stage == .checking)
                        .accessibilityIdentifier("wear.connect.\(choice.rawValue)")
                }
                DirectionQuietButton("use_apple_health_instead", action: proceed)
                    .accessibilityIdentifier("wear.connect.continue")
            }
        }
    }

    private var full: some View {
        let metrics = DirectionWearMetrics.self
        return DirectionStagePage(indicator: (count: metrics.steps, current: metrics.connectionStep),
                                  eyebrow: Text(suunto ? "suunto" : "direct_status_full", tableName: "Direction"),
                                  title: Text(suunto ? "direct_status_full" : "garmin_connections_full", tableName: "Direction"),
                                  lead: Text("wear_alternative_todo", tableName: "Direction"),
                                  titleID: headingID ?? "direction.onboarding.direct", backID: "firstRun.back", back: back) {
            EmptyView()
        } actions: {
            DirectionStageActions(
                primary: DirectionStageAction(Text("wear_alternative_continue", tableName: "Direction"),
                                              identifier: "wear.alternative.continue", action: proceed),
                quiet: DirectionStageAction(Text("wear_choose_other", tableName: "Direction"), identifier: "wear.alternative.other",
                                            action: back))
        }
    }
}

#if DEBUG
extension DirectionDirectTrackerGate {
    /// Capture fixtures can request a pending offer without constructing an account.
    init(choice: DirectionWearable, checking: Bool, headingID: String? = nil, proceed: @escaping () -> Void, back: @escaping () -> Void) {
        self.init(choice: choice, stage: checking ? .checking : .offered, readings: [], headingID: headingID, proceed: proceed, back: back)
    }
}

extension DirectionWearGate {
    /// The prototype and the previews: Figma's sample, where both makers' connections are offered.
    init(back: (() -> Void)? = nil, select: @escaping (DirectionWearable) -> Void) {
        self.init(rows: DirectionOnboardingFixtures.wearRows, back: back, select: select)
    }
}

#Preview("Wear · both makers offered") {
    DirectionWearGate(back: {}, select: { _ in }).directionPresented()
}

#Preview("Wear · through Apple Health") {
    DirectionWearGate(rows: DirectionWearRouting.rows(direct: []), back: {}, select: { _ in }).directionPresented()
}

#Preview("Wear · German, large type") {
    DirectionWearGate(rows: DirectionWearRouting.rows(direct: [.garmin]), back: {}, select: { _ in })
        .environment(\.locale, Locale(identifier: "de"))
        .dynamicTypeSize(.accessibility3)
        .directionPresented()
}

#Preview("Suunto · Data card") {
    DirectionDirectTrackerGate(choice: .suunto, signIn: {}, proceed: {}, back: {}).directionPresented()
}

#Preview("Garmin · Data card") {
    DirectionDirectTrackerGate(choice: .garmin, signIn: {}, proceed: {}, back: {}).directionPresented()
}

#Preview("Garmin · Checking the offer") {
    DirectionDirectTrackerGate(choice: .garmin, checking: true, proceed: {}, back: {}).directionPresented()
}

#Preview("Garmin · Connected") {
    DirectionDirectTrackerGate(choice: .garmin, stage: .connected, proceed: {}, back: {}).directionPresented()
}

#Preview("Garmin · Reconnect") {
    DirectionDirectTrackerGate(choice: .garmin, stage: .reconnect, signIn: {}, proceed: {}, back: {}).directionPresented()
}

#Preview("Garmin · Full") {
    DirectionDirectTrackerGate(choice: .garmin, stage: .full, proceed: {}, back: {}).directionPresented()
}
#endif
