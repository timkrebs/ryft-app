# K1, K2, K3 as merged on the platform (excerpts of plattform origin/main docs/API.md)

## K1 · D436 · `GET`/`PATCH /v1/me` (platform #407)

| field | type | notes |
|---|---|---|
| `goal_detail` | string? | Always present from D436, including when `null`. **Open** in responses: show an unknown value like `null`. |
| `focus_metrics` | `[string]` | Ordered focus metrics from the served detail. Always present from D436. `[]` = no goal-based focus. Entries are **open**. |

| `goal_detail` | `goal` | ordered `focus_metrics` |
|---|---|---|
| `get_fitter` | `endurance` | `["rhr", "hrv"]` |
| `strength` | `strength` | `["hrv", "sleep"]` |
| `event` | `performance` | `["hrv", "rhr", "sleep"]` |
| `sleep_recovery` | `health` | `["sleep", "hrv"]` |
| `health` | `health` | `["rhr", "hrv", "spo2"]` |
| `null` | — | `[]` |

- The API serves a stored detail when it matches the stored goal, otherwise the goal's default (endurance→get_fitter,
  strength→strength, performance→event, health→health). `body_composition` or `null` goal → `goal_detail: null`,
  `focus_metrics: []`. "The app shows the first metric it recognizes with 'Based on your goals'. With an empty list or no
  recognized metric, it shows HRV and omits that line."
- **PATCH:** send `goal_detail` only when the last `GET /v1/me` had the key `goal_detail` (even if `null`). Earlier
  servers answer `400` for the unknown field and apply nothing. Request set is closed: the five strings or `null`
  (`422 invalid goal_detail` otherwise). A value sets detail and mapped goal together; explicit `null` clears both.
  Both keys in one body must agree or `422 goal does not match goal_detail`. A goal-only body keeps a compatible
  stored detail. No consent needed. `focus_metrics` is read-only. Last-writer-wins, no revision.
- Examples: `{ "goal_detail": "event" }`, `{ "goal_detail": null }`, response
  `{ "goal": "strength", "goal_detail": "strength", "focus_metrics": ["hrv", "sleep"], "sex": "female", "weight_kg": 64.5, "weight_source": "manual", "weight_measured_at": "2026-11-27T08:15:03Z" }`;
  the full `GET /v1/me` example now carries `"goal": "performance", "goal_detail": "event", "focus_metrics": ["hrv", "rhr", "sleep"]`.
- Swift: `var goalDetail: String? = nil`, `var focusMetrics: [String]? = nil` on `User` (presence probe:
  `container.contains(.goalDetail)` even when null); `UserPatch.goalDetail: String??` (omit / `.some(nil)` clear / value).

## K2 · D437 · `GET /v1/days/{day}` → `score.drivers` (platform #409)

```json
{
  "score": {
    "day": "2026-12-16",
    "drivers": [
      { "metric": "hrv", "value": 68, "unit": "ms", "usual": { "low": 52, "high": 71, "days": 27 }, "position": "within" },
      { "metric": "rhr", "value": 53, "unit": "bpm", "usual": { "low": 50, "high": 55, "days": 29 }, "position": "within" },
      { "metric": "sleep_performance", "value": 91, "unit": "percent", "usual": { "low": 78, "high": 92, "days": 28 }, "position": "within" },
      { "metric": "strain_previous_day", "value": 13.4, "unit": "strain", "usual": { "low": 8.1, "high": 14.0, "days": 30 }, "position": "within" },
      { "metric": "resp_rate", "value": 14.2, "unit": "per_min", "usual": null, "position": null }
    ]
  },
  "sleep": null, "strain": null, "workouts": []
}
```

- `drivers` `[Driver]?`: day detail only. **Absent** on the list route and when the optional read fails → treat like an
  older server and fall back to the baseline differences. `[]` when no driver applies (also on the never-scored placeholder).
- `Driver.metric` string, **open** (ignore unknown). Drivers with missing values are omitted.
  `value` number (whole for hrv/rhr/sleep_performance, one decimal for strain and resp rate; `strain_previous_day` is
  the previous day's strain). `unit` string, open (`ms`, `bpm`, `percent`, `strain`, `per_min`).
  `usual` `DriverUsual?` always present, `null` with fewer than 14 usable days. `position` string?, **closed** in v1:
  `below`, `within`, `above` compares the displayed value with the displayed range, inclusive at both bounds; `null`
  when `usual` is `null`. "This comparison conveys no attribution or effect on the score."
- `DriverUsual`: `low` (20th pct), `high` (80th pct), `days` int 14–30.
- Swift: `enum DriverPosition: String, Codable { case below, within, above }`, `struct DriverUsual { low, high: Double; days: Int }`,
  `struct DayDriver { metric: String; value: Double; unit: String; usual: DriverUsual?; position: DriverPosition? }`,
  `DailyScore.drivers: [DayDriver]? = nil`.

## K3 · D438 · `GET /v1/me/sync` → `import_coverage` (platform #412)

| field | type | notes |
|---|---|---|
| `import_coverage` | `ImportCoverage?` | Counts for the last 400 local days. `null` until the first accepted upload. An older server omits the key: decode optional and keep showing the newest receipts from `latest`. |
| `from`, `to` | day? | earliest/latest contributing day; both `null` when all counts are zero |
| `sleep_nights` | int | distinct wake days with positive `sleep_actual_min` |
| `workouts` | int | non-duplicate workouts |
| `heart_rate_days` | int | distinct days with a heart-rate sample |
| `complete` | bool | `true` when `pending_days` is empty, no source is `pending`, and scoring can proceed. Describes only what the server stored and scored; the app still tracks its own in-flight/failed uploads. |

Examples (`SyncStatus`):
```json
"import_coverage": { "from": "2026-09-20", "to": "2026-10-21", "sleep_nights": 22, "workouts": 18, "heart_rate_days": 28, "complete": false }
```
```json
{ "gate": null, "last_sync_at": null, "last_sync_device": null, "latest": {},
  "today": { "day": "2026-10-21", "state": "stale", "scored_at": null, "model_version": "2026.10.1" },
  "pending_days": [], "expected_within_sec": 30, "resync_requested_at": null,
  "freshness": "current", "scores_pending_since": null,
  "sources": [ { "source": "healthkit", "last_sync_at": null, "status": "ok", "reason": null } ],
  "import_coverage": null }
```
```json
{ "gate": null, "last_sync_at": "2026-10-21T06:58:12Z", "last_sync_device": "iPhone", "latest": {},
  "today": { "day": "2026-10-21", "state": "stale", "scored_at": null, "model_version": "2026.10.1" },
  "pending_days": [], "expected_within_sec": 30, "resync_requested_at": null,
  "freshness": "current", "scores_pending_since": null,
  "sources": [ { "source": "healthkit", "last_sync_at": "2026-10-21T06:58:12Z", "status": "ok", "reason": null } ],
  "import_coverage": { "from": null, "to": null, "sleep_nights": 0, "workouts": 0, "heart_rate_days": 0, "complete": true } }
```
After an upload, wait at least `max(expected_within_sec, 10)` s before re-reading this route (10 s cache).
