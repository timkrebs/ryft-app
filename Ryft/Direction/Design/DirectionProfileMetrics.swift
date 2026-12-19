import SwiftUI

enum DirectionProfileMetrics {
    // 134:1268 and 134:1384. Heading-to-card and card-to-heading distances are shared.
    static let contentTop: CGFloat = 8
    static let closeDuration: TimeInterval = 0.28
    static let sectionGap: CGFloat = 18
    static let headingSlot: CGFloat = 24
    static let detailSectionGap: CGFloat = 20
    static let textInset: CGFloat = 8
    static let identityHeight: CGFloat = 84
    static let identityAvatar: CGFloat = 52
    static let identityGap: CGFloat = 14
    static let identityNameTop: CGFloat = 19
    static let identityNameSlot: CGFloat = 27 // 134:1288–1290, from y19 to y46.
    static let bannerHeight: CGFloat = 76
    static let bannerChip = CGSize(width: 44, height: 22)
    static let bannerDetailTint = DirectionColor.pure.opacity(179.0 / 255)
    static let moreTop: CGFloat = 4
    static let moreHeight: CGFloat = 56

    // 134:1505, from the chip at y104 through Restore purchases at y774.
    static let plusChip = CGSize(width: 95, height: 28)
    static let plusTitleGap: CGFloat = 14
    static let plusTextInset: CGFloat = 24
    static let plusFeatureGap: CGFloat = 18
    static let featureHeight: CGFloat = 48
    static let featureInset: CGFloat = 18
    static let featureLabelInset: CGFloat = 48
    static let planTop: CGFloat = 12
    static let planGap: CGFloat = 9
    static let planHeight: CGFloat = 72
    static let planMark: CGFloat = 22
    static let termsGap: CGFloat = 18
    static let actionsGap: CGFloat = 4

    // Data and Resources pages, 138:1508 through 138:1827.
    static let syncCardHeight: CGFloat = 84
    static let syncPill = CGSize(width: 93, height: 36)
    static let syncDotGap: CGFloat = 16 - DirectionControlMetrics.dot // 138:1527–1528, keep the title at x34 with the D-L6 dot.
    static let syncTitleSlot: CGFloat = 32
    static let summaryInset: CGFloat = 18
    static let versionCardHeight: CGFloat = 76
    static let versionTitleSlot: CGFloat = 28
    static let healthButtonBottom: CGFloat = 4
    static let sectionNoteHeight: CGFloat = 43 // 144:3496–3497 and 138:1653–1654, card bottom to next heading.
    static let legalTitleTop: CGFloat = 4
    static let legalTitleSlot: CGFloat = 34
    static let legalIntroHeight: CGFloat = 68
    static let legalCardHeight: CGFloat = 396
    static let legalParagraphGap: CGFloat = 18

    // 138:1175 and 138:1425.
    static let goalIntroHeight: CGFloat = 32
    static let dialInset: CGFloat = 24
    static let dialGap: CGFloat = 12
}
