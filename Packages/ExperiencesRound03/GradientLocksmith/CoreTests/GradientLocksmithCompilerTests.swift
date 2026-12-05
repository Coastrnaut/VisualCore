// GradientLocksmithCompilerTests — feature R03-G06-03 T-R03G0603-010 (agent B) (FR-R03G0603-001 … 009, 011, 012;
// SC-R03G0603-001 … 003, 005, 007; clarifications 2 … 4 and second-pass clarifications 1, 2, 4; research D2, D3,
// D8, D9; spec §Counterexamples 1 … 3; contracts/curriculum.md). The compiler's pieces on fixed and seeded inputs,
// never the full catalog (the curriculum tests compile that, one band per case):
// - construction: 8 fixed recipes (S 4 one pin forward and backward; S 5 two free wheels; S 6 a geared wheel with and
//   against its driver; S 7 a two-link chain of both signs; S 8 a fixed ring and a geared outer wheel; S 9 six wheels)
//   give exactly their paintings, kinds, drivers, signs, starts and pins (pins with the target's δ, starts the target
//   turned back along the gear train, both also pinned for three recipes); the level's own refusals pass through;
// - generation: 20 seeded draws per standard band shape stay inside the shape (sectors, wheel count, free, geared and
//   fixed-ring counts, drivers nearer the core and not fixed, chain depth, signs, pins), paintings aperiodic with
//   neighbouring sectors different, distinct hues at every seam place of the target, pins sorted with the target's δ
//   and none on a fixed–fixed seam, the target a board that the judgement opens, Σ|turn| of the free wheels inside the
//   shape's moves; the same seed gives the same recipe and state;
// - repair (spec counterexample 1, research D3): a band-2 lock whose two pins sit on seam 0 opens 4 ways (free wheel 2
//   anywhere its seam shows no equal hues); the competitor (1, 0) gets a pin on seam 1 and the lock is unique after one
//   round; a competitor equal to the target, a competitor of another size and the pin maximum give nil, and the lock
//   is then rejected `ambiguous`;
// - acceptance: the fixed recipes are accepted with their exact turns and a contrast that closes the lock; targetFails
//   (a closed target, a target out of step with its gear, a short target, a lock no setting opens), ambiguous,
//   outOfBand (a band-4 start one turn from the target, spec counterexample 3), overBudget; `trivial`, `unsolvable`
//   and `noContrast` cannot follow the level's start check, the target check and the uniqueness check, shown on the
//   levels that would give them; every accepted level's certificate re-checks to 1 with
//   `GradientLocksmithReplay.verifyCertificate` and an in-test brute force over every free setting (odometer order,
//   `prefixOffsets` and the public judgement, at most 4,096 settings) finds exactly the witness target; seeded band 0
//   and 1 candidates that pass every check pass the same brute force; seen keys give `duplicate`;
// - geometry key (spec counterexample 2): equal for levels differing only in id, budget and starts, for the twin with
//   every painting and pin turned by one spoke and for the twin with every hue plus 1; different when a pin moves;
//   ideas: the contract's idea-use rules on one level per idea, the introduction bands and `untaught`;
// - the variety specification (research D8), a band outside the manifest and an unfillable band (moves 30 … 30 in
//   band 0, one attempt) refused with the shared filler's counts.
// Every fixed lock's openings, witness turns, contrast and ideas were derived with an independent model of the
// R03-G06-01/02 rules (shown hue hues[w][(p − r_w) mod S], pins by δ, unpinned seam places distinct, the solver's
// choice of fewest turns) before they were written here. Explicit types, plain loops, no nested closures.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import GradientLocksmithCore

@Suite struct GradientLocksmithCompilerTests {
    typealias Compiler = GradientLocksmithCompiler
    typealias Level = GradientLocksmithLevel

    /// The fixed seed of the seeded draws.
    static let seed: UInt64 = 0x5230_3347_3036_0300
    /// Seeded generate draws per band shape.
    static let drawsPerShape: Int = 20
    /// Seeded attempts per band when looking for accepted candidates.
    static let acceptAttempts: Int = 60
    /// The largest free-setting count the brute force enumerates.
    static let bruteCap: Int = 4_096
    /// Wheel kinds, short.
    static let x: WheelKind = .fixed
    static let f: WheelKind = .free
    static let g: WheelKind = .geared
    /// Every rejection key of the compiler.
    static let keys: Set<String> = ["noCandidate", "invalidLevel", "targetFails", "trivial", "unsolvable", "undecided",
                                    "uncertified", "ambiguous", "outOfBand", "overBudget", "noContrast", "unverified",
                                    "duplicate", "untaught"]

    // MARK: Builders

    /// The hue `paintings[wheel]` shows at `spoke` under `offsets` (hues[w][(p − r_w) mod S]).
    static func hue(_ paintings: [[Int]], _ sectors: Int, _ offsets: [Int], _ wheel: Int, _ spoke: Int) -> Int {
        let sector: Int = ((spoke - offsets[wheel]) % sectors + sectors) % sectors
        return paintings[wheel][sector]
    }

    /// The outer − inner hue difference (0 … 11) at seam place (`seam`, `spoke`) under `offsets`.
    static func delta(_ paintings: [[Int]], _ sectors: Int, _ offsets: [Int], _ seam: Int, _ spoke: Int) -> Int {
        let inner: Int = hue(paintings, sectors, offsets, seam, spoke)
        let outer: Int = hue(paintings, sectors, offsets, seam + 1, spoke)
        return ((outer - inner) % 12 + 12) % 12
    }

    /// A recipe: pins at `places` ([seam, spoke], any order) with the target's δ, sorted by (seam, spoke); the start
    /// is the target turned back by `turns` (one per free wheel in wheel order), each geared wheel following its
    /// driver by its sign, fixed wheels 0.
    static func recipe(_ sectors: Int, _ paintings: [[Int]], _ kinds: [WheelKind], drivers: [Int?], signs: [Int?],
                       target: [Int], places: [[Int]], turns: [Int], slack: Int = 3) -> LockRecipe {
        var sorted: [[Int]] = places
        sorted.sort { (a: [Int], b: [Int]) -> Bool in a[0] != b[0] ? a[0] < b[0] : a[1] < b[1] }
        var pins: [LockPin] = []
        for place in sorted {
            pins.append(LockPin(seam: place[0], spoke: place[1],
                                delta: delta(paintings, sectors, target, place[0], place[1])))
        }
        var displacement: [Int] = Array(repeating: 0, count: kinds.count)
        var position: Int = 0
        for wheel in 0..<kinds.count where kinds[wheel] == .free {
            displacement[wheel] = -turns[position]
            position += 1
        }
        for wheel in 0..<kinds.count where kinds[wheel] == .geared {
            displacement[wheel] = (signs[wheel] ?? 1) * displacement[drivers[wheel] ?? 0]
        }
        var start: [Int] = []
        for wheel in 0..<kinds.count {
            start.append(((target[wheel] + displacement[wheel]) % sectors + sectors) % sectors)
        }
        return LockRecipe(sectors: sectors, paintings: paintings, kinds: kinds, drivers: drivers, signs: signs,
                          target: target, pins: pins, start: start, slack: slack, idea: nil, note: nil)
    }

    /// `recipe` with other start offsets.
    static func withStart(_ recipe: LockRecipe, _ start: [Int]) -> LockRecipe {
        LockRecipe(sectors: recipe.sectors, paintings: recipe.paintings, kinds: recipe.kinds, drivers: recipe.drivers,
                   signs: recipe.signs, target: recipe.target, pins: recipe.pins, start: start, slack: recipe.slack,
                   idea: recipe.idea, note: recipe.note)
    }

    /// `recipe` with other target offsets.
    static func withTarget(_ recipe: LockRecipe, _ target: [Int]) -> LockRecipe {
        LockRecipe(sectors: recipe.sectors, paintings: recipe.paintings, kinds: recipe.kinds, drivers: recipe.drivers,
                   signs: recipe.signs, target: target, pins: recipe.pins, start: recipe.start, slack: recipe.slack,
                   idea: recipe.idea, note: recipe.note)
    }

    /// `recipe` with other pins.
    static func withPins(_ recipe: LockRecipe, _ pins: [LockPin]) -> LockRecipe {
        LockRecipe(sectors: recipe.sectors, paintings: recipe.paintings, kinds: recipe.kinds, drivers: recipe.drivers,
                   signs: recipe.signs, target: recipe.target, pins: pins, start: recipe.start, slack: recipe.slack,
                   idea: recipe.idea, note: recipe.note)
    }

    /// `recipe` with other paintings.
    static func withPaintings(_ recipe: LockRecipe, _ paintings: [[Int]]) -> LockRecipe {
        LockRecipe(sectors: recipe.sectors, paintings: paintings, kinds: recipe.kinds, drivers: recipe.drivers,
                   signs: recipe.signs, target: recipe.target, pins: recipe.pins, start: recipe.start,
                   slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }

    /// Witness turns from [wheel, direction] rows.
    static func moves(_ rows: [[Int]]) -> [LockMove] {
        var result: [LockMove] = []
        for row in rows { result.append(LockMove(wheel: row[0], direction: row[1])) }
        return result
    }

    // MARK: Fixed recipes (offsets in wheel order, the core first)

    /// S 4, core and one free wheel, one pin (0, 2) δ 9. Of the 4 settings only offset 2 opens (the others either miss
    /// the pin or show one hue on an unpinned place). Start 1: one turn forward.
    static func onePin() -> LockRecipe {
        recipe(4, [[6, 7, 0, 5], [9, 8, 7, 4]], [x, f], drivers: [nil, nil], signs: [nil, nil], target: [0, 2],
               places: [[0, 2]], turns: [1])
    }

    /// ``onePin()`` from start 3: one turn backward (−1).
    static func turnBack() -> LockRecipe {
        recipe(4, [[6, 7, 0, 5], [9, 8, 7, 4]], [x, f], drivers: [nil, nil], signs: [nil, nil], target: [0, 2],
               places: [[0, 2]], turns: [-1])
    }

    /// The paintings of the S 5 locks (core, free, free).
    static let fivePaintings: [[Int]] = [[6, 7, 0, 5, 10], [8, 7, 4, 8, 5], [10, 3, 10, 2, 5]]

    /// S 5, two free wheels, pins (0, 0) δ 11 and (1, 4) δ 7: only (1, 3) of the 25 free settings opens. Start
    /// (0, 0, 1): 1 + 2 turns forward.
    static func two() -> LockRecipe {
        recipe(5, fivePaintings, [x, f, f], drivers: [nil, nil, nil], signs: [nil, nil, nil], target: [0, 1, 3],
               places: [[0, 0], [1, 4]], turns: [1, 2])
    }

    /// The paintings of the S 6 geared locks (core, free, geared on 1, free).
    static let sixPaintings: [[Int]] = [[6, 7, 0, 5, 9, 8], [7, 4, 8, 5, 11, 3], [9, 2, 5, 2, 1, 6],
                                        [9, 11, 2, 5, 1, 2]]

    /// S 6, wheel 2 geared on wheel 1 with sign `sign`, one pin (0, 1) δ 8: only free setting (2, 1) opens (36
    /// settings). Start: wheel 1 one turn and wheel 3 two turns back; wheel 2 follows wheel 1 (start (0, 1, 3, 5) for
    /// +1, (0, 1, 5, 5) for −1).
    static func geared(sign: Int) -> LockRecipe {
        recipe(6, sixPaintings, [x, f, g, f], drivers: [nil, nil, 1, nil], signs: [nil, nil, sign, nil],
               target: [0, 2, 4, 1], places: [[0, 1]], turns: [1, 2])
    }

    /// The paintings of the S 7 chain lock.
    static let sevenPaintings: [[Int]] = [[6, 7, 0, 5, 9, 7, 8], [4, 8, 5, 11, 3, 10, 3], [4, 2, 1, 11, 5, 10, 2],
                                          [4, 1, 3, 7, 9, 10, 1], [6, 8, 5, 11, 4, 9, 10]]

    /// S 7, wheel 2 geared on 1 (+1), wheel 3 geared on 2 (−1, a chain), wheel 4 free; pins (2, 6) δ 7 and (3, 5) δ 1:
    /// only free setting (3, 4) of 49 opens. `turns` per free wheel (default 2 and 2: start (0, 1, 3, 4, 2)).
    static func chain(turns: [Int] = [2, 2]) -> LockRecipe {
        recipe(7, sevenPaintings, [x, f, g, g, f], drivers: [nil, nil, 1, 2, nil], signs: [nil, nil, 1, -1, nil],
               target: [0, 3, 5, 2, 4], places: [[2, 6], [3, 5]], turns: turns)
    }

    /// S 8, wheel 2 a fixed ring, wheel 4 geared on 3 (+1); 6 pins: only free setting (5, 2) of 64 opens. Start
    /// (0, 3, 0, 0, 4).
    static func fixedRing() -> LockRecipe {
        recipe(8, [[6, 7, 0, 5, 9, 7, 6, 4], [8, 5, 11, 3, 10, 3, 6, 2], [1, 11, 5, 10, 11, 2, 6, 2],
                   [1, 6, 8, 10, 1, 7, 8, 6], [10, 3, 10, 8, 9, 10, 4, 0]],
               [x, f, x, f, g], drivers: [nil, nil, nil, nil, 3], signs: [nil, nil, nil, nil, 1],
               target: [0, 5, 0, 2, 6], places: [[0, 4], [0, 5], [1, 3], [1, 5], [2, 1], [3, 5]], turns: [2, 2])
    }

    /// S 9, six wheels: wheel 2 geared on 1 (−1), wheel 5 geared on 4 (+1), free wheels 1, 3 and 4; 6 pins: only
    /// free setting (4, 1, 5) of 729 opens. Start (0, 2, 0, 8, 4, 7): 2 + 2 + 1 turns forward.
    static func big() -> LockRecipe {
        recipe(9, [[6, 7, 0, 5, 9, 7, 6, 4, 9], [5, 11, 3, 10, 2, 5, 2, 3, 11], [4, 10, 11, 3, 5, 1, 2, 6, 10],
                   [9, 1, 6, 8, 5, 11, 3, 9, 7], [8, 9, 5, 0, 10, 0, 3, 8, 11], [11, 0, 10, 8, 5, 3, 6, 1, 4]],
               [x, f, g, f, f, g], drivers: [nil, nil, 1, nil, nil, 4], signs: [nil, nil, -1, nil, nil, 1],
               target: [0, 4, 7, 1, 5, 8], places: [[0, 1], [0, 8], [1, 2], [2, 6], [3, 3], [4, 1]],
               turns: [2, 2, 1])
    }

    /// Spec counterexample 1: ``two()``'s paintings with both pins on seam 0, (0, 0) δ 11 and (0, 2) δ 7. Seam 0 fixes
    /// wheel 1 at 1; wheel 2 is free on seam 1 wherever it shows no equal hues: free settings (1, 0), (1, 2), (1, 3)
    /// and (1, 4) open. The first competitor (1, 0) differs from the target (1, 3) first at seam place (1, 1), where
    /// the target shows δ 6: one repair pin (1, 1) δ 6 leaves only (1, 3).
    static func seamZero() -> LockRecipe {
        recipe(5, fivePaintings, [x, f, f], drivers: [nil, nil, nil], signs: [nil, nil, nil], target: [0, 1, 3],
               places: [[0, 0], [0, 2]], turns: [1, 2])
    }

    /// One accepted fixture: its recipe, witness turns and the ideas its level uses.
    struct Fixture {
        let name: String
        let recipe: LockRecipe
        let turns: [LockMove]
        let ideas: Set<LockIdea>
    }

    /// The 8 accepted fixtures.
    static func fixtures() -> [Fixture] {
        var result: [Fixture] = []
        result.append(Fixture(name: "onePin", recipe: onePin(), turns: moves([[1, 1]]), ideas: [.onePin]))
        result.append(Fixture(name: "turnBack", recipe: turnBack(), turns: moves([[1, -1]]),
                              ideas: [.onePin, .turnBack]))
        result.append(Fixture(name: "two", recipe: two(), turns: moves([[1, 1], [2, 1], [2, 1]]),
                              ideas: [.onePin, .twoWheels, .outerSeam]))
        result.append(Fixture(name: "gearWith", recipe: geared(sign: 1), turns: moves([[1, 1], [3, 1], [3, 1]]),
                              ideas: [.onePin, .twoWheels, .gearWith]))
        result.append(Fixture(name: "gearAgainst", recipe: geared(sign: -1), turns: moves([[1, 1], [3, 1], [3, 1]]),
                              ideas: [.onePin, .twoWheels, .gearAgainst]))
        result.append(Fixture(name: "chain", recipe: chain(), turns: moves([[1, 1], [1, 1], [4, 1], [4, 1]]),
                              ideas: [.onePin, .twoWheels, .outerSeam, .gearWith, .gearAgainst, .chain]))
        result.append(Fixture(name: "fixedRing", recipe: fixedRing(), turns: moves([[1, 1], [1, 1], [3, 1], [3, 1]]),
                              ideas: [.onePin, .twoWheels, .outerSeam, .gearWith, .fixedRing]))
        result.append(Fixture(name: "big", recipe: big(), turns: moves([[1, 1], [1, 1], [3, 1], [3, 1], [4, 1]]),
                              ideas: [.onePin, .twoWheels, .outerSeam, .gearWith, .gearAgainst, .bigLock]))
        return result
    }

    // MARK: Helpers

    /// The level of `recipe` with id "gl-test" and `budget`, or nil (recorded as an issue).
    static func build(_ recipe: LockRecipe, budget: Int = 60) -> Level? {
        do {
            return try Compiler.level(from: recipe, id: "gl-test", budget: budget)
        } catch {
            Issue.record("recipe refused: \(error)")
            return nil
        }
    }

    /// The level refusal of `recipe`, or nil when it is accepted.
    static func refusal(_ recipe: LockRecipe) -> GradientLocksmithError? {
        do {
            _ = try Compiler.level(from: recipe, id: "gl-test", budget: 60)
            return nil
        } catch {
            return error
        }
    }

    /// "accepted" or the rejection key of `recipe` at budget 60 with `moves` and `slack`.
    static func outcome(_ recipe: LockRecipe, moves: ClosedRange<Int> = 1...60, slack: Int = 3) -> String {
        guard let level = build(recipe) else { return "refused" }
        switch Compiler.accept(level, target: LockOffsets(wheels: recipe.target), moves: moves, slack: slack) {
        case .success: return "accepted"
        case .failure(let rejection): return rejection.reason
        }
    }

    /// The accepted witness of `recipe` on `level` with moves 1 … 60 and slack 3, or nil (recorded as an issue).
    static func acceptedWitness(_ recipe: LockRecipe, level: Level) -> LockWitness? {
        switch Compiler.accept(level, target: LockOffsets(wheels: recipe.target), moves: 1...60, slack: 3) {
        case .success(let witness): return witness
        case .failure(let rejection):
            Issue.record("fixture rejected: \(rejection.reason)")
            return nil
        }
    }

    /// Every free setting of `level` (odometer order, the last free wheel fastest, values 0 … S − 1) whose offsets
    /// (`prefixOffsets`) the public judgement opens; nil above ``bruteCap`` settings.
    static func bruteSolutions(_ level: Level) -> [[Int]]? {
        let free: [Int] = level.freeWheels
        var total: Int = 1
        for _ in free {
            total *= level.sectors
            if total > bruteCap { return nil }
        }
        let puzzle: GradientLocksmithPuzzle = GradientLocksmithPuzzle(level: level)
        var values: [Int] = Array(repeating: 0, count: free.count)
        var result: [[Int]] = []
        for _ in 0..<total {
            let offsets: LockOffsets = GradientLocksmithLock.prefixOffsets(level, free: values).offsets
            if puzzle.isSolved(offsets) { result.append(values) }
            var position: Int = free.count - 1
            while position >= 0 {
                values[position] += 1
                if values[position] < level.sectors { break }
                values[position] = 0
                position -= 1
            }
        }
        return result
    }

    /// The free-wheel offsets of `offsets` in wheel order.
    static func freeValues(_ level: Level, _ offsets: [Int]) -> [Int] {
        var result: [Int] = []
        for wheel in level.freeWheels where wheel < offsets.count { result.append(offsets[wheel]) }
        return result
    }

    /// The turn count from the level's start to `target`: Σ `RingTurns.distance` over the free wheels.
    static func distance(_ level: Level, to target: LockOffsets) -> Int {
        var sum: Int = 0
        for wheel in level.freeWheels where wheel < target.wheels.count {
            sum += RingTurns.distance(from: level.wheels[wheel].start, to: target.wheels[wheel],
                                      count: level.sectors)
        }
        return sum
    }

    /// An accepted witness: unique, its turn count the ring distance, it replays, its contrast closes the lock with
    /// the reported reason, its certificate re-checks to 1 and the brute force (when small enough) finds exactly its
    /// target.
    static func confirmAccepted(_ level: Level, witness: LockWitness) {
        #expect(witness.openingSettings == 1)
        #expect(witness.turnCount == distance(level, to: witness.target))
        #expect(GradientLocksmithReplay.verify(level, witness: witness))
        let puzzle: GradientLocksmithPuzzle = GradientLocksmithPuzzle(level: level)
        if let contrast = witness.contrast {
            if let moved = puzzle.apply(contrast.move, to: witness.target) {
                #expect(GradientLocksmithLock.judge(level, offsets: moved).reason == contrast.reason)
            } else {
                Issue.record("contrast move refused")
            }
        } else {
            Issue.record("accepted without a contrast")
        }
        if let certificate = witness.certificate {
            do {
                let proven: Int = try GradientLocksmithReplay.verifyCertificate(level, certificate)
                #expect(proven == 1)
            } catch {
                Issue.record("certificate refused: \(error)")
            }
        } else {
            Issue.record("accepted without a certificate")
        }
        if let solutions = bruteSolutions(level) {
            let expected: [[Int]] = [freeValues(level, witness.target.wheels)]
            #expect(solutions == expected)
        }
    }

    // MARK: Construction

    @Test func constructionGivesTheRecipeExactly() {
        var recipes: [LockRecipe] = []
        for fixture in Self.fixtures() { recipes.append(fixture.recipe) }
        recipes.append(Self.seamZero())
        for recipe in recipes {
            guard let level = Self.build(recipe, budget: 17) else { continue }
            #expect(level.id == "gl-test" && level.budget == 17)
            #expect(level.sectors == recipe.sectors)
            #expect(level.wheels.count == recipe.paintings.count)
            #expect(level.pins == recipe.pins)
            for index in 0..<min(level.wheels.count, recipe.paintings.count) {
                let wheel: LockWheel = level.wheels[index]
                var hues: [Int] = []
                for hue in wheel.hues { hues.append(hue.rawValue) }
                #expect(hues == recipe.paintings[index])
                #expect(wheel.kind == recipe.kinds[index])
                #expect(wheel.driver == recipe.drivers[index])
                #expect(wheel.sign == recipe.signs[index])
                #expect(wheel.start == recipe.start[index])
            }
            // The target opens and is a board (the start is the target turned back along the gear train).
            let puzzle: GradientLocksmithPuzzle = GradientLocksmithPuzzle(level: level)
            let target: LockOffsets = LockOffsets(wheels: recipe.target)
            #expect(puzzle.isBoard(target))
            #expect(puzzle.isSolved(target))
        }
        // Pins and starts pinned by hand for three recipes (the builder's δ and start rules cross-checked).
        let one: LockRecipe = Self.onePin()
        #expect(one.pins == [LockPin(seam: 0, spoke: 2, delta: 9)] && one.start == [0, 1])
        #expect(Self.turnBack().start == [0, 3])
        let two: LockRecipe = Self.two()
        #expect(two.pins == [LockPin(seam: 0, spoke: 0, delta: 11), LockPin(seam: 1, spoke: 4, delta: 7)])
        #expect(two.start == [0, 0, 1])
        #expect(Self.geared(sign: 1).start == [0, 1, 3, 5])
        #expect(Self.geared(sign: -1).start == [0, 1, 5, 5])
        #expect(Self.chain().start == [0, 1, 3, 4, 2])
        #expect(Self.fixedRing().start == [0, 3, 0, 0, 4])
        let big: LockRecipe = Self.big()
        let bigPins: [LockPin] = [LockPin(seam: 0, spoke: 1, delta: 7), LockPin(seam: 0, spoke: 8, delta: 5),
                                  LockPin(seam: 1, spoke: 2, delta: 2), LockPin(seam: 2, spoke: 6, delta: 1),
                                  LockPin(seam: 3, spoke: 3, delta: 2), LockPin(seam: 4, spoke: 1, delta: 10)]
        #expect(big.pins == bigPins)
        #expect(big.start == [0, 2, 0, 8, 4, 7])
    }

    @Test func levelRefusalsPassThrough() {
        let base: LockRecipe = Self.two()
        #expect(Self.refusal(Self.withStart(base, base.target)) == .startSolved)
        let short: LockRecipe = Self.withStart(base, [0, 0])
        #expect(Self.refusal(short) == .wheels(2))
        let lone: LockRecipe = Self.withPaintings(base, [[6, 7, 0, 5, 10]])
        #expect(Self.refusal(lone) == .wheels(1))
        let bright: LockRecipe = Self.withPaintings(base, [[6, 7, 0, 5, 10], [8, 7, 12, 8, 5], [10, 3, 10, 2, 5]])
        #expect(Self.refusal(bright) == .wheel(index: 1, reason: "hue"))
        let flat: LockRecipe = Self.withPaintings(base, [[6, 6, 0, 5, 10], [8, 7, 4, 8, 5], [10, 3, 10, 2, 5]])
        #expect(Self.refusal(flat) == .wheel(index: 0, reason: "neighbours"))
        let unordered: LockRecipe = Self.withPins(base, [LockPin(seam: 1, spoke: 4, delta: 7),
                                                         LockPin(seam: 0, spoke: 0, delta: 11)])
        #expect(Self.refusal(unordered) == .pin(index: 1, reason: "order"))
    }

    // MARK: Generation

    @Test(arguments: 0..<5) func generationStaysInsideEachShape(_ band: Int) {
        let shapes: [LockBandShape] = LockCurriculumManifest.standard.shapes
        guard band < shapes.count else {
            Issue.record("no band \(band)")
            return
        }
        let shape: LockBandShape = shapes[band]
        var produced: Int = 0
        var judged: Int = 0
        for draw in 0..<Self.drawsPerShape {
            let index: UInt64 = UInt64(band * 1_000 + draw)
            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed, index: index))
            guard let recipe = Compiler.generate(shape, random: &random) else { continue }
            produced += 1
            if Self.checkInside(recipe, shape: shape) { judged += 1 }
        }
        #expect(produced >= 3, "band \(band) produced \(produced) of \(Self.drawsPerShape)")
        #expect(judged >= 1, "band \(band) judged \(judged)")
    }

    /// Checks one generated recipe against its shape; true when its level was built and its target judged open (false
    /// only when the drawn start happens to open, which the level refuses as `startSolved`).
    static func checkInside(_ recipe: LockRecipe, shape: LockBandShape) -> Bool {
        let sectors: Int = recipe.sectors
        let count: Int = shape.wheels
        #expect(shape.sectors.contains(sectors))
        #expect(recipe.slack == shape.slack && recipe.idea == nil && recipe.note == nil)
        guard recipe.paintings.count == count, recipe.kinds.count == count, recipe.drivers.count == count,
              recipe.signs.count == count, recipe.target.count == count, recipe.start.count == count else {
            Issue.record("wheel arrays of another length than \(count)")
            return false
        }
        #expect(recipe.kinds[0] == .fixed)
        checkKinds(recipe, shape: shape)
        for wheel in 0..<count {
            let painting: [Int] = recipe.paintings[wheel]
            #expect(painting.count == sectors)
            guard painting.count == sectors else { return false }
            for sector in 0..<sectors {
                #expect(painting[sector] >= 0 && painting[sector] <= 11)
                #expect(painting[sector] != painting[(sector + 1) % sectors])
            }
            #expect(!Compiler.isPeriodic(painting))
            #expect(recipe.target[wheel] >= 0 && recipe.target[wheel] < sectors)
            if recipe.kinds[wheel] == .fixed { #expect(recipe.target[wheel] == 0 && recipe.start[wheel] == 0) }
        }
        for seam in 0..<(count - 1) {
            for spoke in 0..<sectors {
                let inner: Int = hue(recipe.paintings, sectors, recipe.target, seam, spoke)
                let outer: Int = hue(recipe.paintings, sectors, recipe.target, seam + 1, spoke)
                #expect(inner != outer, "seam \(seam) spoke \(spoke)")
            }
        }
        #expect(shape.pins.contains(recipe.pins.count))
        for index in 0..<recipe.pins.count {
            let pin: LockPin = recipe.pins[index]
            #expect(pin.seam >= 0 && pin.seam < count - 1 && pin.spoke >= 0 && pin.spoke < sectors)
            guard pin.seam >= 0, pin.seam < count - 1, pin.spoke >= 0, pin.spoke < sectors else { continue }
            #expect(!(recipe.kinds[pin.seam] == .fixed && recipe.kinds[pin.seam + 1] == .fixed))
            #expect(pin.delta == delta(recipe.paintings, sectors, recipe.target, pin.seam, pin.spoke))
            if index > 0 { #expect(Compiler.pinOrder(recipe.pins[index - 1], pin)) }
        }
        var turns: Int = 0
        for wheel in 0..<count where recipe.kinds[wheel] == .free {
            turns += RingTurns.distance(from: recipe.start[wheel], to: recipe.target[wheel], count: sectors)
        }
        #expect(shape.moves.contains(turns))
        do {
            let level: Level = try Compiler.level(from: recipe, id: "gl-test", budget: 60)
            let puzzle: GradientLocksmithPuzzle = GradientLocksmithPuzzle(level: level)
            let target: LockOffsets = LockOffsets(wheels: recipe.target)
            #expect(puzzle.isBoard(target))
            #expect(puzzle.isSolved(target))
            return true
        } catch {
            #expect(error == .startSolved)
            return false
        }
    }

    /// The kind counts, drivers, signs and chain depths of a generated recipe against its shape.
    static func checkKinds(_ recipe: LockRecipe, shape: LockBandShape) {
        var free: Int = 0
        var geared: Int = 0
        var rings: Int = 0
        for wheel in 0..<recipe.kinds.count {
            switch recipe.kinds[wheel] {
            case .free:
                free += 1
                #expect(recipe.drivers[wheel] == nil && recipe.signs[wheel] == nil)
            case .fixed:
                if wheel > 0 { rings += 1 }
                #expect(recipe.drivers[wheel] == nil && recipe.signs[wheel] == nil)
            case .geared:
                geared += 1
                let sign: Int = recipe.signs[wheel] ?? 0
                #expect(sign == 1 || sign == -1)
                guard let driver = recipe.drivers[wheel], driver >= 1, driver < wheel else {
                    Issue.record("geared wheel \(wheel) without a nearer driver")
                    continue
                }
                #expect(recipe.kinds[driver] != .fixed)
                var depth: Int = 1
                var link: Int = driver
                while recipe.kinds[link] == .geared, let next = recipe.drivers[link], next < link {
                    depth += 1
                    link = next
                }
                #expect(depth <= shape.chain, "chain depth \(depth)")
            }
        }
        #expect(shape.free.contains(free) && shape.geared.contains(geared) && shape.fixedRings.contains(rings))
    }

    @Test func generationIsDeterministic() {
        let shapes: [LockBandShape] = LockCurriculumManifest.standard.shapes
        for band in 0..<shapes.count {
            var compared: Int = 0
            for draw in 0..<Self.drawsPerShape where compared < 2 {
                let seed: UInt64 = SeedDerivation.derive(Self.seed, index: UInt64(5_000 + band * 100 + draw))
                var first: SeededRandom = SeededRandom(seed: seed)
                var second: SeededRandom = SeededRandom(seed: seed)
                let a: LockRecipe? = Compiler.generate(shapes[band], random: &first)
                let b: LockRecipe? = Compiler.generate(shapes[band], random: &second)
                #expect(a == b)
                #expect(first == second)
                if a != nil { compared += 1 }
            }
            #expect(compared >= 1, "band \(band)")
        }
        let tooWide: LockBandShape = LockBandShape(
            name: "wide", sectors: 4...6, wheels: 7, free: 1...1, geared: 0...0, chain: 0, fixedRings: 0...0,
            pins: 1...2, moves: 1...3, slack: 4, attempts: 1)
        var random: SeededRandom = SeededRandom(seed: Self.seed)
        let untouched: SeededRandom = random
        #expect(Compiler.generate(tooWide, random: &random) == nil)
        #expect(random == untouched)
    }

    // MARK: Repair

    @Test func repairPinsTheOuterSeamOfCounterexampleOne() {
        let before: LockRecipe = Self.seamZero()
        guard let level = Self.build(before) else { return }
        let openings: [[Int]] = [[1, 0], [1, 2], [1, 3], [1, 4]]
        #expect(Self.bruteSolutions(level) == openings)
        #expect(Compiler.competitor(before) == [1, 0])
        guard let stepped = Compiler.repair(before, competitor: [1, 0], maxPins: 4) else {
            Issue.record("no repair pin")
            return
        }
        let pins: [LockPin] = [LockPin(seam: 0, spoke: 0, delta: 11), LockPin(seam: 0, spoke: 2, delta: 7),
                               LockPin(seam: 1, spoke: 1, delta: 6)]
        #expect(stepped.pins == pins)
        #expect(stepped.paintings == before.paintings && stepped.kinds == before.kinds)
        #expect(stepped.target == before.target && stepped.start == before.start && stepped.slack == before.slack)
        let repaired: LockRecipe = Compiler.repairRounds(before, maxPins: 4)
        #expect(repaired == stepped)
        #expect(repaired.pins.count - before.pins.count <= Compiler.maxRepairs)
        for pin in repaired.pins where !before.pins.contains(pin) { #expect(pin.seam == 1) }
        guard let fixedLevel = Self.build(repaired) else { return }
        #expect(Self.bruteSolutions(fixedLevel) == [[1, 3]])
        #expect(Self.outcome(repaired, moves: 2...5, slack: 3) == "accepted")
        guard let witness = Self.acceptedWitness(repaired, level: fixedLevel) else { return }
        #expect(witness.turns == Self.moves([[1, 1], [2, 1], [2, 1]]))
        Self.confirmAccepted(fixedLevel, witness: witness)
        #expect(Self.outcome(before) == "ambiguous")
    }

    @Test func repairGivesNilWhenNoPinFits() {
        let before: LockRecipe = Self.seamZero()
        // A competitor equal to the target shows the target's difference at every unpinned place.
        #expect(Compiler.repair(before, competitor: [1, 3], maxPins: 60) == nil)
        // A competitor of another size than the free wheels.
        #expect(Compiler.repair(before, competitor: [1], maxPins: 60) == nil)
        // The band's pin maximum reached: nothing is added and the lock stays ambiguous.
        #expect(Compiler.repair(before, competitor: [1, 0], maxPins: 2) == nil)
        #expect(Compiler.repairRounds(before, maxPins: 2) == before)
        #expect(Self.outcome(Compiler.repairRounds(before, maxPins: 2)) == "ambiguous")
        // A unique recipe has no competitor and is left as it is.
        #expect(Compiler.competitor(Self.two()) == nil)
        #expect(Compiler.repairRounds(Self.two(), maxPins: 4) == Self.two())
    }

    // MARK: Acceptance

    @Test func fixedRecipesAreAcceptedUniqueAndMinimal() {
        for fixture in Self.fixtures() {
            guard let level = Self.build(fixture.recipe),
                  let witness = Self.acceptedWitness(fixture.recipe, level: level) else { continue }
            #expect(witness.turns == fixture.turns, "\(fixture.name)")
            #expect(witness.target == LockOffsets(wheels: fixture.recipe.target), "\(fixture.name)")
            Self.confirmAccepted(level, witness: witness)
        }
    }

    @Test func eachRejectionReason() {
        let base: LockRecipe = Self.two()
        #expect(Self.outcome(base) == "accepted")
        #expect(Self.outcome(base, moves: 3...3) == "accepted")
        #expect(Self.outcome(base, moves: 4...9) == "outOfBand")
        #expect(Self.outcome(base, slack: 57) == "accepted")
        #expect(Self.outcome(base, slack: 58) == "overBudget")
        // A closed target (pin (0, 0) unmet at wheel 1 offset 2), a target out of step with its gear, a short one.
        #expect(Self.outcome(Self.withTarget(base, [0, 2, 3])) == "targetFails")
        #expect(Self.outcome(Self.withTarget(Self.geared(sign: 1), [0, 2, 5, 1])) == "targetFails")
        if let level = Self.build(base) {
            switch Compiler.accept(level, target: LockOffsets(wheels: [0, 1]), moves: 1...60, slack: 3) {
            case .success: Issue.record("a target of 2 offsets was accepted")
            case .failure(let rejection): #expect(rejection.reason == "targetFails")
            }
        }
        #expect(Self.outcome(Self.seamZero()) == "ambiguous")
        // Spec counterexample 3: a band-4 chain lock whose start is one turn from the target.
        let near: LockRecipe = Self.chain(turns: [1, 0])
        #expect(near.start == [0, 2, 4, 3, 4])
        #expect(Self.outcome(near, moves: 4...9) == "outOfBand")
        #expect(Self.outcome(near, moves: 1...9) == "accepted")
        #expect(Self.outcome(Self.chain(), moves: 4...9) == "accepted")
    }

    /// `trivial`, `unsolvable` and `noContrast` stay fail-closed: the level refuses a start that already opens (so the
    /// solve from the level's start is never trivial), a lock that no setting opens fails its target first, and a
    /// unique lock always has a contrast (every fixture has one; see the file header of the compiler).
    @Test func unreachableKeysStayFailClosed() {
        let base: LockRecipe = Self.two()
        #expect(Self.refusal(Self.withStart(base, base.target)) == .startSolved)
        guard let level = Self.build(base) else { return }
        do {
            let fromTarget: LockSolverResult = try GradientLocksmithSolver.solve(
                level, start: LockOffsets(wheels: base.target), budget: Compiler.workBudget)
            if case .trivial(let witness) = fromTarget {
                #expect(witness.turns.isEmpty)
            } else {
                Issue.record("expected trivial, got \(fromTarget)")
            }
        } catch {
            Issue.record("solve refused: \(error)")
        }
        // Pin (1, 4) with δ 8 instead of 7: no free setting opens.
        let closed: LockRecipe = Self.withPins(base, [LockPin(seam: 0, spoke: 0, delta: 11),
                                                      LockPin(seam: 1, spoke: 4, delta: 8)])
        guard let unsolvable = Self.build(closed) else { return }
        #expect(Self.outcome(closed) == "targetFails")
        #expect(Self.bruteSolutions(unsolvable)?.isEmpty == true)
        do {
            let result: LockSolverResult = try GradientLocksmithSolver.solve(unsolvable, start: nil,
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
        let shapes: [LockBandShape] = LockCurriculumManifest.standard.shapes
        var acceptedAll: Int = 0
        for band in 0..<min(2, shapes.count) {
            let shape: LockBandShape = shapes[band]
            var accepted: Int = 0
            for attempt in 0..<Self.acceptAttempts where accepted < 2 {
                let index: UInt64 = UInt64(10_000 + band * 1_000 + attempt)
                var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed, index: index))
                switch Compiler.candidate(shape, band: band, random: &random, seen: []) {
                case .success(let found):
                    let recipe: LockRecipe = found.value.recipe
                    let witness: LockWitness = found.value.witness
                    guard let level = Self.build(recipe) else { continue }
                    accepted += 1
                    #expect(found.order == witness.turnCount)
                    let keyed: Level? = try? Compiler.level(from: recipe, id: Compiler.keyID, budget: 60)
                    #expect(found.fingerprint == keyed?.fingerprint)
                    #expect(found.key == Compiler.geometryKey(level))
                    #expect(shape.moves.contains(witness.turnCount))
                    #expect(witness.turnCount + recipe.slack <= 60)
                    #expect(witness.target == LockOffsets(wheels: recipe.target))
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
        let shape: LockBandShape = LockCurriculumManifest.standard.shapes[band]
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

    /// `recipe` with every painting and pin turned by `turn` spokes: new[(i + turn) mod S] = old[i], each pin's spoke
    /// plus `turn` (mod S), pins sorted again; offsets unchanged.
    static func rotated(_ recipe: LockRecipe, by turn: Int) -> LockRecipe {
        let sectors: Int = recipe.sectors
        var paintings: [[Int]] = []
        for painting in recipe.paintings {
            var turned: [Int] = Array(repeating: 0, count: sectors)
            for index in 0..<sectors { turned[(index + turn) % sectors] = painting[index] }
            paintings.append(turned)
        }
        var pins: [LockPin] = []
        for pin in recipe.pins {
            pins.append(LockPin(seam: pin.seam, spoke: (pin.spoke + turn) % sectors, delta: pin.delta))
        }
        pins.sort(by: Compiler.pinOrder)
        return withPins(withPaintings(recipe, paintings), pins)
    }

    /// `recipe` with every hue plus `shift` (mod 12).
    static func shifted(_ recipe: LockRecipe, by shift: Int) -> LockRecipe {
        var paintings: [[Int]] = []
        for painting in recipe.paintings {
            var moved: [Int] = []
            for hue in painting { moved.append((hue + shift) % 12) }
            paintings.append(moved)
        }
        return withPaintings(recipe, paintings)
    }

    @Test func geometryKeyIgnoresIdBudgetStartsTurnsAndHueShifts() {
        do {
            let a: Level = try Compiler.level(from: Self.two(), id: "gl-a", budget: 60)
            let b: Level = try Compiler.level(from: Self.withStart(Self.two(), [0, 3, 0]), id: "gl-b", budget: 9)
            let turned: Level = try Compiler.level(from: Self.rotated(Self.two(), by: 1), id: "gl-a", budget: 60)
            let brighter: Level = try Compiler.level(from: Self.shifted(Self.two(), by: 1), id: "gl-a", budget: 60)
            let movedPins: [LockPin] = [LockPin(seam: 0, spoke: 0, delta: 11), LockPin(seam: 1, spoke: 3, delta: 7)]
            let moved: Level = try Compiler.level(from: Self.withPins(Self.two(), movedPins), id: "gl-a", budget: 60)
            let key: String = Compiler.geometryKey(a)
            #expect(key.count == 64)
            #expect(a.fingerprint != b.fingerprint)
            #expect(Compiler.geometryKey(b) == key)
            // Spec counterexample 2: the twins have new fingerprints but the same key.
            #expect(turned.fingerprint != a.fingerprint)
            #expect(Compiler.geometryKey(turned) == key)
            #expect(brighter.fingerprint != a.fingerprint)
            #expect(Compiler.geometryKey(brighter) == key)
            #expect(Compiler.geometryKey(moved) != key)
            // The twins are the same puzzle: the same witness turns.
            if let twin = Self.build(Self.rotated(Self.two(), by: 1)),
               let witness = Self.acceptedWitness(Self.rotated(Self.two(), by: 1), level: twin) {
                #expect(witness.turns == Self.moves([[1, 1], [2, 1], [2, 1]]))
            }
            // A turn by S is the identity; turns compose.
            #expect(Self.rotated(Self.two(), by: 5) == Self.two())
            let twice: LockRecipe = Self.rotated(Self.rotated(Self.big(), by: 4), by: 3)
            let twiceLevel: Level = try Compiler.level(from: twice, id: "gl-a", budget: 60)
            let bigLevel: Level = try Compiler.level(from: Self.big(), id: "gl-a", budget: 60)
            #expect(Compiler.geometryKey(twiceLevel) == Compiler.geometryKey(bigLevel))
            #expect(Compiler.geometryKey(twiceLevel) != key)
        } catch {
            Issue.record("recipe refused: \(error)")
        }
    }

    @Test func ideasFollowTheDefinitions() {
        for fixture in Self.fixtures() {
            guard let level = Self.build(fixture.recipe),
                  let witness = Self.acceptedWitness(fixture.recipe, level: level) else { continue }
            let found: Set<LockIdea> = Compiler.ideas(level, witness: witness)
            #expect(found == fixture.ideas, "\(fixture.name)")
            #expect(!found.contains(.practice))
        }
        // Eleven sectors alone make a big lock: S 11, core 0 … 10 and a free wheel 1 … 11 (every place differs by 1);
        // the pin (0, 0) asks for 2, so the start is closed.
        var core: [Int] = []
        var ring: [Int] = []
        for value in 0..<11 {
            core.append(value)
            ring.append(value + 1)
        }
        let eleven: LockRecipe = LockRecipe(sectors: 11, paintings: [core, ring], kinds: [Self.x, Self.f],
                                            drivers: [nil, nil], signs: [nil, nil], target: [0, 1],
                                            pins: [LockPin(seam: 0, spoke: 0, delta: 2)], start: [0, 0], slack: 3,
                                            idea: nil, note: nil)
        guard let level = Self.build(eleven) else { return }
        let still: LockWitness = LockWitness(target: LockOffsets(wheels: [0, 0]), turns: [], changedWheels: 0,
                                             openingSettings: 1, work: 1, contrast: nil, certificate: nil)
        let expected: Set<LockIdea> = [.onePin, .bigLock]
        #expect(Compiler.ideas(level, witness: still) == expected)
        // The witness, not the level, decides turnBack.
        let back: LockWitness = LockWitness(target: LockOffsets(wheels: [0, 0]),
                                            turns: Self.moves([[1, -1]]), changedWheels: 1,
                                            openingSettings: 1, work: 1, contrast: nil, certificate: nil)
        let expectedBack: Set<LockIdea> = [.onePin, .bigLock, .turnBack]
        #expect(Compiler.ideas(level, witness: back) == expectedBack)
    }

    @Test func ideasAreIntroducedBandByBand() {
        let bands: [LockIdea: Int] = [.onePin: 0, .turnBack: 0, .twoWheels: 1, .outerSeam: 1, .gearWith: 2,
                                      .gearAgainst: 2, .fixedRing: 3, .chain: 3, .bigLock: 4, .practice: 4]
        for idea in LockIdea.allCases { #expect(Compiler.introduction(of: idea) == bands[idea]) }
        let outer: Set<LockIdea> = [.onePin, .outerSeam]
        #expect(!Compiler.isTaught(outer, band: 0))
        #expect(Compiler.isTaught(outer, band: 1))
        let geared: Set<LockIdea> = [.onePin, .twoWheels, .gearAgainst]
        #expect(!Compiler.isTaught(geared, band: 1) && Compiler.isTaught(geared, band: 2))
        let chained: Set<LockIdea> = [.onePin, .twoWheels, .outerSeam, .gearWith, .gearAgainst, .chain]
        #expect(!Compiler.isTaught(chained, band: 2) && Compiler.isTaught(chained, band: 3))
        let big: Set<LockIdea> = [.bigLock]
        #expect(!Compiler.isTaught(big, band: 3) && Compiler.isTaught(big, band: 4))
    }

    // MARK: Variety and band refusals

    @Test func varietySpecAndBandRefusals() {
        #expect(Compiler.varietySpec.scope == "r03-g06")
        #expect(Compiler.varietySpec.palettes == ["iris", "opal", "aurora", "nacre", "corona"])
        let manifest: LockCurriculumManifest = LockCurriculumManifest.standard
        let varieties: [LevelVariety] = LevelVarietyPlanner.planCurriculum(
            Compiler.varietySpec, seed: manifest.seed, bands: manifest.shapes.count,
            perBand: LockCurriculumManifest.perBand)
        #expect(varieties.count == manifest.shapes.count * LockCurriculumManifest.perBand)
        for variety in varieties {
            let glow: Double = variety.values["glow"] ?? -1
            let hue: Double = variety.values["hueShift"] ?? -1
            let scale: Double = variety.values["ringScale"] ?? -1
            #expect(glow >= 0.6 && glow <= 1.0)
            #expect(hue >= -0.08 && hue <= 0.08)
            #expect(scale >= 0.85 && scale <= 1.15)
        }
        #expect(Self.bandRefusal(manifest, band: manifest.shapes.count)
                == .shape(band: manifest.shapes.count, reason: "band"))
        #expect(Self.bandRefusal(manifest, band: -1) == .shape(band: -1, reason: "band"))
    }

    /// Band 0 with moves 30 … 30 (beyond 1 · ⌊6 / 2⌋ = 3 turns) and one attempt: the first generated level (global
    /// index 2) is exhausted with one "noCandidate", the shared filler's counts passed through unchanged.
    @Test func unfillableBandReportsTheFillerCounts() {
        let standard: LockCurriculumManifest = LockCurriculumManifest.standard
        guard let first = standard.shapes.first else {
            Issue.record("no shapes")
            return
        }
        let impossible: LockBandShape = LockBandShape(
            name: first.name, sectors: first.sectors, wheels: first.wheels, free: first.free, geared: first.geared,
            chain: first.chain, fixedRings: first.fixedRings, pins: first.pins, moves: 30...30, slack: first.slack,
            attempts: 1)
        var shapes: [LockBandShape] = standard.shapes
        shapes[0] = impossible
        let manifest: LockCurriculumManifest
        do {
            manifest = try LockCurriculumManifest(id: standard.id, seed: standard.seed, shapes: shapes,
                                                  authored: standard.authored)
        } catch {
            Issue.record("manifest refused: \(error)")
            return
        }
        #expect(Self.bandRefusal(manifest, band: 0) == .exhausted(band: 0, level: 2, rejections: ["noCandidate": 1]))
    }

    /// The refusal of `compileBand`, or nil when the band compiles.
    static func bandRefusal(_ manifest: LockCurriculumManifest, band: Int) -> LockCurriculumError? {
        do {
            _ = try Compiler.compileBand(manifest, band: band)
            return nil
        } catch {
            return error
        }
    }
}
