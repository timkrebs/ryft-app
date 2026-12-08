import Foundation
import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// #170, Copilot: with the legacy Profile tab (`app.structure_v2` off), an A→B switch can leave the Weight page mounted.
/// Its field's draft is A's; B must never see it, nor save it to B's account. Synthetic data only.
@MainActor
@Suite("Profile → Weight across an account switch", .serialized)
struct ProfileWeightAccountTests {
    nonisolated static let a = UUID(uuidString: "0000000A-0000-4000-8000-0000000001A1") ?? UUID()
    nonisolated static let b = UUID(uuidString: "0000000B-0000-4000-8000-0000000001B2") ?? UUID()

    private func textFields(_ w: HostedWindow) -> [UITextField] {
        func walk(_ view: UIView) -> [UITextField] {
            (view as? UITextField).map { [$0] } ?? view.subviews.flatMap(walk)
        }
        return walk(w.window)
    }

    private func shows(_ w: HostedWindow, _ text: String) -> Bool {
        textFields(w).contains { ($0.text ?? "").contains(text) }
    }

    @Test("A's weight in the field is gone once B is signed in, with the page still open", .timeLimit(.minutes(1)))
    func bNeverSeesAsWeight() async throws {
        let client = MockAuthClient(session: .preview(id: Self.a))
        let defaults = UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)") ?? .standard
        let auth = AuthService(client: client, settings: Settings(defaults: defaults), defaults: defaults,
                               wipeLocalData: { _ in true },
                               deleteRemoteAccount: { AccountDeleted(status: "deleted", authUserDeleted: true) },
                               postAppleAuthorization: { _ in })
        let state = AppState(env: .test(auth: auth))
        var userA = MockData.user
        userA.weightKg = 83.4
        userA.weightSource = .manual
        state.user = userA

        let sync = SyncService.ungated(env: state.env)
        let coordinator = SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: state.env.clock)
        let screens = ScreenModels(state: state, sync: sync, coordinator: coordinator, store: TrainPreview.store,
                                   library: TrainPreview.library, apiStatus: APIStatus())
        let view = ProfileView(initialRoute: .weight)
            .environment(\.appEnvironment, state.env)
            .environment(screens)
            .environment(state.env.settings)
            .environment(state.env.auth)
            .environment(sync)
            .environment(state)
            .environment(TrainPreview.library)
            .environment(TrainPreview.sync)
            .environment(TrainPreview.coordinator)
            .environment(state.env.connectivityMonitor)
            .environment(\.locale, Locale(identifier: "en_US"))

        try await HostedWindow.run(width: 390, height: 844, view) { w in
            try await w.wait("A's weight in the field", timeout: .seconds(15)) { shows(w, "83.4") }

            // Straight from A to B, as the app does it: A's store goes, then B's session, then B's account.
            state.accountChanged(from: Self.a.uuidString)
            client.signInSession = .preview(id: Self.b)
            _ = await auth.logIn(email: "alex@example.com", password: "0123456789")
            #expect(auth.accountID == Self.b.uuidString)
            var userB = MockData.user
            userB.weightKg = 61
            userB.weightSource = .manual
            state.user = userB

            try await w.wait("A's draft gone", timeout: .seconds(15)) { !shows(w, "83.4") }
            try await w.settle()
            #expect(!shows(w, "83.4"), "B sees A's weight: \(textFields(w).map { $0.text ?? "" })")
        }
    }
}
