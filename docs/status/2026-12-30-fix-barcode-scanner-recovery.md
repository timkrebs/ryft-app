## Scanner recovery and catalog evidence · 2026-12-30

Branch `fix/barcode-scanner-recovery`

- **Done.** Merged #365 at 47bc6746. Two read-only online checks on the installed 1.1.0 (20261230.083434) pilot returned the empty-match view for the same valid code in both input lengths. Neither used the camera or saved a meal. See [field evidence, platform handoff and retest](../work/2026-12-30-barcode-scanner-recovery/README.md).
- **Done.** Configure the camera off the main actor, attach before starting, wait for preview readiness and allow bounded recovery. Barcode prioritizes speed. Meal photos retain photo quality. Add local setup timing without product data. Distinguish invalid digits, offline, failure and empty results. Allow a scoped recent name without a serving or permission to write.
- **Verified.** make lint passed. The first simulator run was interrupted and the hosted retry test needed an active scene. A fresh complete run passed 176 tests across 11 suites without build warnings. Reviewed simulator captures of both scan modes, retry, cached label and empty results in DE/EN including large type. The Fuel parent frames (116:1024 and 148:1864) do not specify these states. Checked the Direction components, spacing, contrast and controls.
- **Open.** Verify moving frames, real timings, immediate reopen, interruptions and detection with a known catalog hit on new TestFlight bits. A rendering flag does not prove that the scene moves. No performance claim or public beta sign-off.
- **Blocked on Apple, Supabase or the owner.** The platform builder needs to trace the active deployment, import, mapping and visibility. Physical camera checks need the owner and minimum OS hardware.
