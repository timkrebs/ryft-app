# Signal Hell on Today

Branch `feat/direction-focus-signal` on #282

### Done
- Replaced only My Focus on Today. The existing ordered goal selection, HRV fallback and Health tab action stay in place. No additional requests, local health records or wire changes.
- Added native, time-based HRV, resting pulse, sleep and oxygen signals. Only the visible motif runs. Quiet mode holds the reference pose at 610 ms.
- The sleep comparison uses sleep need met for the same day. The Health tab retains quality in points. Missing readings stay hidden.
- Checked all four Health destinations in the simulator, with DE and EN layout fixtures at 350 pt and 320 pt with accessibility text. Recorded four simulator videos using demo profiles. No capture overrides or recordings in the app.

### Open
- Review final recordings and recheck the branch base after the squash of #282.

### Blocked on Apple, Supabase or the owner
- Owner device acceptance with real readings, VoiceOver and Low Power Mode. No backend, signing or rollout changes.
