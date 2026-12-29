import Foundation

/// Local only. The resume state has totals and pause boundaries, never route points or a filter anchor.
struct RecordingCheckpoint: Codable, Equatable, Sendable {
    let id: UUID
    let sport: Sport
    let grant: String
    let time: Date
    let gps: Bool
    let paused: Bool
    let pipeline: TrackPipeline.Resume

    var phase: String { paused ? "paused" : "recording" }

    var valid: Bool {
        let elapsed = time.timeIntervalSince(pipeline.start)
        guard sport != .strength, !grant.isEmpty, !gps || sport.hasGPS,
              elapsed.isFinite, (0...86_400).contains(elapsed), pipeline.distanceM >= 0,
              gps || pipeline.distanceM == 0 else { return false }
        var previous = pipeline.start
        for pause in pipeline.pauses {
            let end = pause.end ?? time
            guard pause.start >= previous, pause.start <= end, end <= time else { return false }
            previous = end
        }
        return paused == (pipeline.pauses.last.map { $0.end == nil } ?? false)
    }

    func canResume(at now: Date, calendar: Calendar = .current) -> Bool {
        let gap = now.timeIntervalSince(time)
        return gap >= 0 && gap < 6 * 3600 && calendar.isDate(time, inSameDayAs: now)
            && now.timeIntervalSince(pipeline.start) < 86_400
    }
}
