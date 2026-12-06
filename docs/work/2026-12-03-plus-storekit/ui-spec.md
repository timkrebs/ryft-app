# RFT-144 steps 2 and 3: RYFT Plus, the introduction and the Profile slot (UI spec)

Tickets: 2 (`feat/plus-intro`, the introduction sheet and the teaser row) and 3 (`feat/plus-profile`, the Profile slot, the
Account line, the delete alert). Written for the ios-developer and the localization-editor. No Swift here.
Inputs: `plan.md` (13.7, invariant 5), `design.md` (`PlusState`, `PlusFailure`, `PlusProduct`, `PlusPeriod`), the wire `Plus`
(`active`, `source`, `product`, `expires_at`, `will_renew`, `in_grace`, `environment`), `BriefCard` and `NoteBlock` from
`origin/feat/coach-brief-card` (the `note` slot), and the existing `Design/` components.

**Caveat.** The mockup canvas "RYFT · Coach", artboard `coach/plus-intro`, could not be opened in this session. This spec is
designed from the rules in the brief, the brand board and the existing components. Compare it with the artboard before
building and let the artboard win on spacing and wording where they differ; the structure and the state rules should hold.

**Two house rules that differ from the brief's wording.**
- The app is **dark only** (ADR 0016): there is no light variant to specify. Tokens are single-valued. Previews are dark; a
  light preview is optional and only as files are touched.
- `CLAUDE.md` in this worktree says **English and German** (every string with both). The `ryft-app-conventions` skill still says
  English only; it has drifted. This spec follows `CLAUDE.md`: section C carries both languages.

---

## 0. Principles applied

1. Numbers first. In the sheet the first thing the eye lands on is the example note with its numbers, then what Plus adds,
   then the price. AI wording and the pitch come after the numbers.
2. One quiet entrance in each of two places only (invariant 5): the teaser row in the brief card's note slot, and the Profile
   slot. Nothing in the tab bar, nothing after onboarding, nothing modal on its own, no blur or locked content anywhere.
3. Honest uncertainty: loading is an outline, never a spinner; a purchase that is done but not yet confirmed says
   "Activating Plus…" and never shows Plus as on; stale shows its date.
4. "Not now" has the weight of the purchase control (plan 13.7). Both are outline controls with the same stroke, ink and width;
   neither is filled and there is no Volt on the sheet.
5. Wellness words only. Descriptive ("above your usual"), no risk, injury, diagnosis, streaks, counters, badges or guilt.
6. No price, currency or period in a string. Name, price and period come from StoreKit through the format strings in C.

---

# A. The Plus introduction (a sheet)

## A1. Purpose and entrances

Purpose: show what the coach's note looks like with a clearly marked example, say what Plus adds and what it doesn't yet, and
let the user subscribe, restore, or leave, with the terms visible before anything is bought.

Entrances (only these two):
1. **The teaser row** in the brief card's note slot on Today (A2). Free users who have not yet seen the introduction.
2. **Profile → RYFT Plus → "See what Plus adds"** (B3).

Never: after onboarding or sign-in, on launch, on a tab change, on a locked feature, on a push notification, after a purchase
fails elsewhere, or by any timer. The sheet never opens by itself, including when an Ask to Buy approval arrives later.

"Seen": the introduction counts as seen when it is dismissed by **Not now, Done, the Close circle or a swipe down**, from
either entrance, and when Plus becomes active. Seen is stored **per account** (survives relaunch, is wiped with the account's
store, is not synced) and hides the teaser row for good. It does not hide the Profile slot. (Decision for the owner: treating
Close and the swipe as "Not now" keeps one rule and avoids asking twice; the cost is that an accidental swipe hides the row,
and Profile still has the way back in.)

Presentation: a `.sheet` from Today (or the Profile page), content ends in `.presentedRoot()`. A `SheetFrame` with the title
"RYFT Plus", the grabber **visible**, the Close circle **visible** (`CircleButton.closeLabel`, id `sheet.close`), no trailing
slot. Detent: `.large` only (the price and the terms must not hide below a half-height fold, and the content scrolls anyway).
Background `Theme.background`. While a purchase is in flight the Close circle is `.closeDisabled(true)` and the swipe-down is
left alone (the store holds the activity).

## A2. The teaser row (`PlusTeaserRow`, new in `Design/`)

Place: the `note` slot of `BriefCard`, after the confidence line, `blockGap` (12) below it, above the status control's rule.
It is the same grammar as `NoteBlock`, so that when Plus is on, the real note takes exactly this place.

Anatomy, top to bottom, leading aligned:
- A 24 pt hairline in `textTertiary` (`NoteBlock.ruleWidth`), 1 pt.
- 6 below it, one button, at least 44 high, the whole width tappable: `callout`
  `The coach's note` in `textSecondary`, then ` · ` (a verbatim separator, `textTertiary`), then `see an example` in
  `InlineLink.ink` (`textPrimary`) underlined at 50 % (as `BriefStatusControl`). Wraps at large sizes; at AX1 and up the link
  words go on their own line under the label, leading, with the separator dropped.
- No icon, no chevron, no colour, no glow, no "Plus" badge, no lock. Pressed: `PressableButtonStyle`.

When it shows (all of): `plus.enabled` on; `offersPurchase`; the account has not seen the introduction; no Plus (state `.none`,
not `.stale`); the brief is today's and complete. It does **not** show in: a stale brief, "Not set up", calibrating, a guardrail
state ("Fuel first"), a paused status, an error, demo data, or while the user is signed out. Nothing commercial is ever added to
a card that is already telling the user to ease off or eat.

When Plus is active the slot holds the real note (`NoteBlock`), not this row. Removal after "seen": the row fades out over 250 ms
(`Theme.Motion.quick`) once the sheet has gone, the card closes up with it; under Reduce Motion it just goes. It does not move
while the sheet is open.

VoiceOver: one element, label `The coach's note. See an example.`, hint `Opens an introduction to RYFT Plus`, trait button. In
the brief card's reading order it comes after the confidence line and before the status control.

## A3. The sheet, default state (offer)

Reading and drawing order, 20 pt side padding, sections 24 apart (`Theme.Metrics.sectionSpacing`):

```
[ (x)          RYFT Plus            ]   SheetHeader: Close left, title centred (callout), grabber above
                                        14 under the grabber, 26 under the sheet edge (SheetHeaderSpec.topInset)
The coach's note                        title (26 Light)  <- first heading
+----------------------------------+
| Example · not your numbers       |    label (13), textTertiary, on a Card (surface, radius 22, 16 padding)
| Your load this week is 810, above|    callout, textSecondary; 6 gap under the label
| your usual 600. Sleep averaged   |
| 6 h 40 min against a need of     |
| 7 h 30. Today asks for less: an  |
| easy session or a rest day fits  |
| those numbers.                   |
| Notes like this are written by AI|    caption (12), textSecondary; 10 above it, a 1 pt separator hairline
| from your own numbers.           |
+----------------------------------+
What Plus adds                          headline (17 Medium)
+----------------------------------+    GroupedCard-like surface, rows split by hairlines, 46 min height
| The coach's note                 |    row title (callout Medium, textPrimary)
| A short note on Today, written   |    detail (callout, textSecondary)
| by AI from your numbers.         |
|----------------------------------|
| The weekly review                |
| A look back at your week, set    |
| against your usual.              |
+----------------------------------+
Later: proposals for your plan, Ask     caption, textSecondary: honest "later", no card, no icon
and meals from photos. These aren't
part of Plus yet.
Subscription                            headline
[ RYFT Plus Monthly                 ]   PlusProductRow x N (A4), 12 apart
[ EUR 4.99 per month    Subscribe > ]
[ RYFT Plus Yearly                  ]
[ EUR 39.99 per year    Subscribe > ]
[            Not now                ]   PillButton .secondary, .regular (A5), 12 under the last row
The subscription renews automatically   caption, textSecondary (A6), 16 under Not now
each period until you cancel it. ...
Restore purchases                       text link, own line, >= 44 high (A6)
Terms of Use     Privacy Policy         two text links, one row while they fit, else stacked
```
(The prices above are illustrations of the layout. In the app every price string is StoreKit's `displayPrice`.)

Hierarchy: 1. the title "The coach's note" and the example's numbers; 2. the label "Example · not your numbers", which sits
*above* the paragraph in the first line of the card so that nobody reads the example as their own data; 3. the two features;
4. the price lines (the largest type on the product rows, `headline`, so the billed amount is the most prominent element of
the purchase area); 5. Not now; 6. the terms.

The example (copy in C). Its numbers are plain text, `tabular`, not chips and not tappable (they are not the user's, so there
is nothing to open). No chart, no ring, no Volt, no teal. The card uses the same `Card` as the brief; the label is the only
marker, and it is not opacity-reduced (contrast stays at least 4.5:1). Never blurred, never partly hidden.

"What Plus adds" is driven by the config's `features` and the feature flags, not by hard-coded lists:
- A feature appears under the card when its `PlusFeature.access` is `.needsPlus` or `.usable` (flag on, key in `features`).
  Today: the coach's note and the weekly review.
- A feature that is in `features` but whose flag is off goes into the single "Later" sentence, as a list joined with the
  locale's list format. Proposals, Ask, photo meals.
- A feature that is not in `features` is mentioned nowhere. If the "Later" list is empty the sentence is not drawn.
- The "Later" sentence says "These aren't part of Plus yet." It does not promise a date or that they will be included.

## A4. The product row (`PlusProductRow`, new in `Design/`)

One button per product, in the order of `productIds` (StoreKit's offer order). Each is the purchase control: there is no
separate "Buy". The system's confirmation sheet follows the tap, so a tap is not yet a charge.

- Chrome: a rounded rectangle, radius `neutralTileRadius` (22), no fill (the screen shows through), a 1 pt outline in
  `textPrimary` at 20 %, **the same stroke and ink as `PillButton(.secondary)`**. Minimum height 64; padding 16 sides
  (`GroupedListSpec.rowInset`), 12 top and bottom.
- Content, leading: line 1 the **product's `displayName`** (`body`, `textPrimary`); line 2 the **price with its period**
  (`headline` 17 Medium, `textPrimary`, tabular), built from `displayPrice` and `PlusPeriod` through the strings in C (for
  example "$4.99 per month"; "$11.99 every 3 months"). Trailing: `Subscribe` (`label`, `textPrimary`) and a 12 pt `chevron.right` at 35 %
  (`GroupedListSpec.accessoryOpacity`).
- No "Best value", no "Save n %", no badges, no strike-through, no pre-selection, no ordering by price. Savings would be a
  computed claim across currencies; the rows stay equal.
- Pressed: `PressableButtonStyle`. Disabled (another purchase is in flight): 35 % (`GroupedListSpec.disabledOpacity`).
- Busy (this row's purchase is waiting on the system): the trailing words become `Confirming…`; the rest stays. No spinner.
  The other rows are disabled. VoiceOver value `In progress` (existing string).
- A product whose `period` is `nil` is **not offered** (the period is part of the disclosure). If no product is left, A8's "none".
- Placeholder (loading): the same outline with no text at the same height; VoiceOver treats the whole group as one element.
- Dynamic Type: from AX1 the row stacks vertically: name, price line, then `Subscribe`, all leading, the trailing chevron
  dropped; the row grows. Wider names and "every 3 months" wrap, never truncate (`fixedSize(horizontal: false, vertical: true)`).
- VoiceOver: one element, label `<displayName>, <price with period>` (the same period string, spoken as written), trait
  button, hint `Opens Apple's purchase confirmation`.

## A5. "Not now"

`PillButton(Text("Not now"), style: .secondary, size: .regular)`: 52 high at least, the full width, the same outline and ink
as the product rows, directly under them (12), in the same section. It is not a link, not smaller, not `textTertiary`, not
below the terms. It dismisses and marks the introduction seen (A1). It is disabled (35 %) while a purchase is waiting on the
system. In states where nothing is being declined (pending, activating, a purchase that already happened and failed, active) the
same control reads `Done` (existing string), is a `.secondary` pill in the failure and pending states and a `.primary` pill
in the active state (a single action, so no equal-weight question arises).

## A6. Terms, disclosure, Restore, links

Under Not now, 16 apart, in this order:
1. **Auto-renew disclosure** (caption, `textSecondary`, wraps, no truncation): says that the subscription renews each period
   until cancelled, that the Apple Account is charged on confirmation and at the start of each period, that cancelling must
   happen at least 24 hours before the period ends, and where (the App Store account settings). It contains **no price,
   period or currency**: those are in the rows above it. Always visible when the offer or a failure with rows is shown; hidden
   once Plus is active (the plan summary then says when it renews).
2. **Restore purchases**: a text control on its own line (`ryftLink()`, callout, `textPrimary`, underlined at 50 %, at least
   44 × 44). Runs `restore()`. While it runs: `In progress`; the result is a calm line under it (A9). Always present, also
   when products fail to load (Apple requires Restore reachable).
3. **Terms of Use** and **Privacy Policy**: two `ryftLink()` controls that open `LegalPage.terms.url` and
   `LegalPage.privacy.url` in the in-app Safari sheet (`safariSheet`); one row, 24 apart, while they fit, otherwise one under the other.
   Their hint is `GroupedRow.webLinkHint` ("Opens in the browser"). The URLs live in `LegalPage`, not in strings.

## A7. State model of the sheet

| `PlusState` / store signal | What the sheet shows | Primary control |
|---|---|---|
| `.unknown` or `.none`, products loading | Offer, with the **Subscription section as outline placeholders** (A8 loading) | Not now |
| `.none`, products loaded | The offer (A3) | product rows, Not now |
| `.none`, load failed | Offer without rows; notice "prices couldn't be loaded" (A8) | Try again, Not now |
| `.none`, nothing to offer | Offer without rows; notice "not available to subscribe right now" (A8) | Not now |
| purchase waiting on the system | Offer, tapped row `Confirming…`, others disabled | none |
| `.pending` | Outline panel "Waiting for approval" (A9) in place of the rows | Done |
| purchase cancelled | **Back to the offer, unchanged. No message.** | product rows |
| `.activating` | Outline panel "Activating Plus…" in place of the rows | Done |
| `.failed(kind)` | Notice per kind (A10), rows per kind | per kind |
| `.active(plus)` | The active view (A11) | Done |
| `.stale` | Cannot be reached from the offer; Profile shows it (B4). If the sheet is open when it happens it reads as `.none` | |

Transitions between these cross-fade in 250 ms (`Theme.Motion.quick`); the sheet's height follows without a spring. Under
Reduce Motion the swap is instant. A notice or panel that appears below the fold is scrolled into view (250 ms, none under
Reduce Motion), and VoiceOver focus moves to it.

## A8. Loading and unavailable

**Loading products.** The Subscription heading is drawn; under it as many outline placeholders as the config's `productIds`
(at least one, at most three), the same height and outline as a product row, empty. Static: no shimmer, no spinner, no pulse.
One VoiceOver element: `Loading prices`. After 6 s a caption under the placeholders reads `Still loading prices…`
(`textSecondary`); it never turns into an error by timer alone, StoreKit's answer decides. Everything else (the example, the
features, Not now, Restore, links) is usable at once.

**Could not load** (StoreKit threw, offline): an `InlineMessage` (neutral, glyph `wifi.exclamationmark`, announces) in the
Subscription section in place of the rows, with the action `Try again` (re-runs `loadProducts()`).

**Nothing to offer** (loaded, empty, or every product lacks a period): an `InlineMessage` (neutral, glyph `info.circle`) with no
action. Not now stays.

## A9. Pending, activating, restore result

**Pending (Ask to Buy).** An outline panel (`PlusOutlinePanel`, new in `Design/`: 1 pt `textPrimary` at 20 % outline, radius 22,
padding 16, no fill): title `Waiting for approval` (headline), body (callout, `textSecondary`) explaining that a family
organiser has to approve and that Plus turns on here once they do. The rows are hidden (a second purchase would be a second
charge). Control: `Done`. It is held in memory only: after a relaunch the sheet is simply the offer again; an approval that
arrives later is delivered by the listener and shows as Activating, then On, in Profile. The sheet does not reopen.

**Activating.** The same outline panel: title `Activating Plus…`, body "Your purchase is complete. RYFT is turning Plus on."
No spinner and never a check mark or "Plus is on" wording. The rows are hidden. Control: `Done`; closing is fine, the activation
continues and Profile shows `Activating Plus…`. VoiceOver announces `Activating Plus…` once (polite) when the panel appears.
Moves to active only after `GET /v1/me` says `plus.active` (design.md §5). On that change the panel cross-fades to A11 and
VoiceOver announces `RYFT Plus is on.`

**Restore result** (a line under Restore purchases, `textSecondary`, caption; replaced by the next result):
- found and now active: no line; the sheet becomes A11 and announces `RYFT Plus restored.`
- nothing found: `Nothing to restore for this Apple Account.`
- failed: the notice for the failure kind (A10), as for a purchase.

## A10. Failures (one copy per `PlusFailure`)

A failed state is a calm `InlineMessage` (`severity: .attention` only where the user has something to fix, otherwise neutral;
never coral, never an alert) placed **above the rows' place**, announcing itself, with the request ID behind **Details** where
the failure has one. The sheet scrolls to it. Because a transaction already exists at Apple in most of these, the rows are
**hidden** unless nothing was bought (a second tap would buy again).

| Kind | Message (C has the exact copy and German) | Rows | Action in the notice | Bottom control |
|---|---|---|---|---|
| `couldNotActivate(requestID)` | Plus couldn't be turned on yet. Your purchase is safe with Apple, and RYFT tries again the next time it opens. | hidden | `Details` (the request ID, as `InlineMessage.details`) | Done |
| `notConfirmed` | Plus could not be confirmed with the App Store. | hidden | `Restore purchases` | Done |
| `otherAccount` | This App Store subscription is linked to another RYFT account. Sign in with that account to use it. | hidden | none (never says which account) | Done |
| `unlinked` (a real purchase) | This purchase isn't linked to a RYFT account yet. Support can link it with the order ID from Apple's receipt email. | hidden | none | Done |
| `unlinked` (a test purchase) | This test purchase isn't linked to a RYFT account. Buy it again to link it. | **shown** | none | Not now |
| `unavailable` | RYFT can't be reached right now. Your purchase is safe with Apple, and Plus turns on once RYFT can confirm it. Try again later. | hidden | none | Done |
| `storeUnavailable` | The App Store isn't available right now. Try again later. | shown | `Try again` (clears the failure, re-enables the rows) | Not now |
| `unverified` | The App Store couldn't verify this purchase, so Plus stays off. Restore purchases to check again. | hidden | `Restore purchases` | Done |

Notes:
- "Test purchase" needs the store to say so: `unlinked` carries no environment today. **Needs from ticket 1**: the failure (or
  the activity) exposes `isTestPurchase` (the transaction's environment is sandbox or Xcode). Without it the test variant is
  dropped and the real copy shows.
- `unavailable` has no retry control on purpose: a delivery is sent at most once per launch (design.md §4). The sentence says
  what happens (Plus turns on when RYFT can confirm it) and the user is not given a button that cannot do anything.
- Failures from Apple's side that never produce a transaction (user cancelled) are not failures (A7: cancelled).
- The failure persists in `PlusStore.activity`, so the same message shows on Profile's Plus page (B4) after the sheet is gone.

## A11. Active (thank-you and what is unlocked)

The sheet's body is replaced (the example and the offer are gone: the real note shows on Today):
- Title (26 Light): `RYFT Plus is on.` and under it one `callout` sentence in `textSecondary`: `Thank you.` No confetti, no badge, no
  animation beyond the 250 ms cross-fade, no count.
- **The plan summary** (the same `PlusPlanCard` as Profile, B4): Subscription (the product's `displayName`, or "RYFT Plus" for a
  grant), `Renews on` or `Ends on` with the date, `Test purchase` when the environment is sandbox.
- `Included now` (headline) and the same feature rows as A3, but only those that are live.
- The "Later" sentence, unchanged.
- `Done` as `PillButton(.primary)`.

It shows only from `plus.active` of a fresh `Plus`; it is never derived from StoreKit alone.

## A12. Interaction, motion

- Tap row: the system purchase sheet appears; our row says `Confirming…`. Returning with success: A9 Activating. With cancel: A7.
- Every animation is a 250 ms ease-out (`Theme.Motion.quick`), none longer, no spring, no count-up. Under Reduce Motion: no
  animation, no scroll animation, no cross-fade (`Theme.Motion.respecting`).
- No haptic on any state, including success. The instrument stays calm.
- No timers that dismiss. Nothing auto-advances except the activating panel's content, which follows the store.

## A13. Accessibility

**VoiceOver order** (top to bottom as drawn, with the header first as `SheetHeader` sets it): the title `RYFT Plus` (header trait);
Close; heading `The coach's note`; the example card as **one** element (`Example, not your numbers.` then the paragraph then the
AI line); heading `What Plus adds`; each feature as one element (`title. detail`); the Later sentence; heading
`Subscription`; any notice or panel (announced when it appears); each product as one button; Not now (or Done); the
disclosure; Restore purchases; Terms of Use; Privacy Policy. The pill and the links have hints where C lists them. Decorative
glyphs are hidden. The example's label is spoken as `Example, not your numbers.` (the middle dot is not read).

**Dynamic Type to AX3.** All text uses `.ryft(_)` styles and scales. The sheet is `.large`. `SheetHeader` stacks from AX1 on its
own. Product rows stack (A4). The two legal links stack. Pills grow and wrap. Nothing is capped except the compact pill rule of
`SheetHeader`, which this sheet does not use. At AX3 the disclosure is long: it is part of the scroll, not a fixed footer.

**Contrast and targets.** Text on `background` and on `surface` follows the token rules (`textTertiary` only for the label, which
is 13 pt, 4.5:1 or better on both). Every control is 44 × 44 or larger. Meaning never rests on colour: the attention glyph
comes with words.

**Reduce Motion, Reduce Transparency, Bold Text, Increase Contrast** need nothing extra: no blur, no transparency, no motion
is essential.

---

# B. Profile → the Plus slot

## B1. Where it sits and when it shows

On Profile's main page, between the identity section and the first group (where `ProfileView` has its slot comment): **one
card with no group title, holding one row**: `GroupedRow.push` titled `RYFT Plus`, no icon disc, no badge, no accent colour.
Spacing: identity → slot `identityToFirstGroup` (24), slot → "You" group `groupGap` (18); today the "You" group takes the 24,
so while the slot shows it takes 18. Route `ProfileRoute.plus` (new), identifier `profile.plus`.

`ProfileRowFacts.showsPlus` becomes true when **all** of: `plus.enabled`; signed in; not demo; and one of
- state is `.active`, `.stale`, `.activating`, `.pending` or `.failed` (the user has a subscription or an event in flight; show
  it even if `offersPurchase` is false, so that Manage and the status stay reachable), or
- state is `.none` and `offersPurchase` (there is something to buy).

Hidden when the flag is off, when signed out or in demo, and when state is `.none` with nothing to offer.

**Recommendation: the slot shows for free users, as the same quiet row in the same place.** Reasons:
1. Invariant 5 names the Profile slot as one of the two places allowed to mention Plus, and a place the user opens on purpose
   is the opposite of a prompt.
2. It is the only way back in after "Not now" hides the teaser. Without it a user who dismissed the row can never find Plus.
3. **Restore purchases must be reachable without a card on Today** (App Review, and a reinstall on a new phone).
4. One position for every state means the row does not jump when a purchase lands, and the user learns one place for Manage.
It stays quiet: the free row has the title and a chevron only, no detail line, no value, no icon, no "Upgrade" or "Try" wording,
no teal or Volt. It opens the Plus **page** (B2), not the sheet directly, so every state has the same behaviour.

Row content (title `RYFT Plus`; the detail line is `callout`, `textSecondary`, on a second line; dates are formatted values):

| State | Detail line |
|---|---|
| `.none` | none |
| `.active`, `will_renew` true | `Renews on <date>` |
| `.active`, `will_renew` false | `Ends on <date>` |
| `.active`, `in_grace` | `Payment needs attention` |
| `.stale(_, asOf)` | `Not confirmed · as of <date>` |
| `.activating` | `Activating Plus…` |
| `.pending` | `Waiting for approval` |
| `.failed` | `Not active yet` |

A grant with no `expires_at` has no detail line. VoiceOver reads `RYFT Plus, <detail with the long date>`, button.
Dates: `Date.FormatStyle` `.dateTime.day().month(.abbreviated).year()` in the environment's locale (spoken with `.month(.wide)`).
Never built by string concatenation.

## B2. The page: layout

`SubpageScaffold` titled `RYFT Plus`, the same grouped cards as the other Profile pages. Top to bottom:
1. **A notice** (only when the state has one): grace, stale, activating, pending, failed (`InlineMessage`, the same copy as A9
   and A10; Details with the request ID where it has one). It is the first element so that the state is what the eye meets.
2. **The plan card** (`PlusPlanCard`, shared with A11), `GroupedRow.value` rows, tabular values:
   - `Subscription` · the product's `displayName` from the loaded `PlusProduct` for `plus.product`; `RYFT Plus` for a grant or when
     the product is not loaded (never a raw product id); `Not active` when there is no Plus.
   - `Renews on` · `<date>` when `will_renew`, or `Ends on` · `<date>` when not; omitted when there is no `expires_at` or Plus is not active.
   - `Purchase` · `Test purchase` when `environment == sandbox` (a plain row, text only).
3. **The actions card**:
   - `Manage subscription` (`GroupedRow.action`, trailing `arrow.up.right` glyph, hint `Opens Apple's subscription settings`):
     opens `.manageSubscriptionsSheet`. Shown when `source == app_store` (also in grace, stale, and when it ends). Not for a grant.
   - `See what Plus adds` (a push-style row that presents the sheet): only for a user without Plus and with `offersPurchase`.
   - `Restore purchases` (`GroupedRow.action`, `In progress` while it runs): always on this page, for every state but a
     grant. Result line as A9, in the card's footer.
4. **Footers** (`GroupFooter`, caption, `textSecondary`), under the plan card or the actions card as listed in B4.

## B3. The page: states

| State | Notice (top) | Plan card | Actions |
|---|---|---|---|
| `.none`, `offersPurchase` | none | `Subscription · Not active` | See what Plus adds, Restore purchases |
| `.active`, renews | none | Subscription, Renews on | Manage subscription, Restore purchases |
| `.active`, will not renew | none | Subscription, Ends on; footer: Plus stays on until then and won't renew unless you subscribe again | Manage subscription, Restore purchases |
| `.active`, grace | attention: `Payment needs attention. Plus stays on while Apple tries again.` | Subscription (no date) | Manage subscription, Restore purchases |
| `.active`, sandbox | none | adds `Purchase · Test purchase`; footer: Test purchases aren't charged. | as the underlying state |
| `.active`, source grant | none | Subscription `RYFT Plus`; Ends on if it has an end; footer: Plus is included with your account. | none (no Manage, no Restore) |
| `.stale(_, asOf)` | neutral: `RYFT can't confirm your Plus right now. Your last check showed it active until <date>. Plus stays off until RYFT can confirm it.` with action `Check again` (`revalidateIfStale()`) | Subscription, `Ends on`/`Renews on` are **not** shown (they would read as current) | Manage subscription, Restore purchases |
| `.activating` | the A9 panel copy | `Subscription · Not active` | none |
| `.pending` | the A9 panel copy | `Subscription · Not active` | Restore purchases |
| `.failed(kind)` | the A10 copy and its Details | `Subscription · Not active` | as in A10: Restore where the notice offers it; **Report a problem** (push to `ProfileRoute.reportProblem`) for `couldNotActivate` and `unlinked`, so support is one tap away |
| offline | never an error: the last known row values stay; stale shows its date | | |

Offline with a fresh cached Plus changes nothing on the page. Past `expires_at` with no refresh it is `.stale`, which says so with its date.

## B4. Notices and footers (page)

Footers live in C. They sit under the card they explain, one sentence each, `GroupFooter`. Notices are the same
`InlineMessage` as the sheet's (neutral by default; `.attention` for grace and for failures that need the user), `readsAsOne`
false, with Details for the request ID. Nothing here is a banner on other pages, a badge on the tab bar, or a dot on the row.

## B5. The Account page and the delete alert

**Account page** (`ProfilePage.account`), with `plus.enabled` on (also for a user with no Plus: an Apple Account may hold a
subscription that this RYFT account does not show): the card's **footer**, directly under the card whose last row is Delete
account, gets one sentence and one link:
- `Deleting your account doesn't cancel an App Store subscription.`
- under it, a `ryftLink()` text control `Manage subscription` (on its own line, 44 high) that opens `.manageSubscriptionsSheet`.
The footer sits with the existing `accountError` message (`FooterStack`, error first).
Delete account also appears under **Privacy and data → Your data** (`ProfileRow.deleteAccount` has two homes). Recommendation:
give that card the same footer so the sentence is next to the action wherever it is taken. (An addition to the brief; drop it if
the owner wants one place.)

**The delete confirmation alert** (existing title "Delete your RYFT account?"): when `warnsBeforeDeletion` (`source == app_store`
and `will_renew`) the message gets a second paragraph, separated by a blank line, after the existing one:
`Your RYFT Plus subscription is billed by Apple and keeps renewing after the account is deleted. Cancel it in the App Store first.`
and the alert gets a third button, **Manage subscription** (default role, listed above "Delete account", with Cancel last), which
dismisses the alert and presents Apple's sheet (the delete stays one deliberate second step). Without `warnsBeforeDeletion` the
alert is exactly as it is today.

## B6. Motion and accessibility (Profile)

- Slot row appears and disappears with the flag or state without animation (a settings row, not a moment); a state change inside
  the page cross-fades in 250 ms, none under Reduce Motion.
- VoiceOver: the row reads `RYFT Plus, <detail>`; the page reads the notice first (announced when it appears), then the cards in
  order; `Manage subscription` has the hint `Opens Apple's subscription settings`; Restore announces `RYFT Plus restored.` when
  it finds one, or reads its result line. Dates are read in the long form.
- Dynamic Type: value rows follow `GroupedRow`'s own behaviour (title and value stack from AX1, the value on its own line);
  notices stack their buttons from AX1.

---

# C. Strings

Catalog: `Localizable.xcstrings`, English source as the key, a `comment`, German in the "du" form, as the rest of the catalog.
`Reuse` marks keys that already exist with the right German; they need no new entry. Dates use `Date.FormatStyle` and are
passed as `%@` (never composed by hand). `%@` for a price is StoreKit's `displayPrice` and carries its own currency.

### C1. Teaser

| Key (English source) | Deutsch | Translator comment |
|---|---|---|
| The coach's note | Die Notiz des Coachs | RYFT Plus. The teaser row's label in the brief card on Today, and the first heading of the Plus introduction. The coach is RYFT's guidance on Today. |
| see an example | Beispiel ansehen | RYFT Plus teaser row. The link words after the label "The coach's note ·"; they open the introduction. Lower case on purpose (it follows a middle dot). |
| The coach's note. See an example. | Die Notiz des Coachs. Beispiel ansehen. | VoiceOver label of the teaser row (no middle dot). |
| Opens an introduction to RYFT Plus | Öffnet eine Einführung zu RYFT Plus | VoiceOver hint of the teaser row. |

### C2. Introduction sheet

| Key | Deutsch | Translator comment |
|---|---|---|
| RYFT Plus | RYFT Plus | Name of the subscription; not translated. The sheet's title, Profile's row and page title, and the name shown for a grant. |
| Example · not your numbers | Beispiel · nicht deine Zahlen | Label over the example coach note in the Plus introduction. It must make clear the numbers are made up, not the user's. |
| Example, not your numbers. | Beispiel, nicht deine Zahlen. | VoiceOver, said before the example note; the label without the middle dot. |
| Your load this week is 810, above your usual 600. Sleep averaged 6 h 40 min against a need of 7 h 30. Today asks for less: an easy session or a rest day fits those numbers. | Deine Belastung liegt diese Woche bei 810 und damit über deinem Üblichen von 600. Dein Schlaf lag im Schnitt bei 6 Std. 40 Min., dein Bedarf bei 7 Std. 30 Min. Heute ist weniger dran: Eine leichte Einheit oder ein Ruhetag passt zu diesen Zahlen. | The example coach note in the Plus introduction. Made-up numbers; descriptive wording only (never risk, injury or diagnosis). "Load" is the training-load number; "usual" is the user's own baseline. Keep the numbers. |
| Notes like this are written by AI from your own numbers. | Solche Notizen schreibt eine KI aus deinen eigenen Zahlen. | Caption under the example note: says that Plus notes are written by AI. |
| What Plus adds | Das bringt Plus | Heading over the list of features Plus includes today. |
| A short note on Today, written by AI from your numbers. | Eine kurze Notiz auf Heute, von einer KI aus deinen Zahlen geschrieben. | Plus feature, detail line. "Today" is the name of the Today tab. |
| The weekly review | Der Wochenrückblick | Plus feature, title. A look back at the week. |
| A look back at your week, set against your usual. | Ein Rückblick auf deine Woche im Vergleich zu deinem Üblichen. | Plus feature, detail line. "Your usual" is the user's own baseline. |
| proposals for your plan | Vorschläge für deinen Plan | One item in the "Later" list. "Plan" is the training plan. Lower case: it is joined into a sentence. |
| Ask | Fragen | One item in the "Later" list: the name of a future feature where the user asks the coach questions. Confirm the German name with product before release. |
| meals from photos | Mahlzeiten per Foto | One item in the "Later" list: logging a meal from a photo. Lower case: it is joined into a sentence. |
| Later: %@. These aren't part of Plus yet. | Später: %@. Das gehört noch nicht zu Plus. | The honest "later" sentence. 1: the items above joined with the locale's list format ("a, b and c"). They are not available yet and no date is promised. |
| Subscription | Abonnement | Heading over the subscription choices in the Plus introduction. Also the row title on Profile's Plus page. Not "plan": that means a training plan in this app. |
| Subscribe | Abonnieren | Trailing words on a product row; tapping starts Apple's purchase confirmation. |
| Confirming… | Wird bestätigt… | Trailing words on a product row while Apple's purchase confirmation is on screen. |
| %@ per day | %@ pro Tag | Product row: the price and its billing period. 1: the price from the App Store, already with its currency. Do not add or move a currency. |
| %@ per week | %@ pro Woche | As above, weekly. |
| %@ per month | %@ pro Monat | As above, monthly. |
| %@ per year | %@ pro Jahr | As above, yearly. |
| %1$@ every %2$lld days | %1$@ alle %2$lld Tage | Product row for a period of several days. 1: the price from the App Store. 2: the number of days, always 2 or more. |
| %1$@ every %2$lld weeks | %1$@ alle %2$lld Wochen | As above, weeks. |
| %1$@ every %2$lld months | %1$@ alle %2$lld Monate | As above, months. |
| %1$@ every %2$lld years | %1$@ alle %2$lld Jahre | As above, years. |
| Opens Apple's purchase confirmation | Öffnet die Kaufbestätigung von Apple | VoiceOver hint of a product row. |
| Loading prices | Preise werden geladen | VoiceOver label of the outline placeholders while the App Store prices load. |
| Still loading prices… | Preise werden noch geladen… | Caption under the placeholders after a few seconds. |
| Prices couldn't be loaded. Check your connection and try again. | Die Preise konnten nicht geladen werden. Prüfe deine Verbindung und versuche es erneut. | Plus introduction: the App Store could not be reached. The Try again button sits under it. |
| RYFT Plus can't be subscribed to right now. | RYFT Plus kann gerade nicht abonniert werden. | Plus introduction: the App Store answered but there is nothing to offer. No button. |
| The subscription renews automatically each period until you cancel it. Your Apple Account is charged when you confirm, and again at the start of each period. To avoid the next charge, cancel at least 24 hours before the period ends, in your App Store account settings. | Das Abonnement verlängert sich automatisch um jeweils einen Zeitraum, bis du es kündigst. Dein Apple-Account wird bei der Bestätigung belastet und danach zu Beginn jedes Zeitraums. Um die nächste Abbuchung zu vermeiden, kündige mindestens 24 Stunden vor Ende des Zeitraums in den Einstellungen deines App-Store-Kontos. | Auto-renewal disclosure under the purchase buttons (App Store Review Guideline 3.1.2). Contains no price, period or currency on purpose: those are shown above it. Keep the 24 hours. |
| Restore purchases | Käufe wiederherstellen | Button that checks the App Store for a subscription the user already has (Plus introduction and Profile). Use Apple's own wording. |
| Checks the App Store for a subscription you already have | Sucht im App Store nach einem Abonnement, das du schon hast | VoiceOver hint of "Restore purchases". |
| Nothing to restore for this Apple Account. | Für diesen Apple-Account gibt es nichts wiederherzustellen. | Result line under Restore purchases when no subscription was found. |
| RYFT Plus restored. | RYFT Plus wiederhergestellt. | VoiceOver announcement after Restore purchases found the subscription. |
| Terms of Use | (reuse) | |
| Privacy Policy | (reuse) | |
| Not now | (reuse) | Same key, "Jetzt nicht". |
| Done | (reuse) | Same key, "Fertig". |
| Close | (reuse) | |
| Try again | (reuse) | |
| In progress | (reuse) | |

### C3. States and failures

| Key | Deutsch | Translator comment |
|---|---|---|
| Waiting for approval | Warten auf Freigabe | Plus introduction (title) and Profile row detail: the purchase needs approval from a family organiser (Ask to Buy). |
| A family organiser has to approve this purchase. Plus turns on here once they do. | Ein Familienorganisator muss diesen Kauf freigeben. Danach wird Plus hier aktiviert. | Body under "Waiting for approval". "Family organiser" is Apple's term in Family Sharing (Familienorganisator). |
| Activating Plus… | Plus wird aktiviert… | Title while RYFT confirms a completed purchase with its server. Also Profile row detail and VoiceOver announcement. Never implies Plus is already on. |
| Your purchase is complete. RYFT is turning Plus on. | Dein Kauf ist abgeschlossen. RYFT schaltet Plus gerade frei. | Body under "Activating Plus…". |
| Plus couldn't be turned on yet. Your purchase is safe with Apple, and RYFT tries again the next time it opens. | Plus konnte noch nicht aktiviert werden. Dein Kauf ist bei Apple sicher, und RYFT versucht es beim nächsten Öffnen erneut. | Failure notice: the server refused the confirmation. The request ID is shown behind "Details". |
| Plus could not be confirmed with the App Store. | Plus konnte nicht mit dem App Store bestätigt werden. | Failure notice. The Restore purchases button sits under it. |
| This App Store subscription is linked to another RYFT account. Sign in with that account to use it. | Dieses App-Store-Abonnement ist mit einem anderen RYFT-Konto verknüpft. Melde dich mit diesem Konto an, um es zu nutzen. | Failure notice. Never say which account. |
| This purchase isn't linked to a RYFT account yet. Support can link it with the order ID from Apple's receipt email. | Dieser Kauf ist noch keinem RYFT-Konto zugeordnet. Der Support kann ihn mit der Bestellnummer aus der Quittungs-E-Mail von Apple zuordnen. | Failure notice. The order ID is on Apple's receipt email (Bestellnummer). |
| This test purchase isn't linked to a RYFT account. Buy it again to link it. | Dieser Testkauf ist keinem RYFT-Konto zugeordnet. Kaufe ihn erneut, um ihn zuzuordnen. | Failure notice for a purchase made with a test account (sandbox). |
| RYFT can't be reached right now. Your purchase is safe with Apple, and Plus turns on once RYFT can confirm it. Try again later. | RYFT ist gerade nicht erreichbar. Dein Kauf ist bei Apple sicher, und Plus wird aktiviert, sobald RYFT ihn bestätigen kann. Versuche es später erneut. | Failure notice: RYFT's server did not answer. No button. |
| The App Store isn't available right now. Try again later. | Der App Store ist gerade nicht verfügbar. Versuche es später erneut. | Failure notice. A Try again button sits under it. |
| The App Store couldn't verify this purchase, so Plus stays off. Restore purchases to check again. | Der App Store konnte diesen Kauf nicht verifizieren, daher bleibt Plus aus. Stelle deine Käufe wieder her, um es erneut zu prüfen. | Failure notice when Apple's signature could not be verified. |
| RYFT Plus is on. | RYFT Plus ist aktiv. | Title of the introduction once Plus is active; also the VoiceOver announcement. |
| Thank you. | Danke. | One calm line under "RYFT Plus is on." |
| Included now | Jetzt enthalten | Heading over the features Plus includes today, in the active view. |

### C4. Profile and Account

| Key | Deutsch | Translator comment |
|---|---|---|
| Renews on | Verlängert sich am | Profile → RYFT Plus: row title. The value is the date. |
| Ends on | Endet am | Profile → RYFT Plus: row title when the subscription will not renew. The value is the date. |
| Renews on %@ | Verlängert sich am %@ | Detail line on Profile's RYFT Plus row. 1: a date, e.g. 19 Dec 2027. |
| Ends on %@ | Endet am %@ | As above, when it will not renew. |
| Not active | Nicht aktiv | Profile → RYFT Plus: the subscription row's value when the user has no Plus. |
| Not active yet | Noch nicht aktiv | Detail line on Profile's RYFT Plus row after a purchase that has not been activated. |
| Purchase | Kauf | Profile → RYFT Plus: row title; its value is "Test purchase". |
| Test purchase | Testkauf | Value for a purchase made with an Apple test account. |
| Payment needs attention | Zahlung braucht Aufmerksamkeit | Detail line on Profile's RYFT Plus row while Apple retries a payment (billing grace period). |
| Payment needs attention. Plus stays on while Apple tries again. | Die Zahlung braucht Aufmerksamkeit. Plus bleibt aktiv, während Apple es erneut versucht. | Notice on Profile → RYFT Plus during the billing grace period. |
| Not confirmed · as of %@ | Nicht bestätigt · Stand %@ | Detail line on Profile's RYFT Plus row when RYFT could not confirm Plus. 1: the date it was last known to be active. |
| RYFT can't confirm your Plus right now. Your last check showed it active until %@. Plus stays off until RYFT can confirm it. | RYFT kann dein Plus gerade nicht bestätigen. Bei der letzten Prüfung war es bis %@ aktiv. Plus bleibt aus, bis RYFT es bestätigen kann. | Notice on Profile → RYFT Plus. 1: a date. |
| Check again | Erneut prüfen | Button in that notice. |
| Plus stays on until then and won't renew unless you subscribe again. | Plus bleibt bis dahin aktiv und verlängert sich nicht, außer du abonnierst erneut. | Footer on Profile → RYFT Plus when the subscription ends and won't renew. |
| Test purchases aren't charged. | Testkäufe werden nicht abgerechnet. | Footer under a test purchase. |
| Plus is included with your account. | Plus ist in deinem Konto enthalten. | Footer when Plus was granted to the account rather than bought. |
| Manage subscription | Abonnement verwalten | Row on Profile → RYFT Plus, link on Account, and alert button. Opens Apple's subscription settings. |
| Opens Apple's subscription settings | Öffnet die Abo-Einstellungen von Apple | VoiceOver hint of "Manage subscription". |
| See what Plus adds | Ansehen, was Plus bringt | Row on Profile → RYFT Plus for a user without Plus: opens the introduction. |
| Report a problem | (reuse) | Same key. |
| Deleting your account doesn't cancel an App Store subscription. | Wenn du dein Konto löschst, wird ein Abonnement im App Store nicht gekündigt. | Footer under the Account card, next to Delete account. A link "Manage subscription" follows. |
| Your RYFT Plus subscription is billed by Apple and keeps renewing after the account is deleted. Cancel it in the App Store first. | Dein RYFT-Plus-Abonnement wird von Apple abgerechnet und läuft nach dem Löschen des Kontos weiter. Kündige es vorher im App Store. | Second paragraph of the "Delete your RYFT account?" alert, shown only when the user has an App Store subscription that renews. |
| Delete account | (reuse) | |
| Request ID %@ | (reuse) | Behind Details, as for other errors. |

Wording check (13.7): no streak, badge, counter, "don't miss", "unlock your potential", "upgrade now", urgency, scarcity,
discount, comparison with other products or brands, risk, injury, diagnosis, medical claim. "Above your usual" is the only
evaluative phrase and it is descriptive.

---

# D. Components and previews

Existing, unchanged: `SheetFrame`/`SheetHeader`, `PillButton`, `Card`, `GroupedCard`, `GroupedRow`, `GroupFooter`,
`InlineMessage`, `InlineLink` (`ryftLink()`), `SubpageScaffold`, `SafariView` and `LegalPage`.

New, token-only, in `Ryft/Design/`, each with `#Preview`s:

| Component | What | Previews (each in dark; AX3 and German as marked) |
|---|---|---|
| `PlusTeaserRow` | A2. The hairline and the one button | inside a stub `Card` after a confidence line; default; German (longer label wraps); AX3 (link on its own line); pressed |
| `PlusProductRow` | A4. Outline button: name, price and period, `Subscribe` | monthly and yearly together; busy (`Confirming…`) with the second disabled; placeholder (loading); long name; period "every 3 months"; German; AX3 (stacked) |
| `PlusOutlinePanel` | A9. Outline panel with a title and a body | pending; activating; German; AX3 |

Feature views (the ios-developer's, `Ryft/Features/Plus/` and `Ryft/Features/Profile/`), each state a preview in dark, at AX3 and in
German (the three together are the acceptance of ticket 2 and 3):
- Introduction: offer (two products); one product; loading; still loading; could not load; nothing to offer; purchase waiting on
  the system; pending; activating; each failure of A10 (`couldNotActivate` with a request ID, `notConfirmed`, `otherAccount`,
  `unlinked`, `unlinked` as a test purchase, `unavailable`, `storeUnavailable`, `unverified`); restore found nothing; active.
  The cancelled state has no preview of its own (it is the offer).
- Profile main page: slot absent; slot for a free user; renews; ends; grace; stale; activating; pending; failed.
- Profile → RYFT Plus: every row of B3, plus sandbox and grant.
- Account page with the new footer; delete alert with and without the subscription paragraph (a screenshot of the alert).
All with mock data from `Preview/` (the `MockStoreKitClient` and a `Plus` fixture per state). No server.

Light: not applicable (dark only, ADR 0016).

## Tests the spec implies (for the ios-developer and test-engineer)

- Pure presentation tests for the period strings (every unit with value 1 and 3), the row's detail line per state, `showsPlus`,
  the failure-to-rows table (A10), the teaser's conditions (A2), and the seen flag's persistence per account.
- A hosted test that no string in `Ryft/Plus/` or the new views contains a price, a period or a currency.
- A UI smoke test: free user opens Profile → RYFT Plus → See what Plus adds → Not now; the teaser row is gone.

## App Store guideline 3.1.2 checklist (for the PR)

Name (the product's `displayName`) · billing period and price on the control (from StoreKit) · auto-renew and cancel-in-time
disclosure next to it (A6.1) · Restore purchases reachable (sheet and Profile) · working Terms of Use and Privacy Policy links
in the sheet · manage subscription reachable (Profile, Account, delete alert) · the example marked as not the user's data · no
content locked behind a blur or disabled state.

## Open points for the owner or ticket 1

1. Close and swipe-down count as "seen" (A1). Say if only Not now and Done should.
2. `isTestPurchase` on `unlinked` is needed for its test copy (A10).
3. Account footer also under Privacy and data → Your data (B5), and the third "Manage subscription" alert button.
4. The German name of "Ask" (C2) and the future features list need a product decision.
5. No introductory offer or free trial is assumed. If one is configured later, the product row and the disclosure change and
   the sheet needs another pass.
6. The Plus page's "Report a problem" is the only support route offered; there is no support address in the app today. If
   there is to be one for linking an order ID (`unlinked`), it needs a place.
7. The brief card (#183/#184) is not on `main`: the teaser ships as a component and previews; hooking it into `BriefCard`'s `note`
   slot is the two-line follow-up the plan names.
8. The artboard `coach/plus-intro` was not read (see the top).
