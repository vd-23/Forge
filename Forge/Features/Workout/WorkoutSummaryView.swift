import SwiftUI

/// Shown once, right after finishing: the numbers for the session just logged.
struct WorkoutSummaryView: View {
    let summary: WorkoutSummary
    /// Set when the workout's exercises no longer match the routine it came from.
    /// What Finish saved to the routine, if the workout changed it.
    var routineChange: WorkoutController.RoutineChange? = nil
    var onUndoRoutineChange: ((WorkoutController.RoutineChange) -> Void)? = nil
    let onDone: () -> Void

    @State private var routineUndone = false

    @AppStorage(Preferences.Key.weightUnit, store: Preferences.defaults)
    private var unit: WeightUnit = .kg

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    hero

                    if let routineChange {
                        routineChangeCard(routineChange)
                    }

                    if !summary.bodyParts.isEmpty {
                        SectionLabel("Trained").padding(.top, 4)
                        HStack(spacing: 6) {
                            ForEach(summary.bodyParts, id: \.self) { part in
                                Chip(part.displayName, tint: part.group.color, fill: part.group.color.opacity(0.14))
                            }
                        }
                    }

                    if !summary.prHits.isEmpty {
                        Label(
                            summary.prHits.count == 1 ? "New personal record" : "\(summary.prHits.count) new personal records",
                            systemImage: "trophy.fill"
                        )
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(ForgeColor.gold)
                        .padding(.top, 4)
                        .symbolEffect(.bounce, options: .nonRepeating)
                        VStack(spacing: 0) {
                            ForEach(Array(summary.prHits.enumerated()), id: \.element.id) { index, hit in
                                if index > 0 { CardDivider() }
                                HStack(spacing: 12) {
                                    Chip("PR", tint: ForgeColor.gold, fill: ForgeColor.goldSoft)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(hit.exerciseName)
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(ForgeColor.ink)
                                        Text(hit.kind.shortName)
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(ForgeColor.ink3)
                                    }
                                    Spacer()
                                }
                                .padding(.vertical, 11)
                                .padding(.horizontal, 16)
                            }
                        }
                        .card(padding: 0, fill: ForgeColor.goldSoft)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
            .forgeBackground()
            .navigationTitle("Workout complete")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { Haptics.tap(); onDone() }
                        .tint(ForgeColor.accentInk)
                }
            }
        }
        .interactiveDismissDisabled()
    }

    /// The workout deviated from its routine — offer to make the routine match.
    private func routineChangeCard(_ change: WorkoutController.RoutineChange) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 5) {
                    Image(systemName: routineUndone ? "arrow.uturn.backward.circle.fill" : "checkmark.circle.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(ForgeColor.accentInk)
                    SectionLabel(routineUndone ? "\(change.routineName) kept as it was" : "\(change.routineName) updated")
                }
                Text(change.diff.summary)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(routineUndone ? ForgeColor.ink3 : ForgeColor.ink)
                    .strikethrough(routineUndone)
            }
            Spacer(minLength: 8)
            if !routineUndone, let onUndoRoutineChange {
                Button("Undo") {
                    onUndoRoutineChange(change)
                    withAnimation(.snappy) { routineUndone = true }
                }
                .buttonStyle(.glass)
            }
        }
        .card()
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 5) {
                Image(systemName: "checkmark").font(.system(size: 10, weight: .heavy))
                    .foregroundStyle(ForgeColor.accentInk)
                SectionLabel("Logged")
            }
            HStack(alignment: .top, spacing: 0) {
                fact("Duration", value: summary.durationLabel)
                fact("Volume", value: WeightFormatting.number(summary.totalVolumeKg, unit: unit, fractionDigits: 0), unit: unit.rawValue)
                fact("Sets", value: "\(summary.workingSetCount)")
            }
        }
        .card(fill: ForgeColor.accentSoft)
    }

    private func fact(_ label: String, value: String, unit: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionLabel(label)
            MeasureText(value: value, unit: unit, valueFont: .system(size: 22, weight: .bold).monospacedDigit())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
