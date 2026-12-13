# Slice 3 · Codex task 5: review and compare fixes

Read `briefs/slice-3-common.md` (→ `slice-2-common.md`). You are the only writer. Fix each item, with a test where
it says so. Don't touch `DirectionInterVariable.swift` except for items 7 and 8.

From the code review (`review.md` gets the full list from the lead):
1. **Shake after Quick Add (should-fix, device-visible).** `DirectionRoot.swift:46-52` re-arms the shake responder
   (`shakeRearm`) only when the controls sheet dismisses. A page sheet doesn't call `viewDidAppear` again on the view
   behind it, so after Quick Add opens and closes, the shake responder has likely lost first responder: shaking does
   nothing, and Reset / "Open the current app" are unreachable. A shake while Quick Add is open sets `showsControls`
   while a child sheet is presented.
   Fix: the shell reports Quick Add's dismissal (`onSheetDismiss` or similar) and the root bumps `shakeRearm`; a shake
   while Quick Add is open closes Quick Add first and then opens the controls (or presents the controls from the
   topmost presenter; choose the simpler correct one). Hosted test: present and dismiss Quick Add, then the shake
   controller `isFirstResponder`.
2. `DirectionShellTests.swift:82` uses `DirectionScenarioStore(defaults: .standard)`: use a throwaway suite, as
   `quickAddOnEveryTab` does.
3. `DirectionShellTests.journalHeadlines` compares fixture constants with themselves: replace it with a check of a
   rendered or formatted value (e.g. the formatted strings the screens show), or delete it.
4. Hidden tab pages keep their scroll views mounted at opacity 0, so status-bar tap-to-top does nothing: disable
   scroll-to-top on hidden pages (`.scrollDisabled` on hidden pages is fine if scroll position is kept).

From the final compare (`compare.md` → Slice 3):
5. Today: the Sleep score's `%` is clipped to 5 of 11 pt, and the sleep duration starts 7 pt too far left.
   Fuel: the three kcal pills start 2 pt too far right. Health: the timeline chevron sits 2 pt too far right and the
   Focus chevron slightly low. Fix from the reads.
6. AX3: the avatar initials overhang their circle on every tab. The avatar is a fixed-size circle: let the initials
   shrink to fit inside it (`minimumScaleFactor`) or cap their Dynamic Type size; say which.

Nits:
7. `DirectionInterVariable.swift`: key the cache with a string (`"\(weight)/\(size)"`), since `NSArray`'s hash is its
   count.
8. Mark `DirectionInterVariable` `@unchecked Sendable`, with the reason in a comment (only `let`s, `NSCache` is
   thread-safe, fonts are immutable, the `static let` initialises once).

Run `make style`, your type-checks, read your diff against the review classes and traps, and report (under 300
words): per item what you changed (file), the new or changed test identifiers, and anything you could not do.
