import Foundation
import Testing
@testable import Ryft

/// G2's inventory for the live, flag-on root. Debug fixture routes are marked where the live shell cannot open them.
@MainActor
struct DirectionOldLookSweepTests {
    private enum Kind: String {
        case tab, push, sheet, cover, deepLink, quickAction, notificationTap, gate, system
    }

    /// `system`: UI that iOS owns (permission prompts, sign-in sessions, Safari, pickers, StoreKit). It can't take the
    /// Direction look, so it is listed apart from the gate's old-look table.
    private enum Look {
        case direction, old, system
    }

    private enum MissingScreen: Int {
        case start = 1, empty, addExercise, customExercise, more, reorder, notes, rest, keypad, allSetsDone, notSynced
        case strengthDetail, activityDetail, trainHistory, syncBanner, noNight, noData

        var tier: String {
            switch self {
            case .start, .empty, .addExercise, .more, .keypad, .allSetsDone, .syncBanner, .noNight: "1"
            default: "2"
            }
        }
    }

    private struct Frame {
        let name: String
        let id: String

        init(_ name: String, _ id: String) {
            self.name = name
            self.id = id
        }
    }

    private struct Route {
        let kind: Kind
        let name: String
        let view: String
        let look: Look
        var missing: MissingScreen?
        var frame: Frame?
        var debug = false
        var note: String?
        /// The preview builder sometimes stands in for a live adapter or an unwired destination.
        var fixture: String?

        /// Inside an old-look container that has no frame (the training import): the container is the gate's line, and its
        /// sheets aren't held to the counterpart rule, because the Direction workout sheets don't do their job.
        var container: String?

        /// Tier 1 is the brief's list (N1, N2, N3, N5, N9, N10, N15, N16); any other drawn screen is tier 2 or 3, and a
        /// screen without a frame keeps its look (decision D3).
        var tier: String { debug ? "debug" : missing?.tier ?? (frame == nil ? "frame missing" : "2/3") }
        var markdown: String {
            let number = missing.map { "N\($0.rawValue) / " } ?? ""
            let frameLabel = frame.map { "frame: \"\($0.name)\" \($0.id)" } ?? "frame: none"
            return "| \(kind.rawValue) | \(name) | \(view) | \(number)\(frameLabel) | \(tier) |"
        }

        static func direction(_ kind: Kind, _ name: String, _ view: String, _ missing: MissingScreen? = nil,
                              debug: Bool = false, note: String? = nil, fixture: String? = nil) -> Self {
            Self(kind: kind, name: name, view: view, look: .direction, missing: missing, debug: debug, note: note, fixture: fixture)
        }

        static func old(_ kind: Kind, _ name: String, _ view: String, _ frame: Frame? = nil, debug: Bool = false, missing: MissingScreen? = nil,
                        note: String? = nil, container: String? = nil) -> Self {
            Self(kind: kind, name: name, view: view, look: .old, missing: missing, frame: frame, debug: debug, note: note, container: container)
        }

        static func system(_ kind: Kind, _ name: String, _ view: String, note: String? = nil) -> Self {
            Self(kind: kind, name: name, view: view, look: .system, note: note)
        }
    }

    private static let tabs: [Route] = [
        .direction(.tab, "DirectionTab.today", "DirectionToday", note: "DirectionNoDeviceToday or DirectionUnwiredTab without readings"),
        .direction(.tab, "DirectionTab.train", "DirectionTrain", note: "DirectionEmptyTrain, skeleton or error until the live read resolves"),
        .direction(.cover, "DirectionTrain activity card: Effort", "DirectionEffort", .activityDetail,
                   note: "A row's own effort in a list without the live activity section"),
        .direction(.cover, "DirectionTrain activity row: Workout", "DirectionLiveWorkoutDetail", .activityDetail),
        .direction(.cover, "DirectionTrain activity row: Activity", "DirectionLiveActivityDetail", .activityDetail),
        .direction(.cover, "DirectionTrain activity row: Session", "DirectionLiveSessionDetail", .strengthDetail),
        .direction(.push, "Session exercise", "DirectionLiveExerciseHistory"),
        .direction(.tab, "DirectionTab.fuel", "DirectionUnwiredTab", note: "Coming soon; selection still obeys AppTab.visible"),
        .direction(.tab, "DirectionTab.health", "DirectionHealth", note: "DirectionNoDeviceHealth or DirectionUnwiredTab without readings"),
        .direction(.tab, "AppTab.today", "DirectionToday"),
        .direction(.tab, "AppTab.strain", "DirectionTrain"),
        .direction(.tab, "AppTab.sleep", "DirectionToday", note: "Direction has no Sleep tab"),
        .direction(.tab, "AppTab.nutrition", "DirectionUnwiredTab"),
        .direction(.tab, "AppTab.insights", "DirectionHealth"),
        .direction(.tab, "AppTab.profile", "DirectionProfile", note: "Profile overlays Today"),
    ]

    private static let pages: [Route] = [
        .direction(.push, "DirectionRoute.recoveryDetail", "DirectionRecoveryDetail", .noNight),
        .direction(.push, "DirectionRoute.sleepDetail", "DirectionSleepDetail", note: "DirectionEnteredSleep with no tracker"),
        .direction(.push, "DirectionRoute.strainDetail", "DirectionStrainDetail"),
        .direction(.push, "DirectionRoute.companionDetail", "CompanionDetail"),
        .direction(.push, "DirectionRoute.focusHRV", "DirectionFocusDetail"),
        .direction(.push, "DirectionRoute.focusPulse", "DirectionFocusDetail"),
        .direction(.push, "DirectionRoute.focusSleep", "DirectionFocusDetail"),
        .direction(.push, "DirectionRoute.focusOxygen", "DirectionFocusDetail"),
        .direction(.push, "DirectionRoute.trainLoad", "DirectionTrainLoad"),
        .direction(.push, "DirectionRoute.ryftAge", "DirectionUnwiredRoute", note: "Coming soon", fixture: "DirectionRyftAge"),
        .direction(.push, "DirectionRoute.nutritionScore", "DirectionUnwiredRoute", note: "Coming soon", fixture: "DirectionNutritionScore"),
        .direction(.push, "DirectionRoute.nutritionQuality", "DirectionUnwiredRoute", note: "Coming soon", fixture: "DirectionNutritionQuality"),
        .direction(.cover, "DirectionRoute.muscleGroups", "DirectionMuscleGroups"),
        .direction(.cover, "DirectionRoute.selectActivity", "DirectionSelectActivity"),
        .direction(.cover, "DirectionRoute.effort", "DirectionEffort"),
        .direction(.cover, "DirectionRoute.profile", "DirectionProfile", note: "The live shell uses its Profile overlay"),
        .direction(.cover, "DirectionRoute.morningCheckIn", "DirectionMorningCheckIn", note: "Live entry supplied by DirectionLiveNoDevice"),
        .direction(.cover, "DirectionRoute.addSleep", "DirectionAddSleep", note: "Live entry supplied by DirectionLiveNoDevice"),
        .direction(.push, "DirectionRoute.enteredSleep", "DirectionEnteredSleep"),
        .direction(.cover, "DirectionRoute.journal", "DirectionLiveJournalPage",
                   note: "Live entry requires the journal store; page(_:) builds its unwired placeholder", fixture: "DirectionDetailPage"),
        .direction(.push, "DirectionRoute.bedtime", "DirectionUnwiredRoute", note: "Use the live Profile page", fixture: "DirectionProfilePage"),
        .direction(.push, "DirectionRoute.devices", "DirectionProfilePage"),
        .direction(.push, "DirectionRoute.advanced", "DirectionUnwiredRoute", note: "Also unwired in live Profile", fixture: "DirectionProfilePage"),
        .direction(.push, "DirectionRoute.appleHealth", "DirectionProfilePage"),
        .direction(.push, "DirectionRoute.help", "DirectionProfilePage", note: "Help and feedback, from the welcome card"),
        .direction(.sheet, "DirectionShellSheet.quickAdd", "DirectionQuickAdd"),
        .direction(.sheet, "DirectionShellSheet.controls", "DirectionControlsSheet", debug: true, note: "Live shell has no host controls"),
        .direction(.sheet, "DirectionShellSheet.whatsNew", "DirectionWhatsNewSheet", debug: true, note: "Requires fixture content"),
        .direction(.cover, "DirectionQuickAddAction.startWorkout", "DirectionWorkoutStart", .start,
                   note: "Resumes DirectionLiveWorkout when a workout is active"),
        .direction(.cover, "DirectionQuickAddAction.addActivity", "DirectionSelectActivity", note: "Sport selection opens DirectionAddActivity"),
        .direction(.tab, "DirectionQuickAddAction.logMeal", "DirectionQuickAdd", note: "Opens the diary when enabled for the current account"),
        .direction(.tab, "DirectionQuickAddAction.barcode", "DirectionQuickAdd", note: "Opens the diary when enabled for the current account"),
        .direction(.tab, "DirectionQuickAddAction.water", "DirectionQuickAdd", note: "Requires diary hydration write access"),
        .direction(.cover, "DirectionQuickAddAction.journal", "DirectionLiveJournalPage"),
        .direction(.cover, "DirectionQuickAddAction.addSleep", "DirectionAddSleep"),
        .direction(.push, "DirectionSelectActivity effort", "DirectionEffort", debug: true, note: "Only the fixture picker supplies effort"),
        .direction(.system, "DirectionToday no data", "DirectionUnwiredTab", .noData),
        .direction(.system, "DirectionSyncHeader sync status and catch-up", "DirectionCatchUpBanner", .syncBanner),
    ]

    private static let profile: [Route] = [
        .direction(.push, "DirectionProfileRoute.body", "DirectionProfilePage"),
        .direction(.push, "DirectionProfileRoute.goal", "DirectionProfilePage"),
        .direction(.push, "DirectionProfileRoute.account", "DirectionProfilePage"),
        .direction(.push, "DirectionProfileRoute.notifications", "DirectionProfilePage",
                   note: "Live toggles and permission action, or a handoff to iOS Settings"),
        .direction(.push, "DirectionProfileRoute.units", "DirectionProfilePage"),
        .direction(.push, "DirectionProfileRoute.appIcon", "DirectionProfilePage"),
        .direction(.push, "DirectionProfileRoute.training", "DirectionProfilePage"),
        .direction(.push, "DirectionProfileRoute.journal", "DirectionLiveJournalSettings"),
        .direction(.cover, "DirectionLiveJournalPage.Page.entry", "DirectionJournal"),
        .direction(.cover, "DirectionLiveJournalPage.Page.effects", "DirectionJournalEffects"),
        .direction(.cover, "DirectionLiveJournalPage.Page.settings", "DirectionLiveJournalSettings"),
        .direction(.sheet, "DirectionLiveJournalPage: Choose a day", "DirectionJournalDayChooser"),
        .direction(.push, "DirectionProfileRoute.bedtime", "DirectionProfilePage"),
        .direction(.push, "DirectionProfileRoute.devices", "DirectionProfilePage", note: "Live device records and Apple Health link"),
        .direction(.push, "DirectionProfileRoute.appleHealth", "DirectionProfilePage", note: "Open Health hands off to the Health app"),
        .direction(.push, "DirectionProfileRoute.privacy", "DirectionProfilePage"),
        .direction(.push, "DirectionProfileRoute.whatsNew", "DirectionProfilePage", note: "Unwired notice"),
        .direction(.push, "DirectionProfileRoute.scores", "DirectionIntro", note: "Close for the score index, including Nutrition and RYFT Age"),
        .direction(.push, "DirectionProfileRoute.help", "DirectionProfilePage", note: "Unwired notice; no report-a-problem closure"),
        .direction(.push, "DirectionProfileRoute.legal", "DirectionProfilePage", note: "Privacy policy opens through ProfileAccountScope"),
        .direction(.push, "DirectionProfileRoute.advanced", "DirectionProfilePage", note: "Unwired notice; no licenses row"),
        .direction(.sheet, "DirectionProfilePage field editor", "DirectionProfileEditor"),
        .direction(.cover, "DirectionProfile Plus", "DirectionRyftPlus", debug: true, note: "Plus shows Coming soon in the live shell"),
        .old(.sheet, "Profile Account: Sign-in methods", "SignInMethodsView", Frame("Profile · Sign-in methods", "240:3213")),
        .old(.sheet, "Profile Log out: Add a sign-in method first", "SignInMethodsView", Frame("Profile · Sign-in methods", "240:3213")),
        .old(.sheet, "Profile Privacy: Export data", "DataExportShareSheet", Frame("Export data · Ready", "241:3198")),
        .system(.sheet, "Profile Privacy or Legal: Read the policy", "SafariView"),
        .old(.gate, "Profile Log out: Uploads pending", "SwiftUI confirmationDialog", Frame("Log out · Uploads pending", "240:3373")),
        .direction(.gate, "Profile Log out: Confirm", "DirectionConfirmSheet"),
        .old(.gate, "Profile Privacy: Delete account", "SwiftUI Alert", Frame("Delete account", "241:2841")),
        .old(.gate, "Profile Privacy: Withdraw consent", "SwiftUI confirmationDialog", Frame("Withdraw consent", "240:3440")),
        .system(.sheet, "Profile Delete account: Manage subscription", "StoreKit manageSubscriptionsSheet",
             note: "App Store subscription settings when Plus is off"),
        .direction(.sheet, "Profile Bedtime: Turn off schedule", "DirectionConfirmSheet"),
        .old(.sheet, "Profile Bedtime: Per-day wake times", "SleepScheduleView", note: "Opens when the wake time differs by day"),
        .old(.sheet, "Profile Devices: Add a device", "TrackerPickerSheet", Frame("Devices · Add a device", "242:2893"), note: "Garmin row and Add a device, with the account active"),
        .old(.sheet, "Profile How RYFT scores: RYFT Age", "AgeMethodSheet", Frame("RYFT Age · How it works", "238:3052")),
        .direction(.push, "Profile How RYFT scores: Recovery, Sleep or Strain", "DirectionIntro"),
        .old(.sheet, "Profile Advanced: Sync details", "SyncDetailsView"),
        .old(.sheet, "Profile Legal: Licences", "LicensesView"),
        .system(.system, "Profile Notifications: Allow", "iOS notification authorization"),
        .old(.system, "Profile Developer: Feature flags", "FeatureFlagsDebugView", debug: true),
    ]

    private static let workout: [Route] = [
        .direction(.sheet, "DirectionLiveShell workout start", "DirectionWorkoutStart", .start),
        .direction(.cover, "DirectionSelectActivity strength: Start workout", "DirectionWorkoutStart", .start),
        .direction(.cover, "liveSessionCover(direction: true)", "DirectionLiveWorkout", .empty),
        .direction(.sheet, "DirectionWorkoutSheet.finish", "DirectionWorkoutOverlay", .empty),
        .direction(.sheet, "DirectionWorkoutSheet.more", "DirectionWorkoutMore", .more),
        .direction(.sheet, "DirectionWorkoutSheet.picker", "DirectionWorkoutPicker", .addExercise),
        .direction(.sheet, "DirectionWorkoutSheet.replace", "DirectionWorkoutPicker", .addExercise),
        .direction(.sheet, "DirectionWorkoutSheet.custom", "DirectionWorkoutCustom", .customExercise),
        .direction(.sheet, "DirectionWorkoutSheet.reorder", "DirectionWorkoutReorder", .reorder),
        .direction(.sheet, "DirectionWorkoutSheet.notes", "DirectionWorkoutOverlay", .notes),
        .direction(.sheet, "DirectionWorkoutSheet.exerciseRest", "DirectionWorkoutOverlay", .rest),
        .direction(.sheet, "DirectionWorkoutSheet.runningRest", "DirectionWorkoutOverlay", .rest),
        .direction(.sheet, "DirectionWorkout set entry", "DirectionWorkoutKeypad", .keypad),
        .direction(.cover, "DirectionWorkout finish: Summary", "DirectionWorkoutSummary", .allSetsDone),
        .direction(.cover, "DirectionWorkout finish: Not synced", "DirectionWorkoutSummary", .notSynced),
        .direction(.cover, "DirectionLiveWorkout summary: Effort", "DirectionEffort"),
        .direction(.sheet, "DirectionLiveShell log activity", "DirectionAddActivity"),
        .direction(.push, "AddActivitySheet: Change sport", "DirectionSportPicker"),
        .direction(.quickAction, "TrainCoordinator quick action start-workout", "DirectionLiveWorkout", .empty),
        .direction(.quickAction, "TrainCoordinator quick action resume-workout", "DirectionLiveWorkout", .empty,
                   note: "Both shortcut types call quickStart(.auto)"),
        .direction(.quickAction, "WorkoutChoice.today", "DirectionLiveWorkout", .empty),
        .direction(.quickAction, "WorkoutChoice.empty", "DirectionLiveWorkout", .empty),
        .direction(.quickAction, "WorkoutChoice.repeatLast", "DirectionLiveWorkout", .empty),
        .direction(.quickAction, "ResumeWorkoutIntent", "DirectionLiveWorkout", .empty, note: "Requires an active workout and visible tabs"),
        .direction(.quickAction, "OpenWorkoutIntent: Control Center or Lock Screen", "DirectionLiveWorkout", .empty),
        .direction(.deepLink, "TrainCoordinator Live Activity (ryft://train/session or ryft://train)", "DirectionLiveWorkout", .empty,
                   note: "Resume only, and only with tabs visible"),
    ]

    private static let gates: [Route] = [
        .direction(.gate, "AppRootGate.flow", "DirectionLiveGate", note: "Dispatches to the OnboardingCoordinator.Step rows"),
        .direction(.gate, "AppRootGate.directionMilestone", "DirectionLiveMilestone"),
        .direction(.gate, "AppRootGate.step", "DirectionLiveGate", note: "AfterFirstRunPresenter renders invite or consent over the tabs"),
        .direction(.gate, "AppRootGate.analytics", "DirectionLiveAnalytics", note: "Used on first run and by afterFirstRunSheet"),
        .direction(.gate, "AppRootGate.crashReports", "DirectionCrashReportsGate"),
        .direction(.gate, "AppRootGate.health", "DirectionLiveHealth"),
        .direction(.gate, "AppRootGate.notifications", "DirectionLiveNotifications"),
        .direction(.gate, "AppRootGate.trackerSetup", "EmptyView", note: "Flag-off coordinator only"),
        .direction(.gate, "AppRootGate.accountHint", "DirectionAccountHintGate"),
        .direction(.gate, "OnboardingCoordinator.Step.invite", "DirectionGateError", note: "Inactive access with account-switch action"),
        .direction(.gate, "OnboardingCoordinator.Step.consent", "DirectionLiveConsent"),
        .direction(.gate, "OnboardingCoordinator.Step.aboutYou", "DirectionLiveAboutYou", note: "First run only"),
        .direction(.gate, "OnboardingCoordinator.Step.wear", "DirectionLiveWear", note: "First run only"),
        .direction(.gate, "OnboardingCoordinator.DirectionMilestone.setupInterlude", "DirectionSetupInterlude"),
        .direction(.gate, "OnboardingCoordinator.DirectionMilestone.goal", "DirectionOnboardingFrame"),
        .direction(.gate, "OnboardingCoordinator.DirectionMilestone.readingData", "DirectionReadingData"),
        .direction(.gate, "OnboardingCoordinator.DirectionMilestone.connected", "DirectionOnboardingFrame"),
        .direction(.gate, "OnboardingCoordinator.DirectionMilestone.allSet", "DirectionOnboardingCompletion"),
        .direction(.gate, "OnboardingCoordinator.DirectionMilestone.intro", "DirectionIntro"),
        .direction(.gate, "FirstRunStep.invite", "DirectionGateError"),
        .direction(.gate, "FirstRunStep.consent", "DirectionLiveConsent"),
        .direction(.gate, "FirstRunStep.aboutYou", "DirectionLiveAboutYou"),
        .direction(.gate, "FirstRunStep.wear", "DirectionLiveWear"),
        .direction(.gate, "FirstRunStep.analytics", "DirectionLiveAnalytics"),
        .direction(.gate, "FirstRunStep.crashReports", "DirectionCrashReportsGate"),
        .direction(.gate, "FirstRunStep.health", "DirectionLiveHealth"),
        .direction(.gate, "FirstRunStep.notifications", "DirectionLiveNotifications"),
        .direction(.gate, "FirstRunStep.trackerSetup", "EmptyView", note: "Flag-off coordinator only"),
        .direction(.gate, "AfterFirstRunPresenter.Request.Kind.gate", "DirectionLiveGate"),
        .direction(.gate, "AfterFirstRunPresenter.Request.Kind.analyticsAsk", "DirectionLiveAnalytics"),
        .direction(.gate, "DirectionOnboardingRoute.welcome", "DirectionOnboardingWelcome"),
        .direction(.push, "DirectionOnboardingRoute.account", "DirectionOnboardingFrame"),
        .direction(.gate, "DirectionOnboardingRoute.consent", "DirectionLiveConsent"),
        .direction(.gate, "DirectionOnboardingRoute.goal", "DirectionLiveMilestone"),
        .direction(.gate, "DirectionOnboardingRoute.aboutYou", "DirectionLiveAboutYou"),
        .direction(.gate, "DirectionOnboardingRoute.wear", "DirectionLiveWear"),
        .direction(.gate, "DirectionOnboardingRoute.direct", "DirectionLiveDirectTracker"),
        .direction(.gate, "DirectionOnboardingRoute.noDevice", "DirectionNoDevicePage"),
        .direction(.gate, "DirectionOnboardingRoute.appleHealth", "DirectionLiveHealth"),
        .direction(.gate, "DirectionOnboardingRoute.connected", "DirectionLiveMilestone"),
        .direction(.gate, "DirectionOnboardingRoute.notifications", "DirectionLiveNotifications"),
        .direction(.gate, "DirectionOnboardingRoute.allSet", "DirectionLiveMilestone"),
        .direction(.push, "DirectionSignInRoute.companion", "CompanionChoice", debug: true, note: "Opt-in new user preview"),
        .direction(.sheet, "Demo companion", "CompanionPanel", debug: true, note: "Demo or Preview only"),
        .direction(.push, "DirectionSignInRoute.preview", "DirectionPreviewView"),
        .direction(.push, "DirectionSignInRoute.account", "DirectionOnboardingFrame"),
        .direction(.gate, "DirectionPreviewStage.goal", "DirectionPreviewView"),
        .direction(.gate, "DirectionPreviewStage.goalExample", "DirectionPreviewExample"),
        .direction(.gate, "DirectionPreviewStage.rhythm", "DirectionPreviewView"),
        .direction(.gate, "DirectionPreviewStage.week", "DirectionPreviewWeek"),
        .direction(.gate, "DirectionAboutYouPage.birthYear", "DirectionBirthYearWheel"),
        .direction(.gate, "DirectionAboutYouPage.consent", "DirectionAboutYouConsentText"),
        .direction(.gate, "DirectionAboutYouPage.sex", "DirectionSexChoices"),
        .direction(.gate, "DirectionAboutYouPage.weight", "DirectionWeightCard"),
        .direction(.gate, "Wear fallback", "DirectionAppleHealthAlternativePage"),
        .direction(.gate, "Outdoor activity location", "DirectionActivityLocationPage"),
        .direction(.gate, "DirectionLiveShell notification pre-prompt", "DirectionLiveNotifications"),
        .old(.gate, "Onboarding account switch: Add Apple or Google", "SwiftUI Alert", Frame("Account switch", "240:3048")),
        .old(.sheet, "Onboarding account switch: Add sign-in method", "SignInMethodsView", Frame("Profile · Sign-in methods", "240:3213")),
        .system(.sheet, "Onboarding About you: Read the body-details policy", "SafariView"),
        .system(.sheet, "Onboarding Consent: Read the policy or what changed", "SafariView"),
        .system(.sheet, "Onboarding Analytics: Read the policy", "SafariView"),
        .system(.sheet, "Onboarding Sign-in: Terms or privacy policy", "SafariView"),
        .system(.system, "Onboarding Sign-in or add a method: Continue with Apple", "AuthenticationServices Apple sign-in"),
        .system(.system, "Onboarding Sign-in or add a method: Continue with Google", "ASWebAuthenticationSession"),
        .system(.system, "Onboarding Direct tracker: Authorize provider", "ASWebAuthenticationSession"),
        .system(.system, "Onboarding Apple Health: Authorize HealthKit", "HealthKit authorization"),
        .system(.system, "Onboarding Notifications: Allow", "iOS notification authorization"),
    ]

    private static let system: [Route] = [
        .direction(.system, "AppRootContent restoring or waiting for the account", "DirectionSplash"),
        .direction(.system, "AppRootContent incomplete configuration", "DirectionMisconfiguredBuild"),
        .old(.system, "importPresentations: Import flow", "ImportFlowView"),
        .old(.system, "importPresentations: Import unavailable", "ImportUnavailableSheet"),
        .direction(.cover, "ImportFlowModel.Finish.close", "Unchanged", note: "Dismisses the import"),
        .direction(.push, "ImportFlowModel.Finish.openPlan", "DirectionTrain", note: "The shell does not read requestedRoute"),
        .direction(.push, "ImportFlowModel.Finish.openHistory", "DirectionTrain", .trainHistory, note: "The shell does not read requestedRoute"),
        .old(.push, "ImportFlowModel.Step.pick", "ImportPickView", note: "Initial page and stack destination"),
        .old(.push, "ImportFlowModel.Step.detected", "ImportDetectedView"),
        .old(.push, "ImportFlowModel.Step.choose", "ImportChooseView"),
        .old(.push, "ImportFlowModel.Step.map", "ImportMapView"),
        .old(.push, "ImportFlowModel.Step.preview", "ImportPreviewView"),
        .old(.push, "ImportFlowModel.Step.result", "ImportResultView"),
        .system(.system, "ImportFlowView: Pick a file", "UIDocumentPickerViewController"),
        .old(.sheet, "ImportFlowView: Discard setup", "SwiftUI Alert"),
        .old(.sheet, "ImportFlowView: Replace import", "SwiftUI Alert"),
        .old(.sheet, "ImportResultView: Discard saved import", "SwiftUI Alert"),
        .old(.sheet, "ImportMapView: Match actions", "SwiftUI confirmationDialog"),
        // The import's own matcher and draft editor: they match a file's exercise or edit an import draft, which N3/N4 (a
        // running workout's sheets) don't do. They take the Direction look with the import flow, which has no frame.
        .old(.sheet, "ImportMapView: Match an exercise", "AddExerciseSheet",
             note: "Import-specific matching title and draft callbacks", container: "ImportFlowView"),
        .old(.sheet, "ImportMapView: Edit a custom exercise draft", "CustomExerciseForm",
             note: "Edits an import draft; creates nothing yet", container: "ImportFlowView"),
        .old(.sheet, "AddExerciseSheet: Draft a custom exercise for import", "CustomExerciseForm",
             note: "Stays an import draft", container: "ImportFlowView"),
        .old(.sheet, "ImportPreviewView: Session detail", "ImportSessionDetailSheet"),
        .old(.system, "HydrationScanCoordinator.Presentation.setup", "NFCTagSetupSheet", note: "New and restored stickers"),
        .old(.system, "HydrationScanCoordinator.Presentation.duplicate", "HydrationDuplicateSheet"),
        .old(.system, "HydrationScanCoordinator.Presentation.askPortion", "HydrationPortionSheet"),
        .old(.system, "hydrationScanSurface: Drink logged", "HydrationLogBanner"),
        .old(.system, "HydrationScanCoordinator.Notice.saveFailed", "InlineMessage"),
        .old(.system, "HydrationScanCoordinator.Notice.configUnavailable", "InlineMessage"),
        .old(.sheet, "NFCTagSetupSheet: Overwrite sticker", "SwiftUI confirmationDialog"),
        .direction(.sheet, "DirectionLiveJournalPage: Discard changes", "DirectionConfirmSheet"),
    ]

    private static let links: [Route] = [
        .direction(.deepLink, "AppRoute.today", "DirectionToday"),
        .direction(.deepLink, "AppRoute.closedFeature", "DirectionToday"),
        .direction(.deepLink, "AppRoute.day", "DirectionToday", note: "Earlier days select Train; its live inputs do not read Strain's selected day"),
        .direction(.deepLink, "AppRoute.sleep", "DirectionToday", note: "The Sleep model selects the night; Direction maps the Sleep tab to Today"),
        .direction(.deepLink, "AppRoute.sleepPlan", "DirectionToday", note: "No planner opens; .sleep maps to Today"),
        .direction(.deepLink, "AppRoute.insights", "DirectionHealth", note: "The shell does not read focusedMetric"),
        .direction(.deepLink, "AppRoute.insightsBehaviors", "DirectionHealth", note: "The shell does not read focusesBehaviors"),
        .direction(.deepLink, "AppRoute.journal", "DirectionToday", note: "The shell does not read requestedJournalDay"),
        .direction(.deepLink, "AppRoute.trainSession", "DirectionTrain", .strengthDetail,
                   note: "Detail not built: N12; the shell does not read requestedRoute"),
        .direction(.deepLink, "AppRoute.trainExercise", "DirectionTrain", note: "No exercise history opens; the shell does not read requestedRoute"),
        .direction(.deepLink, "AppRoute.trainPlan", "DirectionTrain", note: "No plan opens; the shell does not read requestedRoute"),
        .direction(.deepLink, "AppRoute.trainHistory", "DirectionTrain", .trainHistory,
                   note: "History not built: N14; the shell does not read requestedRoute"),
        .direction(.deepLink, "AppRoute.authCallback", "Unchanged",
                   note: "Provider session owns its callback; the router consumes legacy email recovery without navigation"),
        .direction(.deepLink, "AppRoute.invite", "DirectionGateError",
                   note: "Inactive-access gate if blocked; authorized accounts stay on their current screen"),
        .old(.deepLink, "AppRoute.hydrationTag", "HydrationScanOverlay", note: "With hydration on, opens the scan UI in the system rows; otherwise Today"),
        .direction(.deepLink, "AppRoute.ignored", "Unchanged", note: "Malformed sticker links are consumed without navigation"),
    ]

    private static func appRouteSamples(callback: URL) -> [AppRoute] {
        let day = Date(timeIntervalSince1970: 0)
        let id = UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1))
        return [
            .today, .closedFeature, .day(day), .sleep(day), .sleepPlan, .insights(.hrv), .insightsBehaviors, .journal(day),
            .trainSession(id), .trainExercise(id), .trainPlan(id), .trainHistory, .authCallback(callback), .invite(code: "sample"),
            .hydrationTag(id), .ignored,
        ]
    }

    private static let notificationTaps: [Route] = [
        .direction(.notificationTap, "PushPresentation.Route.today", "DirectionToday",
                   note: "No URL, another account, or an auth or invite URL"),
        .direction(.notificationTap, "PushPresentation.Route.todayThenSync", "DirectionToday"),
        .direction(.notificationTap, "PushPresentation.Route.open", "AppRoute destination", note: "Same resolutions as deep links, including hydration"),
        .direction(.notificationTap, "AppDelegate category disabled", "DirectionToday", note: "Opens AppRoute.closedFeature"),
        .direction(.notificationTap, "Journal reminder (AppRoute.journal)", "DirectionToday", note: "requestedJournalDay is not consumed"),
        .direction(.notificationTap, "NotificationCategory.morningScore", "DirectionToday", note: "AppRoute.day; a past day selects Train"),
        .direction(.notificationTap, "NotificationCategory.sessionScored", "DirectionTrain", .strengthDetail, note: "AppRoute.trainSession"),
        .direction(.notificationTap, "NotificationCategory.pr", "DirectionTrain", .strengthDetail, note: "AppRoute.trainSession"),
        .direction(.notificationTap, "NotificationCategory.syncStale", "DirectionToday", note: "Today then user-initiated sync"),
        .direction(.notificationTap, "NotificationCategory.coachGuardrail", "AppRoute destination", note: "Uses the supplied URL or Today"),
        .direction(.notificationTap, "Bedtime or wake reminder", "DirectionToday", note: "No URL"),
        .old(.notificationTap, "Notification URL (AppRoute.hydrationTag)", "HydrationScanOverlay",
             note: "A matching, enabled notification can carry a hydration URL; same scan UI as a link"),
    ]

    private static var inventory: [Route] { tabs + pages + profile + workout + gates + system + links + notificationTaps }

    private static let counterparts = [
        "SplashView": "DirectionSplash",
        "MisconfiguredBuildView": "DirectionMisconfiguredBuild",
        "WorkoutDetailView": "DirectionLiveWorkoutDetail",
        "ActivityDetailView": "DirectionLiveActivityDetail",
        "SessionDetailView": "DirectionLiveSessionDetail",
        "ExerciseDetailView": "DirectionLiveExerciseHistory",
        "SessionView": "DirectionLiveWorkout",
        "StartWorkoutSheet": "DirectionWorkoutStart",
        "ProfileView": "DirectionProfile",
        "TodayView": "DirectionToday",
        "StrainView": "DirectionTrain",
        "SleepView": "DirectionSleepDetail",
        "InsightsView": "DirectionHealth",
        "CheckinSheet": "DirectionMorningCheckIn",
        "AddSleepSheet": "DirectionAddSleep",
        "AddActivitySheet": "DirectionAddActivity",
        "SportPicker": "DirectionSportPicker",
        "JournalSheet": "DirectionLiveJournalPage",
        "SessionSummarySheet": "DirectionWorkoutSummary",
        "AddExerciseSheet": "DirectionWorkoutPicker",
        "CustomExerciseForm": "DirectionWorkoutCustom",
        "ReorderSheet": "DirectionWorkoutReorder",
        "NumberPad": "DirectionWorkoutKeypad",
        "WelcomeView": "DirectionLiveSignIn",
        "AnalyticsOptInStepView": "DirectionLiveAnalytics",
    ]

    @Test func inventoryCoversTheRouteEnums() throws {
        for cases in [Self.caseNames(DirectionTab.self), Self.caseNames(AppTab.self), Self.caseNames(DirectionRoute.self),
                      Self.caseNames(FirstRunStep.self), Self.caseNames(OnboardingCoordinator.Step.self, name: "OnboardingCoordinator.Step"),
                      Self.caseNames(DirectionOnboardingRoute.self), Self.caseNames(ImportFlowModel.Step.self, name: "ImportFlowModel.Step"),
                      Self.caseNames(DirectionPreviewStage.self), Self.caseNames(DirectionAboutYouPage.self),
                      Self.caseNames(DirectionSignInRoute.self), Self.caseNames(NotificationCategory.self)] {
            Self.expectInventory(cases.type, cases.names)
        }
        let sourceEnums = [
            ("DirectionProfileRoute", "Ryft/Direction/Screens/Profile/DirectionProfileData.swift", "DirectionProfileRoute"),
            ("DirectionShellSheet", "Ryft/Direction/Screens/DirectionAppShell.swift", "DirectionShellSheet"),
            ("DirectionWorkoutSheet", "Ryft/Direction/Screens/Workout/DirectionWorkout.swift", "DirectionWorkoutSheet"),
            ("DirectionQuickAddAction", "Ryft/Direction/Screens/QuickAdd/DirectionQuickAdd.swift", "DirectionQuickAddAction"),
            ("DirectionLiveJournalPage.Page", "Ryft/DirectionLive/DirectionLiveJournal.swift", "Page"),
            ("AppRootGate", "Ryft/App/AppRootGate.swift", "AppRootGate"),
            ("OnboardingCoordinator.DirectionMilestone", "Ryft/Features/Onboarding/OnboardingCoordinator.swift", "DirectionMilestone"),
            ("AfterFirstRunPresenter.Request.Kind", "Ryft/App/AfterFirstRunPresenter.swift", "Kind"),
            ("HydrationScanCoordinator.Presentation", "Ryft/Features/Hydration/HydrationScanCoordinator.swift", "Presentation"),
            ("HydrationScanCoordinator.Notice", "Ryft/Features/Hydration/HydrationScanCoordinator.swift", "Notice"),
            ("WorkoutChoice", "Ryft/Features/Train/TrainCoordinator.swift", "WorkoutChoice"),
            ("ImportFlowModel.Finish", "Ryft/Features/Train/Import/ImportFlowModel.swift", "Finish"),
            ("PushPresentation.Route", "Ryft/Push/PushRegistrar.swift", "Route"),
        ]
        for (type, path, name) in sourceEnums {
            Self.expectInventory(type, try Self.sourceCases(name, path: path))
        }
        let appCases = try Self.sourceCases("AppRoute", path: "Ryft/Navigation/AppRoute.swift")
        let url = try #require(URL(string: "ryft://auth/callback"))
        let samples = Self.appRouteSamples(callback: url).map { String(String(describing: $0).prefix { $0 != "(" }) }
        #expect(samples.count == Set(samples).count, "Give each AppRoute case exactly one sample")
        #expect(Set(samples) == Set(appCases), "Add AppRoute samples for \(Set(appCases).subtracting(samples).sorted())")
        Self.expectInventory("AppRoute", appCases)
        let identities = Self.inventory.map { "\($0.kind.rawValue)/\($0.name)" }
        #expect(Set(identities).count == identities.count, "Give each route a unique inventory entry")
    }

    private static func caseNames<T: CaseIterable>(_ type: T.Type, name: String? = nil) -> (type: String, names: [String]) {
        (name ?? String(describing: type), T.allCases.map { String(describing: $0) })
    }

    private static func expectInventory(_ type: String, _ cases: [String]) {
        let prefix = type + "."
        let listed = Set(inventory.lazy.map(\.name).filter { $0.hasPrefix(prefix) }.map { String($0.dropFirst(prefix.count)) })
        let missing = Set(cases).subtracting(listed)
        let stale = listed.subtracting(cases)
        #expect(!cases.isEmpty, "Could not read the cases of \(type)")
        #expect(missing.isEmpty, "Add to the inventory: \(missing.sorted().map { prefix + $0 })")
        #expect(stale.isEmpty, "Remove stale inventory cases: \(stale.sorted().map { prefix + $0 })")
    }

    private static func sourceCases(_ name: String, path: String) throws -> [String] {
        let file = try DirectionSources.file(path)
        let slice = try DirectionSources.slice(in: file.text, startingAt: #"\benum\s+"# + name + #"\b"#)
        let declaration = try #require(slice, "Could not find \(name) in \(path)")
        let open = try #require(declaration.bare.firstIndex(of: "{"))
        let body = String(declaration.bare[declaration.bare.index(after: open)...].dropLast())
        // Case declarations are one indent inside the enum. The captured indent excludes switch cases in its methods.
        let lines = try DirectionSources.matches(#"(?m)^( *)case\s+([^\n]+)"#, in: body)
        let source = body as NSString
        let indent = lines.map { $0.range(at: 1).length }.min()
        return try lines.filter { $0.range(at: 1).length == indent }.flatMap { line in
            try ReduceMotionScanTests.topLevel(source.substring(with: line.range(at: 2))).flatMap {
                try DirectionSources.captures(#"^([A-Za-z_]\w*)"#, in: $0)
            }
        }
    }

    @Test func directionCounterpartsExistAndOldRoutesDoNotUseThem() throws {
        let declarations = try Self.directionFiles().reduce(into: Set<String>()) { names, file in
            names.formUnion(try DirectionSources.topLevelTypeNames(in: file.bare))
        }
        for (old, direction) in Self.counterparts.sorted(by: { $0.key < $1.key }) {
            #expect(declarations.contains(direction), "Missing Direction counterpart \(direction) for \(old)")
        }
        for route in Self.inventory where route.look == .old && route.container == nil {
            if let direction = Self.counterparts[route.view] {
                Issue.record("\(route.name) presents \(route.view) with app.design_direction on. Direction counterpart: \(direction).")
            }
        }
    }

    // These #Preview bodies render their own legacy host. Debug runtime code still needs an inventory entry.
    private static let previewViews: [String: Set<String>] = [
        "Ryft/Features/Train/Import/ImportFlowView.swift": ["ImportFlowView", "ImportUnavailableSheet"],
        "Ryft/Features/Train/Import/ImportMapView.swift": ["ImportMapView"],
        "Ryft/Features/Train/Import/ImportPreviewView.swift": ["ImportPreviewView"],
    ]

    @Test func theFlagOnSourcesOnlyConstructInventoriedOldViews() throws {
        let oldViews = try Self.oldViewTypes().union(Self.counterparts.keys)
        let constructions = #"\b("# + oldViews.sorted().map(NSRegularExpression.escapedPattern).joined(separator: "|") + #")\s*\("#
        let knownOld = Set(Self.inventory.filter { $0.look != .direction }.map(\.view))
        for file in try Self.flagOnFiles() {
            let insideImport = Self.importFiles.contains { file.path.hasPrefix($0) }
            let code = file.bare
            let source = code as NSString
            let previewTypes = Self.previewViews[file.path] ?? []
            let previews = previewTypes.isEmpty ? [] : try DirectionSources.slices(in: file.text, startingAt: #"#Preview\b"#)
            for hit in try DirectionSources.matches(constructions, in: code) {
                let view = source.substring(with: hit.range(at: 1))
                if previewTypes.contains(view), previews.contains(where: { NSLocationInRange(hit.range.location, $0.range) }) { continue }
                let line = DirectionSources.line(ofOffset: hit.range.location, in: code) + 1
                let location = "\(file.path):\(line)"
                #expect(knownOld.contains(view), "\(location): Add the route that constructs \(view) to the old-look inventory")
                if let direction = Self.counterparts[view], !insideImport {
                    Issue.record("\(location): \(view) constructed on a flag-on path. Direction counterpart: \(direction).")
                }
            }
        }
    }

    /// The training import's sources: an old-look container without a frame (see the `container` entries).
    private static let importFiles = ["Ryft/Features/Train/Import/", "Ryft/Features/Train/Session/AddExerciseSheet.swift"]

    private static func directionFiles() throws -> [DirectionSources.File] {
        try DirectionSources.direction() + DirectionSources.files(under: "Ryft/DirectionLive")
    }

    private static func oldViewTypes() throws -> Set<String> {
        let declaration = #"\bstruct\s+(\w+(?:View|Sheet|Screen|Page|Flow))\s*(?:<[^{}]*?>)?\s*:\s*(?:SwiftUI\.)?View\b"#
        return try DirectionSources.files(under: "Ryft").reduce(into: Set<String>()) { names, file in
            guard !file.path.hasPrefix("Ryft/Direction/"), !file.path.hasPrefix("Ryft/DirectionLive/") else { return }
            names.formUnion(try DirectionSources.captures(declaration, in: file.bare))
        }
    }

    private static func flagOnFiles() throws -> [DirectionSources.File] {
        let root = try DirectionSources.file("Ryft/App/RyftApp.swift")
        let sharedRoot = try Self.requireSlice(root, startingAt: #"\bstruct AppRootContent\b"#)
        let cover = try Self.requireSlice(root, startingAt: #"\bfunc liveSessionCover\b"#)
        // Preserve offsets for diagnostics. Review these exclusions if the flag predicates or owner binding change.
        let password = #"(?m)^ +\.sheet\(isPresented: Binding\(get: \{ !direction && auth\.needsNewPassword \},\n"#
            + #" +set: \{ if !direction \{ auth\.needsNewPassword = \$0 \} \}\)\) \{[^}]*\}"#
        let legacyCover = #"(?s)\bif direction, let owner \{[^}]*\}\s*else (\{\s*SessionView\(controller: controller\)\s*\})"#
        let legacySplash = #"\bif direction \{\s*directionSplash\(firstRun: (?:true|false)\)\s*\} else "#
            + #"(\{\s*SplashView\((?:firstRun: true)?\)\.transition\(\.opacity\)\s*\})"#
        let legacyConfig = #"\bif direction \{\s*DirectionMisconfiguredBuild\(missing: PlatformConfig\.missing\)\s*\} else "#
            + #"(\{\s*MisconfiguredBuildView\(\)\s*\})"#
        var shared = try blank(password, in: sharedRoot.bare)
        shared = try blank(legacySplash, group: 1, in: shared)
        shared = try blank(legacyConfig, group: 1, in: shared)
        let live = try blank(legacyCover, group: 1, in: cover.bare)
        let rootCode = NSMutableString(string: Self.whitespace(root.bare))
        rootCode.replaceCharacters(in: sharedRoot.range, with: shared)
        rootCode.replaceCharacters(in: cover.range, with: live)
        let sharedPresenters = [
            "Ryft/Features/Profile/ProfileAccountScope.swift",
            "Ryft/Features/Profile/ProfileAccountPresentations.swift",
            "Ryft/Features/Train/Import/ImportFlowView.swift",
            "Ryft/Features/Train/Import/ImportMapView.swift",
            "Ryft/Features/Train/Import/ImportPreviewView.swift",
            "Ryft/Features/Hydration/HydrationScanOverlay.swift",
            "Ryft/Design/SafariView.swift",
        ]
        let launch = try Self.sourceFileSlice("Ryft/App/LaunchHost.swift", startingAt: #"\bif flags\.designDirectionLatched\b"#)
        let afterFirstRun = try Self.sourceFileSlice("Ryft/App/AfterFirstRunPresenter.swift", startingAt: #"\bstruct AfterFirstRunSheets\b"#)
        let importDraft = try Self.sourceFileSlice("Ryft/Features/Train/Session/AddExerciseSheet.swift",
                                                   startingAt: #"\bif let importDraft, let onImportDraft\b"#)
        return try directionFiles() + sharedPresenters.map(DirectionSources.file) + [
            .init(path: root.path, text: rootCode as String), launch, afterFirstRun, importDraft,
        ]
    }

    private static func sourceFileSlice(_ path: String, startingAt pattern: String) throws -> DirectionSources.File {
        let file = try DirectionSources.file(path)
        let slice = try requireSlice(file, startingAt: pattern)
        return .init(path: path, text: String(repeating: "\n", count: slice.firstLine) + slice.raw)
    }

    private static func requireSlice(_ file: DirectionSources.File, startingAt pattern: String) throws -> DirectionSources.Slice {
        let slice = try DirectionSources.slice(in: file.text, startingAt: pattern)
        return try #require(slice, "Update the flag-on scan for \(file.path)")
    }

    private static func blank(_ pattern: String, group: Int = 0, in code: String) throws -> String {
        let matches = try DirectionSources.matches(pattern, in: code)
        let result = NSMutableString(string: code)
        for match in matches.reversed() {
            let range = match.range(at: group)
            result.replaceCharacters(in: range, with: whitespace(result.substring(with: range)))
        }
        return result as String
    }

    private static func whitespace(_ code: String) -> String {
        String(decoding: code.utf16.map { $0 == 10 ? $0 : 32 }, as: UTF16.self)
    }

    #if DEBUG
    @Test func previewPagesResolveToTheInventoriedDirectionTypes() throws {
        let store = DirectionScenarioStore(options: .init(), clock: .held)
        let content = store.content(.fixture(locale: Locale(identifier: "en_US_POSIX")))
        let old = try Self.oldViewTypes()
        for route in DirectionRoute.allCases {
            let name = "DirectionRoute.\(route)"
            let entry = try #require(Self.pages.first { $0.name == name }, "Add \(name) to the inventory")
            let page = route.page(content)
            let rendered = Self.activeView(in: page)
            let expected = entry.fixture ?? entry.view
            // The opaque type lists all ViewBuilder branches. Inspect the active branch as well so a swapped case fails.
            let pageType = String(describing: type(of: page))
            #expect(pageType.contains(expected), "\(name) should include \(expected)")
            #expect(String(describing: type(of: rendered)).hasPrefix(expected), "\(name) should resolve to \(expected)")
            let tokens = Set(pageType.split { !$0.isLetter && !$0.isNumber && $0 != "_" }.map(String.init))
            #expect(tokens.isDisjoint(with: old), "\(name) includes old types: \(tokens.intersection(old).sorted())")
        }
        // Live adapters, account gates and coordinator-owned presentations need an environment. The source checks cover them.
    }

    private static func activeView(in value: Any) -> Any {
        let name = String(describing: type(of: value))
        let mirror = Mirror(reflecting: value)
        if name.hasPrefix("_ConditionalContent<"), let storage = mirror.children.first?.value,
           let branch = Mirror(reflecting: storage).children.first?.value {
            return activeView(in: branch)
        }
        if name.hasPrefix("Optional<"), let child = mirror.children.first?.value {
            return activeView(in: child)
        }
        return value
    }
    #endif

    @Test func oldLookMarkdownMatchesTheInventory() throws {
        let folder = "docs/work/2026-12-17-direction-u1"
        let documented = try DirectionSources.read("\(folder)/old-look.md")
        let frames = try DirectionSources.read("\(folder)/missing-frames.md")
        let frameRows = Set(frames.components(separatedBy: "\n"))
        let old = Self.inventory.filter { $0.look == .old }
        for route in old {
            if let frame = route.frame {
                #expect(frameRows.contains("| \(frame.id) | \(frame.name) |"), "\(route.name) names an unknown Missing screens frame")
            }
        }
        // The gate's table first (old look), then the UI iOS owns.
        let header = ["| kind | route | view type | N / frame | tier |", "| --- | --- | --- | --- | --- |"]
        let system = Self.inventory.filter { $0.look == .system }
        let table = header + old.map(\.markdown).sorted()
            + ["| kind | route | iOS-owned UI |", "| --- | --- | --- |"]
            + system.map { "| \($0.kind.rawValue) | \($0.name) | \($0.view) |" }.sorted()
        let actual = documented.components(separatedBy: "\n").filter { $0.hasPrefix("|") }
        #expect(actual == table, "Replace the old-look.md table with:\n\(table.joined(separator: "\n"))")
    }
}
