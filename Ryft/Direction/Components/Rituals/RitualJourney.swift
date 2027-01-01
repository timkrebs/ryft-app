#if DEBUG
import SwiftUI

struct RitualJourney: View {
    let input: RitualInput
    let start: RitualPage
    let close: () -> Void
    @Environment(\.locale) private var locale
    @State private var path: [RitualPage] = []
    @State private var failed = false
    @State private var saving = false
    private var motion = DirectionLoadingMotion()
    private var reduceMotion: Bool { motion.paused || input.paused }
    private var page: RitualPage { path.last ?? start }

    var body: some View {
        ZStack(alignment: .top) {
            DirectionColor.cloud.ignoresSafeArea()
            Group {
                switch page {
                case .menu: menu
                case .album: RitualAlbum(input: input, send: send)
                case let .play(part):
                    RitualStory(input: input, part: part, moonlight: false, send: send, open: open, close: close)
                case .moonlight:
                    RitualStory(input: input, part: .discovery, moonlight: true, send: send, open: open, close: close)
                }
            }
            .id(page)
            .transition(.opacity.combined(with: .scale(scale: 0.975)))
            toolbar
        }
        .buttonStyle(DirectionPressStyle())
        .disabled(saving)
        .interactiveDismissDisabled(saving)
        .foregroundStyle(DirectionColor.carbon)
        .alert(Text("rit_error", tableName: "Direction"), isPresented: $failed) {
            Button(action: {}) { Text("rit_close", tableName: "Direction") }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.32), value: page)
    }

    private func open(_ destination: RitualPage) {
        if destination != page { path.append(destination) }
    }

    @discardableResult private func send(_ action: RitualAction) async -> Bool {
        guard !saving else { return false }
        saving = true
        defer { saving = false }
        guard await input.send(action) else { failed = true; return false }
        return true
    }

    private var toolbar: some View {
        HStack {
            Button {
                if path.isEmpty { close() } else { path.removeLast() }
            } label: {
                DirectionIconView(path.isEmpty ? .x : .left).frame(width: 44, height: 44)
                    .background(DirectionColor.pure, in: Circle())
            }
            .accessibilityLabel(Text(path.isEmpty ? "rit_close" : "rit_back", tableName: "Direction"))
            .accessibilityIdentifier("ritual.back")
            Spacer()
            Text(String(page == .album ? DirectionDetailFormat.text("rit_album", locale: locale)
                : DirectionDetailFormat.text("rit_badge", locale: locale, input.kind.name, input.level)))
                .directionText(.labelStrong).padding(.horizontal, 12).padding(.vertical, 8)
                .background(DirectionColor.pure, in: Capsule())
                .contentTransition(reduceMotion ? .identity : .numericText())
            Spacer()
            Button { open(page == .album ? .menu : .album) } label: {
                DirectionIconView(page == .album ? .sliders : .book).frame(width: 44, height: 44)
                    .background(DirectionColor.pure, in: Circle())
            }
            .accessibilityLabel(Text(page == .album ? "rit_menu" : "rit_album", tableName: "Direction"))
            .accessibilityIdentifier("ritual.more")
        }
        .padding(.horizontal, 16).padding(.vertical, 6)
        .background {
            if page == .album || page == .menu { DirectionColor.cloud.ignoresSafeArea(edges: .top) }
        }
    }

    @Environment(\.dynamicTypeSize) private var size
    @State private var reset = false

    private var menu: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("rit_menu", tableName: "Direction").directionText(.titleSheet)
                Text("rit_local", tableName: "Direction").directionText(.bodyM)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: size.isAccessibilitySize ? 140 : 88))]) {
                    ForEach(CompanionKind.allCases) { kind in
                        Button {
                            Task { await send(.choose(kind)) }
                        } label: {
                            VStack(spacing: 0) {
                                CompanionPanoramaFigure(kind: kind, level: input.level, pose: .idle, seconds: 1)
                                    .frame(height: 78)
                                Text(String(kind.name)).directionText(.labelStrong)
                            }
                            .frame(maxWidth: .infinity).padding(.bottom, 10)
                            .background(kind == input.kind ? DirectionColor.volt : DirectionColor.pure,
                                        in: RoundedRectangle(cornerRadius: DirectionRadius.field))
                        }
                        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: input.kind)
                        .accessibilityIdentifier("ritual.pick." + kind.id)
                        .accessibilityAddTraits(input.kind == kind ? .isSelected : [])
                    }
                }
                let xp = DirectionDetailFormat.text("focus_gallery_xp", locale: locale, input.level, input.xp)
                if let start = FocusCardChart.threshold(input.level), let end = FocusCardChart.threshold(input.level + 1) {
                    ProgressView(value: Double(input.xp - start), total: Double(end - start)) {
                        Text(String(xp)).directionText(.labelStrong)
                    }
                    .tint(DirectionColor.carbon)
                } else {
                    Text(String(xp)).directionText(.labelStrong)
                }
                Text(String(DirectionDetailFormat.text("rit_week", locale: locale, input.weekCount, input.goal)))
                    .directionText(.bodyMStrong).padding(.top, 4)
                Text("rit_week_hint", tableName: "Direction").directionText(.label)
                ForEach(RitualPart.allCases, id: \.self) { part in
                    Button { open(.play(part)) } label: {
                        HStack(spacing: 10) {
                            DirectionIconView(part.icon)
                            Text(String(DirectionDetailFormat.text("rit_\(part.rawValue)_label", locale: locale)))
                                .directionText(.bodyMStrong)
                            Spacer()
                            if input.today[part] != nil || (part == .discovery && input.discovery != nil)
                                || (part == .stars && input.constellation) || (part == .run && input.confirmed) {
                                DirectionIconView(.check)
                            }
                            DirectionIconView(.right, size: 15)
                        }
                        .padding(.horizontal, 16).frame(minHeight: 52)
                        .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: DirectionRadius.field))
                    }
                    .accessibilityIdentifier("ritual.play." + part.rawValue)
                }
                Button { Task { await send(.toggleMotion) } } label: {
                    Text(input.paused ? "rit_resume" : "rit_pause", tableName: "Direction")
                        .directionText(.labelStrong).frame(minHeight: 44)
                }
                Button { reset = true } label: {
                    Text(String(DirectionDetailFormat.text("rit_forget", locale: locale, input.kind.name)))
                        .directionText(.labelStrong).frame(minHeight: 44)
                }
                .alert(Text("rit_reset_title", tableName: "Direction"), isPresented: $reset) {
                    Button(role: .destructive, action: { Task { await send(.forget) } }) { Text("rit_reset", tableName: "Direction") }
                    Button(role: .cancel, action: {}) { Text("rit_cancel", tableName: "Direction") }
                }
            }
            .padding(18)
        }
        .padding(.top, size.isAccessibilitySize ? 100 : 56)
    }
}

#Preview {
    RitualJourney(input: .example, start: .menu) {}.directionPresented()
}
#endif
