#if DEBUG
import SwiftUI

struct DirectionOnboardingProgress: View {
    static let steps = 1...6
    private let step: Int

    init(step: Int) {
        self.step = min(max(step, Self.steps.lowerBound), Self.steps.upperBound)
    }

    private var spokenCount: String {
        let format = String(localized: "step_of_total", table: "Direction")
        return String.localizedStringWithFormat(format, step.formatted(), Self.steps.count.formatted())
    }

    var body: some View {
        HStack(spacing: DirectionControlMetrics.tickGap) {
            ForEach(Self.steps, id: \.self) { index in
                Capsule(style: .circular).fill(index <= step ? DirectionColor.carbon : DirectionColor.hairline)
                    .frame(width: DirectionControlMetrics.tickWidth, height: DirectionControlMetrics.tickHeight)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(String(spokenCount)))
    }
}

#Preview {
    DirectionComponentSpecimen.progress.preview
}
#endif
