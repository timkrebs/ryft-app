import SwiftUI

enum FuelEntryPoint: Equatable {
    case manual, scan, barcode, search, entry, water, balance, score, quality
}

struct DirectionFuelAccess {
    let meals: Bool
    let water: Bool
    var readOnly = false
    var waterReadOnly: Bool?
    var waterPaused: Bool { waterReadOnly ?? readOnly }
    let host: @MainActor (Bool, Binding<FuelEntryPoint?>) -> AnyView
}

extension EnvironmentValues {
    @Entry var directionFuelAccess: DirectionFuelAccess?
}
