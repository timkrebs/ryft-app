#if DEBUG
import SwiftUI

/// The demo sample is cumulative. A preview of another level never borrows its XP.
struct CompanionDetailProgress: Equatable {
    let level: Int
    let lowerBound: Int?
    let current: Int?
    let target: Int?

    init(level: Int, current: Int? = nil, target: Int? = nil) {
        self.level = min(30, max(1, level))
        if let current, let target, let lower = FocusCardChart.threshold(level), level < 30,
           target == FocusCardChart.threshold(level + 1), (lower..<target).contains(current) {
            lowerBound = lower
            self.current = current
            self.target = target
        } else {
            lowerBound = nil
            self.current = nil
            self.target = nil
        }
    }

    init(sample: CompanionSample, override: Int?) {
        let level = override ?? sample.level
        let valid = level == sample.level
        self.init(level: level, current: valid ? sample.total : nil, target: valid ? sample.total + sample.remaining : nil)
    }

    var next: Int? { level < 30 ? level + 1 : nil }
    var fraction: Double? {
        guard let lowerBound, let current, let target else { return nil }
        return Double(current - lowerBound) / Double(target - lowerBound)
    }

    func unlocked(_ form: Int) -> Bool { CompanionDrawing.levels.contains(form) && form <= level }
}

struct CompanionDetail: View {
    let data: DirectionTodayData
    var goals = CompanionDetailGoals()
    @Environment(\.companionSample) private var sample
    @Environment(\.companionDay) private var day
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.directionOpen) private var open
    @State private var changing = false
    @State private var showsCollection = false
    @State private var selectedCard: String?
    @State private var draft: CompanionKind?
    @State private var preview: Form?

    struct Form: Identifiable {
        let id: Int
        var next: Form? {
            CompanionDrawing.levels.first(where: { $0 > id }).map { Form(id: $0) }
        }
        func key(_ kind: CompanionKind) -> String { "companion_detail_\(kind.rawValue)_\(id)" }
    }

    var body: some View {
        DirectionDetailPage("companion_detail_title", info: "companion_detail_info", refresh: .today) {
            if let sample, let kind = sample.wrappedValue.kind {
                let progress = CompanionDetailProgress(sample: sample.wrappedValue, override: day.previewLevel)
                if sample.wrappedValue.mode == .illustrated {
                    let artwork = FocusCardChart.cards.first { $0.id == selectedCard && $0.level <= progress.level }
                    CompanionDetailHero(kind: kind, level: progress.level,
                                        enabled: sample.wrappedValue.motion && !changing && !showsCollection && preview == nil,
                                        artwork: artwork) {
                        draft = kind
                        changing = true
                    }
                    .sheet(isPresented: $changing) {
                        CompanionChoice(selection: $draft, back: { changing = false }, finish: { next in
                            sample.wrappedValue.choose(next)
                            changing = false
                        }, level: progress.level, motion: sample.wrappedValue.motion)
                        .directionPresented()
                    }
                    .sheet(item: $preview) { form in
                        CompanionFormPreview(kind: kind, progress: progress, motion: sample.wrappedValue.motion, form: form)
                            .presentationDetents(size.isAccessibilitySize ? [.large] : [.medium, .large])
                            .presentationDragIndicator(.visible)
                            .directionPresented()
                    }
                    progressCard(progress).directionDetailGroup(0)
                    CompanionDetailGoalList(goals: goals.water == nil && goals.steps == nil ? day.movement : goals, bedBy: data.night.bedBy,
                                            bedtime: day.bedtimeAvailable ? { open(.bedtime) } : nil)
                        .directionDetailGroup(1)
                    forms(kind).directionDetailGroup(2)
                    if let total = progress.current {
                        DirectionPrimaryButton("focus_gallery_collection") { showsCollection = true }
                            .accessibilityIdentifier("companion.detail.collection")
                            .sheet(isPresented: $showsCollection) {
                                FocusCollectionStudio(kind: kind, total: total, selected: selectedCard,
                                                      onSelection: { selectedCard = $0 }).directionPresented()
                            }
                    }
                    Text("companion_demo", tableName: "Direction").directionText(.captionMedium)
                        .foregroundStyle(DirectionColor.muted)
                        .directionDetailGroup(3)
                }
                CompanionModeControls(sample: sample)
                    .directionDetailGroup(4)
            } else {
                Text("companion_off", tableName: "Direction").directionText(.bodyM)
            }
        }
    }

    @ViewBuilder private func progressCard(_ progress: CompanionDetailProgress) -> some View {
        VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
            if let next = progress.next {
                if let current = progress.current, let target = progress.target, let fraction = progress.fraction {
                    let headline = DirectionDetailFormat.text("companion_next", locale: locale, target - current, next)
                    let value = DirectionDetailFormat.text("focus_gallery_total", locale: locale, current)
                    ViewThatFits(in: .horizontal) {
                        HStack {
                            Text(String(headline)).directionText(.cardTitle).fixedSize()
                            Spacer()
                            Text(String(value)).directionText(.captionStrong).foregroundStyle(DirectionColor.scoreSecondary).fixedSize()
                        }
                        VStack(alignment: .leading) {
                            Text(String(headline)).directionText(.cardTitle)
                            Text(String(value)).directionText(.captionStrong).foregroundStyle(DirectionColor.scoreSecondary)
                        }
                    }
                    Capsule().fill(DirectionColor.scoreTrack)
                        .overlay(alignment: .leading) {
                            GeometryReader { proxy in
                                Capsule().fill(DirectionFocusPalette.disc)
                                    .frame(width: proxy.size.width * fraction)
                                    .animation(reduceMotion ? nil : DirectionMotion.detailProgress, value: fraction)
                            }
                        }
                        .frame(height: 9)
                        .accessibilityHidden(true)
                } else {
                    Text(String(DirectionDetailFormat.text("companion_progress", locale: locale, progress.level))).directionText(.cardTitle)
                }
            } else {
                Text("focus_gallery_maximum", tableName: "Direction").directionText(.cardTitle)
            }
        }
        .foregroundStyle(DirectionColor.pure)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DirectionSpacing.controlPadding)
        .background(DirectionColor.scoreSurface, in: RoundedRectangle(cornerRadius: DirectionTodayMetrics.arcCorner))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("companion.detail.xp")
    }

    private func forms(_ kind: CompanionKind) -> some View {
        DirectionCard(radius: DirectionTodayMetrics.arcCorner) {
            VStack(spacing: DirectionSpacing.cardGap) {
                HStack {
                    Text("companion_detail_forms", tableName: "Direction").directionText(.cardTitle)
                    Spacer()
                    Text("companion_detail_view", tableName: "Direction").directionText(.captionMedium)
                        .foregroundStyle(DirectionColor.muted)
                }
                let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: size.isAccessibilitySize ? 2 : 5)
                LazyVGrid(columns: columns, spacing: 4) {
                    ForEach(CompanionDrawing.levels, id: \.self) { level in
                        Button { preview = Form(id: level) } label: {
                            VStack(spacing: 0) {
                                CompanionFigure(kind: kind, level: level).frame(maxHeight: 62)
                                Text(String(DirectionDetailFormat.text("companion_detail_level", locale: locale, level)))
                                    .directionText(.smallStrong)
                            }
                            .frame(maxWidth: .infinity, minHeight: DirectionHeight.hitArea)
                            .padding(.vertical, 6)
                            .background(DirectionColor.cloud, in: RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(DirectionPressStyle())
                        .accessibilityLabel(Text(String(DirectionDetailFormat.text("companion_progress", locale: locale, level))))
                        .accessibilityIdentifier("companion.detail.form.\(level)")
                    }
                }
            }.padding(DirectionSpacing.cardPadding)
        }
    }
}

private struct CompanionFormPreview: View {
    let kind: CompanionKind
    let progress: CompanionDetailProgress
    let motion: Bool
    @State var form: CompanionDetail.Form
    @State private var playback = AscentClock()

    private func caption(_ number: Int) -> some View {
        let stage = CrewFrame.stages.last { $0 <= number } ?? 1
        let key = "companion_detail_\(kind.rawValue)_\(stage)"
        let level = DirectionDetailFormat.text("companion_progress", locale: locale, number)
        return VStack {
            Text(String(DirectionDetailFormat.text(key, locale: locale))).directionText(.titleSheet)
            Text(String(kind.name + " · " + level)).directionText(.bodyMStrong)
        }
    }

    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(spacing: DirectionSpacing.cardGap) {
                Text("companion_detail_preview", tableName: "Direction").directionText(.labelStrong)
                if let change = CrewAscent(kind, from: form.id - 1, to: form.id) {
                    AscentPlayback(change: change, clock: $playback, quiet: !motion) { phase in
                        VStack {
                            CrewEvolution(change: change, phase: phase).frame(maxWidth: 224)
                            caption(change.level(at: phase))
                        }
                    }
                } else {
                    CompanionFigure(kind: kind, level: form.id).frame(maxWidth: 200)
                    caption(form.id)
                }
                Text(progress.unlocked(form.id) ? "companion_detail_available" : "companion_detail_locked", tableName: "Direction")
                    .directionText(.bodyM)
                if let next = form.next {
                    DirectionPrimaryButton("companion_detail_next") {
                        playback.seek(0, play: true)
                        form = next
                    }
                        .accessibilityIdentifier("companion.detail.next")
                }
                Button { dismiss() } label: {
                    Text("companion_detail_done", tableName: "Direction")
                        .directionText(.labelStrong).frame(minHeight: DirectionHeight.hitArea)
                }
            }
            .padding(DirectionSpacing.controlPadding)
        }
    }
}

#Preview("Companion · sample progress") {
    @Previewable @State var sample = CompanionSample(kind: .pli, mode: .illustrated)
    @Previewable @State var water = CompanionWaterPreview()
    CompanionDetail(data: DirectionDeviceFixtures.device.today, goals: .preview(water: water))
        .environment(\.companionSample, $sample)
        .environment(\.companionDay, CompanionDayContext(bedtimeAvailable: false, previewMinute: 910))
        .directionPresented()
}

#Preview("Companion · missing XP") {
    @Previewable @State var sample = CompanionSample(kind: .moa, mode: .illustrated)
    CompanionDetail(data: DirectionDeviceFixtures.device.today)
        .environment(\.companionSample, $sample)
        .environment(\.companionDay, CompanionDayContext(previewMinute: 1335, previewLevel: 29))
        .dynamicTypeSize(.accessibility1)
        .directionPresented()
}
#endif
