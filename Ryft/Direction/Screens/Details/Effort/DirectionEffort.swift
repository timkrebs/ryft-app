import SwiftUI

struct DirectionEffortInput {
    let id: UUID
    let data: DirectionEffortData
    let saving: Bool
    let error: String?
    let details: String?
    let save: (Int) async -> Bool
}

struct DirectionEffort: View {
    static let question: LocalizedStringKey = "how_hard_was_it"

    private let data: DirectionEffortData?
    private let input: DirectionEffortInput?
    private let metrics = DirectionCoverMetrics.self
    @Environment(\.directionFinishEffort) private var finish
    @Environment(\.locale) private var locale
    @State private var draft: Int?
    @State private var discardPrompt = false
    @State private var submitted: Int?

    init(data: DirectionEffortData) {
        self.data = data
        input = nil
    }

    init(input: DirectionEffortInput?) {
        self.input = input
        data = input?.data
    }

    private var value: Double? { draft.map(Double.init) ?? data?.initial }
    private var saving: Bool { submitted != nil || input?.saving == true }

    private var changed: Bool {
        guard input != nil, let draft else { return false }
        return Double(draft) != data?.initial
    }

    private func close() {
        guard !saving else { return }
        if changed { discardPrompt = true } else { finish() }
    }

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    DirectionCoverHeader(showsSync: true, close: close).disabled(saving)
                    if let data {
                        editor(data)
                    } else {
                        DirectionEmptyState(title: Text("live_effort_empty", tableName: "Direction"),
                                            message: Text("live_effort_empty_detail", tableName: "Direction"), icon: .info, layout: .error)
                    }
                }
                .frame(minHeight: proxy.size.height, alignment: .top)
                .directionEscape(close)
            }
            .scrollIndicators(.hidden)
            .directionPullToRefresh(.effort)
        }
        .directionCoverSurface()
        .interactiveDismissDisabled(changed || saving)
        .directionRevealIssue(input?.error)
        .directionDiscardChanges($discardPrompt, discard: finish)
        .directionEscape(close)
        .task(id: submitted) {
            guard let input, let submitted else { return }
            let saved = await input.save(submitted)
            guard !Task.isCancelled else { return }
            self.submitted = nil
            if saved { finish() }
        }
    }

    private func editor(_ data: DirectionEffortData) -> some View {
        Group {
            readout(data)
            DirectionEffortScale(value: value, range: data.range) { draft = $0 }
                .disabled(saving)
            Text("drag_to_change", tableName: "Direction").directionText(.caption)
                .foregroundStyle(DirectionColor.muted)
            Spacer(minLength: DirectionSpacing.controlPadding)
            VStack(spacing: DirectionTodayMetrics.headerLift) {
                if let error = input?.error {
                    Text(String(error)).directionText(.label)
                        .accessibilityIdentifier("direction.effort.error")
                        .directionIssueAnchor()
                }
                if let details = input?.details { Text(String(details)).directionText(.caption) }
                if input != nil {
                    DirectionActionButton(text: Text(saving ? "live_saving" : "save", tableName: "Direction"),
                                          fill: DirectionColor.volt, ink: DirectionColor.carbon, busy: saving) {
                        submitted = draft
                    }
                    .disabled(draft == nil)
                    .accessibilityIdentifier("direction.effort.save")
                } else {
                    DirectionPrimaryButton("save", action: finish)
                }
                DirectionQuietButton("skip", action: close).disabled(saving)
            }.padding(.horizontal, DirectionSpacing.controlPadding)
        }
    }

    private func readout(_ data: DirectionEffortData) -> some View {
        VStack(spacing: 0) {
            Text(Self.question, tableName: "Direction").directionText(.titleLarge)
                .accessibilityAddTraits(.isHeader)
                .directionRefreshAccessibilityAction()
                .frame(minHeight: metrics.questionSlot, alignment: .top)
            Text(String(DirectionDetailFormat.text("workout_title_and_duration", locale: locale, data.workoutTitle,
                                                  DirectionDetailFormat.integer(data.workoutMinutes, locale: locale))))
                .directionText(.bodyLParagraph).foregroundStyle(DirectionColor.muted)
                .frame(minHeight: metrics.sessionSlot, alignment: .top)
            DirectionMeasurementText(value: value.map { Self.rating($0, locale: locale) }).directionText(.scoreXL)
                .frame(minHeight: metrics.scoreSlot, alignment: .top)
                .accessibilityHidden(true)
            Text(String(DirectionEffortScale.maximum(data.range, locale: locale))).directionText(.label).foregroundStyle(DirectionColor.muted)
                .frame(minHeight: metrics.maximumSlot, alignment: .top)
                .accessibilityHidden(true)
            if input == nil {
                VStack(spacing: 0) {
                    if value == data.initial {
                        Text("hard", tableName: "Direction").directionText(.titleSheet)
                            .frame(minHeight: metrics.labelSlot, alignment: .top)
                        Text("heavy_breathing_short_sentences_only", tableName: "Direction").directionText(.bodyLParagraph)
                            .foregroundStyle(DirectionColor.muted)
                    }
                }.frame(minHeight: metrics.labelSlot + metrics.descriptionSlot, alignment: .top)
            }
        }
        .padding(.horizontal, metrics.scaleInset).padding(.top, metrics.questionTop)
        .multilineTextAlignment(.center)
    }

    fileprivate static func rating(_ value: Double, locale: Locale) -> String {
        value.formatted(.number.servedPrecision(.fractionLength(0...1)).locale(locale))
    }
}

/// 133:1437. A single continuous hit area selects the nearest step, including the gaps.
struct DirectionEffortScale: View {
    @Environment(\.locale) private var locale
    private let committed: Double?
    private let commitOnRelease: Bool
    @GestureState private var dragged: Int?
    private var value: Double? { dragged.map(Double.init) ?? committed }
    private let choose: (Int) -> Void
    private let clear: (() -> Void)?
    private let range: ClosedRange<Int>
    private let metrics = DirectionCoverMetrics.self

    init(value: Double?, range: ClosedRange<Int>, clear: (() -> Void)? = nil, commitOnRelease: Bool = false, choose: @escaping (Int) -> Void) {
        self.clear = clear
        committed = value
        self.commitOnRelease = commitOnRelease
        self.range = range
        self.choose = choose
    }

    /// "of 10": the top of the scale.
    static func maximum(_ range: ClosedRange<Int>, locale: Locale) -> String {
        DirectionDetailFormat.text("of_scale_maximum", locale: locale, range.upperBound)
    }

    var body: some View {
        VStack(spacing: 0) {
            GeometryReader { proxy in
                let scale = proxy.size.width / metrics.scaleWidth
                ZStack(alignment: .bottomLeading) {
                    ForEach(range, id: \.self) { step in
                        let index = step - range.lowerBound
                        let shape = RoundedRectangle(cornerRadius: metrics.stepRadius, style: .circular)
                        let alpha = metrics.stepAlphas[min(index, metrics.stepAlphas.count - 1)]
                        let selected = Double(step) == value
                        let empty = clear != nil && value == nil ? DirectionColor.cloud : DirectionColor.pure
                        shape.fill(Double(step) <= (value ?? 0) ? DirectionColor.strain.opacity(alpha) : empty)
                            .overlay { if selected { shape.strokeBorder(DirectionColor.carbon, lineWidth: metrics.selectedStroke) } }
                            .frame(width: metrics.stepWidth * scale, height: selected ? metrics.selectedHeight : metrics.stepHeight)
                            .offset(x: CGFloat(index) * metrics.stepPitch * scale)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                .contentShape(Rectangle())
                .onTapGesture { location in select(at: location.x, scale: scale, tapped: true) }
                .simultaneousGesture(DragGesture().updating($dragged) { drag, draft, _ in
                    guard commitOnRelease, abs(drag.translation.width) > abs(drag.translation.height) else { return }
                    draft = step(at: drag.location.x, scale: scale)
                }.onChanged { drag in
                    guard !commitOnRelease else { return }
                    guard abs(drag.translation.width) > abs(drag.translation.height) else { return }
                    select(at: drag.location.x, scale: scale)
                }.onEnded { drag in
                    guard commitOnRelease, abs(drag.translation.width) > abs(drag.translation.height) else { return }
                    select(at: drag.location.x, scale: scale)
                })
            }.frame(height: max(metrics.selectedHeight, DirectionHeight.hitArea))
            HStack {
                Text(String(range.lowerBound.formatted())).directionText(.captionMedium)
                Spacer()
                Text(String(range.upperBound.formatted())).directionText(.captionMedium)
            }
            .foregroundStyle(DirectionColor.muted).padding(.leading, DirectionSpacing.cardGap)
            .frame(minHeight: clear == nil ? metrics.endsSlot : nil, alignment: .top).padding(.top, metrics.endsTop)
        }
        .padding(.horizontal, clear == nil ? metrics.scaleInset : 0)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(DirectionEffort.question, tableName: "Direction"))
        .accessibilityValue(value.map { Text(String(DirectionEffort.rating($0, locale: locale) + " " + Self.maximum(range, locale: locale))) }
            ?? Text("live_not_available", tableName: "Direction"))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: choose(min(range.upperBound, value.map { Int($0.rounded(.down)) + 1 } ?? range.lowerBound))
            case .decrement:
                let last = clear == nil ? range.upperBound : range.lowerBound
                choose(max(range.lowerBound, value.map { Int($0.rounded(.up)) - 1 } ?? last))
            @unknown default: break
            }
        }
        .accessibilityIdentifier(commitOnRelease ? "rpe.scale" : "direction.effort.scale")
    }

    private func step(at x: CGFloat, scale: CGFloat) -> Int? {
        guard scale > 0 else { return nil }
        let offset = (x / scale - metrics.stepWidth / 2) / metrics.stepPitch
        return min(range.upperBound, max(range.lowerBound, range.lowerBound + Int(offset.rounded())))
    }

    private func select(at x: CGFloat, scale: CGFloat, tapped: Bool = false) {
        guard let step = step(at: x, scale: scale) else { return }
        if tapped, let clear, Double(step) == value { clear() } else { choose(step) }
    }
}

#if DEBUG
#Preview {
    DirectionEffort(data: DirectionDeviceFixtures.device.effortData).directionPresented()
}
#endif
