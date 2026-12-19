import SwiftUI

extension DirectionLiveProfile {
    func resources(_ devices: DirectionLiveDevices, owner: AccountBinding, rate: @escaping () -> Void,
                   contact: @escaping (URL) -> Void, workoutExport: DirectionLiveWorkoutExport) -> DirectionProfileResources {
        let user = devices.user()
        let loaded = user != nil
        let date = devices.lastSyncAt
        let editor = model.bodySettings
        let diagnostics = model.syncDetails
        let requestID = loaded && !owner.demo ? diagnostics.requests.lazy.compactMap(\.requestID).first { !$0.isEmpty } : nil
        let copyRequestID: (() -> Void)? = requestID.map { id in
            {
                guard isCurrent(owner), env.reads.ownsRecord, state.user != nil else { return }
                LocalPasteboard.copy(id)
            }
        }
        let workoutWriteHint = workoutExport.needsAccess(in: env, owner: owner)
            ? String(localized: "Allow it in Health → Sharing → Apps → RYFT → Workouts.", locale: locale) : nil
        let refreshCatalogues: (() -> Void)?
        #if DEBUG
        refreshCatalogues = {
            Task {
                guard isCurrent(owner), env.reads.ownsRecord else { return }
                await env.catalogStore.refreshIfDue(force: true)
            }
        }
        #else
        refreshCatalogues = nil
        #endif
        return DirectionProfileResources(
            version: AppInfo.marketingVersion, build: AppInfo.build, policyVersion: screens.onboarding.policyVersion,
            syncDate: date, syncIsToday: date.map { planner.calendar.isDate($0, inSameDayAs: env.clock.now()) } ?? false,
            requestID: requestID, copyRequestID: copyRequestID,
            deviceID: model.deviceIDText, accountLoaded: loaded, accountLoading: devices.active && isLoadingAccount,
            appleHealthConnected: !owner.demo && model.devices.healthStatus == .asked
                && user?.sources.contains { $0.origin == .healthkit && !$0.kinds.isEmpty } == true,
            appleHealthStatus: devices.active && !owner.demo ? model.devices.healthStatusText : nil,
            nutritionEnabled: env.flags.remoteValue(.nutritionEnabled) == true && env.flags.newest(.nutritionEnabled),
            rate: { if isCurrent(owner) { rate() } }, contactSupport: {
                guard isCurrent(owner) else { return }
                let address = String(localized: "profile_support_email", table: "Direction", locale: locale)
                if let url = URL(string: "mailto:" + address) { contact(url) }
            }, copySyncLog: {
                Task {
                    guard isCurrent(owner), env.reads.ownsRecord, state.user != nil else { return }
                    await diagnostics.copyAndConfirm()
                }
            }, syncLogConfirmation: loaded && diagnostics.copied ? String(localized: "Copied", locale: locale) : nil, destination: { destination in
                AnyView(resourceDestination(destination, owner: owner).presentedRoot())
            }, saveWorkouts: workoutExport.binding(in: env, owner: owner),
            workoutToggleDisabled: workoutExport.requestingAccess || !DirectionLiveWorkoutExport.canEdit(in: env, owner: owner),
            workoutWriteHint: workoutWriteHint,
            refreshHealthStatus: {
                if isCurrent(owner) { await model.devices.refreshHealthStatus() }
            }, canRescore: loaded && editor.canSave && !editor.isBusy, rescore: {
                guard isCurrent(owner), env.reads.ownsRecord, state.user != nil, editor.canSave else { return }
                if owner.demo {
                    await editor.rescore()
                } else {
                    try? await env.auth.withBoundAccount(owner) { await editor.rescore() }
                }
            }, rescoreStatus: loaded ? editor.rescoreStatus : nil, rescoreFailed: loaded && editor.rescoreFailed,
            rescoreErrorDetails: loaded ? editor.rescoreDetails : nil, refreshCatalogues: refreshCatalogues)
    }

    @ViewBuilder private func resourceDestination(_ destination: DirectionProfilePresentation, owner: AccountBinding) -> some View {
        if isCurrent(owner), env.reads.ownsRecord {
            switch destination {
            case .problem, .feature:
                DirectionLiveReport(model: model.report, owner: owner, initialCategory: destination == .feature ? .idea : .bug)
            case .syncDetails:
                SyncDetailsView(model: model.syncDetails, owner: owner)
            case .terms:
                SafariView(url: LegalPage.terms.url).ignoresSafeArea()
            case .privacyPolicy:
                SafariView(url: model.policyPage.url).ignoresSafeArea()
            case .licences:
                LicensesView()
            case .recovery, .sleep, .strain:
                let opening = ScoreGuideSection(rawValue: destination.rawValue)
                let day = screens.today.content(recovery: screens.recoveryCheckin)
                RecoveryScoreGuide(content: day.scoreGuide, opening: opening)
            case .age:
                // Health → RYFT Age's explanation, with this account's numbers when it has a reading.
                AgeMethodSheet(presentation: screens.insights.age.presentation)
            }
        }
    }
}
