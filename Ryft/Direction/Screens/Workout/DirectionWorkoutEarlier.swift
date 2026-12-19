import SwiftUI

/// The exercises before the current one, as narrow tiles above its card (owner's idea after U1, prototype).
/// Frame exception: no frame; built from the Next row's fill and radius, the type scale and the colour tokens.
enum DirectionWorkoutEarlier {
    static let visibleLimit = 3

    /// The earlier exercises in workout order: at most `visibleLimit` tiles, the ones closest to the current exercise,
    /// and how many older ones the "+N earlier" tile stands for.
    static func tiles(in data: DirectionWorkoutData) -> (hidden: Int, shown: [(index: Int, exercise: DirectionWorkoutExercise)]) {
        guard let current = data.current, let position = data.exercises.firstIndex(where: { $0.id == current.id }) else {
            return (0, [])
        }
        let earlier = Array(data.exercises.prefix(position).enumerated()).map { (index: $0.offset, exercise: $0.element) }
        let shown = Array(earlier.suffix(visibleLimit))
        return (earlier.count - shown.count, shown)
    }

    struct Summary: Equatable {
        let text: String
        let spoken: String
        let allDone: Bool
    }

    /// "3 × 8 · 80 kg" for the done sets, a range where they differ, or "—" when none is done. Only recorded values count
    /// (never a suggestion), and kg only when every done set recorded one: a mixed bodyweight set claims no load.
    static func summary(_ exercise: DirectionWorkoutExercise, locale: Locale) -> Summary {
        let done = exercise.sets.filter(\.checked)
        guard !done.isEmpty else {
            return Summary(text: "—", spoken: DirectionWorkoutFormat.text("workout_earlier_none", locale: locale), allDone: false)
        }
        let reps = done.compactMap(\.loggedReps)
        var text = if reps.count == done.count, !done.contains(where: { $0.storedValue != nil }) {
            DirectionWorkoutFormat.text("workout_earlier_sets", locale: locale, done.count,
                                        range(reps.map(Double.init)) { DirectionWorkoutFormat.count(Int($0), locale: locale) })
        } else {
            DirectionWorkoutFormat.setCount(done.count, locale: locale)
        }
        let weights = done.compactMap(\.loggedWeight)
        if exercise.showsWeight, !weights.isEmpty, weights.count == done.count {
            text = DirectionWorkoutFormat.text("workout_earlier_weight", locale: locale, text,
                                               range(weights) { DirectionWorkoutFormat.number($0, locale: locale) })
        }
        let allDone = done.count == exercise.sets.count
        let spoken = allDone ? DirectionWorkoutFormat.text("workout_earlier_all_done", locale: locale, text) : text
        return Summary(text: text, spoken: spoken, allDone: allDone)
    }

    private static func range(_ values: [Double], format: (Double) -> String) -> String {
        guard let low = values.min(), let high = values.max() else { return "" }
        return low == high ? format(low) : "\(format(low))–\(format(high))"
    }
}

struct DirectionWorkoutEarlierList: View {
    private let data: DirectionWorkoutData
    private let show: (UUID) -> Void
    private let list: () -> Void
    @Environment(\.locale) private var locale
    @ScaledMetric(relativeTo: .caption) private var checkSize: CGFloat = 14

    init(data: DirectionWorkoutData, show: @escaping (UUID) -> Void, list: @escaping () -> Void) {
        self.data = data
        self.show = show
        self.list = list
    }

    var body: some View {
        let tiles = DirectionWorkoutEarlier.tiles(in: data)
        if !tiles.shown.isEmpty {
            VStack(spacing: 6) {
                if tiles.hidden > 0 {
                    Button(action: list) {
                        tile {
                            Text(String(DirectionWorkoutFormat.text("workout_earlier_more", locale: locale, tiles.hidden)))
                                .directionText(.bodyMMedium)
                                .foregroundStyle(DirectionColor.muted)
                        }
                    }
                    .accessibilityHint(Text("workout_exercise_list_hint", tableName: "Direction"))
                    .accessibilityIdentifier("direction.workout.earlier.more")
                }
                ForEach(tiles.shown, id: \.exercise.id) { item in
                    earlier(item.exercise, index: item.index)
                }
            }
            .buttonStyle(.plain)
        }
    }

    private func earlier(_ exercise: DirectionWorkoutExercise, index: Int) -> some View {
        let summary = DirectionWorkoutEarlier.summary(exercise, locale: locale)
        return Button { show(exercise.id) } label: {
            tile {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(String(exercise.title)).directionText(.bodyMMedium).fixedSize()
                        Spacer(minLength: 0)
                        detail(summary).fixedSize()
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        DirectionWorkoutWordWrap {
                            ForEach(Array(DirectionWorkoutWordWrap.words(exercise.title).enumerated()), id: \.offset) { _, word in
                                Text(String(word)).directionText(.bodyMMedium).lineLimit(1).minimumScaleFactor(0.5)
                            }
                        }
                        detail(summary)
                    }
                }
            }
        }
        // The Button stays the element: `.accessibilityElement(children: .ignore)` dropped its activation (T1 test).
        .accessibilityLabel(Text(String(DirectionWorkoutFormat.text("workout_earlier_label", locale: locale, exercise.title, summary.spoken))))
        .accessibilityHint(Text("workout_earlier_hint", tableName: "Direction"))
        .accessibilityIdentifier("direction.workout.earlier.\(index)")
    }

    private func detail(_ summary: DirectionWorkoutEarlier.Summary) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(String(summary.text)).directionText(.caption).foregroundStyle(DirectionColor.muted)
            if summary.allDone {
                DirectionIconView(.check, size: checkSize).foregroundStyle(DirectionColor.carbon).accessibilityHidden(true)
            }
        }
    }

    private func tile(@ViewBuilder _ content: () -> some View) -> some View {
        content()
            .padding(.horizontal, DirectionSpacing.controlPadding)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: DirectionHeight.hitArea, alignment: .leading)
            .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: DirectionRadius.selectRow))
            .contentShape(Rectangle())
    }
}

/// Lays words out line by line and never splits one: a word wider than the line shrinks instead (AX5 German).
struct DirectionWorkoutWordWrap: Layout {
    /// The pieces a line may break after: whitespace (kept as one trailing space) and a hyphen or slash (kept).
    static func words(_ text: String) -> [String] {
        var pieces: [String] = []
        var piece = ""
        for character in text {
            if character.isWhitespace {
                if !piece.isEmpty {
                    pieces.append(piece + " ")
                } else if let last = pieces.last, !last.hasSuffix(" ") {
                    pieces[pieces.count - 1] = last + " " // "Push / Pull": the space after a separator stays.
                }
                piece = ""
            } else {
                piece.append(character)
                if character == "-" || character == "/" || character == "‐" {
                    pieces.append(piece)
                    piece = ""
                }
            }
        }
        if !piece.isEmpty { pieces.append(piece) }
        if let last = pieces.last, last.hasSuffix(" ") { pieces[pieces.count - 1] = String(last.dropLast()) }
        return pieces
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let frames = place(subviews, width: proposal.width ?? .infinity)
        let width = frames.map(\.maxX).max() ?? 0
        return CGSize(width: proposal.width.map { min($0, width) } ?? width, height: frames.map(\.maxY).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (subview, frame) in zip(subviews, place(subviews, width: bounds.width)) {
            subview.place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                          proposal: ProposedViewSize(frame.size))
        }
    }

    private func place(_ subviews: Subviews, width: CGFloat) -> [CGRect] {
        var frames: [CGRect] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var line: CGFloat = 0
        for subview in subviews {
            var size = subview.sizeThatFits(.unspecified)
            if size.width > width { size = subview.sizeThatFits(ProposedViewSize(width: width, height: nil)) }
            if x > 0, x + size.width > width {
                x = 0
                y += line
                line = 0
            }
            frames.append(CGRect(origin: CGPoint(x: x, y: y), size: size))
            x += size.width
            line = max(line, size.height)
        }
        return frames
    }
}

#if DEBUG
#Preview("Earlier exercises") {
    let names = ["Bench press", "Overhead press", "Barbell row", "Back squat", "Romanian deadlift", "Biceps curl"]
    let exercises = names.enumerated().map { index, name in
        DirectionWorkoutExercise(id: UUID(), catalogID: UUID(), title: name, position: index + 1, notes: "", restSeconds: 120,
                                 showsWeight: true, lastWeight: nil, lastReps: nil,
                                 sets: (0..<3).map { DirectionWorkoutSet(id: UUID(), weight: 80, reps: 8, checked: index < 3 || $0 == 0, current: false) },
                                 canReplace: true, canChangePlan: true)
    }
    let data = DirectionWorkoutData(title: "Strength", exercises: exercises, currentID: exercises[5].id, elapsed: { _ in 0 },
                                    heartRate: nil, volume: 0, checked: 0, allDone: false, finishing: false, rest: nil, sync: .saved)
    DirectionWorkoutEarlierList(data: data, show: { _ in }, list: {})
        .padding(14)
        .background(DirectionColor.cloud)
}
#endif
