import Observation

enum DirectionAppIconChoice: String, CaseIterable {
    case standard = "AppIcon"
    case dark = "AppIconDark"
    case tinted = "AppIconTinted"

    var alternateName: String? { self == .standard ? nil : rawValue }

    var titleKey: String {
        switch self {
        case .standard: "app_icon_default"
        case .dark: "app_icon_dark"
        case .tinted: "app_icon_tinted"
        }
    }

    var previewName: String {
        switch self {
        case .standard: "DirectionIconDefault"
        case .dark: "DirectionIconDark"
        case .tinted: "DirectionIconTinted"
        }
    }
}

@MainActor
protocol DirectionAppIconClient {
    var supportsAlternates: Bool { get }
    var activeName: String? { get }
    func request(_ name: String?) async throws
}

@MainActor @Observable
final class DirectionAppIconPicker {
    private let client: any DirectionAppIconClient
    private(set) var isChanging = false

    init(client: any DirectionAppIconClient) { self.client = client }

    var isSupported: Bool { client.supportsAlternates }

    /// The OS owns this observable value. A refusal or an external change can leave any choice active.
    var active: DirectionAppIconChoice? {
        access(keyPath: \.active)
        let name = client.activeName
        return DirectionAppIconChoice.allCases.first { $0.alternateName == name }
    }

    func refresh() { withMutation(keyPath: \.active) {} }

    func selectIcon(_ choice: DirectionAppIconChoice, onFailure: () -> Void = {}) async {
        guard isSupported, !isChanging, active != choice else { return }
        isChanging = true
        // iOS supplies its own confirmation. Read its selection again after either outcome.
        defer {
            isChanging = false
            refresh()
        }
        do {
            try await client.request(choice.alternateName)
        } catch {
            if !Task.isCancelled, !(error is CancellationError), active != choice { onFailure() }
        }
    }
}
