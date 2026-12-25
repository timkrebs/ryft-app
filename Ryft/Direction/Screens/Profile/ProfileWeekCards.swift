import SwiftUI

struct ProfileWeekCards: View {
    let data: ProfileWeekData
    let openWeek: (() -> Void)?
    let openCompanion: (() -> Void)?
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.scenePhase) private var phase
    @Environment(\.directionPageVisible) private var visible
    @State private var entered = false
    private var motion = DirectionInteractionMotion()
    #if DEBUG
    @Environment(\.companionSample) private var buddy
    @Environment(\.companionDay) private var companionDay
    #endif

    private var reduceMotion: Bool { motion.reduceMotion || phase != .active || !visible }
    private var inline: Bool { size < .xxLarge }

    var body: some View {
        let layout = inline ? AnyLayout(HStackLayout(alignment: .top, spacing: ProfileWeekStyle.gap))
            : AnyLayout(VStackLayout(spacing: ProfileWeekStyle.gap))
        layout {
            action(openWeek, id: "direction.profile.week") {
                activity
            }
            #if DEBUG
            if let sample = buddy?.wrappedValue, let openCompanion {
                action(openCompanion, id: "direction.profile.week.companion") {
                    companion(sample)
                }
            }
            #endif
        }
        .onChange(of: visible && phase == .active, initial: true) { _, shown in
            if shown { entered = true }
        }
    }

    @ViewBuilder private func action(_ action: (() -> Void)?, id: String, @ViewBuilder label: () -> some View) -> some View {
        if let action {
            Button(action: action) { label() }
                .buttonStyle(DirectionPressStyle())
                .accessibilityIdentifier(id)
        } else {
            label().accessibilityIdentifier(id + ".summary")
        }
    }

    private func card<Value: View, Track: View>(title: String, caption: String, accent: Color, chevron: Bool,
                                                @ViewBuilder value: () -> Value, @ViewBuilder track: () -> Track) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 3) {
                Text(String(title)).directionText(.cardTitle)
                Spacer(minLength: 0)
                if chevron { DirectionIconView(.right, size: 14).accessibilityHidden(true) }
            }
            value().foregroundStyle(accent).monospacedDigit()
                .lineLimit(1).minimumScaleFactor(0.65)
            track().frame(height: 7).accessibilityHidden(true)
            Text(String(caption)).directionText(.captionMedium)
                .foregroundStyle(ProfileWeekStyle.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(DirectionColor.pure)
        .padding(.horizontal, ProfileWeekStyle.inset).padding(.vertical, 12)
        .frame(maxWidth: .infinity, minHeight: 121, alignment: .leading)
        .multilineTextAlignment(.leading)
        .background(ProfileWeekStyle.carbon, in: RoundedRectangle(cornerRadius: ProfileWeekStyle.radius))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var activity: some View {
        let count = data.activeCount
        let title = copy(count != nil ? "profile_week_days" : "profile_week_time")
        let caption = count == nil && (1..<7).contains(data.measured)
            ? DirectionDetailFormat.text("profile_week_observed", locale: locale, DirectionDetailFormat.integer(data.measured, locale: locale))
            : copy("profile_week_range")
        let status = data.retry == nil ? caption : caption + "\n" + copy("profile_week_stale")
        return card(title: title, caption: status, accent: ProfileWeekStyle.lime, chevron: openWeek != nil) {
            if let number = count ?? data.total {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(String(DirectionDetailFormat.integer(number, locale: locale))).directionText(.scoreS).fontWeight(.bold)
                    Text(String(count == nil ? UnitDuration.minutes.symbol : copy("profile_week_of_seven"))).directionText(.cardTitle)
                }
            } else {
                Text("profile_week_missing", tableName: "Direction").directionText(.headline).frame(minHeight: 36)
            }
        } track: {
            HStack(spacing: 4) {
                ForEach(Array(data.days.enumerated()), id: \.element.id) { index, day in
                    segment(day, showActivity: count != nil)
                        .scaleEffect(x: 1, y: entered || reduceMotion ? 1 : 0, anchor: .bottom)
                        .animation(reduceMotion ? nil : ProfileWeekStyle.segment(index), value: entered)
                }
            }
        }
    }

    @ViewBuilder private func segment(_ day: ProfileWeekData.Day, showActivity: Bool) -> some View {
        if showActivity {
            Capsule().fill(day.active == true ? ProfileWeekStyle.lime : ProfileWeekStyle.segment)
        } else if let fraction = data.fraction(day) {
            // Live: encode minute magnitude, never infer a binary activity threshold.
            Capsule().fill(ProfileWeekStyle.segment).overlay(alignment: .leading) {
                Capsule().fill(ProfileWeekStyle.lime).scaleEffect(x: fraction, y: 1, anchor: .leading)
            }
        } else {
            Capsule().strokeBorder(ProfileWeekStyle.secondary, style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
        }
    }

    private func copy(_ key: String) -> String {
        DirectionUnwiredNotice.localized(key, locale: locale)
    }

    #if DEBUG
    @ViewBuilder private func companion(_ sample: CompanionSample) -> some View {
        if let kind = sample.kind, sample.mode != .off {
            let progress = ProfileWeekProgress(sample: sample, override: companionDay.previewLevel)
            let label = DirectionDetailFormat.text("profile_week_level", locale: locale, Int64(progress.level))
            card(title: kind.name, caption: subtitle(progress), accent: ProfileWeekStyle.lavender, chevron: true) {
                Text(String(label)).directionText(.scoreS).fontWeight(.bold)
            } track: {
                if let fraction = progress.fraction {
                    Capsule().fill(ProfileWeekStyle.segment).overlay(alignment: .leading) {
                        Capsule().fill(ProfileWeekStyle.lavender)
                            .scaleEffect(x: entered || reduceMotion ? fraction : 0, y: 1, anchor: .leading)
                            .animation(reduceMotion ? nil : ProfileWeekStyle.xp, value: entered)
                            .animation(reduceMotion ? nil : ProfileWeekStyle.xp, value: fraction)
                    }
                } else {
                    Color.clear
                }
            }
        } else {
            card(title: copy("companion_profile"), caption: copy("profile_week_choose"), accent: ProfileWeekStyle.lavender, chevron: true) {
                Text("companion_off", tableName: "Direction").directionText(.scoreS).fontWeight(.bold)
            } track: { Color.clear }
        }
    }

    private func subtitle(_ progress: ProfileWeekProgress) -> String {
        if progress.maximum { return copy("profile_week_maximum") }
        guard let remaining = progress.remaining else { return copy("profile_week_missing") }
        return DirectionDetailFormat.text("profile_week_remaining", locale: locale, Int64(remaining), Int64(progress.level + 1))
    }
    #endif
}

#if DEBUG
#Preview("Profile · week cards") {
    ProfileWeekCards(data: .preview, openWeek: {}, openCompanion: {})
        .environment(\.companionSample, .constant(CompanionSample(kind: .pli, mode: .illustrated)))
        .padding().directionPresented()
}
#endif
