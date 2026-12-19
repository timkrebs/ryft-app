### Added
- Direction (behind `app.design_direction`):
  - Every Profile page shows your own values and works. This covers Body and baselines, Goal, Account, Notifications,
    Units, Bedtime and wake, Devices and sync, Apple Health, Privacy, What's new, How RYFT scores, Help and feedback,
    Legal and Advanced.
  - In Help and feedback, Report a problem and Request a feature open the feedback form, Contact support opens a mail,
    and Share sync log copies the sync details.
  - RYFT Age shows the platform's estimate with its locked, limited and unavailable states.
  - What's new opens once on Today after an update and names the installed version.
  - Fuel and RYFT Plus are visible and say "Coming soon".

### Fixed
- A notification or body setting saved just before a newer read of your profile no longer overwrites the newer values.
- Body settings finish saving when Notifications is edited at the same time. Bedtime and wake saves once after a series of VoiceOver adjustments.
- RYFT Age stays off when the server doesn't send its flag.
- In Direction, RYFT Age is read once after a long sync instead of after every page of it, and a briefly busy server is asked again before anything on the page changes.
