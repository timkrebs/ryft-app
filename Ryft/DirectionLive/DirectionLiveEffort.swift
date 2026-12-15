import Foundation
import Observation

/// Owned by one account's shell. Each workout keeps the shared editor model across renders and navigation.
@MainActor
@Observable
final class DirectionLiveEffort {
    struct WorkoutRead: Equatable {
        let workout: Workout
        let fetchedAt: Date?
    }

    private var models: [UUID: SessionRPEModel] = [:]

    func seed(_ workout: Workout?, from reads: DirectionLiveMeasurements, fetchedAt: Date? = nil) {
        guard let workout, reads.canRead, reads.state.env.recoveryCheckinEnabled else { return }
        if let model = models[workout.id] {
            model.seed(from: workout, readAt: fetchedAt)
        } else {
            let state = reads.state
            models[workout.id] = SessionRPEModel(env: state.env, workoutID: workout.id, workout: workout, repository: state.repository, day: reads.key)
        }
    }

    func input(for workout: Workout?, from reads: DirectionLiveMeasurements) -> DirectionEffortInput? {
        guard let workout, let model = models[workout.id], model.isVisible, reads.canRead else { return nil }
        let state = reads.state
        let owner = AccountBinding(state.env)
        let data = DirectionEffortData(range: 1...10, initial: model.rating, workoutTitle: ActivityStyle.name(for: workout.activity),
                                       workoutMinutes: StrainFormat.minutes(workout.duration))
        return DirectionEffortInput(id: workout.id, data: data, saving: model.saving, error: model.error?.message, details: model.error?.details) {
            guard owner.isCurrent(in: state.env), reads.canRead, state.pickerDayBoundary.today == reads.day else { return false }
            let previous = model.rating
            await model.save($0)
            return owner.isCurrent(in: state.env) && reads.canRead && state.pickerDayBoundary.today == reads.day
                && model.isVisible && model.error == nil && (model.rating != previous || model.rating == Double($0))
        }
    }
}
