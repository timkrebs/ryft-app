## TestFlight field checks · 2026-12-30

Branch `docs/testflight-field-checks-364`

- **Done.** Merged #364 at f59864c6. Verified the installed TestFlight version 1.1.0 (20261230.083434) on the connected iPhone 16 Pro running iOS 27.2.1. Added [step-by-step checks](../work/2026-12-30-testflight-pilot-355/Vor-Ort.md) for the pilot account.
- **Device.** Relaunched the verified TestFlight app over USB in airplane mode with Wi-Fi off. Owner confirmed all four tabs, data age, diary day switch and refresh on reconnect. A correctly read offline barcode did not identify a product. No product appeared online either. The preview repeatedly failed, including on first open with USB disconnected. The owner reported over nine seconds to open. The stock camera also failed temporarily. A specific cause has not been established.
- **GPS.** Owner confirmed an outdoor walk with the screen locked, a stable pause, resume, plausible timing and distance and a plausible review. The test was discarded with no active recording left. Reopening a saved GPS result and a controlled signal interruption remain unverified.
- **Open.** Reproduce the preview fault and time startup and re-entry. Compare a confirmed catalog item via scan and manual entry. Check missing offline data and permission denial separately. See the [matrix](../work/2026-12-30-testflight-pilot-355/Abnahme.csv).
- **Blocked on Apple, Supabase or the owner.** Repeat on minimum OS hardware and with a control account. Platform write and reconciliation evidence is outstanding. Public beta on hold.
