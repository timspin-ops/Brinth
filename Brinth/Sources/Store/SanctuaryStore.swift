import Combine
import Foundation
import SwiftUI

@MainActor
final class SanctuaryStore: ObservableObject {
    @Published var selectedWorld: SanctuaryWorld {
        didSet { persistPreferences() }
    }
    @Published var selectedRitualID: String {
        didSet { persistPreferences() }
    }
    @Published var selectedSoundscape: Soundscape {
        didSet { persistPreferences() }
    }
    @Published var sessionMinutes: Int {
        didSet { persistPreferences() }
    }
    @Published var hapticsEnabled: Bool {
        didSet { persistPreferences() }
    }
    @Published var volumeSwellEnabled: Bool {
        didSet { persistPreferences() }
    }
    @Published var customRituals: [BreathRitual] = [] {
        didSet { persistCustomRituals() }
    }
    @Published var entries: [JournalEntry] = [] {
        didSet { persistEntries() }
    }

    private let entriesKey = "brinth.journal.entries.v1"
    private let customRitualsKey = "brinth.custom.rituals.v1"
    private let worldKey = "brinth.pref.world"
    private let ritualKey = "brinth.pref.ritual"
    private let soundKey = "brinth.pref.soundscape"
    private let minsKey = "brinth.pref.minutes"
    private let hapticsKey = "brinth.pref.haptics"
    private let swellKey = "brinth.pref.volumeSwell"

    var allRituals: [BreathRitual] {
        BreathRitual.allBuiltIn + customRituals
    }

    func rituals(in category: RitualCategory) -> [BreathRitual] {
        allRituals.filter { $0.category == category }
    }

    var selectedRitual: BreathRitual {
        BreathRitual.find(id: selectedRitualID, customRituals: customRituals)
    }

    init() {
        let defaults = UserDefaults.standard
        if let rawW = defaults.string(forKey: worldKey), let w = SanctuaryWorld(rawValue: rawW) {
            selectedWorld = w
        } else {
            selectedWorld = .tidepool
        }

        selectedRitualID = defaults.string(forKey: ritualKey) ?? BreathRitual.coherent.id

        if let rawS = defaults.string(forKey: soundKey), let s = Soundscape(rawValue: rawS) {
            selectedSoundscape = s
        } else {
            selectedSoundscape = .ocean
        }

        let savedMins = defaults.integer(forKey: minsKey)
        sessionMinutes = savedMins > 0 ? savedMins : 3

        hapticsEnabled = defaults.object(forKey: hapticsKey) != nil ? defaults.bool(forKey: hapticsKey) : true
        volumeSwellEnabled = defaults.object(forKey: swellKey) != nil ? defaults.bool(forKey: swellKey) : true

        loadCustomRituals()
        loadEntries()
    }

    func addCustomRitual(_ ritual: BreathRitual) {
        customRituals.append(ritual)
        selectedRitualID = ritual.id
    }

    func deleteCustomRitual(id: String) {
        customRituals.removeAll { $0.id == id }
        if selectedRitualID == id {
            selectedRitualID = BreathRitual.coherent.id
        }
    }

    func addEntry(_ entry: JournalEntry) {
        entries.insert(entry, at: 0)
    }

    func deleteEntry(id: UUID) {
        entries.removeAll { $0.id == id }
    }

    var totalMinutes: Int {
        Int(round(Double(entries.reduce(0) { $0 + $1.durationSeconds }) / 60.0))
    }

    var totalSessions: Int {
        entries.count
    }

    var currentStreakDays: Int {
        let calendar = Calendar.current
        let uniqueDays = Set(entries.map { calendar.startOfDay(for: $0.date) })
        guard !uniqueDays.isEmpty else { return 0 }

        var streak = 0
        var day = calendar.startOfDay(for: Date())

        if !uniqueDays.contains(day) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: day),
                  uniqueDays.contains(yesterday) else {
                return 0
            }
            day = yesterday
        }

        while uniqueDays.contains(day) {
            streak += 1
            guard let prev = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = prev
        }
        return streak
    }

    struct DayBucket: Identifiable {
        let id = UUID()
        let label: String
        let minutes: Double
        let isToday: Bool
    }

    var last7Days: [DayBucket] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let formatter = DateFormatter()
        formatter.dateFormat = "E"

        return (0..<7).reversed().compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let secs = entries
                .filter { calendar.isDate($0.date, inSameDayAs: day) }
                .reduce(0) { $0 + $1.durationSeconds }
            return DayBucket(
                label: String(formatter.string(from: day).prefix(1)),
                minutes: Double(secs) / 60.0,
                isToday: offset == 0
            )
        }
    }

    private func persistPreferences() {
        let defaults = UserDefaults.standard
        defaults.set(selectedWorld.rawValue, forKey: worldKey)
        defaults.set(selectedRitualID, forKey: ritualKey)
        defaults.set(selectedSoundscape.rawValue, forKey: soundKey)
        defaults.set(sessionMinutes, forKey: minsKey)
        defaults.set(hapticsEnabled, forKey: hapticsKey)
        defaults.set(volumeSwellEnabled, forKey: swellKey)
    }

    private func persistEntries() {
        if let data = try? JSONEncoder().encode(entries) {
            UserDefaults.standard.set(data, forKey: entriesKey)
        }
    }

    private func loadEntries() {
        guard let data = UserDefaults.standard.data(forKey: entriesKey),
              let decoded = try? JSONDecoder().decode([JournalEntry].self, from: data) else {
            entries = []
            return
        }
        entries = decoded
    }

    private func persistCustomRituals() {
        if let data = try? JSONEncoder().encode(customRituals) {
            UserDefaults.standard.set(data, forKey: customRitualsKey)
        }
    }

    private func loadCustomRituals() {
        guard let data = UserDefaults.standard.data(forKey: customRitualsKey),
              let decoded = try? JSONDecoder().decode([BreathRitual].self, from: data) else {
            customRituals = []
            return
        }
        customRituals = decoded
    }
}
