# Sleep quality for the public beta

The owner moved the public beta to **19 January 2027**. Sleep clarity is a priority for that build. The companion pilot remains independent in #280. This change does not turn on a feature flag or publish a build.

## Contract

- Today, Sleep detail, Health, My Focus and the Sleep introduction read the same daily `sleep_quality` (0–100 points). A missing quality stays missing. `sleep_performance` is the percentage of sleep need met. It remains an input to Recovery and Readiness. The app does not score a night locally.
- Duration retains the existing selection of the displayed night's measurement. The health chart remains a duration history. Estimates retain their label. Neither a manually entered duration nor a check-in creates a score.
- The explanation uses the breakdown for the scored night, including yesterday's nap credit. Only show terms from a complete, consistent revision. Older scores may have a total without reliable terms. Do not substitute the user's current sleep goal or today's naps.
- The platform defines quality as 60% need met, 20% efficiency and 20% restorative sleep. Without stages the last part uses need met. Scores from other providers have their own definitions and should not be expected to match.

## Acceptance

1. Compare Today (116:494) and Sleep detail (125:761) in English and German. The quality scale, coverage caption and new explanation deliberately update the older labels. Keep the existing hypnogram, time range and navigation.
2. Open the explanation. Check each amount, the sign of the nap credit and the total. Check large text and VoiceOver, including a score of zero, missing quality and an estimated night.
3. On a paired device, wait for the sync to settle, then compare the day key, duration and score with the same revision of the platform response. Check the estimated flag and stage availability. Do not put personal screenshots or responses in the repo.
