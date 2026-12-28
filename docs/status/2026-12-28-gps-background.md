## GPS background recording (2026-12-28)

Branch `fix/gps-background`

- **Done.** Merged #328 as 619214fc. Enabled Location Updates for the app in Xcode. Updated the English and German purpose strings and onboarding. Verified the development signature and the four background modes in build 1.1.0 (20261228.215312). All 148 selected simulator tests passed. The opt-in Core Location switch test passed twice on separate simulators. Reviewed the DE/EN captures against Direction, including large text. Local lint passed.
- **Open.** [GPS test and acceptance steps](../work/2026-12-28-gps-background/README.md). No simulated route counts as a locked outdoor test. Recheck the 28 beta cases on the actual internal TestFlight build, including the minimum OS, real providers, APNs and next-day HealthKit delivery.
- **Blocked on Apple, Supabase or the owner.** A distributed candidate containing this change, an accessible test iPhone and an approved account with recording enabled are needed for live acceptance. No flag changes or external distribution.
