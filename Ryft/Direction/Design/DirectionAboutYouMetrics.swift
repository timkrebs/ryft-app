// The numbers of the About you pages after sign-in: Figma chapter S of MAChpyOXAIV6loMbRtzZx4, frames S01 to S13
// (376:4917, 376:4953, 376:5049, 376:5080, 376:5118, 376:5235, 376:5381), read into build/scratch/week/figma/spec-s.md on
// 2026-12-23. Points in the 393 x 852 frame. A height that holds text is a minimum. The chrome, the choice card and the
// actions are the week pages' (`DirectionWeekMetrics`).
import CoreGraphics

enum DirectionAboutYouMetrics {
    // Indicator, 376:4968: five segments in the setup chapter, the first filled on all four pages.
    static let steps = 5
    static let step = 1

    // Title: two lines on the birth year and the consent (to y 233), one on sex and weight (to y 192).
    static let longTitleLines = 2
    static let shortTitleLines = 1

    // What each page adds to the 38 pt the stage page keeps above its content. The gap closes first when the page is short.
    /// Birth year: lead to 272, card at 334.
    static let yearTop: CGFloat = 24
    /// Consent: title to 233, first paragraph at 278.
    static let consentTop: CGFloat = 7
    /// Sex: lead to 231, first card at 337.
    static let sexTop: CGFloat = 68
    /// Weight: lead to 231, card at 316.
    static let weightTop: CGFloat = 47

    // Birth year, 376:4976: the card "Jahr wählen", 365 x 294.
    static let wheelHeight: CGFloat = 294

    // Consent, 376:5071 to 376:5073: paragraphs at 278 and 359 (35 pt apart), the link's 20 pt line at 450 (45 pt below).
    static let consentGap: CGFloat = 35
    static let consentLinkTop: CGFloat = 45
    static let consentLinkLine: CGFloat = 20

    // Sex, 376:5103: three cards of 70 pt at 337, 419 and 501.
    static let sexGap: CGFloat = 12

    // Weight, 376:5258: the card is 365 x 298. Value 43 to 101, scale 134 to 199, buttons 217 to 271.
    static let valueTop: CGFloat = 43
    static let rulerTop: CGFloat = 33
    static let rulerHeight: CGFloat = 65
    static let stepperTop: CGFloat = 18
    static let stepper: CGFloat = 54
    /// Between the two circles: their centres are 150 pt apart, either side of the needle.
    static let stepperGap: CGFloat = 96
    static let weightBottom: CGFloat = 27

    // Scale, 376:5260: one tick is 0.1 kg and 11 pt. Every fifth is taller, every tenth (a whole kilogram) tallest. All stand
    // on y 50 of the 65 pt scale. The needle is 5 x 55 from the top, in the middle.
    static let tickPitch: CGFloat = 11
    static let tickWidth = DirectionStroke.selected
    static let tickRadius: CGFloat = 1
    static let tickBaseline: CGFloat = 50
    static let tickMinor: CGFloat = 22
    static let tickMid: CGFloat = 35
    static let tickMajor: CGFloat = 46
    static let ticksPerMid = 5
    static let ticksPerMajor = 10
    static let needleWidth: CGFloat = 5
    static let needleHeight: CGFloat = 55
    /// Where the empty scale rests, in tenths of a kilogram: Figma draws S10 as it draws 70,0. A place to start from, never
    /// a value: the page shows "– kg" and saves nothing until the person moves the scale or taps it.
    static let weightRest = 700

    // The value's empty mark is an en dash, the buttons a minus sign and a plus (376:5259, 376:5301, 376:5303).
    static let emptyValue = "\u{2013}"
    static let minusGlyph = "\u{2212}"
    static let plusGlyph = "+"

    /// The line under a card: S01's hint sits 21 pt under its card (y 649).
    static let captionTop: CGFloat = 21
    static let captionLine: CGFloat = 17
}
