import SwiftUI

struct DirectionExerciseLibraryInput {
    let catalog: @MainActor () -> DirectionWorkoutCatalog
    let refresh: @MainActor (Bool) async -> Bool
    let start: @MainActor (UUID) -> Void
}

enum DirectionExerciseHistory: Equatable {
    case empty, unavailable
    case sets([String], stale: Bool)
}

struct DirectionExerciseThumbnail: View {
    let target: DirectionExerciseTarget?

    var body: some View {
        Group {
            if let key = target?.studioKey {
                DirectionStudioFigure(key.hasPrefix("back/") ? .back : .front, colors: [key: DirectionColor.volt])
                    .padding(3)
            } else {
                DirectionIconView(.dumbbell, size: 23)
            }
        }
        .frame(width: 46, height: 46)
        .background(DirectionColor.trainingLavender.opacity(0.28), in: RoundedRectangle(cornerRadius: 14))
        .accessibilityHidden(true)
    }
}

struct DirectionExerciseFilters: View {
    let muscles: [DirectionWorkoutMuscle]
    @Binding var selected: String?
    private var motion = DirectionInteractionMotion()

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 6) {
                chip(nil, Text("training_all", tableName: "Direction"))
                ForEach(muscles) { muscle in chip(muscle.id, Text(String(muscle.title))) }
            }
        }
        .scrollIndicators(.hidden)
    }

    private func chip(_ id: String?, _ text: Text) -> some View {
        let active = selected == id
        let reduceMotion = motion.reduceMotion
        return Button {
            withAnimation(reduceMotion ? nil : DirectionMotion.select) { selected = id }
        } label: {
            text.directionText(.labelStrong)
                .foregroundStyle(active ? DirectionColor.pure : DirectionColor.carbon)
                .padding(.horizontal, 15).frame(minHeight: 44)
                .background(active ? DirectionColor.carbon : DirectionColor.pure, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(active ? .isSelected : [])
        .accessibilityIdentifier("direction.library.filter." + (id ?? "all"))
    }
}

struct DirectionExerciseLibrary: View {
    let input: DirectionExerciseLibraryInput
    let start: (UUID) -> Void
    @State private var query = ""
    @State private var filter: String?
    @State private var selected: UUID?
    @State private var refresh = 0
    @State private var loading = true
    @State private var failed = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let catalog = input.catalog()
        let rows = catalog.matching(query, muscle: filter)
        let filtered = !query.isEmpty || filter != nil
        VStack(spacing: 10) {
            DirectionCoverHeader("training_library", back: true) { dismiss() }
            VStack(spacing: 10) {
                HStack {
                    DirectionIconView(.search, size: 18).accessibilityHidden(true)
                    TextField(text: $query) { Text("training_search", tableName: "Direction") }
                        .directionText(.bodyL).autocorrectionDisabled().submitLabel(.search)
                        .accessibilityIdentifier("direction.library.search")
                    if !query.isEmpty {
                        Button { query = "" } label: { DirectionIconView(.x, size: 16).frame(width: 44, height: 44) }
                            .accessibilityLabel(Text("clear_search", tableName: "Direction"))
                    }
                }
                .padding(.horizontal, 14).frame(minHeight: 48)
                .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 15))
                DirectionExerciseFilters(muscles: catalog.muscles, selected: $filter)
            }
            .padding(.horizontal, DirectionSpacing.cardPadding)
            ScrollView {
                VStack(spacing: 10) {
                    if loading {
                        ProgressView().accessibilityLabel(Text("workout_loading", tableName: "Direction"))
                    } else if failed || catalog.offline {
                        Text(catalog.readNotice, tableName: "Direction")
                            .directionText(.bodyM)
                        if !catalog.offline { DirectionQuietButton("workout_try_again") { refresh += 1 } }
                    }
                    if rows.isEmpty {
                        if !loading && catalog.rows.isEmpty && !failed && !catalog.offline {
                            Text("workout_catalog_unavailable", tableName: "Direction").directionText(.cardTitle)
                            DirectionQuietButton("try_again") { refresh += 1 }
                        } else if !loading && !catalog.rows.isEmpty && filtered {
                            Text("training_no_matches", tableName: "Direction").directionText(.cardTitle)
                            DirectionQuietButton("training_reset") {
                                query = ""
                                filter = nil
                            }
                        }
                    } else {
                        LazyVStack(spacing: 0) {
                            ForEach(rows) { row in
                                Button { selected = row.id } label: {
                                    HStack(spacing: 11) {
                                        DirectionExerciseThumbnail(target: row.target)
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(String(row.title)).directionText(.bodyLMedium)
                                            Text(String(row.detail)).directionText(.caption).foregroundStyle(DirectionColor.muted)
                                        }
                                        .fixedSize(horizontal: false, vertical: true)
                                        Spacer(minLength: 0)
                                        DirectionIconView(.right, size: 16).accessibilityHidden(true)
                                    }
                                    .padding(.vertical, 11)
                                    .contentShape(Rectangle())
                                }
                                .accessibilityIdentifier("direction.library.exercise." + row.id.uuidString)
                                if row.id != rows.last?.id { Divider() }
                            }
                        }
                        .padding(.horizontal, 14)
                        .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 23))
                    }
                }
                .padding(.horizontal, DirectionSpacing.cardPadding)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .buttonStyle(.plain)
        .foregroundStyle(DirectionColor.carbon)
        .background(DirectionColor.cloud.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .background { DirectionBackSwipe().allowsHitTesting(false) }
        .task(id: input.catalog().offline ? nil : refresh) {
            guard !input.catalog().offline else {
                loading = false
                return
            }
            loading = true
            let success = await input.refresh(refresh > 0)
            guard !Task.isCancelled else { return }
            failed = !success
            loading = false
        }
        .navigationDestination(item: $selected) { id in
            if let choice = input.catalog().rows.first(where: { $0.id == id }) {
                DirectionExerciseDetail(choice: choice, actionTitle: "training_start_exercise") { start(id) }
                    .background { DirectionBackSwipe().allowsHitTesting(false) }
            } else {
                Text("workout_catalog_unavailable", tableName: "Direction")
            }
        }
    }
}

struct DirectionExerciseDetail: View {
    let choice: DirectionWorkoutChoice
    let actionTitle: LocalizedStringKey
    let action: () -> Void
    @State private var history: DirectionExerciseHistory?
    @State private var retry = 0
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 10) {
            DirectionCoverHeader("training_details", back: true) { dismiss() }
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    VStack(alignment: .leading, spacing: 5) {
                        ZStack {
                            Circle().fill(DirectionColor.trainingLavender).frame(width: 156, height: 156)
                            if let key = choice.target?.studioKey {
                                DirectionStudioFigure(key.hasPrefix("back/") ? .back : .front, colors: [key: DirectionColor.volt])
                            } else {
                                DirectionIconView(.dumbbell, size: 60)
                            }
                        }
                        .frame(maxWidth: .infinity).frame(height: 182).accessibilityHidden(true)
                        if !choice.detail.isEmpty { Text(String(choice.detail)).directionText(.labelMedium) }
                        Text(String(choice.title)).directionText(.titleSheet).accessibilityAddTraits(.isHeader)
                    }
                    .padding(16)
                    .background(LinearGradient(colors: [DirectionColor.trainingLavender.opacity(0.18), DirectionColor.trainingLavender.opacity(0.44)],
                                               startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 23))
                    if choice.history != nil { lastWorkout }
                    DirectionCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("training_execution", tableName: "Direction").directionText(.cardTitle)
                            Text("training_no_instructions", tableName: "Direction").directionText(.bodyM).foregroundStyle(DirectionColor.muted)
                            #if DEBUG
                            if let target = choice.target, target.showsCurl { DirectionExerciseTargetRow(target: target, title: choice.title) }
                            #endif
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                    }
                }
                .padding(.horizontal, DirectionSpacing.cardPadding)
            }
            DirectionPrimaryButton(actionTitle, action: action)
                .accessibilityIdentifier("direction.library.action")
                .padding(.horizontal, DirectionSpacing.cardPadding)
                .padding(.bottom, 8)
        }
        .foregroundStyle(DirectionColor.carbon)
        .background(DirectionColor.cloud.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .task(id: retry) {
            guard let read = choice.history else { return }
            history = nil
            let result = await read(retry > 0)
            if !Task.isCancelled { history = result }
        }
    }

    private var lastWorkout: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("training_last", tableName: "Direction").directionText(.labelMedium).foregroundStyle(DirectionColor.scoreSecondary)
            switch history {
            case nil:
                ProgressView().tint(DirectionColor.pure).accessibilityLabel(Text("workout_loading", tableName: "Direction"))
            case .empty:
                Text("training_first", tableName: "Direction").directionText(.cardTitle)
            case let .sets(values, stale):
                ForEach(values.indices, id: \.self) { i in Text(String(values[i])).directionText(.cardTitle).monospacedDigit() }
                if stale {
                    Text("training_history_stale", tableName: "Direction").directionText(.label)
                    retryButton
                }
            case .unavailable:
                Text("training_history_failed", tableName: "Direction").directionText(.bodyM)
                retryButton
            }
        }
        .foregroundStyle(DirectionColor.pure)
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(DirectionColor.scoreSurface, in: RoundedRectangle(cornerRadius: 23))
    }

    private var retryButton: some View {
        Button { retry += 1 } label: {
            Text("workout_try_again", tableName: "Direction").directionText(.button).foregroundStyle(DirectionColor.volt).frame(minHeight: 44)
        }
    }
}

#if DEBUG
#Preview("Exercise library") {
    NavigationStack {
        DirectionExerciseLibrary(input: .init(catalog: { .init() }, refresh: { _ in true }, start: { _ in })) { _ in }
    }.directionPresented()
}

#Preview("Exercise detail") {
    DirectionExerciseDetail(choice: .init(id: UUID(), title: "Bench press", detail: "Chest · Barbell",
                                         target: .init(name: "Chest", region: "chest", slug: "bench", custom: false),
                                         history: { _ in .sets(["60 kg × 8"], stale: false) }), actionTitle: "training_start_exercise") {}
        .directionPresented()
}
#endif
