import SwiftUI

/// The introduction's previews: every state of ui-spec D from `MockPlus`, as the sheet presents it, in English and German, at
/// the default size and at AX3. One preview runs the real model against `MockStoreKitClient`.
@MainActor
enum PlusIntroductionPreview {
    nonisolated static let german = Locale(identifier: "de_DE")
    nonisolated static let english = Locale(identifier: "en_US")

    /// The content for a named state (`MockPlus.introductionStates`), on its own (the shots) …
    static func content(_ name: String) -> PlusIntroductionContent {
        let inputs = MockPlus.introductionInputs(name)
        return PlusIntroductionContent(presentation: PlusIntroductionPresentation(inputs), features: MockPlus.features,
                                       productName: MockPlus.displayName(forProduct:), actions: .preview)
    }

    /// … and in a sheet, as `plusIntroduction(isPresented:)` presents it. (Not named `sheet`: `PresentedRootTests` reads
    /// every `.sheet(` call in `Ryft/` as a presentation.)
    static func inSheet(_ name: String, locale: Locale = english, typeSize: DynamicTypeSize = .large) -> some View {
        Color.clear
            .sheet(isPresented: .constant(true)) {
                content(name)
                    .presentationDetents([.large])
                    .presentedRoot()
                    .environment(\.locale, locale)
                    .environment(\.dynamicTypeSize, typeSize)
            }
            .previewEnvironment()
    }

    /// The real model and store, signed in, `plus.enabled` on, prices from `MockStoreKitClient` (a purchase there is a
    /// cancel unless one is queued). Tap a row: `Confirming…`, then the offer again.
    static func live() -> some View {
        let kit = MockStoreKitClient()
        let api = MockPlatformAPI()
        api.plusTokenAnswers = [.success(PlusToken(appAccountToken: UUID()))]
        let env = AppEnvironment.test(api: api, clock: TestClock(), auth: .preview(),
                                      flags: [.plusEnabled: true, .coachEnabled: true], storeKit: kit)
        (env.flags as? StaticFlags)?.plus = MockPlus.config
        let state = AppState(env: env)
        // The preview session's account (`Session.preview`), so the store reads this user as the signed-in one.
        state.repository.store(user: User(id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!, name: "Alex Doe",
                                          tz: TimeZone.current.identifier, maxHr: 185, sleepBaseMin: 480))
        let store = PlusStore(state: state)
        let introduction = PlusIntroduction(env: env, store: store, shipped: MockPlus.shipped)
        Task { await kit.setProducts(MockPlus.products) }
        return Color.clear
            .sheet(isPresented: .constant(true)) {
                PlusIntroductionSheet(model: PlusIntroductionModel(introduction: introduction, env: env))
                    .presentationDetents([.large])
                    .presentedRoot()
            }
            .previewEnvironment(state)
    }
}

#Preview("Plus intro · live (MockStoreKitClient)") { PlusIntroductionPreview.live() }

#Preview("Plus intro · offer") { PlusIntroductionPreview.inSheet("offer") }
#Preview("Plus intro · one product") { PlusIntroductionPreview.inSheet("one-product") }
#Preview("Plus intro · loading") { PlusIntroductionPreview.inSheet("loading") }
#Preview("Plus intro · still loading") { PlusIntroductionPreview.inSheet("still-loading") }
#Preview("Plus intro · could not load") { PlusIntroductionPreview.inSheet("could-not-load") }
#Preview("Plus intro · nothing to offer") { PlusIntroductionPreview.inSheet("nothing-to-offer") }
#Preview("Plus intro · confirming") { PlusIntroductionPreview.inSheet("confirming") }
#Preview("Plus intro · pending") { PlusIntroductionPreview.inSheet("pending") }
#Preview("Plus intro · activating") { PlusIntroductionPreview.inSheet("activating") }
#Preview("Plus intro · could not activate") { PlusIntroductionPreview.inSheet("failed-could-not-activate") }
#Preview("Plus intro · not confirmed") { PlusIntroductionPreview.inSheet("failed-not-confirmed") }
#Preview("Plus intro · other account") { PlusIntroductionPreview.inSheet("failed-other-account") }
#Preview("Plus intro · unlinked") { PlusIntroductionPreview.inSheet("failed-unlinked") }
#Preview("Plus intro · unlinked, test purchase") { PlusIntroductionPreview.inSheet("failed-unlinked-test") }
#Preview("Plus intro · RYFT unavailable") { PlusIntroductionPreview.inSheet("failed-unavailable") }
#Preview("Plus intro · App Store unavailable") { PlusIntroductionPreview.inSheet("failed-store-unavailable") }
#Preview("Plus intro · unverified") { PlusIntroductionPreview.inSheet("failed-unverified") }
#Preview("Plus intro · restore found nothing") { PlusIntroductionPreview.inSheet("restore-nothing") }
#Preview("Plus intro · active") { PlusIntroductionPreview.inSheet("active") }
#Preview("Plus intro · active, test purchase") { PlusIntroductionPreview.inSheet("active-sandbox") }

#Preview("Plus intro · offer · AX3") { PlusIntroductionPreview.inSheet("offer", typeSize: .accessibility3) }
#Preview("Plus intro · pending · AX3") { PlusIntroductionPreview.inSheet("pending", typeSize: .accessibility3) }
#Preview("Plus intro · could not activate · AX3") {
    PlusIntroductionPreview.inSheet("failed-could-not-activate", typeSize: .accessibility3)
}
#Preview("Plus intro · active · AX3") { PlusIntroductionPreview.inSheet("active", typeSize: .accessibility3) }

#Preview("Plus intro · offer · German") { PlusIntroductionPreview.inSheet("offer", locale: PlusIntroductionPreview.german) }
#Preview("Plus intro · activating · German") {
    PlusIntroductionPreview.inSheet("activating", locale: PlusIntroductionPreview.german)
}
#Preview("Plus intro · unlinked · German") {
    PlusIntroductionPreview.inSheet("failed-unlinked", locale: PlusIntroductionPreview.german)
}
#Preview("Plus intro · active · German") { PlusIntroductionPreview.inSheet("active", locale: PlusIntroductionPreview.german) }
#Preview("Plus intro · offer · German · AX3") {
    PlusIntroductionPreview.inSheet("offer", locale: PlusIntroductionPreview.german, typeSize: .accessibility3)
}
