import SwiftUI
import ForgeCore

/// The little trend line and current best on an exercise row: estimated 1RM
/// over the last sessions, or max reps for bodyweight work.
struct ExerciseTrend: Equatable {
    /// Oldest first, at most `limit` points.
    let points: [Double]
    /// Best ever: kilograms for loaded exercises, reps for bodyweight.
    let best: Double
    let isReps: Bool

    static let limit = 8

    @MainActor
    static func build(exercises: [Exercise], sessions: [WorkoutSession]) -> [UUID: ExerciseTrend] {
        let inputs = sessions.filter { $0.endedAt != nil }.map(\.coreInput)
        var trends: [UUID: ExerciseTrend] = [:]
        for exercise in exercises {
            let series = exercise.isBodyweight
                ? maxRepsSeries(inputs, exerciseID: exercise.id)
                : e1rmSeries(inputs, exerciseID: exercise.id)
            guard !series.isEmpty else { continue }
            let records = personalRecords(inputs, exerciseID: exercise.id)
            let best = exercise.isBodyweight
                ? Double(records.maxReps ?? 0)
                : records.maxWeightKg ?? 0
            trends[exercise.id] = ExerciseTrend(
                points: series.sorted { $0.date < $1.date }.suffix(limit).map(\.value),
                best: best,
                isReps: exercise.isBodyweight
            )
        }
        return trends
    }
}

/// A tiny line, no axes — direction at a glance.
struct Sparkline: View {
    let points: [Double]
    let color: Color

    var body: some View {
        Canvas { context, size in
            guard points.count > 1, let low = points.min(), let high = points.max() else { return }
            let span = max(high - low, 0.0001)
            var path = Path()
            for (index, value) in points.enumerated() {
                let x = size.width * CGFloat(index) / CGFloat(points.count - 1)
                let y = size.height * (1 - CGFloat((value - low) / span))
                if index == 0 { path.move(to: CGPoint(x: x, y: y)) } else { path.addLine(to: CGPoint(x: x, y: y)) }
            }
            context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
        }
        .padding(2)
        .accessibilityHidden(true)
    }
}
