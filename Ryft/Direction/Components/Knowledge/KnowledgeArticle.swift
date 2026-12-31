import SwiftUI

struct KnowledgeLibrary: View {
    let close: () -> Void

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 10) {
                Text("learn_all", tableName: "Direction").directionText(.titleLarge)
                    .accessibilityAddTraits(.isHeader)
                ForEach(KnowledgeTopic.groups, id: \.name) { group in
                    KnowledgeCopy.label("group_" + group.name)
                        .directionText(.titleSection).accessibilityAddTraits(.isHeader).padding(.top, 8)
                    links(group.topics)
                }
            }
            .padding(14)
        }
        .modifier(KnowledgePage(close: close))
    }

    private func links(_ topics: [KnowledgeTopic]) -> some View {
        ForEach(topics) { topic in
            NavigationLink(value: topic) { KnowledgeCard(topic: topic) }
                .buttonStyle(DirectionPressStyle())
                .accessibilityIdentifier("knowledge.library." + topic.id)
        }
    }
}

private struct KnowledgePage: ViewModifier {
    let close: () -> Void

    func body(content: Content) -> some View {
        content
            .foregroundStyle(DirectionColor.carbon)
            .background(DirectionColor.cloud)
            .navigationTitle(Text("learn_brand", tableName: "Direction"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { close() } label: { DirectionIconView(.x, size: 18).frame(width: 44, height: 44) }
                        .accessibilityLabel(Text("learn_close", tableName: "Direction"))
                        .accessibilityIdentifier("knowledge.close")
                }
            }
    }
}

struct KnowledgeArticle: View {
    let topic: KnowledgeTopic
    let close: () -> Void
    @Environment(\.locale) private var locale
    @Environment(\.knowledgeReferenceAction) private var referenceAction
    @State private var choice = 0

    private var illustration: String {
        switch topic {
        case .meal: "meal" + String(choice)
        case .training: [KnowledgeTopic.recovery, .training, .sleep][choice].id
        default: topic.id
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                KnowledgeArt(name: illustration)
                    .aspectRatio(2.2, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                VStack(alignment: .leading, spacing: 6) {
                    Text("learn_read", tableName: "Direction")
                        .directionText(.smallStrong).foregroundStyle(DirectionColor.muted)
                    let title = DirectionUnwiredNotice.localized(topic.key("heading"), locale: locale)
                    Text(String(DirectionIntro.hyphenatable(title, locale: locale))).directionText(.titleSheet)
                        .accessibilityLabel(Text(String(title)))
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("knowledge.article." + topic.id)
                    copy("lead").directionText(.bodyLParagraph)
                }
                .padding(.horizontal, 6)
                if let example = KnowledgeExample.Kind(topic) {
                    KnowledgeExample(kind: example, selection: $choice)
                }
                VStack(alignment: .leading, spacing: 8) {
                    copy("why").directionText(.headline).accessibilityAddTraits(.isHeader)
                    copy("body").directionText(.bodyLParagraph)
                    copy("how").directionText(.headline).padding(.top, 10).accessibilityAddTraits(.isHeader)
                    copy("hint").directionText(.bodyLParagraph)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16).background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 22))
                sources
                Text("learn_related", tableName: "Direction")
                    .directionText(.titleSection).accessibilityAddTraits(.isHeader)
                ForEach(topic.related) { next in
                    NavigationLink(value: next) { KnowledgeCard(topic: next) }
                        .buttonStyle(DirectionPressStyle())
                        .accessibilityIdentifier("knowledge.related." + next.id)
                }
            }
            .padding(14)
        }
        .modifier(KnowledgePage(close: close))
    }

    private func copy(_ field: String) -> Text {
        Text(LocalizedStringKey(topic.key(field)), tableName: "Direction")
    }

    @ViewBuilder private var sources: some View {
        Text("learn_sources", tableName: "Direction")
            .directionText(.titleSection).accessibilityAddTraits(.isHeader)
        VStack(alignment: .leading, spacing: 4) {
            if topic == .recovery || topic == .receipt || topic == .week {
                Text(topic == .recovery ? "learn_source_score" : "learn_source_app", tableName: "Direction")
                    .directionText(.caption).foregroundStyle(DirectionColor.muted)
            }
            ForEach(topic.references) { reference in
                if let referenceAction {
                    Button { referenceAction.didSelect(reference) } label: {
                        HStack {
                            Text(LocalizedStringKey(reference.key), tableName: "Direction")
                                .directionText(.labelStrong).multilineTextAlignment(.leading)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            DirectionIconView(.right, size: 14)
                        }.frame(minHeight: 44).contentShape(Rectangle())
                    }
                    .buttonStyle(DirectionPressStyle())
                    .accessibilityAddTraits(.isLink)
                    .accessibilityIdentifier("knowledge.source." + reference.id)
                } else {
                    Text(LocalizedStringKey(reference.key), tableName: "Direction")
                        .directionText(.labelStrong)
                }
            }
        }
        .padding(16).background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 22))
    }
}

#Preview("All topics") {
    NavigationStack { KnowledgeLibrary {} }.directionPresented()
}

#Preview("Recovery · large type") {
    NavigationStack { KnowledgeArticle(topic: .recovery) {} }.dynamicTypeSize(.accessibility2).directionPresented()
}
