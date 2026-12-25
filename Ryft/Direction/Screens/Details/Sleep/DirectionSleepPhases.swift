import SwiftUI

extension DirectionSleepStage {
    var detailTint: Color {
        switch self {
        case .awake: DirectionNightStageColors.awake
        case .rem: DirectionNightStageColors.rem
        case .light: DirectionNightStageColors.light
        case .deep: DirectionNightStageColors.deep
        }
    }
}

struct DirectionSleepPhases: View {
    private typealias Format = DirectionDetailFormat
    let data: DirectionSleepDetailData
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .caption) private var rowHeight: CGFloat = 17
    @State private var selected: DirectionSleepStage?
    private var motion = DirectionInteractionMotion()
    private var reduceMotion: Bool { motion.reduceMotion }

    var body: some View {
        DirectionCard(radius: DirectionTodayMetrics.arcCorner) {
            VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                let heading = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
                heading {
                    Text("detail_night_phases", tableName: "Direction").directionText(.titleSection)
                        .accessibilityLabel(Text("stages", tableName: "Direction")).accessibilityAddTraits(.isHeader)
                    if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
                    if let minutes = data.inBedMinutes, minutes > 0 {
                        let time = Format.activityDuration(.seconds(Double(minutes) * 60), locale: locale)
                        Text(String(Format.text("detail_night_time", locale: locale, time)))
                            .directionText(.captionMedium).foregroundStyle(DirectionColor.muted)
                            .accessibilityLabel(Text(String(Format.text("time_in_bed", locale: locale) + " · "
                                                            + Format.duration(minutes: minutes, locale: locale))))
                    }
                }
                if !data.night.stages.isEmpty { timeline }
                let columns = typeSize.isAccessibilitySize ? 1 : (typeSize > .large ? 2 : 4)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: columns)) {
                    ForEach(data.stages, id: \.stage) { share in
                        stageButton(share)
                    }
                }
                if let selected, let share = data.stages.first(where: { $0.stage == selected }), let percent = share.percent {
                    let label = Format.text("detail_night_share", locale: locale, Format.percent(percent, locale: locale))
                    HStack(alignment: .firstTextBaseline) {
                        Text(selected.label, tableName: "Direction").directionText(.labelStrong)
                        Text(String(label)).directionText(.label)
                    }.accessibilityElement(children: .combine)
                }
            }
            .padding(DirectionSpacing.controlPadding)
            .fixedSize(horizontal: false, vertical: true)
        }
        .onChange(of: data.stages.map(\.stage)) { _, phases in
            if let selected, !phases.contains(selected) { self.selected = nil }
        }
    }

    private func stageButton(_ share: DirectionStageShare) -> some View {
        let active = selected == share.stage
        return Button {
            withAnimation(reduceMotion ? nil : DirectionMotion.select) { selected = active ? nil : share.stage }
        } label: {
            VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap) {
                HStack(spacing: DirectionSurfaceMetrics.unitGap) {
                    Circle().fill(share.stage.detailTint).frame(width: 7, height: 7)
                    Text(share.stage.label, tableName: "Direction").directionText(.captionMedium)
                }
                Text(String(Format.activityDuration(.seconds(Double(share.minutes) * 60), locale: locale)))
                    .directionText(.captionStrong).monospacedDigit()
            }
            .frame(maxWidth: .infinity, minHeight: DirectionHeight.hitArea, alignment: .leading)
            .background(active ? DirectionColor.cloud : .clear, in: RoundedRectangle(cornerRadius: 8))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(Text(String(share.percent.map { Format.text("detail_night_share", locale: locale, Format.percent($0, locale: locale)) } ?? "")))
        .accessibilityAddTraits(active ? .isSelected : [])
        .accessibilityIdentifier("direction.sleep.phase." + String(share.stage.rawValue))
    }

    private var timeline: some View {
        HStack(alignment: .top, spacing: DirectionSpacing.cardGap) {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(DirectionSleepStage.allCases, id: \.self) { stage in
                    Text(stage.label, tableName: "Direction").directionText(.smallMedium).frame(height: rowHeight)
                }
            }.fixedSize().accessibilityHidden(true)
            VStack(spacing: DirectionSurfaceMetrics.unitGap) {
                GeometryReader { proxy in
                    let width = proxy.size.width
                    let segments = data.night.stages
                    ZStack(alignment: .topLeading) {
                        ForEach(DirectionSleepStage.allCases, id: \.self) { stage in
                            Rectangle().fill(DirectionColor.hairline).frame(height: 1).offset(y: center(stage))
                        }
                        ForEach(segments.indices, id: \.self) { index in
                            let next = index+1 < segments.count ? segments[index+1] : nil
                            block(segments[index], next, width: width)
                        }
                    }
                }
                .frame(height: 4 * rowHeight)
                .directionDetailReveal()
                .accessibilityHidden(true)
                HStack(spacing: 0) {
                    ForEach(data.night.ticks.indices, id: \.self) { index in
                        if index > 0 { Spacer(minLength: 0) }
                        if !typeSize.isAccessibilitySize || index == 0 || index == data.night.ticks.count-1 {
                            Text(String(Format.clock(data.night.ticks[index]))).directionText(.smallMedium)
                        }
                    }
                }
                .foregroundStyle(DirectionColor.muted)
            }
        }
    }

    private func center(_ stage: DirectionSleepStage) -> CGFloat { (CGFloat(stage.rawValue) + 0.5) * rowHeight }

    private func block(_ current: DirectionStageStart, _ next: DirectionStageStart?, width: CGFloat) -> some View {
        let scale = width / DirectionTodayMetrics.plotWidth
        let end = current.end ?? next?.start ?? DirectionTodayMetrics.plotWidth
        let y = center(current.stage)
        let h = rowHeight * 0.56
        return ZStack(alignment: .topLeading) {
            if let next, abs(end - next.start) < 0.001 {
                let other = center(next.stage)
                Rectangle().fill(DirectionNightStageColors.light.opacity(0.55))
                    .frame(width: 2, height: abs(y - other))
                    .offset(x: end*scale - 1, y: min(y, other))
            }
            RoundedRectangle(cornerRadius: 2).fill(current.stage.detailTint)
                .frame(width: max(0, (end - current.start)*scale), height: h)
                .offset(x: current.start*scale, y: y - h/2)
        }
        .opacity(selected == nil || selected == current.stage ? 1 : 0.12)
    }
}

#if DEBUG
#Preview("Phases") {
    DirectionSleepPhases(data: DirectionDeviceFixtures.device.sleepData).directionPresented()
}
#endif
