import SwiftUI

/// The six families the body parts fold into, each with a colour that follows
/// it everywhere: routine cards, exercise rows, history dots.
enum MuscleGroup: CaseIterable, Hashable {
    case chest, back, legs, shoulders, arms, core, other

    init(_ part: BodyPart) {
        switch part {
        case .chest: self = .chest
        case .back: self = .back
        case .quads, .hamstrings, .glutes, .calves: self = .legs
        case .shoulders, .traps: self = .shoulders
        case .biceps, .triceps, .forearms: self = .arms
        case .core: self = .core
        default: self = .other
        }
    }

    var color: Color {
        switch self {
        case .chest: .dynamic(light: 0xF2593A, dark: 0xFF7759)
        case .back: .dynamic(light: 0x14A68F, dark: 0x2DD4B8)
        case .legs: .dynamic(light: 0x7D5CF0, dark: 0x9B82FF)
        case .shoulders: .dynamic(light: 0xE8950C, dark: 0xFFB13D)
        case .arms: .dynamic(light: 0xE6408A, dark: 0xFF64A8)
        case .core: .dynamic(light: 0x2FB350, dark: 0x45D16A)
        case .other: ForgeColor.accent
        }
    }
}

extension BodyPart {
    var group: MuscleGroup { MuscleGroup(self) }
}

extension Routine {
    /// Groups trained, in the order they first appear.
    var muscleGroups: [MuscleGroup] {
        var groups: [MuscleGroup] = []
        for item in orderedItems {
            guard let part = item.exercise?.primaryBodyPart else { continue }
            let group = MuscleGroup(part)
            if !groups.contains(group) { groups.append(group) }
        }
        return groups
    }

    /// The group with the most exercises; a tie goes to the one listed first.
    var accentGroup: MuscleGroup {
        let parts = orderedItems.compactMap { $0.exercise?.primaryBodyPart }.map(MuscleGroup.init)
        let counts = Dictionary(parts.map { ($0, 1) }, uniquingKeysWith: +)
        return muscleGroups.max { counts[$0, default: 0] < counts[$1, default: 0] } ?? .other
    }
}

extension Color {
    /// A colour that switches with the appearance, from hex values.
    static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1
            )
        })
    }
}
