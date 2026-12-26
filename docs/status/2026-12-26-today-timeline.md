# Today panorama and activity week

Branch feat/today-timeline

## Done
- Direction Today uses the live first name, clock, native companion artwork and time-of-day poses. A tap on Pli triggers a reaction, the briefing opens recovery.
- The Monday–Sunday selector and weekly sheet use cached Train rows, including local entries. Only the visible selected day through today is refreshed. The active workout pill takes precedence over inline resume.
- Add activity uses the existing manual picker where enabled. Diary, meal and water shortcuts follow the available app routes.
- iPhone 17e simulator, German demo. Compared the week, panorama and activity layout against the selected prototype. Strict build, lint, style and targeted tests cover week boundaries, selection, future days and existing Train and Today flows.

## Open
- Check on a physical device with real sync, backgrounding and accessibility settings. Verify the weekly count after remote backfill. It counts currently known entries, not a server total.
- The live illustration defaults to Pli. No sample XP, coach responses, weight entry or unconfirmed scheduled workouts. Check-in and loading states keep priority.

## Blocked on Apple, Supabase or the owner
- No signing blocker. Account companion progression and dated training commitments need the contract confirmation in docs/API_REQUESTS.md.
