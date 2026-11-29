// CrystalQuarryInvariantTests — feature 531 (R02-G24-01) T-R02G2401-006 (FR-R02G2401-012; the source's invariants
// R2-G24-INV-01 … 05 and INV-07 … 10 on Crystal Quarry), modelled on ErosionPainterInvariantTests (feature 521).
// Each named test gives a direct boundary example and a seeded check of neighbouring inputs (seed 2,536: fixtures drawn
// from it, random plans and traces, pauses inserted at random points, an action budget one either side, an energy one
// unit either side of a plan's cost, a lift added to or removed from a known plan, a level seed one step on, a record
// removed from a trace, a byte of a stored level changed or the form truncated).
// How each invariant maps onto this kernel (INV-06 content and INV-12 novelty belong to R02-G24-02; INV-11 is
// superseded by the free tier):
// - INV-01 Time: there is no clock; the report of a plan is the same however often or late it is computed; pauses
//   between actions change no fingerprint and no report; the kernel sources hold no clock or random source.
// - INV-02 Input budget: the split or lift that spends the last action is accepted, the next refused `budget`, the
//   commit still accepted; select, rotate, unsplit and unlift spend and refund nothing; stage before stale before
//   action before budget; refusals change nothing.
// - INV-03 Goal: a commit wins exactly when no split costs more than the energy left, no critical seam is crossed, no
//   lifted piece carries a critical gem, every remaining piece is supported and every target is exposed; a level whose
//   start would win is refused.
// - INV-04 Repeatability: replaying the records reproduces every fingerprint and the outcome; a trace with a record
//   removed, or replayed on a level with another seed, is refused `malformed`.
// - INV-05 Undo: undo restores the exact previous fingerprint, from failed too; redo the later one; a won level is
//   final; nothing is undone while paused or when there is nothing to undo; a new action clears redo.
// - INV-07 Failure honesty: every failure has a code, names its step, place and value and has words; each failure is
//   the first one by the judge's order; a failed commit is undoable; the play never changes the plan on its own and
//   its report holds only the player's own plan (no hidden solution).
// - INV-08 Stability: every count and coordinate of the report is bounded (chunks, pieces, steps, lifts, support,
//   exposure, actions); the energy chain is exact and the energy left is negative exactly on an `energy` failure.
// - INV-09 Save: stored levels round-trip byte for byte; every truncation and every sampled one-byte edit is refused;
//   a stored record trace replays to the same play.
// - INV-10 Renderer purity: the report is a value computed from the plan and the level's rules only; reading words or
//   descriptions changes nothing; the id, seed, difficulty, budget, tutorial and the selected plane never change it.
// Test data uses explicit types and plain loops (CI type-check rule); no clock; each test well under 10 s.
import Foundation
import XCTest
import VisualCoreSimulation
@testable import CrystalQuarryCore

/// The invariant tests of Crystal Quarry's rule kernel (FR-R02G2401-012).
final class CrystalQuarryInvariantTests: XCTestCase {
    /// A cell.
    typealias Cell = CrystalQuarryCell
    /// A level.
    typealias Level = CrystalQuarryLevel
    /// A play.
    typealias Play = CrystalQuarryPlay
    /// A plan.
    typealias Plan = CrystalQuarryPlan
    /// A planned split.
    typealias Split = CrystalQuarrySplit
    /// A cleavage plane.
    typealias Plane = CrystalQuarryPlane
    /// A gem node.
    typealias Node = CrystalQuarryNode
    /// A seam.
    typealias Seam = CrystalQuarrySeam
    /// A commit report.
    typealias Report = CrystalQuarryReport
    /// A report step.
    typealias Step = CrystalQuarryStep
    /// A failure.
    typealias Failure = CrystalQuarryFailure
    /// A refusal.
    typealias Refusal = CrystalQuarryError
    /// An action.
    typealias Action = CrystalQuarryAction
    /// A record.
    typealias Record = CrystalQuarryRecord
    /// The rock.
    typealias Rock = CrystalQuarryRock
    /// A fixture.
    typealias Fixture = CrystalQuarryFixture

    /// The invariant (neighbouring-input) seed.
    static let seed: UInt64 = 2_536

    /// A fingerprint that is never the current one.
    static let staleFingerprint: String = String(repeating: "0", count: 64)

    /// The fixtures of the invariant seed (computed once).
    static let fixtures: [Fixture] = Fixture.all(count: 12, seed: seed)

    /// Horizontal plane 1.
    static let h1 = Plane(direction: .horizontal, offset: 1)
    /// Vertical plane 1.
    static let v1 = Plane(direction: .vertical, offset: 1)
    /// Vertical plane 2.
    static let v2 = Plane(direction: .vertical, offset: 2)
    /// Vertical plane 4.
    static let v4 = Plane(direction: .vertical, offset: 4)
    /// Rising plane 2.
    static let r2 = Plane(direction: .rising, offset: 2)
    /// Falling plane 1.
    static let f1 = Plane(direction: .falling, offset: 1)

    // MARK: Helpers

    /// A cell.
    static func c(_ column: Int, _ row: Int) -> Cell { Cell(column: column, row: row) }

    /// The hand level of `CrystalQuarryLevelTests`: 6 × 4, chunks the four 3 × 2 quadrants named (0, 0), (3, 0),
    /// (0, 2) and (3, 2) (bedrock); nodes (1, 0) plain, (1, 1) target, (2, 1) plain, (4, 1) critical; seams 0
    /// (1, 0)–(1, 1), 1 critical (1, 1)–(2, 1), 2 (2, 1)–(4, 1); planes horizontal 1 (selected at first), vertical 1,
    /// 2 and 4, rising 2, falling 1. Its known plan splits (0, 0) by horizontal 1 (cost 3) and lifts the top strip.
    static func hand(energy: Int = 3, budget: Int = 6, targetRow: Int = 1, seed: UInt64 = 1) throws -> Level {
        let seeds: [Cell] = [c(1, 0), c(4, 0), c(1, 3), c(4, 3)]
        let nodes: [Node] = [Node(cell: c(1, 0), kind: targetRow == 0 ? .target : .plain),
                             Node(cell: c(1, 1), kind: targetRow == 0 ? .plain : .target),
                             Node(cell: c(2, 1), kind: .plain), Node(cell: c(4, 1), kind: .critical)]
        let seams: [Seam] = [Seam(a: 0, b: 1, critical: false), Seam(a: 1, b: 2, critical: true),
                             Seam(a: 2, b: 3, critical: false)]
        let planes: [Plane] = [h1, v1, v2, v4, r2, f1]
        return try Level(id: "hand", seed: seed, difficulty: 1, width: 6, height: 4, seeds: seeds, bedrock: [3],
                         nodes: nodes, seams: seams, planes: planes, energy: energy, budget: budget, tutorial: false)
    }

    /// The hand level's known winning plan.
    static let winning = Plan(splits: [Split(piece: c(0, 0), plane: h1)], lifts: [c(0, 0)])

    /// The hand level's failing traces (before the commit), one per failure kind, and the failures they reach on the
    /// hand level with energy 2 (the first) or 3 (the rest).
    static let failingTraces: [[Action]] = [
        [.split(c(0, 0)), .lift(c(0, 0))],
        [.select(v2), .split(c(0, 0))],
        [.lift(c(3, 0))],
        [.select(v4), .split(c(3, 0)), .lift(c(3, 0)), .lift(c(0, 2))],
        [],
    ]

    /// The failures of ``failingTraces``.
    static let failingResults: [Failure] = [
        .energy(step: 0, plane: h1, piece: c(0, 0), cost: 3, energyLeft: 2),
        .cleaved(step: 0, seam: 1),
        .carried(piece: c(3, 0), node: 3),
        .collapse(piece: c(0, 0)),
        .buried(node: 1),
    ]

    /// The words of ``failingResults``.
    static let failingWords: [String] = [
        "split 1: horizontal plane 1 across piece (0, 0) costs 3, above the 2 energy left",
        "split 1 crosses critical seam (1, 1) to (2, 1)",
        "lifting piece (3, 0) carries critical gem (4, 1) away",
        "piece (0, 0) unsupported",
        "target (1, 1) buried",
    ]

    /// `level` with the given values replaced (refused `.level` only for a value out of range).
    static func rebuilt(_ level: Level, id: String? = nil, seed: UInt64? = nil, difficulty: Int? = nil,
                        energy: Int? = nil, budget: Int? = nil, tutorial: Bool? = nil) throws -> Level {
        try Level(id: id ?? level.id, seed: seed ?? level.seed, difficulty: difficulty ?? level.difficulty,
                  width: level.width, height: level.height, seeds: level.seeds, bedrock: level.bedrock,
                  nodes: level.nodes, seams: level.seams, planes: level.planes, energy: energy ?? level.energy,
                  budget: budget ?? level.budget, tutorial: tutorial ?? level.tutorial)
    }

    /// A play of `level` moved to `playing` (begin, and dismissTutorial when the level has one).
    static func playing(_ level: Level) throws -> Play {
        var play = Play(level: level)
        try play.handle(.begin)
        if play.stage == .tutorial { try play.handle(.dismissTutorial) }
        return play
    }

    /// The refusal `body` throws, or nil when it is accepted (an error of another type is reported as malformed).
    static func refusal(_ body: () throws -> Void) -> Refusal? {
        do {
            try body()
            return nil
        } catch let refused as Refusal {
            return refused
        } catch {
            return .malformed("not a refusal: \(error)")
        }
    }

    /// Whether `refused` is a `.malformed` refusal (its reason text is the play's or the decoder's own).
    static func isMalformed(_ refused: Refusal?) -> Bool {
        if case .malformed? = refused { return true }
        return false
    }

    /// Whether `action` spends one action of the budget (split and lift).
    static func spends(_ action: Action) -> Bool {
        switch action {
        case .split, .lift: return true
        case .select, .rotate, .unsplit, .unlift, .commit: return false
        }
    }

    /// A random planning action on `level` (it may be refused); never the commit.
    static func randomAction(_ level: Level, _ play: Play, _ random: inout SeededRandom) -> Action {
        let cell: Cell = Cell(column: random.int(0...(level.width - 1)), row: random.int(0...(level.height - 1)))
        let roll: Int = random.int(0...9)
        if roll == 0 { return .select(level.planes[random.int(0...(level.planes.count - 1))]) }
        if roll == 1 { return .rotate }
        if roll <= 4 { return .split(cell) }
        if roll == 5 { return .unsplit }
        if roll <= 7 { return .lift(cell) }
        let lifts: [Cell] = play.plan.lifts
        if lifts.isEmpty { return .unlift(cell) }
        return .unlift(lifts[random.int(0...(lifts.count - 1))])
    }

    /// A seeded trace on `level`: `count` random planning actions, undos and redos (refusals ignored), then the commit
    /// when `commit`.
    static func randomTrace(_ level: Level, _ random: inout SeededRandom, count: Int, commit: Bool) throws -> Play {
        var play: Play = try playing(level)
        for _ in 0..<count {
            let roll: Int = random.int(0...9)
            if roll == 8 {
                try? play.undo()
            } else if roll == 9 {
                try? play.redo()
            } else {
                let action: Action = randomAction(level, play, &random)
                try? play.apply(action, expecting: play.fingerprint)
            }
        }
        if commit { try play.apply(.commit, expecting: play.fingerprint) }
        return play
    }

    /// The fixture play driven by the known winning actions (ending with the commit).
    static func winningPlay(_ fixture: Fixture) throws -> Play {
        var play: Play = try playing(fixture.level)
        for action in fixture.actions { try play.apply(action, expecting: play.fingerprint) }
        return play
    }

    /// Whether `step` neither costs more than the energy left before it nor crosses a critical seam.
    static func isClean(_ step: Step, _ level: Level) -> Bool {
        if step.cost > step.energyBefore { return false }
        for seam in step.crossedSeams where level.seams[seam].critical { return false }
        return true
    }

    /// Whether a lifted piece of `report` holds a critical node of `level`.
    static func carries(_ report: Report, _ level: Level) -> Bool {
        for index in 0..<level.nodes.count {
            let node: Node = level.nodes[index]
            if node.isCritical && report.lifted.contains(report.pieces[node.cell.row][node.cell.column]) {
                return true
            }
        }
        return false
    }

    /// Whether every remaining (not lifted) piece of `report` is supported.
    static func allSupported(_ report: Report) -> Bool {
        report.supported.count == report.pieceNames.count - report.lifted.count
    }

    /// Whether every target node of `level` is exposed in `report`.
    static func allTargetsExposed(_ report: Report, _ level: Level) -> Bool {
        for index in 0..<level.nodes.count where level.nodes[index].kind == .target {
            if !report.exposedNodes.contains(index) { return false }
        }
        return true
    }

    /// The goal computed independently of the judge: every step clean, nothing critical carried, every remaining piece
    /// supported, every target exposed.
    static func goalReached(_ report: Report, _ level: Level) -> Bool {
        for step in report.steps where !isClean(step, level) { return false }
        return !carries(report, level) && allSupported(report) && allTargetsExposed(report, level)
    }

    /// Asserts that `failure` names its step, place and value truly in `report` of `plan` on `level`, that it is the
    /// first failure by the judge's order (splits in plan order, lifts by name, collapse by name, buried targets by
    /// index) and that it has words.
    static func assertHonest(_ failure: Failure, _ level: Level, _ plan: Plan, _ report: Report,
                             file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(["energy", "gem", "collapse", "buried"].contains(failure.code), file: file, line: line)
        let words: String = level.failureDescription(failure)
        XCTAssertFalse(words.isEmpty, file: file, line: line)
        XCTAssertEqual(report.steps.count, plan.splits.count, file: file, line: line)
        var cleanPrefix: Int = report.steps.count
        switch failure {
        case let .energy(step, plane, piece, cost, energyLeft):
            guard step >= 0 && step < report.steps.count else {
                XCTFail("energy step \(step) out of range", file: file, line: line)
                return
            }
            let named: Step = report.steps[step]
            XCTAssertEqual(plane, plan.splits[step].plane, file: file, line: line)
            XCTAssertEqual(piece, plan.splits[step].piece, file: file, line: line)
            XCTAssertEqual(cost, named.cost, file: file, line: line)
            XCTAssertEqual(energyLeft, named.energyBefore, file: file, line: line)
            XCTAssertGreaterThan(cost, energyLeft, file: file, line: line)
            XCTAssertTrue(words.hasPrefix("split \(step + 1): "), words, file: file, line: line)
            XCTAssertTrue(words.contains(piece.words), words, file: file, line: line)
            cleanPrefix = step
        case let .cleaved(step, seam):
            guard step >= 0 && step < report.steps.count && seam >= 0 && seam < level.seams.count else {
                XCTFail("cleaved step \(step) or seam \(seam) out of range", file: file, line: line)
                return
            }
            let named: Step = report.steps[step]
            XCTAssertLessThanOrEqual(named.cost, named.energyBefore, file: file, line: line)
            XCTAssertTrue(level.seams[seam].critical, file: file, line: line)
            XCTAssertTrue(named.crossedSeams.contains(seam), file: file, line: line)
            for other in named.crossedSeams where other < seam {
                XCTAssertFalse(level.seams[other].critical, "an earlier critical seam", file: file, line: line)
            }
            XCTAssertTrue(words.hasPrefix("split \(step + 1) crosses "), words, file: file, line: line)
            cleanPrefix = step
        case let .carried(piece, node):
            guard node >= 0 && node < level.nodes.count else {
                XCTFail("carried node \(node) out of range", file: file, line: line)
                return
            }
            let cell: Cell = level.nodes[node].cell
            XCTAssertTrue(report.lifted.contains(piece), file: file, line: line)
            XCTAssertTrue(level.nodes[node].isCritical, file: file, line: line)
            XCTAssertEqual(report.pieces[cell.row][cell.column], piece, file: file, line: line)
            for index in 0..<level.nodes.count {
                let other: Node = level.nodes[index]
                let holder: Cell = report.pieces[other.cell.row][other.cell.column]
                if other.isCritical && report.lifted.contains(holder) {
                    XCTAssertFalse(holder < piece, "an earlier lifted piece carries a gem", file: file, line: line)
                    if holder == piece { XCTAssertGreaterThanOrEqual(index, node, file: file, line: line) }
                }
            }
            XCTAssertTrue(words.contains(piece.words) && words.contains(cell.words), words, file: file, line: line)
        case let .collapse(piece):
            XCTAssertFalse(carries(report, level), file: file, line: line)
            XCTAssertTrue(report.pieceNames.contains(piece), file: file, line: line)
            XCTAssertFalse(report.lifted.contains(piece), file: file, line: line)
            XCTAssertFalse(report.supported.contains(piece), file: file, line: line)
            for name in report.pieceNames where name < piece && !report.lifted.contains(name) {
                XCTAssertTrue(report.supported.contains(name), "an earlier piece is unsupported", file: file,
                              line: line)
            }
            XCTAssertTrue(words.contains(piece.words), words, file: file, line: line)
        case let .buried(node):
            guard node >= 0 && node < level.nodes.count else {
                XCTFail("buried node \(node) out of range", file: file, line: line)
                return
            }
            XCTAssertFalse(carries(report, level), file: file, line: line)
            XCTAssertTrue(allSupported(report), file: file, line: line)
            XCTAssertEqual(level.nodes[node].kind, .target, file: file, line: line)
            XCTAssertFalse(report.exposedNodes.contains(node), file: file, line: line)
            for index in 0..<node where level.nodes[index].kind == .target {
                XCTAssertTrue(report.exposedNodes.contains(index), "an earlier target is buried", file: file,
                              line: line)
            }
            XCTAssertTrue(words.contains(level.nodes[node].cell.words), words, file: file, line: line)
        }
        for index in 0..<cleanPrefix {
            XCTAssertTrue(isClean(report.steps[index], level), "step \(index) fails first", file: file, line: line)
        }
    }

    /// Asserts that every count and coordinate of `play`'s report is bounded and that its energy chain is exact.
    static func assertBounded(_ play: Play, file: StaticString = #filePath, line: UInt = #line) {
        let level: Level = play.level
        let report: Report = play.report
        let cells: Int = level.width * level.height
        XCTAssertEqual(report.chunks.count, level.height, file: file, line: line)
        XCTAssertEqual(report.pieces.count, level.height, file: file, line: line)
        for row in 0..<level.height {
            XCTAssertEqual(report.chunks[row].count, level.width, file: file, line: line)
            XCTAssertEqual(report.pieces[row].count, level.width, file: file, line: line)
            for column in 0..<level.width {
                XCTAssertTrue((0..<level.seeds.count).contains(report.chunks[row][column]), file: file, line: line)
                let name: Cell = report.pieces[row][column]
                XCTAssertTrue(level.contains(name), file: file, line: line)
                XCTAssertFalse(Cell(column: column, row: row) < name, "a piece is named by its first cell",
                               file: file, line: line)
                XCTAssertEqual(report.pieces[name.row][name.column], name, file: file, line: line)
                XCTAssertEqual(report.chunks[name.row][name.column], report.chunks[row][column],
                               "pieces never cross chunks", file: file, line: line)
            }
        }
        XCTAssertEqual(report.pieceNames, Array(Set(report.pieceNames)).sorted(), file: file, line: line)
        XCTAssertGreaterThanOrEqual(report.pieceNames.count, level.seeds.count, file: file, line: line)
        XCTAssertLessThanOrEqual(report.pieceNames.count, min(cells, level.seeds.count + play.plan.splits.count),
                                 file: file, line: line)
        XCTAssertEqual(report.steps.count, play.plan.splits.count, file: file, line: line)
        var energy: Int = level.energy
        var spent: Int = 0
        for index in 0..<report.steps.count {
            let step: Step = report.steps[index]
            XCTAssertEqual(step.index, index, file: file, line: line)
            XCTAssertEqual(step.split, play.plan.splits[index], file: file, line: line)
            XCTAssertEqual(step.energyBefore, energy, file: file, line: line)
            XCTAssertTrue((0...(2 * cells)).contains(step.cost), "a cost is bounded by the lattice's edges",
                          file: file, line: line)
            for seam in step.crossedSeams {
                XCTAssertTrue((0..<level.seams.count).contains(seam), file: file, line: line)
            }
            energy -= step.cost
            spent += step.cost
        }
        XCTAssertEqual(report.energySpent, spent, file: file, line: line)
        XCTAssertEqual(report.energyLeft, level.energy - spent, file: file, line: line)
        XCTAssertLessThanOrEqual(report.energyLeft, level.energy, file: file, line: line)
        XCTAssertEqual(report.energyLeft < 0, report.failure?.code == "energy",
                       "energy left is negative exactly on an energy failure", file: file, line: line)
        XCTAssertEqual(report.lifted, play.plan.lifts, file: file, line: line)
        for name in report.lifted { XCTAssertTrue(report.pieceNames.contains(name), file: file, line: line) }
        for name in report.supported {
            XCTAssertTrue(report.pieceNames.contains(name) && !report.lifted.contains(name), file: file, line: line)
        }
        for edge in report.supportGraph {
            XCTAssertEqual(edge.count, 2, file: file, line: line)
            XCTAssertTrue(edge[0] < edge[1], file: file, line: line)
            XCTAssertFalse(report.lifted.contains(edge[0]) || report.lifted.contains(edge[1]), file: file, line: line)
        }
        XCTAssertEqual(report.exposedNodes, Array(Set(report.exposedNodes)).sorted(), file: file, line: line)
        for index in report.exposedNodes {
            XCTAssertTrue((0..<level.nodes.count).contains(index), file: file, line: line)
        }
        for index in report.exposedSeams {
            XCTAssertTrue((0..<level.seams.count).contains(index), file: file, line: line)
            XCTAssertTrue(report.exposedNodes.contains(level.seams[index].a)
                && report.exposedNodes.contains(level.seams[index].b), file: file, line: line)
        }
        XCTAssertTrue((0...level.budget).contains(play.actionsSpent), file: file, line: line)
        XCTAssertEqual(play.actionsLeft, level.budget - play.actionsSpent, file: file, line: line)
        XCTAssertTrue(level.planes.contains(play.selected), file: file, line: line)
    }

    // MARK: INV-01 Time

    /// There is no clock: the report of a plan is the same however often or late it is computed; pauses between
    /// actions change no fingerprint and no report; the kernel sources read no clock and no random source.
    func testCrystalQuarryTimeBoundary() throws {
        let level: Level = try Self.hand()
        let expected: Report = Rock.report(level, plan: Self.winning)
        XCTAssertTrue(expected.wins)
        XCTAssertEqual(expected.energyLeft, 0)
        var play: Play = try Self.playing(level)
        try play.apply(.split(Self.c(0, 0)), expecting: play.fingerprint)
        try play.apply(.lift(Self.c(0, 0)), expecting: play.fingerprint)
        let fingerprint: String = play.fingerprint
        // However often or late: a hundred recomputations, pauses and reads in between change nothing.
        for _ in 0..<100 {
            XCTAssertEqual(Rock.report(level, plan: Self.winning), expected)
            XCTAssertEqual(level.startReport, Rock.report(level, plan: level.start))
            try play.handle(.pause)
            try play.handle(.resume)
            XCTAssertEqual(play.fingerprint, fingerprint)
            XCTAssertEqual(play.report, expected)
        }
        XCTAssertEqual(play.records.count, 3 + 200)
        try play.apply(.commit, expecting: play.fingerprint)
        XCTAssertEqual(play.stage, .won)
        // The kernel sources read no clock and no random source.
        let core: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Core")
        let names: [String] = try FileManager.default.contentsOfDirectory(atPath: core.path).sorted()
        let forbidden: [String] = ["Da" + "te()", "Da" + "te.now", "CFAbsolute" + "Time", "Dispatch" + "Time",
                                   "Continuous" + "Clock", "Suspending" + "Clock", "CACurrent" + "MediaTime",
                                   "system" + "Uptime", "Time" + "Interval", "CADisplay" + "Link",
                                   "SystemRandom" + "NumberGenerator", ".rand" + "om("]
        var scanned: Int = 0
        for name in names where name.hasSuffix(".swift") {
            let text: String = try String(contentsOf: core.appendingPathComponent(name), encoding: .utf8)
            scanned += 1
            for token in forbidden {
                XCTAssertFalse(text.contains(token), "\(name) holds \(token)")
            }
        }
        XCTAssertGreaterThanOrEqual(scanned, 4)
        // Neighbouring inputs: a prefix of the known actions, played straight and with pauses at random points.
        var random = SeededRandom(seed: Self.seed)
        var compared: Int = 0
        for fixture in Self.fixtures {
            let planning: [Action] = Array(fixture.actions.dropLast())
            let p: Int = random.int(0...planning.count)
            var straight: Play = try Self.playing(fixture.level)
            var paused: Play = try Self.playing(fixture.level)
            var pauses: Int = 0
            for index in 0..<p {
                try straight.apply(planning[index], expecting: straight.fingerprint)
                if random.int(0...1) == 0 {
                    try paused.handle(.pause)
                    try paused.handle(.resume)
                    pauses += 1
                }
                try paused.apply(planning[index], expecting: paused.fingerprint)
            }
            XCTAssertEqual(paused.fingerprint, straight.fingerprint)
            XCTAssertEqual(paused.report, straight.report)
            XCTAssertEqual(paused.records.count, straight.records.count + 2 * pauses)
            XCTAssertEqual(straight.report, Rock.report(fixture.level, plan: straight.plan))
            try straight.apply(.commit, expecting: straight.fingerprint)
            try paused.apply(.commit, expecting: paused.fingerprint)
            XCTAssertEqual(paused.fingerprint, straight.fingerprint)
            XCTAssertEqual(paused.stage, straight.stage)
            XCTAssertEqual(straight.stage == .won, straight.report.wins)
            compared += 1
        }
        XCTAssertGreaterThan(compared, 0)
    }

    // MARK: INV-02 Input budget

    /// The split or lift that spends the last action is accepted, the next refused `budget`; the commit is still
    /// accepted; free actions spend and refund nothing; stage, stale and action refusals come first; a refusal changes
    /// nothing.
    func testCrystalQuarryInputbudgetBoundary() throws {
        let level: Level = try Self.hand(budget: 2)
        var play: Play = try Self.playing(level)
        try play.apply(.split(Self.c(0, 0)), expecting: play.fingerprint)
        XCTAssertEqual(play.actionsSpent, 1)
        try play.apply(.lift(Self.c(0, 0)), expecting: play.fingerprint)
        XCTAssertEqual(play.actionsSpent, 2)
        XCTAssertEqual(play.actionsLeft, 0)
        let before: Play = play
        XCTAssertEqual(Self.refusal { try play.apply(.split(Self.c(3, 0)), expecting: play.fingerprint) }, .budget)
        XCTAssertEqual(Self.refusal { try play.apply(.lift(Self.c(3, 0)), expecting: play.fingerprint) }, .budget)
        XCTAssertEqual(Self.refusal { try play.apply(.split(Self.c(9, 9)), expecting: play.fingerprint) },
                       .action("cell"))
        XCTAssertEqual(Self.refusal { try play.apply(.lift(Self.c(4, 3)), expecting: play.fingerprint) },
                       .action("bedrock"))
        XCTAssertEqual(Self.refusal { try play.apply(.split(Self.c(3, 0)), expecting: Self.staleFingerprint) },
                       .stale)
        var paused: Play = play
        try paused.handle(.pause)
        XCTAssertEqual(Self.refusal { try paused.apply(.split(Self.c(9, 9)), expecting: Self.staleFingerprint) },
                       .stage)
        XCTAssertEqual(play, before)
        // Free actions spend nothing and nothing refunds.
        var free: Play = play
        try free.apply(.select(Self.v1), expecting: free.fingerprint)
        try free.apply(.rotate, expecting: free.fingerprint)
        XCTAssertEqual(free.selected, Self.r2)
        try free.apply(.unlift(Self.c(0, 0)), expecting: free.fingerprint)
        XCTAssertEqual(free.actionsSpent, 2)
        XCTAssertEqual(Self.refusal { try free.apply(.lift(Self.c(0, 0)), expecting: free.fingerprint) }, .budget)
        // The commit never checks the budget.
        try play.apply(.commit, expecting: play.fingerprint)
        XCTAssertEqual(play.stage, .won)
        XCTAssertEqual(play.actionsSpent, 2)
        // Neighbouring inputs: budgets b − 1, b and b + 1 with lift and unlift alternating; the k-th lift is accepted
        // exactly when k ≤ budget; the known actions under a budget one below their count stop at the last spend.
        var random = SeededRandom(seed: Self.seed)
        var checked: Int = 0
        for fixture in Self.fixtures {
            let b: Int = random.int(2...23)
            let cell: Cell = fixture.winning.lifts[0]
            for budget in [b - 1, b, b + 1] {
                let probe: Level = try Self.rebuilt(fixture.level, budget: budget)
                var toggle: Play = try Self.playing(probe)
                for k in 1...(b + 1) {
                    let spent: Int = toggle.actionsSpent
                    let refused: Refusal? = Self.refusal {
                        try toggle.apply(.lift(cell), expecting: toggle.fingerprint)
                    }
                    if k <= budget {
                        XCTAssertNil(refused)
                        XCTAssertEqual(toggle.actionsSpent, spent + 1)
                        try toggle.apply(.unlift(cell), expecting: toggle.fingerprint)
                        XCTAssertEqual(toggle.actionsSpent, spent + 1)
                    } else {
                        XCTAssertEqual(refused, .budget)
                        XCTAssertEqual(toggle.actionsSpent, spent)
                    }
                }
                XCTAssertNil(Self.refusal { try toggle.apply(.commit, expecting: toggle.fingerprint) })
            }
            let exact: Int = fixture.winningActions
            for budget in [exact - 1, exact] where Level.budgets.contains(budget) {
                let probe: Level = try Self.rebuilt(fixture.level, budget: budget)
                var known: Play = try Self.playing(probe)
                for action in fixture.actions.dropLast() {
                    let full: Bool = known.actionsSpent == budget
                    let refused: Refusal? = Self.refusal { try known.apply(action, expecting: known.fingerprint) }
                    if Self.spends(action) && full {
                        XCTAssertEqual(refused, .budget)
                    } else {
                        XCTAssertNil(refused)
                    }
                }
                XCTAssertEqual(known.actionsSpent, budget)
                XCTAssertEqual(known.actionsLeft, 0)
                try known.apply(.commit, expecting: known.fingerprint)
                if budget == exact { XCTAssertEqual(known.stage, .won) }
                XCTAssertTrue(known.stage == .won || known.stage == .failed)
            }
            checked += 1
        }
        XCTAssertGreaterThan(checked, 0)
    }

    // MARK: INV-03 Goal

    /// A commit wins only when every split is affordable and keeps the critical seams, no lift carries a critical gem,
    /// every remaining piece is supported and every target exposed; a level whose start would win is refused.
    func testCrystalQuarryGoalBoundary() throws {
        let level: Level = try Self.hand()
        XCTAssertEqual(level.startReport.failure, .buried(node: 1))
        let won: Report = Rock.report(level, plan: Self.winning)
        XCTAssertTrue(won.wins)
        XCTAssertTrue(Self.goalReached(won, level))
        XCTAssertTrue(won.exposedNodes.contains(1))
        XCTAssertEqual(won.supported.count, won.pieceNames.count - won.lifted.count)
        // One lift fewer: the target stays buried; exposure from below also wins.
        let unlifted: Report = Rock.report(level, plan: Plan(splits: Self.winning.splits, lifts: []))
        XCTAssertEqual(unlifted.failure, .buried(node: 1))
        XCTAssertFalse(Self.goalReached(unlifted, level))
        let below: Report = Rock.report(level, plan: Plan(splits: [], lifts: [Self.c(0, 2)]))
        XCTAssertTrue(below.wins)
        XCTAssertTrue(Self.goalReached(below, level))
        // A lift either side of collapse.
        let split: [Split] = [Split(piece: Self.c(3, 0), plane: Self.v4)]
        let collapse: Report = Rock.report(level, plan: Plan(splits: split, lifts: [Self.c(3, 0), Self.c(0, 2)]))
        XCTAssertEqual(collapse.failure, .collapse(piece: Self.c(0, 0)))
        XCTAssertFalse(Self.allSupported(collapse))
        XCTAssertEqual(Rock.report(level, plan: Plan(splits: split, lifts: [Self.c(3, 0)])).failure, .buried(node: 1))
        // Every failing trace commits to failed, the known plan to won.
        for index in 0..<Self.failingTraces.count {
            var play: Play = try Self.playing(try Self.hand(energy: index == 0 ? 2 : 3))
            for action in Self.failingTraces[index] { try play.apply(action, expecting: play.fingerprint) }
            XCTAssertFalse(Self.goalReached(play.report, play.level))
            try play.apply(.commit, expecting: play.fingerprint)
            XCTAssertEqual(play.stage, .failed)
        }
        // A level whose start would win (a target in row 0, open to the face) is refused.
        XCTAssertEqual(Self.refusal { _ = try Self.hand(targetRow: 0) }, .level("targets exposed"))
        // Neighbouring inputs: the known plan, with one lift removed or one lift added, and its energy one unit either
        // side of its cost; the judge agrees with the goal computed independently.
        var random = SeededRandom(seed: Self.seed)
        var judged: Int = 0
        for fixture in Self.fixtures {
            let fixed: Level = fixture.level
            var plans: [Plan] = [fixture.winning]
            for lift in fixture.winning.lifts {
                var lifts: [Cell] = fixture.winning.lifts
                lifts.removeAll { $0 == lift }
                plans.append(Plan(splits: fixture.winning.splits, lifts: lifts))
            }
            let winningReport: Report = Rock.report(fixed, plan: fixture.winning)
            var remaining: [Cell] = []
            for name in winningReport.pieceNames where !winningReport.lifted.contains(name) {
                if !fixed.isBedrock(chunk: winningReport.chunks[name.row][name.column]) { remaining.append(name) }
            }
            if !remaining.isEmpty {
                var lifts: [Cell] = fixture.winning.lifts
                lifts.append(remaining[random.int(0...(remaining.count - 1))])
                plans.append(Plan(splits: fixture.winning.splits, lifts: lifts))
            }
            for plan in plans {
                let report: Report = Rock.report(fixed, plan: plan)
                XCTAssertEqual(report.wins, Self.goalReached(report, fixed), "\(fixed.id)")
                judged += 1
            }
            XCTAssertTrue(winningReport.wins)
            let cost: Int = fixture.winningCost
            XCTAssertGreaterThanOrEqual(cost, 1)
            if cost - 1 >= 1 {
                let short: Report = Rock.report(try Self.rebuilt(fixed, energy: cost - 1), plan: fixture.winning)
                XCTAssertEqual(short.failure?.code, "energy")
                XCTAssertFalse(Self.goalReached(short, fixed))
            }
            XCTAssertTrue(Rock.report(try Self.rebuilt(fixed, energy: cost), plan: fixture.winning).wins)
            if cost + 1 <= 99 {
                XCTAssertTrue(Rock.report(try Self.rebuilt(fixed, energy: cost + 1), plan: fixture.winning).wins)
            }
            XCTAssertFalse(fixed.startReport.wins)
        }
        XCTAssertGreaterThan(judged, Self.fixtures.count)
    }

    // MARK: INV-04 Repeatability

    /// Replaying the records reproduces every fingerprint and the outcome; a trace with a record removed or replayed on
    /// a level with another seed is refused `malformed`.
    func testCrystalQuarryRepeatabilityBoundary() throws {
        let level: Level = try Self.hand()
        var play: Play = try Self.playing(level)
        for action in [Action.split(Self.c(0, 0)), Action.lift(Self.c(0, 0)), Action.commit] {
            try play.apply(action, expecting: play.fingerprint)
        }
        let replayed: Play = try Play.replay(level: level, records: play.records)
        XCTAssertEqual(replayed, play)
        XCTAssertEqual(try Play.replay(level: level, records: play.records), replayed)
        XCTAssertEqual(replayed.stage, .won)
        XCTAssertEqual(Self.refusal { _ = try Play.replay(level: try Self.hand(seed: 2), records: play.records) },
                       .malformed("seed 0"))
        var missing: [Record] = play.records
        missing.remove(at: 1)
        XCTAssertEqual(Self.refusal { _ = try Play.replay(level: level, records: missing) }, .malformed("index 1"))
        // Neighbouring inputs: seeded traces replay to the same play; a record removed at random, or another seed, is
        // refused.
        var random = SeededRandom(seed: Self.seed)
        var replays: Int = 0
        for fixture in Self.fixtures {
            for _ in 0..<4 {
                let count: Int = random.int(1...24)
                let commit: Bool = random.int(0...1) == 0
                let traced: Play = try Self.randomTrace(fixture.level, &random, count: count, commit: commit)
                let again: Play = try Play.replay(level: fixture.level, records: traced.records)
                XCTAssertEqual(again, traced)
                XCTAssertEqual(again.fingerprint, traced.fingerprint)
                XCTAssertEqual(again.stage, traced.stage)
                if traced.records.count >= 2 {
                    var cut: [Record] = traced.records
                    cut.remove(at: random.int(0...(cut.count - 2)))
                    let refused: Refusal? = Self.refusal { _ = try Play.replay(level: fixture.level, records: cut) }
                    XCTAssertTrue(Self.isMalformed(refused))
                }
                let other: Level = try Self.rebuilt(fixture.level, seed: fixture.level.seed + 1)
                XCTAssertEqual(Self.refusal { _ = try Play.replay(level: other, records: traced.records) },
                               .malformed("seed 0"))
                replays += 1
            }
        }
        XCTAssertGreaterThan(replays, 0)
    }

    // MARK: INV-05 Undo

    /// Undo restores the exact previous fingerprint, from failed too; redo the later one; a won level is final; nothing
    /// is undone while paused or when there is nothing to undo; a new action clears redo.
    func testCrystalQuarryUndoBoundary() throws {
        let level: Level = try Self.hand()
        var play: Play = try Self.playing(level)
        let f0: String = play.fingerprint
        XCTAssertEqual(Self.refusal { try play.undo() }, .action("undo"))
        XCTAssertEqual(Self.refusal { try play.redo() }, .action("redo"))
        try play.apply(.split(Self.c(0, 0)), expecting: play.fingerprint)
        let f1: String = play.fingerprint
        try play.apply(.lift(Self.c(0, 0)), expecting: play.fingerprint)
        let f2: String = play.fingerprint
        try play.undo()
        XCTAssertEqual(play.fingerprint, f1)
        XCTAssertEqual(play.actionsSpent, 1)
        try play.undo()
        XCTAssertEqual(play.fingerprint, f0)
        XCTAssertEqual(play.actionsSpent, 0)
        XCTAssertEqual(play.report, level.startReport)
        try play.redo()
        XCTAssertEqual(play.fingerprint, f1)
        try play.redo()
        XCTAssertEqual(play.fingerprint, f2)
        XCTAssertEqual(Self.refusal { try play.redo() }, .action("redo"))
        try play.apply(.commit, expecting: play.fingerprint)
        XCTAssertEqual(play.stage, .won)
        XCTAssertEqual(Self.refusal { try play.undo() }, .stage, "a won level is final")
        // From failed: undo returns to playing with the plan before the commit; redo commits to the same failure.
        var failing: Play = try Self.playing(level)
        try failing.apply(.split(Self.c(0, 0)), expecting: failing.fingerprint)
        let precommit: String = failing.fingerprint
        try failing.apply(.commit, expecting: failing.fingerprint)
        XCTAssertEqual(failing.failure, .buried(node: 1))
        try failing.undo()
        XCTAssertEqual(failing.stage, .playing)
        XCTAssertEqual(failing.fingerprint, precommit)
        XCTAssertNil(failing.failure)
        XCTAssertEqual(failing.records.last?.kind, .undo)
        try failing.redo()
        XCTAssertEqual(failing.stage, .failed)
        XCTAssertEqual(failing.failure, .buried(node: 1))
        // Paused: nothing is undone or redone.
        var paused: Play = try Self.playing(level)
        try paused.apply(.split(Self.c(0, 0)), expecting: paused.fingerprint)
        try paused.handle(.pause)
        XCTAssertEqual(Self.refusal { try paused.undo() }, .stage)
        XCTAssertEqual(Self.refusal { try paused.redo() }, .stage)
        try paused.handle(.resume)
        try paused.undo()
        XCTAssertEqual(paused.fingerprint, f0)
        // A new action clears redo.
        try paused.apply(.select(Self.v1), expecting: paused.fingerprint)
        XCTAssertFalse(paused.canRedo)
        XCTAssertEqual(Self.refusal { try paused.redo() }, .action("redo"))
        // Neighbouring inputs: seeded action sequences undone all the way back and redone all the way forward.
        var random = SeededRandom(seed: Self.seed)
        var walked: Int = 0
        for fixture in Self.fixtures {
            var walk: Play = try Self.playing(fixture.level)
            var fingerprints: [String] = [walk.fingerprint]
            let count: Int = random.int(4...20)
            for _ in 0..<count {
                let action: Action = Self.randomAction(fixture.level, walk, &random)
                if Self.refusal({ try walk.apply(action, expecting: walk.fingerprint) }) == nil {
                    fingerprints.append(walk.fingerprint)
                }
            }
            let accepted: Int = fingerprints.count - 1
            for j in 0..<accepted {
                try walk.undo()
                XCTAssertEqual(walk.fingerprint, fingerprints[accepted - 1 - j])
            }
            XCTAssertEqual(Self.refusal { try walk.undo() }, .action("undo"))
            XCTAssertEqual(walk.actionsSpent, 0)
            for j in 0..<accepted {
                try walk.redo()
                XCTAssertEqual(walk.fingerprint, fingerprints[j + 1])
            }
            XCTAssertEqual(Self.refusal { try walk.redo() }, .action("redo"))
            walked += accepted
        }
        XCTAssertGreaterThan(walked, 0)
    }

    // MARK: INV-07 Failure honesty

    /// Every failure has a code, names its step, place and value and has words; it is the first by the judge's order;
    /// a failed commit is undoable; the play never changes the plan on its own and reports only the player's plan.
    func testCrystalQuarryFailurehonestyBoundary() throws {
        for index in 0..<Self.failingTraces.count {
            let level: Level = try Self.hand(energy: index == 0 ? 2 : 3)
            var play: Play = try Self.playing(level)
            for action in Self.failingTraces[index] { try play.apply(action, expecting: play.fingerprint) }
            let plan: Plan = play.plan
            let precommit: String = play.fingerprint
            XCTAssertEqual(play.report.failure, Self.failingResults[index])
            try play.apply(.commit, expecting: play.fingerprint)
            XCTAssertEqual(play.stage, .failed)
            XCTAssertEqual(play.failure, Self.failingResults[index])
            XCTAssertEqual(level.failureDescription(Self.failingResults[index]), Self.failingWords[index])
            Self.assertHonest(Self.failingResults[index], level, play.plan, play.report)
            XCTAssertEqual(play.plan, plan, "the commit never changes the plan")
            XCTAssertEqual(play.report, Rock.report(level, plan: plan), "the report holds only the player's plan")
            try play.undo()
            XCTAssertEqual(play.stage, .playing)
            XCTAssertEqual(play.fingerprint, precommit)
            XCTAssertNil(play.failure)
        }
        // Neighbouring inputs: seeded traces committed; every failure is honest and undoable; the known plans with a
        // lift removed are judged honestly.
        var random = SeededRandom(seed: Self.seed)
        var failures: Int = 0
        for fixture in Self.fixtures {
            for _ in 0..<6 {
                let count: Int = random.int(0...12)
                var traced: Play = try Self.randomTrace(fixture.level, &random, count: count, commit: false)
                let plan: Plan = traced.plan
                let precommit: String = traced.fingerprint
                try traced.apply(.commit, expecting: traced.fingerprint)
                XCTAssertEqual(traced.plan, plan)
                XCTAssertEqual(traced.report, Rock.report(fixture.level, plan: plan))
                guard let failure = traced.failure else {
                    XCTAssertEqual(traced.stage, .won)
                    continue
                }
                Self.assertHonest(failure, fixture.level, plan, traced.report)
                try traced.undo()
                XCTAssertEqual(traced.fingerprint, precommit)
                failures += 1
            }
            for lift in fixture.winning.lifts {
                var lifts: [Cell] = fixture.winning.lifts
                lifts.removeAll { $0 == lift }
                let plan: Plan = Plan(splits: fixture.winning.splits, lifts: lifts)
                let report: Report = Rock.report(fixture.level, plan: plan)
                if let failure = report.failure {
                    Self.assertHonest(failure, fixture.level, plan, report)
                    failures += 1
                }
            }
        }
        XCTAssertGreaterThan(failures, 0)
    }

    // MARK: INV-08 Stability

    /// Every count and coordinate of the report is bounded; the energy chain is exact; the energy left is negative
    /// exactly on an `energy` failure.
    func testCrystalQuarryStabilityBoundary() throws {
        let energies: [Int] = [2, 3, 4]
        let lefts: [Int] = [-1, 0, 1]
        for index in 0..<energies.count {
            var play: Play = try Self.playing(try Self.hand(energy: energies[index]))
            try play.apply(.split(Self.c(0, 0)), expecting: play.fingerprint)
            try play.apply(.lift(Self.c(0, 0)), expecting: play.fingerprint)
            Self.assertBounded(play)
            XCTAssertEqual(play.report.energySpent, 3)
            XCTAssertEqual(play.report.energyLeft, lefts[index])
            XCTAssertEqual(play.report.failure?.code == "energy", lefts[index] < 0)
            XCTAssertEqual(play.report.pieceNames.count, 5)
        }
        let start: Play = try Self.playing(try Self.hand())
        Self.assertBounded(start)
        XCTAssertEqual(start.report.pieceNames.count, 4)
        XCTAssertEqual(start.report.energyLeft, 3)
        // Neighbouring inputs: seeded action sequences checked after every accepted action; the known plan's energy one
        // unit either side of its cost.
        var random = SeededRandom(seed: Self.seed)
        var checked: Int = 0
        for fixture in Self.fixtures {
            var play: Play = try Self.playing(fixture.level)
            for _ in 0..<30 {
                let action: Action = Self.randomAction(fixture.level, play, &random)
                if Self.refusal({ try play.apply(action, expecting: play.fingerprint) }) == nil {
                    Self.assertBounded(play)
                    checked += 1
                }
            }
            let cost: Int = fixture.winningCost
            for energy in [cost - 1, cost, cost + 1] where Level.energies.contains(energy) {
                let probe: Play = try Self.winningPlay(Fixture(level: try Self.rebuilt(fixture.level, energy: energy),
                                                              winning: fixture.winning))
                Self.assertBounded(probe)
                XCTAssertEqual(probe.report.energyLeft, energy - cost)
                XCTAssertEqual(probe.stage, energy >= cost ? .won : .failed)
            }
        }
        XCTAssertGreaterThan(checked, 0)
    }

    // MARK: INV-09 Save

    /// A stored level round-trips byte for byte; a truncated or edited form is refused, never partly accepted; a
    /// stored record trace replays to the same play.
    func testCrystalQuarrySaveBoundary() throws {
        let hand: Level = try Self.hand()
        XCTAssertEqual(try Level.decode(hand.encoded()), hand)
        XCTAssertEqual(try Level.decode(hand.encoded()).encoded(), hand.encoded())
        var random = SeededRandom(seed: Self.seed)
        for (f, fixture) in Self.fixtures.enumerated() {
            let level: Level = fixture.level
            let data: Data = level.encoded()
            let decoded: Level = try Level.decode(data)
            XCTAssertEqual(decoded, level)
            XCTAssertEqual(decoded.encoded(), data)
            let viaCodable: Level = try JSONDecoder().decode(Level.self, from: try JSONEncoder().encode(level))
            XCTAssertEqual(viaCodable, level)
            let text: String = String(decoding: data, as: UTF8.self)
            let newer: String = text.replacingOccurrences(of: "\"schema\":1", with: "\"schema\":2")
            XCTAssertEqual(Self.refusal { _ = try Level.decode(Data(newer.utf8)) }, .newerSchema(2))
            let budgetKey: String = "\"budget\":\(level.budget)"
            let edited: String = text.replacingOccurrences(of: budgetKey, with: "\"budget\":\(level.budget % 24 + 1)")
            XCTAssertTrue(Self.isMalformed(Self.refusal { _ = try Level.decode(Data(edited.utf8)) }))
            // Neighbouring inputs: every truncation (a sample on the later fixtures); one-byte edits (a bit flipped).
            let bytes: [UInt8] = Array(data)
            if f < 6 {
                for length in 0..<bytes.count {
                    XCTAssertNotNil(Self.refusal { _ = try Level.decode(Data(bytes[0..<length])) }, "length \(length)")
                }
                for _ in 0..<80 {
                    var flipped: [UInt8] = bytes
                    let position: Int = random.int(0...(bytes.count - 1))
                    flipped[position] ^= 0x01
                    XCTAssertNotNil(Self.refusal { _ = try Level.decode(Data(flipped)) }, "byte \(position)")
                }
            } else {
                for _ in 0..<200 {
                    let length: Int = random.int(0...(bytes.count - 1))
                    XCTAssertNotNil(Self.refusal { _ = try Level.decode(Data(bytes[0..<length])) }, "length \(length)")
                }
            }
            // A stored record trace replays to the same play; a truncated stored trace is unreadable.
            let play: Play = try Self.winningPlay(fixture)
            let stored: Data = try JSONEncoder().encode(play.records)
            let records: [Record] = try JSONDecoder().decode([Record].self, from: stored)
            XCTAssertEqual(records, play.records)
            XCTAssertEqual(try Play.replay(level: decoded, records: records), play)
            let cut: Data = stored.prefix(stored.count / 2)
            XCTAssertThrowsError(try JSONDecoder().decode([Record].self, from: cut))
        }
    }

    // MARK: INV-10 Renderer purity

    /// The report is a value computed from the plan and the level's rules only: reading words or descriptions changes
    /// nothing; two reports of the same input are equal; id, seed, difficulty, budget, tutorial and the selected plane
    /// never change it.
    func testCrystalQuarryRendererpurityBoundary() throws {
        let hand: Level = try Self.hand()
        var direct: Play = try Self.playing(hand)
        try direct.apply(.split(Self.c(0, 0)), expecting: direct.fingerprint)
        let handReport: Report = direct.report
        let handFingerprint: String = direct.fingerprint
        let cellWords: String = hand.cellDescription(Self.c(1, 1), plan: direct.plan, report: handReport)
        XCTAssertEqual(cellWords, hand.cellDescription(Self.c(1, 1), plan: direct.plan, report: handReport))
        _ = hand.progressDescription(report: handReport, actionsLeft: direct.actionsLeft)
        XCTAssertEqual(direct.fingerprint, handFingerprint)
        XCTAssertEqual(direct.report, handReport)
        try direct.apply(.select(Self.v1), expecting: direct.fingerprint)
        XCTAssertNotEqual(direct.fingerprint, handFingerprint, "the selection is part of the fingerprint")
        XCTAssertEqual(direct.report, handReport, "but not of the report")
        // Neighbouring inputs: each fixture's known prefix described in full; another plane selected; the seed one step
        // on, another id, difficulty, action budget and tutorial.
        var random = SeededRandom(seed: Self.seed)
        for fixture in Self.fixtures {
            let level: Level = fixture.level
            var play: Play = try Self.playing(level)
            for action in fixture.actions.dropLast() { try play.apply(action, expecting: play.fingerprint) }
            let fingerprint: String = play.fingerprint
            let report: Report = play.report
            var spoken: Int = 0
            for row in 0..<level.height {
                for column in 0..<level.width {
                    spoken += level.cellDescription(Cell(column: column, row: row), plan: play.plan,
                                                    report: report).count
                }
            }
            for index in 0..<level.nodes.count { spoken += level.nodeDescription(index, report: report).count }
            for index in 0..<level.seams.count { spoken += level.seamDescription(index).count }
            for step in report.steps { spoken += level.stepDescription(step).count }
            if let failure = report.failure { spoken += level.failureDescription(failure).count }
            spoken += level.progressDescription(report: report, actionsLeft: play.actionsLeft).count
            XCTAssertGreaterThan(spoken, 0)
            XCTAssertEqual(play.fingerprint, fingerprint)
            XCTAssertEqual(play.report, report)
            XCTAssertEqual(Rock.report(level, plan: play.plan), report)
            XCTAssertEqual(Rock.report(level, plan: play.plan), Rock.report(level, plan: play.plan))
            // A play is a value: changing a copy leaves the original as it was.
            var copy: Play = play
            try copy.apply(.commit, expecting: copy.fingerprint)
            XCTAssertEqual(play.fingerprint, fingerprint)
            XCTAssertEqual(play.stage, .playing)
            // Another plane selected: the fingerprint changes, the report does not.
            var others: [Plane] = []
            for plane in level.planes where plane != play.selected { others.append(plane) }
            let plane: Plane = others[random.int(0...(others.count - 1))]
            var reselected: Play = play
            try reselected.apply(.select(plane), expecting: reselected.fingerprint)
            XCTAssertNotEqual(reselected.fingerprint, fingerprint)
            XCTAssertEqual(reselected.report, report)
            // Relabelled levels judge the same plan the same way.
            let step: UInt64 = UInt64(random.int(1...1_000))
            let relabelled: Level = try Self.rebuilt(level, id: "renamed-\(step)", seed: level.seed &+ step,
                                                     difficulty: level.difficulty % 5 + 1,
                                                     budget: level.budget % 24 + 1, tutorial: !level.tutorial)
            XCTAssertNotEqual(relabelled.fingerprint, level.fingerprint)
            XCTAssertEqual(Rock.report(relabelled, plan: fixture.winning), Rock.report(level, plan: fixture.winning))
            let neighbour: Level = try Self.rebuilt(level, seed: level.seed + 1)
            XCTAssertEqual(Rock.report(neighbour, plan: play.plan), report)
        }
    }
}
