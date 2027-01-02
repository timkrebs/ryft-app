# A consistent tab bar over bright pages and dark charts

Branch `fix/beta-tabbar-contrast` from `44d03d79`

## Done

- Use an opaque white Direction surface and its existing light outer shadow for the floating tab bar. Remove the copy of the page behind the navigation. Sheet backdrops, selected tab, labels, hit areas and the Volt quick action keep their behavior.
- Reproduced a gray bar on black in a hosted simulator test. Verified the new bar over black and white and captured all four tab selections. Compared against Direction 116:1295. The constant white fill is the intentional change from the translucent reference.
- Full plan filtered to twelve suites on iPhone 17 simulator, iOS 27.3. 218 passed, three optional captures skipped, zero failures or compiler warnings in our code. Lint and SwiftFormat passed. Only pre-existing SwiftLint findings.

## Open

- Check the floating bar while scrolling Health and Today on a physical iPhone. Verify VoiceOver, larger text, reachability of the last row and the quick action.

## Blocked on Apple, Supabase or the owner

- Owner review and a signed build for the device pass.
