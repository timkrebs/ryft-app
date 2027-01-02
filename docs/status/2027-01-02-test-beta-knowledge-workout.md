# RYFT Knowledge while a workout is running

Branch `test/beta-knowledge-workout` from `44d03d79`

## Done

- The combined Full run on iPhone 16 Pro opened the running workout when the test meant to open a Training article. The XCTest video shows the active workout covering the card's centre. The old viewport still included that point. Six isolated runs happened to clear the overlay even before the fix.
- The test now checks the frame of the floating workout button before tapping a card. It continues scrolling when the centre is covered. The workout remains active. All route assertions, waits and existing failure conditions remain in place.
- All four Knowledge UI tests passed three iterations each on iPhone SE (3rd generation), iOS 27.2. The Training to meal to Training test passed six more iterations on iPhone 16 Pro, iOS 27.3, with the other candidate changes. No app compiler warnings. `make lint`, the separate exercise seed comparison, SwiftFormat and SwiftLint passed.

## Open

- Verify Training → Knowledge with a minimized session on the signed candidate. The simulator used synthetic data. This branch changes tests only.

## Blocked on Apple, Supabase or the owner

- Owner review. No service changes or device data required for the automated test.
