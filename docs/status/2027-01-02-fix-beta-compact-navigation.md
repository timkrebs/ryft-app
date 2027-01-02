# Keep Health sparklines under the finger

Branch `fix/beta-compact-navigation` from `44d03d79`

## Done

- Reproduced on iPhone SE (3rd generation) with XXXL text in the Direction demo. Touching a point also selected the underlying Resting HR tile and scrolled the week into view. The new assertion on the underlying button failed on the original code. The plots now own their 44 pt hit areas. The rest of the tile still selects the week. Vertical scrolling remains available.
- The inspected date and value temporarily take the place of the comparison. A first pass put a bubble over part of the old text. The new line follows the existing tile tint, uses the original row height and keeps the adjustable accessibility element. There is no change to readings, sources, comparison methods or sync.
- Exercised HRV, tap and scrub both ways on resting heart rate, vertical scroll, weekly navigation, recovery after tab switching and the explicit HRV link. On compact screens the UI tests now use the visible area above both the workout bar and the tabs. They still tap actual screen coordinates and verify the resulting route.
- Full plan filtered to five unit suites and DirectionMotionUITests on SE, iOS 27.2 (65 passed) and seven suites and the same UI tests on iPhone 16 Pro, iOS 27.3 (106 passed). No test skips or project compiler warnings in those two runs. make lint and SwiftFormat passed. SwiftLint emitted configuration advice only.
- Compared simulator captures against Health 116:1295 and the current Direction tiles. The frame predates the approved lake and dark cards. Kept the current hierarchy, system type and tab actions. Inspected selected points in the small and XXXL layouts. Local synthetic evidence in build/SEGesture3Screens and build/IP16MotionScreens. The existing Health tiles preview covers both metrics. Xcode Canvas was not exercised.

## Open

- Review and CI. Check on a signed candidate with the navigation and sync changes together.

## Blocked on Apple, Supabase or the owner

- Device confirmation of touch, VoiceOver and reduced motion remains open. No platform or release change.
