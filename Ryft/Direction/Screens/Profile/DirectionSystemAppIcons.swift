import UIKit

struct DirectionSystemAppIcons: DirectionAppIconClient {
    var supportsAlternates: Bool { UIApplication.shared.supportsAlternateIcons }
    var activeName: String? { UIApplication.shared.alternateIconName }

    func request(_ name: String?) async throws {
        try await UIApplication.shared.setAlternateIconName(name)
    }
}

@MainActor
extension DirectionAppIconPicker {
    static let system = DirectionAppIconPicker(client: DirectionSystemAppIcons())
}
