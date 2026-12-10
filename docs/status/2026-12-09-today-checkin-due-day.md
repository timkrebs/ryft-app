## 2026-12-09 · Today's check-in on the account's due day

PR: `today/checkin-due-day` ("today: the check-in opens on the account's due day"). Salvaged from #220's `c2c94d16`, adapted to the classic Today.

- Done. The check-in card and the brief on Today open the account's due day, with bed and wake on the account's clock.
  Quick log and the history editor keep the phone's day or the answer's day (D7).
- Done. Skip names its day: a sheet opened before the account's day rolled over can't skip the new day.
- Done. `TodayCheckinDueDayTests` (6): phone a day ahead of and behind the account, an offline draft for the previous
  day left alone, quick log on the phone's day, editing and deleting a stored answer, a stale Skip, Skip records the
  due day. All six fail with the fix turned off.
- Done. A bedtime-only edit uses the stored wake's day on the dial and preserves the wake instant.
- Done. An untouched wake keeps its recorded offset, including when editing a queued answer.
- Done. A status read that crosses account midnight is discarded and retried once for the new day.
- Done. A suggested wake clamped during the second occurrence of a repeated hour keeps that instant.
- Open. Simulator-verified only. Pushed without a device test at the owner's request; the Auckland check is optional
  before merge.
- Open. Codex review pending (usage limit until 2026-12-10 08:57).
- Blocked: none.
