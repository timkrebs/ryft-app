import SwiftUI

enum HydrationLabels {
    static func volume(_ ml: Int, locale: Locale) -> Text {
        let value = HydrationDashboardPresentation.number(ml, locale: locale)
        return Text("\(value) ml")
    }

    static func mode(_ mode: HydrationDefaultMode) -> Text {
        switch mode {
        case .instant: Text("Instant", comment: "Hydration sticker mode that logs immediately.")
        case .askHalf: Text("Ask (50 % or 100 %)", comment: "Hydration sticker mode that asks for a portion.")
        }
    }

    static func drink(_ type: String) -> Text {
        Text(verbatim: HydrationDrinkType.displayName(for: type))
    }

    #if DEBUG
    static var writeStickerRow: some View {
        GroupedRow.action(Text("Write a sticker — coming soon"), icon: "wave.3.right") {}
            .disabled(true)
    }
    #endif
}

extension HydrationStore.Problem {
    var message: String {
        switch self {
        case .tagLimit: String(localized: "You have \(100) stickers. Delete one to set up another.")
        case .tagDeleted: String(localized: "This sticker was deleted.")
        case .conflictResolved: String(localized: "Hydration changed on another device. Review it and try again.")
        }
    }
}
