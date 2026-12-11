import Auth
import Foundation
import SwiftUI
import Testing
@testable import Ryft

@MainActor
struct RecognitionMemorySettingTests {
    @MainActor
    private struct Setup {
        let api: MockPlatformAPI
        let state: AppState
        let model: RecognitionMemorySettings

        init(_ setting: RecognitionMemorySetting?, demo: Bool = false) async throws {
            api = MockPlatformAPI(recognitionMemory: setting)
            state = AppState(env: .test(api: api, flags: [.nutritionDiaryEnabled: true, .nutritionRecognition: true], demo: demo))
            state.user = try await api.me()
            model = RecognitionMemorySettings(state: state)
        }
    }

    @Test func disabledRecognitionAllowsOnlyTurnOffAndDeletion() async throws {
        let s = try await Setup(.init(enabled: true, applies: true))
        let flags = try #require(s.state.env.flags as? StaticFlags)
        flags.overrides[.nutritionRecognition] = false
        #expect(s.model.offersSwitch)
        await s.model.setEnabled(false)
        let turnOff = try #require(s.model.confirm())
        await turnOff.value
        #expect(s.model.setting?.enabled == false && !s.model.offersSwitch)
        await s.model.setEnabled(true)
        #expect(s.api.count("patchMe") == 1 && s.model.confirmation == nil)
        s.model.askToDelete()
        let deletion = try #require(s.model.confirm())
        await deletion.value
        #expect(s.model.erasure == .erased)
    }

    @Test(arguments: [nil, false, true] as [Bool?])
    func profileShowsRecognitionMemoryOnlyWhenServed(_ applies: Bool?) async throws {
        let s = try await Setup(applies.map { .init(enabled: true, applies: $0) })
        // Exercise an account without separate photo-consent rows requiring their own refresh.
        s.state.user?.aiConsents = nil
        let page = NavigationStack {
            ProfilePageView(page: .privacyAndData)
                .environment(ProfilePrompts())
        }
        .previewEnvironment(s.state)
        .toggleStyle(.ryft)
        .environment(\.locale, Locale(identifier: "en"))
        let readCount = s.api.count("me")

        try await HostedWindow.run(width: 390, height: 1_600, typeSize: .accessibility3, category: .accessibilityExtraLarge, page) { w in
            try await w.wait("the privacy page") { w.node("Privacy and data", exactly: true) != nil }
            try await w.settle()
            let toggle = w.nodes().first { $0.identifier == ProfileRow.recognitionMemory.identifier }
            let delete = w.nodes().first { $0.identifier == ProfileRow.deleteRecognitionMemory.identifier }
            #expect((toggle != nil) == (applies != nil))
            #expect((delete != nil) == (applies != nil))
            #expect((w.node("Learning is inactive until you allow meal photos.", exactly: true) != nil) == (applies == false))
            if let toggle, let delete {
                #expect(toggle.hint?.contains("12 months after last use") == true)
                #expect(delete.hint?.contains("erase what it learned") == true)
                #expect(toggle.frame.maxX <= 390 && delete.frame.maxX <= 390)
            }
        }
        if applies == nil {
            #expect(s.api.count("me") == readCount)
            await s.model.setEnabled(true)
            s.model.askToDelete()
            #expect(s.model.confirmation == nil)
            #expect(s.api.count("patchMe") == 0 && s.api.count("deleteRecognitionMemory") == 0)
        }
    }

    /// Writes Privacy and data with the learning rows as PNGs (dark; default and AX3; English and German) when
    /// `RECOGNITION_SHOTS_DIR` is set or `build/previews/recognition-memory/.capture` exists; otherwise does nothing.
    /// For comparing, not a golden-file test.
    @Test(arguments: [true, false])
    func writePrivacyShots(_ applies: Bool) async throws {
        let marked = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("build/previews/recognition-memory")
        let dir = ProcessInfo.processInfo.environment["RECOGNITION_SHOTS_DIR"]
            ?? (FileManager.default.fileExists(atPath: marked.appendingPathComponent(".capture").path) ? marked.path : nil)
        guard let dir else { return }
        for language in ["en", "de"] {
            for (size, typeSize, category) in [("default", DynamicTypeSize.large, UIContentSizeCategory.large),
                                               ("ax3", .accessibility3, .accessibilityExtraLarge)] {
                let s = try await Setup(.init(enabled: true, applies: applies))
                let page = NavigationStack {
                    ProfilePageView(page: .privacyAndData)
                        .environment(ProfilePrompts())
                }
                .previewEnvironment(s.state)
                .toggleStyle(.ryft)
                .environment(\.locale, Locale(identifier: language))
                .environment(\.colorScheme, .dark)
                try await HostedWindow.run(width: 390, height: size == "ax3" ? 2_400 : 1_400, bottomInset: 34,
                                           typeSize: typeSize, category: category, page) { w in
                    try await w.wait("the learning switch") {
                        w.nodes().contains { $0.identifier == ProfileRow.recognitionMemory.identifier }
                    }
                    try await w.settle()
                    let image = try await PagedWindowShot.image(w)
                    let name = "privacy-\(applies ? "applies" : "inactive")-\(language)-\(size).png"
                    try #require(image.pngData()).write(to: URL(fileURLWithPath: "\(dir)/\(name)"))
                }
            }
        }
    }

    @Test func turningOnWritesWithoutConfirmation() async throws {
        let s = try await Setup(.init(enabled: false, applies: false))
        #expect(!s.model.enabled && s.model.showsInactiveNote)
        await s.model.setEnabled(true)
        #expect(s.model.confirmation == nil)
        #expect(s.api.mePatches.count == 1 && s.api.mePatches.first?.recognitionMemory?.enabled == true)
        #expect(s.model.enabled && s.model.showsInactiveNote)
        #expect(s.state.user?.recognitionMemory?.enabled == true)
    }

    @Test func latestUserReadControlsWhetherRecognitionMemoryIsOffered() async throws {
        let s = try await Setup(nil)
        var served = try #require(s.state.user)
        served.recognitionMemory = .init(enabled: true, applies: true)
        let repository = s.state.repository
        let change = repository.userChange()
        await repository.store(user: served, asOf: change).committed()
        #expect(s.model.setting == nil)

        await repository.store(fetchedUser: served, askedAt: s.state.env.clock.now()).committed()
        #expect(s.model.setting == served.recognitionMemory)
        served.recognitionMemory = nil
        await repository.store(fetchedUser: served, askedAt: s.state.env.clock.now()).committed()
        #expect(s.model.setting == nil)
    }

    @Test func turningOffWaitsForConfirmationAndCancelKeepsLearningOn() async throws {
        let s = try await Setup(.init(enabled: true, applies: true), demo: true)
        #expect(try await s.api.nutritionMealExport(after: nil).recognitionMemory?.count == 1)

        await s.model.setEnabled(false)
        #expect(s.model.confirmation == .turnOff && s.model.enabled && s.api.count("patchMe") == 0)
        s.model.cancelConfirmation()
        #expect(s.model.confirmation == nil && s.model.enabled && s.api.count("patchMe") == 0)
        #expect(try await s.api.nutritionMealExport(after: nil).recognitionMemory?.count == 1)

        await s.model.setEnabled(false)
        let write = try #require(s.model.confirm())
        await write.value
        let patch = try #require(s.api.mePatches.first)
        let body = try #require(JSONSerialization.jsonObject(with: APIClient.jsonEncoder.encode(patch)) as? NSDictionary)
        let documented = try #require(JSONSerialization.jsonObject(with: Fixture.data("recognition_memory_patch")) as? NSDictionary)
        #expect(body == documented)
        #expect(!s.model.enabled && s.api.count("patchMe") == 1 && s.api.count("deleteRecognitionMemory") == 0)
        #expect(try await s.api.me().recognitionMemory?.enabled == false)
        #expect(try await s.api.nutritionMealExport(after: nil).recognitionMemory?.isEmpty == true)
    }

    @Test(arguments: [false, true])
    func deletingCorrectionsRequiresConfirmationAndKeepsTheSwitch(_ enabled: Bool) async throws {
        let s = try await Setup(.init(enabled: enabled, applies: true))
        s.model.askToDelete()
        #expect(s.model.confirmation == .delete && s.api.count("deleteRecognitionMemory") == 0)
        s.model.cancelConfirmation()
        #expect(s.api.count("deleteRecognitionMemory") == 0)

        s.model.askToDelete()
        let write = try #require(s.model.confirm())
        await write.value
        #expect(s.api.count("deleteRecognitionMemory") == 1 && s.api.count("patchMe") == 0)
        #expect(s.model.enabled == enabled)
        #expect(try await s.api.nutritionMealExport(after: nil).recognitionMemory?.isEmpty == true)
    }

    @Test(arguments: [false, true])
    func reopenedPrivacyShowsErasureFailureAndRetryConfirmsDeletion(_ timedOut: Bool) async throws {
        let api = MockPlatformAPI(recognitionMemory: .init(enabled: true, applies: true))
        let state = AppState(env: .test(api: api, flags: [.nutritionDiaryEnabled: true, .nutritionRecognition: true]))
        state.user = try await api.me()
        let gate = Gate()
        defer { Task { await gate.open() } }
        api.beforeDeleteRecognitionMemory = {
            await gate.wait()
            if timedOut { throw APIError.transport(URLError(.timedOut)) }
            throw APIError.http(403, "refused")
        }

        var original: RecognitionMemorySettings? = RecognitionMemorySettings(state: state)
        weak var dismissed: RecognitionMemorySettings?
        dismissed = original
        original?.askToDelete()
        let write = try #require(original?.confirm())
        try #require(await eventually { api.count("deleteRecognitionMemory") == 1 })
        original = nil
        #expect(dismissed == nil)
        let whileErasing = RecognitionMemorySettings(state: state)
        #expect(whileErasing.erasure == .erasing && whileErasing.isWriting)

        await gate.open()
        await write.value
        api.beforeDeleteRecognitionMemory = nil
        let reopened = RecognitionMemorySettings(state: state)
        let expectedFailure: SettingsWriteFailure = timedOut ? .noAnswer : .refused
        guard case .failed(let failure, _) = reopened.erasure else {
            Issue.record("Erasure failure missing after returning to Privacy")
            return
        }
        #expect(failure == expectedFailure)
        #expect(!reopened.isWriting)

        let card = RecognitionMemoryCard(state: state).toggleStyle(.ryft).environment(\.locale, Locale(identifier: "en"))
        try await HostedWindow.run(width: 390, height: 800, card) { w in
            let message = timedOut ? "RYFT couldn't confirm whether your saved corrections were deleted."
                : "RYFT couldn't delete your saved corrections."
            try await w.wait("the erasure failure") { w.node(message, exactly: true) != nil }
            let retry = try #require(w.nodes().first { $0.identifier == "profile.recognitionMemoryErasure.retry" })
            #expect(retry.label == "Try again")
            #expect(retry.activate())
            try await w.wait("the erasure confirmation") { w.node("Your saved corrections were deleted.", exactly: true) != nil }
            #expect(!w.nodes().contains { $0.identifier == "profile.recognitionMemoryErasure.retry" })
        }
        #expect(api.count("deleteRecognitionMemory") == 2)
        #expect(reopened.erasure == .erased)
        #expect(reopened.enabled)
    }

    @Test(arguments: [false, true])
    func reopenedPrivacyKeepsFailedErasureWhenLearningIsUnavailable(_ timedOut: Bool) async throws {
        let s = try await Setup(.init(enabled: true, applies: true))
        let gate = Gate()
        defer { Task { await gate.open() } }
        s.api.beforeDeleteRecognitionMemory = {
            await gate.wait()
            if timedOut { throw APIError.transport(URLError(.timedOut)) }
            throw APIError.http(403, "")
        }
        s.model.askToDelete()
        let write = try #require(s.model.confirm())
        try #require(await eventually { s.api.count("deleteRecognitionMemory") == 1 })

        var rollback = try #require(s.state.user)
        rollback.recognitionMemory = nil
        s.api.meAnswer = rollback
        try await s.state.repository.refreshUser(mode: .latest)
        #expect(s.model.setting == nil && s.model.erasure == .erasing)
        await gate.open()
        await write.value
        s.api.beforeDeleteRecognitionMemory = nil

        let reopened = RecognitionMemorySettings(state: s.state)
        #expect(reopened.setting == nil && !reopened.isWriting)
        #expect(reopened.erasure == .failed(timedOut ? .noAnswer : .refused, details: timedOut ? nil : "HTTP 403"))
        (s.state.env.flags as? StaticFlags)?.overrides[.nutritionRecognition] = false

        let page = NavigationStack {
            ProfilePageView(page: .privacyAndData)
                .environment(ProfilePrompts())
        }
        .previewEnvironment(s.state)
        .toggleStyle(.ryft)
        .environment(\.locale, Locale(identifier: "en"))
        try await HostedWindow.run(width: 390, height: 1_600, typeSize: .accessibility3, category: .accessibilityExtraLarge, page) { w in
            let message = timedOut ? "RYFT couldn't confirm whether your saved corrections were deleted."
                : "RYFT couldn't delete your saved corrections."
            try await w.wait("the erasure failure") { w.node(message, exactly: true) != nil }
            #expect(w.nodes().contains { $0.identifier == "profile.recognitionMemoryErasure.retry" })
            let identifiers = w.nodes().map(\.identifier)
            #expect(!identifiers.contains(ProfileRow.recognitionMemory.identifier))
            #expect(!identifiers.contains(ProfileRow.deleteRecognitionMemory.identifier))
        }
        await reopened.retryErasure()
        #expect(s.api.count("deleteRecognitionMemory") == 2 && reopened.erasure == .erased)
    }

    @Test func erasureOutcomeDoesNotFollowTheNextAccount() async throws {
        let client = MockAuthClient(session: .preview(id: MockData.user.id))
        let defaults = UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)") ?? .standard
        let auth = AuthService(client: client, defaults: defaults, wipeLocalData: { _ in true },
                               launchNotificationStep: { _ in },
                               deleteRemoteAccount: { AccountDeleted(status: "deleted", authUserDeleted: true) },
                               postAppleAuthorization: { _ in })
        let setting = RecognitionMemorySetting(enabled: true, applies: true)
        let api = MockPlatformAPI(recognitionMemory: setting)
        let state = AppState(env: .test(api: api, auth: auth, flags: [.nutritionDiaryEnabled: true, .nutritionRecognition: true]))
        state.bindAccountHooks(auth, apiStatus: APIStatus())
        state.user = try await api.me()
        let original = RecognitionMemorySettings(state: state)
        original.askToDelete()
        let write = try #require(original.confirm())
        await write.value
        #expect(original.erasure == .erased)

        let incoming = UUID()
        client.emit(.signedIn, .preview(id: incoming))
        try #require(await eventually { auth.accountID == incoming.uuidString })
        state.user = User(id: incoming, name: "", tz: "Europe/Berlin", maxHr: 180, sleepBaseMin: 480, recognitionMemory: setting)
        let reopened = RecognitionMemorySettings(state: state)
        #expect(reopened.setting != nil)
        #expect(reopened.erasure == nil && original.erasure == nil)
    }

    @Test func erasureSendsBodylessDeleteWithAppAttestOutsideTheInviteGate() async throws {
        let rig = AttestRig()
        let route = "DELETE /v1/nutrition/recognition/memory"
        rig.status.observe([.inviteRequired], enforced: true)
        rig.server.reply(route, .init(status: 204, body: Data()))
        try await rig.api.deleteRecognitionMemory()
        let request = try #require(rig.server.requests(route).first)
        #expect(request.body.isEmpty && request.appToken == "tok-1")
        #expect(rig.server.count(route) == 1)
    }

    @Test func rejectedPatchRestoresTheServerSwitchAndUsesSettingsFailure() async throws {
        let s = try await Setup(.init(enabled: true, applies: true))
        s.api.failNext = APIError.http(422, "unavailable", requestID: "sample-refusal")
        await s.model.setEnabled(false)
        let write = try #require(s.model.confirm())
        await write.value

        #expect(s.api.count("patchMe") == 1)
        #expect(!s.model.isWriting && s.model.enabled)
        #expect(s.state.user?.recognitionMemory?.enabled == true)
        #expect(s.model.failure == .refused && s.model.failureDetails?.contains("sample-refusal") == true)
    }
}
