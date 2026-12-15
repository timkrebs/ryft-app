---
name: hosted-uikit-controls-and-false-green
description: Hosted tests - UIKit-backed SwiftUI controls are not in HostedWindow.nodes(); Swift Testing -only-testing needs "name()" parens else zero tests run and xcodebuild says SUCCEEDED
metadata:
  type: project
---
2026-12-15, DirectionLiveHostedTests "fails only as a whole suite" was not selection-dependent. The "passing" per-function runs were false greens: `-only-testing:Suite/func` without `(…)` matches no Swift Testing test, the run takes ~35 s and prints TEST EXECUTE SUCCEEDED. Use `'Suite/func()'` / `'Suite/func(arg:)'` and confirm with `grep -c "passed on"`.
Real causes (test code, app was fine): (1) `HostedWindow.nodes()` only lists SwiftUI `AccessibilityNode`s, so `TextField` (UIKitTextField, a UITextField), `SignInWithAppleButton` (ASAuthorizationAppleIDButton) and `PasteButton` never appear; find them as UIViews by `accessibilityIdentifier`. A poll that only walks views never saw the field: call `window.nodes()` in the poll too. (2) A test rig that writes `.onChange(of: auth.accountID)` where it builds the root view reads the id once (constant), so the hook never fires; wrap it in a ViewModifier/View whose body reads it.
**How to apply:** a hosted wait timing out at ~5.6 s with the screen otherwise correct = look for a UIKit-backed control; to see why, dump `nodes()` plus a UIView walk to a file under `build/DerivedData` (xcodebuild prints no failure text; /tmp is not readable from the agent shell).
