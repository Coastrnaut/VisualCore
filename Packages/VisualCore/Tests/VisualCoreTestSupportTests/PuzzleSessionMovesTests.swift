// PuzzleSessionMovesTests — feature R03-G09-09 T-R03G0909-004 (agent H) (research D11, lift R1):
// `PuzzleSessionTestHosting.moves(fromOutput:)` on two minimal hosts over literal outputs [[1, 2], [], [3], [4, 5]]:
// the moves from index 0, 2, 4 (the end), 9 (past the end) and -1 (counts from 0), in order; a host whose
// `moves(of:)` doubles each element proves the host's own `moves(of:)` is called, not the raw output. Every other
// requirement is trivial and never called. Explicit types, plain loops; no clock, no random source, no file access.
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreTestSupport

/// A minimal host: its outputs are lists of moves and `moves(of:)` returns the output (or each element doubled).
@MainActor final class MovesTestHost: PuzzleSessionTestHosting {
    var lastCode: String = "accepted"
    var refusalText: String? = nil
    var drainedOutputs: Int = 0
    let recordedOutputs: [[Int]]
    /// Whether `moves(of:)` doubles each element.
    let doubling: Bool

    /// A host over `outputs`; `doubling` makes `moves(of:)` double each element.
    init(outputs: [[Int]], doubling: Bool) {
        self.recordedOutputs = outputs
        self.doubling = doubling
    }

    static func experienceAction(_ move: Int) -> ExperienceAction {
        ExperienceAction(control: "test.move", values: [Double(move)], step: 0)
    }

    func moves(of output: [Int]) -> [Int] {
        guard doubling else { return output }
        var doubled: [Int] = []
        for value in output { doubled.append(value * 2) }
        return doubled
    }

    func presentFeedback(of output: [Int]) {}
    func applyToCore(_ action: ExperienceAction) -> ActionResult { .accepted }
    func advanceTick(after move: Int) {}
    func advanceTutorial(after move: Int) {}
    func reportRefusal(of move: Int) {}
    func sendControl(_ control: String, _ values: [Double]) -> ActionResult { .accepted }
    func sync() throws {}
    func coreDigest() throws -> String { "" }
    func frameDigest(_ label: String) throws -> String { "" }
    func accessibilityValue() -> String { "" }
    func logProbe(_ line: String) {}
}

/// The literal outputs of every test.
private let outputs: [[Int]] = [[1, 2], [], [3], [4, 5]]

@MainActor
@Suite("PuzzleSessionTestHosting.moves(fromOutput:)")
struct PuzzleSessionMovesTests {
    @Test("the moves from each start, in order; past the end empty; a negative start counts from 0")
    func movesFromEachStart() {
        let host: MovesTestHost = MovesTestHost(outputs: outputs, doubling: false)
        let starts: [Int] = [0, 1, 2, 3, 4, 9, -1]
        let expected: [[Int]] = [[1, 2, 3, 4, 5], [3, 4, 5], [3, 4, 5], [4, 5], [], [], [1, 2, 3, 4, 5]]
        for index in 0..<starts.count {
            #expect(host.moves(fromOutput: starts[index]) == expected[index], "start \(starts[index])")
        }
    }

    @Test("the host's own moves(of:) is called for each output")
    func callsTheHostsMoves() {
        let host: MovesTestHost = MovesTestHost(outputs: outputs, doubling: true)
        #expect(host.moves(fromOutput: 0) == [2, 4, 6, 8, 10])
        #expect(host.moves(fromOutput: 2) == [6, 8, 10])
        #expect(host.moves(fromOutput: 4) == [])
    }

    @Test("no state changes and no outputs give no moves")
    func noStateChange() {
        let host: MovesTestHost = MovesTestHost(outputs: outputs, doubling: false)
        _ = host.moves(fromOutput: 1)
        #expect(host.drainedOutputs == 0)
        #expect(host.lastCode == "accepted")
        let empty: MovesTestHost = MovesTestHost(outputs: [], doubling: false)
        #expect(empty.moves(fromOutput: 0) == [])
        #expect(empty.moves(fromOutput: -3) == [])
    }
}
