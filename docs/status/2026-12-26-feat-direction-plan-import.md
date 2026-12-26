# Training plans and contextual Plus offers · 2026-12-26

Branch feat/direction-plan-import

## Done

- Added local UTF-8 plan parsing, column review, local matches, per-position correction, custom exercises, free alternatives, target validation and a shared repeating-week editor. The existing library handles the exercise queue, online plan save, separate enrollment and workout start. The general CSV does not produce session history.
- Added a user-selected account-bound draft checkpoint in the existing Train store. Reopening offers continuation without launching a request. Sensitive files stay out of the checkpoint.
- Four contextual purchase previews use one presentation and retain the editor underneath. Each displays its proposal separately. The live adapter uses PlusStore and returns no released feature for any of the four actions. The preview has no StoreKit transactions.
- Compared simulator captures against both local HTML references. The prototype checks passed, including 27 templates and four sets of purchase, cancellation and free paths. Debug entry uses -RyftDirection 1 -DirectionPlanStudio and optional -PlanPlus or -PlanScene generate, review, replace or adapt.
- Xcode debug simulator build, make lint, 440 cases in 25 targeted suites, 9 UI tests on iOS 27.3. Nine existing StoreKit session tests passed separately on the integrated main commit 5443e442. No manual target or capability edits.
- Follow-up after CI on 46c13506. Replaced system symbols with Direction icons, applied directionPresented to the four presentations, used the standard reduceMotion guard and moved legal links to the live adapter. All 51 tests across seven focused suites passed locally, including the graph release test. All nine simulator tests passed again. On the compact viewport the native type and controls require scrolling to see both footer actions.
- Evidence by case in docs/work/2026-12-26-plan-import/Planimport.csv and Kaufmomente.csv. The simulator recordings and comparison are retained outside Git.

## Open

- Verify file-provider cancellation and cloud reads, account-specific exercise and plan writes, retry after a partial save, offline recovery, enrollment and first workout on a device. Exercise targets remain required. The initial editor creates a new repeating plan or separate copy and never replaces an existing plan by name.
- Verify VoiceOver, Reduce Motion and process restoration on a device. The weekly redistribution demonstration only edits a preview draft. A calendar-specific service with revision and completed-session protection is still needed.
- The previous main suite had 18 reproducible legacy layout assertions on iOS 27.3. These were identical on 4f091fa1 and the integrated tree. They were not changed here.

## Blocked on platform, Apple or owner

- See docs/API_REQUESTS.md for service contracts, training-specific access, authorization, consent and response validation. No real Pli request, offer or purchase for these services until confirmed. The existing StoreKit session tests do not replace sandbox device approval.
