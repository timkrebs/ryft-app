## feat/direction-s: pull to refresh and automatic freshness (package S, RFT-222)

PR: `direction: sync that feels instant, pull to refresh and one banner` (branch `feat/direction-s`).

**Done** (device-tested by the owner on 2026-12-16 06:20, "passt"; plan, timeline and decisions in
`docs/work/2026-12-15-direction-sync/`)
- Timeline of every sync trigger and its gaps (`timeline.md`). Fixed: resting HR and respiratory rate observed
  `.immediate` (G1); a foreground ≤ 5 min after a background upload with days still pending runs the home sync and
  re-reads after scoring (G2); after a scoring cut-off, a bounded foreground follow-up at 5/15/45 s (G3); the catch-up
  banner only for real catch-up (G5); `sync` log lines with public reason codes (G7).
- Direction pull to refresh on Today, Recovery, Sleep, Effort, Health, Train and Profile's Body, Devices and Apple
  Health pages, through the flag-off path (`ScreenModels.pullToRefresh`); VoiceOver "Refresh" action on the page title;
  light haptic on a pull. Numbers change with a numeric transition; Reduce Motion swaps without animation.
- **One sync indicator** (owner's device finding, 2026-12-15 19:10, overrides Figma `137:1033` for this indicator): the
  small status line above the title is gone; the "Data catching up" banner below the title carries Updating (spinning
  ring), Data catching up, offline ("You're offline") and a sync error ("Couldn't update"), and nothing when idle. One
  line title; "Synced to" with the clock today, date and clock on another day. 0.4 s / 0.6 s timing on the banner;
  VoiceOver reads it once per state. Screens: Today, Health, Train (tab pages); Recovery and Sleep details; Effort;
  Profile and its Body, Devices and Apple Health pages. A pull shows the banner in Updating.

**Open**
- Not yet checked on the device (goes into packages M and H): every §0.4 state per screen seen once, and motion,
  haptics and Reduce Motion per screen.
- The banner's new states have no Figma frame; checked against the banner's own frame and the Direction tokens.

**Verified only in the simulator and unit tests:** background delivery and `BGAppRefreshTask` timing need the device.
