import Foundation

enum Soundscape: String, CaseIterable, Identifiable, Codable {
    case ocean
    case rain
    case drone
    case silence

    var id: String { rawValue }

    var name: String {
        switch self {
        case .ocean: return "Ocean Wash"
        case .rain: return "Soft Rain"
        case .drone: return "Warm Drone"
        case .silence: return "Pure Silence"
        }
    }

    var systemImage: String {
        switch self {
        case .ocean: return "water.waves"
        case .rain: return "cloud.rain"
        case .drone: return "waveform"
        case .silence: return "speaker.slash"
        }
    }

    var description: String {
        switch self {
        case .ocean: return "Slow tidal surf shaped live on device"
        case .rain: return "Filtered evening rain with soft hush"
        case .drone: return "Lydian glass chord that breathes gently"
        case .silence: return "Visual orb & tactile haptics only"
        }
    }
}
