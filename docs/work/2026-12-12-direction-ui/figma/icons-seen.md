# Icon layers in the component masters

16 distinct `Icon/…` layer names appear in the export. The lookup uses the exact suffix after `Icon/` and the 61 keys in [icons.json](../icons.json).

| Figma layer | JSON key | Components |
|---|---|---|
| Icon/bell | `bell` | list-row |
| Icon/calendar | `calendar` | circle-button |
| Icon/check | `check` | select-row |
| Icon/gauge | `gauge` | metric-tile |
| Icon/info | `info` | circle-button, empty-state |
| Icon/left | `left` | circle-button |
| Icon/moon | `moon` | banner, sleep-dial |
| Icon/more | `more` | circle-button |
| Icon/plus | `plus` | circle-button |
| Icon/right | `right` | announcement-card, banner, list-row, list-row-two-lines |
| Icon/share | `share` | circle-button |
| Icon/sliders | `sliders` | circle-button |
| Icon/sparkle | `sparkle` | announcement-card, feature-row |
| Icon/sun | `sun` | sleep-dial |
| Icon/watch | `watch` | list-row-two-lines |
| Icon/x | `x` | announcement-card, circle-button, sheet-header |

## Missing and unresolved names

Every explicit `Icon/…` suffix has a JSON key.

The tab bar uses the literal layer name `Icon` for Today, Train, Fuel, Health and Quick Add. Its SVG references have opaque file names. `Icon` has no literal key. Their SVG filename hashes also do not match any other saved component’s asset list. The five individual glyph identities remain unverified from these reads.

Notification has an `App icon` layer containing the letter R. This is a wordmark tile with no glyph key. Empty-state’s `Empty icon` is the circular backing for the separately named `Icon/info`. `Icon tile` is a container. `Mark`, `Dot` and `State` identify selection or status graphics. They do not establish an icon-library binding.

## Icons in frames (batch 3)

The 21 frame reads contain 34 distinct slash-form names. Every suffix matches a key in `icons.json`.

| Layer name | JSON key | Frames |
|---|---|---|
| `Icon/bike` | `bike` | Select activity |
| `Icon/bolt` | `bolt` | Nutrition · Quality |
| `Icon/book` | `book` | Nutrition score |
| `Icon/bowl` | `bowl` | Quick Add, Quick Add (DE) |
| `Icon/calendar` | `calendar` | Train · Load, Muscle groups, Nutrition score |
| `Icon/chart` | `chart` | Train · Load |
| `Icon/clock` | `clock` | Train · Load, Nutrition · Quality |
| `Icon/dot` | `dot` | Nutrition · Quality |
| `Icon/drop` | `drop` | Nutrition · Quality |
| `Icon/dumbbell` | `dumbbell` | Quick Add, Quick Add (DE), Train · Load, Select activity |
| `Icon/fish` | `fish` | Nutrition · Quality |
| `Icon/flame` | `flame` | Train · Load, Nutrition · Quality |
| `Icon/fork` | `fork` | Nutrition · Quality |
| `Icon/fruit` | `fruit` | Nutrition · Quality |
| `Icon/grain` | `grain` | Nutrition · Quality |
| `Icon/heart` | `heart` | Train · Load, RYFT Age |
| `Icon/info` | `info` | Nutrition · Quality, RYFT Age |
| `Icon/leaf` | `leaf` | Nutrition · Quality |
| `Icon/left` | `left` | Recovery detail, Muscle groups, Nutrition score, Nutrition · Quality, RYFT Age, Recovery detail (DE) |
| `Icon/moon` | `moon` | Quick Add, Quick Add (DE), RYFT Age |
| `Icon/more` | `more` | Train · Load, Muscle groups |
| `Icon/mountain` | `mountain` | Select activity |
| `Icon/note` | `note` | Quick Add, Quick Add (DE) |
| `Icon/right` | `right` | Train · Load, Muscle groups, Select activity, Nutrition score, RYFT Age |
| `Icon/run` | `run` | Quick Add, Quick Add (DE), Select activity, RYFT Age |
| `Icon/scan` | `scan` | Quick Add, Quick Add (DE) |
| `Icon/search` | `search` | Select activity |
| `Icon/sort` | `sort` | Muscle groups |
| `Icon/sun` | `sun` | Recovery detail, Recovery detail (DE) |
| `Icon/target` | `target` | Select activity, Nutrition score |
| `Icon/thermo` | `thermo` | Recovery detail, Recovery detail (DE) |
| `Icon/walk` | `walk` | Select activity |
| `Icon/wind` | `wind` | Recovery detail, Train · Load, RYFT Age, Recovery detail (DE) |
| `Icon/x` | `x` | Muscle groups, Select activity, Effort |

Frames with no slash-form names: Today, Train, Fuel, Health, Today (DE), Train (DE), Fuel (DE), Health (DE), Sleep detail, Sleep detail (DE).

Some layers use a space before the glyph name. These spellings also occur in the raw exports.

| Layer name | Matching JSON key | Frames |
|---|---|---|
| `Icon bowl` | `bowl` | Quick Add, Quick Add (DE) |
| `Icon clock` | `clock` | Sleep detail, Sleep detail (DE) |
| `Icon dumbbell` | `dumbbell` | Quick Add, Quick Add (DE) |
| `Icon gauge` | `gauge` | Sleep detail, Sleep detail (DE) |
| `Icon left` | `left` | Sleep detail, Sleep detail (DE) |
| `Icon moon` | `moon` | Sleep detail, Sleep detail (DE) |
| `Icon plus` | `plus` | Quick Add, Quick Add (DE) |
| `Icon pulse` | `pulse` | Sleep detail, Sleep detail (DE) |
| `Icon sparkle` | `sparkle` | Quick Add, Quick Add (DE) |
| `Icon up` | `up` | Quick Add, Quick Add (DE) |
| `Icon wind` | `wind` | Sleep detail, Sleep detail (DE) |
| `Icon x` | `x` | Quick Add, Quick Add (DE) |

A bare `Icon` supplies no suffix to check. The sunrise in Morning briefing, medical bag in Add food and lungs in the SpO₂ focus tile are examples with no like-named key. Their returned asset links are in [the batch inventory](assets-batch-3.md).

## Icons in frames (batch 4)

The reads expose 31 distinct slash-form glyph names. All 31 match keys in `icons.json`.

| Layer name | JSON key | Frames |
|---|---|---|
| `Icon/bell` | `bell` | Profile, 10 · Notifications |
| `Icon/book` | `book` | Profile · More |
| `Icon/bowl` | `bowl` | 7b · No device |
| `Icon/calendar` | `calendar` | RYFT Plus |
| `Icon/camera` | `camera` | RYFT Plus |
| `Icon/chart` | `chart` | RYFT Plus |
| `Icon/chat` | `chat` | Profile · More, RYFT Plus, Help and feedback |
| `Icon/check` | `check` | RYFT Plus, Goal, 3 · Consent, 4 · Goal, 6 · What do you wear, 9 · Connected, 11 · All set |
| `Icon/doc` | `doc` | Profile · More |
| `Icon/download` | `download` | 2 · Account |
| `Icon/dumbbell` | `dumbbell` | Profile, 7b · No device, 9 · Connected |
| `Icon/flame` | `flame` | How RYFT scores |
| `Icon/fork` | `fork` | How RYFT scores |
| `Icon/heart` | `heart` | Profile · More, 8 · Apple Health, 9 · Connected |
| `Icon/info` | `info` | Profile · More |
| `Icon/left` | `left` | Body and baselines, Goal, Account, Notifications, Units and display, Training, Journal, Bedtime and wake, Devices and sync, Advanced, Apple Health, Privacy and data, What's new, How RYFT scores, Help and feedback, Legal text, 2 · Account, 3 · Consent, 4 · Goal, 5 · About you, 6 · What do you wear, 7a · Direct connection, 7b · No device, 8 · Apple Health, 9 · Connected, 10 · Notifications |
| `Icon/link` | `link` | 7a · Direct connection |
| `Icon/lock` | `lock` | Profile, 2 · Account, 7a · Direct connection |
| `Icon/moon` | `moon` | Profile, Bedtime and wake, How RYFT scores, 9 · Connected |
| `Icon/note` | `note` | Profile, Help and feedback, 7b · No device |
| `Icon/plus` | `plus` | Devices and sync |
| `Icon/right` | `right` | Profile, Profile · More, Body and baselines, Account, Training, Journal, Bedtime and wake, Devices and sync, Advanced, Privacy and data, How RYFT scores, Help and feedback |
| `Icon/shield` | `shield` | Profile · More, 2 · Account |
| `Icon/sliders` | `sliders` | Profile, 2 · Account |
| `Icon/sparkle` | `sparkle` | Profile · More, RYFT Plus, Help and feedback |
| `Icon/star` | `star` | Profile · More |
| `Icon/sun` | `sun` | Bedtime and wake, How RYFT scores, 1 · Welcome, 7b · No device |
| `Icon/target` | `target` | Profile, 7a · Direct connection |
| `Icon/user` | `user` | Profile, How RYFT scores |
| `Icon/watch` | `watch` | Profile · More, Devices and sync, 7a · Direct connection |
| `Icon/x` | `x` | Profile, Profile · More, RYFT Plus, 7a · Direct connection |

The generic Icon tile layer is a container. See the [batch asset inventory](assets-batch-4.md) for artwork.
