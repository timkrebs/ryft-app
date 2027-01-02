#if DEBUG
import SwiftUI

struct RitualAlbum: View {
    let input: RitualInput
    let send: @MainActor (RitualAction) async -> Bool
    @State private var selection: UUID?
    @State private var deletion: UUID?
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size
    private var motion = DirectionLoadingMotion()
    private var reduceMotion: Bool { motion.paused || input.paused }

    private var index: Int { input.album.firstIndex { $0.id == selection } ?? 0 }

    var body: some View {
        ScrollView {
            if input.album.isEmpty {
                VStack(spacing: 18) {
                    RitualArtwork(kind: input.kind, level: input.level, part: .discovery, period: .morning, scene: .today,
                                  framing: .photo).aspectRatio(1.32, contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: DirectionRadius.card))
                    Text("rit_empty", tableName: "Direction").directionText(.titleSection)
                    Text("rit_empty_hint", tableName: "Direction").directionText(.bodyM)
                }.padding(18)
            } else {
                let item = input.album[index]
                VStack(spacing: 14) {
                    photo(item)
                        .aspectRatio(1.26, contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: DirectionRadius.field))
                        .gesture(DragGesture(minimumDistance: 28).onEnded { value in
                            let delta = value.translation
                            if abs(delta.width) > abs(delta.height) { move(delta.width < 0 ? 1 : -1) }
                        })
                    Text(String(DirectionDetailFormat.text("rit_photo_by", locale: locale, item.kind.name,
                            item.date.formatted(Date.FormatStyle(locale: locale).day().month(.wide).year()), item.level)))
                        .directionText(.captionStrong).foregroundStyle(DirectionColor.muted)
                    Text(String(DirectionDetailFormat.text(item.title, locale: locale))).directionText(.titleSheet)
                    Text(String(DirectionDetailFormat.text(item.caption, locale: locale))).directionText(.bodyL)
                    controls(item)
                }
                .multilineTextAlignment(.center).padding(14)
                .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: DirectionRadius.card))
                .id(item.id).transition(.opacity)
                .padding(.horizontal, 16)
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.28), value: item.id)
                strip(item.id)
            }
        }
        .padding(.top, size.isAccessibilitySize ? 100 : 60)
        .task { if input.unread { _ = await send(.read) } }
        .alert(Text("rit_delete_title", tableName: "Direction"), isPresented: Binding(
            get: { deletion != nil }, set: { if !$0 { deletion = nil } }
        ), presenting: deletion) { id in
            Button(role: .destructive) {
                let next = input.album.indices.contains(index + 1) ? input.album[index + 1].id : input.album.dropLast().last?.id
                Task { if await send(.delete(id)) { selection = next } }
            } label: { Text("rit_delete", tableName: "Direction") }
            Button(role: .cancel, action: {}) { Text("rit_cancel", tableName: "Direction") }
        }
    }

    private func move(_ step: Int) {
        let target = index + step
        if input.album.indices.contains(target) { selection = input.album[target].id }
    }

    private func photo(_ item: RitualMemory) -> some View {
        let period: RitualPart = switch item.part {
        case .discovery, .stars: .stars
        case .reflection: .reflection
        case .morning: .morning
        default: .water
        }
        return RitualArtwork(kind: item.kind, level: item.level, part: item.part, period: period,
                             scene: item.part.scene, framing: .photo, named: item.part == .discovery,
                             stars: item.part == .stars, second: item.second, finished: true)
    }

    private func controls(_ item: RitualMemory) -> some View {
        HStack(spacing: 4) {
            Button { move(-1) } label: { DirectionIconView(.left).frame(width: 44, height: 44) }
                .accessibilityLabel(Text("rit_prev", tableName: "Direction")).disabled(index == 0)
                .opacity(index == 0 ? 0.35 : 1)
            Text(String(DirectionDetailFormat.text("rit_count", locale: locale, index + 1, input.album.count)))
                .directionText(.captionStrong)
            Button { move(1) } label: { DirectionIconView(.right).frame(width: 44, height: 44) }
                .accessibilityLabel(Text("rit_next", tableName: "Direction")).disabled(index + 1 >= input.album.count)
                .opacity(index + 1 >= input.album.count ? 0.35 : 1)
            Spacer(minLength: 0)
            Button { Task { _ = await send(.favorite(item.id)) } } label: {
                DirectionIconView(.heart).frame(width: 44, height: 44)
                    .background(item.favorite ? DirectionColor.volt : DirectionColor.cloud, in: Circle())
            }
            .accessibilityLabel(Text("rit_favorite", tableName: "Direction"))
            .accessibilityAddTraits(item.favorite ? .isSelected : []).accessibilityIdentifier("ritual.favorite")
            Button { deletion = item.id } label: { DirectionIconView(.trash).frame(width: 44, height: 44) }
                .accessibilityLabel(Text("rit_delete", tableName: "Direction")).accessibilityIdentifier("ritual.delete")
        }
    }

    private func strip(_ current: UUID) -> some View {
        ScrollViewReader { reader in
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 10) {
                    ForEach(input.album) { item in
                        Button { selection = item.id } label: {
                            photo(item).frame(width: 78, height: 76)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay {
                                    if item.id == current {
                                        RoundedRectangle(cornerRadius: 12).strokeBorder(DirectionColor.crewInk, lineWidth: 2)
                                    }
                                }
                                .overlay(alignment: .topLeading) {
                                    if item.favorite {
                                        DirectionIconView(.heart, size: 14).padding(4).background(DirectionColor.volt, in: Circle()).padding(4)
                                    }
                                }
                        }
                        .id(item.id)
                        .accessibilityLabel(Text(String(DirectionDetailFormat.text(item.title, locale: locale))))
                        .accessibilityAddTraits(item.id == current ? .isSelected : [])
                    }
                }.padding(16)
            }.onChange(of: current) { _, value in reader.scrollTo(value, anchor: .center) }
        }
    }
}

#Preview {
    RitualAlbum(input: .example) { _ in true }.directionPresented()
}
#endif
