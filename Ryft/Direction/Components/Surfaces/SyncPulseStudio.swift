#if DEBUG
import SwiftUI

struct SyncPulseStudio: View {
    @State private var time = 2.0
    @State private var compact = false
    private let date = Date.now

    var body: some View {
        let rows: [DirectionSyncLine] = [
            .updating(lastSynced: date), .catchingUp(syncedTo: date, fraction: 61.0 / 90),
            .catchingUp(syncedTo: nil, fraction: nil), .offline(lastSynced: date),
            .error(lastSynced: date), .scoresPending(lastSynced: date), .stale(lastSynced: nil),
            .stale(lastSynced: date), .synced(date), .upToDate, .offline(lastSynced: nil)
        ]
        VStack {
            Slider(value: $time, in: 0...9)
            ScrollView {
                ForEach(rows.indices, id: \.self) { index in
                    let signal = SyncSignal(line: rows[index], phase: .upload, interrupted: index == 3)
                    HStack {
                        DirectionWordmarkView(width: 74)
                        Spacer()
                        SyncPulse(signal: signal, now: date, compact: true, expanded: !compact, sample: time, toggle: { compact.toggle() })
                    }
                    if !compact {
                        SyncPulse(signal: signal, now: date, sample: time, toggle: { compact = true }, retry: {})
                    }
                }
            }
        }.padding().background(DirectionColor.cloud).preferredColorScheme(.light)
    }
}

#Preview("Sync") { SyncPulseStudio() }
#endif

#if DEBUG
struct SyncPulseReplay: View {
    @State private var line: DirectionSyncLine?
    @State private var phase: SyncSignal.Phase?
    @State private var retries = 0
    @Environment(\.directionLaunchCovered) private var covered
    let interrupt: Bool
    var companion: CompanionKind?
    @State private var revision: Date?

    private var sample: CompanionSample {
        var choice = CompanionSample()
        choice.choose(companion)
        return choice
    }

    private func readings(_ fixture: DirectionDeviceFixtures) -> DirectionTodayData {
        let day = fixture.today
        guard companion != nil, revision == nil else { return day }
        let night = DirectionNightData(score: nil, duration: .seconds(426 * 60), bedBy: day.night.bedBy,
                                       ticks: [], stages: [], coverage: 85, need: day.night.need)
        return DirectionTodayData(day: day.day, briefingSubtitle: day.briefingSubtitle, recovery: 76,
                                  strain: 10, strainTarget: day.strainTarget, hrv: day.hrv, hrvDelta: day.hrvDelta,
                                  comparisonDays: day.comparisonDays, hrvBars: day.hrvBars, night: night)
    }

    var body: some View {
        let fixture = DirectionDeviceFixtures.device
        let calendar = DirectionDetailFormat.utcCalendar
        let content = DirectionUnwiredContent(day: fixture.day, calendar: calendar, staleSince: nil, requestID: nil)
        DirectionToday(data: readings(fixture), calendar: calendar,
                       readStatus: DirectionReadStatus(state: .device, data: content, seconds: 0) {}, showsEffort: false)
            .directionTabScroll()
            .environment(\.companionSample, .constant(sample))
            .environment(\.companionDay, CompanionDayContext(previewMinute: 450))
            .environment(\.directionSyncHeader, DirectionSyncHeader(line: line, retry: { retries += 1 },
                                                                   phase: phase, completedRevision: revision))
            .task(id: covered ? nil : retries) {
                guard !covered else { return }
                let previous = Date.now.addingTimeInterval(-1800)
                line = .updating(lastSynced: previous)
                if retries == 0 {
                    phase = .read
                    try? await Task.sleep(for: .milliseconds(1600))
                    guard !Task.isCancelled else { return }
                    phase = .upload
                    try? await Task.sleep(for: .milliseconds(3200))
                    guard !Task.isCancelled else { return }
                    if interrupt { line = .offline(lastSynced: previous); return }
                }
                phase = .upload
                try? await Task.sleep(for: .milliseconds(2700))
                guard !Task.isCancelled else { return }
                phase = .score
                try? await Task.sleep(for: .milliseconds(1500))
                guard !Task.isCancelled else { return }
                if companion != nil { revision = .now }
                line = .synced(.now)
            }
    }
}

#Preview("Sync replay") { SyncPulseReplay(interrupt: true).preferredColorScheme(.light) }
#endif
