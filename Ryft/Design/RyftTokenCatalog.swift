#if DEBUG
import SwiftUI

struct RyftSwatchCatalog: View {
    private struct Swatch {
        let name: String
        let variable: String
        let hex: String
        let color: Color
        var sampleInk: Color?
    }

    private static let neutrals: [Swatch] = [
        Swatch(name: "paper", variable: "base/paper", hex: "#FFFFFF", color: Theme.Ryft.paper),
        Swatch(name: "panel", variable: "base/panel", hex: "#F0F5EF", color: Theme.Ryft.panel),
        Swatch(name: "line", variable: "base/line", hex: "#CDD7CD", color: Theme.Ryft.line),
        Swatch(name: "ink", variable: "base/ink", hex: "#101611", color: Theme.Ryft.ink),
        Swatch(name: "muted", variable: "base/muted", hex: "#505B52", color: Theme.Ryft.muted),
        Swatch(name: "forest", variable: "base/forest", hex: "#154E42", color: Theme.Ryft.forest),
    ]

    private struct TopicSwatches {
        let topic: RyftTopic
        let name: String
        let primaryHex: String
        let tintHex: String

        var primary: Swatch {
            Swatch(name: name + "Primary", variable: "topic/\(name)/primary", hex: primaryHex, color: Theme.Ryft.primary(topic))
        }

        var tint: Swatch {
            Swatch(name: name + "Tint", variable: "topic/\(name)/tint", hex: tintHex, color: Theme.Ryft.tint(topic), sampleInk: Theme.Ryft.textOnTint(topic))
        }
    }

    private static let topics = [
        TopicSwatches(topic: .recovery, name: "recovery", primaryHex: "#5CC68B", tintHex: "#BDF2C5"),
        TopicSwatches(topic: .sleep, name: "sleep", primaryHex: "#B0CDF0", tintHex: "#C6E4FF"),
        TopicSwatches(topic: .strain, name: "strain", primaryHex: "#EDAC65", tintHex: "#FFDDB0"),
        TopicSwatches(topic: .workouts, name: "workouts", primaryHex: "#B99BEA", tintHex: "#E5D5FF"),
        TopicSwatches(topic: .nutrition, name: "nutrition", primaryHex: "#E097BC", tintHex: "#FFDAEA"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Ryft.space(3)) {
            title("Neutrals")
            ForEach(Self.neutrals, id: \.name) { swatch($0) }
            title("Topics")
            ForEach(Self.topics, id: \.topic) { pair in
                HStack(alignment: .top, spacing: Theme.Ryft.space(2)) {
                    swatch(pair.primary)
                    swatch(pair.tint)
                }
            }
            title("Muscle states")
            muscle("Recovered", .fresh, topic: .recovery)
            muscle("Recovering", .recovering, topic: .workouts)
            muscle("Fatigued", .fatigued, topic: .strain)
        }
        .foregroundStyle(Theme.Ryft.ink)
    }

    private func title(_ text: String) -> some View {
        Text(verbatim: text)
            .ryftType(.headingSmall)
            .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder private func muscle(_ label: String, _ state: FreshnessState, topic: RyftTopic) -> some View {
        if let source = Self.topics.first(where: { $0.topic == topic })?.primary {
            swatch(Swatch(name: source.name, variable: source.variable, hex: source.hex, color: Theme.Ryft.muscle(state)), label: label)
        }
    }

    /// The colour square beside its names, so the whole palette fits on about one screen.
    private func swatch(_ item: Swatch, label: String? = nil) -> some View {
        HStack(alignment: .top, spacing: Theme.Ryft.space(2)) {
            ZStack {
                if let ink = item.sampleInk {
                    Text(verbatim: "Aa 72").ryftType(.utility).foregroundStyle(ink)
                        .fixedSize()
                        .padding(Theme.Ryft.grid)
                }
            }
            .frame(minWidth: Theme.Ryft.space(11), minHeight: Theme.Ryft.space(11))
            .background(item.color)
            .overlay(Rectangle().strokeBorder(Theme.Ryft.ink, lineWidth: Theme.Ryft.lineWidth))
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Theme.Ryft.space(1)) {
                if let label { Text(verbatim: label).ryftType(.cardTitle) }
                Text(verbatim: item.name).ryftType(.bodySmall)
                Text(verbatim: "\(item.variable)\n\(item.hex)").ryftType(.utility).foregroundStyle(Theme.Ryft.muted)
            }
        }
        .padding(Theme.Ryft.space(2))
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(Rectangle().strokeBorder(Theme.Ryft.line, lineWidth: Theme.Ryft.lineWidth))
        .accessibilityElement(children: .combine)
    }
}

struct RyftTypeScale: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Ryft.space(3)) {
            Text(verbatim: "Type scale").ryftType(.headingSmall).accessibilityAddTraits(.isHeader)
            ForEach(RyftType.allCases, id: \.self) { type in
                VStack(alignment: .leading, spacing: Theme.Ryft.space(1)) {
                    Text(verbatim: type.example.sample).ryftType(type)
                    Text(verbatim: type.specLine).ryftType(.utility).foregroundStyle(Theme.Ryft.muted)
                }
                .padding(Theme.Ryft.space(2))
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay(Rectangle().strokeBorder(Theme.Ryft.line, lineWidth: Theme.Ryft.lineWidth))
                .accessibilityElement(children: .combine)
            }
            HStack(alignment: .firstTextBaseline, spacing: Theme.Ryft.space(1)) {
                Text(verbatim: "HRV").ryftType(.utilityCaps)
                Text(verbatim: "ms").ryftType(.utility)
            }
            .accessibilityElement(children: .combine)
            Text(verbatim: "Erholung · Schlaf · Belastung — Größe, Übung, Äpfel").ryftType(.body)
        }
        .foregroundStyle(Theme.Ryft.ink)
    }
}

private extension RyftType {
    var example: (name: String, sample: String) {
        switch self {
        case .hero: ("Hero", "72")
        case .heroSmall: ("Hero", "8:14")
        case .heading: ("Heading", "Today")
        case .headingSmall: ("Heading", "Sleep")
        case .cardTitle: ("Card Title", "Recovery")
        case .wordmark: ("Wordmark", "ryft")
        case .body: ("Body", "Your recovery is moderate. Take it easy this morning.")
        case .bodySmall: ("Body Small", "Based on HRV, resting heart rate and sleep.")
        case .button: ("Button", "Continue")
        case .utility: ("Utility", "62 ms · 54 bpm · 2,140 kcal · 7 h 32 min")
        case .utilityCaps: ("Utility Caps", "Recovery")
        case .micro: ("Micro", "Nutrition · Journal")
        }
    }

    var specLine: String {
        let familyName = family == .inter ? "Inter" : "IBM Plex Mono"
        let weightName = weight == .regular ? "Regular" : weight == .medium ? "Medium" : "SemiBold"
        let sign = trackingPercent < 0 ? "−" : trackingPercent > 0 ? "+" : ""
        let tracking = "\(sign)\(Int((abs(trackingPercent) * 100).rounded())) %"
        let height = String(format: "%.2f", Double(lineHeight))
        return "\(example.name) \(Int(size)) · \(familyName) \(weightName) \(Int(size)) / \(height) · \(tracking) · \(postScriptName)"
    }
}

#Preview("Ryft · swatches") {
    ScrollView { RyftSwatchCatalog().padding(Theme.Ryft.screenPadding) }.ryftDesignPreview()
}

#Preview("Ryft · type scale") {
    ScrollView { RyftTypeScale().padding(Theme.Ryft.screenPadding) }.ryftDesignPreview()
}

#Preview("Ryft · type scale · AX3") {
    ScrollView { RyftTypeScale().padding(Theme.Ryft.screenPadding) }.ryftDesignPreview()
        .dynamicTypeSize(.accessibility3)
}
#endif
