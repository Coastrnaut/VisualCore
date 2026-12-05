// CoreDriverWitness.swift — feature R03-G05-09 (agent H) (research D9 M3): the witness run through the experience
// core, lifted from Harmonic Archipelago's, Prism Symphony's and Ripple Clockwork's golden tests so Color Alchemy
// Spires does not write a fourth copy. One run in catalog order, as a player would send it: `level.open n`, the
// game's controls for each stored move (the only part that differs per game, passed as a closure), then
// `play.commit`; the outcome must be `level-solved` and the game's own checks (moves spent, the stored target) must
// pass. A level opens only after the one before it is solved, so bands cannot start cold. The caller prints
// `probe` ("PROBE core-witness solved=<n>/<count>", byte-equal to the copies' line for 100 levels) and records each
// problem. Test-only (rule R5). No Testing import; no clock, no random source, no file access.
import Foundation
import VisualCoreExperience

/// One control a witness sends for one stored move: the control id and its values.
public struct WitnessMove: Sendable, Equatable {
    /// The control id, for example "island.tunePhase".
    public let control: String
    /// The control's values.
    public let values: [Double]

    /// A move sending `control` with `values`. Cost: O(1).
    public init(control: String, values: [Double] = []) {
        self.control = control
        self.values = values
    }
}

/// What a witness run found: the levels solved with every check passing, the levels run and the problems in order.
public struct WitnessRunReport: Sendable, Equatable {
    /// The levels whose witness was accepted, solved and passed every check.
    public let solved: Int
    /// The levels run.
    public let count: Int
    /// The problems, "<id>: …" each, in catalog order.
    public let problems: [String]

    /// A report of `solved` of `count` levels with `problems`. Cost: O(1).
    public init(solved: Int, count: Int, problems: [String]) {
        self.solved = solved
        self.count = count
        self.problems = problems
    }

    /// The line the games print: "PROBE core-witness solved=<solved>/<count>". Cost: O(1).
    public var probe: String { "PROBE core-witness solved=\(solved)/\(count)" }
}

extension CoreDriver {
    /// Runs every witness of `entries` through the driven core, in order (see the file header). Per entry: `must`
    /// "level.open" with `number(entry)` (a refusal throws, as the copies' `try driver.must` does); each move of
    /// `moves(entry)` is sent with `act` until one is refused ("<id>: a witness move was refused (<control>
    /// <code>)", the rest of that witness is skipped); `must` `commit`; "<id>: outcome <code or nil>" when the
    /// outcome is not `solvedOutcome` (nil skips this check); then `check(entry, core)`'s problems. A level counts as
    /// solved when it gave no problem. Cost: one `apply` per move plus two per level, and the checks.
    /// - Throws: `CoreDriverError.refused` when a `level.open` or the commit is refused.
    public mutating func witnessRun<Entry>(
        _ entries: [Entry], id: (Entry) -> String, number: (Entry) -> Int, moves: (Entry) -> [WitnessMove],
        commit: String = "play.commit", solvedOutcome: String? = PuzzleCoreParts.solvedCode,
        check: (Entry, Core) -> [String]
    ) throws(CoreDriverError) -> WitnessRunReport {
        var problems: [String] = []
        var solved: Int = 0
        for entry in entries {
            let name: String = id(entry)
            var found: [String] = []
            try must("level.open", [Double(number(entry))])
            for move in moves(entry) {
                let result: ActionResult = act(move.control, move.values)
                if result != .accepted {
                    found.append("\(name): a witness move was refused (\(move.control) \(result.code))")
                    break
                }
            }
            try must(commit)
            if let solvedOutcome, core.outcome?.code != solvedOutcome {
                found.append("\(name): outcome \(core.outcome?.code ?? "nil")")
            }
            found.append(contentsOf: check(entry, core))
            if found.isEmpty { solved += 1 }
            problems.append(contentsOf: found)
        }
        return WitnessRunReport(solved: solved, count: entries.count, problems: problems)
    }
}
