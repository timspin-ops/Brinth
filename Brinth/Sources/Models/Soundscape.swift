import Foundation

enum SoundscapeCategory: String, CaseIterable {
    case nature = "Nature"
    case ambient = "Ambient"
    case quiet = "Quiet"
}

enum Soundscape: String, CaseIterable, Identifiable, Codable {
    case ocean
    case rain
    case stream
    case wind
    case deepAmbient
    case sunlightLeaves
    case silence

    var id: String { rawValue }

    var name: String {
        switch self {
        case .ocean: return "Peaceful Ocean"
        case .rain: return "Gentle Rain"
        case .stream: return "Forest Stream"
        case .wind: return "Alpine Wind"
        case .deepAmbient: return "Deep Ambient"
        case .sunlightLeaves: return "Sunlight Leaves"
        case .silence: return "Pure Silence"
        }
    }

    var category: SoundscapeCategory {
        switch self {
        case .ocean, .rain, .stream, .wind: return .nature
        case .deepAmbient, .sunlightLeaves: return .ambient
        case .silence: return .quiet
        }
    }

    var bundleFileName: String? {
        switch self {
        case .ocean: return "peaceful-ocean"
        case .rain: return "gentle-rain-1"
        case .stream: return "gentle-forest-stream"
        case .wind: return "gentle-wind"
        case .deepAmbient: return "deep-ambient-loop"
        case .sunlightLeaves: return "sunlight-leaves"
        case .silence: return nil
        }
    }

    var bundleFileExtension: String? {
        switch self {
        case .ocean, .deepAmbient: return "m4a"
        case .rain, .stream, .wind, .sunlightLeaves: return "mp3"
        case .silence: return nil
        }
    }

    var systemImage: String {
        switch self {
        case .ocean: return "water.waves"
        case .rain: return "cloud.rain"
        case .stream: return "drop"
        case .wind: return "wind"
        case .deepAmbient: return "waveform"
        case .sunlightLeaves: return "sun.haze"
        case .silence: return "speaker.slash"
        }
    }

    var description: String {
        switch self {
        case .ocean: return "Calm coastal surf"
        case .rain: return "Soft rainfall for deep release"
        case .stream: return "Clear woodland water drift"
        case .wind: return "Gentle high-altitude breeze"
        case .deepAmbient: return "Warm evolving ambient pad"
        case .sunlightLeaves: return "Original ambient track by Chris"
        case .silence: return "Visuals & haptics only"
        }
    }
}
