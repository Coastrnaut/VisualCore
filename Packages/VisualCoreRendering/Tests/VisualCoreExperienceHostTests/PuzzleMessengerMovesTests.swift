// PuzzleMessengerMovesTests — feature R03-G06-10 T-R03G0610-003 (agent B) (FR-R03G0610-012; research R2 Q4;
// analysis amendment A2). Written before the code it proves: `PuzzleMessenger.sendMoves` sends every move in order
// through the port with the move's control and values, calls the refusal hook only for a refused move (with its
// answer), sends nothing without a port and stops when the port goes away between moves; the calls are in the order
// of the five presenters' move loop in `deliver` (copied below as a reference, game types replaced by test ones).
import Testing
import VisualCoreExperience
@testable import VisualCoreExperienceHost

/// A test move: a control and its values (the test port refuses a control ending in ".no").
private struct TestMove: Equatable {
    let control: String
    let values: [Double]
}

@MainActor @Suite struct PuzzleMessengerMovesTests {
    /// The refusal the test port gives a control ending in ".no".
    static let refusal: ActionResult = .rejected(.rule(code: "tt-g10.no"))

    /// The moves of the tests: accepted, refused, accepted, refused.
    private static let moves: [TestMove] = [
        TestMove(control: "tile.turn", values: [0, 1]), TestMove(control: "tile.no", values: [2]),
        TestMove(control: "play.commit", values: []), TestMove(control: "tile.no", values: [3, -1]),
    ]

    /// A port that logs every control and refuses a control ending in ".no".
    private static func port(_ log: Log) -> ExperienceActionPort {
        ExperienceActionPort(accessibilityPrefix: "x") { (control: String, values: [Double]) -> ActionResult in
            log.events.append("port:\(control) \(values)")
            return control.hasSuffix(".no") ? refusal : .accepted
        }
    }

    /// What the callbacks saw, in order.
    private final class Log {
        var events: [String] = []
    }

    /// The five presenters' move loop (2026-12-06), verbatim apart from the test types: `port` is the presenter's
    /// weak port, `send` its send and `rejection`/`present` its refusal hook.
    private static func reference(_ moves: [TestMove], port: () -> ExperienceActionPort?, log: Log) {
        for move in moves {
            guard let port = port() else { break }
            let sent: (control: String, values: [Double]) = (move.control, move.values)
            log.events.append("control:\(move.control)")
            let result: ActionResult = send(sent.control, sent.values, port: port, log: log)
            if !result.isAccepted {
                log.events.append("refused:\(move.control) \(result.code)")
            }
        }
    }

    /// The presenter's send: logs, then sends through the port.
    private static func send(_ control: String, _ values: [Double], port: ExperienceActionPort,
                             log: Log) -> ActionResult {
        log.events.append("send:\(control)")
        return port.send(control, values)
    }

    /// The shared loop with the same hooks as ``reference(_:port:log:)``.
    private static func shared(_ moves: [TestMove], port: () -> ExperienceActionPort?, log: Log) {
        PuzzleMessenger.sendMoves(
            moves, port: port(),
            control: { (move: TestMove) -> (control: String, values: [Double]) in
                log.events.append("control:\(move.control)")
                return (move.control, move.values)
            },
            send: { (control: String, values: [Double], held: ExperienceActionPort) -> ActionResult in
                send(control, values, port: held, log: log)
            },
            refused: { (result: ActionResult, move: TestMove) in
                log.events.append("refused:\(move.control) \(result.code)")
            })
    }

    @Test func everyMoveIsSentInOrderAndOnlyRefusalsAreHandedBack() {
        let log: Log = Log()
        let held: ExperienceActionPort = Self.port(log)
        Self.shared(Self.moves, port: { held }, log: log)
        #expect(log.events == [
            "control:tile.turn", "send:tile.turn", "port:tile.turn [0.0, 1.0]",
            "control:tile.no", "send:tile.no", "port:tile.no [2.0]", "refused:tile.no action.rule.tt-g10.no",
            "control:play.commit", "send:play.commit", "port:play.commit []",
            "control:tile.no", "send:tile.no", "port:tile.no [3.0, -1.0]", "refused:tile.no action.rule.tt-g10.no",
        ])
        let expected: Log = Log()
        let other: ExperienceActionPort = Self.port(expected)
        Self.reference(Self.moves, port: { other }, log: expected)
        #expect(log.events == expected.events)
    }

    @Test func nothingIsSentWithoutAPort() {
        let log: Log = Log()
        Self.shared(Self.moves, port: { nil }, log: log)
        #expect(log.events.isEmpty)
        Self.shared([], port: { Self.port(log) }, log: log)
        #expect(log.events.isEmpty)
    }

    @Test func thePortIsReadBeforeEveryMoveAndALostPortEndsTheLoop() {
        let log: Log = Log()
        let held: ExperienceActionPort = Self.port(log)
        var reads: Int = 0
        let fading: () -> ExperienceActionPort? = { () -> ExperienceActionPort? in
            reads += 1
            return reads <= 2 ? held : nil
        }
        Self.shared(Self.moves, port: fading, log: log)
        #expect(reads == 3)
        #expect(log.events == [
            "control:tile.turn", "send:tile.turn", "port:tile.turn [0.0, 1.0]",
            "control:tile.no", "send:tile.no", "port:tile.no [2.0]", "refused:tile.no action.rule.tt-g10.no",
        ])
        let expected: Log = Log()
        let other: ExperienceActionPort = Self.port(expected)
        var referenceReads: Int = 0
        Self.reference(Self.moves, port: { () -> ExperienceActionPort? in
            referenceReads += 1
            return referenceReads <= 2 ? other : nil
        }, log: expected)
        #expect(referenceReads == reads)
        #expect(expected.events == log.events)
    }
}
