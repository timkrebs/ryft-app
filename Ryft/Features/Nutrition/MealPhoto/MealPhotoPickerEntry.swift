import Observation
import SwiftUI

struct MealPhotoEntryRow: View {
    let online: Bool
    let action: () -> Void

    var body: some View {
        GroupedRow.action(Text("Log from a photo"), detail: Text("Suggested by AI. You check it before saving."),
                          icon: "camera", hint: online ? nil : Text("Needs an internet connection."),
                          identifier: "nutrition.photoEntry", action: action)
    }
}

/// Presentation state shared by the picker's entry row, message slot and modifier.
@MainActor
@Observable
final class MealPhotoPickerPresentation {
    struct Context {
        let diary: NutritionDiaryModel
        let mealType: NutritionMealType?
        let mealTypeDisabled: Bool
        let locale: NutritionCatalogLocale
        let saved: () -> Void
    }

    var source = false
    var plus = false
    var consent = false
    var cover = false
    var notice: MealPhotoFlowModel.Message?
    var sourceNotice: LocalizedStringResource?

    private(set) var flow: MealPhotoFlowModel?
    private(set) var consentModel: MealPhotoConsentModel?
    private(set) var portions = MealPhotoCandidatePortions()
    private var binding: AccountBinding?
    private var consentOutcome: MealPhotoConsentModel.Outcome?
    private var destinationAfterCover: Destination?
    private var photoTask: Task<Void, Never>?
    private var saved = false
    private(set) var entryHidden = false
    private var flowID: UUID?

    enum Destination: Equatable {
        case route(MealPhotoFlowModel.Route), decline, close
    }

    var destination: Destination? {
        guard let flow else { return nil }
        switch flow.state {
        case .route(let route): return .route(route)
        case .message(let message) where message.kind == .declined: return .decline
        case .idle: return .close
        default: return nil
        }
    }

    func availability(env: AppEnvironment, user: User?, introduction: PlusIntroduction?) -> MealPhotoAvailability {
        guard !entryHidden, !env.isDemo, env.auth.accountID != nil else { return .hidden }
        let flags = env.flags
        return MealPhotoAvailability.resolve(recognitionOn: flags.isOn(.nutritionRecognition),
                                             recognitionNewest: flags.newest(.nutritionRecognition),
                                             nutritionAccess: flags.nutritionAccess, plusConfig: flags.newestPlus,
                                             user: user, plusEnabled: flags.newest(.plusEnabled),
                                             canPresentPlusIntroduction: introduction?.canPresent == true,
                                             now: env.clock.now(), calendar: Calendar(identifier: .gregorian))
    }

    func begin(_ availability: MealPhotoAvailability, context: Context, env: AppEnvironment,
               currentUser: @escaping @MainActor @Sendable () -> User?) {
        clearNotice()
        Task { await env.mealPhotoPendingDeletion.retry() }
        switch availability {
        case .hidden: return
        case .plusIntroduction:
            plus = true
            return
        case .declined:
            notice = .init(kind: .declined, requestID: nil, actions: [.searchInstead])
            return
        case .ready, .askConsent: break
        }
        guard let session = MealPhotoSession(env: env), let transport = env.mealPhotoTransport else { return }
        let needsConsent = destination == .route(.aiConsent)
        flow?.cancel()
        binding = AccountBinding(env)
        let id = UUID()
        flowID = id
        let upload = MealPhotoUpload(transport: transport, clock: env.clock)
        flow = MealPhotoFlowModel(session: session, connectivity: env.connectivityMonitor, consumedAt: context.diary.date,
                                  timezone: context.diary.timezone, mealType: (context.mealType ?? .other).rawValue,
                                  catalogLocale: context.locale, pendingDeletion: env.mealPhotoPendingDeletion, analytics: env.analytics,
                                  canSend: { MealPhotoAvailability.allowsCapture(env: env, user: currentUser()) },
                                  upload: { [weak self] body, canSend in
            let outcome = await upload.run(body: body, canSend: canSend)
            if self?.flowID == id, !Task.isCancelled, case .draft(let draft) = outcome {
                self?.portions = MealPhotoCandidatePortions(draft)
            }
            return outcome
        }, onDiscardStarted: { [weak self] in
            guard self?.flowID == id else { return }
            self?.portions = MealPhotoCandidatePortions()
        }, onSaved: { [weak self, diary = context.diary] _ in
            diary.catalogUsageChanged()
            Task { await diary.reload() }
            guard self?.flowID == id else { return }
            self?.saved = true
            self?.cover = false
        })
        if needsConsent { showConsent(env: env) }
        else if case .askConsent = availability { showConsent(env: env) }
        else { openSourcePicker() }
    }

    private func openSourcePicker() {
        guard !source else { return }
        flow?.sourcePickerOpened()
        source = true
    }

    func clearNotice() {
        notice = nil
        sourceNotice = nil
    }

    func authorizeSource(env: AppEnvironment) async -> UUID? {
        guard let flow else { return nil }
        let source = await flow.authorizeSource()
        guard binding?.isCurrent(in: env) == true, self.flow === flow else { return nil }
        if source == nil {
            if case .message(let message) = flow.state { notice = message }
            if case .route(.aiConsent) = flow.state { showConsent(env: env) }
            if !consent { flow.trackAbandonment() }
        }
        return source
    }

    func receive(_ photo: MealPhotoSourceImage, source: UUID, env: AppEnvironment) {
        guard let flow, binding?.isCurrent(in: env) == true else { return }
        cover = true
        photoTask = Task {
            switch photo {
            case .camera(let capture): await flow.photoTaken(capture.image, orientation: capture.orientation, source: source)
            case .library(let bytes): await flow.photoChosen(bytes, source: source)
            }
            // A gate can close before preparation starts, leaving the model idle throughout.
            guard self.flow === flow else { return }
            flowMoved(to: destination)
        }
    }

    func flowMoved(to destination: Destination?) {
        guard cover, let destination else { return }
        destinationAfterCover = destination
        cover = false
    }

    func close(search: Bool = false) {
        destinationAfterCover = nil
        cover = false
        photoTask?.cancel()
        flow?.cancel()
        if search { notice = nil }
    }

    func coverDismissed(env: AppEnvironment, context: Context) {
        photoTask?.cancel()
        photoTask = nil
        portions = MealPhotoCandidatePortions()
        let destination = destinationAfterCover
        destinationAfterCover = nil
        let completed = saved
        saved = false

        defer {
            if completed, binding?.isCurrent(in: env) == true { context.saved() }
        }
        guard binding?.isCurrent(in: env) == true else {
            reset()
            return
        }
        switch destination {
        case .route(.sourceChoice), .route(.sourceChoiceAfterConsentChange):
            if case .route(let route) = flow?.state { sourceNotice = route.message }
            openSourcePicker()
        case .route(.aiConsent):
            if env.flags.newest(.nutritionRecognition), env.flags.nutritionAccess != .unavailable { showConsent(env: env) }
            if !consent { flow?.trackAbandonment() }
        case .route(.plus):
            flow?.trackAbandonment()
            plus = true
        case .route(.featureOff):
            flow?.trackAbandonment()
            hideEntry()
        case .decline:
            if case .message(let message) = flow?.state { notice = message }
            fallthrough
        case .route(.healthConsent), .close, nil:
            flow?.cancel()
            flow = nil
            flowID = nil
        }
    }

    func finishConsent(_ outcome: MealPhotoConsentModel.Outcome) {
        consentOutcome = outcome
        consent = false
    }

    func consentDismissed(env: AppEnvironment, repository: Repository?) {
        consentModel = nil
        defer { consentOutcome = nil }
        guard binding?.isCurrent(in: env) == true else { return }
        guard let consentOutcome else {
            flow?.trackAbandonment()
            return
        }
        flow?.consentFinished(consentOutcome)
        switch consentOutcome {
        case .choice(.granted): openSourcePicker()
        case .choice(.declined), .noUsableGrant, .notAvailableYet:
            flow?.trackAbandonment()
            if case .message(let message) = flow?.state { notice = message }
        case .featureOff:
            flow?.trackAbandonment()
            hideEntry()
        }
        if let repository {
            let since = env.clock.now()
            Task { _ = try? await repository.readUserBack(since: since) }
        }
    }

    func reset() {
        photoTask?.cancel()
        photoTask = nil
        flow?.dismissLocally()
        flow = nil
        flowID = nil
        binding = nil
        source = false
        plus = false
        consent = false
        cover = false
        saved = false
        consentModel = nil
        consentOutcome = nil
        destinationAfterCover = nil
        portions = MealPhotoCandidatePortions()
        entryHidden = false
        clearNotice()
    }

    private func showConsent(env: AppEnvironment) {
        consentModel = MealPhotoConsentModel(env: env, privacyPolicyVersion: env.consent.latestPolicyVersion)
        consent = consentModel != nil
    }

    private func hideEntry() {
        entryHidden = true
    }
}

struct MealPhotoPickerEntry: View {
    let presentation: MealPhotoPickerPresentation
    let context: MealPhotoPickerPresentation.Context
    let beforePresent: () -> Void

    @Environment(\.appEnvironment) private var env
    @Environment(AppState.self) private var state: AppState?
    @Environment(ScreenModels.self) private var screens: ScreenModels?

    var body: some View {
        let availability = presentation.availability(env: env, user: state?.user, introduction: screens?.plusIntroduction)
        if availability != .hidden {
            MealPhotoEntryRow(online: context.diary.online) {
                guard context.diary.hasCurrentAccount else { return }
                beforePresent()
                presentation.begin(availability, context: context, env: env, currentUser: { [state] in state?.user })
            }
        }
    }
}

struct MealPhotoPickerNotice: View {
    let presentation: MealPhotoPickerPresentation
    let search: () -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        if let notice = presentation.notice {
            MealPhotoMessageView(presentation: MealPhotoMessagePresentation(notice), identifier: "nutrition.photoDeclined") { _ in
                presentation.clearNotice()
                search()
            }
        } else if let notice = presentation.sourceNotice {
            InlineMessage(message: notice.localized(in: locale), systemImage: "camera")
        }
    }
}

struct MealPhotoPickerPresenter: ViewModifier {
    @Bindable var presentation: MealPhotoPickerPresentation
    let context: MealPhotoPickerPresentation.Context
    let api: APIClient
    let onSearch: () -> Void
    let onCameraFailure: (String) -> Void

    @Environment(\.appEnvironment) private var env
    @Environment(AppState.self) private var state: AppState?
    @Environment(ScreenModels.self) private var screens: ScreenModels?
    @State private var resumesSearch = false

    func body(content: Content) -> some View {
        if screens != nil {
            presentations(content).plusIntroduction(isPresented: $presentation.plus)
        } else {
            presentations(content)
        }
    }

    private func presentations(_ content: Content) -> some View {
        content
            .modifier(MealPhotoSourcePresenter(isPresented: $presentation.source,
                                               authorize: { await presentation.authorizeSource(env: env) },
                                               selected: { presentation.receive($0, source: $1, env: env) },
                                               cameraRefused: { onCameraFailure(MealPhotoSourcePresenter.cameraFailure) },
                                               abandoned: { presentation.flow?.trackAbandonment() },
                                               libraryFinished: { presentation.flow?.libraryPickerFinished(hasSelection: $0) }))
            .fullScreenCover(isPresented: $presentation.cover, onDismiss: coverDismissed) {
                if let flow = presentation.flow {
                    NutritionPhotoFlowView(flow: flow, portions: presentation.portions,
                                           search: NutritionPhotoSearchSource(diary: context.diary, api: api),
                                           showsMealType: context.mealType != nil,
                                           allowsMealTypeChanges: !context.mealTypeDisabled,
                                           close: { presentation.close() }, searchInstead: {
                        resumesSearch = true
                        presentation.close(search: true)
                    }, newPhoto: { presentation.receive($0, source: $1, env: env) })
                    .presentedRoot()
                }
            }
            .sheet(isPresented: $presentation.consent, onDismiss: {
                presentation.consentDismissed(env: env, repository: state?.repository)
            }) {
                if let model = presentation.consentModel {
                    MealPhotoConsentView(model: model, policy: screens?.profile.policyPage ?? .privacy,
                                         onFinished: presentation.finishConsent)
                        .presentedRoot()
                }
            }
            .onChange(of: presentation.destination) { _, destination in presentation.flowMoved(to: destination) }
            .onChange(of: AccountBinding(env)) { presentation.reset() }
            .onChange(of: env.mealPhotoEnabled) { _, enabled in if !enabled { presentation.reset() } }
            .onChange(of: presentation.entryHidden) { _, hidden in
                if hidden, let flags = screens?.featureFlags { Task { await flags.refresh(force: true) } }
            }
    }

    private func coverDismissed() {
        presentation.coverDismissed(env: env, context: context)
        if resumesSearch {
            resumesSearch = false
            onSearch()
        }
    }
}
