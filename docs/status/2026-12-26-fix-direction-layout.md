# Direction cutover and layout verification · 2026-12-26

Branch fix/direction-layout

## Done

- Based on 6260b27a after the squash of PR #303. The owner selected Direction for every live launch. The shared store resolves it immediately, independent of signed-in state, cached configuration, developer defaults and late answers. Other feature gates keep the normal refresh path. No platform or remote configuration changes.
- The previous root can only be reached by an isolated Debug regression fixture. Removed the two obsolete design choices from the live developer screen. Reused sheets resolve the Direction card, ink and chart colours under the light app style. Dark test references remain available for the legacy layout tests.
- The widget card, workout, outdoor and snooze banners use the light palette. The island keeps contrasting ink on its system background. The extension's asset and Swift colours are checked against Direction tokens by make lint.
- The original local run lacked the four git-ignored Satoshi faces present in CI. With the fonts installed, 17 of the 18 reported assertions passed. The remaining test window added a 34 pt home indicator to an existing 34 pt safe area. It now requests a total inset using the existing fixture API. No layout assertion thresholds changed. Use make ensure-fonts once per worktree before testing in Xcode. Make test checks for the files automatically.
- Simulator UI tests on iOS 27.3 with dark iOS appearance verified a normal launch with disabled legacy flags, the isolated UI regression fixture, German profile, settings search, sleep, companion selection and return navigation. Compared captures with the profile package and the widget views with Direction colours. Used synthetic data in the simulator only.

- Release simulator build launched into both the German sign-up path and demo Today with the old design switch off. The notification image now uses the light semantic colours and the AlarmKit button uses Direction Volt and Carbon.
- All 18 original assertions passed in the 340-test follow-up across 26 suites, including the notification and alarm colour tests. Legacy image renderers explicitly set their reference appearance. The new suite checks every profile route (17), five linked resources and three shared sheets with dark system traits. Lint passed.

## Open

- Verify WidgetKit placement and tinted rendering, privacy redaction, the Dynamic Island and all three Live Activities on an actual lock screen. The simulator card comparison renders the native views together in a local preview host.
- Native system dialogs, external legal pages and the hardware camera follow their own appearance. The approved dark metric cards, sleep panorama and Apple sign-in treatment remain intentional.

## Blocked on owner or Apple

- Device approval and merge of this follow-up. No signing or capability changes.
