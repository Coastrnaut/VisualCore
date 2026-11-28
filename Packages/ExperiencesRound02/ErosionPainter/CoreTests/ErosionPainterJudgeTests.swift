// ErosionPainterJudgeTests — feature 522 (R02-G23-02) T-R02G2302-003 (FR-R02G2302-002; clarification Q3). The
// solver's lean judge equals feature 521's report: on the feature-521 fixtures and on generated candidate levels of
// every band, for the start, the winning arrangement and seeded random arrangements reached through the puzzle moves,
// the outcome's final heights, final drains and failure equal the report's, and the solver's loss of the outcome equals
// its loss of the report. Explicit types, plain loops; seed 2,522; short.
import Foundation
import Testing
import VisualCoreSimulation
@testable import ErosionPainterCore

@Suite struct ErosionPainterJudgeTests {
    /// The arrangements to compare on `level`: the start, `extra` and seeded random walks through the puzzle moves.
    static func arrangements(_ level: ErosionPainterLevel, extra: [ErosionPainterArrangement],
                             random: inout SeededRandom) -> [ErosionPainterArrangement] {
        var result: [ErosionPainterArrangement] = [level.start] + extra
        let puzzle: ErosionPainterPuzzle = ErosionPainterPuzzle(level: level)
        for _ in 0..<6 {
            var state: ErosionPainterPuzzle.Position = puzzle.initialState
            let steps: Int = random.int(1...6)
            for _ in 0..<steps {
                let moves: [ErosionPainterAction] = puzzle.moves(in: state)
                if moves.isEmpty { break }
                guard let next = puzzle.apply(moves[random.int(0...(moves.count - 1))], to: state) else { break }
                state = next
            }
            result.append(state.arrangement)
        }
        return result
    }

    /// Whether the outcome of `arrangement` equals its report on `level`.
    static func check(_ level: ErosionPainterLevel, _ arrangement: ErosionPainterArrangement) {
        let report: ErosionPainterReport = ErosionPainterErosion.report(level, arrangement: arrangement)
        let outcome: ErosionPainterOutcome = ErosionPainterJudge.outcome(level, arrangement: arrangement)
        var heights: [Int] = []
        var drains: [ErosionPainterDrain] = []
        for row in 0..<level.height {
            heights.append(contentsOf: report.finalHeights[row])
            drains.append(contentsOf: report.finalDrains[row])
        }
        #expect(outcome.heights == heights, "\(level.id) \(arrangement)")
        var decoded: [ErosionPainterDrain] = []
        for code in outcome.drains { decoded.append(ErosionPainterOutcome.drain(code)) }
        #expect(decoded == drains, "\(level.id) \(arrangement)")
        #expect(outcome.failure == report.failure, "\(level.id) \(arrangement)")
        #expect(outcome.wins == report.wins)
        #expect(ErosionPainterSolver.loss(level, outcome) == ErosionPainterSolver.loss(level, report))
        #expect((ErosionPainterSolver.loss(level, report) == 0) == report.wins, "\(level.id) \(arrangement)")
    }

    @Test func theLeanJudgeEqualsTheReportOnTheFixtures() {
        var random: SeededRandom = SeededRandom(seed: 2_522)
        let fixtures: [ErosionPainterFixture] = ErosionPainterFixture.all(count: 12)
        #expect(fixtures.count >= 8)
        for fixture in fixtures {
            let list: [ErosionPainterArrangement] = Self.arrangements(fixture.level, extra: [fixture.winning],
                                                                      random: &random)
            for arrangement in list { Self.check(fixture.level, arrangement) }
        }
    }

    @Test func theLeanJudgeEqualsTheReportOnGeneratedLevels() {
        var random: SeededRandom = SeededRandom(seed: 2_522)
        var compared: Int = 0
        for band in 1...5 {
            let entry: ErosionPainterManifestEntry = ErosionPainterManifest.entries[(band - 1) * 20]
            var levels: Int = 0
            var index: Int = 0
            while levels < 2 && index < 400 {
                // Any candidate the level rules accept, certified or not, is a fair test board.
                if case .success(let generated) = ErosionPainterGenerator.attempt(entry, index: index,
                                                                                  previous: nil) {
                    let level: ErosionPainterLevel = generated.level
                    var winning: ErosionPainterArrangement = level.start
                    for action in generated.solution.actions.dropLast() {
                        if let next = try? ErosionPainterPlay.changed(level, winning, by: action) { winning = next }
                    }
                    for arrangement in Self.arrangements(level, extra: [winning], random: &random) {
                        Self.check(level, arrangement)
                        compared += 1
                    }
                    levels += 1
                }
                index += 1
            }
        }
        #expect(compared >= 40)
    }
}

extension ErosionPainterJudgeTests {
    /// Whether the tracked values of `arrangement` equal what the report's epochs show on `level`.
    static func checkTrack(_ level: ErosionPainterLevel, _ arrangement: ErosionPainterArrangement) throws {
        let report: ErosionPainterReport = ErosionPainterErosion.report(level, arrangement: arrangement)
        let outcome: ErosionPainterOutcome = ErosionPainterJudge.outcome(level, arrangement: arrangement,
                                                                         tracking: true)
        let track: ErosionPainterTrack = try #require(outcome.track)
        let last: ErosionPainterEpoch = try #require(report.epochs.last)
        #expect(outcome.failure == report.failure)
        for row in 0..<level.height {
            for column in 0..<level.width {
                let i: Int = row * level.width + column
                #expect(track.lastFlow[i] == last.flow[row][column])
                var states: [Int] = []
                for epoch in report.epochs { states.append(epoch.heights[row][column]) }
                // A flooding epoch applies nothing, so the final heights are the next state only after a full epoch.
                if case .flood = report.failure {} else { states.append(report.finalHeights[row][column]) }
                var fell: Bool = false
                var lowest: Int = states[0]
                for k in 1..<states.count {
                    if states[k] < states[k - 1] { fell = true }
                    lowest = min(lowest, states[k])
                }
                #expect(track.fell[i] == fell, "\(level.id) (\(column), \(row))")
                #expect(track.lowest[i] == lowest, "\(level.id) (\(column), \(row))")
                var wet: Bool = false
                for epoch in report.epochs where epoch.drains[row][column] == .pit && epoch.flow[row][column] > 0 {
                    wet = true
                }
                #expect(track.wetPit[i] == wet, "\(level.id) (\(column), \(row))")
            }
        }
    }

    @Test func theTrackedRunEqualsTheReportsEpochs() throws {
        var random: SeededRandom = SeededRandom(seed: 2_523)
        let fixtures: [ErosionPainterFixture] = ErosionPainterFixture.all(count: 12)
        for fixture in fixtures {
            let list: [ErosionPainterArrangement] = Self.arrangements(fixture.level, extra: [fixture.winning],
                                                                      random: &random)
            for arrangement in list { try Self.checkTrack(fixture.level, arrangement) }
        }
    }
}
