# Direction week on-device checks

Use a test account and a test build with Direction enabled. Keep the phone's existing data and permissions.

- [ ] From Welcome, choose a goal and rhythm. Go Back from account sign-in. Check that the week and selections remain. Cancel Apple or Google, then verify a subsequent sign-in cannot silently apply that choice.
- [ ] Check the consent and crash decisions separately. Go Back from About You to Goal and return. Confirm the draft and estimates remain. Try Skip and explicit clearing separately. Switch accounts and check that no draft follows.
- [ ] Try Apple Watch, Garmin, Suunto, Apple Health, Other device and No watch. Check the offered data types, connection denial and retry, capacity fallback and Continue after success. No watch should survive session expiry before crash reports without a Health prompt.
- [ ] Check outdoor setup with and without recording available. Verify the location explanation precedes the system request and the recording and Live Activity clocks stay in sync.
- [ ] Try Today → Recovery, My Focus, Health chips, Manage, goal and icon options, sport selection and adding two exercises. Tap again during motion. Scroll away and return. Check for immediate input, no repeated entrances and stable charts.
- [ ] Repeat with VoiceOver, Reduce Motion, Low Power Mode and quiet motion separately. Check single reachable Welcome, Close, My Focus and Effort controls on Today when shown. Check large text and English/German labels.
