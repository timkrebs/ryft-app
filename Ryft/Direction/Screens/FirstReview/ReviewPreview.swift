#if DEBUG
import SwiftUI

extension ReviewData {
    /// Synthetic daily rows from Tagesdaten.json, oldest first. Never part of the production read path.
    static func fixture(kind: CompanionKind? = .pli, partial: Bool = false) -> Self {
        let rows: [(Double?, Double?, Int)] = [
            (396, 4373, 0),
            (nil, nil, 0),
            (395, 7697, 0),
            (412, 9146, 0),
            (436, 5143, 1),
            (428, 8600, 0),
            (375, 8456, 1),
            (nil, nil, 0),
            (419, 6188, 0),
            (440, 5111, 0),
            (416, 7823, 1),
            (396, 4684, 1),
            (398, 5017, 0),
            (nil, nil, 0),
            (408, 7729, 1),
            (nil, 8467, 1),
            (nil, 4229, 0),
            (429, 4240, 0),
            (422, 8219, 0),
            (405, 6652, 0),
            (nil, nil, 0),
            (384, 8156, 0),
            (426, 8611, 0),
            (398, 8758, 0),
            (402, 6420, 1),
            (388, 4621, 1),
            (nil, nil, 0),
            (428, 3694, 0),
            (449, 4384, 0),
            (426, 4082, 1),
            (463, 8025, 1),
            (479, 8325, 0),
            (426, 9485, 0),
            (424, 7630, 0),
            (430, 6078, 1),
            (nil, 6450, 1),
            (418, 5043, 1),
            (nil, nil, 0),
            (437, 6634, 0),
            (434, 4367, 1),
            (nil, 7501, 1),
            (449, 9654, 1),
            (nil, nil, 0),
            (399, 8510, 1),
            (385, 6579, 1),
            (375, 5755, 0),
            (412, 8002, 1),
            (435, 4426, 0),
            (nil, 4386, 0),
            (369, 4656, 0),
            (404, 4595, 0),
            (413, 5069, 0),
            (nil, 7446, 0),
            (nil, nil, 0),
            (436, 8709, 0),
            (411, 9713, 0),
            (444, 5570, 0),
            (473, 9037, 0),
            (422, 9011, 0),
            (414, 9424, 1),
            (481, 4746, 1),
            (405, 5302, 0),
            (483, 8222, 1),
            (444, 5480, 0),
            (391, 9098, 0),
            (nil, 7820, 0),
            (407, 6701, 1),
            (496, 6116, 0),
            (nil, nil, 0),
            (479, 10160, 1),
            (437, 9017, 1),
            (507, 4874, 0),
            (451, 9524, 0),
            (409, 10766, 0),
            (460, 7469, 0),
            (453, 7771, 1),
            (392, 6623, 1),
            (nil, nil, 0),
            (392, 7621, 1),
            (435, 6542, 1),
            (433, 8019, 1),
            (497, 7869, 0),
            (381, 8028, 0),
            (427, 8939, 1),
            (nil, 8171, 0),
            (455, 7612, 0),
            (nil, nil, 0),
            (496, 7418, 0),
            (461, 10338, 1),
            (428, 10894, 1),
        ]
        let calendar = DirectionDetailFormat.utcCalendar
        let start = Date(timeIntervalSince1970: 1790467200)
        let dates = rows.indices.compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
        let days = rows.indices.reversed().map { TrailSnapshot.Day(id: String($0), status: rows[$0].1 == nil ? .empty : .filled) }
        let trail = TrailSnapshot(phase: .complete, days: days, nights: 71, workouts: 33, readings: 11273,
                                  companion: kind, level: kind == nil ? nil : 1, step: 2, example: true)
        var data = Self(trail: trail, dates: dates, zone: calendar.timeZone, firstName: "Tim", workouts: [:])
        for (index, row) in rows.enumerated() {
            data.sleep[index] = partial && index < 60 ? nil : row.0
            data.steps[index] = partial ? nil : row.1
            data.workouts?[index] = row.2
        }
        if partial { data.failures = [.steps] }
        return data
    }
}

#Preview("DE") { ReviewStudio(data: .fixture()).environment(\.locale, Locale(identifier: "de")).directionPresented() }
#Preview("EN") { ReviewStudio(data: .fixture(kind: nil, partial: true)).environment(\.locale, Locale(identifier: "en")).directionPresented() }
#endif

#if DEBUG
/// Uses the same 90 fixture rows for the final import frame and the first analysis.
struct ReviewJourney: View {
    @State private var automatic = true
    let data: ReviewData

    var body: some View {
        let device = DirectionDeviceFixtures.device
        let calendar = DirectionDetailFormat.utcCalendar
        let content = DirectionUnwiredContent(day: device.day, calendar: calendar, staleSince: nil, requestID: nil)
        let importState = TrailPresentation(model: data.trail, automatic: automatic, received: { automatic = false })
        DirectionToday(data: device.today, calendar: calendar,
                       readStatus: DirectionReadStatus(state: .device, data: content, seconds: 0) {}, showsEffort: false)
            .directionTabScroll()
            .modifier(TrailHost(presentation: importState, today: true))
            .modifier(ReviewHost(review: ReviewPresentation(data: data, revision: 1), today: true))
            .directionPresented()
    }
}

#Preview("Import") { ReviewJourney(data: .fixture()) }
#endif

#if DEBUG
struct ReviewCast: View {
    private let choices: [CompanionKind?] = CompanionKind.allCases + [nil]
    var body: some View {
        VStack {
            ForEach(choices.indices, id: \.self) { i in
                let sample = ReviewData.fixture(kind: choices[i])
                HStack {
                    Text(String(choices[i]?.name ?? "–")).font(.caption.bold()).frame(width: 50)
                    ReviewFigure(trail: sample.trail, hero: true)
                    ReviewFigure(trail: sample.trail)
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background { TrailPanorama.landscape.clipShape(RoundedRectangle(cornerRadius: 16)) }
            }
        }.padding().directionPresented()
    }
}
#Preview("Companions") { ReviewCast() }
#endif
