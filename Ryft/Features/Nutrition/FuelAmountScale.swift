import SwiftUI

enum FuelScale: String, CaseIterable {
    case half, original, double

    var symbol: String {
        switch self {
        case .half: "½×"
        case .original: "1×"
        case .double: "2×"
        }
    }

    var label: LocalizedStringKey {
        switch self {
        case .half: "Halve amount"
        case .original: "Original amount"
        case .double: "Double amount"
        }
    }

    func target(current: Double?, original: Double?) -> Double? {
        let next: Double?
        switch self {
        case .half: next = current.map { $0 / 2 }
        case .original: next = original
        case .double: next = current.map { $0 * 2 }
        }
        guard let next, NutritionServingPreview.isValidQuantity(next) else { return nil }
        return next
    }
}

struct FuelAmountScale: View {
    let current: Double?
    let original: Double?
    let choose: (Double) -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        HStack(spacing: 8) {
            ForEach(FuelScale.allCases, id: \.self) { action in
                let value = action.target(current: current, original: original)
                Button {
                    if let value { choose(value) }
                } label: {
                    Text(verbatim: action.symbol).directionText(.bodyMStrong)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .foregroundStyle(DirectionColor.carbon)
                        .background(DirectionColor.cloud, in: Capsule())
                }
                .buttonStyle(DirectionPressStyle())
                .disabled(value == nil)
                .accessibilityLabel(Text(action.label))
                .accessibilityValue(Text(verbatim: value.map { NutritionDisplay.editableQuantity($0, locale: locale) } ?? ""))
                .accessibilityIdentifier("fuel.scale.\(action.rawValue)")
            }
        }
    }
}

extension NutritionDraftItem {
    func previewChangingQuantity(_ value: String, locale: Locale) -> NutritionDraftItem? {
        var copy = self
        do {
            try copy.applyQuantity(value, locale: locale)
            return copy
        } catch {
            return nil
        }
    }
}

#if DEBUG
#Preview("Scale a portion") {
    FuelAmountScale(current: 125, original: 250, choose: { _ in }).padding().directionPresented()
}
#endif
