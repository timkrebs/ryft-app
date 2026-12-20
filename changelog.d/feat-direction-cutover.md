### Changed
- RYFT 1.1.0. The launch screen is Cloud, the Direction ground colour, instead of the dark Nocturne one.
- A new install opens the new design and its onboarding.
- The app checks which design to show at every cold launch (waiting up to 1.5 s for the server), so turning
  `app.design_direction` off brings the previous app back at the very next launch. Offline or signed out, it opens with
  the design it last knew. A running app never changes its design.
