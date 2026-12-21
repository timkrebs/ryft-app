// "How today was decided" in words (RFT-171, design-spec §13–§14): the Why sheet's content from the brief, for PR 2's
// `CoachWhySheet`. Sections Training, Recovery, Fuel with their reason rows, then Yesterday and the levers. Nothing beyond
// the contract: every line comes from a served code; an unknown code is skipped.
import Foundation

struct CoachWhyContent: Equatable, Sendable {
    struct Section: Equatable, Sendable {
        enum ID: Equatable, Sendable { case training, recovery, fuel }

        let id: ID
        /// "Training", "Recovery", "Fuel".
        let title: String
        /// The pillar's mark and word, at the section title's trailing edge.
        let confidence: PillarConfidenceContent.Item
        /// The section's sentences before its reason rows (range shifts; the deficit and delta lines; a missing pillar's line).
        let lines: [String]
        let reasons: [ReasonRowContent]
        /// Training while calibrating: the baselines' progress rows.
        let progress: [PillarConfidenceContent.Progress]
        /// Fuel in a guardrail state: the card's "Fuel first" panel, first in the section (steps 3–5 design-spec §6), so the
        /// sheet names it; what it changed is said there, not again in `lines`.
        var guardrail: GuardrailPanelContent? = nil
    }

    /// Design-spec §13.8: three small blocks; an empty block is left out.
    struct Yesterday: Equatable, Sendable {
        /// The block's title: "Yesterday" when the day before the brief is the day before `now`, else that day's short
        /// date ("Sat 16 Jan"), as a stale brief's yesterday is not the reader's.
        let title: String
        /// "It said Hold".
        let target: [String]
        /// "Strain 15.8 · range 10.6–14.6", "2,010 of 2,650 kcal".
        let happened: [String]
        /// "Today's range is lower." Empty when `effect` is `[]` (no "what changed" block).
        let changed: [String]
    }

    /// Explains the pause for the brief's day.
    let statusLine: String?
    /// Stale only: the card's dated kicker.
    let staleLine: String?
    let sections: [Section]
    let yesterday: Yesterday?
    /// At most two, behaviours only; empty while paused.
    let levers: [String]
}

extension CoachBriefPresentation {
    var why: CoachWhyContent {
        CoachWhyContent(statusLine: stance == .paused ? whyStatusLine : nil,
                        staleLine: brief.stale ? kicker : nil,
                        sections: [trainingSection, recoverySection, fuelSection],
                        yesterday: yesterdayContent,
                        levers: leverLines)
    }

    private var whyStatusLine: String {
        if let dated = datedPausedLine(spoken: true) { return dated }
        return String(localized: "coach.why.status", defaultValue: "Your status is set, so today's training range is paused.", bundle: bundle,
               locale: locale, comment: "Coach Why sheet: the first line while a status is set (it pauses the training range only).")
    }

    // MARK: sections

    private func reasons(_ pillar: CoachPillar) -> [ReasonRowContent] {
        brief.reasons.filter { $0.pillar == pillar }.compactMap(reasonRow)
    }

    private var trainingSection: CoachWhyContent.Section {
        let shifts: [String] = brief.train.shift.compactMap { shift in
            switch shift {
            case .loadAboveUsual:
                String(localized: "coach.shift.loadAbove", defaultValue: "Your target range is lower because your training load is higher than usual.",
                       bundle: bundle, locale: locale, comment: "Coach Why sheet, Training: the range moved down for the load.")
            case .loadBelowUsual:
                String(localized: "coach.shift.loadBelow", defaultValue: "Your target range is higher because your training load is lower than usual.",
                       bundle: bundle, locale: locale, comment: "Coach Why sheet, Training: the range moved up for the load.")
            case .fuelLow:
                String(localized: "coach.shift.fuelLow", defaultValue: "Your range is lower because you've eaten under your plan.",
                       bundle: bundle, locale: locale, comment: "Coach Why sheet, Training: the range moved down for low intake.")
            case .availabilityRed:
                String(localized: "coach.shift.availabilityRed", defaultValue: "Your range is capped at the lighter one.",
                       bundle: bundle, locale: locale, comment: "Coach Why sheet, Training: the range is capped to the light range.")
            default:
                nil
            }
        }
        return .init(id: .training, title: sectionTitle(.training), confidence: confidence.items[0], lines: shifts,
                     reasons: reasons(.training), progress: confidence.progress)
    }

    private var recoverySection: CoachWhyContent.Section {
        var lines: [String] = []
        if Self.confidenceKind(brief.confidence.recovery) == .missing {
            lines.append(String(localized: "coach.why.missing.recovery", defaultValue: "Your recovery score isn’t available yet today.",
                                bundle: bundle, locale: locale, comment: "Coach Why sheet, Recovery: there is no recovery today yet."))
            if let checkIn = brief.levers.first(where: { $0.code == .checkIn }).flatMap(leverSentence) {
                lines.append(checkIn)
            }
        }
        return .init(id: .recovery, title: sectionTitle(.recovery), confidence: confidence.items[1], lines: lines,
                     reasons: reasons(.recovery), progress: [])
    }

    private var fuelSection: CoachWhyContent.Section {
        var lines: [String] = []
        if !waitsForPolicy, let fuel = brief.fuel {
            if let deficit = deficitSentence(fuel) { lines.append(deficit) }
            if let delta = deltaLine(fuel) { lines.append(delta) }
            if Self.confidenceKind(brief.confidence.fuel) == .missing { lines.append(notCountedLine) }
        } else {
            lines += noPlanCaptions
        }
        return .init(id: .fuel, title: sectionTitle(.fuel), confidence: confidence.items[2], lines: lines,
                     reasons: reasons(.fuel), progress: [], guardrail: guardrail)
    }

    private func sectionTitle(_ id: CoachWhyContent.Section.ID) -> String {
        switch id {
        case .training:
            String(localized: "coach.why.section.training", defaultValue: "Training", bundle: bundle, locale: locale,
                   comment: "Coach Why sheet: the Training section's title.")
        case .recovery:
            String(localized: "coach.why.section.recovery", defaultValue: "Recovery", bundle: bundle, locale: locale,
                   comment: "Coach Why sheet: the Recovery section's title.")
        case .fuel:
            String(localized: "coach.why.section.fuel", defaultValue: "Fuel", bundle: bundle, locale: locale,
                   comment: "Coach Why sheet: the Fuel section's title.")
        }
    }

    // MARK: fuel lines (design-spec §13.5)

    /// Why the deficit is halved or paused; `nil` while it runs as planned.
    func deficitSentence(_ fuel: CoachFuel) -> String? {
        let paused: Bool
        switch fuel.deficit {
        case .paused: paused = true
        case .loosened: paused = false
        default: return nil
        }
        switch fuel.deficitReason {
        case .signals?:
            let signals: [String] = fuel.deficitSignals.compactMap { signal in
                switch signal {
                case .loadAboveUsual:
                    String(localized: "coach.signal.loadAbove", defaultValue: "your load is above your usual", bundle: bundle, locale: locale,
                           comment: "Coach Why sheet, in a list after because: the training load is above the usual.")
                case .recoveryLow:
                    String(localized: "coach.signal.recoveryLow", defaultValue: "your recovery is low", bundle: bundle, locale: locale,
                           comment: "Coach Why sheet, in a list after because: recovery is low.")
                case .fuelLow:
                    String(localized: "coach.signal.fuelLow", defaultValue: "you've eaten under your plan", bundle: bundle, locale: locale,
                           comment: "Coach Why sheet, in a list after because: intake was under the plan.")
                default:
                    nil
                }
            }
            if !signals.isEmpty {
                let list = signals.formatted(.list(type: .and).locale(locale))
                return paused
                    ? String(localized: "coach.deficit.paused.signals", defaultValue: "Your deficit is paused today because \(list).",
                             bundle: bundle, locale: locale, comment: "Coach Why sheet, Fuel: the deficit is paused; a list of served signals.")
                    : String(localized: "coach.deficit.halved.signals", defaultValue: "Your deficit is halved today because \(list).",
                             bundle: bundle, locale: locale, comment: "Coach Why sheet, Fuel: the deficit is halved; a list of served signals.")
            }
        // `availability` is not shown as an intake claim: the platform can serve it for a legacy pause whose stored
        // availability is unknown, so it falls through to the neutral sentence. Only an explicit fuel code (a `fuel_low`
        // signal, shift or reason, `underfueled_yesterday`) says the account ate under the plan.
        case .raceWindow?:
            return String(localized: "coach.deficit.raceWindow", defaultValue: "Your deficit is paused around your race.",
                          bundle: bundle, locale: locale, comment: "Coach Why sheet, Fuel: the deficit is paused around a race.")
        case .macroFloors?:
            return String(localized: "coach.deficit.macroFloors",
                          defaultValue: "Your deficit is paused to keep protein and fat at their minimums.", bundle: bundle, locale: locale,
                          comment: "Coach Why sheet, Fuel: the deficit is paused to keep the macro minimums.")
        case .rapidWeightLoss?:
            return String(localized: "coach.deficit.rapidWeightLoss", defaultValue: "Your deficit is paused after a fast drop in weight.",
                          bundle: bundle, locale: locale, comment: "Coach Why sheet, Fuel: the deficit is paused after weight dropped fast.")
        default:
            break
        }
        return paused
            ? String(localized: "coach.deficit.other", defaultValue: "Your plan pauses the deficit today.", bundle: bundle, locale: locale,
                     comment: "Coach Why sheet, Fuel: the deficit is paused (no reason the app knows).")
            : String(localized: "coach.deficit.halved", defaultValue: "Your deficit is halved today.", bundle: bundle, locale: locale,
                     comment: "Coach Why sheet, Fuel: the deficit is halved (no reason the app knows).")
    }

    /// "+250 kcal vs yesterday's plan, because your deficit is halved."; `nil` without a delta or at 0 kcal (a rest day with
    /// less carbohydrate still says so at 0 kcal). A brief that is not today's names the day before it instead: "+250 kcal vs
    /// the plan for Sat 16 Jan, because …".
    func deltaLine(_ fuel: CoachFuel) -> String? {
        guard let d = fuel.delta else { return nil }
        if d.reason == .sessionClass, fuel.sessionClass == .rest, let rest = restDeltaLine(d) { return rest }
        guard d.energyKcal != 0 else { return nil }
        let signed = signedInteger(Double(d.energyKcal))
        // A rest day explains only a lower plan: an increase on one gets the plain line, never "because you rest".
        if d.reason == .sessionClass, fuel.sessionClass == .rest { return plainDeltaLine(signed) }
        let reason: String? = switch d.reason {
        case .deficitPaused:
            String(localized: "coach.delta.reason.deficitPaused", defaultValue: "your deficit is paused", bundle: bundle, locale: locale,
                   comment: "Coach Why sheet, after because: why today's plan differs from yesterday's.")
        case .deficitLoosened:
            String(localized: "coach.delta.reason.deficitLoosened", defaultValue: "your deficit is halved", bundle: bundle, locale: locale,
                   comment: "Coach Why sheet, after because: why today's plan differs from yesterday's.")
        case .deficitResumed:
            String(localized: "coach.delta.reason.deficitResumed", defaultValue: "your deficit is back", bundle: bundle, locale: locale,
                   comment: "Coach Why sheet, after because: why today's plan differs from yesterday's.")
        case .sessionClass:
            datedDays == nil
                ? String(localized: "coach.delta.reason.sessionClass", defaultValue: "today's session or range sets the carbohydrate",
                         bundle: bundle, locale: locale, comment: "Coach Why sheet, after because: why today's plan differs from yesterday's.")
                : String(localized: "coach.delta.reason.sessionClass.dated", defaultValue: "the day's session or range sets the carbohydrate",
                         bundle: bundle, locale: locale,
                         comment: "Coach Why sheet, after because: why an earlier brief's plan differs from the day before's (the brief is not today's).")
        case .raceWindow:
            String(localized: "coach.delta.reason.raceWindow", defaultValue: "your race is close", bundle: bundle, locale: locale,
                   comment: "Coach Why sheet, after because: why today's plan differs from yesterday's.")
        default:
            nil
        }
        guard let reason else { return plainDeltaLine(signed) }
        guard let before = datedDays.map({ shortDate($0.before) }) else {
            return String(localized: "coach.delta.line", defaultValue: "\(signed) kcal vs yesterday's plan, because \(reason).",
                          bundle: bundle, locale: locale, comment: "Coach Why sheet, Fuel: today's plan against yesterday's (signed kcal) and why.")
        }
        return String(localized: "coach.delta.line.dated", defaultValue: "\(signed) kcal vs the plan for \(before), because \(reason).",
                      bundle: bundle, locale: locale,
                      comment: "Coach Why sheet, Fuel: an earlier brief's plan against the day before's (signed kcal; that day's short date, e.g. Sat 16 Jan) and why.")
    }

    /// "+80 kcal vs yesterday's plan."; dated when the brief is not today's.
    private func plainDeltaLine(_ signed: String) -> String {
        guard let before = datedDays.map({ shortDate($0.before) }) else {
            return String(localized: "coach.delta.line.plain", defaultValue: "\(signed) kcal vs yesterday's plan.", bundle: bundle,
                          locale: locale, comment: "Coach Why sheet, Fuel: today's plan against yesterday's, signed kcal.")
        }
        return String(localized: "coach.delta.line.plain.dated", defaultValue: "\(signed) kcal vs the plan for \(before).", bundle: bundle,
                      locale: locale,
                      comment: "Coach Why sheet, Fuel: an earlier brief's plan against the day before's, signed kcal; that day's short date, e.g. Sat 16 Jan.")
    }

    /// A REST plan's `session_class` delta in words, from the served macro deltas only: less carbohydrate when the carb delta
    /// is served and negative, "protein unchanged" only for a served protein delta of 0. `nil` when the plan is not lower
    /// (energy or carbohydrate up, or no carb delta served): the caller falls back to the plain line.
    private func restDeltaLine(_ d: CoachFuelDelta) -> String? {
        guard d.energyKcal <= 0, let carb = d.carbG, carb < 0 else { return nil }
        let proteinSame = d.proteinG == 0
        if let before = datedDays.map({ shortDate($0.before) }) {
            return datedRestDeltaLine(d, before: before, proteinSame: proteinSame)
        }
        if d.energyKcal == 0 {
            return proteinSame
                ? String(localized: "coach.delta.rest.sameEnergy.proteinSame",
                         defaultValue: "Same kcal as yesterday's plan, with less carbohydrate on a rest day and protein unchanged.",
                         bundle: bundle, locale: locale,
                         comment: "Coach Why sheet, Fuel: a rest day's plan has the same energy as yesterday's, less carbohydrate, the same protein.")
                : String(localized: "coach.delta.rest.sameEnergy",
                         defaultValue: "Same kcal as yesterday's plan, with less carbohydrate on a rest day.", bundle: bundle, locale: locale,
                         comment: "Coach Why sheet, Fuel: a rest day's plan has the same energy as yesterday's and less carbohydrate.")
        }
        let signed = signedInteger(Double(d.energyKcal))
        return proteinSame
            ? String(localized: "coach.delta.rest.proteinSame",
                     defaultValue: "\(signed) kcal vs yesterday's plan: less carbohydrate on a rest day, protein unchanged.",
                     bundle: bundle, locale: locale,
                     comment: "Coach Why sheet, Fuel: a rest day's plan against yesterday's (signed kcal, e.g. −288): less carbohydrate, the same protein.")
            : String(localized: "coach.delta.rest", defaultValue: "\(signed) kcal vs yesterday's plan: less carbohydrate on a rest day.",
                     bundle: bundle, locale: locale,
                     comment: "Coach Why sheet, Fuel: a rest day's plan against yesterday's (signed kcal, e.g. −288): less carbohydrate.")
    }

    /// `restDeltaLine` for a brief that is not today's: the day before it by its short date (`before`).
    private func datedRestDeltaLine(_ d: CoachFuelDelta, before: String, proteinSame: Bool) -> String {
        if d.energyKcal == 0 {
            return proteinSame
                ? String(localized: "coach.delta.rest.sameEnergy.proteinSame.dated",
                         defaultValue: "Same kcal as the plan for \(before), with less carbohydrate on a rest day and protein unchanged.",
                         bundle: bundle, locale: locale,
                         comment: "Coach Why sheet, Fuel: an earlier brief's rest-day plan has the same energy as the day before's (its short date, e.g. Sat 16 Jan), less carbohydrate, the same protein.")
                : String(localized: "coach.delta.rest.sameEnergy.dated",
                         defaultValue: "Same kcal as the plan for \(before), with less carbohydrate on a rest day.", bundle: bundle, locale: locale,
                         comment: "Coach Why sheet, Fuel: an earlier brief's rest-day plan has the same energy as the day before's (its short date, e.g. Sat 16 Jan) and less carbohydrate.")
        }
        let signed = signedInteger(Double(d.energyKcal))
        return proteinSame
            ? String(localized: "coach.delta.rest.proteinSame.dated",
                     defaultValue: "\(signed) kcal vs the plan for \(before): less carbohydrate on a rest day, protein unchanged.",
                     bundle: bundle, locale: locale,
                     comment: "Coach Why sheet, Fuel: an earlier brief's rest-day plan against the day before's (signed kcal, e.g. −288; that day's short date, e.g. Sat 16 Jan): less carbohydrate, the same protein.")
            : String(localized: "coach.delta.rest.dated", defaultValue: "\(signed) kcal vs the plan for \(before): less carbohydrate on a rest day.",
                     bundle: bundle, locale: locale,
                     comment: "Coach Why sheet, Fuel: an earlier brief's rest-day plan against the day before's (signed kcal, e.g. −288; that day's short date, e.g. Sat 16 Jan): less carbohydrate.")
    }

    // MARK: reason rows (design-spec §9)

    /// One input as a row; `nil` for a status code (it speaks through the paused stance) and an unknown code.
    func reasonRow(_ reason: CoachReason) -> ReasonRowContent? {
        let title: String
        var unit: String?
        var ruler: BriefRulerContent?
        var direction: String?
        var band: String?
        let value: String
        switch reason.code {
        case .recoveryHigh, .recoveryMedium, .recoveryLow:
            title = String(localized: "coach.reason.title.recovery", defaultValue: "Recovery", bundle: bundle, locale: locale,
                           comment: "Coach Why sheet: the recovery reason's title.")
            unit = String(localized: "coach.reason.unit.score", defaultValue: "of 100", bundle: bundle, locale: locale,
                          comment: "Coach Why sheet: the unit after a 0 to 100 score.")
            value = Fmt.integer(reason.value, locale: locale)
            ruler = reasonRuler(range: 0...100, zone: nil, needle: reason.value)
            band = switch reason.code {
            case .recoveryHigh:
                String(localized: "coach.reason.band.high", defaultValue: "high", bundle: bundle, locale: locale,
                       comment: "VoiceOver, coach Why sheet: recovery's band word.")
            case .recoveryMedium:
                String(localized: "coach.reason.band.moderate", defaultValue: "moderate", bundle: bundle, locale: locale,
                       comment: "VoiceOver, coach Why sheet: recovery's band word.")
            default:
                String(localized: "coach.reason.band.low", defaultValue: "low", bundle: bundle, locale: locale,
                       comment: "VoiceOver, coach Why sheet: recovery's band word.")
            }
        case .loadAboveUsual, .loadBelowUsual:
            title = String(localized: "coach.reason.title.load", defaultValue: "Load this week", bundle: bundle, locale: locale,
                           comment: "Coach Why sheet: the training-load reason's title.")
            value = Fmt.integer(reason.value, locale: locale)
            let top = Self.loadScaleTop(value: reason.value, usual: reason.usual)
            ruler = reasonRuler(range: 0...top, zone: RulerScale.zone(lo: reason.usual, hi: reason.usual), needle: reason.value)
            direction = reason.code == .loadAboveUsual
                ? String(localized: "coach.reason.above", defaultValue: "Higher than usual.", bundle: bundle, locale: locale,
                         comment: "VoiceOver, coach Why sheet: the load is above the usual (from the served code).")
                : String(localized: "coach.reason.below", defaultValue: "Lower than usual.", bundle: bundle, locale: locale,
                         comment: "VoiceOver, coach Why sheet: the load is below the usual (from the served code).")
        case .fuelLow, .underfueledYesterday:
            title = reason.code == .fuelLow
                ? String(localized: "coach.reason.title.fuelLow", defaultValue: "Intake against plan", bundle: bundle, locale: locale,
                         comment: "Coach Why sheet: the low-intake reason's title.")
                : String(localized: "coach.reason.title.underfueled", defaultValue: "Yesterday against plan", bundle: bundle, locale: locale,
                         comment: "Coach Why sheet: yesterday's intake against the plan.")
            unit = String(localized: "coach.reason.unit.kcalPerDay", defaultValue: "kcal a day", bundle: bundle, locale: locale,
                          comment: "Coach Why sheet: the unit after a daily kcal figure.")
            value = reason.value.map(signedInteger)
                ?? Fmt.placeholder
        case .availabilityYellow, .availabilityRed:
            title = String(localized: "coach.reason.title.availability", defaultValue: "Fuel available", bundle: bundle, locale: locale,
                           comment: "Coach Why sheet: the energy-availability reason's title.")
            unit = String(localized: "coach.reason.unit.kcalPerKg", defaultValue: "kcal per kg fat-free mass", bundle: bundle, locale: locale,
                          comment: "Coach Why sheet: the unit of energy availability.")
            value = reason.value.map { $0.formatted(.number.servedPrecision(.fractionLength(0...1)).locale(locale)) }
                ?? Fmt.placeholder
        default:
            return nil
        }
        var captions: [String] = []
        var usualLine: String?
        if let usual = reason.usual {
            let u = Fmt.integer(usual, locale: locale)
            usualLine = String(localized: "coach.reason.usual", defaultValue: "Your usual \(u)", bundle: bundle, locale: locale,
                               comment: "Coach Why sheet: the account's usual for this input.")
        }
        // "over 1 day" says nothing for yesterday's row.
        var daysLine: String?
        if let days = reason.days, reason.code != .underfueledYesterday {
            daysLine = String(localized: "coach.reason.days", defaultValue: "over \(days) days", bundle: bundle, locale: locale,
                              comment: "Coach Why sheet: how many days the value rests on (plural).")
        }
        let usualAndDays = [usualLine, daysLine].compactMap { $0 }.joined(separator: " · ")
        if !usualAndDays.isEmpty { captions.append(usualAndDays) }
        let estimated = estimatedLine(reason)
        if let estimated { captions.append(estimated) }
        let spokenValue = [[value, unit].compactMap { $0 }.joined(separator: " "), band].compactMap { $0 }.joined(separator: ", ")
        return ReasonRowContent(title: title, value: value, unit: unit, ruler: ruler, captions: captions,
                                accessibilityLabel: Self.sentences([title, spokenValue, usualAndDays, direction ?? "", estimated ?? ""]))
    }

    /// Design-spec §13.4: why an estimated value is one (a heuristic for recovery until the contract says, gap G2); `nil` when
    /// measured. An unknown quality counts as estimated.
    private func estimatedLine(_ reason: CoachReason) -> String? {
        guard reason.quality != .measured else { return nil }
        guard reason.pillar == .recovery else {
            return String(localized: "coach.reason.estimated", defaultValue: "Estimated.", bundle: bundle, locale: locale,
                          comment: "Coach Why sheet: the value is an estimate.")
        }
        if let c = brief.calibration, c.nights < c.nightsNeeded {
            return String(localized: "coach.reason.estimated.baseline",
                          defaultValue: "Estimated while your baseline builds: night \(c.nights) of \(c.nightsNeeded).",
                          bundle: bundle, locale: locale, comment: "Coach Why sheet: recovery is estimated while the baselines calibrate.")
        }
        return String(localized: "coach.reason.estimated.checkIn", defaultValue: "Estimated from your morning check-in.",
                      bundle: bundle, locale: locale, comment: "Coach Why sheet: recovery is estimated from the morning check-in.")
    }

    /// The load ruler's top: the larger of value and usual × 1.25, up to the next hundred (at least 100).
    static func loadScaleTop(value: Double?, usual: Double?) -> Double {
        let biggest = max(value ?? 0, usual ?? 0, 0)
        guard biggest.isFinite else { return 100 }
        return max(100, (biggest * 1.25 / 100).rounded(.up) * 100)
    }

    private func reasonRuler(range: ClosedRange<Double>, zone: ClosedRange<Double>?, needle: Double?) -> BriefRulerContent {
        BriefRulerContent(range: range, zone: zone, needle: needle, tickCount: 41, labels: [], tint: .standard, compact: true)
    }

    // MARK: yesterday (design-spec §13.8)

    var yesterdayContent: CoachWhyContent.Yesterday? {
        guard let y = brief.yesterday else { return nil }
        var target: [String] = []
        if let stance = y.stance {
            let word = stanceWord(stance)
            target.append(String(localized: "coach.why.yesterday.stance", defaultValue: "It said \(word)", bundle: bundle, locale: locale,
                                 comment: "Coach Why sheet, Yesterday: the stance yesterday's brief gave, e.g. It said Hold."))
        }
        var happened: [String] = []
        if let s = y.strain {
            let strain = Fmt.strain(s, locale: locale)
            if let r = y.strainTarget {
                let range = "\(Fmt.strain(r.min, locale: locale))–\(Fmt.strain(r.max, locale: locale))"
                happened.append(String(localized: "coach.why.yesterday.strain", defaultValue: "Strain \(strain) · range \(range)",
                                       bundle: bundle, locale: locale, comment: "Coach Why sheet, Yesterday: the strain and the range it had."))
            } else {
                happened.append(String(localized: "coach.why.yesterday.strainOnly", defaultValue: "Strain \(strain)",
                                       bundle: bundle, locale: locale, comment: "Coach Why sheet, Yesterday: the strain (there was no range)."))
            }
        }
        switch (y.energyKcal, y.energyTargetKcal) {
        case let (eaten?, target?):
            let e = Fmt.integer(Double(eaten), locale: locale), t = Fmt.integer(Double(target), locale: locale)
            happened.append(String(localized: "coach.why.yesterday.energy", defaultValue: "\(e) of \(t) kcal", bundle: bundle, locale: locale,
                                   comment: "Coach Why sheet, Yesterday: energy logged of the target."))
        case let (nil, target?):
            let t = Fmt.integer(Double(target), locale: locale)
            happened.append(String(localized: "coach.why.yesterday.energyPlanOnly", defaultValue: "Nothing logged · plan \(t) kcal",
                                   bundle: bundle, locale: locale, comment: "Coach Why sheet, Yesterday: nothing logged; the plan's kcal."))
        case let (eaten?, nil):
            let e = Fmt.integer(Double(eaten), locale: locale)
            happened.append(String(localized: "coach.why.yesterday.energyOnly", defaultValue: "\(e) kcal", bundle: bundle, locale: locale,
                                   comment: "Coach Why sheet, Yesterday: energy logged (no target)."))
        case (nil, nil):
            break
        }
        let changed: [String] = y.effect.compactMap { effect -> String? in
            if let day = datedDays.map({ shortDate($0.day) }) { return datedEffectLine(effect, day: day) }
            return switch effect {
            case .targetLowered:
                String(localized: "coach.effect.targetLowered", defaultValue: "Today's range is lower.", bundle: bundle, locale: locale,
                       comment: "Coach Why sheet, Yesterday: what yesterday changed today.")
            case .targetRaised:
                String(localized: "coach.effect.targetRaised", defaultValue: "Today's range is higher.", bundle: bundle, locale: locale,
                       comment: "Coach Why sheet, Yesterday: what yesterday changed today.")
            case .deficitPaused:
                String(localized: "coach.effect.deficitPaused", defaultValue: "Today's deficit is paused.", bundle: bundle, locale: locale,
                       comment: "Coach Why sheet, Yesterday: what yesterday changed today.")
            case .deficitLoosened:
                String(localized: "coach.effect.deficitLoosened", defaultValue: "Today's deficit is halved.", bundle: bundle, locale: locale,
                       comment: "Coach Why sheet, Yesterday: what yesterday changed today.")
            case .carbsRaised:
                String(localized: "coach.effect.carbsRaised", defaultValue: "Today has more carbohydrate.", bundle: bundle, locale: locale,
                       comment: "Coach Why sheet, Yesterday: what yesterday changed today.")
            default:
                nil
            }
        }
        return .init(title: yesterdayTitle, target: target, happened: happened, changed: changed)
    }

    /// What the day before changed on a brief that is not today's, on that brief's day by its short date (`day`).
    private func datedEffectLine(_ effect: CoachEffect, day: String) -> String? {
        switch effect {
        case .targetLowered:
            String(localized: "coach.effect.targetLowered.dated", defaultValue: "The range on \(day) is lower.", bundle: bundle, locale: locale,
                   comment: "Coach Why sheet, an earlier brief's day-before block: what that day changed on the brief's day (its short date, e.g. Sun 17 Jan).")
        case .targetRaised:
            String(localized: "coach.effect.targetRaised.dated", defaultValue: "The range on \(day) is higher.", bundle: bundle, locale: locale,
                   comment: "Coach Why sheet, an earlier brief's day-before block: what that day changed on the brief's day (its short date, e.g. Sun 17 Jan).")
        case .deficitPaused:
            String(localized: "coach.effect.deficitPaused.dated", defaultValue: "The deficit on \(day) is paused.", bundle: bundle, locale: locale,
                   comment: "Coach Why sheet, an earlier brief's day-before block: what that day changed on the brief's day (its short date, e.g. Sun 17 Jan).")
        case .deficitLoosened:
            String(localized: "coach.effect.deficitLoosened.dated", defaultValue: "The deficit on \(day) is halved.", bundle: bundle, locale: locale,
                   comment: "Coach Why sheet, an earlier brief's day-before block: what that day changed on the brief's day (its short date, e.g. Sun 17 Jan).")
        case .carbsRaised:
            String(localized: "coach.effect.carbsRaised.dated", defaultValue: "The plan for \(day) has more carbohydrate.", bundle: bundle,
                   locale: locale,
                   comment: "Coach Why sheet, an earlier brief's day-before block: what that day changed on the brief's day (its short date, e.g. Sun 17 Jan).")
        default:
            nil
        }
    }

    /// The brief's served day and the day before it, when that is not the reader's today and yesterday (account calendar):
    /// a stale or offline copy. `nil` for today's brief and for a day that does not parse, whose lines keep "today" and
    /// "yesterday". Both days come from the served `day`; `now` only decides whether to date them. The card's Fuel delta
    /// reads it too, so the card and the sheet date the same comparison.
    var datedDays: (day: Date, before: Date)? {
        guard let day = dayDate, let before = calendar.date(byAdding: .day, value: -1, to: day), !isYesterday(before) else {
            return nil
        }
        return (day, before)
    }

    /// "Yesterday" when the brief's day before is the day before `now` (account calendar); else that day's short date, the
    /// stale kicker's form. "Yesterday" too when the brief's day does not parse.
    private var yesterdayTitle: String {
        if let before = datedDays?.before { return shortDate(before) }
        return String(localized: "coach.why.yesterday.title", defaultValue: "Yesterday", bundle: bundle, locale: locale,
                      comment: "Coach Why sheet: the title of the block on yesterday's day (the day before today).")
    }
}
