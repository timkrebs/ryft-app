import Foundation
import Testing
@testable import Ryft

/// Whether the consent screen can help after a status `PUT`'s `403 consent_required` (design note §1.4, CB10).
@Suite("Consent: the athlete status")
@MainActor
struct StatusConsentTests {
    /// A version the contract doesn't list yet, standing in for January's.
    private static let january = "2027-01-15"
    private static let old = Consent(policyVersion: "2026-12-01", grantedAt: Date(timeIntervalSince1970: 1_796_000_000))
    private static let toJanuary = Consent(policyVersion: january, grantedAt: Date(timeIntervalSince1970: 1_800_000_000))

    private let clock = TestClock()
    private let env: AppEnvironment

    init() {
        env = .test(clock: clock)
        env.confirmedConsent = { Self.old }
    }

    /// The policy in force, as a fresh `GET /v1/config` answer.
    private func policy(_ version: String) {
        env.consent.received(RemoteConfig(flags: [:], evaluatedAt: clock.now(), ttlSec: 21_600, privacyPolicyVersion: version),
                             at: clock.now(), binding: AccountBinding(env))
    }

    /// Until the contract lists a version that names the status, nobody is sent to the consent screen (it would loop).
    @Test func theContractListsNoVersionYet() {
        #expect(ConsentState.statusVersions.isEmpty)
        #expect(env.consent.namedStatusVersions.isEmpty)
        policy(Self.january)
        #expect(!env.consent.statusConsentCanHelp())
        #expect(!ConsentState.namesAthleteStatus(Self.january))
        #expect(!ConsentState.namesAthleteStatus(nil))
    }

    @Test func aNamedNewerVersionHelps() {
        env.consent.namedStatusVersions = [Self.january]
        policy(Self.january)
        #expect(env.consent.statusConsentCanHelp())
    }

    /// Withdrawn (RYFT confirms no grant): agreeing grants the version in force, which names the status.
    @Test func noGrantHelps() {
        env.consent.namedStatusVersions = [Self.january]
        env.confirmedConsent = { nil }
        policy(Self.january)
        #expect(env.consent.statusConsentCanHelp())
    }

    /// The account already agreed to the version in force: the screen can't add anything.
    @Test func aGrantToTheVersionInForceDoesnt() {
        env.consent.namedStatusVersions = [Self.january]
        env.confirmedConsent = { Self.toJanuary }
        policy(Self.january)
        #expect(!env.consent.statusConsentCanHelp())
    }

    /// The version in force doesn't name the status, even if a listed one exists.
    @Test func anUnnamedVersionInForceDoesnt() {
        env.consent.namedStatusVersions = [Self.january]
        policy("2026-12-01")
        #expect(!env.consent.statusConsentCanHelp())
    }

    /// No fresh answer about the policy in force: never guessed.
    @Test func aStaleOrMissingPolicyDoesnt() {
        env.consent.namedStatusVersions = [Self.january]
        #expect(!env.consent.statusConsentCanHelp(), "never heard")
        policy(Self.january)
        clock.advance(by: .seconds(ConsentState.defaultTTL + 1))
        #expect(!env.consent.statusConsentCanHelp(), "older than its ttl")
    }

    /// This phone agreed to it and waits for RYFT's word: showing the screen again would loop.
    @Test func anAgreementAwaitingConfirmationDoesnt() {
        env.consent.namedStatusVersions = [Self.january]
        policy(Self.january)
        env.consent.consented(to: Self.january, at: clock.now())
        #expect(!env.consent.statusConsentCanHelp())
    }
}
