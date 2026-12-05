// PuzzleHintSearchRequestTests — feature R03-G05-10 T-R03G0510-004 (agent C) (research R2 P7; analysis amendment
// A2). Written before the code it proves: `PuzzleHintSearch.requestNext` sends nothing without a port or while not
// ready, sends `hint.next` once through the given send, searches only after an accepted send that leaves a hint key,
// keeps the text and calls `shown` once, in the order Ripple Clockwork's, Prism Symphony's and Harmonic Archipelago's
// `requestHint` did (ready, send, then the key read again).
import XCTest
import VisualCoreExperience
@testable import VisualCoreExperienceHost

@MainActor
final class PuzzleHintSearchRequestTests: XCTestCase {
    /// What the callbacks saw, in order.
    private var events: [String] = []

    /// A port that answers every action with `answer` and logs the control.
    private func port(_ answer: ActionResult) -> ExperienceActionPort {
        ExperienceActionPort(accessibilityPrefix: "x") { [unowned self] (control: String, _: [Double]) in
            self.events.append("port:\(control)")
            return answer
        }
    }

    /// The key a test hint belongs to.
    private let key: PuzzleHintKey = PuzzleHintKey(fingerprint: "f", level: 1)

    /// Calls `requestNext` with logging callbacks; `next` answers `hasKey`.
    @discardableResult
    private func request(_ search: PuzzleHintSearch<PuzzleHintKey>, port: ExperienceActionPort?, ready: Bool,
                         hasKey: Bool, shown: @escaping @MainActor () -> Void = {}) -> ActionResult? {
        let key: PuzzleHintKey = self.key
        return search.requestNext(port: port, ready: { () -> Bool in
            self.events.append("ready")
            return ready
        }, send: { (port: ExperienceActionPort) -> ActionResult in
            self.events.append("send")
            return port.send("hint.next", [])
        }, next: { () -> (key: PuzzleHintKey, search: @Sendable () -> String)? in
            self.events.append("next")
            return hasKey ? (key: key, search: { () -> String in "Add one." }) : nil
        }, shown: shown)
    }

    func testNoPortSendsNothing() {
        let search = PuzzleHintSearch<PuzzleHintKey>()
        XCTAssertNil(request(search, port: nil, ready: true, hasKey: true))
        XCTAssertEqual(events, [])
        XCTAssertNil(search.key)
    }

    func testNotReadySendsNothing() {
        let search = PuzzleHintSearch<PuzzleHintKey>()
        XCTAssertNil(request(search, port: port(.accepted), ready: false, hasKey: true))
        XCTAssertEqual(events, ["ready"])
        XCTAssertNil(search.key)
    }

    func testARefusedSendSearchesNothing() {
        let search = PuzzleHintSearch<PuzzleHintKey>()
        let refused = ActionResult.rejected(.rule(code: "tt.watching"))
        XCTAssertEqual(request(search, port: port(refused), ready: true, hasKey: true), refused)
        XCTAssertEqual(events, ["ready", "send", "port:hint.next"])
        XCTAssertNil(search.key)
        XCTAssertFalse(search.isSearching)
    }

    func testAnAcceptedSendWithoutAKeySearchesNothing() {
        let search = PuzzleHintSearch<PuzzleHintKey>()
        XCTAssertEqual(request(search, port: port(.accepted), ready: true, hasKey: false), .accepted)
        XCTAssertEqual(events, ["ready", "send", "port:hint.next", "next"])
        XCTAssertNil(search.key)
        XCTAssertFalse(search.isSearching)
    }

    func testAnAcceptedSendSearchesKeepsTheTextAndShowsOnce() async {
        let search = PuzzleHintSearch<PuzzleHintKey>()
        var shown: Int = 0
        let result = request(search, port: port(.accepted), ready: true, hasKey: true, shown: { shown += 1 })
        XCTAssertEqual(result, .accepted)
        XCTAssertEqual(events, ["ready", "send", "port:hint.next", "next"])
        XCTAssertEqual(search.key, key)
        await search.settle()
        XCTAssertEqual(search.text, "Add one.")
        XCTAssertEqual(shown, 1)
        XCTAssertFalse(search.isSearching)
    }
}
