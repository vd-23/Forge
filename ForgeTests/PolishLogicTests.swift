import Testing
import Foundation
import SwiftData
@testable import Forge

@Suite @MainActor
struct PolishLogicTests {
    let container = PersistenceController.makeInMemoryContainer()
    var ctx: ModelContext { container.mainContext }

    // MARK: Muscle groups

    @Test func bodyPartsFoldIntoSixGroups() {
        #expect(MuscleGroup(.chest) == .chest)
        #expect(MuscleGroup(.traps) == .shoulders)
        #expect(MuscleGroup(.hamstrings) == .legs)
        #expect(MuscleGroup(.calves) == .legs)
        #expect(MuscleGroup(.forearms) == .arms)
        #expect(MuscleGroup(.core) == .core)
        #expect(MuscleGroup(.cardio) == .other)
        #expect(MuscleGroup(.custom(named: "Neck")) == .other)
    }

    // MARK: Routine accent

    private func routine(_ parts: [BodyPart]) -> Routine {
        let routine = Routine(name: "R")
        routine.items = parts.enumerated().map { index, part in
            let exercise = Exercise(name: "E\(index)", primaryBodyPart: part)
            ctx.insert(exercise)
            return RoutineItem(exercise: exercise, order: index)
        }
        ctx.insert(routine)
        return routine
    }

    @Test func aRoutineTakesTheColourOfItsMostTrainedGroup() {
        let push = routine([.chest, .shoulders, .chest, .triceps, .triceps, .triceps])
        #expect(push.accentGroup == .arms)
        #expect(push.muscleGroups == [.chest, .shoulders, .arms])
    }

    @Test func aTieGoesToTheGroupThatComesFirst() {
        #expect(routine([.back, .biceps, .back, .biceps]).accentGroup == .back)
    }

    @Test func anEmptyRoutineIsNeutral() {
        #expect(routine([]).accentGroup == .other)
    }

    // MARK: Live PRs

    private func finishedSession(_ exercise: Exercise, sets: [(Double?, Double?, Int)], daysAgo: Int) {
        let session = WorkoutSession(startedAt: .now.addingTimeInterval(Double(-daysAgo) * 86_400), sourceRoutine: nil, sourceRoutineName: "Old")
        session.endedAt = session.startedAt.addingTimeInterval(3600)
        let we = WorkoutExercise(exercise: exercise, exerciseID: exercise.id, order: 0)
        for (index, set) in sets.enumerated() {
            let s = ExerciseSet(order: index, weightKg: set.0, addedWeightKg: set.1, reps: set.2)
            s.isComplete = true
            we.sets.append(s)
        }
        session.exercises.append(we)
        ctx.insert(session)
        try? ctx.save()
    }

    private func liveSet(_ exercise: Exercise, _ controller: WorkoutController, weight: Double?, added: Double? = nil, reps: Int) throws -> ExerciseSet {
        let routine = Routine(name: "Now")
        routine.items = [RoutineItem(exercise: exercise, order: 0, targetSets: 1)]
        ctx.insert(routine)
        let session = try controller.start(from: routine)
        let set = session.orderedExercises[0].orderedSets[0]
        set.weightKg = weight
        set.addedWeightKg = added
        set.reps = reps
        controller.toggleComplete(set)
        return set
    }

    @Test func aHeavierSetIsARecord() throws {
        let bench = Exercise(name: "Bench", primaryBodyPart: .chest)
        ctx.insert(bench)
        finishedSession(bench, sets: [(80, nil, 8)], daysAgo: 3)
        let controller = WorkoutController(context: ctx, restTimer: .quiet())
        #expect(controller.isPersonalRecord(try liveSet(bench, controller, weight: 82.5, reps: 5)))
    }

    @Test func moreRepsAtTheSameWeightBeatsTheEstimatedMax() throws {
        let bench = Exercise(name: "Bench", primaryBodyPart: .chest)
        ctx.insert(bench)
        finishedSession(bench, sets: [(80, nil, 8)], daysAgo: 3)
        let controller = WorkoutController(context: ctx, restTimer: .quiet())
        #expect(controller.isPersonalRecord(try liveSet(bench, controller, weight: 80, reps: 9)))
    }

    @Test func aLighterSetIsNot() throws {
        let bench = Exercise(name: "Bench", primaryBodyPart: .chest)
        ctx.insert(bench)
        finishedSession(bench, sets: [(80, nil, 8)], daysAgo: 3)
        let controller = WorkoutController(context: ctx, restTimer: .quiet())
        #expect(!controller.isPersonalRecord(try liveSet(bench, controller, weight: 70, reps: 8)))
    }

    @Test func theFirstTimeIsNotARecord() throws {
        let bench = Exercise(name: "Bench", primaryBodyPart: .chest)
        ctx.insert(bench)
        let controller = WorkoutController(context: ctx, restTimer: .quiet())
        #expect(!controller.isPersonalRecord(try liveSet(bench, controller, weight: 100, reps: 5)))
    }

    @Test func anUntickedSetIsNotARecordYet() throws {
        let bench = Exercise(name: "Bench", primaryBodyPart: .chest)
        ctx.insert(bench)
        finishedSession(bench, sets: [(80, nil, 8)], daysAgo: 3)
        let controller = WorkoutController(context: ctx, restTimer: .quiet())
        let set = try liveSet(bench, controller, weight: 100, reps: 5)
        controller.toggleComplete(set)
        #expect(!controller.isPersonalRecord(set))
    }

    @Test func bodyweightRecordsCountReps() throws {
        let pullUp = Exercise(name: "Pull-up", primaryBodyPart: .back, isBodyweight: true)
        ctx.insert(pullUp)
        finishedSession(pullUp, sets: [(nil, nil, 10)], daysAgo: 3)
        let controller = WorkoutController(context: ctx, restTimer: .quiet())
        #expect(controller.isPersonalRecord(try liveSet(pullUp, controller, weight: nil, reps: 11)))
    }

    // MARK: Week line

    @Test func theWeekLineSaysWhatChanged() {
        #expect(WeekComparison(this: 3, last: 2).text == "1 more than last week")
        #expect(WeekComparison(this: 2, last: 6).text == "4 fewer than last week")
        #expect(WeekComparison(this: 2, last: 2).text == "Same as last week")
        #expect(WeekComparison(this: 1, last: 0).text == "1 more than last week")
    }

    // MARK: History PR counts

    @Test func historyCountsTheRecordsEachWorkoutSet() {
        let bench = Exercise(name: "Bench", primaryBodyPart: .chest)
        ctx.insert(bench)
        finishedSession(bench, sets: [(80, nil, 8)], daysAgo: 3)
        finishedSession(bench, sets: [(85, nil, 8)], daysAgo: 2)
        finishedSession(bench, sets: [(70, nil, 5)], daysAgo: 1)
        let sessions = (try? ctx.fetch(FetchDescriptor<WorkoutSession>(sortBy: [SortDescriptor(\.startedAt)]))) ?? []

        let counts = SessionRecords.counts(for: sessions)

        #expect(counts[sessions[0].id] == nil)    // nothing to beat yet
        #expect(counts[sessions[1].id] == 2)      // heavier and a higher e1RM
        #expect(counts[sessions[2].id] == nil)
    }
}

@Suite struct RestNoteSplitTests {
    @Test func theNextUpLineSplitsIntoCaptionAndText() {
        #expect(RestTimerBar.split("next: set 3") == ("Next", "Set 3"))
        #expect(RestTimerBar.split("next: Overhead Press") == ("Next", "Overhead Press"))
        #expect(RestTimerBar.split("last set done") == (nil, "Last set done"))
    }
}
