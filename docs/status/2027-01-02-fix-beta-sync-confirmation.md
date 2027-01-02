# Confirm a delayed sync on the open Today tab
Branch `fix/beta-sync-confirmation`

## Done

- After a late current status, the manual status check and the existing scoring follow-up can retry the Today read once after two seconds. The retry checks session, access, network, the current status and the latest upload. No extra status poll, HealthKit read, upload or analytics event. If verification still fails, the indicator stays unconfirmed.
- The expanded stale panel explains the unconfirmed day in English and German and shows the last sync time once. Its retry control has a 46 pt minimum and a rectangular hit area. Compared hosted simulator captures at normal and accessibility sizes to Direction tokens and SyncPulse. The control failed the new 44 pt check at normal size before the change.
- Local lint, SwiftFormat and SwiftLint on changed Swift files and 308 selected unit and hosted tests passed. These include the status check, subsequent day and briefing reads, suspension, access changes, Garmin, independent meal and hydration permissions, refused drafts, sign-out and export.

- Four simulator UI tests passed for interruption, large type, reopening Today, manual sync and the knowledge article in Devices. Screenshots use Debug demo data.

## Open

- On the internal build, leave Today open through a delayed score and tap Check status once. Compare the displayed time and final readings, then try foregrounding and VoiceOver. The original account's response sequence remains unverified.

## Blocked on Apple, Supabase or the owner

- Real HealthKit delivery and a delayed production score need a device check. Meal and water write access still depends on the platform rollout.
