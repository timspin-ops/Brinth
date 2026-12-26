import Foundation

enum BreathPhaseKind: String, Codable {
    case inhale
    case topUp
    case hold
    case exhale
    case rest

    var label: String {
        switch self {
        case .inhale: return "Inhale"
        case .topUp: return "Sip in"
        case .hold: return "Hold"
        case .exhale: return "Exhale"
        case .rest: return "Rest"
        }
    }
}

enum RitualCategory: String, CaseIterable, Identifiable, Codable {
    case calm = "Calm"
    case focus = "Focus"
    case sleep = "Sleep"
    case energy = "Energy"
    case custom = "Custom"

    var id: String { rawValue }
}

struct BreathPhase: Identifiable, Hashable {
    let id = UUID()
    let kind: BreathPhaseKind
    let duration: Double
}

struct BreathRitual: Identifiable, Hashable, Codable {
    let id: String
    let name: String
    let tagline: String
    let cadenceLabel: String
    let category: RitualCategory
    let phases: [BreathPhaseDTO]
    let defaultMinutes: Int
    var isCustom: Bool = false

    var runtimePhases: [BreathPhase] {
        phases.filter { $0.duration > 0 }.map { BreathPhase(kind: $0.kind, duration: $0.duration) }
    }

    var cycleDuration: Double {
        phases.reduce(0) { $0 + $1.duration }
    }

    struct BreathPhaseDTO: Hashable, Codable {
        let kind: BreathPhaseKind
        let duration: Double
    }

    // MARK: - Calm
    static let coherent = BreathRitual(
        id: "coherent", name: "Coherent Flow",
        tagline: "Balanced heart-breath rhythm", cadenceLabel: "5.5 · 5.5",
        category: .calm,
        phases: [.init(kind: .inhale, duration: 5.5), .init(kind: .exhale, duration: 5.5)],
        defaultMinutes: 3
    )

    static let equal = BreathRitual(
        id: "equal", name: "Equal Breath",
        tagline: "Smooth symmetry for daily calm", cadenceLabel: "4 · 4",
        category: .calm,
        phases: [.init(kind: .inhale, duration: 4.0), .init(kind: .exhale, duration: 4.0)],
        defaultMinutes: 3
    )

    static let resonance = BreathRitual(
        id: "resonance", name: "Resonance",
        tagline: "Slow grounding cadence", cadenceLabel: "5 · 5",
        category: .calm,
        phases: [.init(kind: .inhale, duration: 5.0), .init(kind: .exhale, duration: 5.0)],
        defaultMinutes: 5
    )

    // MARK: - Focus
    static let box = BreathRitual(
        id: "box", name: "Box Focus",
        tagline: "Steady clarity before anything big", cadenceLabel: "4 · 4 · 4 · 4",
        category: .focus,
        phases: [.init(kind: .inhale, duration: 4), .init(kind: .hold, duration: 4), .init(kind: .exhale, duration: 4), .init(kind: .rest, duration: 4)],
        defaultMinutes: 4
    )

    static let triangle = BreathRitual(
        id: "triangle", name: "Triangle",
        tagline: "Crisp three-part concentration", cadenceLabel: "4 · 4 · 4",
        category: .focus,
        phases: [.init(kind: .inhale, duration: 4), .init(kind: .hold, duration: 4), .init(kind: .exhale, duration: 4)],
        defaultMinutes: 3
    )

    static let tactical = BreathRitual(
        id: "tactical", name: "Tactical Reset",
        tagline: "Poised composure under pressure", cadenceLabel: "4 · 2 · 4 · 2",
        category: .focus,
        phases: [.init(kind: .inhale, duration: 4), .init(kind: .hold, duration: 2), .init(kind: .exhale, duration: 4), .init(kind: .rest, duration: 2)],
        defaultMinutes: 3
    )

    // MARK: - Sleep
    static let downshift = BreathRitual(
        id: "downshift", name: "Evening 4-7-8",
        tagline: "Unwind the nervous system for sleep", cadenceLabel: "4 · 7 · 8",
        category: .sleep,
        phases: [.init(kind: .inhale, duration: 4), .init(kind: .hold, duration: 7), .init(kind: .exhale, duration: 8)],
        defaultMinutes: 5
    )

    static let longExhale = BreathRitual(
        id: "long_exhale", name: "Long Exhale",
        tagline: "Double-length release for rest", cadenceLabel: "4 · 8",
        category: .sleep,
        phases: [.init(kind: .inhale, duration: 4), .init(kind: .exhale, duration: 8)],
        defaultMinutes: 5
    )

    static let lunar = BreathRitual(
        id: "lunar", name: "Lunar Drift",
        tagline: "Slow deepening breath for bedtime", cadenceLabel: "4 · 4 · 8",
        category: .sleep,
        phases: [.init(kind: .inhale, duration: 4), .init(kind: .hold, duration: 4), .init(kind: .exhale, duration: 8)],
        defaultMinutes: 5
    )

    // MARK: - Energy
    static let sigh = BreathRitual(
        id: "sigh", name: "Double Sigh",
        tagline: "Fastest reset for acute tension", cadenceLabel: "2 + 1 · 6",
        category: .energy,
        phases: [.init(kind: .inhale, duration: 2), .init(kind: .topUp, duration: 1), .init(kind: .exhale, duration: 6)],
        defaultMinutes: 2
    )

    static let morning = BreathRitual(
        id: "morning", name: "Morning Lift",
        tagline: "Bright brisk inhale to awaken", cadenceLabel: "4 · 2",
        category: .energy,
        phases: [.init(kind: .inhale, duration: 4), .init(kind: .exhale, duration: 2)],
        defaultMinutes: 2
    )

    static let awaken = BreathRitual(
        id: "awaken", name: "Awaken 6-2",
        tagline: "Full filling lift, crisp release", cadenceLabel: "6 · 2",
        category: .energy,
        phases: [.init(kind: .inhale, duration: 6), .init(kind: .exhale, duration: 2)],
        defaultMinutes: 3
    )

    static let allBuiltIn: [BreathRitual] = [
        .coherent, .equal, .resonance,
        .box, .triangle, .tactical,
        .downshift, .longExhale, .lunar,
        .sigh, .morning, .awaken
    ]

    static func makeCustom(name: String, inhale: Double, hold: Double, exhale: Double, rest: Double) -> BreathRitual {
        var phases: [BreathPhaseDTO] = [.init(kind: .inhale, duration: max(1, inhale))]
        if hold > 0 { phases.append(.init(kind: .hold, duration: hold)) }
        phases.append(.init(kind: .exhale, duration: max(1, exhale)))
        if rest > 0 { phases.append(.init(kind: .rest, duration: rest)) }

        let label = phases.map { $0.duration.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int($0.duration))" : String(format: "%.1f", $0.duration) }.joined(separator: " · ")
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)

        return BreathRitual(
            id: "custom-\(UUID().uuidString)",
            name: cleanName.isEmpty ? "My Ritual" : cleanName,
            tagline: "Custom breathing pattern",
            cadenceLabel: label,
            category: .custom,
            phases: phases,
            defaultMinutes: 3,
            isCustom: true
        )
    }

    static func find(id: String, customRituals: [BreathRitual] = []) -> BreathRitual {
        (allBuiltIn + customRituals).first { $0.id == id } ?? .coherent
    }
}
