# Package D · device checklist for the owner (final: the READY FOR DEVICE report quotes 1–10)

0. The Debug build opens Direction by default. If it doesn't: Profile → Advanced → Debug builds only → Feature flags →
   `app.design_direction` on, then relaunch. For RYFT Age, also switch on `age.enabled` there if your account isn't
   in its rollout.
1. **Profile:** tap your initials on Today. The card shows your name and "Synced HH:MM · <your sources>". Goal,
   Notifications (On/Off), Units and Bedtime and wake show your values. Scroll down to More: Devices and sync, Apple
   Health, Privacy, What's new "1.0", How RYFT scores, Help, Rate RYFT, Privacy policy, Terms, Licences and Log out.
2. **Body and baselines:** birth year, weight, max HR and sleep need are the same as in the old app's Profile. Change
   the weight and see it stay after a pull to refresh.
3. **Notifications:** switch Morning summary off and on. Kill the app, reopen it, and check the switch kept its state.
   "New data" says Coming soon.
4. **Bedtime and wake:** drag the dial and see Wake change. Wind-down reminder on gives a reminder at bedtime minus N
   min.
5. **Devices and sync:** "Last sync … · N sources" matches your sources. Sync now runs. Garmin says Coming soon. Apple
   Health says Connected.
6. **Privacy and data:** tap Health data processing and see Withdraw consent and Read the policy. **Don't withdraw on
   your main account.** Export my data produces a file, and Anonymous usage data and Crash reports switch.
7. **What's new / Help / Legal / Advanced:**
   - What's new shows "RYFT 1.0 · Build N · December 2026" and three highlights.
   - Help: Report a problem and Request a feature open the form; Contact support opens Mail.
   - Legal shows the policy version and opens the full policy.
   - Advanced: Recalculate scores runs.
8. **RYFT Age:** Health → RYFT Age shows your age, "x years younger/older than your calendar age", the ruler, "What
   shapes it" with your own values, and no "next update" line. Compare it with the old app's RYFT Age: same numbers.
9. **Fuel:** the Fuel tab shows the frame with "—" everywhere and "Coming soon" at the bottom. Taps do nothing.
10. **RYFT Plus:** Profile → the RYFT Plus card opens the Plus page with "Coming soon" under a disabled Continue.
    Restore does nothing, and Close returns to Profile.
11. **Account switch (optional, with a test account):** log out and sign in as another account. Profile, Age and
    Devices show nothing of the first account.
12. **What's new on Today:** installing this build over the app you have counts as an update, so the first time Today
    shows, a sheet rises with "What's new", "RYFT 1.0" and the same three highlights as Profile → What's new. Tap
    Close (or Continue, or the dimmed area above it): it goes, and it stays gone when you switch tabs, kill and reopen
    the app, or log in as another account. To see it again: Profile → Advanced → Debug builds only → Feature flags →
    the **What's new** card at the bottom → **Show What's new again** (the line above it then reads "Seen build: none").
    Close Feature flags and Profile, and the sheet opens on Today. It never opens on Train, Health or Fuel, or while
    Profile is open. (After deleting the app and installing fresh, it doesn't open by itself; use the same button.)
13. **Package C beside D (after the 2026-12-18 merge):** Feature flags → "Demo data: a morning without a night" (the app
    relaunches) → Today shows the check-in offer, and tapping it opens the three questions. Then switch the demo off
    again. Train opens its pages, and Quick Add → Start workout opens the start sheet.
