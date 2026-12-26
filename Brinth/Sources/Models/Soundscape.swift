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
    case birds
    case wind
    case deepAmbient
    case cosmicShores
    case sunlightLeaves
    case silence

    var id: String { rawValue }

    var name: String {
        switch self {
        case .ocean: return "Peaceful Ocean"
        case .rain: return "Gentle Rain"
        case .stream: return "Forest Stream"
        case .birds: return "Morning Birds"
        case .wind: return "Alpine Wind"
        case .deepAmbient: return "Deep Ambient"
        case .cosmicShores: return "Cosmic Shores"
        case .sunlightLeaves: return "Sunlight Leaves"
        case .silence: return "Pure Silence"
        }
    }

    var category: SoundscapeCategory {
        switch self {
        case .ocean, .rain, .stream, .birds, .wind: return .nature
        case .deepAmbient, .cosmicShores, .sunlightLeaves: return .ambient
        case .silence: return .quiet
        }
    }

    var bundleFileName: String? {
        switch self {
        case .ocean: return "peaceful-ocean"
        case .rain: return "gentle-rain-1"
        case .stream: return "gentle-forest-stream"
        case .birds: return "quiet-forest-birds"
        case .wind: return "gentle-wind"
        case .deepAmbient: return "deep-ambient-loop"
        case .cosmicShores: return "cosmic-night-shores-loop"
        case .sunlightLeaves: return "sunlight-leaves"
        case .silence: return nil
        }
    }

    var bundleFileExtension: String? {
        switch self {
        case .ocean, .deepAmbient, .cosmicShores: return "m4a"
        case .rain, .stream, .birds, .wind, .sunlightLeaves: return "mp3"
        case .silence: return nil
        }
    }

    var systemImage: String {
        switch self {
        case .ocean: return "water.waves"
        case .rain: return "cloud.rain"
        case .stream: return "drop"
        case .birds: return "bird"
        case .wind: return "wind"
        case .deepAmbient: return "waveform"
        case .cosmicShores: return "moon.stars"
        case .sunlightLeaves: return "sun.haze"
        case .silence: return "speaker.slash"
        }
    }

    var description: String {
        switch self {
        case .ocean: return "Real coastal surf from Auralite"
        case .rain: return "Soft rainfall for deep release"
        case .stream: return "Clear woodland water drift"
        case .birds: return "Calm morning forest canopy"
        case .wind: return "High-altitude gentle breeze"
        case .deepAmbient: return "Warm evolving ambient pad"
        case .cosmicShores: return "Dreamy nocturnal horizon loop"
        case .sunlightLeaves: return "Original ambient track by Chris"
        case .silence: return "Visual point-cloud & haptics only"
        }
    }
}
