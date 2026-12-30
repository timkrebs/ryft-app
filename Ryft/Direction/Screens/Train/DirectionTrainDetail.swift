import Charts
import SwiftUI

/// The selected item owns the page, its accessibility identifiers and every action.
struct DirectionTrainDetail: View {
    struct Metric: Identifiable {
        let id: String
        let label: String
        let value: String
        var unit: String?
        var spoken: String?

        var icon: DirectionIcon {
            switch id {
            case "duration", "elapsed", "pauses": .clock
            case "distance": .run
            case "pace", "speed", "effort": .gauge
            case "ascent": .mountain
            case "energy": .flame
            case "averageHR", "maxHR": .heart
            case "sets", "volume": .dumbbell
            default: .bolt
            }
        }
    }

    struct Link {
        let id: String
        let title: Text
        var subtitle: String?
        var icon: DirectionIcon?
        let open: () -> Void
    }

    struct Line: Identifiable {
        let id: String
        let label: String
        let value: String
        let spoken: String
        var share: Double?
        var position: String?
        var record = false
    }

    struct Grouping: Identifiable {
        let id: String
        var title: Text?
        var count: String?
        var link: Link?
        var message: String?
        var lines: [Line] = []
        var collapsed: (count: Int, label: Text)?
    }

    struct Curve {
        struct Point {
            let time: Date
            let value: Double
        }

        let title: String
        let points: [Point]
        let domain: ClosedRange<Double>
        let spoken: String
        let unit: String
        var byDay = false
    }

    struct Rating {
        let value: Double?
        let prompt: String?
        let saving: Bool
        let error: String?
        let save: (Int) -> Void
        let clear: () -> Void
    }

    let prefix: String
    let title: String
    var section: Text?
    var subtitle: String?
    var spokenSubtitle: String?
    var score: String?
    var caption: String?
    var spokenScore: String?
    var source: String?
    var strain: Metric?
    var strainNote: String?
    var zones: [Line] = []
    var retry: (() -> Void)?
    var notice: String?
    var loading = false
    var rating: Rating?
    var links: [Link] = []
    var metrics: [Metric] = []
    var trainingImpulse: Metric?
    var curve: Curve?
    var groups: [Grouping] = []
    var actions: [Link] = []
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var size
    @ScaledMetric(relativeTo: .body) private var backSize = DirectionHeight.hitArea
    @State private var selectedTime: Date?
    @State private var expanded = Set<String>()

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                if let section {
                    section.directionText(.titleSheet)
                        .padding(.horizontal, DirectionHeight.hitArea + DirectionSpacing.controlPadding)
                }
                DirectionCircleButton(.left, label: "back", backdrop: DirectionColor.cloud) { dismiss() }
                    .environment(\.directionSheetHitArea, max(DirectionHeight.hitArea, min(backSize, DirectionHeight.hitArea + 8)))
                    .accessibilityIdentifier("\(prefix).back")
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, DirectionSpacing.controlPadding)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                    heading
                    if let notice, let retry {
                        DirectionEmptyState(title: Text("couldn_t_load_this_page", tableName: "Direction"), message: Text(String(notice)),
                                            icon: .info, layout: .error, action: ("try_again", retry))
                    } else if let notice {
                        message(notice)
                    }
                    if caption != nil || score != nil { summary }
                    if !metrics.isEmpty { metricGrid }
                    if loading { placeholders }
                    if curve != nil || !zones.isEmpty { chart }
                    if let strain { tile(strain) }
                    if let strainNote {
                        DirectionCard {
                            DirectionSettingsRow(text: Text(String(strainNote)), icon: .heart, accessory: .readout)
                        }
                    }
                    if let source, caption == nil, score == nil {
                        DirectionCard { DirectionSettingsRow(text: Text(String(source)), icon: .watch, accessory: .readout) }
                    }
                    if let trainingImpulse { tile(trainingImpulse) }
                    linkCards(links)
                    if let rating { effort(rating) }
                    ForEach(groups) { group in groupCard(group) }
                    linkCards(actions)
                }
                .padding(.horizontal, DirectionSpacing.cardPadding)
                .padding(.bottom, DirectionSpacing.titlePadding)
            }
        }
        .foregroundStyle(DirectionColor.carbon)
        .background(DirectionColor.cloud.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .background { DirectionBackSwipe().allowsHitTesting(false) }
        .directionEscape { dismiss() }
    }

    private var heading: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(String(title)).directionText(.titleLarge)
            if let subtitle { message(subtitle) }
        }
        .padding(8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(String(title)))
        .accessibilityValue(Text(String(spokenSubtitle ?? subtitle ?? "")))
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier("\(prefix).header")
    }

    private var summary: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 6) {
                if let score {
                    Text(String(score)).directionText(.scoreL).monospacedDigit()
                        .accessibilityLabel(Text(String(spokenScore ?? score)))
                }
                if let caption { Text(String(caption)).directionText(.bodyMMedium) }
                if let source { message(source) }
            }
            .padding(DirectionDetailMetrics.cardInset)
        }
    }

    private func effort(_ rating: Rating) -> some View {
        VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
            let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
            layout {
                Text(DirectionEffort.question, tableName: "Direction").directionText(.cardTitle)
                if !size.isAccessibilitySize { Spacer() }
                if let value = rating.value {
                    Text(String(value.formatted())).directionText(.bodyMStrong)
                    Button { rating.clear() } label: {
                        Text("activity_clear", tableName: "Direction").directionText(.labelStrong)
                            .frame(minWidth: DirectionHeight.hitArea, minHeight: DirectionHeight.hitArea)
                    }
                }
            }
            .padding(.horizontal, DirectionSpacing.controlPadding)
            if let prompt = rating.prompt { message(prompt).padding(.horizontal, DirectionSpacing.controlPadding) }
            DirectionEffortScale(value: rating.value, range: 1...10, commitOnRelease: true, choose: rating.save)
            if let error = rating.error { message(error).padding(.horizontal, DirectionSpacing.controlPadding) }
        }
        .disabled(rating.saving)
    }

    private var placeholders: some View {
        VStack(spacing: DirectionSpacing.cardGap) {
            ForEach(0..<2, id: \.self) { _ in
                HStack(spacing: DirectionSpacing.cardGap) {
                    skeleton
                    skeleton
                }
            }
            skeleton
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("live_loading", tableName: "Direction"))
    }

    private var skeleton: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.metricLineGap) {
                Capsule().fill(DirectionColor.hairline).frame(width: 72, height: 12)
                Capsule().fill(DirectionColor.hairline).frame(width: 48, height: 16)
            }.padding(DirectionSpacing.cardPadding)
                .frame(minHeight: DirectionSurfaceMetrics.metricHeight)
        }
    }

    private var metricGrid: some View {
        let count = size.isAccessibilitySize ? 1 : 2
        return VStack(spacing: DirectionSpacing.cardGap) {
            ForEach(Array(stride(from: 0, to: metrics.count, by: count)), id: \.self) { start in
                HStack(alignment: .top, spacing: DirectionSpacing.cardGap) {
                    ForEach(metrics[start..<min(start + count, metrics.count)]) { metric in tile(metric) }
                }
            }
        }
    }

    private func tile(_ metric: Metric) -> some View {
        DirectionMetricTile(text: Text(String(metric.label)), icon: metric.icon, value: metric.value, unit: metric.unit ?? "")
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(String(metric.label)))
            .accessibilityValue(Text(String(metric.spoken ?? [metric.value, metric.unit].compactMap { $0 }.joined(separator: " "))))
            .accessibilityIdentifier("\(prefix).stat.\(metric.id)")
    }

    private func linkCards(_ items: [Link]) -> some View {
        ForEach(items, id: \.id) { link in DirectionCard { row(link) } }
    }

    private func row(_ link: Link) -> some View {
        DirectionSettingsRow(text: link.title, icon: link.icon, subtitle: link.subtitle, accessory: .chevron(link.open))
            .accessibilityIdentifier(link.id)
    }

    private func message(_ text: String) -> some View {
        Text(String(text)).directionText(.label).foregroundStyle(DirectionColor.muted)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func groupCard(_ group: Grouping) -> some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                if let link = group.link {
                    Button(action: link.open) {
                        HStack {
                            link.title.directionText(.bodyMMedium).multilineTextAlignment(.leading)
                            Spacer()
                            if let count = group.count { message(count) }
                        }
                        .frame(minHeight: DirectionHeight.hitArea).contentShape(Rectangle())
                        .padding(.horizontal, DirectionDetailMetrics.cardInset)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier(link.id)
                }
                VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                    if let title = group.title { title.directionText(.cardTitle).accessibilityAddTraits(.isHeader) }
                    if let text = group.message { Text(String(text)).directionText(.bodyM) }
                    let limit = expanded.contains(group.id) ? nil : group.collapsed
                    ForEach(group.lines.prefix(limit?.count ?? group.lines.count)) { line in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                if group.id == "records" {
                                    DirectionIconView(.star, size: DirectionSurfaceMetrics.smallIcon)
                                        .padding(6).background(DirectionColor.cloud, in: RoundedRectangle(cornerRadius: 8))
                                }
                                if let position = line.position {
                                    Text(String(position)).directionText(.captionStrong)
                                        .frame(minWidth: 24, minHeight: 24).background(DirectionColor.cloud, in: Circle())
                                }
                                lineContent(line)
                                if line.record {
                                    DirectionIconView(.star, size: DirectionSurfaceMetrics.smallIcon)
                                        .padding(4).background(DirectionColor.volt, in: Capsule())
                                }
                            }
                            if let share = line.share {
                                GeometryReader { proxy in
                                    Capsule().fill(DirectionColor.cloud).overlay(alignment: .leading) {
                                        Capsule().fill(DirectionColor.strain).frame(width: proxy.size.width * min(1, max(0, share)))
                                    }
                                }
                                .frame(height: DirectionTrainMetrics.trackHeight)
                            }
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(Text(String(line.spoken)))
                    }
                    if let limit {
                        Button { expanded.insert(group.id) } label: {
                            limit.label.directionText(.button).frame(minHeight: DirectionHeight.hitArea)
                        }
                    }
                }
                .padding(.horizontal, DirectionDetailMetrics.cardInset)
                .padding(.top, group.link == nil ? DirectionDetailMetrics.cardInset : 0)
                .padding(.bottom, DirectionDetailMetrics.cardInset)
            }
        }
    }

    private func lineContent(_ line: Line) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                Text(String(line.label)).fixedSize()
                Spacer()
                Text(String(line.value)).fixedSize()
            }
            VStack(alignment: .leading) {
                Text(String(line.label))
                Text(String(line.value))
            }
        }
        .directionText(.bodyM).monospacedDigit()
    }

    private func axisLabel(_ date: Date, byDay: Bool) -> Text {
        let label = byDay ? date.formatted(date: .abbreviated, time: .omitted) : date.formatted(date: .omitted, time: .shortened)
        return Text(String(label))
    }

    private var chart: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                if let curve { trace(curve) }
                if !zones.isEmpty {
                    if curve == nil { Text("time_in_heart_rate_zones", tableName: "Direction").directionText(.cardTitle) }
                    let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout())
                    layout {
                        ForEach(zones) { zone in
                            VStack(spacing: 4) {
                                Capsule().fill(zone.share == 1 ? DirectionColor.strain : DirectionColor.cloud)
                                    .frame(height: DirectionTrainMetrics.trackHeight)
                                Text(String(zone.label)).directionText(.smallMedium)
                                Text(String(zone.value)).directionText(.small).foregroundStyle(DirectionColor.muted)
                            }
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(Text(String(zone.spoken)))
                        }
                    }
                }
            }
            .padding(DirectionDetailMetrics.cardInset)
        }
    }

    @ViewBuilder private func trace(_ curve: Curve) -> some View {
        Text(String(curve.title)).directionText(.cardTitle)
        if let selectedTime, let point = curve.points.min(by: {
            abs($0.time.timeIntervalSince(selectedTime)) < abs($1.time.timeIntervalSince(selectedTime))
        }) {
            let date = curve.byDay ? point.time.formatted(date: .abbreviated, time: .omitted) : point.time.formatted(date: .omitted, time: .shortened)
            Text(String("\(date) · \(point.value.formatted()) \(curve.unit)"))
                .directionText(.labelStrong)
        }
        Chart {
            ForEach(curve.points, id: \.time) { point in
                AreaMark(x: .value("", point.time), yStart: .value(curve.unit, curve.domain.lowerBound),
                         yEnd: .value(curve.unit, point.value))
                    .foregroundStyle(DirectionColor.workoutHeartRateTraceFill)
                    .accessibilityHidden(true)
                LineMark(x: .value("", point.time), y: .value(curve.unit, point.value))
                    .foregroundStyle(DirectionColor.strain)
            }
            if let selectedTime { RuleMark(x: .value("", selectedTime)).foregroundStyle(DirectionColor.carbon) }
        }
        .chartYScale(domain: curve.domain)
        .chartXAxis(.hidden)
        .chartXSelection(value: $selectedTime)
        .frame(height: 100)
        .accessibilityLabel(Text(String(curve.title)))
        .accessibilityValue(Text(String(curve.spoken)))
        if let first = curve.points.first, let last = curve.points.last {
            let start = axisLabel(first.time, byDay: curve.byDay)
            let end = axisLabel(last.time, byDay: curve.byDay)
            ViewThatFits(in: .horizontal) {
                HStack {
                    start.fixedSize()
                    Spacer()
                    end.fixedSize()
                }
                VStack(alignment: .leading) {
                    start
                    end
                }
            }
            .directionText(.caption)
            .foregroundStyle(DirectionColor.muted)
        }
    }
}

#if DEBUG
#Preview("Train detail") {
    DirectionTrainDetail(prefix: "workout", title: "Run", subtitle: "Wed, Dec 23 · 06:40–07:32", score: "12.4",
                         caption: "Strain · of 21", metrics: [.init(id: "duration", label: "Duration", value: "52", unit: "min")])
        .directionPresented()
}
#endif
