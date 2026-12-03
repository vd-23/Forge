import Foundation
import ForgeCore

/// How many personal records each finished workout set, for the History list.
/// An exercise done for the first time sets none — there was nothing to beat.
@MainActor
enum SessionRecords {
    static func counts(for sessions: [WorkoutSession]) -> [UUID: Int] {
        let inputs = sessions
            .filter { $0.endedAt != nil }
            .map(\.coreInput)
            .sorted { $0.startedAt < $1.startedAt }

        var counts: [UUID: Int] = [:]
        var trained: Set<UUID> = []
        for (index, session) in inputs.enumerated() {
            let history = Array(inputs[..<index])
            let hits = newPersonalRecords(in: session, history: history)
                .filter { trained.contains($0.exerciseID) }
            if !hits.isEmpty { counts[session.id] = hits.count }
            for exercise in session.exercises where !workingSets(exercise.sets).isEmpty {
                trained.insert(exercise.exercise.id)
            }
        }
        return counts
    }
}
