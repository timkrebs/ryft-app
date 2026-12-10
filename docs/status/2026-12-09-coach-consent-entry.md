## 2026-12-09 · Coach consent entry

PR: TBD

- Done. Nutrition and Today can open health consent when the coach reports it missing. A tap reconciles the account and policy, and a confirmed agreement refreshes the brief.
- Done. Profile → Developer shows the policy and consent versions, pending agreement age and recorded consent gate.
- Device test 2. A coaching pilot `403 consent_required` briefly opened account consent before the account check dismissed it. Both coaching reads now handle the refusal locally, and a current grant shows the privacy-update message. The earlier tap fix `41edba7a` was reverted.
- Open. The owner will check the Nutrition row, agreement and refreshed setup on the affected iPhone.
- Blocked. None.
