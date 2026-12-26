import XCTest
@testable import Brinth

final class BrinthTests: XCTestCase {
    func testAllRitualsHaveValidPhases() {
        for ritual in BreathRitual.allBuiltIn {
            XCTAssertFalse(ritual.phases.isEmpty)
            XCTAssertGreaterThan(ritual.cycleDuration, 0)
        }
    }

    func testStreakCalculation() async {
        await MainActor.run {
            let store = SanctuaryStore()
            store.entries = []
            XCTAssertEqual(store.currentStreakDays, 0)

            store.addEntry(JournalEntry(
                date: Date(),
                ritualName: "Coherent Flow",
                worldID: "tidepool",
                soundscapeID: "ocean",
                durationSeconds: 180,
                cyclesCompleted: 16
            ))
            XCTAssertEqual(store.currentStreakDays, 1)
        }
    }
}
