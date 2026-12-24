/// German drafts awaiting review on the device.
enum DirectionIntroPendingWording {
    enum Kind { case germanDraft }

    struct Item {
        let kind: Kind
        let key: String
        let frame: String
        let english: String
        let reason: String
    }

    private static let germanReview = "German draft, for the owner's review on the device"
    static let items: [Item] = [
        .init(kind: .germanDraft, key: "intro_asleep_detail", frame: "216:2390", english: "What you slept, without the time awake.",
              reason: germanReview),
        .init(kind: .germanDraft, key: "intro_how", frame: "216:2164", english: "How to read it",
              reason: germanReview),
        .init(kind: .germanDraft, key: "intro_hrv_detail", frame: "216:2267", english: "Overnight, against your last 30 days.",
              reason: germanReview),
        .init(kind: .germanDraft, key: "intro_inputs", frame: "216:2164", english: "What goes into it",
              reason: germanReview),
        .init(kind: .germanDraft, key: "intro_need", frame: "216:2390", english: "Your sleep need",
              reason: germanReview),
        .init(kind: .germanDraft, key: "intro_performance", frame: "216:2267", english: "Sleep performance",
              reason: germanReview),
        .init(kind: .germanDraft, key: "intro_performance_detail", frame: "216:2267", english: "How much of your sleep need you got.",
              reason: germanReview),
        .init(kind: .germanDraft, key: "intro_readiness_high", frame: "216:2164", english: "High: a good day to take on more.",
              reason: germanReview),
        .init(kind: .germanDraft, key: "intro_readiness_low", frame: "216:2164", english: "Low: keep it light and let your body catch up.",
              reason: germanReview),
        .init(kind: .germanDraft, key: "onboarding_reading_lead", frame: "215:2142", english: "This can take a few minutes. Keep RYFT open.",
              reason: germanReview),
        .init(kind: .germanDraft, key: "onboarding_reading_title", frame: "215:2142", english: "Reading your Apple Health data",
              reason: germanReview),
        .init(kind: .germanDraft, key: "intro_recovery_detail", frame: "216:2164", english: "How your body handled last night.",
              reason: germanReview),
        .init(kind: .germanDraft, key: "intro_recovery_high", frame: "216:2267", english: "High: your body is ready for load.",
              reason: germanReview),
        .init(kind: .germanDraft, key: "intro_recovery_lead", frame: "216:2267", english: "How your body handled last night, against your own baseline.",
              reason: germanReview),
        .init(kind: .germanDraft, key: "intro_recovery_low", frame: "216:2267", english: "Low: it is still catching up.",
              reason: germanReview),
        .init(kind: .germanDraft, key: "intro_reserve", frame: "216:2493", english: "Heart-rate reserve",
              reason: germanReview),
        .init(kind: .germanDraft, key: "intro_reserve_detail", frame: "216:2493", english: "Counted minute by minute.",
              reason: germanReview),
        .init(kind: .germanDraft, key: "intro_respiratory", frame: "216:2267", english: "Respiratory rate",
              reason: germanReview),
        .init(kind: .germanDraft, key: "intro_respiratory_detail", frame: "216:2267", english: "Higher than usual lowers the score.",
              reason: germanReview),
        .init(kind: .germanDraft, key: "intro_resting_detail", frame: "216:2267", english: "Lower than usual raises the score.",
              reason: germanReview),
        .init(kind: .germanDraft, key: "onboarding_setup_lead", frame: "215:2091",
              english: "A goal, a few facts about you and the device you wear. Then your data.",
              reason: germanReview),
        .init(kind: .germanDraft, key: "onboarding_setup_title", frame: "215:2091", english: "Now let’s set RYFT up for you.",
              reason: germanReview),
        .init(kind: .germanDraft, key: "intro_sleep_high", frame: "216:2390", english: "A high score can reflect enough sleep and little time awake in bed.",
              reason: germanReview),
        .init(kind: .germanDraft, key: "intro_sleep_lead", frame: "216:2390", english: "RYFT rates sleep quality on a scale from 0 to 100.",
              reason: germanReview),
        .init(kind: .germanDraft, key: "intro_sleep_low", frame: "216:2390", english: "A short night or frequent waking can lower your score.",
              reason: germanReview),
        .init(kind: .germanDraft, key: "intro_strain_builds", frame: "216:2493", english: "It builds through the day as your heart works.",
              reason: germanReview),
        .init(kind: .germanDraft, key: "intro_strain_higher", frame: "216:2493", english: "Higher means a harder day for your body.",
              reason: germanReview),
        .init(kind: .germanDraft, key: "intro_strength", frame: "216:2493", english: "Strength sessions",
              reason: germanReview),
        .init(kind: .germanDraft, key: "intro_strength_detail", frame: "216:2493", english: "Completed sets add load.",
              reason: germanReview),
        .init(kind: .germanDraft, key: "intro_welcome", frame: "216:2110", english: "Welcome to RYFT",
              reason: germanReview),
        .init(kind: .germanDraft, key: "onboarding_all_set_calibration", frame: "132:1262",
              english: "With daily HRV and resting heart rate readings, your baseline is ready.",
              reason: germanReview),
    ]
}
