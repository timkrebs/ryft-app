import SwiftUI

struct DirectionJournalRow: Identifiable {
    enum Control {
        case yesNo
        case count(Int)
        case time(Date)
    }

    let id: UUID
    let name: String
    let on: Bool
    let control: Control

    // swiftlint:disable:next unneeded_synthesized_initializer
    init(id: UUID, name: String, on: Bool, control: Control) {
        self.id = id
        self.name = name
        self.on = on
        self.control = control
    }
}

struct DirectionJournal: View {
    let title: String
    let date: String
    let rows: [DirectionJournalRow]
    let notice: String?
    let canSave: Bool
    let working: Bool
    let close: () -> Void
    let showDays: () -> Void
    let choose: (() -> Void)?
    let save: () -> Void
    let change: (UUID, Bool) -> Void
    let count: (UUID, Int) -> Void
    let time: (UUID, Date) -> Void
    let retry: (() -> Void)?
    let startLocal: (title: String, action: () -> Void)?
    let draftNotice: String?

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale
    @State private var editedTime: UUID?

    init(title: String, date: String, rows: [DirectionJournalRow], notice: String?, canSave: Bool, working: Bool,
         close: @escaping () -> Void, showDays: @escaping () -> Void, choose: (() -> Void)?,
         save: @escaping () -> Void, change: @escaping (UUID, Bool) -> Void,
         count: @escaping (UUID, Int) -> Void, time: @escaping (UUID, Date) -> Void, retry: (() -> Void)?,
         startLocal: (title: String, action: () -> Void)? = nil, draftNotice: String? = nil) {
        self.title = title
        self.date = date
        self.rows = rows
        self.notice = notice
        self.canSave = canSave
        self.working = working
        self.close = close
        self.showDays = showDays
        self.choose = choose
        self.save = save
        self.change = change
        self.count = count
        self.time = time
        self.retry = retry
        self.startLocal = startLocal
        self.draftNotice = draftNotice
    }

    var body: some View {
        VStack(spacing: 0) {
            DirectionCoverHeader("journal", close: close)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(String(title)).directionText(.titleLarge)
                            .accessibilityIdentifier("direction.journal.title")
                            .accessibilityAddTraits(.isHeader)
                        Text("journal_entry_intro", tableName: "Direction")
                            .directionText(.bodyLParagraph)
                            .foregroundStyle(DirectionColor.muted)
                            .frame(maxWidth: 315, alignment: .leading)
                    }
                    .padding(.horizontal, DirectionSpacing.titlePadding).padding(.top, 9)
                    .frame(minHeight: 102, alignment: .topLeading)
                    dateChip.padding(.horizontal, DirectionSpacing.cardPadding)
                    if let draftNotice {
                        Text(String(draftNotice)).directionText(.caption)
                            .foregroundStyle(DirectionColor.muted)
                            .padding(.horizontal, DirectionSpacing.titlePadding)
                            .padding(.bottom, DirectionSpacing.controlPadding)
                    }
                    if !rows.isEmpty {
                        DirectionCard {
                            VStack(spacing: 0) {
                                ForEach(rows) { row in
                                    habit(row)
                                        .padding(.trailing, DirectionSpacing.controlPadding)
                                        .directionProfileDivider(after: row.id != rows.last?.id)
                                }
                            }
                        }.padding(.horizontal, DirectionSpacing.cardPadding)
                    }
                    if let choose {
                        Button(action: choose) {
                            HStack(spacing: DirectionSurfaceMetrics.iconGap) {
                                DirectionIconView(.sliders, size: DirectionSurfaceMetrics.smallIcon).accessibilityHidden(true)
                                Text("journal_choose_habits", tableName: "Direction").directionText(.bodyMMedium)
                            }.frame(minHeight: DirectionHeight.hitArea).contentShape(Rectangle())
                        }.buttonStyle(.plain)
                            .padding(.horizontal, DirectionSpacing.titlePadding)
                            .accessibilityIdentifier("direction.journal.choose")
                    }
                    if let notice {
                        VStack(alignment: .leading, spacing: choose == nil ? 4 : 0) {
                            Text(String(notice)).directionText(.caption).foregroundStyle(DirectionColor.muted)
                                .directionIssueAnchor()
                            if let retry {
                                DirectionQuietButton("try_again", action: retry)
                                    .accessibilityIdentifier("direction.journal.retry")
                            }
                            if let startLocal {
                                Button(action: startLocal.action) {
                                    Text(String(startLocal.title)).directionText(.bodyMMedium)
                                        .frame(minHeight: DirectionHeight.hitArea)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("direction.journal.startLocal")
                            }
                        }.padding(.horizontal, DirectionSpacing.titlePadding)
                            .padding(.top, choose == nil ? 0 : -3)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, DirectionSpacing.controlPadding)
                .directionEscape(close)
            }
            .scrollIndicators(.hidden)
            .clipped()
            footer
        }
        .directionCoverSurface()
        .directionEscape(close)
        .directionRevealIssue(retry == nil ? nil : notice)
        .disabled(working)
    }

    private var footer: some View {
        VStack(spacing: 4) {
            DirectionActionButton(text: Text(working ? "live_saving" : "save", tableName: "Direction"),
                                  fill: canSave ? DirectionColor.volt : DirectionColor.journalSaveDisabledFill,
                                  ink: canSave ? DirectionColor.carbon : DirectionColor.journalSaveDisabledInk,
                                  busy: working, disabledOpacity: 1, action: save)
                .disabled(!canSave)
                .accessibilityIdentifier("direction.journal.save")
            DirectionQuietButton("skip_today", action: close)
        }
        .padding(.horizontal, DirectionSpacing.controlPadding)
    }

    private var dateChip: some View {
        Button(action: showDays) {
            HStack(spacing: 6) {
                DirectionIconView(.calendar, size: DirectionSurfaceMetrics.smallIcon).accessibilityHidden(true)
                Text(String(date)).directionText(.bodyMStrong)
                DirectionIconView(.down, size: DirectionSurfaceMetrics.smallIcon)
                    .foregroundStyle(DirectionColor.muted).accessibilityHidden(true)
            }
            .padding(.horizontal, DirectionSpacing.cardPadding + DirectionStroke.hairline)
            .frame(minWidth: 143, minHeight: 36)
            .background(DirectionColor.pure, in: Capsule())
            .overlay { Capsule().strokeBorder(DirectionColor.hairline, lineWidth: DirectionStroke.hairline) }
            .frame(minHeight: DirectionHeight.hitArea)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.bottom, rows.isEmpty ? 9 : 8)
        .accessibilityHint(Text("journal_choose_day", tableName: "Direction"))
        .accessibilityIdentifier("direction.journal.day")
    }

    private func habit(_ row: DirectionJournalRow) -> some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
            : AnyLayout(HStackLayout(spacing: DirectionSpacing.cardGap))
        return layout {
            Text(String(row.name)).directionText(.bodyLMedium)
            if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
            switch row.control {
            case .yesNo:
                DirectionSegmentedSwitch(["no", "yes"], selection: on(row), compact: true)
                    .frame(width: 104)
                    .accessibilityElement(children: .contain)
                    .accessibilityLabel(Text(String(row.name)))
            case .count(let value):
                HStack(spacing: 0) {
                    counter(adding: false, label: "journal_less") {
                        if value <= 1 { change(row.id, false) } else { count(row.id, value - 1) }
                    }.disabled(!row.on)
                    Text(String(row.on ? value.formatted() : 0.formatted())).directionText(.cardTitle)
                        .frame(minWidth: 20)
                        .accessibilityLabel(Text(String(row.name)))
                        .accessibilityValue(Text(String(row.on ? value.formatted() : 0.formatted())))
                    counter(adding: true, label: "journal_more") {
                        if !row.on { change(row.id, true) } else if value < Int.max { count(row.id, value + 1) }
                    }
                }
            case .time(let value):
                timeChip(row, value: value)
            }
        }
        .padding(.leading, DirectionSpacing.controlPadding)
        .frame(minHeight: 56)
    }

    @ViewBuilder private func timeChip(_ row: DirectionJournalRow, value: Date) -> some View {
        if row.on {
            Button { editedTime = row.id } label: {
                Text(value, format: Date.FormatStyle(time: .shortened, locale: locale, timeZone: .gmt))
                    .directionText(.bodyMStrong).padding(.horizontal, DirectionSpacing.cardGap)
                    .frame(minWidth: 72, minHeight: 32)
                    .background(DirectionColor.cloud, in: Capsule())
                    .frame(minHeight: DirectionHeight.hitArea).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(String(row.name)))
            .accessibilityValue(Text(value, format: Date.FormatStyle(time: .shortened, locale: locale, timeZone: .gmt)))
            .accessibilityAction(named: Text("journal_clear_time", tableName: "Direction")) { change(row.id, false) }
            .popover(isPresented: Binding(get: { editedTime == row.id }, set: { if !$0 { editedTime = nil } })) {
                VStack(spacing: DirectionSpacing.cardGap) {
                    DatePicker(selection: Binding(get: { value }, set: { time(row.id, $0) }), displayedComponents: .hourAndMinute) {
                        Text(String(row.name))
                    }.datePickerStyle(.wheel).labelsHidden().environment(\.timeZone, .gmt)
                    DirectionQuietButton("journal_clear_time") {
                        change(row.id, false)
                        editedTime = nil
                    }
                    DirectionPrimaryButton("workout_done") { editedTime = nil }
                }.padding(DirectionSpacing.controlPadding).presentationCompactAdaptation(.popover)
                    .directionPresented()
            }
        } else {
            DirectionCircleButton(.plus, label: "journal_set_time", backdrop: DirectionColor.cloud) {
                change(row.id, true)
                editedTime = row.id
            }
        }
    }

    private func on(_ row: DirectionJournalRow) -> Binding<Int> {
        Binding(get: { row.on ? 1 : 0 }, set: { change(row.id, $0 == 1) })
    }

    private func counter(adding: Bool, label: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Group {
                if adding {
                    DirectionIconView(.plus, size: DirectionSurfaceMetrics.smallIcon)
                } else {
                    Rectangle().fill(DirectionColor.carbon).frame(width: 10, height: DirectionStroke.hairline)
                }
            }
                .frame(width: 32, height: 32).background(DirectionColor.cloud, in: Circle())
                .frame(width: DirectionHeight.hitArea, height: DirectionHeight.hitArea).contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityLabel(Text(label, tableName: "Direction"))
    }
}

struct DirectionJournalEffects: View {
    struct Day: Identifiable {
        let id: String
        let label: String
        let answered: Bool?

        // swiftlint:disable:next unneeded_synthesized_initializer
        init(id: String, label: String, answered: Bool?) {
            self.id = id
            self.label = label
            self.answered = answered
        }
    }

    struct Effect: Identifiable {
        let id: UUID
        let name: String
        let subtitle: String
        let delta: Int?
        let locked: Bool

        // swiftlint:disable:next unneeded_synthesized_initializer
        init(id: UUID, name: String, subtitle: String, delta: Int?, locked: Bool) {
            self.id = id
            self.name = name
            self.subtitle = subtitle
            self.delta = delta
            self.locked = locked
        }
    }

    let days: [Day]
    let effects: [Effect]
    let window: Int?
    let close: () -> Void
    let open: () -> Void
    @Environment(\.locale) private var locale

    init(days: [Day], effects: [Effect], window: Int?, close: @escaping () -> Void, open: @escaping () -> Void) {
        self.days = days
        self.effects = effects
        self.window = window
        self.close = close
        self.open = open
    }

    var body: some View {
        VStack(spacing: 8) {
            DirectionCoverHeader("journal", back: true, close: close)
            ScrollView {
                VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                    week
                    DirectionBannerRow(DirectionWorkoutFormat.text("journal_yesterday", locale: locale),
                                       subtitle: DirectionWorkoutFormat.text(prompt, locale: locale), icon: .note, tint: DirectionColor.carbon,
                                       tile: days.last?.answered == false ? DirectionColor.volt.opacity(0.5) : DirectionColor.cloud,
                                       action: open)
                    Text("journal_effects_title", tableName: "Direction").directionText(.label).foregroundStyle(DirectionColor.muted)
                        .accessibilityIdentifier("direction.journal.effects")
                        .padding(.top, DirectionSpacing.controlPadding / 2).padding(.leading, DirectionSpacing.cardPadding)
                    if effects.isEmpty {
                        Text("journal_effects_unavailable", tableName: "Direction").directionText(.caption)
                            .padding(.horizontal, DirectionSpacing.cardPadding)
                    } else {
                        DirectionCard {
                            VStack(spacing: 0) {
                                ForEach(effects) { effect in
                                    effectRow(effect)
                                        .padding(.trailing, DirectionSpacing.controlPadding)
                                        .directionProfileDivider(after: effect.id != effects.last?.id, leading: DirectionSpacing.controlPadding)
                                }
                            }
                        }
                    }
                    if let window {
                        Text(String(DirectionWorkoutFormat.text("journal_effects_method", locale: locale, window))).directionText(.caption)
                            .foregroundStyle(DirectionColor.muted).padding(.horizontal, DirectionSpacing.cardPadding)
                    }
                }.padding(.horizontal, DirectionSpacing.cardPadding)
                    .directionEscape(close)
            }.scrollIndicators(.hidden)
        }.directionCoverSurface()
        .directionEscape(close)
    }

    private var prompt: String {
        switch days.last?.answered {
        case true?: return "journal_answered"
        case false?: return "journal_not_answered"
        case nil: return "live_not_available"
        }
    }

    private var week: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: DirectionSpacing.cardPadding) {
                HStack {
                    Text("journal_last_seven_days", tableName: "Direction").directionText(.cardTitle)
                    Spacer(minLength: 0)
                    Text(String(DirectionWorkoutFormat.text("journal_week_answered", locale: locale, days.count { $0.answered == true }, days.count)))
                        .directionText(.caption).foregroundStyle(DirectionColor.muted)
                }
                HStack(spacing: 0) {
                    ForEach(days) { day in
                        VStack(spacing: 6) {
                            Text(String(day.label)).directionText(.smallMedium).foregroundStyle(DirectionColor.muted)
                            Circle().fill(day.answered == true ? DirectionColor.carbon : DirectionColor.pure)
                                .overlay {
                                    if day.answered != true { Circle().strokeBorder(DirectionColor.hairline, lineWidth: 1.5) }
                                }
                                .frame(width: 28, height: 28)
                                .overlay {
                                    if day.answered == true {
                                        DirectionIconView(.check, size: DirectionSurfaceMetrics.smallIcon).foregroundStyle(DirectionColor.pure)
                                    }
                                }.accessibilityHidden(true)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityValue(Text(day.answered == true ? "journal_answered" : day.answered == false ? "journal_not_answered"
                                                 : "live_not_available", tableName: "Direction"))
                        if day.id != days.last?.id { Spacer(minLength: 0) }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .frame(minHeight: 112, alignment: .topLeading)
        }
    }

    private func effectRow(_ effect: Effect) -> some View {
        HStack(spacing: DirectionSpacing.cardGap) {
            VStack(alignment: .leading, spacing: 4) {
                Text(String(effect.name)).directionText(.bodyLMedium)
                Text(String(effect.subtitle)).directionText(.caption).foregroundStyle(DirectionColor.muted)
            }
            Spacer(minLength: 0)
            if let delta = effect.delta {
                VStack(alignment: .trailing, spacing: 4) {
                    HStack(spacing: DirectionControlMetrics.dotGap) {
                        if delta != 0 { DirectionStateDot(delta < 0 ? DirectionColor.strain : DirectionColor.recovery, alignedTo: .headline) }
                        Text(String(DirectionDetailFormat.signed(delta, locale: locale))).directionText(.headline)
                    }
                    Text("recovery", tableName: "Direction").directionText(.small).foregroundStyle(DirectionColor.muted)
                }
            } else if effect.locked {
                DirectionIconView(.lock, size: DirectionSurfaceMetrics.smallIcon)
                    .foregroundStyle(DirectionColor.muted).accessibilityHidden(true)
            } else {
                Text("journal_no_clear_effect", tableName: "Direction").directionText(.captionMedium).foregroundStyle(DirectionColor.muted)
            }
        }
        .padding(.leading, DirectionSpacing.controlPadding)
        .frame(minHeight: 64)
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview("Journal") {
    DirectionJournalFixtures.entry()
}

#Preview("Journal · Day") {
    DirectionJournalFixtures.entry(chooser: true)
}

#Preview("Journal · Earlier day") {
    DirectionJournalFixtures.entry(earlier: true)
}

#Preview("Journal · Offline") {
    DirectionJournalFixtures.entry(notice: "journal_save_offline", offline: true)
}

#Preview("Journal · Offline · Day not loaded") {
    DirectionJournalFixtures.entry(notice: "journal_day_offline", offline: true, missing: true, retry: {})
}

#Preview("Journal · Couldn’t save") {
    DirectionJournalFixtures.entry(notice: "journal_save_failed", retry: {})
}

#Preview("Habits and effects") {
    DirectionJournalEffects(days: DirectionJournalFixtures.days, effects: DirectionJournalFixtures.effects, window: 90, close: {}, open: {})
        .directionPresented()
}
#endif
