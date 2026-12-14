---
name: review-checks-direction-prototype
description: RYFT "Direction" UI prototype (feat/direction-ui) review checks — Reduce Motion on pops, store-follow rows, gesture-only paths untested, component/screen metric coupling
metadata:
  type: feedback
---

Found reviewing slice 5 (Profile, 2026-12-13):
- **Push guarded, pop not.** Pages push with `withTransaction(\.disablesAnimations, reduceMotion)` but Back calls a
  bare `dismiss()`; slice 4's `DirectionDetailPage` wraps the pop too. Grep every new Back/Close for the wrapper.
- **Rows that summarise a page's toggles** (Notifications "On") keep the fixture while the page edits the store;
  ask whether the brief's "follows the store" rule covers them.
- **Gesture paths tested only via the adjustable action / pure math** (sleep dial drag): the hosted test proves the
  store, not the DragGesture wiring.
- **Immediate `#expect` after `activate()`** where the same file waits for the same state elsewhere: flake risk.
- **Components learning screen flags** (`sleepDetail:`, `DirectionProfileMetrics` inside a Surfaces component).

**Why:** none were caught by the slice's own gate. **How to apply:** every later Direction slice (6+).
See [[review-checks-session-ui]], [[review-checks-multistep-flows]].
