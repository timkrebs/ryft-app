### Added
- Direction: the training import (Pick, Detected, Choose, Map, Preview, Result, its sheets and dialogs) and the
  hydration sticker scan (Drink logged, Couldn't read, Couldn't save, Portion, Duplicate, Set up sticker, Overwrite)
  in the Direction look. Both still ship behind `train.import` and `hydration.enabled`.
- Export my data includes your drinks and NFC tags. If they can't be fetched, the export says so.

### Changed
- From privacy version 2026-12-22, withdrawing the health-data consent says that it erases your health data, and
  offers Export my data first.
- Signing out or deleting the account removes RYFT's list of the Apple Health entries it wrote.
