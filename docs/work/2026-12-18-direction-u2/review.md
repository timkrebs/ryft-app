# U2 review (2026-12-18)

## Lead's simulator run (before the review)
| finding | where | fixed by |
| --- | --- | --- |
| "Aktivität erfassen" truncated at AX5 German | DirectionCoverHeader | fix 1 (wraps) |
| Splash accessibility element covered the page; caption 370 pt off | DirectionSplash | fix 1 + lead (split layout) |
| Sign-in methods log-out prompt never showed in the hosted test | ProfileAccountScope | fix 1 (one route drives the sheet) |
| Confirm-sheet title and grabber blurred (iOS 26+ top scroll-edge effect) | DirectionConfirmSheet | fix 2 + pixel test |
| Add activity captures blank (2800 pt window) | DirectionActivityLayoutTests | fix 2 |
| "32 min." / "16 hrs" instead of "32 min" / "16 h" | DirectionActivityFields | fix 3 + en/de test |
| Grey box behind the picker's search icon | DirectionSportPicker | fix 3 + pixel test |

## Codex adversarial review (uncommitted tree)
| # | severity | class | finding | outcome |
| --- | --- | --- | --- | --- |
| 1 | blocker | — | capture fallback paths pointed at this Mac | removed (lead's temporary lines) |
| 2 | should-fix | 7 flags | "Log in Train" started a workout with `train.enabled` off | fixed; `disablingTrainBlocksRetainedActionsAndAllowsManualStrength`, `retainedTrainActionIsBlockedDuringAccountExit` |
| 3 | should-fix | 2 stale | draft aging past 14 days across midnight kept Save on, refused silently | fixed; `openDraftRevalidatesOnTickAndOnStaleSave` |
| 4 | should-fix | 5/6 queue | plain Log out didn't recheck unsent items at the tap | fixed; `plainLogOutRechecksUploadsAndPresentsTheNewCount` |
| 5 | should-fix | 10 copy | "0 min (next day)" with an end before the start | fixed; `nextDayRequiresTheFollowingCalendarDayInDisplayAndVoiceOver` |
| 6 | should-fix | 10 | search with a family filter hid the chips | fixed (search spans families, as 253:3429); `searchSpansFamiliesAndOnlyOffersOtherForTrueMisses` |
| 7 | should-fix | 10 | measured distance below 4.5:1 | fixed; `measuredDistanceHasReadableLabelAndValue` |
| 8 | nit | 10 | German "fehlt" for two settings | fixed (plural); `missingListUsesThePageLanguageAndNeverShowsValues` |

Clean per the review: account switch, failure paths, once only, flag-off paths, pending uploads at presentation,
Splash timing and barrier, secrets.

## Residuals (not fixed)
- Measured distance field now reads like an editable one (the frame greys it); the state has no route with Direction on.
- Flag-off `AddActivitySheet` has the same "Log in Train" loophole as #2 (flag-off path left as it is).
- The strain footer under Notes is kept from the existing sheet; the frame doesn't show it (owner's call).
