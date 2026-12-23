// The numbers of the week onboarding ("Your first week" before sign-in, and the stage pages after it): Figma chapter R of
// MAChpyOXAIV6loMbRtzZx4, frames R01 to R26, R48 and Z24, read into build/scratch/week/figma/spec.md on 2026-12-23. Points in
// the 393 x 852 frame. A height that holds text is a minimum. Where Figma's value drifts between frames, one value is chosen
// and the frames it came from are named.
import SwiftUI

enum DirectionWeekMetrics {
    // Chrome, 361:4412. The indicator is 4 x 39 pt before sign-in and 5 x 34 pt in the setup chapter (376:4917).
    static let indicatorGap: CGFloat = 6
    static let indicatorHeight = DirectionControlMetrics.tickHeight
    static let indicatorSegmentOfFour: CGFloat = 39
    static let indicatorSegmentOfFive: CGFloat = 34
    static let indicatorWideCount = 4

    static func indicatorSegment(count: Int) -> CGFloat {
        count > indicatorWideCount ? indicatorSegmentOfFive : indicatorSegmentOfFour
    }

    // Header bottom 96, eyebrow 121, title 151 (two lines of 41 to 233), lead 249 (R07; 246 to 251 elsewhere).
    static let eyebrowTop: CGFloat = 25
    static let eyebrowLine: CGFloat = 17
    static let titleTop: CGFloat = 13
    static let titleLine: CGFloat = 41
    static let titleLines = 2
    /// The result's title keeps one line: its lead follows at 208 (362:4706).
    static let resultTitleLines = 1
    static let leadTop: CGFloat = 16
    static let leadLine: CGFloat = 23
    /// Lead to the first card: 37 (R01), 38 (R07), 40 (R17).
    static let contentTop: CGFloat = 38
    /// The least room between the content and the primary action once the page scrolls.
    static let contentBottom = DirectionSpacing.cardGap
    /// Scrolled content fades out over this much under the header and above the actions.
    static let edgeFade: CGFloat = 12
    static let pageWidth: CGFloat = 480

    // Actions: the primary ends at 768 on every frame; the quiet label is centred on 797.5, in a hit area that reaches 2 pt
    // below the safe area (362:9941, 771 to 820).
    static let actionGap = DirectionOnboardingMetrics.rowGap
    static let actionOutset: CGFloat = 2
    /// Figma's disabled label, #65656D: 4.55:1 on Hairline, where Muted is 4.11:1.
    static let disabledInk = DirectionColor.color(hex: 0x65656D)

    // Choice card, 361:4437 and its selected state 362:9261.
    static let choiceGap: CGFloat = 9
    static let choiceHeight: CGFloat = 70
    static let choiceInset: CGFloat = 15
    static let choiceTextTop: CGFloat = 13
    static let choiceTextBottom: CGFloat = 16
    static let choiceTitleLine: CGFloat = 20
    static let choiceSubtitleLine: CGFloat = 17
    static let choiceTrailing: CGFloat = 20
    static let choiceOutline: CGFloat = 1.7
    static let tile: CGFloat = 44
    static let tileRadius: CGFloat = 14
    static let radio: CGFloat = 20
    static let radioRing: CGFloat = 1.3
    static let radioDot: CGFloat = 8
    // The card with content under its title, 361:4548: title 14 to 36, content from 55, 21 pt below it.
    static let stackedTop: CGFloat = 14
    static let stackedTitleLine: CGFloat = 22
    static let stackedGap: CGFloat = 19
    static let stackedBottom: CGFloat = 21

    // Goal tiles: Volt at 107/255, Strain at 33/255, Sleep at 36/255; the other two sit on Cloud.
    static let fitterTile = DirectionColor.volt.opacity(107.0 / 255)
    static let strengthTile = DirectionColor.strain.opacity(33.0 / 255)
    static let eventTile = DirectionColor.sleep.opacity(DirectionOnboardingMetrics.listTintOpacity)

    // Weekday chips, 361:4548: seven of 28 pt from x 19 to 341 in the 365 pt card.
    static let chip: CGFloat = 28
    static let chipLine: CGFloat = 15
    static let chipLeading: CGFloat = 1
    static let chipTrailing: CGFloat = 4
    static let chipMinimumGap: CGFloat = 2
    /// Seven marks share one row, so their labels stop growing here. VoiceOver reads the full weekday names.
    static let dayLabelLimit = DynamicTypeSize.xxLarge

    // Week card, 362:4707: title 18 to 49, subtitle 56 to 75, circles 104 to 143, caption 163 to 180 in 206.
    static let weekHeight: CGFloat = 206
    static let weekTop: CGFloat = 18
    static let weekTitleLine: CGFloat = 31
    static let weekSubtitleTop: CGFloat = 7
    static let weekSubtitleLine: CGFloat = 19
    static let weekDaysTop: CGFloat = 29
    static let weekDay: CGFloat = 39
    static let weekDayLine: CGFloat = 17
    static let weekCaptionTop: CGFloat = 20
    static let weekBottom: CGFloat = 26
    // #343437, #DEDEE0 and #CDCDCF, as Pure over Carbon.
    static let weekRestFill = DirectionColor.pure.opacity(31.0 / 234)
    static let weekRestInk = DirectionColor.pure.opacity(201.0 / 234)
    static let weekSubtitleInk = DirectionColor.pure.opacity(184.0 / 234)

    // First step, 362:4725: label 18 to 35, title 46 to 73, body from 83 in 166; 16 pt under the week card.
    static let stepGap: CGFloat = 16
    static let stepHeight: CGFloat = 166
    static let stepTop: CGFloat = 18
    static let stepTitleTop: CGFloat = 11
    static let stepTitleLine: CGFloat = 27
    static let stepBodyTop: CGFloat = 10
}

/// The five example cards, 361:4504, 361:4603, 361:4757, 361:4872 and 361:5024: each 365 x 271, the sleep card 206.
enum DirectionWeekExampleMetrics {
    static let height: CGFloat = 271
    static let inset = DirectionTodayMetrics.cardInset
    static let titleLine: CGFloat = 22
    /// The label sits 10 pt under the card and 32 pt above the primary action.
    static let labelTop: CGFloat = 10
    static let labelBottom: CGFloat = 32 - DirectionWeekMetrics.contentBottom

    // Active time: title 19 to 41, figure 49 to 98, bars 112 to 208, day labels 221 to 236.
    static let activeTop: CGFloat = 19
    static let activeFigureTop: CGFloat = 8
    static let activeChartTop: CGFloat = 14
    static let activeChart: CGFloat = 96
    static let activeBarPeak: CGFloat = 82
    static let activeBarGap: CGFloat = 5
    static let activeBarRadius: CGFloat = 6
    static let activeBarLeading: CGFloat = 2
    static let activeBarTrailing: CGFloat = 3
    static let activeRestOpacity = 0.29
    static let activeLabelTop: CGFloat = 13
    static let activeLabelLine: CGFloat = 15
    static let activeBottom: CGFloat = 35

    // Bench press: group 20 to 43, exercise 63 to 86, sets 94 to 137, reps 145 to 164, muscle 208 to 228; figure 96 x 231.
    static let strengthTop: CGFloat = 20
    static let strengthGroupLine: CGFloat = 23
    static let strengthExerciseTop: CGFloat = 20
    static let strengthSetsTop: CGFloat = 8
    static let strengthRepsTop: CGFloat = 8
    static let strengthRepsLine: CGFloat = 19
    static let strengthMuscleTop: CGFloat = 44
    static let strengthMuscleLine: CGFloat = 20
    static let strengthMarker: CGFloat = 11
    static let strengthMarkerGap: CGFloat = 11
    static let strengthBottom: CGFloat = 43
    static let figureWidth: CGFloat = 96
    static let figureTop: CGFloat = 14
    static let figureTrailing: CGFloat = 35
    static let figureOutline: CGFloat = 1.8

    // Strain: title 22 to 44, figure 54 to 115, gauge 148 to 165, scale 172 to 189, target 218 to 238.
    static let strainTop: CGFloat = 22
    static let strainFigureTop: CGFloat = 10
    static let strainFigureOutset: CGFloat = 4
    static let strainScaleGap: CGFloat = 12
    static let strainScaleLine: CGFloat = 19
    static let strainGaugeTop: CGFloat = 33
    static let strainTrack: CGFloat = 7
    static let strainBand: CGFloat = 17
    static let strainKnob: CGFloat = 15
    static let strainEndsTop: CGFloat = 7
    static let strainEndsLine: CGFloat = 17
    static let strainTargetTop: CGFloat = 29
    static let strainTargetLine: CGFloat = 20
    static let strainBottom: CGFloat = 33

    // Journal: title 17 to 39, three rows of 54 from 58 with 1 pt lines to x 347, chevrons to x 349, day 230 to 248.
    static let journalTop: CGFloat = 17
    static let journalRowsTop: CGFloat = 19
    static let journalRow: CGFloat = 54
    static let journalLabelLine: CGFloat = 20
    static let journalValueLine: CGFloat = 19
    static let journalValueGap: CGFloat = 12
    static let journalTrailing: CGFloat = 16
    static let journalLineTrailing: CGFloat = 2
    static let journalDayTop: CGFloat = 10
    static let journalDayLine: CGFloat = 18
    static let journalBottom: CGFloat = 23
}

/// The example cards' large figures: sizes that sit between two `DirectionTextStyle`s (plan.md, decision 3). Semibold, tracked
/// by −4 %, scaled with Dynamic Type like the score styles. The line is a minimum.
enum DirectionWeekNumber {
    /// "2 h 35 min", 39/49.
    case activeTime
    /// "3 sets", 34/43.
    case sets
    /// "12.4", 49/61.
    case strain
    /// "70.0 kg" on the weight page after sign-in (376:5259), 46/58.
    case weight

    var size: CGFloat {
        switch self {
        case .activeTime: 39
        case .sets: 34
        case .strain: 49
        case .weight: 46
        }
    }

    var lineHeight: CGFloat {
        switch self {
        case .activeTime: 49
        case .sets: 43
        case .strain: 61
        case .weight: 58
        }
    }

    static let trackingPercent: CGFloat = -4
}

private struct DirectionWeekNumberModifier: ViewModifier {
    @ScaledMetric private var size: CGFloat
    private let line: CGFloat

    init(_ number: DirectionWeekNumber) {
        _size = ScaledMetric(wrappedValue: number.size, relativeTo: .largeTitle)
        line = number.lineHeight / number.size
    }

    func body(content: Content) -> some View {
        content
            .font(.system(size: size, weight: .semibold))
            .tracking(size * DirectionWeekNumber.trackingPercent / 100)
            .frame(minHeight: size * line)
    }
}

extension View {
    func directionWeekNumber(_ number: DirectionWeekNumber) -> some View {
        modifier(DirectionWeekNumberModifier(number))
    }
}
