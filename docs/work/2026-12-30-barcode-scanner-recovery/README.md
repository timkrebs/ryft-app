# Barcode scanner and catalog verification · 2026-12-30

## Field evidence before this change

See the [original field run](../2026-12-30-testflight-pilot-355/Vor-Ort.md). The owner observed repeated black previews, including without USB, and a launch over nine seconds. The system camera was temporarily affected as well. A valid code was read once. The cause of the device failure is still unconfirmed.

Two online lookups on the same iPhone 16 Pro, TestFlight 1.1.0 (20261230.083434), used manual entry with the pilot account. Both the exact EAN-13 and its left-padded GTIN-14 passed validation. Both reached the completed empty-result view with name search and rescan. Neither showed invalid input, an offline warning or a product. Both returned to Today. No camera, diary writes or product creation. This is UI evidence, not a network trace or a database inspection. The identifier stays outside source control.

## Platform builder

Use the test code provided separately. Start read-only and use aggregate results only.

1. Confirm the API revision and active catalog release serving the pilot. Verify a known active, public positive control through the same authenticated POST /v1/nutrition/foods/barcode path. Record status and match count only.
2. Check the source snapshot, market inclusion, validation, deduplication and publication for this code, preserving leading zeroes as text. Check the canonical 14-digit key against nutrition.barcodes.
3. For that key count distinct linked foods, active public foods and results visible to the authorized caller. In backend/internal/store/nutrition_catalog.go on main, nutritionBarcodeSQL requires active status and public or caller ownership. Market affects ordering. Verify the deployed revision before attributing the result to that query.
4. If the key is absent, identify the first missing stage or rejection reason. If present without active public foods, check publication and mapping. If active and public but invisible, check environment, routing and response mapping. Do not expose private rows or change visibility to force a hit.
5. Verify identical product sets for both input lengths, an unknown valid control with empty matches, and the known positive control. Report the first failing stage, deployment revision, proposed fix and regression evidence. A genuine coverage gap requires a verified source before import.

## Device exit criteria on a new build

- On the same phone, time tap to first moving frame on a cold open and five immediate close/reopen cycles. Compare with the prior build under the same conditions. Record the individual timings and any stalls. In Instruments, camera-start measures authorized setup to preview readiness or stop. It excludes permission prompts and sheet presentation. A timeout is a failure, never a successful latency sample.
- Check background/return, mode switch, interruption, denied access and a retry. The shutter must stay disabled until preview readiness. If the OS still reports a frozen preview as running, use Help to restart. Verify manual entry, search and close remain reachable. No automatic photo or barcode submission.
- Scan the known positive control and compare with manual entry. Check an unknown code and a malformed code separately. Test offline without a cached item, reconnect on the same screen and repeat with a recent unambiguous hit. Never infer a serving from a label or enable writes on a read-only account.
- Repeat on minimum OS hardware. Keep camera acceptance open until live preview, timing, detection and a positive catalog control have been verified.
