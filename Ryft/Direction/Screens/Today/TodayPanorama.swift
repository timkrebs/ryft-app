import SwiftUI

extension EnvironmentValues {
    @Entry var todayFirstName: String?
}

/// Keep the greeting and landscape in the beta. Only explicit Debug rehearsals have a figure.
struct TodayPanorama: View {
    let calendar: Calendar
    let subtitle: String
    let visible: Bool
    var showDetail: (() -> Void)?
    #if DEBUG
    @Environment(\.journeyInput) private var journey
    @Environment(\.companionSample) private var sample
    var focusTitle: String?
    var focusPose = CompanionPose.review
    #endif

    @Environment(\.todayFirstName) private var name

    @Environment(\.directionSyncHeader) private var header
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.locale) private var locale
    @State private var onScreen = false
    @State private var start = Date.now
    @State private var reaction: Date?
    @State private var showingCrew = false
    private var motion = DirectionLoadingMotion()

    private func period(_ hour: Int) -> (String, CompanionPose) {
        switch hour {
        case 5..<11: ("agenda_morning", .morning)
        case 11..<17: ("agenda_afternoon", .movement)
        case 17..<22: ("agenda_evening", .review)
        default: ("agenda_night", .night)
        }
    }

    var body: some View {
        #if DEBUG
        if let focusTitle {
            VStack(alignment: .leading, spacing: 8) {
                Text(String(focusTitle)).directionText(.titleLarge)
                    .padding(.trailing, type.isAccessibilitySize ? 0 : 108)
                Spacer(minLength: type.isAccessibilitySize ? 126 : 36)
                Text(String(subtitle)).directionText(.labelStrong).foregroundStyle(DirectionColor.pure)
                    .padding(.trailing, type.isAccessibilitySize ? 0 : 108)
                    .padding(4).background(DirectionColor.trailHills[3], in: Capsule())
            }
            .padding(18).frame(maxWidth: .infinity, minHeight: 178, alignment: .leading)
            .background(alignment: .bottomTrailing) {
                TimelineView(AnimationTimelineSchedule(minimumInterval: 1.0 / 30, paused: motion.paused || !visible || !onScreen)) { tick in
                    CompanionPanoramaFigure(kind: .pli, level: 1, pose: focusPose,
                                            seconds: motion.paused ? 2 : max(0, tick.date.timeIntervalSince(start)))
                        .frame(width: 130, height: 120).accessibilityHidden(true)
                }
            }
            .background { TrailPanorama.landscape }
            .clipShape(RoundedRectangle(cornerRadius: DirectionRadius.card))
            .onAppear { onScreen = true }
            .onDisappear { onScreen = false }
        } else { briefing }
        #else
        briefing
        #endif
    }

    @ViewBuilder private var briefing: some View {
        let paused = motion.paused || !visible || !onScreen || showingCrew
        let now = header?.now() ?? Date.now
        let (key, pose) = period(calendar.component(.hour, from: now))
        #if DEBUG
        let character: CompanionKind? = journey == nil ? (sample == nil ? nil : .pli) : journey?.illustrated
        let level = journey?.level ?? CrewFrame.signatureLevel
        #else
        let character: CompanionKind? = nil
        let level = CrewFrame.signatureLevel
        #endif
        let stacked = type.isAccessibilitySize
        let greeting = DirectionDetailFormat.text(key, locale: locale)
        let title = name.flatMap { $0.isEmpty ? nil : greeting + ", " + $0 } ?? greeting
        VStack(alignment: .leading, spacing: 6) {
            Text(String(now.formatted(Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
                .weekday(.wide).day().month(.wide)))).directionText(.captionMedium)
            Text(String(title)).directionText(.titleSection)
            if pose == .night {
                Text(String(DirectionDetailFormat.text("agenda_rest", locale: locale))).directionText(.captionMedium)
            } else if !subtitle.isEmpty {
                Text(String(subtitle)).directionText(.captionMedium)
            }
        }
        .foregroundStyle(DirectionColor.carbon)
        .padding(DirectionSpacing.cardPadding)
        .padding(.trailing, stacked ? 0 : (character == nil ? 44 : 118))
        .padding(.bottom, character == nil ? 0 : (stacked ? 138 : 20))
        .frame(maxWidth: .infinity, minHeight: 172, alignment: .leading)
        .background {
            TimelineView(AnimationTimelineSchedule(minimumInterval: 1.0 / 30, paused: paused)) { tick in
                let seconds = paused ? 2 : max(0, tick.date.timeIntervalSince(start))
                let elapsed = reaction.map { tick.date.timeIntervalSince($0) } ?? 10
                let waving = !paused && elapsed * (character?.tempo ?? 1) < 2.1
                ZStack(alignment: .bottomTrailing) {
                    GeometryReader { proxy in
                        DawnPanorama(seconds: seconds, quiet: paused)
                            .frame(height: max(proxy.size.height, proxy.size.width * 360 / 380))
                            .frame(height: proxy.size.height, alignment: .center)
                    }
                        .overlay(DirectionColor.carbon.opacity(pose == .night ? 0.45 : 0))
                    LinearGradient(colors: [DirectionColor.pure, DirectionColor.pure.opacity(0.82), DirectionColor.pure.opacity(0)],
                                   startPoint: stacked && character != nil ? .top : .leading, endPoint: stacked && character != nil ? .bottom : .trailing)
                    if let character {
                        CompanionPanoramaFigure(kind: character, level: level, pose: waving ? .idle : pose, seconds: seconds,
                                                attention: waving ? .reaction(character, .greet, age: elapsed) : CrewAttention())
                            .frame(width: 160, height: 150).padding(.bottom, 4).padding(.trailing, -8)
                    }
                }
            }.allowsHitTesting(false)
        }
        .clipShape(RoundedRectangle(cornerRadius: DirectionRadius.card))
        .contentShape(Rectangle())
        .onTapGesture { showDetail?() }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(showDetail == nil ? [] : .isButton)
        .accessibilityAction { showDetail?() }
        .accessibilityIdentifier("direction.today.briefing")
        .overlay(alignment: .bottomTrailing) {
            if !paused, let character {
                Button { reaction = .now } label: {
                    Color.clear.frame(width: 114, height: 122).contentShape(Rectangle())
                }.accessibilityLabel(character == .pli ? DirectionDetailFormat.text("agenda_pli", locale: locale) : character.name)
            }
        }
        .overlay(alignment: .topTrailing) {
            if let character {
                Button { showingCrew = true } label: {
                    DirectionIconView(.sparkle, size: 17)
                        .foregroundStyle(DirectionColor.carbon)
                        .frame(width: 30, height: 30)
                        .background(DirectionColor.pure.opacity(0.9), in: Circle())
                        .frame(width: 44, height: 44).contentShape(Rectangle())
                }
                .buttonStyle(DirectionPressStyle())
                .accessibilityLabel(Text("lakeside_title", tableName: "Direction"))
                .accessibilityIdentifier("crew.open")
                .padding(3)
                .sheet(isPresented: $showingCrew) {
                    CrewLakeside(kind: character).directionPresented()
                }
            }
        }
        .onScrollVisibilityChange(threshold: 0.05) { onScreen = $0 }
    }
}

#Preview("Today panorama") {
    ScrollView { TodayPanorama(calendar: .current, subtitle: "", visible: true) }.directionPresented()
}
