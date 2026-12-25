#if DEBUG
import SwiftUI

struct CompanionAttempt: Equatable {
    let id = UUID()
    private(set) var selection: CompanionKind?
    private(set) var declined = false

    mutating func select(_ value: CompanionKind?) {
        selection = value
        declined = false
    }

    mutating func confirm(_ value: CompanionKind?) {
        selection = value
        declined = value == nil
    }
}

enum CompanionMode: String, CaseIterable {
    case illustrated, textOnly, off
}

/// Exists only in a demo session or a preview. No account IDs, storage or writes.
struct CompanionSample: Equatable {
    var kind: CompanionKind?
    var mode: CompanionMode = .off
    var motion = true
    private(set) var level = 9
    var total: Int { level == 9 ? 480 : 500 }
    var remaining: Int { level == 9 ? 20 : 100 }
    var fraction: Double { level == 9 ? 0.8 : 0 }

    mutating func choose(_ next: CompanionKind?) {
        if let next { kind = next }
        mode = next == nil ? .off : .illustrated
    }

    mutating func advance() {
        guard mode == .illustrated, kind != nil, level == 9 else { return }
        level = 10
    }

    func showsIllustration(available: Bool, interrupted: Bool) -> Bool {
        kind != nil && mode == .illustrated && available && !interrupted
    }
}

extension EnvironmentValues {
    @Entry var companionSample: Binding<CompanionSample>?
}

/// One finite response per deliberate tap. No thumbnail clocks while idle.
struct CompanionGesture: View {
    let kind: CompanionKind
    let level: Int
    let trigger: Int
    let enabled: Bool
    var progression: Bool
    private var interaction = DirectionInteractionMotion()
    @Environment(\.scenePhase) private var scene
    @State private var power = ProcessInfo.processInfo.isLowPowerModeEnabled
    @State private var start: Date?
    @State private var previousLevel: Int?

    init(kind: CompanionKind, level: Int, trigger: Int, enabled: Bool = true, progression: Bool = false) {
        self.kind = kind
        self.level = level
        self.trigger = trigger
        self.progression = progression
        self.enabled = enabled
    }

    private var reduceMotion: Bool { interaction.shouldReduce(lowPower: power) || !enabled || scene != .active }

    var body: some View {
        Group {
            if let start, !reduceMotion {
                TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { tick in
                    let elapsed = max(0, tick.date.timeIntervalSince(start))
                    if let previousLevel {
                        CrewEvolution(kind: kind, from: previousLevel, to: level, elapsed: elapsed)
                    } else {
                        CompanionFigure(kind: kind, level: level, pose: .celebrate, seconds: min(1.82, elapsed * 1.14))
                    }
                }
                .task(id: start) {
                    try? await Task.sleep(for: .milliseconds(previousLevel == nil ? 1600 : 1900))
                    if !Task.isCancelled { self.start = nil }
                }
            } else {
                CompanionFigure(kind: kind, level: level)
            }
        }
        .onChange(of: trigger) { old, next in
            guard !reduceMotion else { return }
            previousLevel = progression && next == level && CrewEvolution.crossesStage(from: old, to: next) ? old : nil
            start = Date()
        }
        .onChange(of: kind) { start = nil }
        .onChange(of: reduceMotion) { if reduceMotion { start = nil } }
        .onDisappear { start = nil }
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
            power = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
    }
}

struct CompanionChoice: View {
    @Binding var selection: CompanionKind?
    let back: () -> Void
    let finish: (CompanionKind?) -> Void
    var level = 1
    var motion = true
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.locale) private var locale
    @Environment(\.verticalSizeClass) private var heightClass
    @State private var gesture = 0

    // Keep Skip within reach, except when the two multiline buttons would cover most of the viewport.
    private var scrollActions: Bool { size >= .accessibility4 || heightClass == .compact }
    private var inlineLine: Bool { size.isAccessibilitySize || heightClass == .compact }

    var body: some View {
        DirectionStagePage(indicator: nil, title: Text("companion_who", tableName: "Direction"),
                           lead: Text("companion_anytime", tableName: "Direction"),
                           titleLines: DirectionWeekMetrics.resultTitleLines,
                           titleID: "companion.title", backID: "companion.back", back: back) {
            VStack(spacing: DirectionSpacing.cardGap) {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: DirectionSpacing.cardGap),
                                         count: size.isAccessibilitySize ? 1 : 2), spacing: DirectionSpacing.cardGap) {
                    ForEach(CompanionKind.allCases) { kind in option(kind) }
                }
                .padding(.horizontal, DirectionSpacing.cardPadding)
                if scrollActions { actions.padding(.horizontal, DirectionSpacing.controlPadding) }
            }
        } actions: {
            if !scrollActions { actions }
        }
        .directionEscape(back)
    }

    private var actions: some View {
        VStack(spacing: DirectionWeekMetrics.actionGap) {
            if let selection {
                if !inlineLine {
                    line(selection).directionText(.bodyMMedium)
                        .multilineTextAlignment(.center)
                        .accessibilityHidden(true)
                }
                let title = DirectionDetailFormat.text("companion_continue", locale: locale, selection.name)
                DirectionActionButton(text: Text(String(title)), fill: DirectionColor.volt, ink: DirectionColor.carbon) {
                    finish(selection)
                }
                .accessibilityIdentifier("companion.continue")
            }
            DirectionSecondaryButton("companion_skip") { finish(nil) }
                .accessibilityIdentifier("companion.skip")
        }
        .padding(.bottom, DirectionSpacing.cardGap)
    }

    private func line(_ kind: CompanionKind) -> Text {
        Text(String(DirectionUnwiredNotice.localized("companion_" + kind.id, locale: locale)))
    }

    private func option(_ kind: CompanionKind) -> some View {
        let active = selection == kind
        return Button {
            selection = kind
            gesture += 1
        } label: {
            DirectionCard {
                VStack(spacing: 0) {
                    CompanionGesture(kind: kind, level: level, trigger: active ? gesture : 0, enabled: active && motion)
                        .frame(height: size.isAccessibilitySize ? 100 : 88)
                    Text(String(kind.name)).directionText(.cardTitle)
                    if active && inlineLine {
                        line(kind).directionText(.bodyM)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, DirectionSpacing.cardPadding)
                            .padding(.top, DirectionSpacing.cardGap)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
            .overlay {
                if active {
                    RoundedRectangle(cornerRadius: DirectionRadius.card, style: .circular)
                        .strokeBorder(DirectionColor.carbon, lineWidth: DirectionWeekMetrics.choiceOutline)
                    DirectionIconView(.check, size: 15).foregroundStyle(DirectionColor.pure)
                        .padding(4).background(DirectionColor.carbon, in: Circle())
                        .padding(8).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                }
            }
        }
        .buttonStyle(DirectionPressStyle())
        .accessibilityLabel(Text(String(kind.name)))
        .accessibilityValue(line(kind), isEnabled: active)
        .accessibilityAddTraits(active ? .isSelected : [])
        .accessibilityIdentifier("companion." + kind.id)
    }
}

#Preview("Companions") {
    @Previewable @State var selected: CompanionKind?
    CompanionChoice(selection: $selected, back: {}, finish: { _ in }).directionPresented()
}

#Preview("Gesture") {
    @Previewable @State var tap = 0
    Button { tap += 1 } label: { CompanionGesture(kind: .pip, level: 10, trigger: tap) }.directionPresented()
}
#endif
