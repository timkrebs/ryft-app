# D3d · Failures from the lead's run after D3c (do first, then D5)

1. `RyftAgeViewTests.refusalsAndUnreadableAnswersClearTheCardAndScreen(status: 403, code: .consentRequired)` line 94:
   expected `api.calls == ["age", "age", "config"]`, got `["age", "age"]`. D3c dropped the config (and /v1/me) re-read
   after an Age `403 consent_required`. Keep D3c's rule (no account-wide refusal, offer review only when the grant
   differs from the current policy), but the "current policy" must come from a fresh read: restore the config and
   /v1/me re-read the flag-off model did before comparing. Keep the test's expectation.
2. `DirectionStringTableTests` (Every localized use in Ryft/Direction/ …):
   - `DirectionRyftAge.swift:117: Text(format.text("request_id_value", locale: …) has no tableName: "Direction"` → use
     `Text(String(…))` like the rest of Direction.
   - `DirectionProfileResourcePages.swift:16: Text(verbatim:)` outside the Debug controls → `Text(String(…))`.
   - `DirectionWhatsNewSheet.swift:26/33/34: Text(verbatim:)` → `Text(String(…))` (if D4 hasn't already).
