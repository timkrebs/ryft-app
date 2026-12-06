// The coach's brief in words (RFT-171, design-spec §3–§13): one pure mapper from the wire model (`CoachBrief`) and Today's
// strain so far to the display values the components in `Design/` take. It owns every sentence; the components only lay
// them out. No figure is computed or rounded: numbers are shown as served, and the only comparison is the strain so far
// against the served range (below / in / above). Unknown codes: a stance shows like `hold`; an unknown reason, lever,
// shift, change, effect or signal is skipped; an unknown quality is drawn as missing (a pillar) or estimated (a reason).
import Foundation

/// `CoachBriefPresentation(brief, strainSoFar:, now:, calendar:, locale:)` then read `card`, the rows, `coachRow(_:)` or
/// `why`. Pure and `Sendable`: no view, no actor, no clock of its own.
struct CoachBriefPresentation: Sendable {
    let brief: CoachBrief
    /// Today's strain so far from Today's score read (plan §13.6), not the brief; `nil` while not scored.
    let strainSoFar: Double?
    let now: Date
    /// The account's calendar; its time zone places `day` and the `HH:MM` times.
    let calendar: Calendar
    let locale: Locale
    /// The strings in `locale`'s language (`Bundle.strings(for:)`), so the words follow the locale the caller passes.
    let bundle: Bundle
    /// The times of day (`Clock`).
    let clock: Clock
    /// Today's score read belongs to another day than today: the Train row shows the range only, with no needle and no
    /// "not scored yet" (PR #184, finding 2).
    let scoreIsOtherDay: Bool
    /// Today's status from `AthleteStatusStore.isSet`, or nil while unknown.
    let statusIsSet: Bool?

    init(_ brief: CoachBrief, strainSoFar: Double?, now: Date, calendar: Calendar = .current, locale: Locale = .current,
         scoreIsOtherDay: Bool = false, statusIsSet: Bool? = nil) {
        self.brief = brief
        self.strainSoFar = strainSoFar
        self.scoreIsOtherDay = scoreIsOtherDay
        self.statusIsSet = statusIsSet
        self.now = now
        self.calendar = calendar
        self.locale = locale
        self.bundle = .strings(for: locale)
        self.clock = Clock(locale: locale)
    }

    /// The strain scale's top, as the Train row's unit and labels say it.
    static let strainScaleMax = 21.0
    /// The Recover ruler's default domain, 21:00 to 00:00 (design-spec §4.3), and its 5-minute ticks.
    static let sleepDomainStartHour = 21, sleepDomainEndHour = 24, sleepTickMinutes = 5

    // MARK: - The card

    var card: BriefCardContent {
        BriefCardContent(kicker: kicker, why: whyTitle, stance: stanceWord, line: line,
                         headerAccessibilityLabel: headerAccessibilityLabel, headerAccessibilityHint: whyHint,
                         train: trainRow, fuel: fuelRow, recover: recoverRow, guardrail: guardrail,
                         confidence: confidence, status: status)
    }

    /// The stance to show: the served one when known, else `hold`.
    var stance: CoachStance { brief.stance.resolved }

    var stanceWord: String { stanceWord(brief.stance) }

    func stanceWord(_ stance: CoachStance) -> String {
        switch stance.resolved {
        case .build:
            String(localized: "coach.stance.build", defaultValue: "Build", bundle: bundle, locale: locale,
                   comment: "Coach stance word: today the plan builds (a fuller day).")
        case .ease:
            String(localized: "coach.stance.ease", defaultValue: "Ease", bundle: bundle, locale: locale,
                   comment: "Coach stance word: today the plan eases off.")
        case .recover:
            String(localized: "coach.stance.recover", defaultValue: "Recover", bundle: bundle, locale: locale,
                   comment: "Coach stance word: today the plan puts recovery and fuel first.")
        case .paused:
            String(localized: "coach.stance.paused", defaultValue: "Paused", bundle: bundle, locale: locale,
                   comment: "Coach stance word: the plan is paused while a status is set.")
        default:
            String(localized: "coach.stance.hold", defaultValue: "Hold", bundle: bundle, locale: locale,
                   comment: "Coach stance word: today the plan holds steady.")
        }
    }

    /// "Today's brief"; stale: "From yesterday · Sun 17 Jan" or "From Sun 17 Jan".
    var kicker: String {
        guard brief.stale, let day = dayDate else {
            return String(localized: "coach.card.kicker", defaultValue: "Today's brief", bundle: bundle, locale: locale,
                          comment: "Coach card: the kicker over the stance word.")
        }
        let date = shortDate(day)
        return isYesterday(day)
            ? String(localized: "coach.card.stale.yesterday", defaultValue: "From yesterday · \(date)", bundle: bundle, locale: locale,
                     comment: "Coach card: the kicker of yesterday's brief; the date, e.g. Sun 17 Jan.")
            : String(localized: "coach.card.stale.day", defaultValue: "From \(date)", bundle: bundle, locale: locale,
                     comment: "Coach card: the kicker of an older brief; the date, e.g. Sun 17 Jan.")
    }

    /// The stale suffix VoiceOver adds to the header: "From yesterday, Sunday 17 January."
    private var staleSpoken: String? {
        guard brief.stale, let day = dayDate else { return nil }
        let date = longDate(day)
        return isYesterday(day)
            ? String(localized: "coach.card.stale.yesterday.a11y", defaultValue: "From yesterday, \(date).", bundle: bundle, locale: locale,
                     comment: "VoiceOver, coach card: said after a stale brief's line; the long date, e.g. Sunday 17 January.")
            : String(localized: "coach.card.stale.day.a11y", defaultValue: "From \(date).", bundle: bundle, locale: locale,
                     comment: "VoiceOver, coach card: said after an older brief's line; the long date.")
    }

    private var whyTitle: String {
        String(localized: "coach.card.why", defaultValue: "Why", bundle: bundle, locale: locale,
               comment: "Coach card: beside the kicker, opens how today was decided.")
    }

    private var whyHint: String {
        String(localized: "coach.card.why.hint", defaultValue: "Opens how today was decided", bundle: bundle, locale: locale,
               comment: "VoiceOver hint on the coach card's stance and on a coach row.")
    }

    var headerAccessibilityLabel: String {
        if let datedPausedLine = datedPausedLine(spoken: true) {
            return Self.sentences([stanceWord, datedPausedLine])
        }
        return Self.sentences([stanceWord, line, staleSpoken ?? ""])
    }

    func datedPausedLine(spoken: Bool = false) -> String? {
        guard stance == .paused, let day = datedDays?.day else { return nil }
        let date = spoken ? longDate(day) : shortDate(day)
        return String(localized: "coach.line.paused.dated", defaultValue: "Your training range was paused on \(date).",
                      bundle: bundle, locale: locale,
                      comment: "Coach card and Why sheet for a past brief: the day the training range was paused.")
    }

    // MARK: - The one line (design-spec §3.5)

    /// Up to two sentences under the stance word.
    var line: String { lineSentences.joined(separator: " ") }

    var lineSentences: [String] {
        if stance == .paused { return [pausedLine] }
        if stance == .recover { return [availabilityLine] }
        if brief.calibration != nil && stance == .hold { return [calibratingLine] }
        if Self.confidenceKind(brief.confidence.recovery) == .missing { return [noRecoveryLine] }
        let mapped = brief.reasons.compactMap(cardSentence)
        let hasLoadOrFuel = mapped.contains { $0.pillar != .recovery }
        var sentences = Array(mapped.filter { !(hasLoadOrFuel && $0.code == .recoveryMedium) }.map(\.text).prefix(2))
        let hasLoad = brief.reasons.contains { $0.code == .loadAboveUsual || $0.code == .loadBelowUsual }
        if stance == .build && !hasLoad && sentences.count < 2 {
            sentences.append(String(localized: "coach.line.loadAsUsual", defaultValue: "Your load is as usual.", bundle: bundle, locale: locale,
                                    comment: "Coach card line: the training load is at the account's usual."))
        }
        if stance == .hold && !hasLoadOrFuel && sentences.count < 2 {
            sentences.append(String(localized: "coach.line.steady", defaultValue: "A steady day.", bundle: bundle, locale: locale,
                                    comment: "Coach card line: a hold day with nothing but recovery behind it."))
        }
        return sentences
    }

    private struct CardSentence {
        let code: CoachReasonCode
        let pillar: CoachPillar
        let text: String
    }

    private func cardSentence(_ reason: CoachReason) -> CardSentence? {
        let text: String
        let pillar: CoachPillar
        switch reason.code {
        case .recoveryHigh:
            pillar = .recovery
            text = String(localized: "coach.line.recoveryHigh", defaultValue: "Recovery is high.", bundle: bundle, locale: locale,
                          comment: "Coach card line: recovery is in its high band.")
        case .recoveryMedium:
            pillar = .recovery
            text = String(localized: "coach.line.recoveryModerate", defaultValue: "Recovery is moderate.", bundle: bundle, locale: locale,
                          comment: "Coach card line: recovery is in its moderate band.")
        case .recoveryLow:
            pillar = .recovery
            text = String(localized: "coach.line.recoveryLow", defaultValue: "Recovery is low.", bundle: bundle, locale: locale,
                          comment: "Coach card line: recovery is in its low band.")
        case .loadAboveUsual:
            pillar = .training
            text = String(localized: "coach.line.loadAbove", defaultValue: "Your load is above your usual.", bundle: bundle, locale: locale,
                          comment: "Coach card line: this week's training load is above the account's usual.")
        case .loadBelowUsual:
            pillar = .training
            text = String(localized: "coach.line.loadBelow", defaultValue: "Your load is below your usual.", bundle: bundle, locale: locale,
                          comment: "Coach card line: this week's training load is below the account's usual.")
        case .fuelLow:
            pillar = .fuel
            if let days = reason.days {
                text = String(localized: "coach.line.fuelLow", defaultValue: "You've eaten under your plan for \(days) days.",
                              bundle: bundle, locale: locale, comment: "Coach card line: intake under the fuel plan for a number of days (plural).")
            } else {
                text = String(localized: "coach.line.fuelLow.undated", defaultValue: "You've eaten under your plan.",
                              bundle: bundle, locale: locale, comment: "Coach card line: intake under the fuel plan, no day count served.")
            }
        case .availabilityYellow, .availabilityRed:
            pillar = .fuel
            text = availabilityLine
        case .underfueledYesterday:
            pillar = .fuel
            text = String(localized: "coach.line.underfueled", defaultValue: "Yesterday's fuel was under your plan.",
                          bundle: bundle, locale: locale, comment: "Coach card line: yesterday's intake was under the fuel plan.")
        default:
            // Status codes speak through the paused stance; unknown codes are skipped.
            return nil
        }
        return CardSentence(code: reason.code, pillar: pillar, text: text)
    }

    private var pausedLine: String {
        if let dated = datedPausedLine() { return dated }
        // Descriptive only (D11): no advice, which would be wrong for a traveller and borders on a medical instruction.
        return String(localized: "coach.line.paused", defaultValue: "Your training range is paused until you change your status.",
               bundle: bundle, locale: locale,
               comment: "Coach card line under the stance word Paused: a status is set, so the training range is paused (fuel and sleep stay). Descriptive only, no advice.")
    }

    private var calibratingLine: String {
        String(localized: "coach.line.calibrating", defaultValue: "Your baseline is still building.", bundle: bundle, locale: locale,
               comment: "Coach card line: the baselines are still calibrating.")
    }

    private var noRecoveryLine: String {
        String(localized: "coach.line.noRecovery", defaultValue: "There is no recovery yet today.", bundle: bundle, locale: locale,
               comment: "Coach card line: no recovery score yet today.")
    }

    /// "Your fuel has been under your plan since Sat 16 Jan." (from the guardrail's `since`), else undated.
    private var availabilityLine: String {
        if let since = brief.guardrails.first.flatMap({ DayFormat.date(from: $0.since, calendar: calendar) }) {
            let date = shortDate(since)
            return String(localized: "coach.line.availability", defaultValue: "Your fuel has been under your plan since \(date).",
                          bundle: bundle, locale: locale, comment: "Coach card line: fuel under the plan since a day, e.g. Sat 16 Jan.")
        }
        return String(localized: "coach.line.availability.undated", defaultValue: "Your fuel has been under your plan.",
                      bundle: bundle, locale: locale, comment: "Coach card line: fuel has been under the plan (no start day).")
    }

    // MARK: - Train (design-spec §4.1)

    var trainRow: BriefRowContent {
        let label = String(localized: "coach.train.label", defaultValue: "Train", bundle: bundle, locale: locale,
                           comment: "Coach card: the Train row's label.")
        guard let range = brief.train.strainTarget, let zone = RulerScale.zone(lo: range.min, hi: range.max) else {
            let (caption, offersCheckIn) = noRangeCaption
            let checkIn = offersCheckIn ? checkInActionTitle : nil
            return BriefRowContent(pillar: .train, label: label, value: Fmt.placeholder, unit: nil,
                                   ruler: strainRuler(zone: nil, needle: nil), macros: [], tag: nil, delta: nil,
                                   captions: [caption], actionTitle: checkIn,
                                   accessibilityLabel: Self.sentences([label, caption]))
        }
        let lo = strain(range.min), hi = strain(range.max)
        let spokenRange = String(localized: "coach.train.a11y.range", defaultValue: "Strain target \(lo) to \(hi) of 21",
                                 bundle: bundle, locale: locale, comment: "VoiceOver, coach Train row: the suggested strain range on the 0 to 21 scale.")
        let caption: String
        let spoken: [String]
        var needle: Double?
        if brief.stale || scoreIsOtherDay {
            caption = String(localized: "coach.train.rangeOnly", defaultValue: "Suggested range", bundle: bundle, locale: locale,
                             comment: "Coach Train row caption: the range alone, without today's strain (a stale brief, or a score from another day).")
            if brief.stale, let day = dayDate {
                let date = longDate(day)
                spoken = [String(localized: "coach.train.a11y.rangeFrom", defaultValue: "Strain target \(lo) to \(hi) of 21, from \(date)",
                                 bundle: bundle, locale: locale, comment: "VoiceOver, coach Train row: a stale brief's range and its long date.")]
            } else {
                spoken = [spokenRange]
            }
        } else if let sofar = strainSoFar, sofar.isFinite {
            needle = sofar
            let value = strain(sofar)
            // Compared as shown, one decimal (`Fmt.strain`'s rule): 15.24 reads "15.2" and is in a range up to 15.2.
            let shown = sofar.servedRounded(toPlaces: 1)
            if shown < range.min {
                caption = String(localized: "coach.train.below", defaultValue: "\(value) so far · below the range", bundle: bundle, locale: locale,
                                 comment: "Coach Train row caption: today's strain so far is below the suggested range.")
                spoken = [spokenRange, String(localized: "coach.train.a11y.below", defaultValue: "\(value) so far, below the range",
                                              bundle: bundle, locale: locale, comment: "VoiceOver, coach Train row: strain so far, below the range.")]
            } else if shown > range.max {
                caption = String(localized: "coach.train.above", defaultValue: "\(value) so far · above the range", bundle: bundle, locale: locale,
                                 comment: "Coach Train row caption: today's strain so far is above the suggested range.")
                spoken = [spokenRange, String(localized: "coach.train.a11y.above", defaultValue: "\(value) so far, above the range",
                                              bundle: bundle, locale: locale, comment: "VoiceOver, coach Train row: strain so far, above the range.")]
            } else {
                caption = String(localized: "coach.train.inside", defaultValue: "\(value) so far · in the range", bundle: bundle, locale: locale,
                                 comment: "Coach Train row caption: today's strain so far is inside the suggested range.")
                spoken = [spokenRange, String(localized: "coach.train.a11y.inside", defaultValue: "\(value) so far, in the range",
                                              bundle: bundle, locale: locale, comment: "VoiceOver, coach Train row: strain so far, in the range.")]
            }
        } else {
            caption = String(localized: "coach.train.notScored", defaultValue: "Not scored yet today", bundle: bundle, locale: locale,
                             comment: "Coach Train row caption: no strain scored yet today.")
            spoken = [spokenRange, caption]
        }
        return BriefRowContent(pillar: .train, label: label, value: "\(lo)–\(hi)", unit: strainUnit,
                               ruler: strainRuler(zone: zone, needle: needle), macros: [], tag: nil, delta: nil,
                               captions: [caption], actionTitle: nil, accessibilityLabel: Self.sentences([label] + spoken))
    }

    /// Why there is no range, and whether the row offers "Check in" (the brief's `levers` hold `check_in`).
    private var noRangeCaption: (String, Bool) {
        if stance == .paused {
            if let day = datedDays?.day {
                let date = shortDate(day)
                return (String(localized: "coach.train.noRange.paused.dated", defaultValue: "No range on \(date)",
                               bundle: bundle, locale: locale, comment: "Coach Train row caption on the day of a past pause."), false)
            }
            return (String(localized: "coach.train.noRange.paused", defaultValue: "No range while your status is set",
                           bundle: bundle, locale: locale, comment: "Coach Train row caption: no strain range while a status is set."), false)
        }
        if Self.confidenceKind(brief.confidence.recovery) == .missing {
            return (String(localized: "coach.train.noRange.recovery", defaultValue: "No range without a recovery yet",
                           bundle: bundle, locale: locale, comment: "Coach Train row caption: no strain range until there is a recovery."),
                    brief.levers.contains { $0.code == .checkIn })
        }
        if brief.calibration != nil {
            return (String(localized: "coach.train.noRange.calibrating", defaultValue: "No range while your baseline builds",
                           bundle: bundle, locale: locale, comment: "Coach Train row caption: no strain range while the baselines calibrate."), false)
        }
        return (String(localized: "coach.train.noRange", defaultValue: "No range today", bundle: bundle, locale: locale,
                       comment: "Coach Train row caption: no strain range today."), false)
    }

    private var checkInActionTitle: String {
        String(localized: "coach.lever.checkIn.action", defaultValue: "Check in", bundle: bundle, locale: locale,
               comment: "Coach: the link that opens the morning check-in.")
    }

    private var strainUnit: String {
        String(localized: "coach.train.unit", defaultValue: "of 21", bundle: bundle, locale: locale,
               comment: "Coach Train row: the unit after the strain range (the 0 to 21 scale).")
    }

    private func strainRuler(zone: ClosedRange<Double>?, needle: Double?, compact: Bool = false) -> BriefRulerContent {
        BriefRulerContent(range: 0...Self.strainScaleMax, zone: zone, needle: needle,
                          tickCount: compact ? RulerScale.Ticks.strainCompact : RulerScale.Ticks.strain,
                          labels: compact ? [] : [Fmt.integer(0, locale: locale), Fmt.integer(Self.strainScaleMax, locale: locale)],
                          tint: .strain, compact: compact)
    }

    // MARK: - Fuel (design-spec §4.2)

    var fuelRow: BriefRowContent {
        let label = String(localized: "coach.fuel.label", defaultValue: "Fuel", bundle: bundle, locale: locale,
                           comment: "Coach card: the Fuel row's label.")
        guard let fuel = brief.fuel else {
            let captions = [noPlanLine, setupLine].compactMap { $0 }
            return BriefRowContent(pillar: .fuel, label: label, value: Fmt.placeholder, unit: nil, ruler: nil, macros: [],
                                   tag: nil, delta: nil, captions: captions, actionTitle: nil,
                                   accessibilityLabel: Self.sentences([label] + captions))
        }
        let kcal = Fmt.integer(Double(fuel.energyKcal), locale: locale)
        let tag = deficitTag(fuel.deficit)
        var delta: String?
        var spokenDelta: String?
        if let d = fuel.delta, d.energyKcal != 0 {
            let signed = signedInteger(Double(d.energyKcal))
            let size = Fmt.integer(Double(abs(d.energyKcal)), locale: locale)
            // A brief that is not today's compares its own day with the day before it, by date, as the Why sheet does
            // (`datedDays`; PR #183, Codex r2 finding 6): "yesterday's plan" would be the reader's yesterday.
            if let days = datedDays {
                let before = shortDate(days.before)
                let spokenBefore = longDate(days.before)
                delta = String(localized: "coach.fuel.delta.dated", defaultValue: "\(signed) kcal vs the plan for \(before)", bundle: bundle,
                               locale: locale,
                               comment: "Coach Fuel row of a brief that is not today's: its plan against the day before's (signed kcal, e.g. +250; that day's short date, e.g. Sat 16 Jan).")
                spokenDelta = d.energyKcal > 0
                    ? String(localized: "coach.fuel.delta.up.a11y.dated", defaultValue: "\(size) kilocalories more than the plan for \(spokenBefore)",
                             bundle: bundle, locale: locale,
                             comment: "VoiceOver, coach Fuel row of a brief that is not today's: its plan is higher than the day before's (that day's long date, e.g. Saturday 16 January) by this much.")
                    : String(localized: "coach.fuel.delta.down.a11y.dated", defaultValue: "\(size) kilocalories fewer than the plan for \(spokenBefore)",
                             bundle: bundle, locale: locale,
                             comment: "VoiceOver, coach Fuel row of a brief that is not today's: its plan is lower than the day before's (that day's long date, e.g. Saturday 16 January) by this much.")
            } else {
                delta = String(localized: "coach.fuel.delta", defaultValue: "\(signed) kcal vs yesterday's plan", bundle: bundle, locale: locale,
                               comment: "Coach Fuel row: today's plan against yesterday's, signed kcal, e.g. +250.")
                spokenDelta = d.energyKcal > 0
                    ? String(localized: "coach.fuel.delta.up.a11y", defaultValue: "\(size) kilocalories more than yesterday's plan",
                             bundle: bundle, locale: locale, comment: "VoiceOver, coach Fuel row: today's plan is higher than yesterday's by this much.")
                    : String(localized: "coach.fuel.delta.down.a11y", defaultValue: "\(size) kilocalories fewer than yesterday's plan",
                             bundle: bundle, locale: locale, comment: "VoiceOver, coach Fuel row: today's plan is lower than yesterday's by this much.")
            }
        }
        let notCounted = Self.confidenceKind(brief.confidence.fuel) == .missing ? notCountedLine : nil
        let spoken = [label,
                      String(localized: "coach.fuel.kcal.a11y", defaultValue: "\(kcal) kilocalories", bundle: bundle, locale: locale,
                             comment: "VoiceOver, coach Fuel row: the day's energy target."),
                      spokenMacros(fuel), tag, spokenDelta, notCounted].compactMap { $0 }
        return BriefRowContent(pillar: .fuel, label: label, value: kcal, unit: kcalUnit, ruler: nil, macros: macros(fuel),
                               tag: tag, delta: delta, captions: [notCounted].compactMap { $0 }, actionTitle: nil,
                               accessibilityLabel: Self.sentences(spoken))
    }

    private var kcalUnit: String {
        String(localized: "coach.fuel.kcal", defaultValue: "kcal", bundle: bundle, locale: locale, comment: "Coach Fuel row: the energy unit.")
    }

    private func macros(_ fuel: CoachFuel) -> [MacroContent] {
        let grams = String(localized: "coach.macro.grams", defaultValue: "g", bundle: bundle, locale: locale,
                           comment: "Coach Fuel row: the unit after a macro's grams.")
        return [
            MacroContent(kind: .protein, name: String(localized: "coach.macro.protein", defaultValue: "Protein", bundle: bundle, locale: locale,
                                                      comment: "Coach Fuel row: the protein macro."),
                         value: Fmt.integer(Double(fuel.proteinG), locale: locale), unit: grams),
            MacroContent(kind: .carbohydrate, name: String(localized: "coach.macro.carbs", defaultValue: "Carbs", bundle: bundle, locale: locale,
                                                           comment: "Coach Fuel row: the carbohydrate macro."),
                         value: Fmt.integer(Double(fuel.carbG), locale: locale), unit: grams),
            MacroContent(kind: .fat, name: String(localized: "coach.macro.fat", defaultValue: "Fat", bundle: bundle, locale: locale,
                                                  comment: "Coach Fuel row: the fat macro."),
                         value: Fmt.integer(Double(fuel.fatG), locale: locale), unit: grams),
        ]
    }

    private func spokenMacros(_ fuel: CoachFuel) -> String {
        String(localized: "coach.fuel.macros.a11y",
               defaultValue: "Protein \(fuel.proteinG) grams, carbohydrate \(fuel.carbG) grams, fat \(fuel.fatG) grams",
               bundle: bundle, locale: locale, comment: "VoiceOver, coach Fuel row: the three macros in grams.")
    }

    private func deficitTag(_ deficit: CoachDeficit) -> String? {
        switch deficit {
        case .loosened:
            String(localized: "coach.fuel.tag.halved", defaultValue: "Deficit halved today", bundle: bundle, locale: locale,
                   comment: "Coach Fuel row tag: today's calorie deficit runs at half.")
        case .paused:
            String(localized: "coach.fuel.tag.paused", defaultValue: "Deficit paused today", bundle: bundle, locale: locale,
                   comment: "Coach Fuel row tag: today's calorie deficit is paused.")
        default:
            nil
        }
    }

    var notCountedLine: String {
        String(localized: "coach.fuel.notCounted", defaultValue: "Fuel counts once 2 of your last 3 days are logged.",
               bundle: bundle, locale: locale, comment: "Coach Fuel row: why fuel does not count yet (too few logged days).")
    }

    var noPlanLine: String {
        String(localized: "coach.fuel.noPlan", defaultValue: "No fuel plan yet", bundle: bundle, locale: locale,
               comment: "Coach Fuel row: there is no fuel plan.")
    }

    /// "Add your goal, your height and your weight to get fuel targets." from `setup.missing` in served order; the consent
    /// line when consent is missing; `nil` when ready or nothing known is missing (design-spec §13.7).
    var setupLine: String? {
        guard brief.setup.state.resolved != .ready else { return nil }
        if brief.setup.missing.contains(.consent) {
            return String(localized: "coach.fuel.noPlan.consent", defaultValue: "Allow nutrition data to get fuel targets.",
                          bundle: bundle, locale: locale, comment: "Coach Fuel row: the fuel plan needs the nutrition consent.")
        }
        let needs: [String] = brief.setup.missing.compactMap { need in
            switch need {
            case .goal:
                String(localized: "coach.setup.goal", defaultValue: "your goal", bundle: bundle, locale: locale,
                       comment: "Coach setup, in a list: the account's goal.")
            case .height:
                String(localized: "coach.setup.height", defaultValue: "your height", bundle: bundle, locale: locale,
                       comment: "Coach setup, in a list: the account's height.")
            case .weight:
                String(localized: "coach.setup.weight", defaultValue: "your weight", bundle: bundle, locale: locale,
                       comment: "Coach setup, in a list: the account's weight.")
            case .birthYear:
                String(localized: "coach.setup.birthYear", defaultValue: "your birth year", bundle: bundle, locale: locale,
                       comment: "Coach setup, in a list: the account's birth year.")
            case .nutritionAccess:
                String(localized: "coach.setup.nutritionAccess", defaultValue: "nutrition access", bundle: bundle, locale: locale,
                       comment: "Coach setup, in a list: access to nutrition data in Apple Health.")
            default:
                nil
            }
        }
        guard !needs.isEmpty else { return nil }
        let list = needs.formatted(.list(type: .and).locale(locale))
        return String(localized: "coach.fuel.noPlan.add", defaultValue: "Add \(list) to get fuel targets.", bundle: bundle, locale: locale,
                      comment: "Coach Fuel row: what to add for a fuel plan; a list, e.g. your goal, your height and your weight.")
    }

    // MARK: - Recover (design-spec §4.3)

    var recoverRow: BriefRowContent {
        let label = String(localized: "coach.recover.label", defaultValue: "Recover", bundle: bundle, locale: locale,
                           comment: "Coach card: the Recover row's label.")
        guard let window = sleepWindow else {
            let captions = noWindowLines
            return BriefRowContent(pillar: .recover, label: label, value: Fmt.placeholder, unit: nil,
                                   ruler: sleepRuler(nil), macros: [], tag: nil, delta: nil, captions: captions,
                                   actionTitle: nil, accessibilityLabel: Self.sentences([label] + captions))
        }
        let spoken = String(localized: "coach.recover.a11y",
                            defaultValue: "Bedtime between \(window.from) and \(window.to). Sleep need \(window.spokenNeed), wake at \(window.wake)",
                            bundle: bundle, locale: locale, comment: "VoiceOver, coach Recover row: the bedtime window, the sleep need, the wake time.")
        return BriefRowContent(pillar: .recover, label: label, value: "\(window.from)–\(window.to)", unit: nil,
                               ruler: sleepRuler(window), macros: [], tag: nil, delta: nil, captions: [window.caption],
                               actionTitle: nil, accessibilityLabel: Self.sentences([label, spoken]))
    }

    private var noWindowLines: [String] {
        [String(localized: "coach.recover.none", defaultValue: "No sleep window yet", bundle: bundle, locale: locale,
                comment: "Coach Recover row: there is no sleep window."),
         String(localized: "coach.recover.none.why", defaultValue: "It appears once RYFT knows your usual wake time.",
                bundle: bundle, locale: locale, comment: "Coach Recover row: when the sleep window appears.")]
    }

    /// Tonight's window in words and on the ruler's minute axis.
    struct SleepWindow: Equatable, Sendable {
        let from: String
        let to: String
        let wake: String
        /// "Sleep need 7:45 · wake 06:45".
        let caption: String
        let spokenNeed: String
        /// Minutes after midnight of `day`, a time before noon counted on the next day; `nil` when a time does not parse.
        let fromMinute: Int?
        let toMinute: Int?
    }

    var sleepWindow: SleepWindow? {
        guard let r = brief.recover else { return nil }
        let from = clockTime(r.bedtimeFrom), to = clockTime(r.bedtimeTo), wake = clockTime(r.wake)
        let need = Fmt.clock(minutes: r.needMin)
        let caption = String(localized: "coach.recover.need", defaultValue: "Sleep need \(need) · wake \(wake)", bundle: bundle, locale: locale,
                             comment: "Coach Recover row caption: the sleep need (hours:minutes) and the wake time.")
        var fromMinute = Self.eveningMinute(r.bedtimeFrom)
        var toMinute = Self.eveningMinute(r.bedtimeTo)
        if let f = fromMinute, let t = toMinute, t < f { toMinute = t + 1440 }
        if fromMinute == nil || toMinute == nil { fromMinute = nil; toMinute = nil }
        return SleepWindow(from: from, to: to, wake: wake, caption: caption,
                           spokenNeed: Fmt.spokenDuration(minutes: r.needMin, locale: locale),
                           fromMinute: fromMinute, toMinute: toMinute)
    }

    /// "HH:MM" to minutes after midnight, a time before noon counted on the next day (a bedtime past midnight).
    static func eveningMinute(_ hhmm: String) -> Int? {
        let parts = hhmm.split(separator: ":")
        guard parts.count == 2, let h = Int(parts[0]), let m = Int(parts[1]), (0..<24).contains(h), (0..<60).contains(m) else {
            return nil
        }
        let minute = h * 60 + m
        return minute < 12 * 60 ? minute + 1440 : minute
    }

    /// The ruler's domain in whole hours: 21:00–00:00, widened by whole hours to hold the window (never clipped).
    static func sleepDomain(fromMinute: Int?, toMinute: Int?) -> (startHour: Int, endHour: Int) {
        var start = sleepDomainStartHour, end = sleepDomainEndHour
        if let f = fromMinute { start = min(start, f / 60) }
        if let t = toMinute { end = max(end, (t + 59) / 60) }
        return (start, end)
    }

    private func sleepRuler(_ window: SleepWindow?, compact: Bool = false) -> BriefRulerContent {
        let (startHour, endHour) = Self.sleepDomain(fromMinute: window?.fromMinute, toMinute: window?.toMinute)
        let span = Double((endHour - startHour) * 60)
        var zone: ClosedRange<Double>?
        if let f = window?.fromMinute, let t = window?.toMinute {
            zone = RulerScale.zone(lo: Double(f - startHour * 60), hi: Double(t - startHour * 60))
        }
        let labels = compact ? [] : [hourLabel(startHour), hourLabel(endHour)]
        return BriefRulerContent(range: 0...span, zone: zone, needle: nil,
                                 tickCount: (endHour - startHour) * 60 / Self.sleepTickMinutes + 1,
                                 labels: labels, tint: .sleep, compact: compact)
    }

    /// An hour of the clock for the ruler's ends ("21:00", "00:00"; "9:00 PM"); 24 is midnight.
    private func hourLabel(_ hour: Int) -> String {
        clock.string(hour: hour % 24, minute: 0)
    }

    /// A served `HH:MM` as a time of day (`Clock`); as served when it does not parse.
    private func clockTime(_ hhmm: String) -> String {
        let parts = hhmm.split(separator: ":")
        guard parts.count == 2, let h = Int(parts[0]), let m = Int(parts[1]), (0..<24).contains(h), (0..<60).contains(m) else {
            return hhmm
        }
        return clock.string(hour: h, minute: m)
    }

    /// The one formatter for the brief's times of day: bedtime from and to, wake, the ruler's ends. They are local `HH:MM`
    /// on the wire with no date, so they are formatted on a fixed GMT calendar: no account-day date math, and a night
    /// that changes the clocks can't shift them. A 24-hour locale always gets two-digit hours ("06:45", "00:00"); a
    /// 12-hour one the locale's hour and minute with its day period ("6:45 AM").
    struct Clock: Sendable {
        private let style: Date.FormatStyle

        init(locale: Locale) {
            var gmt = Calendar(identifier: .gregorian)
            gmt.timeZone = .gmt
            let base = Date.FormatStyle(locale: locale, calendar: gmt, timeZone: .gmt)
            style = Self.uses24Hour(locale)
                ? base.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)
                : base.hour(.defaultDigits(amPM: .abbreviated)).minute(.twoDigits)
        }

        static func uses24Hour(_ locale: Locale) -> Bool {
            locale.hourCycle == .zeroToTwentyThree || locale.hourCycle == .oneToTwentyFour
        }

        func string(hour: Int, minute: Int) -> String {
            Date(timeIntervalSince1970: TimeInterval(hour * 3600 + minute * 60)).formatted(style)
        }
    }

    // MARK: - Confidence (design-spec §5)

    static func confidenceKind(_ quality: CoachQuality) -> ConfidenceKind {
        switch quality {
        case .measured: .measured
        case .estimated: .estimated
        default: .missing
        }
    }

    var confidence: PillarConfidenceContent {
        let items = [confidenceItem(.training), confidenceItem(.recovery), confidenceItem(.fuel)]
        var progress: [PillarConfidenceContent.Progress] = []
        var spokenProgress: String?
        if let c = brief.calibration {
            if c.loadDays < c.loadDaysNeeded {
                progress.append(.init(label: String(localized: "coach.progress.load", defaultValue: "Load", bundle: bundle, locale: locale,
                                                    comment: "Coach confidence: the training-load baseline's progress row."),
                                      count: c.loadDays, needed: c.loadDaysNeeded, value: "\(c.loadDays)/\(c.loadDaysNeeded)"))
            }
            if c.nights < c.nightsNeeded {
                progress.append(.init(label: String(localized: "coach.progress.nights", defaultValue: "Nights", bundle: bundle, locale: locale,
                                                    comment: "Coach confidence: the nights baseline's progress row."),
                                      count: c.nights, needed: c.nightsNeeded, value: "\(c.nights)/\(c.nightsNeeded)"))
            }
            spokenProgress = String(localized: "coach.confidence.baseline.a11y",
                                    defaultValue: "Baseline building: load day \(c.loadDays) of \(c.loadDaysNeeded), night \(c.nights) of \(c.nightsNeeded).",
                                    bundle: bundle, locale: locale, comment: "VoiceOver, coach confidence: the baselines' progress while they calibrate.")
        }
        let title = String(localized: "coach.confidence.a11y", defaultValue: "Confidence", bundle: bundle, locale: locale,
                           comment: "VoiceOver, coach card: the confidence line's name.")
        // Spoken as one sentence: "Training missing, recovery estimated, fuel missing". The second and third pillar have
        // mid-sentence keys (English lower case, German nouns keep their capital); the code never changes case.
        let recoveryMid = String(localized: "coach.confidence.recovery.mid", defaultValue: "recovery", bundle: bundle, locale: locale,
                                 comment: "VoiceOver, coach confidence: the recovery pillar in the middle of a sentence.")
        let fuelMid = String(localized: "coach.confidence.fuel.mid", defaultValue: "fuel", bundle: bundle, locale: locale,
                             comment: "VoiceOver, coach confidence: the fuel pillar at the end of a sentence.")
        let list = [items[0].text,
                    confidenceText(recoveryMid, confidenceWord(items[1].kind)),
                    confidenceText(fuelMid, confidenceWord(items[2].kind))].joined(separator: ", ")
        return PillarConfidenceContent(items: items, progress: progress,
                                       accessibilityLabel: Self.sentences([title, list, spokenProgress ?? ""]))
    }

    private func confidenceItem(_ pillar: CoachPillar) -> PillarConfidenceContent.Item {
        let quality: CoachQuality
        let name: String
        switch pillar {
        case .training:
            quality = brief.confidence.training
            name = String(localized: "coach.confidence.training", defaultValue: "Training", bundle: bundle, locale: locale,
                          comment: "Coach confidence: the training pillar.")
        case .recovery:
            quality = brief.confidence.recovery
            name = String(localized: "coach.confidence.recovery", defaultValue: "Recovery", bundle: bundle, locale: locale,
                          comment: "Coach confidence: the recovery pillar.")
        default:
            quality = brief.confidence.fuel
            name = String(localized: "coach.confidence.fuel", defaultValue: "Fuel", bundle: bundle, locale: locale,
                          comment: "Coach confidence: the fuel pillar.")
        }
        let kind = Self.confidenceKind(quality)
        return .init(kind: kind, text: confidenceText(name, confidenceWord(kind)))
    }

    /// "Training measured": a pillar and its word.
    private func confidenceText(_ name: String, _ word: String) -> String {
        String(localized: "coach.confidence.item", defaultValue: "\(name) \(word)", bundle: bundle, locale: locale,
               comment: "Coach confidence: a pillar and its word, e.g. Training measured.")
    }

    private func confidenceWord(_ kind: ConfidenceKind) -> String {
        switch kind {
        case .measured:
            String(localized: "coach.confidence.measured", defaultValue: "measured", bundle: bundle, locale: locale,
                   comment: "Coach confidence word: the pillar rests on measured data.")
        case .estimated:
            String(localized: "coach.confidence.estimated", defaultValue: "estimated", bundle: bundle, locale: locale,
                   comment: "Coach confidence word: the pillar rests on an estimate.")
        case .missing:
            String(localized: "coach.confidence.missing", defaultValue: "missing", bundle: bundle, locale: locale,
                   comment: "Coach confidence word: the pillar has no data.")
        }
    }

    // MARK: - Status control (design-spec §6)

    /// Uses the current status when known, or today's stance when the brief is current.
    var status: BriefStatusContent {
        let prompt: String, action: String
        if statusIsSet ?? (datedDays == nil && stance == .paused) {
            prompt = String(localized: "coach.status.paused", defaultValue: "Your status is set.", bundle: bundle, locale: locale,
                            comment: "Coach card: the status control while a status is set (followed by the link Change it).")
            action = String(localized: "coach.status.change", defaultValue: "Change it", bundle: bundle, locale: locale,
                            comment: "Coach card: the link that changes the set status.")
        } else {
            prompt = String(localized: "coach.status.prompt", defaultValue: "Feeling off?", bundle: bundle, locale: locale,
                            comment: "Coach card: the status control's question (followed by the link Set a status).")
            action = String(localized: "coach.status.action", defaultValue: "Set a status", bundle: bundle, locale: locale,
                            comment: "Coach card: the link that opens the status sheet.")
        }
        return BriefStatusContent(prompt: prompt, action: action, accessibilityLabel: Self.sentences([prompt, action]))
    }

    // MARK: - Guardrail (design-spec §8)

    var guardrail: GuardrailPanelContent? {
        guard let g = brief.guardrails.first else { return nil }
        let title = String(localized: "coach.guardrail.title", defaultValue: "Fuel first", bundle: bundle, locale: locale,
                           comment: "Coach card: the guardrail panel's title (fuel comes before training).")
        let sinceDate = DayFormat.date(from: g.since, calendar: calendar)
        let since = sinceDate.map { date in
            let short = shortDate(date)
            return String(localized: "coach.guardrail.since", defaultValue: "Since \(short)", bundle: bundle, locale: locale,
                          comment: "Coach guardrail panel: the first day of the period, e.g. Sat 16 Jan.")
        }
        let spokenSince = sinceDate.map { date in
            let long = longDate(date)
            return String(localized: "coach.guardrail.since.a11y", defaultValue: "Since \(long).", bundle: bundle, locale: locale,
                          comment: "VoiceOver, coach guardrail panel: the first day of the period, long date.")
        }
        let changes: [String] = g.changed.compactMap { change in
            switch change {
            case .targetCapped:
                String(localized: "coach.guardrail.targetCapped", defaultValue: "Today's range is the lighter one.",
                       bundle: bundle, locale: locale, comment: "Coach guardrail panel: the strain range is capped to the light range.")
            case .deficitPaused:
                String(localized: "coach.guardrail.deficitPaused", defaultValue: "Your deficit is paused.", bundle: bundle, locale: locale,
                       comment: "Coach guardrail panel: the calorie deficit is paused.")
            case .energyRaised:
                String(localized: "coach.guardrail.energyRaised", defaultValue: "Your energy target is raised.", bundle: bundle, locale: locale,
                       comment: "Coach guardrail panel: the energy target is raised.")
            case .carbFloor:
                String(localized: "coach.guardrail.carbFloor", defaultValue: "Carbohydrate has a minimum today.", bundle: bundle, locale: locale,
                       comment: "Coach guardrail panel: carbohydrate has a floor today.")
            default:
                nil
            }
        }
        let changesTitle = changes.isEmpty ? nil
            : String(localized: "coach.guardrail.changed", defaultValue: "What changed", bundle: bundle, locale: locale,
                     comment: "Coach guardrail panel: the label over what the guardrail changed.")
        let clears = leverSentence(g.clearsWhen)
        let clearsTitle = clears == nil ? nil
            : String(localized: "coach.guardrail.clears", defaultValue: "What brings it back", bundle: bundle, locale: locale,
                     comment: "Coach guardrail panel: the label over what ends the guardrail.")
        let spokenClears = clears.map { lever in
            String(localized: "coach.guardrail.clears.a11y", defaultValue: "What brings it back: \(lever)", bundle: bundle, locale: locale,
                   comment: "VoiceOver, coach guardrail panel: what ends the guardrail; a lever sentence.")
        }
        return GuardrailPanelContent(title: title, since: since, changesTitle: changesTitle, changes: changes,
                                     clearsTitle: clearsTitle, clears: clears,
                                     accessibilityLabel: Self.sentences([title, spokenSince ?? ""] + changes + [spokenClears ?? ""]))
    }

    // MARK: - Levers (design-spec §13.6)

    /// One sentence per known lever, at most two, served order; none while paused.
    var leverLines: [String] {
        guard stance != .paused else { return [] }
        return Array(brief.levers.compactMap(leverSentence).prefix(2))
    }

    func leverSentence(_ step: CoachStep) -> String? {
        switch step.code {
        case .eatToPlan:
            if let days = step.days {
                return String(localized: "coach.lever.eatToPlan.days", defaultValue: "Eat to your plan for \(days) days.",
                              bundle: bundle, locale: locale, comment: "Coach lever: eat to the fuel plan for a number of days (plural).")
            }
            return String(localized: "coach.lever.eatToPlan", defaultValue: "Eat to your plan.", bundle: bundle, locale: locale,
                          comment: "Coach lever: eat to the fuel plan.")
        case .sleepWindow:
            if let w = sleepWindow {
                return String(localized: "coach.lever.sleepWindow", defaultValue: "Keep to your sleep window tonight: \(w.from)–\(w.to).",
                              bundle: bundle, locale: locale, comment: "Coach lever: keep to tonight's sleep window; the window's two times.")
            }
            return String(localized: "coach.lever.sleepWindow.plain", defaultValue: "Keep to your sleep window tonight.",
                          bundle: bundle, locale: locale, comment: "Coach lever: keep to tonight's sleep window (no window served).")
        case .easyDay:
            return String(localized: "coach.lever.easyDay", defaultValue: "Keep today easy.", bundle: bundle, locale: locale,
                          comment: "Coach lever: keep today's training easy.")
        case .checkIn:
            return String(localized: "coach.lever.checkIn", defaultValue: "Do your morning check-in.", bundle: bundle, locale: locale,
                          comment: "Coach lever: do the morning check-in.")
        default:
            return nil
        }
    }

    // MARK: - Coach rows (design-spec §10)

    func coachRow(_ slice: CoachRowContent.Slice) -> CoachRowContent {
        let kickerText = brief.stale ? kicker
            : String(localized: "coach.card.kicker.stance", defaultValue: "Today's brief · \(stanceWord)", bundle: bundle, locale: locale,
                     comment: "Coach row: the kicker with the stance word, e.g. Today's brief · Ease.")
        let spokenKicker = staleSpoken
            ?? String(localized: "coach.row.kicker.a11y", defaultValue: "Today's brief, \(stanceWord).", bundle: bundle, locale: locale,
                      comment: "VoiceOver, coach row: said first; the stance word.")
        switch slice {
        case .fitness:
            guard let range = brief.train.strainTarget, let zone = RulerScale.zone(lo: range.min, hi: range.max) else {
                let caption = noRangeCaption.0
                return CoachRowContent(slice: slice, kicker: kickerText, value: Fmt.placeholder, unit: nil,
                                       ruler: strainRuler(zone: nil, needle: nil, compact: true), macros: [], tag: nil,
                                       captions: [caption], accessibilityLabel: Self.sentences([spokenKicker, caption]),
                                       accessibilityHint: whyHint)
            }
            let lo = strain(range.min), hi = strain(range.max)
            let spoken = String(localized: "coach.row.fitness.a11y", defaultValue: "Strain range \(lo) to \(hi) of 21",
                                bundle: bundle, locale: locale, comment: "VoiceOver, coach Fitness row: the suggested strain range.")
            return CoachRowContent(slice: slice, kicker: kickerText, value: "\(lo)–\(hi)", unit: strainUnit,
                                   ruler: strainRuler(zone: zone, needle: nil, compact: true), macros: [], tag: nil,
                                   captions: [], accessibilityLabel: Self.sentences([spokenKicker, spoken]),
                                   accessibilityHint: whyHint)
        case .nutrition:
            guard let fuel = brief.fuel else {
                let captions = [noPlanLine, setupLine].compactMap { $0 }
                return CoachRowContent(slice: slice, kicker: kickerText, value: Fmt.placeholder, unit: nil, ruler: nil,
                                       macros: [], tag: nil, captions: captions,
                                       accessibilityLabel: Self.sentences([spokenKicker] + captions), accessibilityHint: whyHint)
            }
            let kcal = Fmt.integer(Double(fuel.energyKcal), locale: locale)
            let tag = deficitTag(fuel.deficit)
            let spoken = String(localized: "coach.row.nutrition.a11y", defaultValue: "Fuel plan \(kcal) kilocalories",
                                bundle: bundle, locale: locale, comment: "VoiceOver, coach Nutrition row: the day's energy target.")
            return CoachRowContent(slice: slice, kicker: kickerText, value: kcal, unit: kcalUnit, ruler: nil,
                                   macros: macros(fuel), tag: tag, captions: [],
                                   accessibilityLabel: Self.sentences([spokenKicker, spoken, spokenMacros(fuel), tag ?? ""]),
                                   accessibilityHint: whyHint)
        case .sleep:
            guard let window = sleepWindow else {
                let captions = noWindowLines
                return CoachRowContent(slice: slice, kicker: kickerText, value: Fmt.placeholder, unit: nil,
                                       ruler: sleepRuler(nil, compact: true), macros: [], tag: nil, captions: captions,
                                       accessibilityLabel: Self.sentences([spokenKicker] + captions), accessibilityHint: whyHint)
            }
            let spoken = String(localized: "coach.row.sleep.a11y",
                                defaultValue: "Sleep window \(window.from) to \(window.to). Need \(window.spokenNeed), wake at \(window.wake)",
                                bundle: bundle, locale: locale, comment: "VoiceOver, coach Sleep row: the window, the sleep need, the wake time.")
            return CoachRowContent(slice: slice, kicker: kickerText, value: "\(window.from)–\(window.to)", unit: nil,
                                   ruler: sleepRuler(window, compact: true), macros: [], tag: nil, captions: [window.caption],
                                   accessibilityLabel: Self.sentences([spokenKicker, spoken]), accessibilityHint: whyHint)
        }
    }

    // MARK: - Helpers

    private func strain(_ value: Double) -> String { Fmt.strain(value, locale: locale) }

    /// "+250", "−640": always signed, the minus the typographic one (as `Fmt.clock`), grouped in the locale.
    func signedInteger(_ value: Double) -> String {
        value.formatted(.number.served(digits: 0).sign(strategy: .always()).locale(locale))
            .replacingOccurrences(of: "-", with: "\u{2212}")
    }

    var dayDate: Date? { DayFormat.date(from: brief.day, calendar: calendar) }

    /// Whether `day` is the day before `now` in the account calendar.
    func isYesterday(_ day: Date) -> Bool {
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: now) else { return false }
        return calendar.isDate(day, inSameDayAs: yesterday)
    }

    /// "Sun 17 Jan" (the locale's order and words), with no-break spaces so a line never ends inside the date.
    func shortDate(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
            .weekday(.abbreviated).day().month(.abbreviated))
            .replacingOccurrences(of: " ", with: "\u{00A0}")
    }

    /// "Sunday 17 January", for VoiceOver.
    func longDate(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
            .weekday(.wide).day().month(.wide))
    }

    /// Joins parts as sentences: empty parts dropped, a full stop added where a part has no closing punctuation.
    static func sentences(_ parts: [String]) -> String {
        parts.filter { !$0.isEmpty }.map { part in
            guard let last = part.last, !".?!".contains(last) else { return part }
            return part + "."
        }
        .joined(separator: " ")
    }
}
