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
    let benefit: String
    let phases: [BreathPhaseDTO]
    let defaultMinutes: Int

    var runtimePhases: [BreathPhase] {
        phases.map { BreathPhase(kind: $0.kind, duration: $0.duration) }
    }

    var cycleDuration: Double {
        phases.reduce(0) { $0 + $1.duration }
    }

    struct BreathPhaseDTO: Hashable, Codable {
        let kind: BreathPhaseKind
        let duration: Double
    }

    static let coherent = BreathRitual(
        id: "coherent",
        name: "Coherent Flow",
        tagline: "Balanced heart-breath rhythm",
        cadenceLabel: "5.5 · 5.5",
        benefit: "Calm focus",
        phases: [
            .init(kind: .inhale, duration: 5.5),
            .init(kind: .exhale, duration: 5.5)
        ],
        defaultMinutes: 3
    )

    static let box = BreathRitual(
        id: "box",
        name: "Box Focus",
        tagline: "Steady clarity before anything big",
        cadenceLabel: "4 · 4 · 4 · 4",
        benefit: "Sharp calm",
        phases: [
            .init(kind: .inhale, duration: 4.0),
            .init(kind: .hold, duration: 4.0),
            .init(kind: .exhale, duration: 4.0),
            .init(kind: .rest, duration: 4.0)
        ],
        defaultMinutes: 4
    )

    static let downshift = BreathRitual(
        id: "downshift",
        name: "Evening 4-7-8",
        tagline: "Unwind the nervous system for sleep",
        cadenceLabel: "4 · 7 · 8",
        benefit: "Deep rest",
        phases: [
            .init(kind: .inhale, duration: 4.0),
            .init(kind: .hold, duration: 7.0),
            .init(kind: .exhale, duration: 8.0)
        ],
        defaultMinutes: 5
    )

    static let sigh = BreathRitual(
        id: "sigh",
        name: "Double Sigh",
        tagline: "Fastest reset for acute tension",
        cadenceLabel: "2 + 1 · 6",
        benefit: "Quick relief",
        phases: [
            .init(kind: .inhale, duration: 2.0),
            .init(kind: .topUp, duration: 1.0),
            .init(kind: .exhale, duration: 6.0)
        ],
        defaultMinutes: 2
    )

    static let all: [BreathRitual] = [.coherent, .box, .downshift, .sigh]

    static func find(id: String) -> BreathRitual {
        all.first { $0.id == id } ?? .coherent
    }
}
