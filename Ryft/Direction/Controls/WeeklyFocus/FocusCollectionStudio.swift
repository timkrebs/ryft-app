#if DEBUG
import SwiftUI

/// The gallery has a separate fixture from the weekly walkthrough. No defaults or account writes.
struct FocusCollectionStudio: View {
    private typealias FocusMotif = FocusCardChart.FocusMotif
    private enum Page: Hashable {
        case cards, companions, finale, detail(FocusMotif)
    }

    @State private var gallery: FocusGallery
    @State private var page: Page
    @State private var plain = false
    @State private var pulse = 0
    @State private var evolution: CrewAscent?
    @State private var clock = AscentClock()
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let onSelection: ((String?) -> Void)?
    private let start: FocusGallery
    private let outcome: FocusGallery.Outcome

    init(kind: CompanionKind = .pli, total: Int = 2240, selected: String? = "card_24",
         opening: String? = nil, outcome: FocusGallery.Outcome = .saved, scene: Int = 9,
         onSelection: ((String?) -> Void)? = nil) {
        self.onSelection = onSelection
        let baseline = FocusGallery(kind: kind, total: total, selected: selected)
        start = baseline
        self.outcome = outcome
        var sample = baseline
        var target = opening
        switch scene {
        case 10:
            sample.receive(2250)
            target = "card_25"
        case 11:
            sample.receive(2250, restore: true)
            target = "card_28"
        case 12:
            sample = FocusGallery(kind: .pli, total: 2700, selected: "card_28")
        case 13:
            sample = FocusGallery(kind: .pip, total: 3000, selected: "card_29")
        default: break
        }
        _gallery = State(initialValue: sample)
        let card = FocusCardChart.cards.first { $0.id == target }
        _page = State(initialValue: scene == 12 ? .companions : (card.map(Page.detail) ?? .cards))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                switch page {
                case .cards: collection
                case .companions: companions
                case .detail(let card): detail(card)
                case .finale: finale
                }
                feedback
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 14)
            .id(page)
            .transition(.opacity)
        }
        .background(DirectionColor.cloud.ignoresSafeArea())
        .foregroundStyle(DirectionColor.carbon)
        .buttonStyle(DirectionPressStyle())
        .disabled(gallery.pending != nil)
        .animation(reduceMotion ? nil : DirectionMotion.detailProgress, value: page)
        .task(id: gallery.pending?.token) {
            guard let request = gallery.pending else { return }
            do { try await Task.sleep(for: .milliseconds(300)) } catch { return }
            guard request == gallery.pending else { return }
            gallery.finish(request, outcome)
            if gallery.status == .ready {
                onSelection?(gallery.selected)
                navigate(.cards)
            }
        }
        .onDisappear {
            if let request = gallery.pending { gallery.finish(request, .failed) }
        }
    }

    private func navigate(_ next: Page) {
        if case .detail(let card) = page { gallery.seen(card) }
        plain = false
        evolution = nil
        page = next
    }

    private func simulate(_ total: Int, next: Page) {
        let before = gallery.level
        gallery.receive(total)
        navigate(next)
        if let change = CrewAscent(gallery.kind, from: before, to: gallery.level), change.evolves {
            clock = AscentClock()
            evolution = change
        } else {
            pulse += 1
        }
    }

    @ViewBuilder private var feedback: some View {
        switch gallery.status {
        case .ready: EmptyView()
        case .saving: ProgressView()
        case .failed: Text("focus_gallery_error", tableName: "Direction").directionText(.bodyM)
        case .conflict: Text("focus_gallery_conflict", tableName: "Direction").directionText(.bodyM)
        }
    }

    private func name(_ card: FocusMotif) -> String { DirectionDetailFormat.text(card.asset, locale: locale) }

    private func picture(_ card: FocusMotif) -> some View {
        Image(card.asset).resizable().scaledToFill().accessibilityHidden(true)
    }

    @ViewBuilder private var collection: some View {
        HStack {
            DirectionWordmarkView()
            Spacer()
            Button { navigate(.companions) } label: {
                HStack(spacing: 4) {
                    Text("focus_gallery_switch", tableName: "Direction").directionText(.labelStrong)
                    DirectionIconView(.right, size: 14).rotationEffect(.degrees(90))
                }.frame(minHeight: 44)
            }.accessibilityIdentifier("focus.cards.companions")
        }
        hero(gallery.background, profile: true)
        nextCard
        HStack {
            Text("focus_gallery_collection", tableName: "Direction").directionText(.titleSection)
            Spacer()
            Text(String(gallery.available.count) + " / 25").directionText(.captionStrong)
                .padding(8).background(DirectionColor.hairline, in: Capsule())
        }
        let count = size.isAccessibilitySize ? 3 : 5
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(minimum: 44), spacing: 6), count: count), spacing: 6) {
            ForEach(FocusCardChart.cards) { card in thumbnail(card) }
        }
        if onSelection == nil {
            demoActions
            Text("companion_demo", tableName: "Direction").directionText(.caption)
        }
    }

    @ViewBuilder private var demoActions: some View {
        if let next = FocusCardChart.cards.first(where: { $0.level > gallery.level }) {
            if gallery.total == 2240 {
                DirectionPrimaryButton("focus_gallery_simulate") {
                    simulate(next.threshold, next: .detail(next))
                }.accessibilityIdentifier("focus.cards.simulate")
            } else {
                jump(next.level, total: next.threshold, next: .detail(next))
            }
        } else if gallery.level == 29 {
            jump(30, total: 3000, next: .finale)
        } else {
            DirectionPrimaryButton("focus_gallery_restart") { gallery = start }
        }
    }

    private func thumbnail(_ card: FocusMotif) -> some View {
        let locked = card.level > gallery.level
        let active = card == gallery.background
        let fresh = gallery.newCards.contains(card.id)
        let state = locked ? "locked" : (active ? "active" : (fresh ? "new" : "available"))
        let label = DirectionDetailFormat.text("companion_progress", locale: locale, card.level)
        let status = DirectionDetailFormat.text("focus_gallery_" + state, locale: locale, card.level)
        return Button { navigate(.detail(card)) } label: {
            Color.clear.aspectRatio(226.0 / 300, contentMode: .fit)
                .overlay { picture(card) }
                .overlay { if locked { DirectionColor.carbon.opacity(0.55) } }
                .overlay(alignment: .bottomTrailing) {
                    if locked || active {
                        DirectionIconView(locked ? .lock : .check, size: 14)
                            .foregroundStyle(locked ? DirectionColor.pure : DirectionColor.carbon)
                            .padding(4).background(locked ? DirectionColor.carbon : DirectionColor.volt, in: Circle()).padding(4)
                    } else if fresh {
                        Circle().fill(DirectionColor.volt).frame(width: 14, height: 14).padding(5)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay {
                    if active { RoundedRectangle(cornerRadius: 12).strokeBorder(DirectionColor.volt, lineWidth: 3) }
                }
        }
        .accessibilityLabel([name(card), locked ? nil : label, status].compactMap { $0 }.joined(separator: ", "))
        .accessibilityIdentifier("focus.cards." + card.id)
    }

    @ViewBuilder private var nextCard: some View {
        if let next = FocusCardChart.cards.first(where: { $0.level > gallery.level }) {
            Button { navigate(.detail(next)) } label: {
                HStack(spacing: 10) {
                    picture(next).frame(width: 44, height: 54).clipShape(RoundedRectangle(cornerRadius: 10))
                    VStack(alignment: .leading, spacing: 5) {
                        ViewThatFits(in: .horizontal) {
                            HStack {
                                Text(String(name(next))).directionText(.bodyMStrong).fixedSize()
                                Spacer()
                                Text(String(DirectionDetailFormat.text("companion_progress", locale: locale, next.level))).directionText(.caption).fixedSize()
                            }
                            Text(String(name(next))).directionText(.bodyMStrong)
                        }
                        progress(next)
                        Text(String(DirectionDetailFormat.text("focus_gallery_next", locale: locale, next.threshold - gallery.total)))
                            .directionText(.caption)
                    }
                    DirectionIconView(.right, size: 16)
                }.padding(10).background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 18))
            }
        } else {
            VStack(alignment: .leading, spacing: 4) {
                Text("focus_gallery_all", tableName: "Direction").directionText(.cardTitle)
                if gallery.level == 30 {
                    Text("focus_gallery_maximum", tableName: "Direction").directionText(.caption)
                } else {
                    Text(String(DirectionDetailFormat.text("companion_next", locale: locale, 3000 - gallery.total, 30)))
                        .directionText(.caption)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading).padding(14)
            .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 18))
        }
    }

    private func progress(_ card: FocusMotif) -> some View {
        ProgressView(value: Double(gallery.total), total: Double(card.threshold))
            .tint(DirectionColor.volt).accessibilityHidden(true)
    }

    private func hero(_ card: FocusMotif?, profile: Bool) -> some View {
        let aspect = profile ? 1.85 : (plain ? 1.6 : 1.25)
        let title = card.map(name) ?? DirectionDetailFormat.text("focus_gallery_standard", locale: locale)
        let tag = profile ? title : DirectionDetailFormat.text("companion_progress", locale: locale, card?.level ?? 1)
        let xp = DirectionDetailFormat.text("focus_gallery_xp", locale: locale, gallery.level, gallery.total)
        return VStack(alignment: .leading, spacing: 8) {
            Color.clear.aspectRatio(aspect, contentMode: .fit)
                .overlay {
                    if let card {
                        picture(card)
                    } else {
                        DirectionDayLandscape(minute: 1090, seconds: 0, quiet: true)
                    }
                }
                .overlay {
                    if profile && size < .xxLarge {
                        LinearGradient(stops: [
                            .init(color: DirectionColor.carbon.opacity(0.95), location: 0),
                            .init(color: DirectionColor.carbon.opacity(0.7), location: 0.33),
                            .init(color: .clear, location: 0.68),
                        ], startPoint: .bottomLeading, endPoint: .topTrailing)
                    }
                }
                .overlay(alignment: .bottomLeading) {
                    if profile && size < .xxLarge {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(String(gallery.kind.name)).directionText(.titleLarge)
                            Text(String(xp)).directionText(.captionStrong)
                        }.foregroundStyle(DirectionColor.pure).padding(14).padding(.trailing, 136)
                    }
                }
                .overlay(alignment: .bottomTrailing) {
                    if !plain {
                        GeometryReader { proxy in
                            figure.frame(width: proxy.size.width * 0.53)
                                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                        }
                    }
                }
                .overlay(alignment: .topLeading) {
                    if !plain && size < .xxLarge {
                        Text(String(tag)).directionText(.captionStrong).foregroundStyle(DirectionColor.pure)
                            .padding(8).background(DirectionColor.carbon.opacity(0.78), in: Capsule()).padding(10)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 22))
            if size >= .xxLarge && !plain {
                Text(String(tag)).directionText(.bodyMStrong)
                if profile { Text(String(gallery.kind.name + " · " + xp)).directionText(.bodyM) }
            }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var figure: some View {
        if let evolution {
            AscentPlayback(change: evolution, clock: $clock, presentationDuration: 1.95) { phase in
                CrewEvolution(change: evolution, phase: phase)
            }
        } else {
            CompanionGesture(kind: gallery.kind, level: gallery.level, trigger: pulse)
        }
    }

    @ViewBuilder private var finale: some View {
        HStack {
            back
            Spacer()
            DirectionWordmarkView()
        }
        hero(gallery.background, profile: true)
        VStack(alignment: .leading) {
            Text("focus_gallery_maximum", tableName: "Direction").directionText(.titleSheet)
            Text("focus_gallery_all", tableName: "Direction").directionText(.bodyM)
        }.frame(maxWidth: .infinity, alignment: .leading).padding(14)
            .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 18))
        DirectionPrimaryButton("focus_gallery_open") { navigate(.cards) }
    }

    private func jump(_ level: Int, total: Int, next: Page) -> some View {
        Button { simulate(total, next: next) } label: {
            Text(String(DirectionDetailFormat.text("focus_gallery_jump", locale: locale, level)))
                .directionText(.button).frame(maxWidth: .infinity, minHeight: 48)
                .background(DirectionColor.volt, in: RoundedRectangle(cornerRadius: 16))
        }.accessibilityIdentifier("focus.cards.jump")
    }

    @ViewBuilder private var companions: some View {
        HStack {
            back
            Spacer()
            DirectionWordmarkView()
        }
        hero(gallery.background, profile: true)
        Text("focus_gallery_companion", tableName: "Direction").directionText(.titleSection)
            .frame(maxWidth: .infinity, alignment: .leading)
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: size.isAccessibilitySize ? 2 : 3)) {
            ForEach(CompanionKind.allCases) { kind in
                let selected = kind == gallery.kind
                Button {
                    gallery.kind = kind
                    pulse += 1
                } label: {
                    VStack {
                        CompanionFigure(kind: kind, level: gallery.level).frame(height: 76)
                        HStack(spacing: 2) {
                            Text(String(kind.name)).directionText(.bodyMStrong)
                            if selected { DirectionIconView(.check, size: 14) }
                        }
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 10)
                    .background(selected ? DirectionColor.volt.opacity(0.3) : DirectionColor.pure, in: RoundedRectangle(cornerRadius: 16))
                    .overlay { if selected { RoundedRectangle(cornerRadius: 16).strokeBorder(DirectionColor.carbon) } }
                }.accessibilityAddTraits(selected ? .isSelected : [])
                    .accessibilityIdentifier("focus.cards.kind." + kind.rawValue)
            }
        }
        if gallery.selected != nil {
            Button { _ = gallery.request(nil) } label: {
                Text("focus_gallery_reset", tableName: "Direction").directionText(.button)
                    .frame(maxWidth: .infinity, minHeight: 48).background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 16))
            }.accessibilityIdentifier("focus.cards.reset")
        }
        DirectionPrimaryButton("focus_gallery_open") { navigate(.cards) }
        if onSelection == nil { resetDemo }
    }

    private var resetDemo: some View {
        Button {
            gallery = start
            navigate(.cards)
        } label: {
            Text("focus_gallery_restart", tableName: "Direction").directionText(.labelStrong).frame(minHeight: 44)
        }
    }

    private var back: some View {
        Button { navigate(.cards) } label: {
            HStack(spacing: 4) {
                DirectionIconView(.left, size: 15)
                Text("focus_gallery_back", tableName: "Direction").directionText(.labelStrong)
            }.frame(minHeight: 44)
        }.accessibilityIdentifier("focus.cards.back")
    }

    @ViewBuilder private func detail(_ card: FocusMotif) -> some View {
        let offset = FocusCardChart.cards.firstIndex(of: card) ?? 0
        HStack {
            back
            Spacer()
            Text(String(DirectionDetailFormat.text("focus_gallery_card_number", locale: locale, offset + 1))).directionText(.captionStrong)
        }
        hero(card, profile: false)
        HStack {
            browse(offset - 1, forward: false)
            Spacer()
            Text(String(name(card))).directionText(.titleSection).multilineTextAlignment(.center)
            Spacer()
            browse(offset + 1, forward: true)
        }
        Button { plain.toggle() } label: {
            Text(plain ? "focus_gallery_with" : "focus_gallery_without", tableName: "Direction")
                .directionText(.labelStrong).frame(minHeight: 44)
        }.accessibilityIdentifier("focus.cards.plain")
        if card.level > gallery.level {
            VStack(alignment: .leading, spacing: 10) {
                Text(String(DirectionDetailFormat.text("focus_gallery_locked", locale: locale, card.level))).directionText(.headline)
                progress(card)
                Text(String(DirectionDetailFormat.text("companion_detail_xp", locale: locale, gallery.total, card.threshold))).directionText(.caption)
                Text(String(DirectionDetailFormat.text("focus_gallery_remaining", locale: locale, card.threshold - gallery.total))).directionText(.bodyMStrong)
                Text("focus_gallery_hint", tableName: "Direction").directionText(.bodyM)
            }.padding(16).background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 20))
            if onSelection == nil { jump(card.level, total: card.threshold, next: .detail(card)) }
        } else if gallery.background == card {
            Text("focus_gallery_active", tableName: "Direction").directionText(.bodyMStrong)
            DirectionPrimaryButton("focus_gallery_reset") { _ = gallery.request(nil) }
        } else {
            if gallery.newCards.contains(card.id) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("focus_gallery_new", tableName: "Direction").directionText(.labelStrong)
                        .padding(8).background(DirectionColor.volt, in: Capsule())
                    Text(String(DirectionDetailFormat.text("focus_gallery_new_info", locale: locale, gallery.level, gallery.available.count)))
                        .directionText(.bodyM)
                }.padding(16).background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 20))
            }
            DirectionPrimaryButton("focus_gallery_use") { _ = gallery.request(card.id) }
                .accessibilityIdentifier("focus.cards.use")
        }
        Button { navigate(.cards) } label: {
            Text("focus_gallery_later", tableName: "Direction").directionText(.labelStrong).frame(minHeight: 44)
        }
    }

    private func browse(_ index: Int, forward: Bool) -> some View {
        let valid = FocusCardChart.cards.indices.contains(index)
        return Button {
            if valid { navigate(.detail(FocusCardChart.cards[index])) }
        } label: {
            DirectionIconView(forward ? .right : .left, size: 18)
                .frame(width: 44, height: 44).background(DirectionColor.pure, in: Circle())
        }
        .accessibilityLabel(Text(forward ? "focus_gallery_forward" : "focus_gallery_prev", tableName: "Direction"))
        .disabled(!valid)
    }
}

#Preview("Collection · 20/25") { FocusCollectionStudio().directionPresented() }
#Preview("Collection · large type") {
    FocusCollectionStudio(opening: "card_28").dynamicTypeSize(.accessibility1).directionPresented()
}
#Preview("Collection · final") { FocusCollectionStudio(kind: .pip, total: 3000, selected: "card_29").directionPresented() }
#Preview("Collection · conflict") { FocusCollectionStudio(opening: "card_02", outcome: .conflict(nil)).directionPresented() }
#endif
