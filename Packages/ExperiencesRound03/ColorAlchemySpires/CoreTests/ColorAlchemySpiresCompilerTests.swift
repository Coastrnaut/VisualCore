// ColorAlchemySpiresCompilerTests — feature R03-G05-03 T-R03G0503-010 (agent B) (FR-R03G0503-003 … 009, 011;
// SC-R03G0503-001 … 003, 005, 007; clarifications 2 … 4; research D2, D3, D8, D9; contracts/curriculum.md). The
// compiler's pieces on fixed and seeded inputs, never the full catalog (the curriculum tests compile that, one band
// per case):
// - construction: 7 fixed recipes (one row beam with a start one or two moves away; four crossing beams; a rock on the
//   line; a fixed spire; a stacked spire under beams at both heights; a 4 × 4 board) give exactly their cells, tray
//   and beams as a level, and `arrival` equals the judge's arrival of the target for every beam; the level's own
//   refusals pass through;
// - generation: 20 seeded draws per standard band shape stay inside the shape (board, heights, rocks, fixed spires,
//   distinct ascending transfers, beam count, axes and order, spare), the target has no neighbouring conflict, does
//   not overdraw the tray and is judged solved, every target plinth disc lies under a beam of its height, every beam's
//   line holds a target plinth disc at its height, every beam's target is the target's arrival, and the start's move
//   distance lies in the shape's moves; the same seed gives the same recipe and state;
// - repair (research D3): a spare disc on an unreached plinth (tray lowered), an unreached empty plinth with a tight
//   tray (rock), two discs whose transfers 4 and 8 sum to 12 on one line (column beam added), each unique after one
//   round; a two-solution permutation level where no step applies stays ambiguous and is rejected `ambiguous`;
// - acceptance: the fixed recipes are accepted with their exact moves and contrast; targetFails, ambiguous,
//   outOfBand, overBudget; `trivial`, `unsolvable` and `noContrast` cannot follow the level's start check, the target
//   check and the ambiguity check, shown on the levels that would give them; every accepted level's certificate
//   re-checks to 1 with `ColorAlchemySpiresReplay.verifyCertificate` and an in-test brute force over every board (each
//   plinth's `BoundedStacks` domain, at most 4,096 boards) with the public judge finds exactly the witness target;
//   seeded band 0 and 1 candidates that pass every check pass the same brute force; seen keys give `duplicate`;
// - geometry key: equal for levels differing only in id and plinth starts, different when a beam moves, "" when the
//   empty board solves; ideas: the data model's idea-use rules, the introduction bands and `untaught`;
// - the variety specification (research D8), a band outside the manifest and an unfillable band (moves 30 … 30 in
//   band 0, one attempt) refused with the shared filler's counts.
// Every fixed level's solution count was derived by hand (in its comment) and re-counted by an independent model of
// the rules. Solver work stays small: levels of at most 81 boards except the seeded candidates. Explicit types, plain
// loops, no nested closures.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import ColorAlchemySpiresCore

@Suite struct ColorAlchemySpiresCompilerTests {
    typealias Compiler = ColorAlchemySpiresCompiler
    typealias Level = ColorAlchemySpiresLevel

    /// The fixed seed of the seeded draws.
    static let seed: UInt64 = 0x5230_3347_3035_0300
    /// Seeded generate draws per band shape.
    static let drawsPerShape: Int = 20
    /// Seeded attempts per band when looking for accepted candidates.
    static let acceptAttempts: Int = 60
    /// The largest board count the brute force enumerates.
    static let bruteCap: Int = 4_096
    /// Cell kinds, short.
    static let p: SpireCellKind = .plinth
    static let r: SpireCellKind = .rock
    static let f: SpireCellKind = .fixed
    /// Every rejection key of the compiler.
    static let keys: Set<String> = ["noCandidate", "invalidLevel", "targetFails", "trivial", "unsolvable", "undecided",
                                    "uncertified", "ambiguous", "outOfBand", "overBudget", "noContrast", "unverified",
                                    "duplicate", "untaught"]

    // MARK: Builders

    /// The beam along `axis` line `index` at `height` from hue `source` to hue `target`.
    static func beam(_ axis: BeamAxis, _ index: Int, _ height: Int, _ source: Int, _ target: Int) -> SpireBeam {
        SpireBeam(axis: axis, index: index, height: height, source: HueStep(wrapping: source),
                  target: HueStep(wrapping: target))
    }

    /// A recipe without idea or note.
    static func recipe(_ rows: Int, _ columns: Int, heights: Int = 1, _ kinds: [SpireCellKind], target: [[Int]],
                       start: [[Int]], tray: [DiscKind], beams: [SpireBeam], slack: Int = 3) -> SpireRecipe {
        SpireRecipe(rows: rows, columns: columns, heights: heights, kinds: kinds, target: SpireStacks(cells: target),
                    start: SpireStacks(cells: start), tray: tray, beams: beams, slack: slack, idea: nil, note: nil)
    }

    /// `recipe` with other start stacks.
    static func withStart(_ recipe: SpireRecipe, _ start: [[Int]]) -> SpireRecipe {
        SpireRecipe(rows: recipe.rows, columns: recipe.columns, heights: recipe.heights, kinds: recipe.kinds,
                    target: recipe.target, start: SpireStacks(cells: start), tray: recipe.tray, beams: recipe.beams,
                    slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }

    /// `recipe` with other target stacks.
    static func withTarget(_ recipe: SpireRecipe, _ target: [[Int]]) -> SpireRecipe {
        SpireRecipe(rows: recipe.rows, columns: recipe.columns, heights: recipe.heights, kinds: recipe.kinds,
                    target: SpireStacks(cells: target), start: recipe.start, tray: recipe.tray, beams: recipe.beams,
                    slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }

    /// `recipe` with another tray and other beams.
    static func withParts(_ recipe: SpireRecipe, tray: [DiscKind], beams: [SpireBeam]) -> SpireRecipe {
        SpireRecipe(rows: recipe.rows, columns: recipe.columns, heights: recipe.heights, kinds: recipe.kinds,
                    target: recipe.target, start: recipe.start, tray: tray, beams: beams, slack: recipe.slack,
                    idea: recipe.idea, note: recipe.note)
    }

    // MARK: Fixed recipes (cells row-major; hue sums mod 12)

    /// 2 × 3, row 1 rocks; one kind δ4 × 3; row 0 beam 0 → 8. A row-0 sum of 8 needs exactly 2 discs (4n ≡ 8 for
    /// n ≤ 3), and the only non-neighbouring pair of a row of 3 is cells {0, 2}: unique target [0] · [0]. Start
    /// [0] · · (4): one place on cell 2.
    static func row() -> SpireRecipe {
        recipe(2, 3, [p, p, p, r, r, r], target: [[0], [], [0], [], [], []], start: [[0], [], [], [], [], []],
               tray: [DiscKind(transfer: 4, count: 3)], beams: [beam(.row, 0, 0, 0, 8)])
    }

    /// ``row()`` from [0] [0] · (8, but cells 0 and 1 conflict): lift cell 1, place on cell 2.
    static func rowLift() -> SpireRecipe {
        withStart(row(), [[0], [0], [], [], [], []])
    }

    /// 2 × 2 plinths; kinds δ1 × 2, δ2 × 2; beams row 0 → 1, row 1 → 2, column 0 → 1, column 1 → 2. A line of two
    /// neighbours sums to 0, 1, 2 or 3 (equal kinds conflict), so row 0 and column 0 hold exactly one δ1 and nothing
    /// else, row 1 and column 1 exactly one δ2: unique [0] · · [1]. Start [1] · · ·: lift 0, place 0 then 3.
    static func crossing() -> SpireRecipe {
        recipe(2, 2, [p, p, p, p], target: [[0], [], [], [1]], start: [[1], [], [], []],
               tray: [DiscKind(transfer: 1, count: 2), DiscKind(transfer: 2, count: 2)],
               beams: [beam(.row, 0, 0, 0, 1), beam(.row, 1, 0, 0, 2), beam(.column, 0, 0, 0, 1),
                       beam(.column, 1, 0, 0, 2)])
    }

    /// 2 × 3, plinths 0 and 2 with a rock between; one kind δ4 × 3; row 0 beam 0 → 8 needs both plinths: unique
    /// [0] R [0]. Start · R [0]: one place on cell 0.
    static func rockLine(count: Int = 3) -> SpireRecipe {
        recipe(2, 3, [p, r, p, r, r, r], target: [[0], [], [0], [], [], []], start: [[], [], [0], [], [], []],
               tray: [DiscKind(transfer: 4, count: count)], beams: [beam(.row, 0, 0, 0, 8)])
    }

    /// 2 × 2: fixed spire [0] (δ1) at cell 0, plinth 1, row 1 rocks; kinds δ1 × 1, δ3 × 2; row 0 beam 0 → 4. Cell 1
    /// gives 1 (empty), 2 (δ1, and a conflict with the fixed spire) or 4 (δ3): unique [1]. Start [0] on cell 1 (2):
    /// lift 1, place δ3 on 1.
    static func fixedSpire() -> SpireRecipe {
        recipe(2, 2, [f, p, r, r], target: [[0], [1], [], []], start: [[0], [0], [], []],
               tray: [DiscKind(transfer: 1, count: 1), DiscKind(transfer: 3, count: 2)],
               beams: [beam(.row, 0, 0, 0, 4)])
    }

    /// 2 × 2, heights 2: plinth 0, the rest rocks; kinds δ1 × 2, δ2 × 2; row 0 beams at height 0 → 1 and height 1 → 2.
    /// Height 0 must hold δ1 and height 1 δ2: unique [0, 1] of the 7 stacks. Start [1]: lift, place δ1, place δ2.
    static func stacked() -> SpireRecipe {
        recipe(2, 2, heights: 2, [p, r, r, r], target: [[0, 1], [], [], []], start: [[1], [], [], []],
               tray: [DiscKind(transfer: 1, count: 2), DiscKind(transfer: 2, count: 2)],
               beams: [beam(.row, 0, 0, 0, 1), beam(.row, 0, 1, 0, 2)])
    }

    /// 4 × 4: plinth 0, the rest rocks; one kind δ5 × 2; row 0 beam 0 → 5: unique [0]. Start empty: one place.
    static func wide() -> SpireRecipe {
        var kinds: [SpireCellKind] = [p]
        var target: [[Int]] = [[0]]
        var start: [[Int]] = [[]]
        for _ in 1..<16 {
            kinds.append(r)
            target.append([])
            start.append([])
        }
        return recipe(4, 4, kinds, target: target, start: start, tray: [DiscKind(transfer: 5, count: 2)],
                      beams: [beam(.row, 0, 0, 0, 5)])
    }

    /// One accepted fixture: its recipe, witness moves, contrast and the ideas its level uses.
    struct Fixture {
        let name: String
        let recipe: SpireRecipe
        let moves: [SpireMove]
        let contrast: SpireContrast
        let ideas: Set<SpireIdea>
    }

    /// The 7 accepted fixtures. Each contrast is the first accepted move from the target in `moves(level)` order: the
    /// first plinth's places are refused (full stack), its lift breaks the first beam whose disc it removes.
    static func fixtures() -> [Fixture] {
        let liftZero: SpireContrast = SpireContrast(move: .lift(cell: 0), reason: .wrongHue(beam: 0))
        var result: [Fixture] = []
        result.append(Fixture(name: "row", recipe: row(), moves: [.place(cell: 2, kind: 0)], contrast: liftZero,
                              ideas: [.oneBeam]))
        result.append(Fixture(name: "rowLift", recipe: rowLift(), moves: [.lift(cell: 1), .place(cell: 2, kind: 0)],
                              contrast: liftZero, ideas: [.oneBeam, .liftFirst]))
        result.append(Fixture(name: "crossing", recipe: crossing(),
                              moves: [.lift(cell: 0), .place(cell: 0, kind: 0), .place(cell: 3, kind: 1)],
                              contrast: liftZero, ideas: [.oneBeam, .liftFirst, .crossing]))
        result.append(Fixture(name: "rockLine", recipe: rockLine(), moves: [.place(cell: 0, kind: 0)],
                              contrast: liftZero, ideas: [.oneBeam, .rock]))
        result.append(Fixture(name: "fixedSpire", recipe: fixedSpire(),
                              moves: [.lift(cell: 1), .place(cell: 1, kind: 1)],
                              contrast: SpireContrast(move: .lift(cell: 1), reason: .wrongHue(beam: 0)),
                              ideas: [.oneBeam, .liftFirst, .fixedSpire]))
        result.append(Fixture(name: "stacked", recipe: stacked(),
                              moves: [.lift(cell: 0), .place(cell: 0, kind: 0), .place(cell: 0, kind: 1)],
                              contrast: SpireContrast(move: .lift(cell: 0), reason: .wrongHue(beam: 1)),
                              ideas: [.oneBeam, .liftFirst, .rock, .stacking, .deepStack]))
        result.append(Fixture(name: "wide", recipe: wide(), moves: [.place(cell: 0, kind: 0)], contrast: liftZero,
                              ideas: [.oneBeam, .rock, .wideBoard]))
        return result
    }

    // MARK: Repair recipes

    /// 2 × 3, plinths 0 and 2 (not neighbours), one kind δ1 × 2, column 0 beam 0 → 1 (cells 0 and the rock 3): cell 0
    /// must hold [0]; cell 2 is crossed by no beam and holds nothing or the spare disc: 2 solutions, ranks (1, 0) and
    /// (1, 1). The competitor [0] R [0] uses 2 > 1 discs; the count 2 is above the target's use 1 and the start's 0, so
    /// it drops to max(1, 0, 1) = 1 < 2: unique.
    static func spareDisc() -> SpireRecipe {
        recipe(2, 3, [p, r, p, r, r, r], target: [[0], [], [], [], [], []], start: [[], [], [], [], [], []],
               tray: [DiscKind(transfer: 1, count: 2)], beams: [beam(.column, 0, 0, 0, 1)])
    }

    /// As ``spareDisc()`` with kinds δ1 × 1, δ2 × 1: cell 2 holds nothing or δ2 (δ1 is used by cell 0): ranks (1, 0)
    /// and (1, 2). The tray step would lower δ2 from 1 to max(0, 0, 1) = 1, no change, so it does not apply; cell 2 is
    /// empty in the target and the start and becomes a rock: unique.
    static func unreached() -> SpireRecipe {
        recipe(2, 3, [p, r, p, r, r, r], target: [[0], [], [], [], [], []], start: [[], [], [], [], [], []],
               tray: [DiscKind(transfer: 1, count: 1), DiscKind(transfer: 2, count: 1)],
               beams: [beam(.column, 0, 0, 0, 1)])
    }

    /// 2 × 2, plinths 0 and 1, row 1 rocks; kinds δ4 × 1, δ8 × 1; row 0 beam 0 → 0. Both discs turn the beam by 12,
    /// so the empty row, [0] [1] and [1] [0] all arrive at 0: ranks (0, 0), (1, 2), (2, 1). The competitor is the empty
    /// row (rank (0, 0) first); no tray or rock step applies; cell 0's row line has a beam, its column line (cells 0
    /// and the rock 2) has none, and the empty row arrives at 0 there against the target's 4: a column 0 beam 0 → 4
    /// leaves only the target. Start [0] · (4): one place.
    static func wrapAround() -> SpireRecipe {
        recipe(2, 2, [p, p, r, r], target: [[0], [1], [], []], start: [[0], [], [], []],
               tray: [DiscKind(transfer: 4, count: 1), DiscKind(transfer: 8, count: 1)],
               beams: [beam(.row, 0, 0, 0, 0)])
    }

    /// 2 × 2 plinths, one kind δ4 × 3, every row and column beam 0 → 4: each line holds exactly one disc, so the
    /// solutions are the two permutations {0, 3} (the target) and {1, 2} (the competitor). The use is 2 in both (no
    /// tray step), cells 1 and 2 are not empty at the start [0] [0] [0] · (no rock step), and cells 0 and 3 have beams
    /// on both lines (no beam step): it stays ambiguous.
    static func permutation() -> SpireRecipe {
        recipe(2, 2, [p, p, p, p], target: [[0], [], [], [0]], start: [[0], [0], [0], []],
               tray: [DiscKind(transfer: 4, count: 3)],
               beams: [beam(.row, 0, 0, 0, 4), beam(.row, 1, 0, 0, 4), beam(.column, 0, 0, 0, 4),
                       beam(.column, 1, 0, 0, 4)])
    }

    // MARK: Helpers

    /// The level of `recipe` with id "cas-test" and `budget`, or nil (recorded as an issue).
    static func build(_ recipe: SpireRecipe, budget: Int = 50) -> Level? {
        do {
            return try Compiler.level(from: recipe, id: "cas-test", budget: budget)
        } catch {
            Issue.record("recipe refused: \(error)")
            return nil
        }
    }

    /// The level refusal of `recipe`, or nil when it is accepted.
    static func refusal(_ recipe: SpireRecipe) -> ColorAlchemySpiresError? {
        do {
            _ = try Compiler.level(from: recipe, id: "cas-test", budget: 50)
            return nil
        } catch {
            return error
        }
    }

    /// "accepted" or the rejection key of `recipe` at budget 50 with `moves` and `slack`.
    static func outcome(_ recipe: SpireRecipe, moves: ClosedRange<Int> = 1...50, slack: Int = 3) -> String {
        guard let level = build(recipe) else { return "refused" }
        switch Compiler.accept(level, target: recipe.target, moves: moves, slack: slack) {
        case .success: return "accepted"
        case .failure(let rejection): return rejection.reason
        }
    }

    /// The accepted witness of `recipe` on `level` with moves 1 … 50 and slack 3, or nil (recorded as an issue).
    static func acceptedWitness(_ recipe: SpireRecipe, level: Level) -> SpireWitness? {
        switch Compiler.accept(level, target: recipe.target, moves: 1...50, slack: 3) {
        case .success(let witness): return witness
        case .failure(let rejection):
            Issue.record("fixture rejected: \(rejection.reason)")
            return nil
        }
    }

    /// The plinth cells of `level` in ascending order.
    static func plinths(_ level: Level) -> [Int] {
        var result: [Int] = []
        for cell in 0..<level.cells.count where level.isBuildable(cell) { result.append(cell) }
        return result
    }

    /// Every board of `level` (each plinth over its `BoundedStacks` domain, odometer order) that the public judge
    /// solves without overdrawing the tray; nil above ``bruteCap`` boards.
    static func bruteSolutions(_ level: Level) -> [SpireStacks]? {
        let cells: [Int] = plinths(level)
        guard let size = BoundedStacks.count(alphabet: level.tray.count, maxHeight: level.heights) else { return nil }
        var total: Int = 1
        for _ in cells {
            total *= size
            if total > bruteCap { return nil }
        }
        var table: [[Int]] = []
        for rank in 0..<size {
            table.append(BoundedStacks.stack(at: rank, alphabet: level.tray.count, maxHeight: level.heights) ?? [])
        }
        var base: SpireStacks = level.startStacks
        for cell in cells { base.cells[cell] = [] }
        var ranks: [Int] = Array(repeating: 0, count: cells.count)
        var result: [SpireStacks] = []
        for _ in 0..<total {
            var board: SpireStacks = base
            for position in 0..<cells.count { board.cells[cells[position]] = table[ranks[position]] }
            var within: Bool = true
            for left in ColorAlchemySpiresField.trayLeft(level, stacks: board) where left < 0 { within = false }
            if within && ColorAlchemySpiresField.judge(level, stacks: board).isSolved { result.append(board) }
            var position: Int = cells.count - 1
            while position >= 0 {
                ranks[position] += 1
                if ranks[position] < size { break }
                ranks[position] = 0
                position -= 1
            }
        }
        return result
    }

    /// The move distance from the level's start to `target`: Σ `BoundedStacks.distance` over the plinths.
    static func distance(_ level: Level, to target: SpireStacks) -> Int {
        var sum: Int = 0
        for cell in plinths(level) {
            sum += BoundedStacks.distance(from: level.cells[cell].stack, to: target.cells[cell])
        }
        return sum
    }

    /// The certificate of an accepted witness re-checks to 1, the brute force (when small enough) finds exactly the
    /// witness target, the witness replays and its move count is the move distance.
    static func confirmAccepted(_ level: Level, witness: SpireWitness) {
        #expect(witness.solvingStackings == 1)
        #expect(witness.moveCount == distance(level, to: witness.target))
        #expect(ColorAlchemySpiresReplay.verify(level, witness: witness))
        if let certificate = witness.certificate {
            do {
                let proven: Int = try ColorAlchemySpiresReplay.verifyCertificate(level, certificate)
                #expect(proven == 1)
            } catch {
                Issue.record("certificate refused: \(error)")
            }
        } else {
            Issue.record("accepted without a certificate")
        }
        if let solutions = bruteSolutions(level) {
            #expect(solutions == [witness.target])
        }
    }

    // MARK: Construction

    @Test func constructionGivesTheRecipeExactly() {
        var recipes: [SpireRecipe] = []
        for fixture in Self.fixtures() { recipes.append(fixture.recipe) }
        recipes.append(Self.wrapAround())
        for recipe in recipes {
            guard let level = Self.build(recipe, budget: 17) else { continue }
            #expect(level.id == "cas-test" && level.budget == 17)
            #expect(level.rows == recipe.rows && level.columns == recipe.columns && level.heights == recipe.heights)
            #expect(level.tray == recipe.tray)
            #expect(level.beams == recipe.beams)
            #expect(level.cells.count == recipe.kinds.count)
            for index in 0..<min(level.cells.count, recipe.kinds.count) {
                let cell: SpireCell = level.cells[index]
                #expect(cell.kind == recipe.kinds[index])
                switch recipe.kinds[index] {
                case .plinth: #expect(cell.stack == recipe.start.cells[index])
                case .rock: #expect(cell.stack.isEmpty)
                case .fixed: #expect(cell.stack == recipe.target.cells[index])
                }
            }
            let judgement: SpireJudgement = ColorAlchemySpiresField.judge(level, stacks: recipe.target)
            #expect(judgement.isSolved)
            for index in 0..<recipe.beams.count {
                #expect(Compiler.arrival(recipe, beam: recipe.beams[index]) == judgement.arrivals[index])
            }
        }
        // A beam the target does not meet: the arrival is still the target's trace (8 on row 0), not the beam's hue.
        let off: SpireBeam = Self.beam(.row, 0, 0, 3, 3)
        #expect(Compiler.arrival(Self.row(), beam: off) == HueStep(wrapping: 11))
        let outside: SpireBeam = Self.beam(.row, 7, 0, 5, 5)
        #expect(Compiler.arrival(Self.row(), beam: outside) == HueStep(wrapping: 5))
    }

    @Test func levelRefusalsPassThrough() {
        let solved: SpireRecipe = Self.withStart(Self.row(), [[0], [], [0], [], [], []])
        #expect(Self.refusal(solved) == .startSolved)
        let short: SpireRecipe = Self.withTarget(Self.row(), [[0], [], [0], [], []])
        #expect(Self.refusal(short) == .cell(index: 5, reason: "count"))
        let shortStart: SpireRecipe = Self.withStart(Self.row(), [[0], [], [], [], [], [], []])
        #expect(Self.refusal(shortStart) == .cell(index: 7, reason: "count"))
        let unordered: SpireRecipe = Self.withParts(Self.crossing(),
                                                    tray: [DiscKind(transfer: 2, count: 2),
                                                           DiscKind(transfer: 1, count: 2)],
                                                    beams: Self.crossing().beams)
        #expect(Self.refusal(unordered) == .tray(index: 1, reason: "order"))
        let overdrawn: SpireRecipe = Self.withStart(Self.row(), [[0], [], [0], [], [], []])
        let tight: SpireRecipe = Self.withParts(overdrawn, tray: [DiscKind(transfer: 4, count: 1)],
                                                beams: overdrawn.beams)
        #expect(Self.refusal(tight) == .stock(kind: 0))
    }

    // MARK: Generation

    @Test(arguments: 0..<5) func generationStaysInsideEachShape(_ band: Int) {
        let shapes: [SpireBandShape] = SpireCurriculumManifest.standard.shapes
        guard band < shapes.count else {
            Issue.record("no band \(band)")
            return
        }
        let shape: SpireBandShape = shapes[band]
        var produced: Int = 0
        var judged: Int = 0
        for draw in 0..<Self.drawsPerShape {
            let index: UInt64 = UInt64(band * 1_000 + draw)
            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed, index: index))
            guard let recipe = Compiler.generate(shape, random: &random) else { continue }
            produced += 1
            if Self.checkInside(recipe, shape: shape) { judged += 1 }
        }
        #expect(produced >= 5, "band \(band) produced \(produced) of \(Self.drawsPerShape)")
        #expect(judged >= 1, "band \(band) judged \(judged)")
    }

    /// Checks one generated recipe against its shape; true when its level was built and its target judged solved
    /// (false only when the drawn start happens to solve, which the level refuses as `startSolved`).
    static func checkInside(_ recipe: SpireRecipe, shape: SpireBandShape) -> Bool {
        let count: Int = shape.rows * shape.columns
        #expect(recipe.rows == shape.rows && recipe.columns == shape.columns && recipe.heights == shape.heights)
        #expect(recipe.kinds.count == count && recipe.target.cells.count == count && recipe.start.cells.count == count)
        #expect(recipe.slack == shape.slack && recipe.idea == nil && recipe.note == nil)
        guard recipe.kinds.count == count, recipe.target.cells.count == count,
              recipe.start.cells.count == count else { return false }
        var rocks: Int = 0
        var fixed: Int = 0
        for cell in 0..<count {
            let target: [Int] = recipe.target.cells[cell]
            #expect(target.count <= shape.heights)
            switch recipe.kinds[cell] {
            case .rock:
                rocks += 1
                #expect(target.isEmpty && recipe.start.cells[cell].isEmpty)
            case .fixed:
                fixed += 1
                #expect(!target.isEmpty && recipe.start.cells[cell] == target)
            case .plinth:
                #expect(recipe.start.cells[cell].count <= shape.heights)
            }
        }
        #expect(shape.rocks.contains(rocks) && shape.fixed.contains(fixed))
        #expect(recipe.tray.count == shape.kinds)
        for index in 0..<recipe.tray.count {
            #expect(recipe.tray[index].transfer >= 1 && recipe.tray[index].transfer <= 11)
            if index > 0 { #expect(recipe.tray[index].transfer > recipe.tray[index - 1].transfer) }
        }
        let use: [Int] = Compiler.plinthUse(recipe.target.cells, kinds: recipe.kinds, kindCount: recipe.tray.count)
        let startUse: [Int] = Compiler.plinthUse(recipe.start.cells, kinds: recipe.kinds,
                                                 kindCount: recipe.tray.count)
        for kind in 0..<recipe.tray.count {
            var fitsSpare: Bool = false
            for spare in shape.spare where max(1, use[kind] + spare) == recipe.tray[kind].count { fitsSpare = true }
            #expect(fitsSpare)
            #expect(use[kind] <= recipe.tray[kind].count && startUse[kind] <= recipe.tray[kind].count)
        }
        checkBeams(recipe, shape: shape)
        if let grid = CellGrid(rows: recipe.rows, columns: recipe.columns) {
            for pair in grid.pairs where recipe.kinds[pair.first] != .rock && recipe.kinds[pair.second] != .rock {
                let a: [Int] = recipe.target.cells[pair.first]
                let b: [Int] = recipe.target.cells[pair.second]
                for height in 0..<min(a.count, b.count) { #expect(a[height] != b[height]) }
            }
        }
        var moved: Int = 0
        for cell in 0..<count where recipe.kinds[cell] == .plinth {
            moved += BoundedStacks.distance(from: recipe.start.cells[cell], to: recipe.target.cells[cell])
        }
        #expect(shape.moves.contains(moved))
        #expect(recipe.start != recipe.target)
        do {
            let level: Level = try Compiler.level(from: recipe, id: "cas-test", budget: 50)
            #expect(ColorAlchemySpiresPuzzle(level: level).isSolved(recipe.target))
            return true
        } catch {
            #expect(error == .startSolved)
            return false
        }
    }

    /// The beam rules of a generated recipe: count, axes, order, coverage, lines with a disc, targets the arrivals.
    static func checkBeams(_ recipe: SpireRecipe, shape: SpireBandShape) {
        let beams: [SpireBeam] = recipe.beams
        #expect(shape.beams.contains(beams.count) && beams.count <= 12)
        for index in 0..<beams.count {
            let beam: SpireBeam = beams[index]
            if shape.rowsOnly { #expect(beam.axis == .row) }
            #expect(beam.target == Compiler.arrival(recipe, beam: beam))
            if index > 0 {
                let a: Compiler.Line = Compiler.Line(height: beams[index - 1].height, axis: beams[index - 1].axis,
                                                     index: beams[index - 1].index)
                let b: Compiler.Line = Compiler.Line(height: beam.height, axis: beam.axis, index: beam.index)
                #expect(Compiler.lineOrder(a, b))
            }
            let line: Compiler.Line = Compiler.Line(height: beam.height, axis: beam.axis, index: beam.index)
            var holds: Bool = false
            for cell in Compiler.lineCells(line, rows: recipe.rows, columns: recipe.columns)
            where recipe.kinds[cell] == .plinth && recipe.target.cells[cell].count > beam.height {
                holds = true
            }
            #expect(holds)
        }
        for cell in 0..<recipe.kinds.count where recipe.kinds[cell] == .plinth {
            for height in 0..<recipe.target.cells[cell].count {
                let rowLine: Compiler.Line = Compiler.Line(height: height, axis: .row, index: cell / recipe.columns)
                let columnLine: Compiler.Line = Compiler.Line(height: height, axis: .column,
                                                              index: cell % recipe.columns)
                #expect(Compiler.hasBeam(beams, on: rowLine) || Compiler.hasBeam(beams, on: columnLine))
            }
        }
    }

    @Test func generationIsDeterministic() {
        let shapes: [SpireBandShape] = SpireCurriculumManifest.standard.shapes
        for band in 0..<shapes.count {
            var compared: Int = 0
            for draw in 0..<Self.drawsPerShape where compared < 2 {
                let seed: UInt64 = SeedDerivation.derive(Self.seed, index: UInt64(5_000 + band * 100 + draw))
                var first: SeededRandom = SeededRandom(seed: seed)
                var second: SeededRandom = SeededRandom(seed: seed)
                let a: SpireRecipe? = Compiler.generate(shapes[band], random: &first)
                let b: SpireRecipe? = Compiler.generate(shapes[band], random: &second)
                #expect(a == b)
                #expect(first == second)
                if a != nil { compared += 1 }
            }
            #expect(compared >= 1, "band \(band)")
        }
        let tooMany: SpireBandShape = SpireBandShape(
            name: "full", rows: 2, columns: 2, heights: 1, kinds: 2, beams: 1...2, rowsOnly: true, rocks: 2...2,
            fixed: 2...2, spare: 0...0, moves: 1...3, slack: 3, attempts: 1)
        var random: SeededRandom = SeededRandom(seed: Self.seed)
        let untouched: SeededRandom = random
        #expect(Compiler.generate(tooMany, random: &random) == nil)
        #expect(random == untouched)
    }

    // MARK: Repair

    @Test func repairLowersASpareTrayCount() {
        let before: SpireRecipe = Self.spareDisc()
        guard let level = Self.build(before) else { return }
        let competitor: SpireStacks = SpireStacks(cells: [[0], [], [0], [], [], []])
        #expect(Self.bruteSolutions(level) == [before.target, competitor])
        #expect(Compiler.competitor(before) == competitor)
        guard let stepped = Compiler.repair(before, competitor: competitor) else {
            Issue.record("no tray repair")
            return
        }
        #expect(stepped.tray == [DiscKind(transfer: 1, count: 1)])
        #expect(stepped.kinds == before.kinds && stepped.beams == before.beams)
        #expect(stepped.target == before.target && stepped.start == before.start && stepped.slack == before.slack)
        #expect(Compiler.repairRounds(before) == stepped)
        Self.expectUnique(stepped, moves: [.place(cell: 0, kind: 0)])
    }

    @Test func repairTurnsAnUnreachedPlinthIntoARock() {
        let before: SpireRecipe = Self.unreached()
        guard let level = Self.build(before) else { return }
        let competitor: SpireStacks = SpireStacks(cells: [[0], [], [1], [], [], []])
        #expect(Self.bruteSolutions(level) == [before.target, competitor])
        #expect(Compiler.competitor(before) == competitor)
        guard let stepped = Compiler.repair(before, competitor: competitor) else {
            Issue.record("no rock repair")
            return
        }
        let kinds: [SpireCellKind] = [Self.p, Self.r, Self.r, Self.r, Self.r, Self.r]
        #expect(stepped.kinds == kinds)
        #expect(stepped.tray == before.tray && stepped.beams == before.beams)
        #expect(Compiler.repairRounds(before) == stepped)
        Self.expectUnique(stepped, moves: [.place(cell: 0, kind: 0)])
    }

    @Test func repairAddsABeamAcrossAWrappingPair() {
        let before: SpireRecipe = Self.wrapAround()
        guard let level = Self.build(before) else { return }
        let empty: SpireStacks = SpireStacks(cells: [[], [], [], []])
        let swapped: SpireStacks = SpireStacks(cells: [[1], [0], [], []])
        #expect(Self.bruteSolutions(level) == [empty, before.target, swapped])
        #expect(Compiler.competitor(before) == empty)
        guard let stepped = Compiler.repair(before, competitor: empty) else {
            Issue.record("no beam repair")
            return
        }
        #expect(stepped.beams == [Self.beam(.row, 0, 0, 0, 0), Self.beam(.column, 0, 0, 0, 4)])
        #expect(stepped.kinds == before.kinds && stepped.tray == before.tray)
        #expect(Compiler.repairRounds(before) == stepped)
        Self.expectUnique(stepped, moves: [.place(cell: 1, kind: 1)])
        #expect(Self.outcome(before) == "ambiguous")
    }

    @Test func repairStaysAmbiguousWhenNoStepApplies() {
        let before: SpireRecipe = Self.permutation()
        guard let level = Self.build(before) else { return }
        let competitor: SpireStacks = SpireStacks(cells: [[], [0], [0], []])
        #expect(Self.bruteSolutions(level) == [competitor, before.target])
        #expect(Compiler.competitor(before) == competitor)
        #expect(Compiler.repair(before, competitor: competitor) == nil)
        #expect(Compiler.repairRounds(before) == before)
        #expect(Self.outcome(before) == "ambiguous")
        // A unique recipe has no competitor; a competitor of another size is refused.
        #expect(Compiler.competitor(Self.row()) == nil)
        #expect(Compiler.repairRounds(Self.row()) == Self.row())
        #expect(Compiler.repair(Self.row(), competitor: SpireStacks(cells: [[0]])) == nil)
    }

    /// `recipe` is accepted with moves 1 … 50, slack 3 and exactly `moves`, and passes every confirmation.
    static func expectUnique(_ recipe: SpireRecipe, moves: [SpireMove]) {
        guard let level = build(recipe), let witness = acceptedWitness(recipe, level: level) else { return }
        #expect(witness.moves == moves)
        #expect(witness.target == recipe.target)
        confirmAccepted(level, witness: witness)
    }

    // MARK: Acceptance

    @Test func fixedRecipesAreAcceptedUniqueAndMinimal() {
        for fixture in Self.fixtures() {
            guard let level = Self.build(fixture.recipe),
                  let witness = Self.acceptedWitness(fixture.recipe, level: level) else { continue }
            #expect(witness.moves == fixture.moves, "\(fixture.name)")
            #expect(witness.target == fixture.recipe.target, "\(fixture.name)")
            #expect(witness.contrast == fixture.contrast, "\(fixture.name)")
            Self.confirmAccepted(level, witness: witness)
        }
    }

    @Test func eachRejectionReason() {
        let base: SpireRecipe = Self.row()
        #expect(Self.outcome(base) == "accepted")
        #expect(Self.outcome(base, moves: 1...1) == "accepted")
        #expect(Self.outcome(base, moves: 2...5) == "outOfBand")
        #expect(Self.outcome(Self.rowLift(), moves: 1...1) == "outOfBand")
        #expect(Self.outcome(base, slack: 49) == "accepted")
        #expect(Self.outcome(base, slack: 50) == "overBudget")
        // A target with a conflict, one that overdraws the tray, one of the wrong size and one with a disc on a rock.
        #expect(Self.outcome(Self.withTarget(base, [[0], [0], [], [], [], []])) == "targetFails")
        #expect(Self.outcome(Self.withTarget(base, [[0], [], [0], [], [], []])) == "accepted")
        let rationed: SpireRecipe = Self.withParts(Self.rockLine(), tray: [DiscKind(transfer: 4, count: 1)],
                                                   beams: Self.rockLine().beams)
        #expect(Self.outcome(rationed) == "targetFails")
        #expect(Self.outcome(Self.withTarget(base, [[0], [], [0], [0], [], []])) == "targetFails")
        if let level = Self.build(base) {
            let short: SpireStacks = SpireStacks(cells: [[0], [], [0]])
            switch Compiler.accept(level, target: short, moves: 1...50, slack: 3) {
            case .success: Issue.record("a target of 3 stacks was accepted")
            case .failure(let rejection): #expect(rejection.reason == "targetFails")
            }
        }
        #expect(Self.outcome(Self.permutation()) == "ambiguous")
        // Row 0 of three plinths, one disc δ4 aimed at 4: any of the 3 plinths solves.
        let anywhere: SpireRecipe = Self.recipe(2, 3, [Self.p, Self.p, Self.p, Self.r, Self.r, Self.r],
                                                target: [[0], [], [], [], [], []], start: [[], [], [], [], [], []],
                                                tray: [DiscKind(transfer: 4, count: 3)],
                                                beams: [Self.beam(.row, 0, 0, 0, 4)])
        #expect(Self.outcome(anywhere) == "ambiguous")
        guard let level = Self.build(anywhere) else { return }
        #expect(Self.bruteSolutions(level)?.count == 3)
    }

    /// `trivial`, `unsolvable` and `noContrast` stay fail-closed: the level refuses a start that already solves (so
    /// the solve from the level's start is never trivial), a level that no board solves fails its target first, and a
    /// unique level always has a contrast (every fixture has one; see the file header of the compiler).
    @Test func unreachableKeysStayFailClosed() {
        let base: SpireRecipe = Self.row()
        #expect(Self.refusal(Self.withStart(base, base.target.cells)) == .startSolved)
        guard let level = Self.build(base) else { return }
        do {
            let fromTarget: SpireSolverResult = try ColorAlchemySpiresSolver.solve(level, start: base.target,
                                                                                    budget: Compiler.workBudget)
            if case .trivial(let witness) = fromTarget {
                #expect(witness.moves.isEmpty)
            } else {
                Issue.record("expected trivial, got \(fromTarget)")
            }
        } catch {
            Issue.record("solve refused: \(error)")
        }
        // Row 0 aimed at 7: sums of δ4 discs are 0, 4 or 8, so no board solves.
        let seven: SpireRecipe = Self.withParts(base, tray: base.tray, beams: [Self.beam(.row, 0, 0, 0, 7)])
        guard let unsolvable = Self.build(seven) else { return }
        #expect(Self.outcome(seven) == "targetFails")
        #expect(Self.bruteSolutions(unsolvable)?.isEmpty == true)
        do {
            let result: SpireSolverResult = try ColorAlchemySpiresSolver.solve(unsolvable, start: nil,
                                                                               budget: Compiler.workBudget)
            if case .unsolvable = result {} else { Issue.record("expected unsolvable, got \(result)") }
        } catch {
            Issue.record("solve refused: \(error)")
        }
        for fixture in Self.fixtures() {
            guard let fixed = Self.build(fixture.recipe),
                  let witness = Self.acceptedWitness(fixture.recipe, level: fixed) else { continue }
            #expect(witness.contrast != nil)
        }
    }

    /// Seeded band 0 and 1 candidates that pass every check also pass the brute force and are taught.
    @Test func acceptedSeededCandidatesPassTheBruteForce() {
        let shapes: [SpireBandShape] = SpireCurriculumManifest.standard.shapes
        var acceptedAll: Int = 0
        for band in 0..<min(2, shapes.count) {
            let shape: SpireBandShape = shapes[band]
            var accepted: Int = 0
            for attempt in 0..<Self.acceptAttempts where accepted < 2 {
                let index: UInt64 = UInt64(10_000 + band * 1_000 + attempt)
                var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed, index: index))
                switch Compiler.candidate(shape, band: band, random: &random, seen: []) {
                case .success(let found):
                    let recipe: SpireRecipe = found.value.recipe
                    let witness: SpireWitness = found.value.witness
                    guard let level = Self.build(recipe) else { continue }
                    accepted += 1
                    #expect(found.order == witness.moveCount)
                    let keyed: Level? = try? Compiler.level(from: recipe, id: Compiler.keyID, budget: 50)
                    #expect(found.fingerprint == keyed?.fingerprint)
                    #expect(found.key == Compiler.geometryKey(level))
                    #expect(shape.moves.contains(witness.moveCount))
                    #expect(witness.moveCount + recipe.slack <= 50)
                    #expect(witness.target == recipe.target)
                    #expect(Compiler.isTaught(Compiler.ideas(level, witness: witness), band: band))
                    Self.confirmAccepted(level, witness: witness)
                case .failure(let rejection):
                    #expect(Self.keys.contains(rejection.reason), "\(rejection.reason)")
                }
            }
            acceptedAll += accepted
        }
        #expect(acceptedAll >= 1, "accepted \(acceptedAll)")
    }

    /// A candidate whose fingerprint or geometry key is already seen is a duplicate.
    @Test func seenKeysGiveDuplicates() {
        let band: Int = 1
        let shape: SpireBandShape = SpireCurriculumManifest.standard.shapes[band]
        for attempt in 0..<Self.acceptAttempts {
            let seed: UInt64 = SeedDerivation.derive(Self.seed, index: UInt64(20_000 + attempt))
            var first: SeededRandom = SeededRandom(seed: seed)
            guard case .success(let found) = Compiler.candidate(shape, band: band, random: &first,
                                                                 seen: []) else { continue }
            var byKey: SeededRandom = SeededRandom(seed: seed)
            var byFingerprint: SeededRandom = SeededRandom(seed: seed)
            let keyed: Result<CurriculumCandidate<Compiler.Accepted>, CurriculumRejection> =
                Compiler.candidate(shape, band: band, random: &byKey, seen: [found.key])
            let printed: Result<CurriculumCandidate<Compiler.Accepted>, CurriculumRejection> =
                Compiler.candidate(shape, band: band, random: &byFingerprint, seen: [found.fingerprint])
            #expect(Self.reason(keyed) == "duplicate")
            #expect(Self.reason(printed) == "duplicate")
            return
        }
        Issue.record("no accepted candidate")
    }

    /// The rejection key of a candidate result, or "accepted".
    static func reason(_ result: Result<CurriculumCandidate<Compiler.Accepted>, CurriculumRejection>) -> String {
        switch result {
        case .success: return "accepted"
        case .failure(let rejection): return rejection.reason
        }
    }

    // MARK: Geometry key and ideas

    @Test func geometryKeyIgnoresIdAndStartsOnly() {
        do {
            let a: Level = try Compiler.level(from: Self.row(), id: "cas-a", budget: 50)
            let b: Level = try Compiler.level(from: Self.rowLift(), id: "cas-b", budget: 9)
            // The beam moved to row 1 (all rocks, so it arrives at its source 0 and the start stays unsolved).
            let moved: SpireRecipe = Self.withParts(Self.row(), tray: Self.row().tray,
                                                    beams: [Self.beam(.row, 1, 0, 0, 8)])
            let c: Level = try Compiler.level(from: moved, id: "cas-a", budget: 50)
            #expect(a.fingerprint != b.fingerprint)
            #expect(Compiler.geometryKey(a) == Compiler.geometryKey(b))
            #expect(Compiler.geometryKey(a) != Compiler.geometryKey(c))
            #expect(Compiler.geometryKey(a).count == 64)
            let emptied: SpireRecipe = Self.withStart(Self.row(), [[], [], [], [], [], []])
            let key: Level = try Compiler.level(from: emptied, id: "cas-key", budget: 50)
            #expect(Compiler.geometryKey(a) == key.fingerprint)
            // Row 0 aimed at 0: the empty board solves, so the key level is refused.
            let zero: SpireRecipe = Self.withParts(Self.row(), tray: Self.row().tray,
                                                   beams: [Self.beam(.row, 0, 0, 0, 0)])
            let d: Level = try Compiler.level(from: zero, id: "cas-a", budget: 50)
            #expect(Compiler.geometryKey(d) == "")
            #expect(Compiler.keyFingerprint(d) == nil)
        } catch {
            Issue.record("recipe refused: \(error)")
        }
    }

    @Test func ideasFollowTheDefinitions() {
        for fixture in Self.fixtures() {
            guard let level = Self.build(fixture.recipe),
                  let witness = Self.acceptedWitness(fixture.recipe, level: level) else { continue }
            let found: Set<SpireIdea> = Compiler.ideas(level, witness: witness)
            #expect(found == fixture.ideas, "\(fixture.name)")
            #expect(!found.contains(.practice))
        }
        // A tray of 2 δ4 discs used up by the target: a scarce tray.
        let scarce: SpireRecipe = Self.rockLine(count: 2)
        if let level = Self.build(scarce), let witness = Self.acceptedWitness(scarce, level: level) {
            let expected: Set<SpireIdea> = [.oneBeam, .rock, .scarceTray]
            #expect(Compiler.ideas(level, witness: witness) == expected)
        }
        // The stacked level with a one-disc witness target: no deep stack (the beams stay, so stacking stays).
        guard let stackedLevel = Self.build(Self.stacked()) else { return }
        let shallow: SpireWitness = SpireWitness(target: SpireStacks(cells: [[1], [], [], []]), moves: [],
                                                 changedPlinths: 0, solvingStackings: 1, work: 1, contrast: nil,
                                                 certificate: nil)
        let expectedShallow: Set<SpireIdea> = [.oneBeam, .rock, .stacking]
        #expect(Compiler.ideas(stackedLevel, witness: shallow) == expectedShallow)
    }

    @Test func ideasAreIntroducedBandByBand() {
        let bands: [SpireIdea: Int] = [.oneBeam: 0, .liftFirst: 0, .crossing: 1, .rock: 1, .fixedSpire: 2,
                                       .scarceTray: 2, .stacking: 3, .deepStack: 3, .wideBoard: 4, .practice: 4]
        for idea in SpireIdea.allCases { #expect(Compiler.introduction(of: idea) == bands[idea]) }
        let rocky: Set<SpireIdea> = [.oneBeam, .rock]
        #expect(!Compiler.isTaught(rocky, band: 0))
        #expect(Compiler.isTaught(rocky, band: 1))
        let deep: Set<SpireIdea> = [.oneBeam, .liftFirst, .rock, .stacking, .deepStack]
        #expect(!Compiler.isTaught(deep, band: 2))
        #expect(Compiler.isTaught(deep, band: 3))
        let wide: Set<SpireIdea> = [.wideBoard]
        #expect(!Compiler.isTaught(wide, band: 3) && Compiler.isTaught(wide, band: 4))
    }

    // MARK: Variety and band refusals

    @Test func varietySpecAndBandRefusals() {
        #expect(Compiler.varietySpec.scope == "r03-g05")
        #expect(Compiler.varietySpec.palettes == ["prism", "dawn", "cobalt", "verdant", "ember"])
        let manifest: SpireCurriculumManifest = SpireCurriculumManifest.standard
        let varieties: [LevelVariety] = LevelVarietyPlanner.planCurriculum(
            Compiler.varietySpec, seed: manifest.seed, bands: manifest.shapes.count,
            perBand: SpireCurriculumManifest.perBand)
        #expect(varieties.count == manifest.shapes.count * SpireCurriculumManifest.perBand)
        for variety in varieties {
            let glow: Double = variety.values["glow"] ?? -1
            let hue: Double = variety.values["hueShift"] ?? -1
            let scale: Double = variety.values["spireScale"] ?? -1
            #expect(glow >= 0.6 && glow <= 1.0)
            #expect(hue >= -0.08 && hue <= 0.08)
            #expect(scale >= 0.85 && scale <= 1.15)
        }
        #expect(Self.bandRefusal(manifest, band: manifest.shapes.count)
                == .shape(band: manifest.shapes.count, reason: "band"))
        #expect(Self.bandRefusal(manifest, band: -1) == .shape(band: -1, reason: "band"))
    }

    /// Band 0 with moves 30 … 30 (beyond the 2 × 3 board's largest distance 12) and one attempt: the first generated
    /// level (global index 2) is exhausted with one "noCandidate", the shared filler's counts passed through unchanged.
    @Test func unfillableBandReportsTheFillerCounts() {
        let standard: SpireCurriculumManifest = SpireCurriculumManifest.standard
        guard let first = standard.shapes.first else {
            Issue.record("no shapes")
            return
        }
        let impossible: SpireBandShape = SpireBandShape(
            name: first.name, rows: first.rows, columns: first.columns, heights: first.heights, kinds: first.kinds,
            beams: first.beams, rowsOnly: first.rowsOnly, rocks: first.rocks, fixed: first.fixed, spare: first.spare,
            moves: 30...30, slack: first.slack, attempts: 1)
        var shapes: [SpireBandShape] = standard.shapes
        shapes[0] = impossible
        let manifest: SpireCurriculumManifest
        do {
            manifest = try SpireCurriculumManifest(id: standard.id, seed: standard.seed, shapes: shapes,
                                                   authored: standard.authored)
        } catch {
            Issue.record("manifest refused: \(error)")
            return
        }
        #expect(Self.bandRefusal(manifest, band: 0) == .exhausted(band: 0, level: 2, rejections: ["noCandidate": 1]))
    }

    /// The refusal of `compileBand`, or nil when the band compiles.
    static func bandRefusal(_ manifest: SpireCurriculumManifest, band: Int) -> SpireCurriculumError? {
        do {
            _ = try Compiler.compileBand(manifest, band: band)
            return nil
        } catch {
            return error
        }
    }
}
