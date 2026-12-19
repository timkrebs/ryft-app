# Ticket B2: consent list, Apple Health entry IDs, the export and the withdrawal's erasure copy (items 7–9)

Read `codex-common.md` first (same folder). Its rules apply. Slice A and B1 are in the tree, uncommitted; leave them as
they are. The contract: `git -C ../plattform show origin/main:docs/API.md` (never pull or check out in `../plattform`).
Review classes 1, 3, 6, 8 and 9 apply in full here.

## 7a. Consent list
The app has no per-feature consent version list for the training import (the server decides with `403
consent_required`). Don't invent one. Hydration's list is `AnalyticsCatalog.namingPolicyVersions["hydration_action"]`:
add `"2026-12-22"` there, and only there. Update the test that pins that dictionary (`AnalyticsPolicyGateTests`) and add
an assertion that `hydration_action` passes under consent and policy `2026-12-22`. Change no copy.

## 7b. Apple Health entry IDs
`HydrationHealthJournal` (`Ryft/Features/Hydration/HydrationHealthJournal.swift`) stores, per account, the IDs of the
Apple Health entries RYFT wrote (`Application Support/HydrationHealth`). On **sign-out** and on **account deletion**, the
app deletes that account's stored list (file and in-memory cache). Find where sign-out and the confirmed account deletion
wipe the account's local data (`git grep -n -E 'wipe|signOut|deleteAccount' -- Ryft/App Ryft/Auth Ryft/Environment
Ryft/Features/Profile`), and do it there, once. Nothing may write the list again for the signed-out account afterwards
(an in-flight Health write that finishes after the sign-out must not recreate it). Tests: one for sign-out, one for
account deletion. Each fails without the change and checks that the file is gone and that a later read is empty. Note in
your answer that RYFT then can't remove the entries it wrote to Apple Health for that account (#430 says so).

## 8. Export my data includes drinks and NFC tags
Profile → Privacy → "Export my data" (`Ryft/Features/Profile/DataExport.swift`) fetches `GET /v1/me/hydration-export`
(read its shape in API.md; mirror it in `Networking/Models.swift` if it isn't there, plus a fixture-decoding test from
API.md's example) and puts it into the shared JSON under its own top-level key. Follow the export's existing pattern for
the other sections. If the call fails (network, 4xx/5xx, decode), the export says so under that key, and in the UI
where the export already reports a partial result (find how it reports one, if it does), instead of leaving it out. If
the account has hydration off (feature flag), follow what the export does for other off features, and say what you did.
Demo mode must not call the network. Tests: the call answers → drinks and tags are under the key; the call fails → the
export states the failure and still contains everything else. No account ID or tag ID goes to logs or breadcrumbs.

## 9. The withdrawal's erasure copy
`ProfileViewModel.withdrawalConsequences` (the health-data consent withdrawal's confirmation):
- When the **account's consented privacy version** (the grant being withdrawn) is `2026-12-22` or later (compare ISO
  dates), the confirmation says exactly:
  EN: "Withdrawing your health-data consent erases your health data (Section 8). If you want a copy, export it first, and
  ask us for anything that is available on request before you withdraw."
  DE: „Widerrufst du deine Einwilligung in die Gesundheitsdatenverarbeitung, werden deine Gesundheitsdaten gelöscht
  (Abschnitt 8). Möchtest du eine Kopie, exportiere sie vorher und frag uns vor dem Widerruf nach allem, was es nur auf
  Anfrage gibt.“
- When it is older, or unknown, the current text stays word for word.
- The confirmation offers "Export my data" **before** the withdraw button, on both the flag-off and the flag-on
  (Direction) path, and opens the same export as Profile → Privacy. Reuse the existing "Export my data" string key; no
  new copy except the two sentences above (EN source + DE in the catalog the confirmation already uses).
- Tests: one for a `2026-12-22` account (new text + the export action listed before withdraw), one for a `2026-12-17`
  account (old text). Each fails without the change.

## Answer
As in `codex-common.md`, plus: which key the export uses and what a failure looks like in the file; where sign-out and
deletion now delete the list; which version decides the erasure text.
