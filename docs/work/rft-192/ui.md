# RFT-192 The first run: UI spec (T0)

For the ios-developer and the Codex drafts of T1 to T6. Seeded from draft #145's `ui.md` (`origin/feat/first-run`,
`docs/work/2026-11-23-first-run/ui.md`, reviewed once) and cut to what `plan.md` (D1 to D5) asks for. Gap numbers are the
audit's (`docs/work/2026-11-23-first-run/audit.md` §3). Spec only: no Swift, no catalog change.

Dark only (ADR 0016): every colour is a one-value asset, so "dark and light" is answered by dark; previews are dark.
Every colour, size and gap below is a `Theme` token, an existing `*Spec` constant, or one named here for its own `*Spec`.
No teal, no Volt anywhere in this spec (teal is recovery; Volt is the one marked thing). Copy is RYFT's own, English; the
localization-editor (ticket L) adds German. Strings that will run long in German are marked **[DE long]**.

## 0. What changes against #145

| #145 said | RFT-192 says | Why |
| --- | --- | --- |
| The count never grows: one reserved slot for tracker setup in every path (lead decision 5) | **The count grows by one after "What do you wear?"** when a picked tracker needs its own app. The honest count shows from then on (§1.4) | plan.md, Risks; no phantom step for the many who never see it |
| Notification step on every account iOS hasn't asked, whatever `push.enabled` says (D4); three examples | **Only while `push.enabled`**, iOS `notDetermined`, not demo (plan D5). **One example**, the morning notification | The brief narrows it; with one example `NotificationPrimerExample.choose` goes |
| Splash: 1 s on the first run, a second caption at 5 s | **1.5 s, first run only, one caption** | T4 |
| The Health primer was rewritten (ten kinds of data, new footnote) | **One point is added**; the rest of the screen stays | T2; H2/H3 own the groups |
| `PushPrePromptCard` stays beside a separate step | **One primer view, two homes** (§4.5) | T5 |

## 1. Step indicator (gap 3, T3)

**Purpose.** Say how far along the first run is, so six to eight screens never feel endless. Not decoration, not a brand
moment. **Hierarchy:** the title first, the rule second. Quiet, small, always in the same place.

### 1.1 Layout

```
[lock-up row, 40]                  WordmarkLockup, as today
   12
[▬ ▬ ▬ ▬ ▬ ▬ ▬]  Step 6 of 7        segments left, caption right, one line
   20
Title                               ScreenHeaderTitle
```

New `FirstRunStepRule` in `Ryft/Design/FirstRunStepRule.swift`, **ported unchanged from `origin/feat/first-run`**
(reviewed: file, `FirstRunStepRuleSpec`, previews). Built on `StepRuleSpec`; it does not replace `StepRule` (the training
import's).

| Part | Value |
| --- | --- |
| Segments | `count` capsules, 3 high (`StepRuleSpec.height`), 4 apart (`StepRuleSpec.spacing`), sharing the row's width |
| Ink | `Theme.textPrimary` at 55 % done, 100 % current, 16 % to come (`StepRuleSpec.opacity(index:step:)`) |
| Caption | `.ryft(.caption)`, `monospacedDigit`, `Theme.textTertiary`, one line (`fixedSize`), 12 right of the segments |
| Gaps | lock-up row to rule 12 (`topGap`); rule to title 20 (`titleGap`, 4 less than the 24 of a screen without it) |
| Colour, motion | No teal, no Volt, no metric colour, no animation of its own. The screen cross-fades (`Theme.Motion.quick`, 250 ms; at once under Reduce Motion) and the rule comes with it |

`OnboardingScreen` gains `progress: FirstRunProgress? = nil` (`step`, `count`). With a value and `showsLockup` true it draws
the rule under the lock-up (the lock-up's bottom padding becomes 12, the rule's 20). `HealthPermissionScreen`,
`AnalyticsOptInStepView`, the notification step and `TrackerSetupStepView` do the same in their own frames.

### 1.2 What it counts (this account's steps only)

In screen order: **invite** (only while the platform's gate applies) → **consent** → **about you** → **wear** (only with
`devices.setup`) → **analytics question** (only while `showsAnalyticsStep`) → **Apple Health** (only while the intro is
due) → **notifications** (only per §4.3) → **tracker setup** (only with `devices.setup`, and only for a picked tracker
that needs its own app). A step this account never sees is not counted. Welcome, the splash, the account-hint sheet and
iOS's own sheets are not steps. Today is the destination, not a step.

| Account (gate on, `devices.setup` on, analytics question on, `push.enabled` on) | M |
| --- | --- |
| Apple Watch, or no device, or "Just my iPhone" | 7 |
| A tracker with its own app (Garmin) | 7 until it is picked, then **8** |
| Invite gate off | one fewer |
| `devices.setup` off (no wear, no tracker setup) | 6 |
| `push.enabled` off, demo, or iOS already asked | one fewer |
| An account with consent and a birth year already saved | only what is still missing |

### 1.3 States

| State | Trigger | Draws |
| --- | --- | --- |
| Shown | `count >= 2` on a first-run, full-screen step | segments and "Step n of m" |
| One step | `count < 2` | nothing |
| Not in the run | a sheet shown later (`.presentedRoot()`: a gate after the first run, tracker setup opened from Today), demo, `!isFirstRun` | nothing: the screen gets `progress: nil`. **Never derived from `showsLockup`**: tracker setup draws its lock-up in the Today sheet too |
| AX1 and up | `isAccessibilitySize` | the caption goes under the segments, 6 below (`stackedGap`) |
| Stale index | n > m | clamped to `1...m` |

### 1.4 When M grows (a Garmin pick)

The plan is computed from the same rules that route the screens (`OnboardingCoordinator.isDue`, Codex r1 finding 3).
A step whose screen was shown or answered keeps its slot. Steps not reached yet come and go with their rules: a rollout
flag that turns on adds its step in screen order, and one that turns off before its screen removes it. Picking a tracker
with its own app in "What do you wear?" and tapping Continue adds `trackerSetup` at the end.

- The next screen simply reads the new count: "Step 5 of 8" where it would have read "Step 5 of 7". One more segment
  appears at the right end, drawn at once with the screen. No "one more step" note, no animation, no announcement: the
  label on each screen is true when it shows. Screens already passed are not revisited.
- If tracker setup then stops being due before it shows, it leaves the count, so the last screen shown is "Step 7 of 7".
- A relaunch mid-run starts with nothing shown: it counts what is still missing and counts from 1 again, of what remains.
- The direct-connection sub-screen of "What do you wear?" keeps the wear step's own n and m.

### 1.5 VoiceOver, Dynamic Type, identifiers

- One element, label **"Step 6 of 7"** (existing catalog string `Step %lld of %lld`), identifier `firstRun.stepRule`. The
  lock-up stays hidden; the order is **title (heading), "Step 6 of 7", lead, content**: the title carries
  `accessibilitySortPriority` over the rule, because the title says where you are and the count adds to it. Screen
  order and reading order differ by one element, on purpose.
- Dynamic Type: the caption never wraps and goes under the segments from AX1; the 3 pt segments never scale. At M = 8 on
  a 375 pt screen a segment is about 30 pt wide beside the caption; below that width the AX layout applies anyway.
- Reduce Motion: nothing animates in it.

**Tests (pure, `FirstRunPlan`):** Apple Watch, Garmin, no device, each with the invite gate on and off; `devices.setup`
off; M never decreases across answers and deferrals; an answered step keeps its index; `including(.trackerSetup)` inserts
last and never before a passed step; `progress` is nil for a step outside the plan and for M < 2; demo and sheet pass nil.

**Previews:** `FirstRunStepRule` 3 of 7, 1 of 6, 8 of 8, one step (nothing), AX3, AX5; `OnboardingScreen` (About you)
with `progress` 3 of 7, at default size and AX3; the same screen with `progress: nil` (sheet); Health primer with 5 of 7.

## 2. Apple Health primer, one new point (gap 2, T2)

**Purpose.** Tell the person what iOS shows next, in words they can match, and that **Turn On All** is the one tap RYFT
needs: HealthKit never says which read types were refused, so this screen is the only place to prevent a partial grant.
**Hierarchy:** title, lead, the points, Continue. The screen stays as it is, plus the step rule (§1.1: lock-up, 12, rule,
20, the mark) and one point.

The card's points, in order (`GroupedCard` of `OnboardingPoint`s):

| # | Glyph | Title | Text |
| --- | --- | --- | --- |
| 1 | `waveform.path.ecg` | What RYFT reads | **Unchanged**, including "RYFT writes nothing to Apple Health unless you turn on saving strength workouts." (lead decision on #145: keep it) |
| 2 | `server.rack` | Where it goes | Unchanged |
| 3 | `hand.raised` | You decide | **Edited**: the sentence "Choose the data types on the next screen." goes, because point 4 now says what to do there |
| 4 | `switch.2` | On the next screen | **New** (below) |

Point 4 is last so it sits next to Continue. **No screenshot or drawing of iOS's sheet**: the point describes it in words.

| Element | English |
| --- | --- |
| Point 3 title (unchanged) | You decide |
| Point 3 text (edited) | You can change them later in the Health app, and delete your account and data in Profile. |
| Point 4 title | On the next screen |
| Point 4 text | iOS lists the data types RYFT can read. Tap Turn On All. If you switch any off, some scores stay empty, and RYFT can't see which ones you refused. **[DE long]** |

"Turn On All" is the iOS button's own name, so it is kept verbatim even in German (the localization-editor checks it against
the German sheet). It goes on the device checklist: confirm the name and that the sheet lists the data on iOS 27.

**States.** Unchanged (ready; busy while the sheet is up, "Not now" disabled). "Not now" no longer brings up iOS's sheet
(T1, D1); the screen says nothing about that: the way back is on Today (§3).

**VoiceOver.** Title (heading), "Step 5 of 7", lead, the four points (each one element: title, then text), Privacy Policy
(link), Continue, Not now. **AX3:** `OnboardingPoint` stacks the glyph above its title already; the pinned bar stays.
**Identifier:** point 4 `health.nextScreen`; existing `health.continue`, `health.notNow`, `health.privacy`.
**Previews:** the screen at default size and AX3 (existing), plus with the step rule.

## 3. Today after "Not now": the way back (gap 1, T1, plan D2)

**Purpose.** "Not now" really skips (iOS was never asked). Today says so and offers the one action that asks iOS. This is
`HealthAccessHint`'s **declined** variant; the existing **asked, no data** variant ("No Health data yet", "Open Health")
is unchanged. **Hierarchy:** the title, then the sentence, then the pill.

| Variant | Trigger | Title | Action |
| --- | --- | --- | --- |
| Asked, no data (existing) | iOS was asked, nothing arrived | No Health data yet | `PillButton` "Open Health", `.secondary` |
| **Declined (new)** | `healthIntroDeclined` | **Apple Health isn't connected** | `PillButton` "Connect Apple Health", the primary style |

Declined layout: the same `Card` in the same slot of Today, `VStack` 12. `Label` (`heart.text.square`, `.ryft(.headline)`,
`textPrimary`); the sentence in `.ryft(.callout)`, `textSecondary`; the pill, full width. **No Open Health** here: the Health
app doesn't list RYFT until iOS has asked. The pill is primary, unlike the existing variant's outline, because it is the
card's one decision and it asks iOS (the other leaves RYFT). Nothing teal, no Volt.

| Element | English |
| --- | --- |
| Title | Apple Health isn't connected |
| Sentence | Connect it and tap Turn On All when iOS lists what RYFT can read; until then there is nothing to score. **[DE long]** |
| Button | Connect Apple Health (existing string) |
| Button hint (VoiceOver) | iOS asks next (shared with §4) |

**States.**

| State | Trigger | Look |
| --- | --- | --- |
| Declined | `healthIntroDeclined` | the card above |
| Asking | the pill tapped, iOS's sheet is up | the pill is busy (title stays); once; nothing else on the card changes |
| Answered | the sheet closed | the declined flag is cleared (D1), bootstrap runs, the card goes. If data has not arrived, Today shows what it shows for a first import; the "No Health data yet" card comes only after a sync finds nothing |
| Allow access in Profile | cleared there | the card goes, as above |

**VoiceOver.** The card is a container: title (heading), sentence, "Connect Apple Health, button, iOS asks next".
**AX3:** the card grows; the pill grows with its title; nothing truncates.
**Identifiers:** `health.declined` (card), `health.connect` (button); existing `health.openHealth`.
**Previews:** declined at default size and AX3, declined busy, and the existing hint beside it, as `Card`s on `background`.

## 4. The notification step (gap 4, T5)

**Purpose.** Before iOS asks, show one concrete example of what RYFT would send, so the person decides knowing what they'd
get. **Hierarchy:** the lock-screen mock, then the title and lead (above it on the page), then Continue. One decision on
the screen.

### 4.1 Layout

A full first-run screen, after Apple Health and before tracker setup (the plan's order). `OnboardingScreen` with the step
rule, as the other steps; pinned bar like About you's.

| # | Element | Component and tokens |
| --- | --- | --- |
| 1 | Lock-up row, step rule | as §1 |
| 2 | Title, lead | `ScreenHeaderTitle`; lead `.ryft(.body)` `textSecondary`, 12 below |
| 3 | **The mock**, 24 under the lead | `LockScreenMock(.phone)`: a `surface` phone with a 16 % `textPrimary` outline, top radius 36; clock (date `.ryft(.callout)` `textSecondary`, time Light 56 `textPrimary`); one notification card (`surfaceRaised`, radius `neutralTileRadius`, 14 inside; app tile 38 with the mark; title `.ryft(.button)` `textPrimary`; message and "now" `.ryft(.callout)` / `.ryft(.caption)` in `textSecondary`: `textTertiary` fails on `surfaceRaised`); two ghost bars; the bottom 28 % fades into the screen |
| 4 | Caption, 12 under the mock | `.ryft(.caption)`, `textTertiary` |
| 5 | Actions, pinned | `PillButton` **Continue** (busy while iOS's prompt is up; the title stays); `LaterButton` **Not now** |

`LockScreenMock` is **ported unchanged from `origin/feat/first-run`** (`Ryft/Design/LockScreenMock.swift`, with its
`LockScreenMockSpec` and previews). It owns no copy: the caller passes finished, localised strings. It is neutral, so it
reads as an example, not as a score.

### 4.2 The example and its copy

The mock shows the **morning notification** only. The lock-screen rule holds
(`docs/work/2026-11-22-notifications/ui.md` §1.3 and §5): **no health value, no habit name, no count in the title or the
message**; a test asserts no digit in either string.

| Element | English |
| --- | --- |
| Screen title | Hear from RYFT when it matters **[DE long]** |
| Lead | RYFT can tell you when your morning score is ready, and when your data stops syncing. You choose which in Profile. **[DE long]** |
| Notification title | Your morning score is ready |
| Notification message | Open RYFT to see how you recovered overnight. |
| Time label | now |
| Clock | 7:30, formatted from a `Date` for the locale |
| Caption | An example. What your lock screen shows follows your iOS setting for previews. Change what RYFT sends in Profile → Notifications. **[DE long]** |
| Mock, VoiceOver | Example notification from RYFT. Your morning score is ready. Open RYFT to see how you recovered overnight. |

The platform's `MORNING_SCORE_TITLE` may still carry the score until the contract call in notifications `ui.md` §10 (call
4) is settled. The lead kept this example (decision 1 on #145): it is what a locked phone shows by default. The caption says
the lock screen follows the iOS setting.

### 4.3 When it shows

`push.enabled && !demo && authorizationStatus == .notDetermined && !primerAnswered(account)`, after the Apple Health
step has been answered. `provisional`, `authorized` and `denied` skip it, uncounted. `primerAnswered` is one per-account
flag set by either answer, so "Not now" does not bring the step back on the next launch. With `push.enabled` off the step
does not exist and the plan counts one fewer; nothing in the first run asks about notifications.

### 4.4 States and actions

| State | Trigger | Look | Action |
| --- | --- | --- | --- |
| Ready | the step shows | §4.1 | none |
| **Continue** | tap | the pill goes busy while iOS's prompt is up, "Not now" disabled; then the next step | `PushRegistrar.accept()` (the system prompt, then APNs if allowed); marks the primer answered |
| **Not now** | tap | the next step at once | `PushRegistrar.dismissPrompt()` (the existing dismissal: count 1, with its date); **never `requestAuthorization`** (a hosted test asserts zero calls); marks the primer answered |
| Prompt refused or fails | `accept()` returns not allowed or throws | the step goes on; nothing nags, no banner (it can't be fixed here). Profile → Notifications shows its `denied` notice and "Open Settings" | none |

**VoiceOver.** Title (heading), "Step 6 of 7", lead, the mock as **one element** (its label above; clock and bars hidden),
caption, Continue (hint **"iOS asks next"**), Not now.
**Dynamic Type.** To AX2 the phone as drawn. **From AX3 the mock is the notification card alone** (`compactFrom`), its tile
above the words so they keep the card's width: a phone frame at AX3 would be taller than the screen. The pinned bar stays.
**Reduce Motion.** The mock has no motion; the screen cross-fade is instant.
**Identifiers:** `notifications.example`, `notifications.continue`, `notifications.notNow`.
**Previews (dark):** the step; busy; AX3 (card alone); AX5; with `progress` 6 of 8.

### 4.5 One primer, and nobody asked twice

There is one primer view, **`NotificationPrimer(style:)`**, in two homes:

| Home | Style | Contents |
| --- | --- | --- |
| The first-run step (§4.1) | `.screen` in `OnboardingScreen` | title, lead, `LockScreenMock(.phone)`, caption, pinned actions |
| **Today, the second chance** | `.card` in a `Card` | `Label` (`bell.badge`, `.ryft(.headline)`) with the same screen title; `LockScreenMock(.card)`, the notification alone; the same caption; `PillButton` **Continue**; `LaterButton` **Not now**, 4 below |

Both use one model (the answer logic of §4.4), one set of strings and one example; the card adds no copy of its own.

- **`PushPrePromptCard` is removed**, with `PushAskButtons` if nothing else uses it. Today shows `NotificationPrimer(.card)`
  where the card sat, under the same conditions as now (`push.enabled`, after the first sync, iOS `notDetermined`, not on top
  of the coach marks). A UI test that tapped `push.allow` now taps `push.continue` (identifiers `push.continue`,
  `push.notNow`, card `push.prePrompt`).
- **The first import's question goes.** Remove it from `ImportCard`: the block "Tell me when my first scores are ready",
  `asksForPush`, `enablePush`, `dismissPush`, `TodayViewModel.showsImportPushPrompt` and `PushRegistrar.showsImportPrompt`.
  The card is about progress, with no decision in it.
- **Nobody is asked twice in one run.** The step's "Not now" is the existing dismissal (count 1, dated), so the Today
  card does not show again until 14 days later (the 14-day return that exists); Continue leaves iOS determined, so the
  card never shows. The card only comes before that for an account that finished its first run on an older build and was
  never asked. Today is not on screen before the first run's steps end, so the two homes never overlap.
- **Profile → Notifications** is the way back with `push.enabled` on or off; its page is unchanged.

## 5. Tracker setup: one decision (gap 6, T6)

**Purpose.** Tell a person whose tracker has its own app what to switch on so its data reaches Apple Health, and that the
first sync is already running, so this is not a gate. **Hierarchy:** title, the lead, the open card, then Done.

| # | Element | Change |
| --- | --- | --- |
| 1 | Lock-up, step rule, title ("Set up your tracker" / "…trackers") | the rule is new, and only in the first run (the sheet from Today passes `progress: nil`) |
| 2 | **Lead** | new copy, below, replaces "A few minutes now saves a silent week of missing data." |
| 3 | The cards (first open, others collapsed) | unchanged |
| 4 | **Check sync** | from an outline pill to a **text action**: `Button { openCheck() }.ryftLink()` under the cards, 12 below, same identifier `trackerSetup.checkSync`. Opened, its result shows inline with its own "Check again" (unchanged), and the link goes, as the pill did |
| 5 | Actions, pinned | **Done**, the one pill (confirm glyph); `LaterButton` "Show me again later" (unchanged) |

**Lead.** A pure `TrackerSetupLead.choose(syncRuns:)`. `syncRuns` is true when the intro was answered with a request (not
declined) and consent holds: exactly when bootstrap observes and syncs.

| `syncRuns` | English |
| --- | --- |
| true | Your first sync is already running. These steps make sure your tracker's data reaches Apple Health. **[DE long]** |
| false (Health "Not now", or consent deferred) | These steps make sure your tracker's data reaches Apple Health, so RYFT has something to read. |

The first sentence is only said when it is true; the screen is also reached after "Not now".

**States.** One tracker (its card open); several (the first open, the others collapsed, each with its own "Later"); check
closed; check open with a result; Done and "Show me again later" both lead to Today. **VoiceOver:** title, "Step 8 of 8",
lead, the cards as today, "Check sync" (link), Done, Show me again later. **AX3:** the card scrolls, the link wraps with a
44 pt hit area, the actions stay pinned. **Reduce Motion:** the card's expand and the check result appear without animation.
**Identifiers:** `trackerSetup.lead` (new), existing `trackerSetup.checkSync`, `trackerSetup.done`, `trackerSetup.later`.
**Previews:** Garmin with both leads; Garmin and Oura; check open; AX3; first run with `progress` 8 of 8.

## 6. Splash caption (gap 8, T4)

Today "Checking your account…" shows after 3 s for every wait. The first run waits for the platform up to `checkTimeout`
(10 s), so 3 s is late.

| Wait | Caption appears after |
| --- | --- |
| Restoring a session (`.restoring`) | **3 s**, unchanged (`SplashSpec.captionDelay`) |
| The first run's wait (`holdsFirstRun`) | **1.5 s** (`SplashSpec.firstRunCaptionDelay`, new) |

- Same sentence, same string, **no second caption, no count, no spinner**: RYFT cannot back a count, because the wait
  ends by an answer or the timeout and nothing says which. If the wait ends before 1.5 s the caption never shows.
- Style as now: `.ryft(.label)`, `textSecondary`, 50 below the mark's centre, faded in with `Theme.Motion.quick`, at once
  under Reduce Motion; VoiceOver announces it when it appears. The mark does not move.
- `SplashView` takes `firstRun: Bool`; the root passes `true` only in `.signedIn where onboarding.holdsFirstRun`. The
  wait is the environment's clock (`env.clock.sleep`), so the test decides when it ends. The splash shows no step rule: it
  is not a step.
- **Identifier:** existing `splash.caption`. **Previews:** the existing two, plus a first-run one with the caption shown.

## 7. Strings

New (key text exactly as in code; the mock's VoiceOver label is a format with two `%@`):

| Where | Key |
| --- | --- |
| Health primer, point 3 text | You can change them later in the Health app, and delete your account and data in Profile. |
| Health primer, point 4 title | On the next screen |
| Health primer, point 4 text | iOS lists the data types RYFT can read. Tap Turn On All. If you switch any off, some scores stay empty, and RYFT can't see which ones you refused. |
| Declined hint, title | Apple Health isn't connected |
| Declined hint, sentence | Connect it and tap Turn On All when iOS lists what RYFT can read; until then there is nothing to score. |
| Hint on Continue and Connect | iOS asks next |
| Notification step, title | Hear from RYFT when it matters |
| Notification step, lead | RYFT can tell you when your morning score is ready, and when your data stops syncing. You choose which in Profile. |
| Example title | Your morning score is ready |
| Example message | Open RYFT to see how you recovered overnight. |
| Example time label | now |
| Caption | An example. What your lock screen shows follows your iOS setting for previews. Change what RYFT sends in Profile → Notifications. |
| Mock, VoiceOver | Example notification from RYFT. %@. %@ |
| Tracker setup lead, sync running | Your first sync is already running. These steps make sure your tracker's data reaches Apple Health. |
| Tracker setup lead, otherwise | These steps make sure your tracker's data reaches Apple Health, so RYFT has something to read. |

Reused as they are:
`Step %lld of %lld`, `Continue`, `Not now`, `Connect Apple Health`, `Check sync`, `Done`, `Show me again later`,
`Checking your account…`. Retired (the localization-editor removes them once the code stops using them):
"Tell me when my first scores are ready", "Get your recovery each morning", "A few minutes now saves a silent week of
missing data.", the old "You decide" text, and "Allow" if nothing else uses it.

## 8. Open points for the lead

1. **"Turn On All"** is from memory of the iOS sheet. Verify its name and where it sits on a device with iOS 27 before the
   strings are final (STATUS, Needs you). If the sheet has none, the sentences in §2 and §3 change.
2. **The morning example's title** versus the platform's `MORNING_SCORE_TITLE` (§4.2) stays the open contract call.
3. **Step results (T7)** are not shown to the person and need nothing from this spec.
