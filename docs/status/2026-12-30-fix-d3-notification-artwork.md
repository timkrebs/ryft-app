# D3 on system surfaces

Branch `fix/d3-notification-artwork` from `47bc6746`

## Done

- The default export already used the black D3 on warm white. The two alternate icons and every tinted appearance still used the older R. Installed the owner's D3 Dark and Tinted originals and regenerated all icon slots and settings previews. Kept the identifiers and the current selection.
- Checked the system icon names in the built app, the nine appearance slots and the three picker images. Repeated `make icon` and passed `make lint` and the shared widget palette check. The app supplies no separate journal logo. No changes to permission prompts, notification content or delivery.
- Compared the three appearances with the supplied D3 exports replacing the earlier artwork in Direction frames 168:2327, 168:2332 and 168:2337. On a new iPhone 17e simulator running iOS 27.3, the German icon picker showed the same silhouette in each row. A synthetic journal alert sent via simctl showed D3 in the banner and on the lock screen.
- 147 project tests and one temporary simulator capture test passed in 16 suites. The local harness rendered the existing widget families, privacy redactions and workout, outdoor and snooze cards with synthetic inputs. They use Direction colours and system type. No legacy R appeared in these views. The harness and simulated notification request are excluded from the PR.

## Open

- Check a newly delivered reminder on the upgraded phone with the user's icon choice. The screenshot alone cannot establish why the earlier lime icon appeared. Existing alerts and the system icon cache were not modified.

## Blocked on Apple, Supabase or the owner

- Physical notification delivery, installed WidgetKit surfaces and Dynamic Island rendering remain device checks. No production push or personal health data was used.
