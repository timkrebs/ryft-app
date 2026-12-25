import SwiftUI

struct DirectionLiveGate: View {
    @Environment(\.appEnvironment) private var env
    @Environment(ScreenModels.self) private var screens
    @Environment(TrainCoordinator.self) private var train: TrainCoordinator?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale
    let gate: AppRootGate
    var returnToAccount: () -> Void = {}

    var body: some View {
        let account = AccountBinding(env)
        if env.auth.isSignedIn, !env.auth.isLeaving, gate.sheetOwner?.isCurrent(in: env) ?? true {
            content(account).id(account)
        }
    }

    @ViewBuilder private func content(_ account: AccountBinding) -> some View {
        let isCurrent = { account.isCurrent(in: env) && !env.auth.isLeaving }
        switch gate {
        case .flow(let model):
            if model.ownsCurrentAccount, let step = model.flowStep {
                ZStack {
                    flow(step, model: model, account: account)
                        .id(step)
                        .transition(.directionOnboarding(back: model.firstRunReturnPath.count > 1, reduceMotion: reduceMotion))
                }
                .animation(reduceMotion ? nil : DirectionMotion.quick, value: model.flowStep)
            }
        case .step(let step, let model, _):
            if model.ownsCurrentAccount {
                flow(step, model: model, account: account, sheet: true)
            }
        case .directionMilestone(let milestone, let model):
            DirectionLiveMilestone(milestone: milestone, model: model, isCurrent: isCurrent)
        case .analytics(_, let back, let sheetOwner, let answer):
            DirectionLiveAnalytics(header: .init(route: .consent, back: guarded(back, isCurrent), sheet: sheetOwner != nil, progressStep: 4),
                                   isCurrent: isCurrent) {
                if isCurrent() { answer($0) }
            }
        case .crashReports(_, let back, let answer):
            DirectionCrashReportsGate(header: .init(route: .consent, back: guarded(back, isCurrent), progressStep: 4), choices: DirectionGateCopy.crashChoices {
                if isCurrent() { answer($0 ? .optedIn : .optedOut) }
            }, privacyNote: DirectionGateCopy.privacyNote)
        case .health(_, let back, let answer):
            DirectionLiveHealth(env: env, back: guarded(back, isCurrent), isCurrent: isCurrent, answer: answer)
        case .notifications(let push, _, let back):
            let model = screens.onboarding
            let current = {
                isCurrent() && model.directionMilestone == nil && model.firstRunScreen == .notifications
            }
            if !model.explainedDirectionRoute, model.isFirstRun, let train,
               DirectionRecordingAccess(env: env, train: train, onboarding: model) != nil {
                DirectionActivityLocationPage(back: guarded(back, current), step: 5) {
                    if current() { model.continueToDirectionNotifications(owner: account) }
                }
            } else {
                DirectionLiveNotifications(push: push, back: guarded(back, isCurrent), isCurrent: current,
                                           preferences: screens.profileNotifications)
            }
        case .trackerSetup:
            // Only the flag-off coordinator routes here.
            EmptyView()
        case .accountHint(let hint, let model, _, _):
            // A sheet can close after its account changes. Read the current hint before displaying its details.
            if model.ownsCurrentAccount, model.accountHint == hint {
                DirectionAccountHintGate(title: Text("This is a new RYFT account"),
                                         lead: Text("This iPhone synced another RYFT account until \(Fmt.date(hint.otherLastSync)). To return to it, use its Apple or Google sign-in. Support can help if you can no longer access it."),
                                         useOtherTitle: Text("Use the other account"), keepTitle: Text("Continue with this one"),
                                         support: Text("Data in both accounts? Support can merge them: ryftlab.de/support"),
                                         busy: model.checkingSwitch == .hint,
                                         useOther: { Task { if isCurrent() { await model.useOtherAccount() } } },
                                         keep: { if isCurrent() { model.keepThisAccount() } })
                    .modifier(DirectionAccountSwitchWarning(model: model, origin: .hint, isCurrent: isCurrent))
            }
        }
    }

    private func guarded(_ action: (() -> Void)?, _ isCurrent: @escaping () -> Bool) -> (() -> Void)? {
        action.map { run in { if isCurrent() { run() } } }
    }

    @ViewBuilder private func flow(_ step: OnboardingCoordinator.Step, model: OnboardingCoordinator,
                                   account: AccountBinding, sheet: Bool = false) -> some View {
        let isCurrent = { account.isCurrent(in: env) && !env.auth.isLeaving }
        let header = { (route: DirectionOnboardingRoute) -> DirectionGateHeader in
            let back = sheet ? nil : guarded(model.firstRunBackAction(from: FirstRunStep(step)), isCurrent)
            return DirectionGateHeader(route: route, back: back, busy: model.isWorking, sheet: sheet, dismissible: model.canDefer(step))
        }
        switch step {
        case .consent:
            let consentHeader = DirectionGateHeader(route: .consent, back: sheet ? nil : {
                Task {
                    guard isCurrent() else { return }
                    await model.backFromConsent(for: account, returnToAccount: returnToAccount)
                }
            }, busy: model.isWorking || model.checkingSwitch == .consent, sheet: sheet, dismissible: model.canDefer(step))
            DirectionLiveConsent(model: model, header: consentHeader, isCurrent: isCurrent,
                                 answerAnalytics: { model.answerAnalytics($0, for: account, replacingAnswer: true) },
                                 answerCrashReports: { model.answerCrashReports($0, for: account) })
                .modifier(DirectionAccountSwitchWarning(model: model, origin: .consent, isCurrent: isCurrent,
                                                        returnToAccount: returnToAccount))
        case .aboutYou:
            DirectionLiveAboutYou(model: model, header: header(.aboutYou), isCurrent: isCurrent)
        case .wear:
            DirectionLiveWear(model: model, header: header(.wear), isCurrent: isCurrent)
        default:
            // The shared coordinator still handles an invite refusal from the server.
            inactiveAccess(model: model, isCurrent: isCurrent)
        }
    }

    private func inactiveAccess(model: OnboardingCoordinator, isCurrent: @escaping () -> Bool) -> some View {
        ScrollView {
            VStack(spacing: DirectionSpacing.cardPadding) {
                DirectionGateError(message: DirectionUnwiredNotice.localized("access_not_active_yet", locale: locale))
                DirectionGateButton(title: Text("Use another account"), style: .secondary, busy: model.checkingSwitch == .invite) {
                    Task { if isCurrent() { await model.requestAccountSwitch(.invite) } }
                }
                .disabled(model.isWorking)
                .accessibilityIdentifier(AccountSwitchID.inviteUseAnother)
            }
            .frame(maxWidth: 480)
            .padding(DirectionSpacing.controlPadding)
            .frame(maxWidth: .infinity)
        }
        .foregroundStyle(DirectionColor.carbon)
        .background { DirectionPageBackground() }
        .presentationBackground(DirectionColor.cloud)
        .modifier(DirectionAccountSwitchWarning(model: model, origin: .invite, isCurrent: isCurrent))
    }
}

extension DirectionGateHeader {
    init(route: DirectionOnboardingRoute, back: (() -> Void)? = nil, busy: Bool = false,
         sheet: Bool = false, dismissible: Bool = true, progressStep: Int? = nil) {
        self.init(step: sheet ? nil : progressStep ?? route.progress,
                  back: back, backDisabled: busy, isSheet: sheet, dismissible: dismissible, reference: route)
    }
}

struct DirectionLiveConsent: View {
    @State private var legal: LegalPage?
    let model: OnboardingCoordinator
    let header: DirectionGateHeader
    let isCurrent: () -> Bool
    let answerAnalytics: (Bool) -> Void
    let answerCrashReports: (CrashReporting.OptIn) -> Void

    var body: some View {
        DirectionConsentGate(header: header, title: model.bodySettings.needsBodyDetailsConsent ? Text("Consent for sex and weight") : nil,
                             lead: model.bodySettings.needsBodyDetailsConsent ? Text("Review the current privacy policy before sharing these details.")
                                 : nil, earlierConsent: earlier,
                             policy: model.earlierConsent == nil ? Text("read_the_privacy_policy", tableName: "Direction") : Text("What changed"),
                             version: model.policyVersion,
                             error: model.directionGateError, policyFailure: policyFailure, retry: retry,
                             reconsentCrashChoice: reconsentCrashChoice,
                             busy: model.isWorking, loadPolicy: loadPolicy, openPolicy: { if isCurrent() { legal = model.policyPage } },
                             agree: { shown, share in Task { await agree(shown: shown, share: share) } })
            .safariSheet($legal)
    }

    private var earlier: Text? {
        model.earlierConsent.map { earlier in
            Text("The privacy policy changed since you agreed on \(Fmt.date(earlier.grantedAt)). Read what changed, then agree again.")
        }
    }

    // First run already asks on its own step. Returning accounts re-consenting over the tabs have no such step (ADR 0028).
    private var asksCrashReportsOnReconsent: Bool {
        header.isSheet && model.showsCrashReportsOnReconsent
    }

    private var reconsentCrashChoice: DirectionCrashReportsChoices? {
        guard asksCrashReportsOnReconsent else { return nil }
        return DirectionGateCopy.crashChoices(disabled: model.isWorking) { share in
            if isCurrent(), asksCrashReportsOnReconsent { answerCrashReports(share ? .optedIn : .optedOut) }
        }
    }

    private var policyFailure: Text? {
        guard model.policyVersion == nil, model.policyRead == .failed else { return nil }
        return Text("consent_policy_load_failed", tableName: "Direction")
    }

    private var retry: DirectionGateLink? {
        guard model.policyVersion == nil, model.policyRead == .failed else { return nil }
        return DirectionGateLink(title: Text("Try again")) { Task { await loadPolicy() } }
    }

    private func loadPolicy() async {
        if isCurrent() { await model.loadPolicyIfMissing() }
    }

    private func agree(shown: String, share: Bool) async {
        guard isCurrent(),
              model.canAgree(healthConsent: true, showsCrashReportsPrompt: asksCrashReportsOnReconsent) else { return }
        await model.agree(shown: shown, directionFullScreen: !header.isSheet, onRecorded: {
            if isCurrent() { answerAnalytics(share) }
        })
    }
}

extension OnboardingCoordinator {
    var directionGateError: DirectionGateError {
        DirectionGateError(message: errorMessage, details: errorDetails, detailsTitle: DirectionGateCopy.detailsTitle)
    }
}

private struct DirectionAccountSwitchWarning: ViewModifier {
    let model: OnboardingCoordinator
    let origin: OnboardingCoordinator.AccountSwitch
    let isCurrent: () -> Bool
    var returnToAccount: (@MainActor () -> Void)?
    @State private var addingMethod = false

    func body(content: Content) -> some View {
        content.alert(Text("Add Apple or Google sign-in first?"), isPresented: Binding(
            get: { isCurrent() && model.switchWarning == origin },
            set: { if !$0, isCurrent(), model.switchWarning == origin { model.switchWarning = nil } }
        )) {
            Button("Add Apple or Google") { if isCurrent() { addingMethod = true } }
                .accessibilityIdentifier(AccountSwitchID.addMethod)
            Button("Use another account anyway", role: .destructive) {
                Task { if isCurrent() { await model.confirmAccountSwitch(origin, returnToAccount: returnToAccount) } }
            }
            .accessibilityIdentifier(AccountSwitchID.anyway)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Add Apple or Google before switching so you can return to this account.")
        }
        .sheet(isPresented: $addingMethod) {
            NavigationStack { SignInMethodsView(isSheet: true, directionEntry: true) }
                .presentedRoot()
        }
    }
}
