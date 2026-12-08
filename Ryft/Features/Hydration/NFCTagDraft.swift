import Foundation

struct NFCTagDraft {
    static let volumePresets = [250, 500, 750, 1_000]
    static let volumeRange = 50...3_000
    static let caffeineRange = 0.0...1_000.0

    var name: String
    var volumeMl: Int?
    var drinkType: String
    var mode: HydrationDefaultMode
    var hasCaffeine: Bool
    var caffeineMg: Double?

    init(tag: HydrationTag? = nil) {
        name = tag?.name ?? ""
        volumeMl = tag?.volumeMl ?? 500
        drinkType = tag?.drinkType ?? "water"
        mode = tag?.defaultMode ?? .instant
        hasCaffeine = tag?.caffeineMg != nil
        caffeineMg = tag?.caffeineMg
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    var validName: Bool {
        (1...60).contains(trimmedName.unicodeScalars.count)
    }
    var validVolume: Bool { volumeMl.map(Self.volumeRange.contains) == true }
    var validCaffeine: Bool { !hasCaffeine || caffeineMg.map(Self.caffeineRange.contains) == true }

    func input(revision: Int) -> HydrationTagInput? {
        guard validName, let volumeMl, validVolume, validCaffeine else { return nil }
        return HydrationTagInput(revision: revision, name: trimmedName, volumeMl: volumeMl, drinkType: drinkType,
                                 defaultMode: mode, caffeineMg: hasCaffeine ? caffeineMg : nil)
    }
}
