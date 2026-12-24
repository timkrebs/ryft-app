import Foundation
import Testing
@testable import Ryft

/// The pages of the About you step as values (docs/work/2026-12-23-direction-week/design.md §D): which pages there are,
/// where the step opens, what Back and Continue lead to, and the weight scale's arithmetic.
@MainActor
@Suite("Direction About you pager")
struct DirectionAboutYouPagerTests {
    typealias Page = DirectionAboutYouPage
    typealias Pager = DirectionAboutYouPager

    @Test func withoutBodyFieldsTheBirthYearIsTheOnlyPage() {
        for consented in [false, true] {
            let pages = Pager.pages(servesBodyFields: false, consented: consented)
            #expect(pages == [.birthYear])
            #expect(Pager.next(after: .birthYear, in: pages) == nil, "Continue saves")
            #expect(Pager.previous(before: .birthYear, in: pages) == nil, "Back is the coordinator's")
        }
    }

    @Test func sexAndWeightArePagesOnlyOnceTheirConsentExists() {
        let asked = Pager.pages(servesBodyFields: true, consented: false)
        #expect(asked == [.birthYear, .consent])
        #expect(!asked.contains(.sex) && !asked.contains(.weight), "No move reaches sex or weight without the consent")
        #expect(Pager.next(after: .birthYear, in: asked) == .consent)
        #expect(Pager.next(after: .consent, in: asked) == nil, "\"Not now\" ends the step with the birth year")

        let granted = Pager.pages(servesBodyFields: true, consented: true)
        #expect(granted == [.birthYear, .sex, .weight])
        #expect(!granted.contains(.consent), "A consent that exists is not asked again")
    }

    @Test func continueAndBackWalkThePagesInOrder() {
        let pages = Pager.pages(servesBodyFields: true, consented: true)
        #expect(Pager.next(after: .birthYear, in: pages) == .sex)
        #expect(Pager.next(after: .sex, in: pages) == .weight)
        #expect(Pager.next(after: .weight, in: pages) == nil, "The last page saves")
        #expect(Pager.previous(before: .weight, in: pages) == .sex)
        #expect(Pager.previous(before: .sex, in: pages) == .birthYear)
        #expect(Pager.previous(before: .birthYear, in: pages) == nil, "The first page leaves through the coordinator")
        #expect(Pager.previous(before: .consent, in: Pager.pages(servesBodyFields: true, consented: false)) == .birthYear)
        #expect(Pager.next(after: .consent, in: pages) == nil && Pager.previous(before: .consent, in: pages) == nil,
                "A page that is not in the list leads nowhere")
    }

    @Test(arguments: [(false, false), (true, false), (true, true)])
    func theStepOpensOnItsFirstPageAndReturnsToItsLast(servesBodyFields: Bool, consented: Bool) {
        let pages = Pager.pages(servesBodyFields: servesBodyFields, consented: consented)
        #expect(Pager.initialPage(returning: false, pages: pages) == .birthYear)
        #expect(Pager.initialPage(returning: true, pages: pages) == pages.last)
        #expect(Pager.initialPage(returning: true, pages: []) == .birthYear && Pager.initialPage(returning: false, pages: []) == .birthYear)
    }

    @Test func returningOpensWeightWithConsentAndTheConsentWithout() {
        #expect(Pager.initialPage(returning: true, pages: Pager.pages(servesBodyFields: true, consented: true)) == .weight)
        #expect(Pager.initialPage(returning: true, pages: Pager.pages(servesBodyFields: true, consented: false)) == .consent)
        #expect(Pager.initialPage(returning: true, pages: Pager.pages(servesBodyFields: false, consented: false)) == .birthYear)
    }

    @Test func aPageThatLeftTheListResolvesToTheGateInFrontOfIt() {
        let asked = Pager.pages(servesBodyFields: true, consented: false)
        let granted = Pager.pages(servesBodyFields: true, consented: true)
        let none = Pager.pages(servesBodyFields: false, consented: false)
        for page in Page.allCases {
            #expect(asked.contains(Pager.resolved(page, in: asked)) && granted.contains(Pager.resolved(page, in: granted)))
            #expect(Pager.resolved(page, in: none) == .birthYear, "Fields the account doesn't serve are never drawn")
        }
        #expect(Pager.resolved(.sex, in: asked) == .consent && Pager.resolved(.weight, in: asked) == .consent,
                "A consent that went closes sex and weight")
        #expect(Pager.resolved(.consent, in: granted) == .sex, "A consent that arrived opens sex")
        #expect(Pager.resolved(.weight, in: granted) == .weight && Pager.resolved(.birthYear, in: asked) == .birthYear)
    }

    @Test func continueNeedsTheAnswerOfItsPage() {
        #expect(!Pager.canContinue(.birthYear, year: nil, sex: "female", hasWeight: true), "The birth year is required")
        #expect(Pager.canContinue(.birthYear, year: 1992, sex: nil, hasWeight: false))
        #expect(Pager.canContinue(.consent, year: 1992, sex: nil, hasWeight: false), "Allow is always available")
        #expect(!Pager.canContinue(.sex, year: 1992, sex: nil, hasWeight: true), "Nothing is selected until a tap")
        #expect(Pager.canContinue(.sex, year: 1992, sex: "unspecified", hasWeight: false))
        #expect(!Pager.canContinue(.weight, year: 1992, sex: "female", hasWeight: false), "An empty scale is passed with Skip")
        #expect(Pager.canContinue(.weight, year: 1992, sex: nil, hasWeight: true))
    }

    @Test func onlyTheBirthYearHasNoQuietWayPast() {
        #expect(Page.allCases.filter(Pager.canSkip) == [.consent, .sex, .weight])
        #expect(Page.allCases.map(\.rawValue) == ["birthYear", "consent", "sex", "weight"], "The names in aboutYou.page.<name>")
    }

    // MARK: the weight scale

    @Test func theScaleEndsWhereBodyWeightDoes() {
        let bounds = DirectionLiveAboutYou.weightBounds
        #expect(BodyWeight.isValid(Double(bounds.lowerBound) / 10) && BodyWeight.isValid(Double(bounds.upperBound) / 10))
        #expect(!BodyWeight.isValid(Double(bounds.lowerBound - 1) / 10) && !BodyWeight.isValid(Double(bounds.upperBound + 1) / 10))
        #expect(bounds.lowerBound < DirectionAboutYouMetrics.weightRest && DirectionAboutYouMetrics.weightRest < bounds.upperBound)
        for tenths in [bounds.lowerBound, bounds.lowerBound + 1, 699, 700, 701, bounds.upperBound] {
            #expect(BodyWeight.isValid(Double(tenths) / 10), "\(tenths)")
        }
    }

    @Test(arguments: ["en_GB", "de_DE", "ar_SA", "hi_IN"])
    func aRulerValueIsWrittenAsBodyWeightReadsIt(identifier: String) {
        let locale = Locale(identifier: identifier)
        let bounds = DirectionLiveAboutYou.weightBounds
        for tenths in [bounds.lowerBound, 699, 700, 701, 1005, bounds.upperBound] {
            let entry = DirectionLiveAboutYou.entry(tenths: tenths, locale: locale)
            #expect(BodyWeight.parse(entry, locale: locale) == Double(tenths) / 10, "\(entry)")
        }
    }

    @Test func oneTickIsATenthAndElevenPoints() {
        let bounds = 250...3500
        typealias Ruler = DirectionWeightRuler
        #expect(Ruler.offset(of: 250, in: bounds) == 0 && Ruler.offset(of: 251, in: bounds) == 11)
        #expect(Ruler.offset(of: 700, in: bounds) - Ruler.offset(of: 699, in: bounds) == DirectionAboutYouMetrics.tickPitch)
        #expect(Ruler.offset(of: 710, in: bounds) - Ruler.offset(of: 700, in: bounds) == 110, "110 pt per kilogram")
        #expect(Ruler.offset(of: 100, in: bounds) == 0 && Ruler.offset(of: 9000, in: bounds) == Ruler.offset(of: 3500, in: bounds))
        for tenths in [250, 699, 700, 3500] {
            #expect(Ruler.tenths(at: Ruler.offset(of: tenths, in: bounds), in: bounds) == tenths)
        }
        #expect(Ruler.tenths(at: Ruler.offset(of: 700, in: bounds) + 5, in: bounds) == 700, "Less than half a tick stays")
        #expect(Ruler.tenths(at: Ruler.offset(of: 700, in: bounds) + 6, in: bounds) == 701)
        #expect(Ruler.tenths(at: -80, in: bounds) == 250 && Ruler.tenths(at: 1_000_000, in: bounds) == 3500, "A bounce past an end")
        #expect(Ruler.tickHeight(700) == DirectionAboutYouMetrics.tickMajor && Ruler.tickHeight(705) == DirectionAboutYouMetrics.tickMid)
        #expect(Ruler.tickHeight(701) == DirectionAboutYouMetrics.tickMinor && Ruler.tickHeight(699) == DirectionAboutYouMetrics.tickMinor)
    }

    @Test func aStepIsOneTenthAndStartsWhereTheEmptyScaleRests() {
        let bounds = 250...3500
        typealias Card = DirectionWeightCard
        #expect(Card.stepped(nil, by: -1, in: bounds) == 699 && Card.stepped(nil, by: 1, in: bounds) == 701)
        #expect(Card.stepped(700, by: 1, in: bounds) == 701 && Card.stepped(700, by: -1, in: bounds) == 699)
        #expect(Card.stepped(250, by: -1, in: bounds) == 250 && Card.stepped(3500, by: 1, in: bounds) == 3500, "The ends hold")
        #expect(Card.stepped(nil, by: 1, in: 250...400) == 400 && Card.stepped(nil, by: -1, in: 800...900) == 800,
                "A resting place outside the range starts at the nearest end")
    }

    @Test func theYearWheelMovesOneYearForVoiceOver() {
        let years = Array((1920...2010).reversed())
        typealias Wheel = DirectionBirthYearWheel
        #expect(Wheel.year(after: nil, by: 1, in: years) == 2010 && Wheel.year(after: nil, by: -1, in: years) == 2010,
                "From no year either swipe starts at the row next to the prompt")
        #expect(Wheel.year(after: 1992, by: 1, in: years) == 1993 && Wheel.year(after: 1992, by: -1, in: years) == 1991)
        #expect(Wheel.year(after: 2010, by: 1, in: years) == 2010 && Wheel.year(after: 1920, by: -1, in: years) == 1920)
        #expect(Wheel.year(after: nil, by: 1, in: []) == nil)
    }

    @Test(arguments: ["en_GB", "de_DE"])
    func onlyTheRefusedBirthYearBelongsToTheFirstPage(identifier: String) {
        let now = Date(timeIntervalSince1970: 1_797_379_200)
        let latest = OnboardingCoordinator.latestBirthYear(now: now)
        #expect(DirectionLiveAboutYou.refusesBirthYear(String(localized: "Choose a year between 1920 and \(latest)."), now: now))
        #expect(!DirectionLiveAboutYou.refusesBirthYear(nil, now: now))
        #expect(!DirectionLiveAboutYou.refusesBirthYear(BodyWeight.rangeMessage, now: now))
        #expect(!DirectionLiveAboutYou.refusesBirthYear(String(localized: "about_you_save_failed", table: "Direction",
                                                               locale: Locale(identifier: identifier)), now: now))
    }
}
