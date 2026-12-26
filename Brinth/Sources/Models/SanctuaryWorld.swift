import SwiftUI

enum SanctuaryWorld: String, CaseIterable, Identifiable, Codable {
    case tidepool
    case cedar
    case glacier
    case aurora
    case lotus
    case amber

    var id: String { rawValue }

    var name: String {
        switch self {
        case .tidepool: return "Tidepool Dawn"
        case .cedar: return "Cedar Dusk"
        case .glacier: return "Glacier Glass"
        case .aurora: return "Aurora Drift"
        case .lotus: return "Lotus Rose"
        case .amber: return "Warm Amber"
        }
    }

    var subtitle: String {
        switch self {
        case .tidepool: return "Sea-glass mist & pearl light"
        case .cedar: return "Mossy twilight & pine hush"
        case .glacier: return "Nordic frost & silver clarity"
        case .aurora: return "Emerald veil & polar indigo"
        case .lotus: return "Twilight rose & champagne dusk"
        case .amber: return "Golden haze & quiet warmth"
        }
    }

    var assetName: String? {
        switch self {
        case .tidepool: return "world_tidepool"
        case .cedar: return "world_cedar"
        case .glacier: return "world_glacier"
        case .aurora: return "world_aurora"
        case .lotus: return "world_lotus"
        case .amber: return "world_amber"
        }
    }

    var accentColor: Color {
        switch self {
        case .tidepool: return Color(red: 0.66, green: 0.92, blue: 0.88)
        case .cedar: return Color(red: 0.88, green: 0.82, blue: 0.58)
        case .glacier: return Color(red: 0.74, green: 0.88, blue: 0.99)
        case .aurora: return Color(red: 0.54, green: 0.94, blue: 0.78)
        case .lotus: return Color(red: 0.96, green: 0.74, blue: 0.82)
        case .amber: return Color(red: 0.98, green: 0.82, blue: 0.56)
        }
    }

    var secondaryGlow: Color {
        switch self {
        case .tidepool: return Color(red: 0.28, green: 0.60, blue: 0.74)
        case .cedar: return Color(red: 0.30, green: 0.54, blue: 0.40)
        case .glacier: return Color(red: 0.32, green: 0.56, blue: 0.82)
        case .aurora: return Color(red: 0.24, green: 0.46, blue: 0.78)
        case .lotus: return Color(red: 0.58, green: 0.34, blue: 0.58)
        case .amber: return Color(red: 0.76, green: 0.44, blue: 0.26)
        }
    }

    var scrimTop: Color {
        switch self {
        case .tidepool: return Color(red: 0.04, green: 0.12, blue: 0.16).opacity(0.42)
        case .cedar: return Color(red: 0.05, green: 0.11, blue: 0.08).opacity(0.46)
        case .glacier: return Color(red: 0.08, green: 0.16, blue: 0.28).opacity(0.30)
        case .aurora: return Color(red: 0.04, green: 0.11, blue: 0.20).opacity(0.32)
        case .lotus: return Color(red: 0.20, green: 0.10, blue: 0.18).opacity(0.32)
        case .amber: return Color(red: 0.24, green: 0.14, blue: 0.08).opacity(0.30)
        }
    }

    var scrimBottom: Color {
        switch self {
        case .tidepool: return Color(red: 0.03, green: 0.09, blue: 0.13).opacity(0.68)
        case .cedar: return Color(red: 0.03, green: 0.07, blue: 0.06).opacity(0.70)
        case .glacier: return Color(red: 0.06, green: 0.11, blue: 0.20).opacity(0.65)
        case .aurora: return Color(red: 0.03, green: 0.07, blue: 0.14).opacity(0.68)
        case .lotus: return Color(red: 0.12, green: 0.06, blue: 0.12).opacity(0.68)
        case .amber: return Color(red: 0.12, green: 0.07, blue: 0.04).opacity(0.66)
        }
    }

    var fallbackGradient: LinearGradient {
        switch self {
        case .tidepool:
            return LinearGradient(
                colors: [Color(red: 0.08, green: 0.20, blue: 0.26), Color(red: 0.03, green: 0.09, blue: 0.14)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        case .cedar:
            return LinearGradient(
                colors: [Color(red: 0.08, green: 0.18, blue: 0.13), Color(red: 0.03, green: 0.08, blue: 0.06)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        case .glacier:
            return LinearGradient(
                colors: [Color(red: 0.12, green: 0.24, blue: 0.38), Color(red: 0.07, green: 0.13, blue: 0.24), Color(red: 0.04, green: 0.07, blue: 0.14)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        case .aurora:
            return LinearGradient(
                colors: [Color(red: 0.06, green: 0.16, blue: 0.26), Color(red: 0.06, green: 0.24, blue: 0.24), Color(red: 0.04, green: 0.07, blue: 0.16)],
                startPoint: .topTrailing, endPoint: .bottomLeading
            )
        case .lotus:
            return LinearGradient(
                colors: [Color(red: 0.32, green: 0.16, blue: 0.28), Color(red: 0.18, green: 0.10, blue: 0.22), Color(red: 0.08, green: 0.05, blue: 0.12)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        case .amber:
            return LinearGradient(
                colors: [Color(red: 0.36, green: 0.22, blue: 0.14), Color(red: 0.20, green: 0.11, blue: 0.08), Color(red: 0.09, green: 0.05, blue: 0.04)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        }
    }

    var defaultSoundscape: Soundscape {
        switch self {
        case .tidepool: return .ocean
        case .cedar: return .birds
        case .glacier: return .wind
        case .aurora: return .cosmicShores
        case .lotus: return .sunlightLeaves
        case .amber: return .deepAmbient
        }
    }
}
