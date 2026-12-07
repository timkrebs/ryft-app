# UI spec: log a meal from a photo (alpha, dark, behind a flag)

Ticket part 4 of `plan.md`. Spec only; Codex builds the views. No artboards: everything below is built from the Nocturne
components that exist today (`Ryft/Design/`) and the layout grammar of `NutritionFoodPicker`, `NutritionFoodDetailView` and
`NutritionMealEditor`. Dark only (ADR 0016). Everyone without the gates (`MealPhotoAvailability`) sees nothing new.

## Rules that apply to every state

- **Words.** An amount from a photo is an *estimate* ("Schätzung"). No verdict on a food (no "good", "bad", "healthy"), no
  streak, no score, no percentage, no total. Never promise accuracy ("Suggestions can be wrong" is the strongest claim).
- **The model's words are data, not UI copy.** An item's label, its assumptions and a clarification are drawn with
  `Text(verbatim:)`, never looked up, never translated, never changed. The words around them are ours.
- **Colour.** Text and controls only from `Theme`: `textPrimary` for what is read first, `textSecondary` for sentences,
  `textTertiary` for labels and footers, `surface` cards, `separator` hairlines. No `recovery` (teal is recovery only), no
  `signal` (Volt), no amber or coral for "low confidence": a state is a word and an outline, never a hue alone.
  `alert` appears only on the existing remove glyph and the destructive row, as in `NutritionMealEditor`.
- **Spacing tokens.** Page sides 20 and top/bottom from `SubpageScaffold` (`SubpageSpec`); group to group
  `GroupedListSpec.groupSpacing` (18); row inset `GroupedListSpec.rowInset` (16); text padding `GroupedListSpec.textPadding`
  (10); line to detail `GroupedListSpec.detailGap` (2); title to card and card to footer `GroupedListSpec.titleGap` /
  `footerGap` (8); between items in a stack `Theme.Metrics.itemSpacing` (12); before the consent buttons
  `Theme.Metrics.sectionSpacing` (24); corner radius of anything card-like `Theme.Metrics.neutralTileRadius` (22).
- **Type.** `.ryft(...)` styles only: `title` (26 Light) for the consent heading, `headline` (17 Medium) for an item's
  label, `body` (16) consent paragraphs, `callout` (15) rows and sentences, `label` (13) section labels, `caption` (12)
  details and footers, `button` (16 Medium) pills. Digits are tabular already.
- **Dynamic Type.** The app's contract is AX3; this spec is checked at **AX5** (`.accessibility5`). Rule at AX1 and up:
  headers stack (`SheetHeader` does it), value rows put the value under the title (`GroupedRowLabel` does it), tags wrap
  (`OutlineTag` becomes a rounded rectangle), button pairs stack, thumbnails stay 88 pt and move above their text. Nothing
  is truncated, nothing is `lineLimit`ed except one-line pills that already are. `GroupTitle` caps at AX3, so no essential
  text goes in a `GroupTitle`.
- **Reduced motion.** There is no animation to reduce in Analysing. The only motion in the flow is the 250 ms cross-fade
  from Analysing to Review/outcome and the 250 ms fade of a removed item (`Theme.Motion.respecting(reduceMotion, .quick)`).
  With Reduce Motion both are a cut.
- **VoiceOver, everywhere.** Decorative glyphs and the photo are `accessibilityHidden`. Headers carry `.isHeader`. A state
  change (result ready, error) is announced once with `AccessibilityNotification.Announcement`; `InlineMessage` announces
  its own sentence (do not announce twice). Every error's Details carries the request ID (CLAUDE rule 6).
- **Previews** (each state, from `MockData`): dark, German (`.environment(\.locale, Locale(identifier: "de"))`), AX5.
  Review needs one fixture with: an item with 3 candidates, a drink with `low` confidence, an item without candidates, a
  clarification, and a user-added item.
- **German** is "du" (the catalog's register: "Du kannst …", "Tippe auf …"), quotes „…“. Where a destination is named
  ("Profile → Privacy and data"), copy the catalog's existing German for "Profile" and "Privacy and data" rather than my
  rendering below.

## 0. Structure of the flow

| Piece | Presented as | Component |
|---|---|---|
| Entry row | a row in the picker | `GroupedRow.action` |
| Source choice | system `confirmationDialog` | buttons only |
| Camera | `fullScreenCover` hosting the system camera (`UIImagePickerController`, source `.camera`) | system chrome |
| Library | `.photosPicker(isPresented:selection:matching: .images)` (no library permission) | system |
| Analysing, Review, outcomes | one `fullScreenCover` from the picker, one `SubpageScaffold` whose content swaps by state | `SubpageScaffold(… navigation: .close(label:…))` |
| Consent | `.sheet`, own screen, `.presentationDetents([.large])` | `SubpageScaffold(… navigation: .close(), isSheet: true)` + `.presentedRoot()` |
| Profile row | a card on Privacy and data | `GroupedCard` + `GroupedRow.select` |

The flow cover is a **full-screen cover, not a sheet**: a swipe-down must not discard a list the user has edited. It is
presented with the photo already in hand (after the camera or library returns), so it opens straight on Analysing. The
header is `SheetHeader` (close circle leading, title centred, a trailing circle slot); the cover has no grabber
(`isSheet: false`).

Suggested type names (Codex may rename): `NutritionPhotoFlowView`, `NutritionPhotoReviewItemCard`,
`NutritionPhotoFoodSearch`, `MealPhotoConsentView`, `MealPhotoPrivacyCard`.

## 1. Entry (food picker)

**Where, exactly.** In `NutritionFoodPicker.searchPage`, the existing card

```
if lookup == nil || (resultFor == lookup && matches.isEmpty) { GroupedCard { GroupedRow.push("Create private food") } }
```

gets **one new first row**. Nothing else in the picker changes: no new control beside the search field, no new mode, the
barcode `CircleButton` and "Scan barcode" row stay as they are. The row is visible in the picker's resting state (no query
yet, or a query without results), which is when a user looks for another way in; while results are listed it gets out of
the way. It is also visible in barcode mode (same card).

- Row: `GroupedRow.action(Text("Log from a photo"), detail: Text("Suggested by AI. You check it before saving."), icon: "camera", hint: …, identifier: "nutrition.photoEntry")` (36 pt `IconDisc` with `camera`; no trailing glyph).
  Existing card `.disabled(!canAdd)` applies: offline or a full meal dims it to 35 %; hint then: "Needs an internet connection."
- Order in the card: Log from a photo, then Create private food.
- A tap runs the gate (`MealPhotoAvailability`), in this order:
  1. Plus needed and missing: the Plus introduction (not this spec).
  2. Consent choice `nil`: the consent sheet (section 5). On Allow it closes and the source dialog opens at once.
  3. `declined`: the declined state (below), no dialog.
  4. `granted`: the source dialog.
- **Source dialog** (`confirmationDialog`, title hidden): "Take photo" (omitted when no camera, e.g. Simulator),
  "Choose from library", "Cancel". "Take photo" asks camera permission first (`AVCaptureDevice.requestAccess`, as
  `beginScanner` does); on refusal the existing `cameraFailure` slot shows the camera message below.
- **Declined state**: an `InlineMessage(message:, systemImage: "camera", action: ("Search instead", focus the search field), identifier: "nutrition.photoDeclined", announces: true)` directly under `searchControls`, in the slot where `cameraFailure` is drawn. It goes away when the user types or taps the row again with a changed choice.
- **Camera refused**: the same `InlineMessage(… systemImage: "exclamationmark.circle")` already used for `cameraFailure`.

VoiceOver: row reads "Log from a photo, Suggested by AI. You check it before saving, button". Dialog buttons read as titled.
AX5: the row grows (title wraps, detail wraps, icon disc stays 36); the dialog is the system's.
Reduced motion: nothing animates.

| Item | EN | DE |
|---|---|---|
| Row title | Log from a photo | Per Foto erfassen |
| Row detail | Suggested by AI. You check it before saving. | KI-Vorschlag. Du prüfst ihn vor dem Speichern. |
| Row hint (offline) | Needs an internet connection. | Benötigt eine Internetverbindung. |
| Dialog | Take photo / Choose from library / Cancel | Foto aufnehmen / Aus der Fotomediathek wählen / Abbrechen |
| Camera refused | Allow camera access in Settings, or choose a photo from your library. | Erlaube den Kamerazugriff in den Einstellungen oder wähle ein Foto aus deiner Fotomediathek. |
| Declined | Meal photos are turned off. You can turn them on in Profile → Privacy and data. | Mahlzeitenfotos sind ausgeschaltet. Du kannst sie unter Profil → Datenschutz und Daten wieder einschalten. |
| Declined action | Search instead | Stattdessen suchen |

## 2. Analysing

Trigger: the photo is in hand; the `GET /v1/me` revision read and the upload run here.

**Hierarchy.** First the photo (the user's own, so the screen is recognisably theirs); second one plain sentence of what
is happening; third Cancel. No spinner, no percentage, no animated skeleton: pending is an outline.

- `SubpageScaffold(Text("Your photo"), navigation: .close(label: Text("Cancel"), .perform(cancel)))`, no trailing circles.
- Photo: `Image(uiImage:)` `scaledToFit`, full column width, max height 320, clipped to `RoundedRectangle(cornerRadius: 22, style: .continuous)`, with a 1 pt `separator` border (`Theme.Metrics.hairline`). `accessibilityHidden(true)`.
- 12 below: `PlaceholderRow(height: Theme.Metrics.listRowHeight) { Text("Looking for foods in your photo") }` (`callout`, `textSecondary`, in the outline). Under 12 s that is all.
- After 12 s a second line under it, `GroupFooter(Text("This can take a moment."))`. After the 45 s abandon rule the state becomes "Not available right now" (section 4).
- Cancel (the close circle, labelled "Cancel") stops the request and returns to the picker; nothing is sent, nothing is kept (`DELETE` if the server already holds a recognition). No confirmation: nothing has been edited.

VoiceOver: focus lands on the placeholder text; one announcement when the result arrives ("Suggestion ready: 3 foods", plural). Order: header (Cancel, title), then the sentence.
AX5: the header stacks (Cancel circle row, then the title); the sentence wraps in the outline, which grows; the photo scales to the column width (max height 320 holds).
Reduced motion: static at every setting. The step to Review is a 250 ms cross-fade, a cut with Reduce Motion.

| Item | EN | DE |
|---|---|---|
| Title | Your photo | Dein Foto |
| Progress | Looking for foods in your photo | Suche nach Lebensmitteln in deinem Foto |
| After 12 s | This can take a moment. | Das kann einen Moment dauern. |
| Cancel | Cancel | Abbrechen |
| Announcement | Suggestion ready: 1 food / %lld foods | Vorschlag bereit: 1 Lebensmittel / %lld Lebensmittel |

## 3. Review

Title: "Check your meal". Header: `SubpageScaffold(…, navigation: .close(label: Text("Discard"), .perform(requestDiscard))) { CircleButton(systemImage: "plus", accessibilityLabel: Text("Add food")) { addFood() } }`.
The pinned header puts "Add food" one tap away at every scroll position.

**Hierarchy.** First the AI label (what this is: a suggestion, to be checked); second each item's label and its amount
(the numbers the user must confirm); third the catalog matches; last Save and Discard, pinned and equal. Totals do not
exist on this screen.

Top to bottom, `VStack(alignment: .leading, spacing: GroupedListSpec.groupSpacing)` inside the scaffold's scroll:

### 3.1 AI-output label (above everything)
No design-system component exists for it (`NoteBlock` is the Coach note's content and takes `NoteBlockContent`). Build a
small private view with `NoteBlock`'s numbers (`NoteBlock.ruleWidth` 24 hairline in `textTertiary`, `labelGap` 6,
`paragraphGap` 8): hairline rule, label (`.ryft(.label)`, `textTertiary`), paragraph (`callout`, `textSecondary`).
Beside it, leading, the photo as an **88 pt thumbnail**, `scaledToFill`, clipped to the 22 pt card radius (no smaller
radius token exists; 22 on 88 reads as a soft square), 12 gap. From AX1 the thumbnail sits above the text.
The whole block is one VoiceOver element: "Suggested by AI from your photo. Check before saving. Amounts are estimates."
The photo is `accessibilityHidden`.

### 3.2 Hints from the model
Each clarification is `InlineMessage(message: <model text, verbatim>, systemImage: "info.circle", caption: "Note from the AI", announces: false, readsAsOne: true)`, 12 apart (`itemSpacing`), directly under the label. They are hints, not blocking: Save does not wait for them. Hidden when there are none.

### 3.3 One card per item (`GroupedCard`, no title, 18 apart)
Rows inside, top to bottom. Hairlines come from `GroupedCard`; custom rows use `.groupedRowHairline()`.

1. **Header row** (custom, built like `NutritionInputRow`/`nutritionField()`: 16 sides, 10 vertical, min 46):
   - Line 1: the label in `.ryft(.headline)`, `textPrimary`, wraps; `.isHeader`. Trailing, the existing remove control of `NutritionMealEditor` (`minus.circle`, `alert`, 44 × 44, accessibility label "Remove <label>").
   - Line 2, only when present, a wrapping row (`FlowLayout`, as in `NoteBlock`) of `OutlineTag`s, 8 apart: **Drink** (when the item is a drink), **Check this** (when confidence is `low`). Neutral outline, no fill, no hue.
   - Line 3: `caption`, `textSecondary`: "AI confidence: high | medium | low". Always shown for model items, the model's own word, never combined with another item's, never a number. User-added items show "Added by you" here instead.
   - Line 4, when the model gave assumptions: `caption`, `textSecondary`: "Assumed: <model text, verbatim>". One line of text (it wraps at large sizes).
2. **Catalog matches.** Candidates best first, each `GroupedRow.select(Text(verbatim: food name), detail: …, isSelected:)`. The first is preselected (the list is visibly checked, so Save is one pass); choosing another moves the checkmark. When there are two or more, a caption row above them: "Choose the closest match" (`label`, `textTertiary`). Candidate detail: brand if any, then "180 kcal for 180 g" (the catalog's kcal for **the proposed portion**, always naming that portion, so it stays true after the user edits the amount). Use `.detailParts([brand, kcal])` so AX stacks them. More than 3: the rest behind `GroupedRow.action(Text("Show more matches"), systemImage: "chevron.down")`.
   - **No candidates:** a plain row "No match in the catalog" (`callout`, `textSecondary`) and **`GroupedRow.action(Text("Search"), systemImage: "magnifyingglass")`**.
   - **With candidates:** a last row `GroupedRow.action(Text("Search for another food"), systemImage: "magnifyingglass")`.
   - Search pushes `NutritionPhotoFoodSearch` (a `SubpageScaffold` page with `SearchField` and result rows laid out like the picker's `resultRow`, one tap picks). The pick becomes the item's chosen match, listed first under the candidates. This is the one place the picker's search is needed outside the picker; it is private to the picker today (see gaps).
3. **Estimate.** `NutritionInputRow(title: Text("Estimated amount"), value:, numeric: true)` then `GroupedRow.menu(Text("Unit"), value: <current unit>)` with a `Picker` (checkmark on the current). The units offered are what the chosen food supports, as the food detail does: Grams, Milliliters (when `supportsVolume`), then its portions by `displayLabel`. The wire units stay g / ml / portion / serving. If the user picks a match that does not support the current unit, the unit row reads "Choose a unit" and Save stays off until they do. A zero, empty or invalid amount (`NutritionServingPreview.parseQuantity`) puts `GroupFooter(Text("Enter an amount above 0."))` under the card.

The amount is called an *estimate* in the field title, in the Unit/amount VoiceOver value and in the AI label; no `~`, no "approx.".

### 3.4 Add food
`GroupedCard(footer: Text("Foods at the edge of a photo can be missed. Add anything that's missing.")) { GroupedRow.action(Text("Add food"), systemImage: "plus", identifier: "nutrition.photoAddFood") }`, the same row as `NutritionMealEditor.foods`. Same action as the header's plus: it pushes `NutritionPhotoFoodSearch` and appends a card with "Added by you" and no confidence, `draft_item_id` nil. Disabled at `NutritionMealEditor.maximumItems`.

### 3.5 Meal type
`GroupedCard { GroupedRow.menu(Text("Meal type"), value:) { NutritionMealType.picker(…) } }` (as `NutritionServingMealRow`), initial value from the picker's binding. Omitted if the picker has no binding.

### 3.6 Save failure
`InlineMessage(message: "Couldn't save this meal. Your list is still here.", retry: save, details: request ID)` above the pinned bar's content, inside the scroll's end.

### 3.7 Pinned bar: Save and Discard
`.pinnedBar(caption: <why Save is off>, footnote: Text("Nothing is saved until you tap Save.")) { … }`.

- **Same visual weight:** two `PillButton`s, both `style: .secondary`, both `.regular`, equal width (`ViewThatFits(in: .horizontal)` over `HStack(spacing: Theme.Metrics.itemSpacing)` and `VStack(spacing: Theme.Metrics.itemSpacing)`, as the compact pill board does). **Not** the primary pill: its filled style would make one louder. Order rule used everywhere in this flow: the refusing action leads (left, or on top when stacked), the confirming action follows: **Discard, Save**.
- Save: `busy` while the request runs (both pills disabled, Discard dimmed). Disabled, with the reason as the bar's caption, when: no items (“Add a food to save a meal.”); any item without a chosen food (“Choose a food for each item, or remove it.”); any invalid amount or unit (“Check the amounts.”); offline (“Connect to the internet to save.”). The caption is also Save's `accessibilityHint`.
- Discard and the close circle behave alike: with **no edits** (nothing changed, removed or added) they leave at once; with edits they ask via `confirmationDialog("Discard this suggestion?")` with "Discard" (destructive) and "Keep editing". Leaving always deletes the server's recognition.
- From AX1 the bar holds the caption and the two stacked pills; the footnote moves to the end of the scroll (`GroupFooter`). At AX5 the bar stays under about a third of the screen.

### 3.8 Remove an item
The `minus.circle` removes it: 250 ms fade of the card (cut with Reduce Motion), and an `UndoToast(message: "Removed <label>", announcement: …, onUndo:)` floats at the bottom over the scroll, 12 above the pinned bar, for 10 s (the picker's `quickAdditionNoticeDuration`). Undo restores the item in place with its choices.

### Review: VoiceOver reading order
Header (Discard, title "Check your meal", Add food), AI label, hints, then per item: label (header), "Drink" / "Check this" tags read as one phrase with the label ("Pasta, Drink, Check this"), confidence, assumptions, matches (each a button with the selected trait; value "180 kilocalories for 180 grams"), Search, estimated amount (text field), unit (menu button, value), Remove. Then Add food, Meal type, the bar (caption, Discard, Save, footnote). Item cards are `.contain` groups.

### Review: AX5
Single column, no side-by-side except the tag flow. The AI block's thumbnail moves above its text. Item rows grow: label 17 → wraps over several lines; the remove control stays a 44 pt box at the trailing edge of line 1 (the label wraps beside it, never under). Candidate details stack one per line. `GroupedRow.menu` puts the unit's value under the title. Pinned bar as in 3.7. Nothing is truncated.

| Item | EN | DE |
|---|---|---|
| Title | Check your meal | Mahlzeit prüfen |
| Close label | Discard | Verwerfen |
| AI label | Suggested by AI from your photo | KI-Vorschlag aus deinem Foto |
| AI paragraph | Check before saving. Amounts are estimates. | Prüfe ihn vor dem Speichern. Mengen sind Schätzungen. |
| Hint caption | Note from the AI | Hinweis der KI |
| Drink tag | Drink | Getränk |
| Low tag | Check this | Bitte prüfen |
| Confidence | AI confidence: high / medium / low | KI-Sicherheit: hoch / mittel / niedrig |
| Assumptions | Assumed: %@ | Angenommen: %@ |
| User-added | Added by you | Von dir hinzugefügt |
| Matches caption | Choose the closest match | Wähle den passendsten Treffer |
| Candidate kcal | %@ kcal for %@ | %@ kcal für %@ |
| More matches | Show more matches | Weitere Treffer zeigen |
| No match | No match in the catalog | Kein Treffer im Katalog |
| Search | Search | Suchen |
| Search more | Search for another food | Anderes Lebensmittel suchen |
| Amount field | Estimated amount | Geschätzte Menge |
| Unit | Unit | Einheit |
| Unit unset | Choose a unit | Einheit wählen |
| Amount error | Enter an amount above 0. | Gib eine Menge über 0 ein. |
| Remove (VO) | Remove %@ | %@ entfernen |
| Removed toast | Removed %@ | %@ entfernt |
| Add food | Add food | Lebensmittel hinzufügen |
| Add food footer | Foods at the edge of a photo can be missed. Add anything that's missing. | Lebensmittel am Rand eines Fotos können übersehen werden. Ergänze, was fehlt. |
| Save / Discard | Save / Discard | Speichern / Verwerfen |
| Footnote | Nothing is saved until you tap Save. | Gespeichert wird erst, wenn du auf „Speichern“ tippst. |
| Save off: empty | Add a food to save a meal. | Füge ein Lebensmittel hinzu, um eine Mahlzeit zu speichern. |
| Save off: no food | Choose a food for each item, or remove it. | Wähle für jeden Eintrag ein Lebensmittel oder entferne ihn. |
| Save off: amounts | Check the amounts. | Prüfe die Mengen. |
| Save off: offline | Connect to the internet to save. | Verbinde dich mit dem Internet, um zu speichern. |
| Discard dialog | Discard this suggestion? / Keep editing | Vorschlag verwerfen? / Weiter bearbeiten |
| Dialog message | Your changes won't be saved. | Deine Änderungen werden nicht gespeichert. |
| Save failed | Couldn't save this meal. Your list is still here. | Die Mahlzeit konnte nicht gespeichert werden. Deine Liste ist noch da. |

## 4. Nothing found, failed, no connection (and the other outcomes)

Same cover, same header (`.close(label: Text("Close"))`, title "Your photo"). Content, 12 apart:
the 88 pt thumbnail (as 3.1, leading, hidden from VoiceOver), then one
`InlineMessage(message:, systemImage:, details: request ID, retryTitle:, retry:, action:, announces: true)`. The sentence is
`callout` `textPrimary`; the actions are the message's own text buttons (44 pt, underlined at 35 %); the glyph is neutral
ink (`severity: .neutral`, no coral: a failure here is not the user's fault). One sentence, one action, except where noted.
Hierarchy: the sentence first, the action second, the thumbnail last.

| State | Trigger | EN | DE | Action |
|---|---|---|---|---|
| Nothing found | 200, no items | No food found in this photo. | In diesem Foto wurde kein Lebensmittel erkannt. | **Try another photo** (reopens the source dialog) and **Search instead** (two links, the one exception) |
| Failed | 5xx other than the unavailable case, unreadable answer | The photo couldn't be read this time. | Das Foto konnte diesmal nicht gelesen werden. | **Try again** (new `client_request_id`) |
| No connection | offline, transport error | No connection. Check it and try again. | Keine Verbindung. Prüfe sie und versuche es erneut. | **Try again** (glyph `wifi.exclamationmark`) |
| Used up today | `recognition_quota` | Today's photo logs are used up. | Die Foto-Erfassungen für heute sind aufgebraucht. | **Search instead** (no retry, no promise of when) |
| Not available now | 503 / 45 s abandoned / `recognition_not_open` at the start | Photo logging isn't available right now. | Die Foto-Erfassung ist gerade nicht verfügbar. | **Search instead** |
| Photo can't be used | `image_unsupported`, unreadable file | This photo can't be used. Try another one. | Dieses Foto kann nicht verwendet werden. Versuche ein anderes. | **Try another photo** |
| Suggestion expired | 24 h passed, `recognition_not_open` on confirm | This suggestion has expired. | Dieser Vorschlag ist abgelaufen. | **Try again** (re-sends the photo if the app still holds it, otherwise opens the source dialog) |

- "Search instead" closes the cover and focuses the picker's search field. "Try another photo" opens the source dialog over the cover.
- `ai_consent_required` and `consent_changed` are not states of their own: they send the user back to the consent sheet (choice `nil`) or to the declined message (choice `declined`), then close the cover.
- No sentence apologises, blames or says "oops". No retry loop text beyond `InlineMessage`'s own "Trying again…".

VoiceOver: the message announces itself; order thumbnail (hidden), sentence, action(s). AX5: glyph above the sentence, actions stacked, 44 pt targets (all `InlineMessage` behaviour). Reduced motion: the state change is a cut.

Buttons' strings: "Try again" / "Erneut versuchen"; "Try another photo" / "Anderes Foto versuchen"; "Search instead" / "Stattdessen suchen"; Close / "Schließen".

## 5. AI consent sheet (purpose `meal_photo`)

Its own screen, never inline, never part of a general terms screen. Opens from the entry row when the choice is `nil`, and
from Profile's "Allow" when the choice is `declined`.

- `SubpageScaffold(Text("Meal photos"), navigation: .close(), isSheet: true)`, `.presentedRoot()`, **only the `.large` detent** (`.presentationDetents([.large])`) so the text is never half-hidden. The close circle (VoiceOver "Close") is **no answer**: nothing is stored, the next tap on the photo row asks again.
- Content, `VStack(alignment: .leading, spacing: Theme.Metrics.itemSpacing)`:
  1. Heading, `.ryft(.title)`, `textPrimary`, `.isHeader`.
  2. **What is sent, and to whom** (one string, the only string in the app that names the recipient, key `mealPhoto.consent.sent`), `body`, `textPrimary`.
  3. Not kept, `body`, `textSecondary`.
  4. Suggestions can be wrong, `body`, `textSecondary`.
  5. Where to change it, `body`, `textSecondary`.
  6. The policy link: the existing "Read the policy" link of Profile → Privacy (`InlineLink.styled`, opens `model.policyPage.url` through `safariSheet`), `callout`.
- 24 below (`sectionSpacing`), the two buttons, then a `caption` `textTertiary` line.
- **Equal buttons.** `PillButton(…, style: .secondary)` ×2, `.regular`, equal width, same height, same type, same outline; side by side while they fit, stacked from AX1 (`ViewThatFits`). The order rule of section 3.7: **Don't allow, Allow** (leading/top, then trailing/bottom). Neither is focused, preselected, tinted or `.primary`. No timer, no delay before they enable, no auto-dismiss. The buttons are in the content (after the text), **not** in a `pinnedBar`, so they come after the text in reading order.
- While the choice is sent, the tapped button is `busy` and the other disabled. On failure: `InlineMessage("Your choice couldn't be saved. Try again.", retry:)` above the buttons; the sheet stays.
- After Allow: sheet closes and the source dialog opens. After Don't allow: sheet closes; the picker shows nothing new (the row stays; tapping it shows the declined message).
- Previews: dark, German, AX5 (the text alone is about three screens at AX5; the buttons are reached by scrolling, and that is intended).

VoiceOver: focus starts on the header title, then the close circle, the heading, the paragraphs in order, the link, the two buttons. Both buttons read "Allow, button" / "Don't allow, button" with no hint. AX5: heading and paragraphs wrap, buttons stack. Reduced motion: system sheet transition only.

| Item | EN | DE |
|---|---|---|
| Header title | Meal photos | Mahlzeitenfotos |
| Heading | Let AI suggest foods from your photos? | KI Lebensmittel aus deinen Fotos vorschlagen lassen? |
| Sent (`mealPhoto.consent.sent`) | When you log a meal from a photo, RYFT sends the photo and your app language to Anthropic (USA). Anthropic's AI suggests the foods and amounts. | Wenn du eine Mahlzeit per Foto erfasst, sendet RYFT das Foto und deine App-Sprache an Anthropic (USA). Die KI von Anthropic schlägt Lebensmittel und Mengen vor. |
| Kept (`mealPhoto.consent.kept`) | The photo is not kept. The text of the suggestion is kept for 24 hours. | Das Foto wird nicht gespeichert. Der Text des Vorschlags wird 24 Stunden aufbewahrt. |
| Check (`mealPhoto.consent.check`) | Suggestions can be wrong. Nothing is saved until you check the list and tap Save. | Vorschläge können falsch sein. Gespeichert wird erst, wenn du die Liste prüfst und auf „Speichern“ tippst. |
| Change (`mealPhoto.consent.change`) | You can change this any time in Profile → Privacy and data. | Du kannst das jederzeit unter Profil → Datenschutz und Daten ändern. |
| Link | Read the policy | (the catalog's existing string) |
| Buttons | Don't allow / Allow | Nicht erlauben / Erlauben |
| Line under | Search and barcodes work either way. | Suche und Barcode funktionieren in beiden Fällen. |
| Failure | Your choice couldn't be saved. Try again. | Deine Auswahl konnte nicht gespeichert werden. Versuche es erneut. |

**Recipient rule.** "Anthropic (USA)" appears in exactly one string per language, `mealPhoto.consent.sent`, a complete
sentence with no interpolation of the recipient. Any other place that must name the recipient (Profile's footer) renders
that same string, so changing the recipient is a one-string edit per language. Do not put it in code, in a second string,
or in a comment that Codex might "sync".

**Declined earlier** (user chose Don't allow, now taps the row): shown in the picker as the Declined message in section 1
("Meal photos are turned off. You can turn them on in Profile → Privacy and data.") with the one action "Search instead".
It names where to change it and does not reopen the sheet by itself.

## 6. Profile → Privacy and data: the meal-photo choice

Shown **only once the user has answered** (`ai_consents.meal_photo.choice != nil`), so withdrawal is as easy as the grant
and the row never advertises the feature to someone who has not met it. A new card in `ProfilePage.sections(.privacyAndData, …)`
**after "Health-data consent"** and before "Analytics" (new `ProfilePage.Section.ID`, e.g. `.mealPhotoAI`; the exhaustive
`switch`es in `ProfileRows.swift` and `ProfilePageCard` need the case; footer `true`).

- `GroupedCard(Text("AI meal photos"), footer: …)` with two `GroupedRow.select`: **Allow** (`isSelected` when `granted`) and **Don't allow** (`isSelected` when `declined`). The checkmark is the current choice; both options are visible at once, equal rows.
- **Don't allow** applies at once (no dialog); the checkmark moves.
- **Allow**, when the choice is `declined`, opens the consent sheet of section 5 (the grant is only ever given after the text has been shown). `hint`: "Shows what is sent first."
- Footer (`GroupFooter` stack, as `FooterStack`): the **same** `mealPhoto.consent.sent` string, then the **same** `mealPhoto.consent.kept` string. A failed change shows `InlineMessage("Your choice couldn't be saved. Try again.", retry:)` above them. While the request runs, the tapped row shows `busy` semantics via `.disabled` on both rows.
- Identifiers: `profile.mealPhotoAllow`, `profile.mealPhotoDeny` (new `ProfileRow` cases).

VoiceOver: "AI meal photos" is a group header; each row is a button, the chosen one has the selected trait ("Allow, selected").
AX5: rows grow, the footer paragraphs wrap. Reduced motion: none.

| Item | EN | DE |
|---|---|---|
| Card title | AI meal photos | KI-Mahlzeitenfotos |
| Rows | Allow / Don't allow | Erlauben / Nicht erlauben |
| Allow hint | Shows what is sent first. | Zeigt zuerst, was gesendet wird. |
| Footer | the strings `mealPhoto.consent.sent` and `mealPhoto.consent.kept` | the same, German |

## 7. Camera usage text (`NSCameraUsageDescription`)

Today (English, `Ryft/Info.plist`): "RYFT uses the camera to read a food barcode when you choose to scan it." New:

| | Text |
|---|---|
| EN | RYFT uses the camera to scan a food barcode or take a photo of your meal, only when you choose to. |
| DE | RYFT nutzt die Kamera, um einen Barcode zu scannen oder ein Foto deiner Mahlzeit aufzunehmen, nur wenn du das auswählst. |

Change the literal in `Ryft/Info.plist` (EN) and the `NSCameraUsageDescription` entry in `Ryft/Resources/InfoPlist.xcstrings`
(en and de; the file exists). It does not mention AI or the recipient: that is the consent sheet's job, and iOS shows this
text at the moment of the camera prompt.

## Where the design system lacks something (and what I use instead)

1. **AI-output label.** No generic component; `NoteBlock` is hard-wired to the Coach note. Use a small private view with `NoteBlock`'s public numbers (rule 24, gaps 6 / 8). Candidate for `Design/` if Coach grows a second AI surface.
2. **Small image radius.** No token below 22. Thumbnail is 88 pt at the 22 pt card radius.
3. **Equal button pair.** No component; two `.secondary` `PillButton`s in a `ViewThatFits` (the pattern of the compact pill board). The primary pill is deliberately not used.
4. **Item-scoped food search.** The picker's search results (`resultRow`, `search`, paging) are private to a 977-line view. For "Search" and "Add food" in Review, Codex either extracts a small result list or writes `NutritionPhotoFoodSearch` with `SearchField` + `GroupedRowLabel` rows. It must not copy the whole picker; one page, one tap picks.
5. **Tags that wrap.** `OutlineTag` takes a `String` and wraps at accessibility sizes, but there is no wrapping row of tags; use `FlowLayout` (used by `NoteBlock`).
6. **Camera.** The system camera (`UIImagePickerController`) has system chrome (Use Photo / Retake). Accepted for the alpha; a custom `AVCaptureSession` camera is out of scope and would need the same Nocturne controls.
7. **`InlineMessage` "retryTitle".** It takes a `LocalizedStringKey`: "Try another photo" must be in the catalog like any key.
8. **Destination name.** The owner's brief says "Profile → Privacy"; the page's actual title is "Privacy and data". The copy uses the title so the user can find it.

## Decisions to confirm with the owner

- The best candidate is **preselected** so one pass reaches Save; the alternative (nothing preselected) needs a tap per item and was rejected as noise, since every card says "Check before saving".
- "Add food" is both a pinned header circle and a row at the end of the list.
- Declining the consent sheet costs nothing: the row stays, the picker is unchanged.
