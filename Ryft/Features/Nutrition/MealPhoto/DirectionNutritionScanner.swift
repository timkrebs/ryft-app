import SwiftUI

private enum ScanExit {
    case barcode(String), manual, saved, search, cancel
}

struct DirectionNutritionScanner: ViewModifier {
    @Binding var isPresented: Bool
    let context: MealPhotoPickerPresentation.Context
    let api: APIClient
    let startsWithBarcode: Bool
    let onBarcode: (String) -> Void
    let manual: () -> Void
    let search: () -> Void
    let cancel: () -> Void

    @Environment(\.appEnvironment) private var env
    @State private var pending: (AccountBinding, ScanExit)?

    func body(content: Content) -> some View {
        content.fullScreenCover(isPresented: $isPresented, onDismiss: dismissed) {
            DirectionScanHost(context: context, api: api, startsWithBarcode: startsWithBarcode,
                              owner: AccountBinding(env)) { owner, result in
                guard isPresented, pending == nil else { return }
                pending = (owner, result)
                isPresented = false
            }
            .interactiveDismissDisabled()
            .directionPresented()
            .presentedRoot()
        }
    }

    private func dismissed() {
        defer { pending = nil }
        guard let (owner, result) = pending, owner.isCurrent(in: env), context.diary.hasCurrentAccount,
              !env.auth.isLeaving, !env.auth.isDeletingAccount else { return }
        switch result {
        case .barcode(let code): onBarcode(code)
        case .manual: manual()
        case .search: search()
        case .saved: context.saved()
        case .cancel: cancel()
        }
    }
}

private struct DirectionScanHost: View {
    let context: MealPhotoPickerPresentation.Context
    let api: APIClient
    let startsWithBarcode: Bool
    // Capture the session once for this cover. The controls can render on the
    // first frame, before the permission request or any camera preparation.
    @State var owner: AccountBinding
    let done: (AccountBinding, ScanExit) -> Void
    @Environment(\.appEnvironment) private var env
    @Environment(AppState.self) private var state: AppState?
    @Environment(ScreenModels.self) private var screens: ScreenModels?
    @Environment(\.scenePhase) private var phase

    @State private var appeared = false
    @State private var closed = false
    @State private var barcode = true
    @State private var presentation = MealPhotoPickerPresentation()
    @State private var authorized: UUID?
    @State private var library = false
    @State private var item: NSItemProvider?
    @State private var loading = false
    @State private var exitAfterDiscard = false
    @State private var retakeAfterDiscard = false

    private var current: Bool {
        !closed && owner.isCurrent(in: env) && context.diary.hasCurrentAccount
            && !env.auth.isLeaving && !env.auth.isDeletingAccount
    }

    private var availability: MealPhotoAvailability {
        presentation.availability(env: env, user: state?.user, introduction: screens?.plusIntroduction)
    }

    private var photoAllowed: Bool {
        MealPhotoAvailability.allowsCapture(env: env, user: state?.user)
    }

    private var ready: Bool {
        appeared && current && !presentation.cover && !presentation.plus && !presentation.consent && !library && item == nil && !loading
            && (barcode || (authorized != nil && photoAllowed))
    }

    @ViewBuilder var body: some View {
        if screens != nil {
            content.plusIntroduction(isPresented: $presentation.plus)
        } else {
            content
        }
    }

    private var content: some View {
        // One lifecycle for the entire presentation. Switching to review must
        // not fire the scanner's disappearance handler and reset its flow.
        ZStack {
            if current, presentation.cover, let flow = presentation.flow {
                result(flow)
            } else if current {
                camera
            } else {
                DirectionColor.scoreSurface.ignoresSafeArea()
            }
        }
        .modifier(MealPhotoPrivacyCover())
        .onAppear {
            guard current else { finish(.cancel); return }
            guard !appeared else { return }
            appeared = true
            if !startsWithBarcode && (availability == .ready || availability == .askConsent) { choosePhoto() }
        }
        .onDisappear {
            if !closed { presentation.reset() }
        }
        .onChange(of: current) { _, value in
            if !value { finish(.cancel) }
        }
        .onChange(of: photoAllowed) { _, allowed in
            if !allowed, !barcode { chooseBarcode() }
        }
        .onChange(of: state?.user?.mealPhotoConsent) { old, updated in
            // The refresh that first reflects our own consent grant is not a revocation.
            guard old?.choice == .granted, old?.revision != updated?.revision || updated?.choice != .granted else { return }
            if authorized != nil || presentation.cover { chooseBarcode() }
        }
        .onChange(of: presentation.destination) { _, destination in presentation.flowMoved(to: destination) }
        .onChange(of: presentation.cover) { previous, active in
            guard previous, !active, current else { return }
            presentation.coverDismissed(env: env, context: .init(
                diary: context.diary, mealType: context.mealType, mealTypeDisabled: context.mealTypeDisabled,
                locale: context.locale, saved: { finish(.saved) }
            ))
            if current && !presentation.source && !presentation.consent {
                barcode = true
                if retakeAfterDiscard && availability == .ready { choosePhoto() }
            }
            retakeAfterDiscard = false
        }
        .onChange(of: presentation.entryHidden) { _, hidden in
            if hidden, let flags = screens?.featureFlags { Task { await flags.refresh(force: true) } }
        }
        .sheet(isPresented: $presentation.consent, onDismiss: {
            presentation.consentDismissed(env: env, repository: state?.repository)
            if !presentation.source { barcode = true }
        }) {
            if let model = presentation.consentModel {
                MealPhotoConsentView(model: model, policy: screens?.profile.policyPage ?? .privacy,
                                     onFinished: presentation.finishConsent)
                    .presentedRoot()
            }
        }
        .task(id: presentation.source) { [requested = presentation.source] in
            guard requested, current, presentation.source else { return }
            let source = await presentation.authorizeSource(env: env)
            guard current, !Task.isCancelled else { return }
            presentation.source = false
            authorized = source
            barcode = source == nil && !presentation.consent
        }
        .sheet(isPresented: $library, onDismiss: {
            presentation.flow?.libraryPickerFinished(hasSelection: item != nil)
            loading = item != nil
        }) {
            MealPhotoLibraryPicker { provider in
                guard current, library else { return }
                item = provider
                library = false
            }
            .ignoresSafeArea().presentedRoot()
        }
        .task(id: loading) { [requested = loading] in
            guard requested, loading, let item, let source = authorized else { return }
            let bytes = await item.loadImageData()
            guard current, !Task.isCancelled, source == authorized else { return }
            self.item = nil
            loading = false
            receive(.library(bytes ?? Data()))
        }
    }

    private var camera: some View {
        DirectionScanControls(barcode: barcode, offersPhoto: availability != .hidden,
                              active: ready, close: { finish(.cancel) }, selectPhoto: choosePhoto,
                              selectBarcode: chooseBarcode, manual: { finish(.manual) }, search: { finish(.search) },
                              pick: { if ready && !barcode { library = true } }, snap: { capture in
            receive(.camera(capture))
        }, lookup: { code in
            if barcode && ready && phase == .active { finish(.barcode(code)) }
        })
        .safeAreaInset(edge: .bottom) {
            if presentation.notice != nil || presentation.sourceNotice != nil {
                MealPhotoPickerNotice(presentation: presentation, search: { finish(.search) })
                    .padding(12).background(DirectionColor.cloud)
            }
        }
    }

    private func choosePhoto() {
        guard current, barcode, !presentation.cover, !presentation.source, !presentation.consent, !presentation.plus else { return }
        let status = availability
        if status == .ready || status == .askConsent {
            guard photoAllowed, env.mealPhotoTransport != nil else { return }
            barcode = false
        }
        presentation.begin(status, context: context, env: env, currentUser: { [state] in state?.user })
        if !presentation.source && !presentation.consent { barcode = true }
    }

    private func chooseBarcode() {
        guard current else { return }
        authorized = nil
        library = false
        loading = false
        item = nil
        if presentation.flow != nil || presentation.notice != nil {
            presentation.close()
            presentation.reset()
        }
        barcode = true
    }

    private func receive(_ image: MealPhotoSourceImage) {
        guard current, phase == .active, !barcode, photoAllowed, let authorized else { return }
        self.authorized = nil
        presentation.clearNotice()
        presentation.receive(image, source: authorized, env: env)
    }

    private func finish(_ exit: ScanExit) {
        guard !closed else { return }
        if current { presentation.close() }
        closed = true
        presentation.reset()
        authorized = nil
        library = false
        loading = false
        item = nil
        done(owner, exit)
    }

    private func result(_ flow: MealPhotoFlowModel) -> some View {
        NavigationStack {
            switch flow.state {
            case .idle, .route, .preparing, .analysing:
                DirectionScanAnalysis(photo: flow.photo) { finish(.cancel) }
            case .message(let message):
                outcome {
                    MealPhotoMessageView(presentation: MealPhotoMessagePresentation(message)) { action in
                        switch action {
                        case .tryAgain: await flow.tryAgain()
                        case .tryAnotherPhoto: flow.tryAnotherPhoto()
                        case .searchInstead: finish(.search)
                        }
                    }
                }
            case .review(let review):
                reviewPage(review, photo: flow.photo)
            }
        }
        .analyticsScreen(.mealPhoto)
    }

    @ViewBuilder private func reviewPage(_ review: MealPhotoReviewModel, photo: PreparedMealPhoto?) -> some View {
        switch review.state {
        case .closed(let reason, let requestID):
            outcome {
                Text(reason.message)
                if let requestID { Text(verbatim: requestID).directionText(.caption) }
                DirectionPrimaryButton("scan_search") { finish(.search) }
            }
        case .discardPending:
            outcome { Text("mealPhoto.discard.pending") }
        default:
            DirectionScanReview(model: review, photo: photo, portions: presentation.portions,
                                     search: NutritionPhotoSearchSource(diary: context.diary, api: api),
                                     allowsMealTypeChanges: !context.mealTypeDisabled, now: { env.clock.now() },
                                     directionExit: { exitAfterDiscard = $0 })
                .onChange(of: review.state) { _, value in
                    guard value == .discarded else { return }
                    if exitAfterDiscard { finish(.cancel) }
                    else {
                        retakeAfterDiscard = true
                        presentation.close()
                    }
                }
        }
    }

    private func outcome(@ViewBuilder _ body: () -> some View) -> some View {
        ScrollView {
            VStack(spacing: 16) {
                body()
                Button("Close") { finish(.cancel) }.frame(minHeight: 44)
            }.padding()
        }.background(DirectionColor.cloud)
    }
}
