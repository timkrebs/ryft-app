import SwiftUI

/// The same calendar and date selection serve activity history and weekly tasks.
struct TodayDateStrip: View {
    struct Marker {
        let symbol: String
        let label: String
    }

    let dates: [Date]
    let calendar: Calendar
    let selected: Date
    let counts: [Int]
    var markers: [Date: Marker] = [:]
    let select: (Date) -> Void
    @Namespace private var cursor
    @Environment(\.locale) private var locale

    var body: some View {
        ViewThatFits(in: .horizontal) {
            strip
            ScrollView(.horizontal) { strip }.scrollIndicators(.hidden)
        }
    }

    private func dateLabel(_ date: Date, short: Bool = false) -> String {
        var style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
        style = style.weekday(short ? .abbreviated : .wide)
        return date.formatted(short ? style : style.day().month(.abbreviated))
    }

    private var strip: some View {
        HStack(spacing: 0) {
            ForEach(dates.indices, id: \.self) { i in
                let date = dates[i]
                let active = date == selected
                Button { select(date) } label: {
                    VStack(spacing: 5) {
                        Text(String(dateLabel(date, short: true).prefix(2))).directionText(.captionMedium)
                        if let marker = markers[date] {
                            Text(String(marker.symbol)).directionText(.bodyMStrong)
                                .frame(width: 34, height: 34)
                                .background(marker.symbol == "✓" ? DirectionColor.crewLime : DirectionColor.cloud, in: Circle())
                                .overlay { if active { Circle().strokeBorder(DirectionColor.carbon, lineWidth: 2) } }
                        } else {
                            Text(String(calendar.component(.day, from: date))).directionText(.bodyMStrong)
                        }
                        Circle().fill(active ? DirectionColor.crewLime : DirectionColor.carbon)
                            .frame(width: 5, height: 5).opacity(counts[i] == 0 ? 0 : 1)
                    }
                    .fixedSize().padding(.vertical, 8).frame(minWidth: 44, maxWidth: .infinity)
                    .foregroundStyle(active && markers.isEmpty ? DirectionColor.pure : DirectionColor.carbon)
                    .background {
                        if active && markers.isEmpty {
                            RoundedRectangle(cornerRadius: DirectionRadius.field).fill(DirectionColor.carbon)
                                .matchedGeometryEffect(id: "selected", in: cursor)
                        }
                    }.contentShape(Rectangle())
                }
                .accessibilityLabel(dateLabel(date))
                .accessibilityValue(markers[date]?.label ?? String(counts[i]))
                .accessibilityAddTraits(active ? .isSelected : [])
                .accessibilityIdentifier("direction.today.week.\(i)")
            }
        }
    }

}

#Preview {
    let dates = TodayAgenda.dates(today: .now, calendar: .current)
    TodayDateStrip(dates: dates, calendar: .current, selected: dates[0], counts: dates.map { _ in 0 }, select: { _ in })
        .directionPresented()
}
