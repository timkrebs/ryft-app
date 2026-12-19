import SwiftUI

struct DirectionImportSessionDetail: View {
    struct Movement: Identifiable {
        let id: UUID
        let name: String
        let count: String
        let sets: [String]
    }

    let title: String
    let movements: [Movement]
    var clockNote: String?
    var skipped: (count: String, reason: String)?
    let close: () -> Void
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        DirectionImportSheet(title: title, close: close) {
            if let clockNote { DirectionImportStyle.note(clockNote) }
            ForEach(movements) { movement in
                DirectionCard {
                    VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.iconGap) {
                        let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
                        layout {
                            DirectionImportLabel(movement.name).frame(maxWidth: .infinity, alignment: .leading)
                            DirectionImportLabel(movement.count, .caption).foregroundStyle(DirectionColor.muted)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityAddTraits(.isHeader)
                        ForEach(Array(movement.sets.enumerated()), id: \.offset) { index, value in
                            HStack(spacing: DirectionSurfaceMetrics.tileGap) {
                                DirectionImportCopy.label(String(index + 1)).directionText(.caption)
                                    .padding(2)
                                    .frame(minWidth: DirectionControlMetrics.mark, minHeight: DirectionControlMetrics.mark)
                                    .background(DirectionColor.cloud, in: Capsule())
                                DirectionImportLabel(value, .bodyM)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                    .padding(.horizontal, DirectionSpacing.controlPadding)
                    .padding(.vertical, DirectionSpacing.cardPadding)
                }
            }
            if let skipped {
                DirectionCard {
                    DirectionImportRow(title: skipped.count, detail: skipped.reason) { EmptyView() }
                }
            }
        }
    }
}

#if DEBUG
#Preview("Session detail") {
    DirectionImportSessionDetail(title: "Sun, Feb 1 · Upper Body",
                           movements: [.init(id: UUID(), name: "Bench press", count: "2 sets", sets: ["60 kg × 8", "60 kg × 8"])], close: {})
        .directionPresented()
}
#endif
