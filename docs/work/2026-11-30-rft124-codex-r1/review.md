# RFT-124 Codex round 1: review

Reviewed `29b0076`; fixed in the follow-up commit.

## code-reviewer
- **Blocking: an extra PUT after every completion.** `hasNewerSets` counted a set the answer leaves out as newer, and
  API.md's completion example has `exercises: []`. **Fixed:** only exercises the answer carries count, and a set must be
  at least 1 s newer, because the wire sends whole seconds (`.iso8601`).
- **Blocking: ownerless sessions in ConsentAgreeTests and TrainReadsReviewTests.** **Fixed:** they start with the bound
  owner.
- **Should: the account's session cache may still be demo's.** A build before #131 kept `train.sessions` across the
  Demo data switch. **Fixed:** the cache counts as evidence only when it was fetched since this launch.
- **Nit: `refreshCount` adds a fetch per call.** Fine for small queues. Left as is.
- **Nit: Retry on a quarantined session says nothing.** Now moot: Retry doesn't claim (see below).

## security-privacy-reviewer
- **Should: a custom exercise follows the binding for a quarantined workout.** **Fixed:** the exercise is only cached,
  and `adopt` queues every custom exercise the session uses for its owner.
- **Should: "Send to my account" claims without asking.** **Fixed:** a confirmation now shows the count and warns that
  Demo data would appear in the user's history.
- **Should: Retry claims silently.** **Fixed:** Retry leaves a quarantined session alone. Only the confirmed claim in
  Sync details sends it.
- **Nit: a DELETE of a quarantined session sends only its ID.** Accepted.
- **Nit: an older build's stale cache.** Fixed with the cache item above.
