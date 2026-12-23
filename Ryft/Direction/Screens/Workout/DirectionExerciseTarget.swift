import SwiftUI

struct DirectionExerciseTarget {
    let name: String
    let region: String
    #if DEBUG
    let showsCurl: Bool
    #endif

    init(name: String, region: String, slug: String, custom: Bool) {
        self.name = name
        self.region = region
        #if DEBUG
        showsCurl = !custom && slug == "dumbbell-curl" && region == "biceps"
        #endif
    }

    // Prefer the posterior view for muscles with clearer coverage there.
    var studioKey: String? {
        switch region {
        case "chest": "front/Chest"
        case "lats": "back/Lats"
        case "traps": "back/Traps"
        case "biceps": "front/Biceps"
        case "triceps": "back/Triceps"
        case "forearms": "front/Forearms"
        case "abs": "front/Abs"
        case "obliques": "front/Obliques"
        case "glutes": "back/Glutes"
        case "quads": "front/Quads"
        case "hamstrings": "back/Hamstrings"
        case "adductors": "front/Adductors"
        case "calves": "back/Calves"
        case "upper_back": "back/Upper back"
        case "front_delts", "side_delts": "front/Shoulders"
        case "rear_delts": "back/Shoulders"
        case "lower_back": "back/Lower back"
        default: nil
        }
    }
}

struct DirectionExerciseTargetRow: View {
    let target: DirectionExerciseTarget
    let title: String
    #if DEBUG
    @State private var presenting = false
    #endif

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack { contents }.fixedSize(horizontal: true, vertical: false)
            VStack(alignment: .leading) { contents }
        }
        #if DEBUG
        .sheet(isPresented: $presenting) {
            if target.showsCurl {
                DirectionExerciseGuide(title: title, muscle: target.name)
                    .presentationDetents([.fraction(0.75), .large])
                    .presentationBackground(DirectionColor.pure)
                    .directionPresented()
            }
        }
        #endif
    }

    @ViewBuilder private var contents: some View {
        HStack(spacing: 5) {
            if let key = target.studioKey {
                DirectionStudioFigure(target: key)
                    .frame(width: 44, height: 44)
                    .background(DirectionColor.cloud)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .accessibilityHidden(true)
            }
            Text(String(target.name)).directionText(.captionMedium).foregroundStyle(DirectionColor.muted)
        }
        #if DEBUG
        if target.showsCurl {
            Button { presenting = true } label: {
                Label {
                    Text("guide_open", tableName: "Direction").directionText(.captionStrong)
                } icon: {
                    DirectionIconView(.right, size: 12)
                }
                .padding(.horizontal, 12).frame(minHeight: 44)
                .background(DirectionColor.cloud, in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("direction.workout.guide")
        }
        #endif
    }
}

#Preview("Exercise target") {
    DirectionExerciseTargetRow(target: .init(name: "Biceps", region: "biceps", slug: "dumbbell-curl", custom: false), title: "Dumbbell curl")
        .environment(\.colorScheme, .light)
}
