import SwiftUI

enum KnowledgeCopy {
    static func label(_ suffix: String) -> Text {
        let key = "learn_" + suffix
        return Text(LocalizedStringKey(key), tableName: "Direction")
    }
}

/// A section owns only its sheet and reading preferences for this visit.
/// Metric tiles, the profile avatar and the sync control keep their usual actions.
struct KnowledgeSection: View {
    enum Context {
        case today(neutralArc: Bool), health(DirectionFocusMetric), training, fuel, devices

        var heading: LocalizedStringKey {
            switch self {
            case .today: "learn_today"
            case .health: "learn_health"
            case .training: "learn_training"
            case .fuel: "learn_fuel"
            case .devices: "learn_devices"
            }
        }

        func topics(strength: Bool) -> [KnowledgeTopic] {
            switch self {
            case .today: [.recovery, .training, .week]
            case let .health(metric): KnowledgeTopic.forMetric(metric)
            case .training: strength ? [.strength, .protein, .training] : [.training, .load, .meal]
            case .fuel: [.protein, .carbs, .fat, .meal, .water]
            case .devices: [.receipt, .week]
            }
        }
    }

    private enum Page: Identifiable {
        case all, article(KnowledgeTopic)

        var id: String {
            switch self {
            case .all: "all"
            case let .article(topic): topic.id
            }
        }
    }

    let context: Context
    @Environment(\.dynamicTypeSize) private var size
    @State private var page: Page?
    @State private var category = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            let layout = size >= .xxLarge ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
                : AnyLayout(HStackLayout(spacing: 4))
            layout {
                Text(context.heading, tableName: "Direction")
                    .directionText(.titleSection).accessibilityAddTraits(.isHeader)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button { page = .all } label: {
                    HStack(spacing: 4) {
                        Text("learn_all", tableName: "Direction").directionText(.captionStrong)
                        DirectionIconView(.right, size: 12)
                    }.frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(DirectionPressStyle())
                .accessibilityIdentifier("knowledge.all")
            }
            .padding(.horizontal, 6)
            if case .training = context {
                KnowledgeSelector(keys: ["endurance", "weights"], selection: $category)
            }
            ForEach(context.topics(strength: category == 1)) { topic in
                Button { page = .article(topic) } label: {
                    KnowledgeCard(topic: topic, neutralArc: neutralArc)
                }
                .buttonStyle(DirectionPressStyle())
                .accessibilityIdentifier("knowledge.open." + topic.id)
            }
        }
        .foregroundStyle(DirectionColor.carbon)
        .padding(.top, 6)
        .sheet(item: $page) { destination in
            NavigationStack {
                Group {
                    switch destination {
                    case .all: KnowledgeLibrary { page = nil }
                    case let .article(topic): KnowledgeArticle(topic: topic) { page = nil }
                    }
                }
                .navigationDestination(for: KnowledgeTopic.self) { topic in
                    KnowledgeArticle(topic: topic) { page = nil }
                }
            }
            .directionPresented()
        }
    }

    private var neutralArc: Bool {
        if case .today(true) = context { return true }
        return false
    }
}

struct KnowledgeCard: View {
    let topic: KnowledgeTopic
    var neutralArc = false
    @Environment(\.dynamicTypeSize) private var size

    private var stacked: Bool { size >= .xxLarge }

    var body: some View {
        VStack(spacing: 0) {
            if stacked { KnowledgeArt(name: topic.id).frame(height: 126) }
            HStack(spacing: 6) {
                VStack(alignment: .leading, spacing: 5) {
                    let field = topic == .recovery && !neutralArc ? "heading" : "title"
                    Text(LocalizedStringKey(topic.key(field)), tableName: "Direction").directionText(.bodyMStrong)
                    Text(LocalizedStringKey(topic.key("tease")), tableName: "Direction")
                        .directionText(.caption).foregroundStyle(DirectionColor.muted)
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                DirectionIconView(.right, size: 13).foregroundStyle(DirectionColor.muted)
            }
            .padding(12)
            .padding(.leading, stacked ? 0 : 106)
            .frame(minHeight: 102)
            .background(alignment: .leading) {
                if !stacked { KnowledgeArt(name: topic.id).frame(width: 106) }
            }
        }
        .background(DirectionColor.pure)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .foregroundStyle(DirectionColor.carbon)
        .multilineTextAlignment(.leading)
        .accessibilityElement(children: .combine)
    }
}

struct KnowledgeArt: View {
    let name: String

    var body: some View {
        Color.clear.overlay {
            Image("Learn-" + name).resizable().scaledToFill()
        }.clipped().accessibilityHidden(true)
    }
}

struct KnowledgeSelector: View {
    let keys: [String]
    @Binding var selection: Int

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 0) { options }
            VStack(spacing: 0) { options }
        }
        .padding(3)
        .background(DirectionColor.hairline, in: RoundedRectangle(cornerRadius: 13))
    }

    private var options: some View {
        ForEach(keys.indices, id: \.self) { index in
            Button { selection = index } label: {
                KnowledgeCopy.label(keys[index])
                    .directionText(.captionStrong).multilineTextAlignment(.center)
                    .padding(.horizontal, 7).frame(maxWidth: .infinity, minHeight: 44)
                    .background(index == selection ? DirectionColor.pure : .clear, in: RoundedRectangle(cornerRadius: 10))
                    .contentShape(Rectangle())
            }
            .accessibilityAddTraits(index == selection ? .isSelected : [])
            .accessibilityIdentifier("knowledge.pick." + keys[index])
            .buttonStyle(DirectionPressStyle())
        }
    }
}

#Preview("Topics and illustrations") {
    ScrollView {
        KnowledgeSection(context: .health(.hrv))
        KnowledgeSection(context: .training)
    }
    .padding(.horizontal, 14).background(DirectionColor.cloud).directionPresented()
}
