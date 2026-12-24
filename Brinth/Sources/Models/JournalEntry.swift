import Foundation

enum MoodTag: String, CaseIterable, Identifiable, Codable {
    case grounded
    case clear
    case rested
    case lighter
    case energized

    var id: String { rawValue }

    var label: String {
        switch self {
        case .grounded: return "Grounded"
        case .clear: return "Clear"
        case .rested: return "Rested"
        case .lighter: return "Lighter"
        case .energized: return "Energized"
        }
    }

    var symbol: String {
        switch self {
        case .grounded: return "leaf"
        case .clear: return "sun.max"
        case .rested: return "moon.stars"
        case .lighter: return "wind"
        case .energized: return "sparkles"
        }
    }
}

struct JournalEntry: Identifiable, Codable, Equatable {
    let id: UUID
    let date: Date
    let ritualName: String
    let worldID: String
    let soundscapeID: String
    let durationSeconds: Int
    let cyclesCompleted: Int
    var mood: MoodTag?
    var note: String

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        ritualName: String,
        worldID: String,
        soundscapeID: String,
        durationSeconds: Int,
        cyclesCompleted: Int,
        mood: MoodTag? = nil,
        note: String = ""
    ) {
        self.id = id
        self.date = date
        self.ritualName = ritualName
        self.worldID = worldID
        self.soundscapeID = soundscapeID
        self.durationSeconds = durationSeconds
        self.cyclesCompleted = cyclesCompleted
        self.mood = mood
        self.note = note
    }

    var formattedDuration: String {
        let mins = durationSeconds / 60
        let secs = durationSeconds % 60
        if mins == 0 { return "\(secs)s" }
        if secs == 0 { return "\(mins) min" }
        return "\(mins)m \(secs)s"
    }
}
