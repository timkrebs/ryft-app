import SwiftUI

struct ProfileCabinIdentity {
    let fullName: String?
    let firstName: String?
    let initials: String?
    let goal: String?

    init(name: String?, initials: String?, goal: String?) {
        func cleaned(_ raw: String?) -> String? {
            guard let text = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty, text != "—", text != "–" else { return nil }
            return text
        }
        let name = cleaned(name).flatMap { $0.contains("@") ? nil : $0 }
        fullName = name
        firstName = name?.split(whereSeparator: \.isWhitespace).first.map(String.init)
        self.initials = cleaned(initials).flatMap { $0.count <= 3 && !$0.contains("@") ? $0 : nil }
        self.goal = cleaned(goal)
    }
}

struct ProfileCabinActor: Equatable {
    #if DEBUG
    let kind: CompanionKind?
    let level: Int
    let illustrated: Bool
    let animated: Bool

    init(sample: CompanionSample?, previewLevel: Int?) {
        let picked = sample?.mode == .off ? nil : sample?.kind
        kind = picked
        level = previewLevel ?? sample?.level ?? 1
        illustrated = picked != nil && sample?.mode == .illustrated
        animated = sample == nil || (illustrated && sample?.motion == true)
    }
    #else
    let illustrated = false
    let animated = true
    #endif

    func label(locale: Locale) -> String {
        #if DEBUG
        if let kind { return DirectionDetailFormat.text("cabin_level", locale: locale, kind.name, level) }
        #endif
        return DirectionDetailFormat.text("cabin_label", locale: locale)
    }
}

struct ProfileCabinHero: View {
    let name: String?
    let initials: String?
    let goal: String?
    let edit: () -> Void
    let buddy: (() -> Void)?
    var spokenName: String?
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var type
    #if DEBUG
    @Environment(\.companionSample) private var sample
    @Environment(\.companionDay) private var day
    private var actor: ProfileCabinActor { .init(sample: sample?.wrappedValue, previewLevel: day.previewLevel) }
    #else
    private var actor: ProfileCabinActor { .init() }
    #endif

    var body: some View {
        let identity = ProfileCabinIdentity(name: name, initials: initials, goal: goal)
        let stacked = type >= .xLarge || (identity.firstName?.count ?? 0) > 10 || (identity.goal?.count ?? 0) > 36
        VStack(alignment: .leading, spacing: 0) {
            if stacked { copy(identity).padding(16) }
            ZStack(alignment: .trailing) {
                if !stacked {
                    CabinCopyLayout {
                        copy(identity).padding(.leading, 16).padding(.vertical, 12)
                    }
                } else {
                    Color.clear.frame(height: 163)
                }
                GeometryReader { proxy in
                    target(identity)
                        .frame(width: proxy.size.width * 0.41, height: proxy.size.height)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
            .background { CabinPlayback(actor: actor) }
        }
        .background(ProfileCabinPalette.sky[0].color)
        .clipShape(RoundedRectangle(cornerRadius: 23, style: .circular))
    }

    private func greeting(_ name: String?) -> String {
        if let name { return DirectionDetailFormat.text("cabin_name", locale: locale, name) }
        return DirectionDetailFormat.text("cabin_hello", locale: locale)
    }

    private func copy(_ identity: ProfileCabinIdentity) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(String(actor.label(locale: locale)))
                .directionText(.captionStrong).foregroundStyle(ProfileCabinPalette.caption)
            Text(String(greeting(identity.firstName))).directionText(.titleSection)
                .foregroundStyle(DirectionColor.scoreSurface)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel(Text(String(greeting(spokenName ?? identity.fullName))))
            Text(String(identity.goal ?? DirectionDetailFormat.text("cabin_goal", locale: locale)))
                .directionText(.labelStrong).foregroundStyle(ProfileCabinPalette.caption)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 8)
            Button(action: edit) {
                HStack(spacing: 7) {
                    Path { path in
                        path.move(to: CGPoint(x: 1, y: 13))
                        path.addLines([CGPoint(x: 2, y: 9), CGPoint(x: 10, y: 1), CGPoint(x: 13, y: 4),
                                       CGPoint(x: 5, y: 12), CGPoint(x: 1, y: 13)])
                        path.move(to: CGPoint(x: 8, y: 3))
                        path.addLine(to: CGPoint(x: 11, y: 6))
                    }
                    .stroke(style: StrokeStyle(lineWidth: 1.5, lineJoin: .round))
                    .frame(width: 14, height: 14).accessibilityHidden(true)
                    Text("cabin_edit", tableName: "Direction").fixedSize(horizontal: false, vertical: true)
                }
                .directionText(.labelStrong)
                .padding(.horizontal, 14).padding(.vertical, 6)
                .frame(minHeight: 44)
                .foregroundStyle(DirectionColor.pure)
                .background(ProfileCabinPalette.edit, in: RoundedRectangle(cornerRadius: 22))
            }
            .buttonStyle(DirectionPressStyle())
            .accessibilityIdentifier("direction.profile.row.account")
        }
    }

    @ViewBuilder private func target(_ identity: ProfileCabinIdentity) -> some View {
        if let buddy {
            Button(action: buddy) {
                ZStack {
                    Color.clear
                    if !actor.illustrated {
                        if let initials = identity.initials { monogram(initials) } else {
                            DirectionIconView(.plus, size: 23)
                                .frame(width: 56, height: 56)
                                .foregroundStyle(DirectionColor.carbon)
                                .background(DirectionColor.volt, in: Circle())
                        }
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("cabin_buddy", tableName: "Direction"))
            .accessibilityIdentifier("direction.profile.hero.buddy")
        } else if !actor.illustrated, let initials = identity.initials {
            monogram(initials)
        }
    }

    private func monogram(_ value: String) -> some View {
        Text(String(value)).directionText(.titleSection).lineLimit(1).minimumScaleFactor(0.55)
            .padding(6).frame(width: 60, height: 60)
            .foregroundStyle(DirectionColor.carbon)
            .background(DirectionColor.volt, in: Circle())
            .accessibilityHidden(true)
    }

    private struct CabinCopyLayout: Layout {
        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
            let width = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? 350
            let copy = subviews[0].sizeThatFits(.init(width: width * 0.59, height: nil))
            return CGSize(width: width, height: max(163, copy.height))
        }

        func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
            subviews[0].place(at: bounds.origin, anchor: .topLeading, proposal: .init(width: bounds.width * 0.59, height: bounds.height))
        }
    }
}

private struct CabinPlayback: View {
    let actor: ProfileCabinActor
    @State private var visible = false
    @State private var clock = ProfileCabinClock()
    var motion = DirectionLoadingMotion()
    var interaction = DirectionInteractionMotion()

    var body: some View {
        let quiet = interaction.reduceMotion || !actor.animated
        let running = visible && !motion.paused && !quiet
        TimelineView(AnimationTimelineSchedule(minimumInterval: 1.0 / 30, paused: !running)) { _ in
            let seconds = clock.seconds(.now)
            ProfileCabinScene(phase: .init(seconds: seconds, quiet: quiet))
                .overlay {
                    #if DEBUG
                    let reduceMotion = quiet || !running
                    ZStack {
                        if actor.illustrated, let kind = actor.kind {
                            ProfileCabinFigure(kind: kind, level: actor.level, seconds: quiet ? 0 : seconds)
                                .id(kind).transition(.opacity)
                        }
                    }
                    .animation(reduceMotion ? nil : DirectionMotion.cabinSwap, value: actor.kind)
                    #endif
                }
        }
        .onScrollVisibilityChange(threshold: 0.1) { visible = $0 }
        .onChange(of: running, initial: true) { _, active in clock.setVisible(active, now: .now) }
        .onChange(of: quiet, initial: true) { _, silent in if silent { clock.skipIntroduction() } }
        .onDisappear {
            visible = false
            clock.setVisible(false, now: .now)
        }
        .accessibilityHidden(true).allowsHitTesting(false)
    }
}

#if DEBUG
struct ProfileCabinFigure: View {
    let kind: CompanionKind
    let level: Int
    let seconds: Double

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width * 0.42 / 160, size.height / 163)
            context.translateBy(x: size.width * 0.79 - 4, y: size.height * 151 / 163)
            context.scaleBy(x: scale, y: scale)
            let scene = CrewScene(kind: kind, level: level, pose: .review)
            CrewFrame.sample(scene.kind, scene.level, scene.pose, seconds * scene.speed).drawGrounded(context)
        }
        .accessibilityHidden(true)
    }
}

#Preview("Profile panorama") {
    ScrollView {
        ProfileCabinHero(name: "Tim Krebs", initials: "TK", goal: "Kraft aufbauen", edit: {}, buddy: {})
            .environment(\.locale, Locale(identifier: "de_DE"))
            .environment(\.companionSample, .constant(CompanionSample(kind: .pli, mode: .illustrated)))
        ProfileCabinHero(name: nil, initials: nil, goal: nil, edit: {}, buddy: nil)
        ProfileCabinHero(name: "Alexandra Rose", initials: "AR", goal: "Sleep better", edit: {}, buddy: {})
            .dynamicTypeSize(.accessibility1)
    }.padding(14).directionPresented()
}

#Preview("Profile companions") {
    VStack {
        ForEach(CompanionKind.allCases) { kind in
            ProfileCabinScene(phase: .init(seconds: 1.8, quiet: false))
                .overlay { ProfileCabinFigure(kind: kind, level: 20, seconds: 1.8) }
                .frame(width: 280, height: 130)
        }
    }.directionPresented()
}
#endif
