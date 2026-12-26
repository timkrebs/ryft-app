#if DEBUG
import SwiftUI

extension TrailSnapshot {
    static func example(_ second: Double, kind: CompanionKind? = .pli, override: Phase? = nil) -> Self {
        let count = max(0, min(90, Int(floor(90 * (second - 2) / 14))))
        let gaps: Set<Int> = [3, 12, 21, 24, 36, 47, 63, 69, 76, 82, 88]
        let phase: Phase = second < 2 ? .reading : second < 16 ? .importing : second < 20 ? .analyzing : .complete
        let days = (0..<90).map { i in
            Day(id: String(i), status: override == .empty ? .empty : i >= count ? .open : gaps.contains(i) ? .empty : .filled)
        }
        let total = Double(days.filter { $0.status == .filled }.count)
        return Self(phase: override ?? phase, days: days, nights: Int(total * 0.91), workouts: Int(total * 0.42),
                    readings: Int(total * 142.7), companion: kind, level: kind == nil ? nil : 1,
                    step: second < 2 ? 0 : second < 16 ? 1 : 2, example: true)
    }
}

struct TrailStudio: View {
    @State private var second = 9.0
    @State private var selection: TrailSnapshot.Phase?
    @State private var kind: CompanionKind? = .pli
    @State private var home = false
    var controls = true
    var body: some View {
        let model = TrailSnapshot.example(second, kind: kind, override: selection)
        VStack(spacing: 0) {
            if home {
                ScrollView {
                    Button { home = false } label: { TrailCalendar(model: model, compact: true, sample: second) }
                        .buttonStyle(.plain)
                    TrailPanorama(model: model, sample: second)
                }.padding()
            } else {
                TrailDetail(model: model, sample: second, home: { home = true }, retry: { selection = nil })
            }
            if controls {
                HStack {
                    Slider(value: $second, in: 0...20)
                    Button { selection = nil; second = 9 } label: { Text(String("9 s")) }
                    Menu {
                        ForEach(TrailSnapshot.Phase.allCases, id: \.self) { phase in
                            Button { selection = phase } label: { Text(String(describing: phase)) }
                        }
                    } label: { Text(String(describing: model.phase)) }
                    Menu {
                        ForEach(CompanionKind.allCases) { choice in
                            Button { kind = choice } label: { Text(String(choice.name)) }
                        }
                        Button { kind = nil } label: { Text(String("–")) }
                    } label: { Text(String(kind?.name ?? "–")) }
                }.padding()
            }
        }.directionPresented()
    }
}

#Preview("Import") { TrailStudio() }
#Preview("Paused") { TrailDetail(model: .example(9, override: .offline), retry: {}).directionPresented() }
#Preview("Empty") { TrailDetail(model: .example(20, kind: nil, override: .empty)).directionPresented() }
#Preview("Ready") { TrailDetail(model: .example(20)).directionPresented() }
#endif

#if DEBUG
/// Exercises the production navigation boundary with a deterministic clock and no sync service.
struct TrailReplay: View {
    @State private var second = 9.0
    @State private var paused = false
    @State private var continuing = false
    @State private var automatic = true
    @Environment(\.directionLaunchCovered) private var covered
    let interrupt: Bool
    var body: some View {
        let fixture = DirectionDeviceFixtures.device
        let calendar = DirectionDetailFormat.utcCalendar
        let content = DirectionUnwiredContent(day: fixture.day, calendar: calendar, staleSince: nil, requestID: nil)
        let model = TrailSnapshot.example(second, override: paused ? .offline : nil)
        let presentation = TrailPresentation(model: model, automatic: automatic, received: { automatic = false })
        DirectionToday(data: fixture.today, calendar: calendar,
                       readStatus: DirectionReadStatus(state: .device, data: content, seconds: 0) {}, showsEffort: false)
            .directionTabScroll()
            .environment(\.directionSyncHeader, DirectionSyncHeader(line: .updating(lastSynced: nil)))
            .modifier(TrailHost(presentation: presentation, today: true, retry: { paused = false; continuing = true }))
            .task(id: covered ? nil : continuing) {
                guard !covered else { return }
                if interrupt && !continuing {
                    try? await Task.sleep(for: .seconds(7))
                    if !Task.isCancelled { paused = true }
                } else if continuing {
                    let clock = ContinuousClock()
                    let start = clock.now
                    let initial = second
                    while second < 20 {
                        do { try await clock.sleep(for: .milliseconds(50)) } catch { return }
                        let elapsed = start.duration(to: clock.now).components
                        second = min(20, initial + Double(elapsed.seconds) + Double(elapsed.attoseconds) / 1e18)
                    }
                }
            }
            .directionPresented()
    }
}

#Preview("Navigation") { TrailReplay(interrupt: true) }
#endif
