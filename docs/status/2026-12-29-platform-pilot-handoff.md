## Platform handoff for the single-account pilot · 2026-12-29

Branch `docs/platform-pilot-handoff`

- **Done.** Merged #348 at c6c22b12. Published the [builder brief](../work/2026-12-29-platform-pilot-handoff/README.md) with the #431 rollout conflict, consent dependencies, activity contract milestones, rollback and acceptance cases. The offline planner reproducer against platform 87ce6569 found four unwanted changes in each of two policy states.
- **Open.** Platform implementation and synthetic staging evidence, followed by app integration and a new TestFlight candidate. No production settings, app code or platform files changed in this handoff.
- **Blocked on Apple, Supabase or the owner.** Owner review of policy scope and publication, operator rollout and subsequent physical-device acceptance remain separate.
