// PuzzleMessengerTests — feature R03-G04-10, T-R03G0410-032: the shared send and say of the round-three presenters.
import XCTest
import VisualCoreExperience
@testable import VisualCoreExperienceHost

/// The messenger clears, mirrors, refreshes and announces in the order the four presenters did.
@MainActor
final class PuzzleMessengerTests: XCTestCase {
    /// What the callbacks saw, in order.
    private var events: [String] = []

    /// A messenger that logs its callbacks into ``events``.
    private func messenger() -> PuzzleMessenger {
        PuzzleMessenger(mirror: { [unowned self] in self.events.append("mirror:\($0 ?? "nil")") },
                        refresh: { [unowned self] in self.events.append("refresh") },
                        announce: { [unowned self] in self.events.append("announce:\($0)") })
    }

    func testSayKeepsMirrorsRefreshesAndAnnounces() {
        let line = messenger()
        line.say("Locked.")
        XCTAssertEqual(line.message, "Locked.")
        XCTAssertEqual(events, ["mirror:Locked.", "refresh", "announce:Locked."])
    }

    func testAnAcceptedSendClearsAdvancesAndRefreshes() {
        let line = messenger()
        line.say("Old.")
        events = []
        var sent: [String] = []
        var advanced: [String] = []
        let port = ExperienceActionPort(accessibilityPrefix: "x") { control, _ in
            sent.append(control)
            return .accepted
        }
        let result = line.send("play.undo", [], port: port, accepted: { advanced.append($0) }, refusal: { _ in "no" })
        XCTAssertEqual(result, .accepted)
        XCTAssertNil(line.message)
        XCTAssertTrue(line.port === port)
        XCTAssertEqual(sent, ["play.undo"])
        XCTAssertEqual(advanced, ["play.undo"])
        XCTAssertEqual(events, ["mirror:nil", "refresh"])
    }

    func testARefusedSendSaysItsWordsOnlyWhenGiven() {
        let line = messenger()
        let refused = ActionResult.rejected(.rule(code: "locked"))
        let port = ExperienceActionPort(accessibilityPrefix: "x") { _, _ in refused }
        var advanced = 0
        let result = line.send("level.open", [2], port: port, accepted: { _ in advanced += 1 },
                               refusal: { $0 == refused ? "Level 2 is locked." : nil })
        XCTAssertEqual(result, refused)
        XCTAssertEqual(advanced, 0)
        XCTAssertEqual(line.message, "Level 2 is locked.")
        XCTAssertEqual(events, ["mirror:nil", "mirror:Level 2 is locked.", "refresh", "announce:Level 2 is locked.",
                                "refresh"])
        events = []
        line.send("level.open", [2], port: port, accepted: { _ in advanced += 1 }, refusal: { _ in nil })
        XCTAssertNil(line.message, "a refusal without words only clears the message")
        XCTAssertEqual(events, ["mirror:nil", "refresh"])
    }
}
