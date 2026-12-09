## 2026-12-09 · Coach consent entry

PR: TBD

- Done. Nutrition and Today can open health consent when the coach reports it missing. A tap reconciles the account and policy, and a confirmed agreement refreshes the brief.
- Done. Profile → Developer shows the policy and consent versions, pending agreement age and recorded consent gate.
- Done. Device test 1 (4d348d2b): the sheet opened and closed at once. The tap's `/v1/me` re-read changed `granted_at` by a fraction of a second. The brief, bound to the grant exactly, went with it, and the tap fell back to the Why sheet, which closed as the brief's owner moved. Fixed: the tap keeps the brief's word and never opens Why over a brief that went. The hosted test is `CoachConsentSheetHostedTests`.
- Open. The owner will check the Nutrition row, agreement and refreshed setup on the affected iPhone.
- Blocked. None.
