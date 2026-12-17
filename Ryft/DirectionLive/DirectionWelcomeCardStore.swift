struct DirectionWelcomeCardStore {
    private let settings: Settings
    private let account: String?

    init(accountID: String?, isDemo: Bool, settings: Settings) {
        self.settings = settings
        account = isDemo ? "demo" : accountID
    }

    var isVisible: Bool {
        guard let account else { return false }
        return !settings.isDirectionWelcomeClosed(account: account)
    }

    func close() {
        if let account { settings.closeDirectionWelcome(account: account) }
    }
}
