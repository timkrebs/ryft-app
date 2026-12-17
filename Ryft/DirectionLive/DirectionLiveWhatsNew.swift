/// Build acknowledgement is install-scoped because the notes describe the installed app.
@MainActor
struct DirectionWhatsNewSeen {
    let settings: Settings

    func shouldShow(build: String, notes: DirectionReleaseNotes?) -> Bool {
        notes != nil && settings.directionWhatsNewSeenBuild != build
    }

    func markSeen(build: String) {
        if settings.directionWhatsNewSeenBuild != build { settings.directionWhatsNewSeenBuild = build }
    }
}

@MainActor
struct DirectionLiveWhatsNew {
    private let seen: DirectionWhatsNewSeen
    private let build: String
    private let version: String

    init(settings: Settings, build: String = AppInfo.build, version: String = AppInfo.marketingVersion) {
        seen = DirectionWhatsNewSeen(settings: settings)
        self.build = build
        self.version = version
    }

    private var notes: DirectionReleaseNotes? { DirectionReleaseNotes.notes(for: version) }

    func shouldShow() -> Bool { seen.shouldShow(build: build, notes: notes) }

    func markSeen() {
        guard notes != nil else { return }
        seen.markSeen(build: build)
    }

    func input(onDismiss: @escaping () -> Void = {}) -> DirectionWhatsNewInput? {
        guard let notes, seen.shouldShow(build: build, notes: notes) else { return nil }
        let dismiss = {
            markSeen()
            onDismiss()
        }
        return DirectionWhatsNewInput(versionTitle: DirectionReleaseNotes.versionTitle(version), highlights: notes.highlights,
                                      onContinue: dismiss, close: dismiss)
    }
}

extension AppEnvironment {
    @MainActor var directionWhatsNew: DirectionLiveWhatsNew { DirectionLiveWhatsNew(settings: settings) }
}
