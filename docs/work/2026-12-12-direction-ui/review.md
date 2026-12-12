# Reviews

## Slice 0 (2026-12-12)

### security-privacy-reviewer on `entry.md`

Folded into `entry.md` → "Security and privacy review": B1, S1–S5 and N1–N3, each with its answer. The lead's calls
are D-L9, D-L10 and D-S in `decisions.md`.

### code-reviewer: consistency of `plan.md`, `decisions.md`, `entry.md` and the owner prompt

| # | Severity | Finding | Resolution |
|---|---|---|---|
| 1 | blocking | The O7 network tripwire could not be built under T2's identifier allowlist. | T2 now allows `URLProtocol`, `URLRequest` and `assertionFailure` for it (entry.md; D-L11 O7). |
| 2 | should | The plan said 16 scenarios; the owner's table has 14. | Fixed in `plan.md`. |
| 3 | should | Sign in with Apple: D-L9 says a tap advances onboarding, `entry.md` said "does nothing". | `entry.md` aligned with D-L9: the button is inert as an auth control, and a tap follows the drawn transition. |
| 4 | should | `NocturneGateTests` was kept as a fallback for a second gate exclusion. | Dropped; the prototype obeys that gate (D-L11 O4). |
| 5 | should | Per-screen requirements were missing from slices 3–9: previews, accessibility, German captures with the truncation check, and fix-and-recapture. | Added to "Rules for every slice". |
| 6 | should | Nothing enforced "No SF Symbols". | T4 bans `Image(systemName:` and `systemImage:`. |
| 7 | should | Slice 1's device checklist lacked T8, the App Privacy Report. | Added. |
| 8 | should | Tap targets are read after the slices that build navigation. | Rule: navigation only from a read tap target; until then the control is inert and listed in the README. |
| 9 | should | D-L18 left "loggen" vs "erfassen" to the owner. | Decided: "erfassen". |
| 10 | not testable | "Exact colour" cannot pass at 1x on antialiased edges. | Exact colour is checked on flat fills; positions within 1 pt from element edges (D-L5, slice 1 AC 9). |
| 11 | not testable | Timed states (1.6 s loading, the Busy countdown) cannot be captured reliably. | Driven by an injected clock and held for captures. |
| nits | | Strings rules missing from slice 1; the wordmark is not the only known difference; "closest text style" was undefined. | All fixed. |

Judged sound by the reviewer: D-L6, D-L9, O3 and D-L5.
