import SwiftUI

enum DirectionOnboardingMetrics {
    // Title origin and the gap from the last subtitle line to the next element in frames 132:591–1262.
    struct DirectionIntro {
        let title: CGFloat
        let detailGap: CGFloat
    }

    static func intro(_ route: DirectionOnboardingRoute) -> DirectionIntro {
        switch route {
        case .welcome: .init(title: 418, detailGap: 0)
        case .account: .init(title: 176, detailGap: 24)
        case .consent: .init(title: 116, detailGap: 28)
        case .goal, .aboutYou, .noDevice: .init(title: 116, detailGap: 24)
        case .wear: .init(title: 116, detailGap: 20)
        case .direct: .init(title: 180, detailGap: 24)
        case .appleHealth: .init(title: 176, detailGap: 52)
        case .connected, .allSet: .init(title: 204, detailGap: 24)
        case .notifications: .init(title: 176, detailGap: 24)
        }
    }

    static let titleSubtitleGap: CGFloat = 10
    static let headerBottom: CGFloat = 96
    static let titleInset: CGFloat = 32
    static let subtitleInset: CGFloat = 40
    // The consent caption wraps to three lines in 132:774. System text needs a narrower measure than Inter.
    static let consentSubtitleInset: CGFloat = 48
    static let smallGap: CGFloat = 4
    static let rowGap: CGFloat = 8
    static let listTextInset: CGFloat = 58
    static let listTintOpacity = 36.0 / 255
    static let introTile: CGFloat = 56
    static let introGlyph: CGFloat = 28
    static let doneTile: CGFloat = 72
    static let doneGlyph: CGFloat = 36
    static let deviceTile: CGFloat = 60
    static let deviceRadius: CGFloat = 19
    static let deviceGap: CGFloat = 28
    static let linkTile: CGFloat = 32
    static let linkRim: CGFloat = 3 // 132:993
    static let garminCalendarGlyph: CGFloat = 20 // 208:2081
    static let connectDotsTop: CGFloat = 62 // 209:2252 starts at y342.
    static let connectDot: CGFloat = 8
    static let connectDotGap: CGFloat = 12.5
    static let connectSingleActionInset = DirectionHeight.quietButton + smallGap // 209:2313 and 209:2468 end at y770.
    static let notificationMonogramTop: CGFloat = 8 // I132:1242;131:866
    static let doneTop: CGFloat = 16
    static let twoLineCaptionSlot: CGFloat = 54 // 132:746 starts at 764; the safe area ends at 818.
    static let legalTop: CGFloat = 14
    static let medicalSlot: CGFloat = 66
    static let estimateHeight: CGFloat = 66
    static let estimateInset: CGFloat = 18
    static let estimateTitleSlot: CGFloat = 20

    // 132:1118, the illustrated permission sheet.
    static let healthInset: CGFloat = 30 // x46, inside the x16 content column.
    static let healthCorner: CGFloat = 28
    static let healthPadding: CGFloat = 12
    static let healthTitleTop: CGFloat = 18
    static let healthTitleSlot: CGFloat = 34
    static let healthButtonRadius: CGFloat = 14
    static let healthHighlight: CGFloat = 2.5
    static let healthRowsTop: CGFloat = 13
    static let healthRowsBottom: CGFloat = 11
    static let healthDot: CGFloat = 10
    static let healthLine: CGFloat = 8
    static let healthShort: CGFloat = 110
    static let healthLong: CGFloat = 140
    static let healthLineInset: CGFloat = 28
    static let healthShadow = DirectionColor.shadowInk.opacity(26.0 / 255)

    // 132:1287, Tonight through After 7 nights.
    static let timelineInset: CGFloat = 20
    static let timelineDot: CGFloat = 12
    static let timelineDotTop: CGFloat = 5
    static let timelineLineHeight: CGFloat = 40
    static let timelineLineWidth: CGFloat = 2
    static let timelineRow: CGFloat = 64
    static let timelineBottom: CGFloat = 4
    static let timelineTitleSlot: CGFloat = 22

    // Short completion pages keep the title, timeline and primary action at their normal text sizes.
    static let compactCompletionHeight: CGFloat = 600
    static let compactHero = DirectionHeight.hitArea + smallGap
    static let compactTimelineRow = timelineRow - sampleGap
    static let compactTimelineLine = timelineLineHeight - sampleGap

    static let sampleGap: CGFloat = 12
    static let pageDot: CGFloat = 6

    // 278:4554–4907. With the 59 pt inset, the stage starts at 120 and the title at 418.
    static let wordmarkTop: CGFloat = 7
    static let wordmarkSlot: CGFloat = 54
    static let welcomeStageGap: CGFloat = 34
    static let welcomeInset: CGFloat = 28
    static let welcomeTitleSlot: CGFloat = 88
}
