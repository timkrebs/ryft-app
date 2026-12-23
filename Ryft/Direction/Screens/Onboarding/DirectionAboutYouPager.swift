// The pages of the About you step after sign-in (Figma S01 to S13), as values. One flow step, several pages: the pager says
// which pages there are, which one opens, and what Back and Continue lead to
// (docs/work/2026-12-23-direction-week/design.md §D). Nothing here reads the environment, the network or a store.
import Foundation

/// One page of About you. The raw value is the page's name in its accessibility identifier (`aboutYou.page.<name>`).
enum DirectionAboutYouPage: String, Hashable, CaseIterable, Sendable {
    case birthYear, consent, sex, weight
}

enum DirectionAboutYouPager {
    /// The pages in order. Sex and weight exist only once their consent does, so no move can reach them without it. Until
    /// then the consent page is the last one: "Allow" changes the list, "Not now" ends the step with the birth year.
    static func pages(servesBodyFields: Bool, consented: Bool) -> [DirectionAboutYouPage] {
        guard servesBodyFields else { return [.birthYear] }
        return consented ? [.birthYear, .sex, .weight] : [.birthYear, .consent]
    }

    /// Where the step opens: on its first page, or on its last one when the person comes back to it from the next step.
    static func initialPage(returning: Bool, pages: [DirectionAboutYouPage]) -> DirectionAboutYouPage {
        (returning ? pages.last : pages.first) ?? .birthYear
    }

    /// The page after `page`, or nil on the last one, where the caller saves.
    static func next(after page: DirectionAboutYouPage, in pages: [DirectionAboutYouPage]) -> DirectionAboutYouPage? {
        guard let index = pages.firstIndex(of: page), index + 1 < pages.count else { return nil }
        return pages[index + 1]
    }

    /// The page before `page`, or nil on the first one, where Back leaves the step.
    static func previous(before page: DirectionAboutYouPage, in pages: [DirectionAboutYouPage]) -> DirectionAboutYouPage? {
        guard let index = pages.firstIndex(of: page), index > 0 else { return nil }
        return pages[index - 1]
    }

    /// The page to draw for `page` when the list changed under it. A consent that arrived opens sex; a consent that went
    /// (a new policy version) closes sex and weight and asks again.
    static func resolved(_ page: DirectionAboutYouPage, in pages: [DirectionAboutYouPage]) -> DirectionAboutYouPage {
        if pages.contains(page) { return page }
        switch page {
        case .birthYear: return pages.first ?? .birthYear
        case .consent: return pages.contains(.sex) ? .sex : (pages.last ?? .birthYear)
        case .sex, .weight: return pages.contains(.consent) ? .consent : (pages.first ?? .birthYear)
        }
    }

    /// Whether the page's primary action is available. The birth year is required; the consent can always be given; sex
    /// and weight need an answer or an explicit clear. "Skip" discards either edit.
    static func canContinue(_ page: DirectionAboutYouPage, year: Int?, sex: String?, hasWeight: Bool,
                            clearsSex: Bool = false, clearsWeight: Bool = false) -> Bool {
        switch page {
        case .birthYear: year != nil
        case .consent: true
        case .sex: sex != nil || clearsSex
        case .weight: hasWeight || clearsWeight
        }
    }

    /// Whether the page has a quiet way past it: "Not now" on the consent, "Skip" on sex and weight.
    static func canSkip(_ page: DirectionAboutYouPage) -> Bool {
        page != .birthYear
    }
}
