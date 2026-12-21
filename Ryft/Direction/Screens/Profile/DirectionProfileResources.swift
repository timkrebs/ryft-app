import SwiftUI

enum DirectionProfilePresentation: String, Identifiable {
    case age, problem, feature, syncDetails, terms, privacyPolicy, licences

    var id: String { rawValue }
}

struct DirectionProfileResources {
    let version: String
    let build: String
    let policyVersion: String?
    let syncDate: Date?
    let syncIsToday: Bool
    let requestID: String?
    let copyRequestID: (() -> Void)?
    let deviceID: String
    let accountLoaded: Bool
    let accountLoading: Bool
    let appleHealthConnected: Bool
    let appleHealthStatus: String?
    let nutritionEnabled: Bool
    let rate: () -> Void
    let contactSupport: () -> Void
    let copySyncLog: () -> Void
    let syncLogConfirmation: String?
    var intro: ((DirectionIntroPage, @escaping (DirectionIntroPage?) -> Void) -> AnyView)?
    let destination: (DirectionProfilePresentation) -> AnyView
    let saveWorkouts: Binding<Bool>
    let workoutToggleDisabled: Bool
    let workoutWriteHint: String?
    let refreshHealthStatus: () async -> Void
    let canRescore: Bool
    let rescore: () async -> Void
    let rescoreStatus: String?
    let rescoreFailed: Bool
    let rescoreErrorDetails: String?
    let refreshCatalogues: (() -> Void)?

    init(version: String, build: String, policyVersion: String?, syncDate: Date?, syncIsToday: Bool, requestID: String?,
         copyRequestID: (() -> Void)?, deviceID: String, accountLoaded: Bool, accountLoading: Bool,
         appleHealthConnected: Bool, appleHealthStatus: String?, nutritionEnabled: Bool,
         rate: @escaping () -> Void, contactSupport: @escaping () -> Void, copySyncLog: @escaping () -> Void, syncLogConfirmation: String?,
         destination: @escaping (DirectionProfilePresentation) -> AnyView, saveWorkouts: Binding<Bool>, workoutToggleDisabled: Bool,
         workoutWriteHint: String?, refreshHealthStatus: @escaping () async -> Void, canRescore: Bool,
         rescore: @escaping () async -> Void, rescoreStatus: String?,
         rescoreFailed: Bool, rescoreErrorDetails: String?, refreshCatalogues: (() -> Void)?) {
        self.version = version
        self.build = build
        self.policyVersion = policyVersion
        self.syncDate = syncDate
        self.syncIsToday = syncIsToday
        self.requestID = requestID
        self.copyRequestID = copyRequestID
        self.deviceID = deviceID
        self.accountLoaded = accountLoaded
        self.accountLoading = accountLoading
        self.appleHealthConnected = appleHealthConnected
        self.appleHealthStatus = appleHealthStatus
        self.nutritionEnabled = nutritionEnabled
        self.rate = rate
        self.contactSupport = contactSupport
        self.copySyncLog = copySyncLog
        self.syncLogConfirmation = syncLogConfirmation
        self.destination = destination
        self.saveWorkouts = saveWorkouts
        self.workoutToggleDisabled = workoutToggleDisabled
        self.workoutWriteHint = workoutWriteHint
        self.refreshHealthStatus = refreshHealthStatus
        self.canRescore = canRescore
        self.rescore = rescore
        self.rescoreStatus = rescoreStatus
        self.rescoreFailed = rescoreFailed
        self.rescoreErrorDetails = rescoreErrorDetails
        self.refreshCatalogues = refreshCatalogues
    }

    var releaseNotes: DirectionReleaseNotes? { DirectionReleaseNotes.notes(for: version) }
}
