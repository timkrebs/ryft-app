# Old-look routes with `app.design_direction` on
`DirectionOldLookSweepTests` renders the inventory and checks the two tables below against it (lines starting with `|`).
Tier 1 is the brief's list (N1, N2, N3, N5, N9, N10, N15, N16); "2/3" is a screen drawn in `Missing screens` (`226:2126`)
that isn't tier 1; "frame missing" keeps its current look (decision D3). The training import is old-look as a whole
(`ImportFlowView`, no frame); its exercise matcher and draft editor go with it, not with N3/N4.

## Old look (the gate's list)

| kind | route | view type | N / frame | tier |
| --- | --- | --- | --- | --- |
| deepLink | AppRoute.hydrationTag | HydrationScanOverlay | frame: none | frame missing |
| gate | Onboarding account switch: Add Apple or Google | SwiftUI Alert | frame: "Account switch" 240:3048 | 2/3 |
| gate | Profile Log out: Confirm | SwiftUI confirmationDialog | frame: none | frame missing |
| gate | Profile Log out: Uploads pending | SwiftUI confirmationDialog | frame: "Log out · Uploads pending" 240:3373 | 2/3 |
| gate | Profile Privacy: Delete account | SwiftUI Alert | frame: "Delete account" 241:2841 | 2/3 |
| gate | Profile Privacy: Withdraw consent | SwiftUI confirmationDialog | frame: "Withdraw consent" 240:3440 | 2/3 |
| notificationTap | Notification URL (AppRoute.hydrationTag) | HydrationScanOverlay | frame: none | frame missing |
| push | AddActivitySheet: Change sport | SportPicker | frame: none | frame missing |
| push | ImportFlowModel.Step.choose | ImportChooseView | frame: none | frame missing |
| push | ImportFlowModel.Step.detected | ImportDetectedView | frame: none | frame missing |
| push | ImportFlowModel.Step.map | ImportMapView | frame: none | frame missing |
| push | ImportFlowModel.Step.pick | ImportPickView | frame: none | frame missing |
| push | ImportFlowModel.Step.preview | ImportPreviewView | frame: none | frame missing |
| push | ImportFlowModel.Step.result | ImportResultView | frame: none | frame missing |
| sheet | AddExerciseSheet: Draft a custom exercise for import | CustomExerciseForm | frame: none | frame missing |
| sheet | DirectionLiveJournalPage: Discard changes | SwiftUI confirmationDialog | frame: none | frame missing |
| sheet | DirectionLiveShell log activity | AddActivitySheet | frame: none | frame missing |
| sheet | ImportFlowView: Discard setup | SwiftUI Alert | frame: none | frame missing |
| sheet | ImportFlowView: Replace import | SwiftUI Alert | frame: none | frame missing |
| sheet | ImportMapView: Edit a custom exercise draft | CustomExerciseForm | frame: none | frame missing |
| sheet | ImportMapView: Match actions | SwiftUI confirmationDialog | frame: none | frame missing |
| sheet | ImportMapView: Match an exercise | AddExerciseSheet | frame: none | frame missing |
| sheet | ImportPreviewView: Session detail | ImportSessionDetailSheet | frame: none | frame missing |
| sheet | ImportResultView: Discard saved import | SwiftUI Alert | frame: none | frame missing |
| sheet | NFCTagSetupSheet: Overwrite sticker | SwiftUI confirmationDialog | frame: none | frame missing |
| sheet | Onboarding account switch: Add sign-in method | SignInMethodsView | frame: "Profile · Sign-in methods" 240:3213 | 2/3 |
| sheet | Profile Account: Sign-in methods | SignInMethodsView | frame: "Profile · Sign-in methods" 240:3213 | 2/3 |
| sheet | Profile Advanced: Sync details | SyncDetailsView | frame: none | frame missing |
| sheet | Profile Bedtime: Per-day wake times | SleepScheduleView | frame: none | frame missing |
| sheet | Profile Bedtime: Turn off schedule | SwiftUI confirmationDialog | frame: none | frame missing |
| sheet | Profile Devices: Add a device | TrackerPickerSheet | frame: none | frame missing |
| sheet | Profile How RYFT scores: RYFT Age | AgeMethodSheet | frame: "RYFT Age · How it works" 238:3052 | 2/3 |
| sheet | Profile How RYFT scores: Recovery, Sleep or Strain | RecoveryScoreGuide | frame: none | frame missing |
| sheet | Profile Legal: Licences | LicensesView | frame: none | frame missing |
| sheet | Profile Log out: Add a sign-in method first | SignInMethodsView | frame: "Profile · Sign-in methods" 240:3213 | 2/3 |
| sheet | Profile Privacy: Export data | DataExportShareSheet | frame: "Export data · Ready" 241:3198 | 2/3 |
| system | AppRootContent incomplete configuration | MisconfiguredBuildView | frame: none | frame missing |
| system | AppRootContent restoring or waiting for the account | SplashView | frame: none | frame missing |
| system | HydrationScanCoordinator.Notice.configUnavailable | InlineMessage | frame: none | frame missing |
| system | HydrationScanCoordinator.Notice.saveFailed | InlineMessage | frame: none | frame missing |
| system | HydrationScanCoordinator.Presentation.askPortion | HydrationPortionSheet | frame: none | frame missing |
| system | HydrationScanCoordinator.Presentation.duplicate | HydrationDuplicateSheet | frame: none | frame missing |
| system | HydrationScanCoordinator.Presentation.setup | NFCTagSetupSheet | frame: none | frame missing |
| system | Profile Developer: Feature flags | FeatureFlagsDebugView | frame: none | debug |
| system | hydrationScanSurface: Drink logged | HydrationLogBanner | frame: none | frame missing |
| system | importPresentations: Import flow | ImportFlowView | frame: none | frame missing |
| system | importPresentations: Import unavailable | ImportUnavailableSheet | frame: none | frame missing |

## UI that iOS owns (not on the gate's list)

| kind | route | iOS-owned UI |
| --- | --- | --- |
| sheet | Onboarding About you: Read the body-details policy | SafariView |
| sheet | Onboarding Analytics: Read the policy | SafariView |
| sheet | Onboarding Consent: Read the policy or what changed | SafariView |
| sheet | Onboarding Sign-in: Terms or privacy policy | SafariView |
| sheet | Profile Delete account: Manage subscription | StoreKit manageSubscriptionsSheet |
| sheet | Profile Privacy or Legal: Read the policy | SafariView |
| system | ImportFlowView: Pick a file | UIDocumentPickerViewController |
| system | Onboarding Apple Health: Authorize HealthKit | HealthKit authorization |
| system | Onboarding Direct tracker: Authorize provider | ASWebAuthenticationSession |
| system | Onboarding Notifications: Allow | iOS notification authorization |
| system | Onboarding Sign-in or add a method: Continue with Apple | AuthenticationServices Apple sign-in |
| system | Onboarding Sign-in or add a method: Continue with Google | ASWebAuthenticationSession |
| system | Profile Notifications: Allow | iOS notification authorization |
