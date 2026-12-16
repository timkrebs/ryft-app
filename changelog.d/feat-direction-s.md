### Added
- Direction: pull down on Today, Recovery, Sleep, Effort, Health, Train and Profile's data pages to sync and reload
  (behind `app.design_direction`). One sync banner below the title shows Updating, Data catching up, offline or a sync
  error, and disappears when everything is up to date.

### Fixed
- Opening RYFT shortly after a background upload re-reads the day once the server has scored it, instead of keeping the
  "Data catching up" banner until the next relaunch.
- Resting heart rate and respiratory rate from Apple Health now start a background sync as soon as they arrive.
- After a long scoring wait, RYFT checks again three times (5, 15 and 45 s) in the foreground and then stops.
