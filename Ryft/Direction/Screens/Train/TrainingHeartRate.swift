import SwiftUI

/// A missing sample ends a segment. Only preview callers have a pulse source today.
struct TrainingHeartRate: View {
    let samples: [Int?]
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.directionQuietMotion) private var quiet
    private var reduceMotion: Bool { reduced || quiet }
    @State private var revealed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("workout_heart_rate", tableName: "Direction").directionText(.bodyMStrong)
            if let newest = samples.last ?? nil {
                Text(String(String(newest) + " bpm")).directionText(.scoreM)
                    .foregroundStyle(DirectionColor.trainingLavender)
            } else {
                Text("training_sensor", tableName: "Direction").directionText(.labelMedium)
                    .foregroundStyle(DirectionColor.scoreSecondary)
            }
            if samples.contains(where: { $0 != nil }) {
                Canvas { context, size in
                    var previous: CGPoint?
                    let values = samples.compactMap { $0 }
                    let low = (values.min() ?? 0) - 5
                    let range = max(10, (values.max() ?? 0) + 5 - low)
                    let tint = DirectionColor.trainingLavender
                    for (index, sample) in samples.enumerated() {
                        guard let sample else { previous = nil; continue }
                        let x = size.width * Double(index) / Double(max(1, samples.count - 1))
                        let y = size.height * (1 - Double(sample - low) / Double(range))
                        let point = CGPoint(x: x, y: y)
                        if let previous {
                            var line = Path()
                            line.move(to: previous)
                            line.addLine(to: point)
                            context.stroke(line, with: .color(tint), lineWidth: 2)
                        }
                        let radius: Double = index == samples.count - 1 ? 4 : 1.5
                        context.fill(Path(ellipseIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)), with: .color(tint))
                        previous = point
                    }
                }
                .frame(height: 74).padding(.horizontal, 5)
                .mask { Rectangle().scaleEffect(x: revealed || reduceMotion ? 1 : 0, anchor: .leading) }
                .onAppear { withAnimation(reduceMotion ? nil : .easeInOut(duration: 1.4)) { revealed = true } }
                .accessibilityHidden(true)
            }
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(DirectionColor.pure)
        .background(DirectionColor.scoreSurface, in: RoundedRectangle(cornerRadius: 23))
    }
}

#if DEBUG
#Preview {
    VStack {
        TrainingHeartRate(samples: [])
        TrainingHeartRate(samples: [110, 117, 124, 122, nil, 130, 128, 137])
    }.directionPresented()
}
#endif
