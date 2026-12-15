# Direction onboarding Back buttons

| Step | Back target | Reason |
|---|---|---|
| Welcome | None | Entry point. |
| Account | Welcome | Existing signed-out navigation. |
| Invite or access gate | None | The access gate owns its existing account-switch action. |
| Consent | Account | Existing sign-out action for first-run consent. A consent sheet over the app has its own dismissal. |
| Goal | None | Consent is a written decision. Goal has no read-only consent destination. |
| About you | Goal, when the account serves Goal and has no pending consent or invite gate | Goal opens with the saved choice. Continuing with the same choice performs no write. |
| Wear | About you, when shown | Existing editable revisit. Continue writes only changes. |
| No device | Wear | Existing return to the wear selection. |
| Direct connection | Wear | Existing return to the wear selection. |
| Usage analytics or crash reports | Wear, when immediately preceding | Existing first-run return path. Answered privacy prompts stay answered. |
| Apple Health | Wear, or About you if Wear was skipped by configuration | Revisits the last editable page shown in this run. The Apple Health prompt is still pending. |
| Connected | Wear, or About you if Wear was skipped by configuration | Revisits an editable page. The answered Apple Health permission step stays answered. |
| Notifications | Connected if reviewed, otherwise Wear or About you if shown | Connection status is read-only. The Notifications prompt remains pending. |
| Tracker setup | Wear, when immediately preceding | Existing first-run return path. |
| All set | Connected if reviewed, otherwise Wear or About you if shown | Revisits connection status or an editable page before finishing the run. |

If a conditional destination is unavailable, the step has no Back button. Back preserves written consent and completed permissions. A forward action from an editable revisit may save a deliberate change.
