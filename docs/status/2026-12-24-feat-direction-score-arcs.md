# Direction Today instruments and night panorama

Branch `feat/direction-score-arcs` on `feat/direction-sleep-quality` (#281)

### Done
- Paired dark recovery and strain instruments use the existing recovery band and unrounded personal target. No target means no rating. Captured simulator transitions with controlled inputs outside app sources.
- The Today panorama displays sleepPerformance (coverage), not sleepQuality. Awake minutes come only from the same stage shares as the detail. Onboarding and the detail hypnogram keep their existing view.
- Native drawing uses fixed geometry and a shared start time. The local profile stores only the intro day. Offscreen and quiet states pause the animation.

### Open
- Check the branch base after the squash of #281. Review the simulator captures in English and German.

### Blocked on Apple, Supabase or the owner
- Owner device acceptance with real sleep data, VoiceOver and Low Power Mode. No signing, backend or rollout changes.
