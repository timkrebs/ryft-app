// The coach rows in Fitness, Nutrition and Sleep in words (RFT-171, steps 3–5 design-spec §5, design note §5): one slice
// of the brief per tab, from the same mapper as the card, so a row never says what the card doesn't. No new rule: the
// strain "so far" words are the Train row's, the Nutrition delta line is the Why sheet's own sentence (with #183's rest-day
// rule), the tag is the Fuel row's. Fitness draws no needle (Strain's hero ruler is right above it).
import Foundation

extension CoachRowContent {
    /// The account withdrew elsewhere. The Nutrition row can open consent without displaying any brief data.
    static func reviewConsent(locale: Locale) -> Self {
        let bundle = Bundle.strings(for: locale)
        let kicker = String(localized: "coach.card.kicker", defaultValue: "Today's brief", bundle: bundle, locale: locale)
        let review = String(localized: "coach.consent.review", defaultValue: "Review consent", bundle: bundle, locale: locale)
        let hint = String(localized: "coach.row.consent.hint", defaultValue: "Opens your consent", bundle: bundle, locale: locale)
        return Self(slice: .nutrition, kicker: kicker, value: Fmt.placeholder, unit: nil, ruler: nil, macros: [], noun: nil, tag: nil,
                    captions: [review], accessibilityLabel: "\(kicker). \(review).", accessibilityHint: hint, opens: .consent)
    }
}

extension CoachBriefPresentation {
    /// The row for `slice`. Kicker "Today's brief · Ease" (a stance the app doesn't know reads Hold), or the card's dated
    /// kicker on a stale brief. Pure: the gate (flag, `app.structure_v2`, the tab's day) is `CoachBriefModel.row`'s, and so
    /// is `consentCanHelp`: the no-plan Nutrition row offers the consent screen only
    /// when agreeing can help.
    func coachRow(_ slice: CoachRowContent.Slice, consentCanHelp: Bool = false, sleepDurationInUnits: Bool = false) -> CoachRowContent {
        switch slice {
        case .fitness: fitnessCoachRow
        case .nutrition: nutritionCoachRow(consentCanHelp: consentCanHelp)
        case .sleep: sleepCoachRow(durationInUnits: sleepDurationInUnits)
        }
    }

    // MARK: kicker

    /// A no-break space before the "·" (EN and DE): wrapped at AX3, the separator ends the first line, never starts the
    /// second.
    private var rowKicker: String {
        brief.stale ? kicker
            : String(localized: "coach.card.kicker.stance", defaultValue: "Today's brief\u{00A0}· \(stanceWord)", bundle: bundle,
                     locale: locale, comment: "Coach row: the kicker with the stance word, e.g. Today's brief · Ease.")
    }

    /// Said first: "Today's brief, Ease." or, stale, "From yesterday, Sunday 17 January."
    private var rowSpokenKicker: String {
        staleSpoken
            ?? String(localized: "coach.row.kicker.a11y", defaultValue: "Today's brief, \(stanceWord).", bundle: bundle, locale: locale,
                      comment: "VoiceOver, coach row: said first; the stance word.")
    }

    // MARK: Fitness

    /// The range with a compact ruler (no needle), the noun, then today's strain so far in words: below, in, above, or
    /// "Not scored yet today". A dated brief, or a strain from another day than the brief's, shows the range alone. Paused,
    /// calibrating, no recovery: "–", the pending ruler and the card's no-range caption (no Check in link on a row).
    private var fitnessCoachRow: CoachRowContent {
        guard stance != .paused, let range = brief.train.strainTarget,
              let zone = RulerScale.zone(lo: range.min, hi: range.max) else {
            let caption = noRangeCaption.0
            return CoachRowContent(slice: .fitness, kicker: rowKicker, value: Fmt.placeholder, unit: nil,
                                   ruler: strainRuler(zone: nil, needle: nil, compact: true), macros: [], noun: nil, tag: nil,
                                   captions: [caption], accessibilityLabel: Self.sentences([rowSpokenKicker, caption]),
                                   accessibilityHint: whyHint)
        }
        let lo = strain(range.min), hi = strain(range.max)
        let noun = String(localized: "coach.row.fitness.noun", defaultValue: "Strain range", bundle: bundle, locale: locale,
                          comment: "Coach Fitness row: the caption naming the value above it (today's suggested strain range).")
        let spokenRange = String(localized: "coach.row.fitness.a11y", defaultValue: "Strain range \(lo) to \(hi) of 21",
                                 bundle: bundle, locale: locale, comment: "VoiceOver, coach Fitness row: the suggested strain range.")
        var captions: [String] = []
        var spoken = [rowSpokenKicker, spokenRange]
        if !brief.stale && !scoreIsOtherDay {
            if let sofar = strainSoFar, sofar.isFinite {
                let words = soFarWords(sofar, in: range)
                captions = [words.caption]
                spoken.append(words.spoken)
            } else {
                captions = [notScoredCaption]
                spoken.append(notScoredCaption)
            }
        }
        return CoachRowContent(slice: .fitness, kicker: rowKicker, value: "\(lo)–\(hi)", unit: strainUnit,
                               ruler: strainRuler(zone: zone, needle: nil, compact: true), macros: [], noun: noun, tag: nil,
                               captions: captions, accessibilityLabel: Self.sentences(spoken), accessibilityHint: whyHint)
    }

    // MARK: Nutrition

    /// The plan's kcal and macros, the noun, today's deficit tag (halved, paused; none on a stale brief), the Why sheet's
    /// delta line (the rest-day rule from served deltas only, dated on a stale brief) and, while fuel isn't counted yet,
    /// why. Without a plan: "–", the no-plan line and what to add, and the whole row opens what Today's "Set up" link opens
    /// (`CoachBrief.setupEntry`): "Set up your coach", or with consent missing the consent screen, but only when agreeing
    /// can help (`consentCanHelp`). A policy wait has no destination. Other rows without setup open Why at Fuel.
    private func nutritionCoachRow(consentCanHelp: Bool) -> CoachRowContent {
        guard !waitsForPolicy, let fuel = brief.fuel else {
            let captions = noPlanCaptions
            let opens: CoachRowContent.Opens
            let hint: String
            switch brief.setupEntry(consentCanHelp: consentCanHelp) {
            case .consent:
                opens = .consent
                hint = String(localized: "coach.row.consent.hint", defaultValue: "Opens your consent", bundle: bundle, locale: locale,
                              comment: "VoiceOver hint on the Nutrition tab's coach row without a fuel plan while consent is missing: it opens the consent screen.")
            case .setup:
                opens = .setup
                hint = String(localized: "coach.row.setup.hint", defaultValue: "Opens setup", bundle: bundle, locale: locale,
                              comment: "VoiceOver hint on the Nutrition tab's coach row without a fuel plan: it opens Set up your coach.")
            case nil where waitsForPolicy:
                opens = .nothing
                hint = ""
            case nil:
                opens = .why
                hint = whyHint
            }
            return CoachRowContent(slice: .nutrition, kicker: rowKicker, value: Fmt.placeholder, unit: nil, ruler: nil,
                                   macros: [], noun: nil, tag: nil, captions: captions,
                                   accessibilityLabel: Self.sentences([rowSpokenKicker] + captions), accessibilityHint: hint,
                                   opens: opens)
        }
        let kcal = Fmt.integer(Double(fuel.energyKcal), locale: locale)
        let noun = String(localized: "coach.row.nutrition.noun", defaultValue: "Fuel plan", bundle: bundle, locale: locale,
                          comment: "Coach Nutrition row: the caption naming the value above it (today's energy target).")
        let tag = brief.stale ? nil : deficitTag(fuel.deficit)
        let notCounted = Self.confidenceKind(brief.confidence.fuel) == .missing ? notCountedLine : nil
        let captions = [deltaLine(fuel), notCounted].compactMap { $0 }
        let spokenPlan = String(localized: "coach.row.nutrition.a11y", defaultValue: "Fuel plan \(kcal) kilocalories",
                                bundle: bundle, locale: locale, comment: "VoiceOver, coach Nutrition row: the day's energy target.")
        return CoachRowContent(slice: .nutrition, kicker: rowKicker, value: kcal, unit: kcalUnit, ruler: nil,
                               macros: macros(fuel), noun: noun, tag: tag, captions: captions,
                               accessibilityLabel: Self.sentences([rowSpokenKicker, spokenPlan, spokenMacros(fuel), tag ?? ""] + captions),
                               accessibilityHint: whyHint)
    }

    // MARK: Sleep

    /// Tonight's window with a compact ruler, the noun, then the need and the wake time ("Need 8:15 · wake 06:30": the noun
    /// above already says sleep, as VoiceOver's "Need"). Without a window: "–", the pending ruler and when it appears.
    private func sleepCoachRow(durationInUnits: Bool) -> CoachRowContent {
        guard let window = sleepWindow else {
            let captions = noWindowLines
            return CoachRowContent(slice: .sleep, kicker: rowKicker, value: Fmt.placeholder, unit: nil,
                                   ruler: sleepRuler(nil, compact: true), macros: [], noun: nil, tag: nil, captions: captions,
                                   accessibilityLabel: Self.sentences([rowSpokenKicker] + captions), accessibilityHint: whyHint)
        }
        let noun = String(localized: "coach.row.sleep.noun", defaultValue: "Sleep window", bundle: bundle, locale: locale,
                          comment: "Coach Sleep row: the caption naming the value above it (tonight's bedtime window).")
        let spoken = String(localized: "coach.row.sleep.a11y",
                            defaultValue: "Sleep window \(window.from) to \(window.to). Need \(window.spokenNeed), wake at \(window.wake)",
                            bundle: bundle, locale: locale, comment: "VoiceOver, coach Sleep row: the window, the sleep need, the wake time.")
        // The kicker's no-break space before the "·": wrapped at AX3, "· wake" never starts a line.
        let need = durationInUnits ? brief.recover.map { Fmt.sleepDuration($0.needMin) } ?? window.need : window.need
        let caption = String(localized: "coach.row.sleep.caption", defaultValue: "Need \(need)\u{00A0}· wake \(window.wake)",
                             bundle: bundle, locale: locale,
                             comment: "Coach Sleep row caption, under the noun Sleep window: the sleep need (hours:minutes) and the wake time.")
        return CoachRowContent(slice: .sleep, kicker: rowKicker, value: "\(window.from)–\(window.to)", unit: nil,
                               ruler: sleepRuler(window, compact: true), macros: [], noun: noun, tag: nil,
                               captions: [caption], accessibilityLabel: Self.sentences([rowSpokenKicker, spoken]),
                               accessibilityHint: whyHint)
    }
}
