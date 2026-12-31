## Barcode device retest · 2026-12-31

PR #378 · `docs/barcode-device-checks-371`

- **Done.** Verified 1.1.0 (20261231.003550) on the iPhone 16 Pro running iOS 27.2.1. Tag 97751d1c includes #371 and has the same scanner and nutrition sources as 07a04c7a. [Field record](../work/2026-12-30-barcode-device-checks-371/README.md).
- **Device.** System camera worked unplugged. The first RYFT launch showed a completely black screen without controls after at least six seconds. Home and return restored the preview. All five immediate reopens, another launch via Today and one after a full app restart showed a moving image in under a second each according to the owner. Help restarted the camera with a delay. A valid scan matched manual entry with empty online results. Invalid digits prompted correction.
- **Follow-up.** The owner confirmed correct offline digits and automatic lookup on reconnect, again with no product. The exact offline hint and the build during the network transition were not confirmed. For the cable check, the iPhone 16 Pro connected over USB reported iOS 27.2.1 and 1.1.0 (20261231.083633). The tag points to 4187db3c, which includes #371 with unchanged scanner sources. Device results are separated by build.
- **Open.** First presentation still fails intermittently. Check presentation, foreground state and preview readiness independently. No camera sign-off.
- **Blocked on Apple, Supabase or the owner.** A verified product and minimum OS hardware are missing. Confirm catalog coverage with the platform builder.
