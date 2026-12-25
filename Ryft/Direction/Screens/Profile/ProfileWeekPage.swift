import SwiftUI

struct ProfileWeekPage: View {
    let data: ProfileWeekData
    let openGoal: () -> Void
    let openCompanion: (() -> Void)?
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.directionPageVisible) private var visible
    @Environment(\.scenePhase) private var phase
    @ScaledMetric(relativeTo: .caption) private var column: CGFloat = 40
    @State private var entered = false
    @State private var retrying = false
    private var motion = DirectionInteractionMotion()
    #if DEBUG
    @Environment(\.companionSample) private var buddy
    #endif

    private var reduceMotion: Bool { motion.reduceMotion || phase != .active || !visible }

    var body: some View {
        VStack(spacing: ProfileWeekStyle.gap) {
            ProfileWeekCards(data: data, openWeek: nil, openCompanion: openCompanion)
            graph
            VStack(spacing: 0) {
                route("profile_week_goal", icon: .target, value: data.goalTitle, id: "goal", action: openGoal)
                #if DEBUG
                if let sample = buddy?.wrappedValue, let openCompanion {
                    Divider().padding(.leading, 60)
                    let label = sample.mode == .off ? DirectionUnwiredNotice.localized("companion_off", locale: locale) : sample.kind?.name
                    route("companion_profile", icon: .sparkle, value: label, id: "companion", action: openCompanion)
                }
                #endif
            }
            .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: ProfileWeekStyle.radius))
        }
        .onChange(of: visible && phase == .active, initial: true) { _, shown in
            if shown { entered = true }
        }
    }

    private var graph: some View {
        VStack(alignment: .leading, spacing: 15) {
            Text("profile_week_range", tableName: "Direction").directionText(.cardTitle)
            if data.days.isEmpty {
                Text("profile_week_missing", tableName: "Direction").directionText(.bodyM)
            } else {
                ViewThatFits(in: .horizontal) {
                    columns
                    ScrollView(.horizontal) { columns }.defaultScrollAnchor(.trailing)
                }
                Text("profile_week_minutes", tableName: "Direction").directionText(.labelMedium)
                    .foregroundStyle(ProfileWeekStyle.secondary)
                if data.measured == 0 {
                    Text("profile_week_missing", tableName: "Direction").directionText(.bodyM)
                } else {
                    Text("profile_week_current", tableName: "Direction").directionText(.caption)
                        .foregroundStyle(ProfileWeekStyle.secondary)
                }
            }
            if let retry = data.retry {
                Text("profile_week_stale", tableName: "Direction").directionText(.labelMedium)
                Button {
                    guard !retrying else { return }
                    retrying = true
                    Task {
                        await retry()
                        retrying = false
                    }
                } label: {
                    Text("profile_week_retry", tableName: "Direction").directionText(.button)
                        .foregroundStyle(ProfileWeekStyle.lime)
                        .frame(minHeight: DirectionHeight.hitArea)
                }.disabled(retrying)
            }
        }
        .foregroundStyle(DirectionColor.pure)
        .padding(ProfileWeekStyle.inset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ProfileWeekStyle.carbon, in: RoundedRectangle(cornerRadius: ProfileWeekStyle.radius))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("direction.profile.week.chart")
    }

    private var columns: some View {
        HStack(alignment: .bottom, spacing: 0) {
            ForEach(data.days) { day in
                let style = Date.FormatStyle(locale: locale, calendar: data.calendar, timeZone: data.calendar.timeZone)
                VStack(spacing: 5) {
                    Text(String(day.minutes.map { DirectionDetailFormat.integer($0, locale: locale) } ?? "–"))
                        .directionText(.labelStrong).monospacedDigit().foregroundStyle(ProfileWeekStyle.secondary)
                    RoundedRectangle(cornerRadius: 6)
                        .fill(ProfileWeekStyle.lime)
                        .frame(width: 22, height: 109 * (data.fraction(day) ?? 0))
                        .scaleEffect(x: 1, y: entered || reduceMotion ? 1 : 0, anchor: .bottom)
                        .animation(reduceMotion ? nil : ProfileWeekStyle.bar, value: entered)
                    Text(String(day.date.formatted(style.weekday(.short))))
                        .directionText(.bodyMMedium)
                        .underline(day.date == data.days.last?.date)
                }
                .lineLimit(1)
                .frame(minWidth: max(column, DirectionHeight.hitArea), maxWidth: .infinity, minHeight: 158, alignment: .bottom)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(String(day.date.formatted(style.year().month(.wide).day().weekday(.wide)))))
                .accessibilityValue(Text(String(description(day))))
            }
        }
    }

    private func description(_ day: ProfileWeekData.Day) -> String {
        let amount = day.minutes.map { DirectionDetailFormat.integer($0, locale: locale) + " " + UnitDuration.minutes.symbol }
            ?? DirectionUnwiredNotice.localized("profile_week_missing", locale: locale)
        let active = day.active.map { DirectionUnwiredNotice.localized($0 ? "profile_week_active" : "profile_week_inactive", locale: locale) }
        let current = day.date == data.days.last?.date ? DirectionUnwiredNotice.localized("profile_week_current", locale: locale) : nil
        return [amount, active, current].compactMap { $0 }.joined(separator: ", ")
    }

    private func route(_ key: LocalizedStringKey, icon: DirectionIcon, value: String?, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                DirectionIconView(icon, size: 19)
                    .frame(width: 34, height: 34)
                    .background(ProfileWeekStyle.lime.opacity(0.5), in: RoundedRectangle(cornerRadius: 13))
                    .accessibilityHidden(true)
                let layout = size >= .xxLarge
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                    : AnyLayout(HStackLayout(spacing: 8))
                layout {
                    Text(key, tableName: "Direction").directionText(.cardTitle)
                    if size < .xxLarge { Spacer(minLength: 0) }
                    if let value {
                        Text(String(value)).directionText(.labelMedium).foregroundStyle(DirectionColor.muted)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                DirectionIconView(.right, size: 15).accessibilityHidden(true)
            }
            .multilineTextAlignment(.leading).foregroundStyle(DirectionColor.carbon)
            .padding(.horizontal, ProfileWeekStyle.inset).padding(.vertical, 8)
            .frame(minHeight: 51).contentShape(Rectangle())
        }
        .buttonStyle(DirectionPressStyle())
        .accessibilityIdentifier("direction.profile.week.link." + id)
    }
}

#if DEBUG
#Preview("Profile · my week") {
    ScrollView {
        ProfileWeekPage(data: .preview, openGoal: {}, openCompanion: {})
            .environment(\.companionSample, .constant(CompanionSample(kind: .pli, mode: .illustrated)))
            .padding()
    }.background(DirectionColor.cloud).directionPresented()
}
#endif
