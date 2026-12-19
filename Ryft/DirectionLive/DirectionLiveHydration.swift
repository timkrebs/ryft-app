import SwiftUI

/// The most recently presented surface owns the scan. A setup cover temporarily hides its presenter.
struct DirectionLiveHydration: ViewModifier {
    let coordinator: HydrationScanCoordinator
    let writer: any NFCTagWriter
    @Environment(\.appEnvironment) private var env
    @Environment(\.locale) private var locale
    @State private var surfaceID = UUID()
    @State private var showing = false
    @State private var visible = false

    private var active: Bool { coordinator.activeSurface == surfaceID }

    func body(content: Content) -> some View {
        let adapter = DirectionHydrationAdapter(coordinator, env: env, locale: locale, active: { active })
        return content
            .overlayPreferenceValue(DirectionQuickAddAnchor.self) { anchor in
                if active, !showing, coordinator.banner != nil || coordinator.notice != nil {
                    GeometryReader { proxy in
                        // Quick Add shares the bar's centre. Mirror its distance from the bottom edge
                        // so the banner clears both the single and double row tab layouts.
                        let bottom = anchor.map {
                            2 * (proxy.size.height - proxy[$0].midY) + proxy.safeAreaInsets.bottom - DirectionTodayMetrics.tabBottom
                        }
                        ViewThatFits(in: .vertical) {
                            adapter.toast.fixedSize(horizontal: false, vertical: true)
                            ScrollView { adapter.toast }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                        .padding(.horizontal, DirectionSpacing.cardPadding)
                        .padding(.bottom, max(0, bottom ?? 0) + DirectionSurfaceMetrics.tileGap)
                    }
                }
            }
            .onAppear {
                visible = true
                coordinator.surfaceAppeared(surfaceID)
            }
            .onDisappear {
                visible = false
                if !showing { coordinator.surfaceDisappeared(surfaceID) }
            }
            .sensoryFeedback(.success, trigger: coordinator.hapticTrigger) { _, _ in active }
            .sheet(item: adapter.presentation(cover: false), onDismiss: dismissed) { item in
                adapter.contents(item, writer: writer)
                    .onAppear { showing = true }
                    .presentedRoot()
            }
            .fullScreenCover(item: adapter.presentation(cover: true), onDismiss: dismissed) { item in
                adapter.contents(item, writer: writer)
                    .onAppear { showing = true }
                    .directionPresented().presentedRoot()
            }
            .onChange(of: coordinator.store.scanAvailable) { _, available in
                if !available { coordinator.clearScan() }
            }
    }

    private func dismissed() {
        showing = false
        if !visible { coordinator.surfaceDisappeared(surfaceID) }
    }
}

@MainActor
struct DirectionHydrationAdapter {
    typealias Presentation = HydrationScanCoordinator.Presentation

    struct Item: Identifiable {
        let id: Int
        let presentation: Presentation
    }

    let scan: HydrationScanCoordinator
    let locale: Locale
    let current: () -> Bool
    private let generation: Int

    init(_ scan: HydrationScanCoordinator, env: AppEnvironment, locale: Locale, active: @escaping () -> Bool) {
        self.scan = scan
        self.locale = locale
        let owner = AccountBinding(env)
        let generation = scan.scanGeneration
        self.generation = generation
        current = {
            active() && scan.scanGeneration == generation && owner.isCurrent(in: env) && !env.auth.isLeaving && !env.auth.isDeletingAccount
        }
    }

    func words(_ key: String.LocalizationValue) -> String {
        let language = locale.language.languageCode?.identifier
        let bundle = language.flatMap { Bundle.main.path(forResource: $0, ofType: "lproj") }.flatMap(Bundle.init(path:)) ?? .main
        return String(localized: key, bundle: bundle, locale: locale)
    }

    func drink(_ raw: String?) -> String {
        switch raw.flatMap(HydrationDrinkType.init(rawValue:)) {
        case .water: words("Water")
        case .electrolytes: words("Electrolytes")
        case .coffee: words("Coffee")
        case .tea: words("Tea")
        case nil: words("Drink")
        }
    }

    private func number(_ ml: Int) -> String { HydrationDashboardPresentation.number(ml, locale: locale) }
    private func volume(_ ml: Int) -> String { words("\(number(ml)) ml") }

    @ViewBuilder var toast: some View {
        if current(), let banner = scan.banner {
            logged(banner)
                .id(banner.logID)
                .onAppear {
                    guard current(), scan.banner?.logID == banner.logID else { return }
                    scan.bannerAppeared()
                    let name = banner.tagName ?? drink("water")
                    let progress = words("\(number(banner.todayTotalMl)) of \(number(banner.goalMl)) ml")
                    AccessibilityNotification.Announcement(words("Logged \(name), \(number(banner.volumeMl)) ml. Today \(progress).")).post()
                }
        } else if current(), let notice = scan.notice {
            let failed = notice == .saveFailed
            let message = failed ? words("This couldn't be saved on your iPhone. Free up some storage and try again.")
                : words("Couldn't read the sticker yet. Scan it again.")
            let dismiss = { if current(), scan.notice == notice { scan.dismissNotice() } }
            DirectionHydrationNotice(message: message, retry: .init(title: words("Try again"), identifier: failed ? "hydration.retry" : "hydration.rescan") {
                guard current(), scan.notice == notice else { return }
                // A config timeout has no pending drink. Return to scanning without replaying an old link.
                if failed {
                    scan.retrySave()
                } else {
                    dismiss()
                }
            }, dismiss: dismiss)
        }
    }

    func logged(_ banner: HydrationScanCoordinator.Banner) -> DirectionHydrationBanner {
        let owns = { current() && scan.banner?.logID == banner.logID }
        let name = banner.tagName ?? drink("water")
        let progress = words("\(number(banner.todayTotalMl)) of \(number(banner.goalMl)) ml")
        let today = words("Today \(progress)")
        let detail = [name, volume(banner.volumeMl), today].joined(separator: " · ")
        let canAdjust = scan.store.canAdjustToHalf(banner.logID, serving: banner.serving)
        let adjust = DirectionPromptAction(title: words("Adjust to 50 %"), identifier: "hydration.adjust") {
            if owns() { scan.adjustToHalf() }
        }
        let undo = DirectionPromptAction(title: words("Undo"), identifier: "hydration.undo") { if owns() { scan.undo() } }
        return DirectionHydrationBanner(title: words("Drink logged"), detail: detail, adjust: canAdjust ? adjust : nil, undo: undo) {
            if owns() { scan.dismissBanner() }
        }
    }

    func presentation(cover: Bool) -> Binding<Item?> {
        guard current(), let presented = scan.presented else { return .constant(nil) }
        let setup: Bool
        if case .setup(let id, nil) = presented { setup = !scan.store.isTombstoned(id) } else { setup = false }
        guard cover == setup else { return .constant(nil) }
        let item = Item(id: generation, presentation: presented)
        let owns = { current() && scan.presented == presented }
        return Binding(get: { owns() ? item : nil }, set: { value in
            if value == nil, owns() { scan.dismissPresentation() }
        })
    }

    @ViewBuilder func contents(_ item: Item, writer: any NFCTagWriter) -> some View {
        let owns = { current() && item.id == generation && scan.presented == item.presentation }
        let close = { if owns() { scan.dismissPresentation() } }
        if owns() {
            switch item.presentation {
            case .setup(let id, let revision):
                let restore = revision != nil || scan.store.isTombstoned(id)
                NFCTagSetupSheet(store: scan.store, tagID: id, mode: restore ? .restore(revision) : .setup, source: .nfc,
                                 preset: scan.store.deletedTagSnapshot(id), writer: writer, direction: restore ? nil : self) { log in
                    if owns() { scan.finishSetup(logNow: log) }
                }
            case .askPortion(let tag):
                if let amount = tag.volumeMl {
                    let half = HydrationStore.halfPortion(volumeMl: amount, caffeineMg: tag.caffeineMg)
                    DirectionHydrationPortion(title: words("How much did you drink?"), detail: description(tag),
                                              half: words("50 %"), full: words("100 %"), halfVolume: volume(half.volumeMl), fullVolume: volume(amount),
                                              choose: { if owns() { scan.choose(half: $0) } }, close: close)
                        .directionPresented()
                }
            case .duplicate(let tag, let lastID):
                let change = DirectionPromptAction(title: words("Change the last one to 50 %"), identifier: "hydration.change") {
                    if owns(), scan.canChangeLastToHalf { scan.changeLastToHalf() }
                }
                DirectionHydrationDuplicate(title: words("Already logged just now"),
                                            detail: description(tag, amount: scan.store.loggedVolume(lastID)),
                                            again: .init(title: words("Log again"), identifier: "hydration.again") { if owns() { scan.logAgain() } },
                                            change: scan.canChangeLastToHalf ? change : nil,
                                            delete: .init(title: words("Delete the last one"), identifier: "hydration.delete") {
                                                if owns() { scan.deleteLast() }
                                            }, close: close)
                    .directionPresented()
            }
        }
    }

    private func description(_ tag: HydrationTag, amount: Int? = nil) -> String {
        [tag.name, drink(tag.drinkType), amount.map(volume)].compactMap { $0 }.joined(separator: " · ")
    }
}
