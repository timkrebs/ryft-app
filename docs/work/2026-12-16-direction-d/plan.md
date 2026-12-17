# Direction package D: RYFT Age, What's new, the remaining Profile pages, Fuel and Plus as "Coming soon"

Brief: head architect, 2026-12-16 (scope rows 8, 9 and 10 of `docs/work/2026-12-10-beta-scope/scope.md`, as amended on
2026-12-15). Worktree `.worktrees/direction-d`, branch `feat/direction-d`, from `origin/main` `c1d981ff` (this includes
#249, round 4, and #250, S). **Device first: nothing is committed until the owner has tested it on his iPhone.**

Running in parallel, and not to be touched: `direction-ab` (onboarding, Today), `direction-s` (sync banner, pull to
refresh) and `direction-c` (Train, check-in, journal, no-device Today). This package leaves Today, Train, the onboarding
and the sync banner alone. Training `138:1338` and Journal `138:1374` belong to C.

**The rule:** every screen is its frame, 1:1. There are two exceptions: (1) a state the law requires; (2) a rare-case
screen, such as an error, built from existing components. "Coming soon" on Fuel and Plus is the owner's rule, not an
exception.

## Decisions (lead)
- **Fuel's numbers.** Frame `116:1024` is built 1:1, but nothing is fetched, so no value is served. Every value shows
  the honest empty state ("—", empty bars, no food lines or kcal pills) instead of Figma's sample numbers. The brief's
  check 3 says "never sample numbers", and this applies it to Fuel. The shortcut tiles and meal rows don't act. The
  loading frame `137:1342` and the empty frame `144:2882` aren't reachable, because nothing loads and nothing can be
  logged.
- **Plus.** Frame `134:1505` holds no user data: its copy and "Price at launch" are static. Continue and Restore don't
  run, and StoreKit isn't touched. The loading-prices frame `144:2739` isn't reachable, because no price is fetched.
- **What's new.** The source is bundled release notes per marketing version (highlights and release month), plus
  `AppInfo` for the version and build (G12: no remote feed). "Seen" is stored once per build on the install, not per
  account, so an account switch shows nothing of the previous account. The sheet's mount on Today is left to the head
  architect's next brief, because round 4 owns Today.
- **RYFT Age.** Built from `RyftAgeViewModel`'s presentation of `GET /v1/age`, with no countdown (owner, 2026-12-14). In
  place of "Next update in 6 days" it shows "As of <window.to>" in the header, which the frame already draws (data map
  3.1). The ruler uses the model's `interval`.

## Tickets (one Codex task each, in this order)
| # | Ticket | Acceptance | Classes |
|---|---|---|---|
| D1 | Profile root `134:1268`, More `134:1384` and loading `144:2569`; the resource pages What's new `138:1667`, How RYFT scores `138:1698`, Help and feedback `138:1769`, Legal `138:1827` and Advanced `144:3458`; Apple Health `138:1576` "RYFT writes" | No live page shows "Not connected yet" or a sample value; every row has a source or a working action | 3, 7, 8, 10 |
| D2 | Re-check the live pages against their frames: Body `138:1122`, Goal `138:1175`, Account `138:1217`, Notifications `138:1261`, Units `138:1306`, Bedtime `138:1425`, Devices `138:1508`, Privacy `138:1623`. Pin the values against the flag-off app | Body values and notification toggles are the same in both apps; withdrawal, deletion, the analytics opt-out, crash reports and export can be reached and work | 1, 2, 3, 6, 7, 10 |
| D3 | RYFT Age `134:1165`, loading `144:2054`, reached from Health. Locked, limited and unavailable states as API.md; a 404 without a code hides it; consent D336 | Age's years and delta are the same in both apps; a 404 hides the entry | 1, 2, 3, 6, 7, 10 |
| D4 | What's new: the Profile page (D1's source) and the announcement sheet `157:1948`/`157:2265` as a view with its input, once per build | Seen-once-per-build test; nothing mounted on Today | 3, 10 |
| D5 | Fuel `116:1024`/`148:1864` and Plus `134:1505` as "Coming soon" | No nutrition, Plus or StoreKit call (a stub records none); the Fuel tab keeps its tag | 4, 7, 10 |

## Risks
- Shared files with parallel packages: `Direction.xcstrings`, `DirectionLiveRoot.swift`, `DirectionAppShell.swift`.
  Only small, local edits, so a later merge keeps both sides.
- The disk has 60 GB free. Each build goes into `build/DerivedData`.
- There is one local Xcode build at a time across sessions, so before every build run `pgrep -x xcodebuild`.
