import SwiftUI

enum SanctuaryWorld: String, CaseIterable, Identifiable, Codable {
    case tidepool
    case cedar
    case saltflat
    case alcove

    var id: String { rawValue }

    var name: String {
        switch self {
        case .tidepool: return "Tidepool Dawn"
        case .cedar: return "Cedar Dusk"
        case .saltflat: return "Salt Flat Moon"
        case .alcove: return "Sunlit Alcove"
        }
    }

    var subtitle: String {
        switch self {
        case .tidepool: return "Sea-glass mist & pearl light"
        case .cedar: return "Mossy twilight & pine hush"
        case .saltflat: return "Mirror indigo & pale silver"
        case .alcove: return "Warm linen & amber dusk"
        }
    }

    var assetName: String {
        switch self {
        case .tidepool: return "world_tidepool"
        case .cedar: return "world_cedar"
        case .saltflat: return "world_saltflat"
        case .alcove: return "world_alcove"
        }
    }

    var accentColor: Color {
        switch self {
        case .tidepool: return Color(red: 0.65, green: 0.89, blue: 0.85)
        case .cedar: return Color(red: 0.86, green: 0.78, blue: 0.56)
        case .saltflat: return Color(red: 0.78, green: 0.84, blue: 0.98)
        case .alcove: return Color(red: 0.95, green: 0.78, blue: 0.62)
        }
    }

    var secondaryGlow: Color {
        switch self {
        case .tidepool: return Color(red: 0.35, green: 0.64, blue: 0.76)
        case .cedar: return Color(red: 0.38, green: 0.58, blue: 0.44)
        case .saltflat: return Color(red: 0.48, green: 0.52, blue: 0.84)
        case .alcove: return Color(red: 0.76, green: 0.48, blue: 0.36)
        }
    }

    var scrimTop: Color {
        switch self {
        case .tidepool: return Color(red: 0.04, green: 0.10, blue: 0.13).opacity(0.45)
        case .cedar: return Color(red: 0.05, green: 0.09, blue: 0.07).opacity(0.50)
        case .saltflat: return Color(red: 0.04, green: 0.05, blue: 0.11).opacity(0.48)
        case .alcove: return Color(red: 0.12, green: 0.07, blue: 0.05).opacity(0.44)
        }
    }

    var scrimBottom: Color {
        switch self {
        case .tidepool: return Color(red: 0.03, green: 0.08, blue: 0.11).opacity(0.72)
        case .cedar: return Color(red: 0.03, green: 0.06, blue: 0.05).opacity(0.74)
        case .saltflat: return Color(red: 0.03, green: 0.04, blue: 0.09).opacity(0.74)
        case .alcove: return Color(red: 0.10, green: 0.06, blue: 0.04).opacity(0.72)
        }
    }

    var fallbackGradient: LinearGradient {
        switch self {
        case .tidepool:
            return LinearGradient(
                colors: [Color(red: 0.06, green: 0.16, blue: 0.21), Color(red: 0.03, green: 0.08, blue: 0.12)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        case .cedar:
            return LinearGradient(
                colors: [Color(red: 0.07, green: 0.14, blue: 0.10), Color(red: 0.04, green: 0.07, blue: 0.05)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        case .saltflat:
            return LinearGradient(
                colors: [Color(red: 0.07, green: 0.08, blue: 0.18), Color(red: 0.02, green: 0.03, blue: 0.08)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        case .alcove:
            return LinearGradient(
                colors: [Color(red: 0.22, green: 0.13, blue: 0.09), Color(red: 0.08, green: 0.05, blue: 0.03)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        }
    }

    var defaultSoundscape: Soundscape {
        switch self {
        case .tidepool: return .ocean
        case .cedar: return .rain
        case .saltflat: return .drone
        case .alcove: return .drone
        }
    }
}
