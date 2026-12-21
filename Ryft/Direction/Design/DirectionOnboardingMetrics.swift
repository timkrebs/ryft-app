import SwiftUI

enum DirectionOnboardingMetrics {
    // Title origin and the gap from the last subtitle line to the next element in frames 132:591–1262.
    struct DirectionIntro {
        let title: CGFloat
        let detailGap: CGFloat
    }

    static func intro(_ route: DirectionOnboardingRoute) -> DirectionIntro {
        switch route {
        case .welcome: .init(title: 418, detailGap: 29) // Subtitle ends at 572, dot hit area starts at 601.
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

    // 132:591. The wordmark and the sample cards sit above the page title.
    static let wordmarkTop: CGFloat = 7
    static let wordmarkSlot: CGFloat = 70
    static let samplesInset: CGFloat = 40
    static let samplesBottom: CGFloat = 50
    static let sampleGap: CGFloat = 12
    static let sampleStackGap: CGFloat = 10
    static let sampleHeight: CGFloat = 160
    static let recoveryRadius: CGFloat = 28
    static let recoveryTitleSlot: CGFloat = 20
    static let sleepPercentCorrection: CGFloat = 4 // 167:1873 percent ink starts at x116; the numeral layout puts it at x112.
    static let recoveryPercentInset: CGFloat = 32 // 132:607 at y66 relative to the score at y34.
    static let recoveryScoreSlot: CGFloat = 78 // Score at y34, bars at y112.
    static let recoveryTextInset: CGFloat = 14
    static let barSize = CGSize(width: 118, height: 32)
    static let barWidth: CGFloat = 5
    static let barOpacity = 217.0 / 255
    static let compactHeight: CGFloat = 75
    static let ringSize: CGFloat = 44
    static let ringStroke: CGFloat = 6
    static let summaryHeight: CGFloat = 62
    static let summaryTile: CGFloat = 38
    static let summaryRadius: CGFloat = 22
    static let summaryGlyph: CGFloat = 20
    static let summaryTileFill = DirectionColor.volt.opacity(128.0 / 255)
    static let welcomeSwipeDistance: CGFloat = 44
    static let welcomeInset: CGFloat = 28
    // Fit the Sleep and Strain frame breaks with the system font.
    static let welcomeLongSubtitleInset: CGFloat = 24
    // 132:642, 167:1923 and 167:1997 share the title, subtitle and dot origins.
    static let welcomeTitleSlot: CGFloat = 88
    static let welcomeSubtitleSlot: CGFloat = 95 // y506 to the start of the dot's 44 pt hit area
    static let pageDot: CGFloat = 6
    static let activeDot: CGFloat = 18
}
