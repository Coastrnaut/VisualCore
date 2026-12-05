// CoreDriverWitnessTests — feature R03-G05-09 (agent H) (research D9 M3): the shared witness run through the core on
// the test-only tally puzzle (`TallyPuzzle.swift`).
// - Every tally level solved in catalog order with one add of its target: 3 of 3, no problem, the probe line
//   "PROBE core-witness solved=3/3" (the games' line shape).
// - A refused move is named with its control and code, the rest of that witness is skipped, the outcome check and
//   the game's check still run, and the level does not count.
// - A refused `level.open` throws the driver's refusal text.
// - `solvedOutcome: nil` skips the outcome check.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreTestSupport

@Suite struct CoreDriverWitnessTests {
    /// One add of the level's target.
    static func oneAdd(_ level: TallyLevel) -> [WitnessMove] {
        [WitnessMove(control: "tally.add", values: [Double(level.target)])]
    }

    /// The catalog number of `level` (its index + 1).
    static func number(_ level: TallyLevel) -> Int {
        var index: Int = 0
        for (position, candidate) in TallyCatalog.standard.levels.enumerated() where candidate.id == level.id {
            index = position
        }
        return index + 1
    }

    @Test func everyWitnessSolvesInCatalogOrder() async throws {
        var driver: CoreDriver<TallyCore> = CoreDriver<TallyCore>(core: try await TallyCore.prepare(seed: 0))
        var checked: [String] = []
        let report: WitnessRunReport = try driver.witnessRun(
            TallyCatalog.standard.levels, id: { (level: TallyLevel) -> String in level.id }, number: Self.number,
            moves: Self.oneAdd,
            check: { (level: TallyLevel, core: TallyCore) -> [String] in
                checked.append(level.id)
                var problems: [String] = []
                if core.playState.moves != 1 { problems.append("\(level.id): \(core.playState.moves) moves") }
                if core.playState.value != level.target { problems.append("\(level.id) ended off its target") }
                return problems
            })
        #expect(report.problems.isEmpty, "\(report.problems)")
        #expect(report.solved == 3 && report.count == 3)
        #expect(report.probe == "PROBE core-witness solved=3/3")
        #expect(checked == ["tl-001", "tl-002", "tl-003"])
        #expect(driver.core.progress.solved == ["tl-001", "tl-002", "tl-003"])
    }

    @Test func aRefusedMoveIsNamedAndTheLevelDoesNotCount() async throws {
        var driver: CoreDriver<TallyCore> = CoreDriver<TallyCore>(core: try await TallyCore.prepare(seed: 0))
        var sent: Int = 0
        let first: [TallyLevel] = [TallyCatalog.standard.levels[0]]
        let report: WitnessRunReport = try driver.witnessRun(
            first, id: { (level: TallyLevel) -> String in level.id }, number: Self.number,
            moves: { (_: TallyLevel) -> [WitnessMove] in
                [WitnessMove(control: "tally.add", values: [12]), WitnessMove(control: "tally.add", values: [3])]
            },
            check: { (_: TallyLevel, core: TallyCore) -> [String] in
                sent = core.playState.moves
                return []
            })
        #expect(report.solved == 0 && report.count == 1)
        #expect(report.probe == "PROBE core-witness solved=0/1")
        #expect(report.problems == ["tl-001: a witness move was refused (tally.add action.out-of-range)",
                                    "tl-001: outcome nil"], "\(report.problems)")
        #expect(sent == 0, "the move after the refusal was skipped")
    }

    @Test func aRefusedOpenThrowsTheDriversText() async throws {
        var driver: CoreDriver<TallyCore> = CoreDriver<TallyCore>(core: try await TallyCore.prepare(seed: 0))
        let second: [TallyLevel] = [TallyCatalog.standard.levels[1]]
        var thrown: CoreDriverError? = nil
        do {
            _ = try driver.witnessRun(second, id: { (level: TallyLevel) -> String in level.id },
                                      number: Self.number, moves: Self.oneAdd,
                                      check: { (_: TallyLevel, _: TallyCore) -> [String] in [] })
        } catch {
            thrown = error
        }
        #expect(thrown == .refused("level.open [2.0]: action.rule.tt-h09.locked"))
    }

    @Test func aNilOutcomeSkipsTheOutcomeCheck() async throws {
        var driver: CoreDriver<TallyCore> = CoreDriver<TallyCore>(core: try await TallyCore.prepare(seed: 0))
        let first: [TallyLevel] = [TallyCatalog.standard.levels[0]]
        let report: WitnessRunReport = try driver.witnessRun(
            first, id: { (level: TallyLevel) -> String in level.id }, number: Self.number,
            moves: { (_: TallyLevel) -> [WitnessMove] in [WitnessMove(control: "tally.add", values: [1])] },
            solvedOutcome: nil,
            check: { (_: TallyLevel, _: TallyCore) -> [String] in [] })
        #expect(report.problems.isEmpty && report.solved == 1, "\(report.problems)")
    }
}
