import SwiftUI

struct DirectionJournalDayChooser: View {
    struct Day: Identifiable {
        let id: String
        let title: String
        let subtitle: String?
        let selected: Bool
    }

    let days: [Day]
    let close: () -> Void
    let select: (String) -> Void

    private static func scrim(close: @escaping () -> Void) -> some View {
        Button(action: close) {
            DirectionColor.carbon.opacity(0.36).contentShape(Rectangle()).ignoresSafeArea()
        }.buttonStyle(.plain).accessibilityHidden(true)
    }

    /// The overlay shares the entry's safe area and leaves only the chooser interactive while open.
    static func presenting<Entry: View, Chooser: View>(
        _ entry: Entry, isOpen: Bool, close: @escaping () -> Void,
        @ViewBuilder chooser: () -> Chooser
    ) -> some View {
        ZStack(alignment: .bottom) {
            entry.accessibilityHidden(isOpen).allowsHitTesting(!isOpen)
            if isOpen {
                scrim(close: close).transition(.opacity)
                chooser().transition(.asymmetric(insertion: .move(edge: .bottom), removal: .opacity))
            }
        }
    }

    var body: some View {
        let shape = UnevenRoundedRectangle(topLeadingRadius: 34, topTrailingRadius: 34)
        return VStack(spacing: 0) {
            DirectionSheetHeader("journal_choose_day", close: close)
                .padding(.bottom, DirectionStroke.hairline)
            ScrollView {
                DirectionCard {
                    VStack(spacing: 0) {
                        ForEach(days) { day in
                            row(day)
                            if day.id != days.last?.id {
                                DirectionColor.hairline.frame(height: DirectionStroke.hairline)
                                    .accessibilityHidden(true)
                            }
                        }
                    }
                }.padding(.horizontal, DirectionSpacing.controlPadding)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)
            .frame(maxHeight: 405)
        }
        .background {
            Color.clear.directionDimmedSheet(in: shape)
                .ignoresSafeArea(.container, edges: .bottom)
        }
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape, close)
        .directionPresented()
    }

    private func row(_ day: Day) -> some View {
        Button { select(day.id) } label: {
            HStack(spacing: DirectionSpacing.cardGap) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(day.title)).directionText(.bodyLMedium)
                    if let subtitle = day.subtitle {
                        Text(String(subtitle)).directionText(.caption).foregroundStyle(DirectionColor.muted)
                    }
                }
                Spacer(minLength: 0)
                if day.selected {
                    DirectionIconView(.check, size: DirectionControlMetrics.circleIcon).accessibilityHidden(true)
                }
            }
            .padding(.horizontal, DirectionSpacing.controlPadding)
            .padding(.vertical, 11)
            .frame(minHeight: 57)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(String(day.title)))
        .accessibilityValue(Text(String(day.subtitle ?? "")))
        .accessibilityAddTraits(day.selected ? .isSelected : [])
        .accessibilityIdentifier("direction.journal.day.\(day.id)")
    }
}
