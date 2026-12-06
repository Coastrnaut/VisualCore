// BesselFountainCompilerTests — feature R03-G07-03 T-R03G0703-010 (agent B) (FR-R03G0703-001 … 009, 011, 012;
// SC-R03G0703-001 … 003, 005, 007; clarifications 2 … 4 and second-pass clarifications 1, 2; research D2, D3, D8,
// D9; spec §Counterexamples 1 … 3; contracts/curriculum.md). The compiler's pieces on fixed and seeded inputs, never
// the full catalog (the curriculum tests compile that, one band per case):
// - construction: 7 fixed recipes (band 1 one amplitude slot raised and lowered; band 2 two amplitude slots, with a
//   lid; band 3 a full and a fixed slot; band 4 a binding pump and a trough; band 5 16 rings and 4 slots) give exactly
//   their rings, limit, pump, kinds, modes, start terms, crowns and lids; the level's own refusals pass through;
// - generation: per standard band shape, the first 20 recipes of seeded draws stay inside the shape (rings, slot,
//   adjustable, full, fixed and mode counts, limit, crowns at distinct rings 0 … R − 1 with a nonzero target height,
//   positive when the pump does not bind, windows centred on it with half-widths in steps of 32, lids above the
//   target), with pairwise disjoint adjustable mode lists, nonzero full and fixed target levels, the band's pump rule,
//   a target that is a board the judgement raises and a start whose step count lies in the shape's moves; the same
//   seed gives the same recipe and state;
// - repair (research D3): a band-2 basin whose one crown two settings pass gets a crown on ring 0, the first ring where
//   the competitor (1, −1), (2, +2) differs, and is then unique; a crown already on that ring is replaced; spec
//   counterexample 1 (two amplitude slots of mode 2 at +1 and −1) gives nil and is rejected `ambiguous`;
// - acceptance: the fixed recipes are accepted with their exact steps and contrast; targetFails, ambiguous, outOfBand
//   (a band-4 start one step from the target, spec counterexample 3), overBudget; `trivial` cannot follow the level's
//   start check; every accepted level's certificate re-checks to 1 and an in-test brute force over every setting
//   (odometer order, the public judgement, at most 4,096 settings) finds exactly the witness target; seeded band 0
//   and 1 candidates that pass every check pass the same brute force; seen keys give `duplicate`;
// - geometry key (spec counterexample 2): equal for levels differing only in id and budget and for the twin with its
//   two slots exchanged, different when a crown window moves; ideas: the contract's idea-use rules on one level per
//   idea, the introduction bands;
// - the variety specification (research D8), a band outside the manifest and an unfillable band (moves 30 … 30 in
//   band 0, one attempt) refused with the shared filler's counts.
// Every fixed basin's raising settings, witness steps, contrast and ideas were derived with an independent model of
// the R03-G07-01/02 rules (the pinned drum table, crowns low ≤ h ≤ high, lids h ≥ ceiling, the pump over every slot,
// the solver's step order) before they were written here. Explicit types, plain loops, no nested closures.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import BesselFountainCore

@Suite struct BesselFountainCompilerTests {
    typealias Compiler = BesselFountainCompiler
    typealias Level = BesselFountainLevel

    /// The fixed seed of the seeded draws.
    static let seed: UInt64 = 0x5230_3347_3037_0300
    /// Recipes checked per band shape.
    static let recipesPerShape: Int = 20
    /// The most seeded draws per band shape.
    static let drawLimit: Int = 2_000
    /// Seeded attempts per band when looking for accepted candidates.
    static let acceptAttempts: Int = 60
    /// The largest setting count the brute force enumerates.
    static let bruteCap: Int = 4_096
    /// Slot kinds, short.
    static let x: SlotKind = .fixed
    static let a: SlotKind = .amplitude
    static let f: SlotKind = .full
    /// Every rejection key of the compiler.
    static let keys: Set<String> = ["noCandidate", "invalidLevel", "targetFails", "trivial", "unsolvable", "undecided",
                                    "uncertified", "ambiguous", "outOfBand", "overBudget", "noContrast", "unverified",
                                    "duplicate", "untaught"]

    // MARK: Builders

    /// Terms from [mode, level] rows.
    static func terms(_ rows: [[Int]]) -> [DrumTerm] {
        var result: [DrumTerm] = []
        for row in rows { result.append(DrumTerm(mode: row[0], level: row[1])) }
        return result
    }

    /// Crowns from [ring, low, high] rows.
    static func crowns(_ rows: [[Int]]) -> [FountainCrown] {
        var result: [FountainCrown] = []
        for row in rows { result.append(FountainCrown(ring: row[0], low: row[1], high: row[2])) }
        return result
    }

    /// Lids from [first, last, ceiling] rows.
    static func lids(_ rows: [[Int]]) -> [FountainLid] {
        var result: [FountainLid] = []
        for row in rows { result.append(FountainLid(first: row[0], last: row[1], ceiling: row[2])) }
        return result
    }

    /// Witness steps from [slot, dial (0 mode, 1 level), direction] rows.
    static func moves(_ rows: [[Int]]) -> [FountainMove] {
        var result: [FountainMove] = []
        for row in rows {
            result.append(FountainMove(slot: row[0], dial: row[1] == 0 ? .mode : .level, direction: row[2]))
        }
        return result
    }

    /// A recipe of the given values; idea and note nil.
    static func recipe(_ rings: Int, limit: Int, pump: Int, kinds: [SlotKind], modes: [[Int]], target: [[Int]],
                       start: [[Int]], crowns crownRows: [[Int]], lids lidRows: [[Int]] = [],
                       slack: Int = 3) -> FountainRecipe {
        FountainRecipe(rings: rings, limit: limit, pump: pump, kinds: kinds, modes: modes, target: terms(target),
                       start: terms(start), crowns: crowns(crownRows), lids: lids(lidRows), slack: slack, idea: nil,
                       note: nil)
    }

    /// `recipe` with other start terms.
    static func withStart(_ recipe: FountainRecipe, _ start: [[Int]]) -> FountainRecipe {
        FountainRecipe(rings: recipe.rings, limit: recipe.limit, pump: recipe.pump, kinds: recipe.kinds,
                       modes: recipe.modes, target: recipe.target, start: terms(start), crowns: recipe.crowns,
                       lids: recipe.lids, slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }

    /// `recipe` with other crowns.
    static func withCrowns(_ recipe: FountainRecipe, _ rows: [[Int]]) -> FountainRecipe {
        FountainRecipe(rings: recipe.rings, limit: recipe.limit, pump: recipe.pump, kinds: recipe.kinds,
                       modes: recipe.modes, target: recipe.target, start: recipe.start, crowns: crowns(rows),
                       lids: recipe.lids, slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }

    /// `recipe` with another slack.
    static func withSlack(_ recipe: FountainRecipe, _ slack: Int) -> FountainRecipe {
        FountainRecipe(rings: recipe.rings, limit: recipe.limit, pump: recipe.pump, kinds: recipe.kinds,
                       modes: recipe.modes, target: recipe.target, start: recipe.start, crowns: recipe.crowns,
                       lids: recipe.lids, slack: slack, idea: recipe.idea, note: recipe.note)
    }

    /// A band shape for the repair tests: band 2 of the spec table (8 rings, 2 amplitude slots, limit 2, crowns
    /// `crowns`, half-widths 4 … 12 steps of 32, lids 0 … 1, moves 2 … 5, slack 3).
    static func twoSlotShape(crowns: ClosedRange<Int>) -> FountainBandShape {
        FountainBandShape(name: "two", rings: [8], slots: 2...2, adjustable: 2...2, full: 0...0, modes: 1...1,
                          fixed: 0...0, limit: 2...2, binds: false, crowns: crowns, halfWidth: 4...12, lids: 0...1,
                          moves: 2...5, slack: 3, attempts: 10)
    }

    // MARK: Fixed recipes (heights from the pinned drum table)

    /// Band 1: one amplitude slot of mode 1 at L 1 raised from 0 to +1; one crown on ring 0 at 1,024 ± 128.
    static func one() -> FountainRecipe {
        recipe(8, limit: 1, pump: 1, kinds: [a], modes: [[1]], target: [[1, 1]], start: [[1, 0]],
               crowns: [[0, 896, 1_152]])
    }

    /// Band 1: the same slot at L 2 lowered from +2 to +1.
    static func lower() -> FountainRecipe {
        recipe(8, limit: 2, pump: 2, kinds: [a], modes: [[1]], target: [[1, 1]], start: [[1, 2]],
               crowns: [[0, 896, 1_152]])
    }

    /// Band 2: amplitude slots of modes 1 and 2 at L 2 (pump 4), target (1, +1), (2, −1) (heights 0, 95, 342, 638,
    /// 858, 904, 739, 405, 0) from (1, −1), (2, +1); crowns on rings 0 (0 ± 384) and 2 (342 ± 128): unique.
    static func two() -> FountainRecipe {
        recipe(8, limit: 2, pump: 4, kinds: [a, a], modes: [[1], [2]], target: [[1, 1], [2, -1]],
               start: [[1, -1], [2, 1]], crowns: [[0, -384, 384], [2, 214, 470]])
    }

    /// Band 2: the slots of ``two()`` with one crown on ring 5 (904 ± 128) and a lid over rings 3 … 4 at 986.
    static func lidded() -> FountainRecipe {
        recipe(8, limit: 2, pump: 4, kinds: [a, a], modes: [[1], [2]], target: [[1, 1], [2, -1]],
               start: [[1, -1], [2, 1]], crowns: [[5, 776, 1_032]], lids: [[3, 4, 986]])
    }

    /// Band 3: a full slot of modes 2, 3, an amplitude slot of mode 5 and a fixed slot (4, +1) at L 2 (pump 5 = free),
    /// target (3, +1), (5, −1), (4, +1) (heights 1,024, 976, 296, −713, −518, 418, 350, −207, 0) from (2, −1),
    /// (5, +1), (4, +1); crowns on rings 0, 1 and 5.
    static func modeAndFixed() -> FountainRecipe {
        recipe(8, limit: 2, pump: 5, kinds: [f, a, x], modes: [[2, 3], [5], [4]], target: [[3, 1], [5, -1], [4, 1]],
               start: [[2, -1], [5, 1], [4, 1]], crowns: [[0, 896, 1_152], [1, 720, 1_232], [5, 290, 546]])
    }

    /// Band 4: 12 rings, a full slot of modes 1, 4 and an amplitude slot of mode 2 at L 2 with pump 3 (free 4: it
    /// binds), target (4, +2), (2, −1) (ring 4 at −1,144) from (1, 0), (2, +1); crowns on rings 1, 4 (a trough, high
    /// −1,080) and 7.
    static func binding(start: [[Int]] = [[1, 0], [2, 1]]) -> FountainRecipe {
        recipe(12, limit: 2, pump: 3, kinds: [f, a], modes: [[1, 4], [2]], target: [[4, 2], [2, -1]], start: start,
               crowns: [[1, 547, 675], [4, -1_208, -1_080], [7, 877, 1_005]])
    }

    /// Band 5: 16 rings and 4 slots (full 1, 3; amplitude 2; amplitude 5; fixed (4, −1)) at L 2, pump 7 (free),
    /// target (3, +1), (2, −1), (5, +2), (4, −1) from (1, −1), (2, +1), (5, 0), (4, −1); crowns on rings 0, 1, 8 and
    /// 13 and a lid over rings 2 … 3 at 15 (target heights −81 and −800).
    static func wide() -> FountainRecipe {
        recipe(16, limit: 2, pump: 7, kinds: [f, a, a, x], modes: [[1, 3], [2], [5], [4]],
               target: [[3, 1], [2, -1], [5, 2], [4, -1]], start: [[1, -1], [2, 1], [5, 0], [4, -1]],
               crowns: [[0, 896, 1_152], [1, 564, 820], [8, 109, 365], [13, 878, 1_134]], lids: [[2, 3, 15]])
    }

    /// A fixed recipe with its witness steps, contrast and ideas.
    struct Fixture {
        let name: String
        let recipe: FountainRecipe
        let steps: [FountainMove]
        let contrast: FountainContrast
        let ideas: Set<FountainIdea>
    }

    /// The contrast `move` row with a crown reason on `ring`.
    static func crownContrast(_ row: [Int], ring: Int) -> FountainContrast {
        FountainContrast(move: moves([row])[0], reason: .crownUnmet(ring: ring))
    }

    static func fixtures() -> [Fixture] {
        var result: [Fixture] = []
        result.append(Fixture(name: "one", recipe: one(), steps: moves([[0, 1, 1]]),
                              contrast: crownContrast([0, 1, -1], ring: 0), ideas: [.oneCrown]))
        result.append(Fixture(name: "lower", recipe: lower(), steps: moves([[0, 1, -1]]),
                              contrast: crownContrast([0, 1, 1], ring: 0), ideas: [.oneCrown, .lower]))
        let twoSteps: [FountainMove] = moves([[0, 1, 1], [1, 1, -1], [0, 1, 1], [1, 1, -1]])
        result.append(Fixture(name: "two", recipe: two(), steps: twoSteps,
                              contrast: crownContrast([0, 1, 1], ring: 0), ideas: [.oneCrown, .lower, .twoSlots]))
        result.append(Fixture(name: "lid", recipe: lidded(), steps: twoSteps,
                              contrast: crownContrast([0, 1, 1], ring: 5),
                              ideas: [.oneCrown, .lower, .twoSlots, .lid]))
        result.append(Fixture(name: "modeAndFixed", recipe: modeAndFixed(),
                              steps: moves([[0, 0, 1], [0, 1, 1], [1, 1, -1], [0, 1, 1], [1, 1, -1]]),
                              contrast: crownContrast([0, 0, 1], ring: 5),
                              ideas: [.oneCrown, .lower, .twoSlots, .modeDial, .fixedSlot]))
        result.append(Fixture(name: "binding", recipe: binding(),
                              steps: moves([[0, 0, 1], [1, 1, -1], [0, 1, 1], [0, 1, 1], [1, 1, -1]]),
                              contrast: crownContrast([0, 0, 1], ring: 1),
                              ideas: [.oneCrown, .lower, .twoSlots, .modeDial, .pumpBinds, .trough]))
        result.append(Fixture(name: "wide", recipe: wide(),
                              steps: moves([[0, 0, 1], [0, 1, 1], [1, 1, -1], [0, 1, 1], [1, 1, -1], [2, 1, 1],
                                            [2, 1, 1]]),
                              contrast: crownContrast([0, 0, 1], ring: 8),
                              ideas: [.oneCrown, .lower, .twoSlots, .lid, .modeDial, .fixedSlot, .wideBasin]))
        return result
    }

    // MARK: Helpers

    /// The level of `recipe` with id "bf-test" and `budget`, or nil (recorded as an issue).
    static func build(_ recipe: FountainRecipe, budget: Int = 60) -> Level? {
        do {
            return try Compiler.level(from: recipe, id: "bf-test", budget: budget)
        } catch {
            Issue.record("recipe refused: \(error)")
            return nil
        }
    }

    /// The level refusal of `recipe`, or nil when it is accepted.
    static func refusal(_ recipe: FountainRecipe) -> BesselFountainError? {
        do {
            _ = try Compiler.level(from: recipe, id: "bf-test", budget: 60)
            return nil
        } catch {
            return error
        }
    }

    /// "accepted" or the rejection key of `recipe` at budget 60 with `moves` and its slack.
    static func outcome(_ recipe: FountainRecipe, target: [DrumTerm]? = nil,
                        moves: ClosedRange<Int> = 1...60) -> String {
        guard let level = build(recipe) else { return "refused" }
        let goal: FountainSetting = FountainSetting(slots: target ?? recipe.target)
        switch Compiler.accept(level, target: goal, moves: moves, slack: recipe.slack) {
        case .success: return "accepted"
        case .failure(let rejection): return rejection.reason
        }
    }

    /// The accepted witness of `recipe` on `level` with moves 1 … 60 and its slack, or nil (recorded as an issue).
    static func acceptedWitness(_ recipe: FountainRecipe, level: Level) -> FountainWitness? {
        switch Compiler.accept(level, target: FountainSetting(slots: recipe.target), moves: 1...60,
                               slack: recipe.slack) {
        case .success(let witness): return witness
        case .failure(let rejection):
            Issue.record("fixture rejected: \(rejection.reason)")
            return nil
        }
    }

    /// The domain-index vector of `terms` over the adjustable slots (nil when a term is outside its domain).
    static func vector(_ level: Level, _ terms: [DrumTerm]) -> [Int]? {
        var result: [Int] = []
        for slot in level.adjustableSlots {
            guard slot < terms.count,
                  let index = BesselFountainBasin.domain(level, slot: slot).firstIndex(of: terms[slot]) else {
                return nil
            }
            result.append(index)
        }
        return result
    }

    /// Every setting of `level` (odometer order over the adjustable slots' domains, the last slot fastest; fixed
    /// slots at their term) that is a board and that the public judgement raises, as domain-index vectors; nil above
    /// ``bruteCap`` settings.
    static func bruteSolutions(_ level: Level) -> [[Int]]? {
        let adjustable: [Int] = level.adjustableSlots
        var domains: [[DrumTerm]] = []
        var total: Int = 1
        for slot in adjustable {
            let domain: [DrumTerm] = BesselFountainBasin.domain(level, slot: slot)
            domains.append(domain)
            total *= domain.count
            if total > bruteCap { return nil }
        }
        let puzzle: BesselFountainPuzzle = BesselFountainPuzzle(level: level)
        var values: [Int] = Array(repeating: 0, count: adjustable.count)
        var result: [[Int]] = []
        for _ in 0..<total {
            var slots: [DrumTerm] = level.startSetting.slots
            for position in 0..<adjustable.count { slots[adjustable[position]] = domains[position][values[position]] }
            let setting: FountainSetting = FountainSetting(slots: slots)
            if puzzle.isBoard(setting) && BesselFountainBasin.judge(level, setting: setting).rises {
                result.append(values)
            }
            var position: Int = adjustable.count - 1
            while position >= 0 {
                values[position] += 1
                if values[position] < domains[position].count { break }
                values[position] = 0
                position -= 1
            }
        }
        return result
    }

    /// An accepted witness: unique, its step count the public step count, it replays, its contrast stops the fountain
    /// with the reported reason, its certificate re-checks to 1 and the brute force (when small enough) finds exactly
    /// its target.
    static func confirmAccepted(_ level: Level, witness: FountainWitness) {
        #expect(witness.raisingSettings == 1)
        #expect(BesselFountainSolver.stepCount(level, from: level.startSetting, to: witness.target)
                == witness.stepCount)
        #expect(BesselFountainReplay.verify(level, witness: witness))
        let puzzle: BesselFountainPuzzle = BesselFountainPuzzle(level: level)
        if let contrast = witness.contrast {
            if let moved = puzzle.apply(contrast.move, to: witness.target) {
                #expect(BesselFountainBasin.judge(level, setting: moved).reason == contrast.reason)
            } else {
                Issue.record("contrast move refused")
            }
        } else {
            Issue.record("accepted without a contrast")
        }
        if let certificate = witness.certificate {
            do {
                let proven: Int = try BesselFountainReplay.verifyCertificate(level, certificate)
                #expect(proven == 1)
            } catch {
                Issue.record("certificate refused: \(error)")
            }
        } else {
            Issue.record("accepted without a certificate")
        }
        if let solutions = bruteSolutions(level) {
            let goal: [Int]? = vector(level, witness.target.slots)
            #expect(goal != nil)
            if let goal { #expect(solutions == [goal]) }
        }
    }

    // MARK: Construction

    @Test func constructionGivesTheRecipeExactly() {
        for fixture in Self.fixtures() {
            let recipe: FountainRecipe = fixture.recipe
            guard let level = Self.build(recipe) else { continue }
            #expect(level.id == "bf-test")
            #expect(level.budget == 60)
            #expect(level.rings == recipe.rings, "\(fixture.name)")
            #expect(level.limit == recipe.limit, "\(fixture.name)")
            #expect(level.pump == recipe.pump, "\(fixture.name)")
            #expect(level.slots.count == recipe.kinds.count, "\(fixture.name)")
            for index in 0..<min(level.slots.count, recipe.kinds.count) {
                #expect(level.slots[index].kind == recipe.kinds[index], "\(fixture.name) slot \(index)")
                #expect(level.slots[index].modes == recipe.modes[index], "\(fixture.name) slot \(index)")
            }
            #expect(level.startSetting.slots == recipe.start, "\(fixture.name)")
            #expect(level.crowns == recipe.crowns, "\(fixture.name)")
            #expect(level.lids == recipe.lids, "\(fixture.name)")
            #expect(!level.certifiedImpossible)
        }
    }

    @Test func levelRefusalsPassThrough() {
        let base: FountainRecipe = Self.two()
        let none: FountainRecipe = FountainRecipe(
            rings: 8, limit: 2, pump: 4, kinds: [], modes: [], target: [], start: [], crowns: base.crowns, lids: [],
            slack: 3, idea: nil, note: nil)
        #expect(Self.refusal(none) == .slots(0))
        let shortModes: FountainRecipe = FountainRecipe(
            rings: 8, limit: 2, pump: 4, kinds: base.kinds, modes: [[1]], target: base.target, start: base.start,
            crowns: base.crowns, lids: [], slack: 3, idea: nil, note: nil)
        #expect(Self.refusal(shortModes) == .slots(1))
        let longStart: FountainRecipe = FountainRecipe(
            rings: 8, limit: 2, pump: 4, kinds: base.kinds, modes: base.modes, target: base.target,
            start: Self.terms([[1, 0], [2, 0], [3, 0]]), crowns: base.crowns, lids: [], slack: 3, idea: nil,
            note: nil)
        #expect(Self.refusal(longStart) == .slots(3))
        let tenRings: FountainRecipe = FountainRecipe(
            rings: 10, limit: 2, pump: 4, kinds: base.kinds, modes: base.modes, target: base.target,
            start: base.start, crowns: base.crowns, lids: [], slack: 3, idea: nil, note: nil)
        #expect(Self.refusal(tenRings) == .rings(10))
        // A start that already rises: the level refuses it, so the solver's `trivial` cannot follow.
        #expect(Self.refusal(Self.withStart(Self.one(), [[1, 1]])) == .startRises)
    }

    // MARK: Generation

    @Test(arguments: 0..<5) func generationStaysInsideEachShape(_ band: Int) {
        let shapes: [FountainBandShape] = FountainCurriculumManifest.standard.shapes
        guard band < shapes.count else {
            Issue.record("no band \(band)")
            return
        }
        let shape: FountainBandShape = shapes[band]
        var produced: Int = 0
        var draw: Int = 0
        while produced < Self.recipesPerShape && draw < Self.drawLimit {
            let index: UInt64 = UInt64(band * 10_000 + draw)
            draw += 1
            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed, index: index))
            guard let recipe = Compiler.generate(shape, band: band, random: &random) else { continue }
            produced += 1
            Self.checkInside(recipe, shape: shape)
        }
        #expect(produced == Self.recipesPerShape, "band \(band) produced \(produced) in \(draw) draws")
    }

    /// Checks one generated recipe against its shape (see the file header).
    static func checkInside(_ recipe: FountainRecipe, shape: FountainBandShape) {
        let rings: Int = recipe.rings
        #expect(shape.rings.contains(rings))
        #expect(shape.limit.contains(recipe.limit))
        #expect(recipe.slack == shape.slack && recipe.idea == nil && recipe.note == nil)
        Self.checkSlots(recipe, shape: shape)
        guard let heights = DrumModes.profile(rings: rings, terms: recipe.target) else {
            Issue.record("no profile")
            return
        }
        #expect(shape.crowns.contains(recipe.crowns.count))
        var previous: Int = -1
        for crown in recipe.crowns {
            #expect(crown.ring > previous && crown.ring < rings)
            previous = crown.ring
            let height: Int = heights[max(0, min(crown.ring, rings))]
            #expect(height != 0)
            if !shape.binds { #expect(height > 0) }
            #expect(crown.low <= height && height <= crown.high)
            let bound: Int = BesselFountainLevel.heightBound
            if crown.low > -bound && crown.high < bound {
                let half: Int = height - crown.low
                #expect(crown.high - height == half)
                #expect(half % 32 == 0 && shape.halfWidth.contains(half / 32))
            }
        }
        #expect(shape.lids.contains(recipe.lids.count))
        for lid in recipe.lids {
            let inside: Bool = lid.first >= 0 && lid.first <= lid.last && lid.last < rings
            #expect(inside && lid.last - lid.first <= 2)
            guard inside else { continue }
            var top: Int = Int.min
            for ring in lid.first...lid.last { top = max(top, heights[ring]) }
            #expect(lid.ceiling > top)
            if lid.ceiling < BesselFountainLevel.heightBound {
                let gap: Int = lid.ceiling - top
                #expect(gap % 32 == 0 && gap >= 64 && gap <= 256)
            }
        }
        guard let level = Self.build(recipe) else { return }
        let goal: FountainSetting = FountainSetting(slots: recipe.target)
        #expect(BesselFountainPuzzle(level: level).isBoard(goal))
        #expect(BesselFountainBasin.judge(level, setting: goal).rises)
        #expect(recipe.start != recipe.target)
        if let steps = BesselFountainSolver.stepCount(level, from: level.startSetting, to: goal) {
            #expect(shape.moves.contains(steps))
        } else {
            Issue.record("no step count")
        }
    }

    /// The slot counts, mode lists, target levels and pump rule of a generated recipe.
    static func checkSlots(_ recipe: FountainRecipe, shape: FountainBandShape) {
        let count: Int = recipe.kinds.count
        #expect(shape.slots.contains(count))
        #expect(recipe.modes.count == count && recipe.target.count == count && recipe.start.count == count)
        guard recipe.modes.count == count, recipe.target.count == count, recipe.start.count == count else { return }
        var adjustable: Int = 0
        var full: Int = 0
        var fixed: Int = 0
        var used: [Int] = []
        var free: Int = 0
        var total: Int = 0
        var raised: Bool = false
        for index in 0..<count {
            let list: [Int] = recipe.modes[index]
            let term: DrumTerm = recipe.target[index]
            #expect(list.contains(term.mode))
            #expect(abs(term.level) <= recipe.limit)
            total += abs(term.level)
            switch recipe.kinds[index] {
            case .fixed:
                fixed += 1
                #expect(list.count == 1 && term.level != 0)
                #expect(recipe.start[index] == term)
                free += abs(term.level)
            case .amplitude:
                adjustable += 1
                #expect(list.count == 1)
                free += recipe.limit
                if term.level != 0 { raised = true }
            case .full:
                adjustable += 1
                full += 1
                #expect(shape.modes.contains(list.count) && term.level != 0)
                free += recipe.limit
                raised = true
            }
            if recipe.kinds[index] != .fixed {
                for mode in list {
                    #expect(!used.contains(mode), "mode \(mode) shared by two adjustable slots")
                    used.append(mode)
                }
            }
        }
        #expect(shape.adjustable.contains(adjustable))
        #expect(shape.full.contains(full))
        #expect(shape.fixed.contains(fixed))
        #expect(raised)
        if shape.binds {
            #expect(recipe.pump < free && recipe.pump >= max(1, total), "pump \(recipe.pump) free \(free)")
        } else {
            #expect(recipe.pump == free)
        }
    }

    @Test func generationIsDeterministic() {
        let shapes: [FountainBandShape] = FountainCurriculumManifest.standard.shapes
        for band in 0..<shapes.count {
            for draw in 0..<8 {
                let seed: UInt64 = SeedDerivation.derive(Self.seed, index: UInt64(50_000 + band * 100 + draw))
                var first: SeededRandom = SeededRandom(seed: seed)
                var second: SeededRandom = SeededRandom(seed: seed)
                let one: FountainRecipe? = Compiler.generate(shapes[band], band: band, random: &first)
                let other: FountainRecipe? = Compiler.generate(shapes[band], band: band, random: &second)
                #expect(one == other)
                #expect(first == second)
            }
        }
    }

    // MARK: Repair

    /// The basin of ``two()`` with one crown on ring 2 (342 ± 128): (1, −1), (2, +2) also rises (domain vector [1, 4]
    /// before the target's [3, 1] in odometer order). The competitor differs first on ring 0 (1,024 against 0), so the
    /// repair adds 0 ± min(384, 1,023) there and the basin is unique.
    @Test func repairCrownsTheFirstRingWhereTheCompetitorDiffers() {
        let shape: FountainBandShape = Self.twoSlotShape(crowns: 2...3)
        let loose: FountainRecipe = Self.withCrowns(Self.two(), [[2, 214, 470]])
        #expect(Self.outcome(loose) == "ambiguous")
        guard let level = Self.build(loose) else { return }
        #expect(Self.bruteSolutions(level) == [[1, 4], [3, 1]])
        let rival: [DrumTerm] = Self.terms([[1, -1], [2, 2]])
        if let solved = try? BesselFountainSolver.solve(level), case .solved(let witness) = solved,
           let certificate = witness.certificate, let goal = Self.vector(level, loose.target) {
            #expect(witness.raisingSettings == 2)
            #expect(Compiler.competitor(level, target: loose.target, goal: goal, solutions: certificate.solutions)
                    == rival)
        } else {
            Issue.record("loose basin not solved with a certificate")
        }
        let fixed: FountainRecipe? = Compiler.repair(loose, competitor: rival, shape: shape)
        #expect(fixed?.crowns == Self.crowns([[0, -384, 384], [2, 214, 470]]))
        if let fixed { #expect(Self.outcome(fixed) == "accepted") }
        switch Compiler.repaired(loose, shape: shape) {
        case .success(let found): #expect(found.crowns == Self.two().crowns)
        case .failure(let rejection): Issue.record("repair rounds rejected: \(rejection.reason)")
        }
    }

    @Test func repairReplacesACrownOnTheDifferingRing() {
        let shape: FountainBandShape = Self.twoSlotShape(crowns: 1...1)
        let rival: [DrumTerm] = Self.terms([[1, -1], [2, 2]])
        let wideCrown: FountainRecipe = Self.withCrowns(Self.two(), [[0, -1_100, 1_100]])
        #expect(Compiler.repair(wideCrown, competitor: rival, shape: shape)?.crowns
                == Self.crowns([[0, -384, 384]]))
        // At the crown maximum a ring without a crown cannot be crowned.
        let full: FountainRecipe = Self.withCrowns(Self.two(), [[2, 214, 470]])
        #expect(Compiler.repair(full, competitor: rival, shape: shape) == nil)
        // A narrower largest half-width: 0 ± min(4 · 32, 1,023).
        let narrow: FountainBandShape = FountainBandShape(
            name: "narrow", rings: [8], slots: 2...2, adjustable: 2...2, full: 0...0, modes: 1...1, fixed: 0...0,
            limit: 2...2, binds: false, crowns: 1...3, halfWidth: 2...4, lids: 0...0, moves: 2...5, slack: 3,
            attempts: 10)
        #expect(Compiler.repair(full, competitor: rival, shape: narrow)?.crowns
                == Self.crowns([[0, -128, 128], [2, 214, 470]]))
    }

    @Test func repairGivesNilWithoutACompetitorItCanSeparate() {
        let shape: FountainBandShape = Self.twoSlotShape(crowns: 1...3)
        let base: FountainRecipe = Self.two()
        #expect(Compiler.repair(base, competitor: base.target, shape: shape) == nil)
        #expect(Compiler.repair(base, competitor: Self.terms([[1, 0]]), shape: shape) == nil)
        // Spec counterexample 1: two amplitude slots of mode 2 at +1 and −1 look like the resting basin, and so does
        // (2, −2), (2, +2), the first competitor; no ring tells them apart.
        let twin: FountainRecipe = Self.recipe(8, limit: 2, pump: 4, kinds: [Self.a, Self.a], modes: [[2], [2]],
                                               target: [[2, 1], [2, -1]], start: [[2, 1], [2, 1]],
                                               crowns: [[0, -128, 128]])
        #expect(Self.outcome(twin) == "ambiguous")
        #expect(Compiler.repair(twin, competitor: Self.terms([[2, -2], [2, 2]]), shape: shape) == nil)
        switch Compiler.repaired(twin, shape: shape) {
        case .success: Issue.record("counterexample 1 repaired")
        case .failure(let rejection): #expect(rejection.reason == "ambiguous")
        }
        if let level = Self.build(twin) {
            #expect(Self.bruteSolutions(level)?.count == 5)
        }
    }

    // MARK: Acceptance

    @Test func fixedRecipesAreAcceptedUniqueAndMinimal() {
        for fixture in Self.fixtures() {
            guard let level = Self.build(fixture.recipe),
                  let witness = Self.acceptedWitness(fixture.recipe, level: level) else { continue }
            #expect(witness.target.slots == fixture.recipe.target, "\(fixture.name)")
            #expect(witness.steps == fixture.steps, "\(fixture.name)")
            #expect(witness.contrast == fixture.contrast, "\(fixture.name)")
            Self.confirmAccepted(level, witness: witness)
        }
    }

    @Test func eachRejectionReason() {
        // targetFails: a target the crown refuses, a target beyond ±L, a target of another length.
        #expect(Self.outcome(Self.one(), target: Self.terms([[1, 0]])) == "targetFails")
        #expect(Self.outcome(Self.lower(), target: Self.terms([[1, 3]])) == "targetFails")
        #expect(Self.outcome(Self.two(), target: Self.terms([[1, 1]])) == "targetFails")
        // ambiguous: a second raising setting.
        #expect(Self.outcome(Self.withCrowns(Self.two(), [[2, 214, 470]])) == "ambiguous")
        // outOfBand: spec counterexample 3, a band-4 start one level step from the target.
        let near: FountainRecipe = Self.binding(start: [[4, 2], [2, 0]])
        #expect(Self.outcome(near, moves: 4...9) == "outOfBand")
        #expect(Self.outcome(near, moves: 1...9) == "accepted")
        // overBudget: 1 step + slack 60.
        #expect(Self.outcome(Self.withSlack(Self.one(), 60)) == "overBudget")
        #expect(Self.outcome(Self.withSlack(Self.one(), 59)) == "accepted")
    }

    /// Seeded band 0 and 1 candidates that pass every check also pass the brute force and are taught.
    @Test func acceptedSeededCandidatesPassTheBruteForce() {
        let shapes: [FountainBandShape] = FountainCurriculumManifest.standard.shapes
        var acceptedAll: Int = 0
        for band in 0..<min(2, shapes.count) {
            let shape: FountainBandShape = shapes[band]
            var accepted: Int = 0
            for attempt in 0..<Self.acceptAttempts where accepted < 2 {
                let index: UInt64 = UInt64(10_000 + band * 1_000 + attempt)
                var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed, index: index))
                switch Compiler.candidate(shape, band: band, random: &random, seen: []) {
                case .success(let found):
                    let recipe: FountainRecipe = found.value.recipe
                    let witness: FountainWitness = found.value.witness
                    guard let level = Self.build(recipe) else { continue }
                    accepted += 1
                    #expect(found.order == witness.stepCount)
                    let keyed: Level? = try? Compiler.level(from: recipe, id: Compiler.keyID, budget: 60)
                    #expect(found.fingerprint == keyed?.fingerprint)
                    #expect(found.key == Compiler.geometryKey(level))
                    #expect(shape.moves.contains(witness.stepCount))
                    #expect(witness.stepCount + recipe.slack <= 60)
                    #expect(witness.target.slots == recipe.target)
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
        let band: Int = 0
        let shape: FountainBandShape = FountainCurriculumManifest.standard.shapes[band]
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

    @Test func geometryKeyIgnoresIdBudgetAndSlotOrder() {
        let recipe: FountainRecipe = Self.lidded()
        guard let first = try? Compiler.level(from: recipe, id: "bf-a", budget: 10),
              let second = try? Compiler.level(from: recipe, id: "bf-b", budget: 60) else {
            Issue.record("lid basin refused")
            return
        }
        #expect(Compiler.geometryKey(first) == Compiler.geometryKey(second))
        #expect(first.fingerprint != second.fingerprint)
        // Spec counterexample 2: the same two emitters listed in the other order.
        let swapped: FountainRecipe = Self.recipe(8, limit: 2, pump: 4, kinds: [Self.a, Self.a], modes: [[2], [1]],
                                                  target: [[2, -1], [1, 1]], start: [[2, 1], [1, -1]],
                                                  crowns: [[5, 776, 1_032]], lids: [[3, 4, 986]])
        #expect(Self.outcome(swapped) == "accepted")
        if let twin = try? Compiler.level(from: swapped, id: "bf-b", budget: 60) {
            #expect(Compiler.geometryKey(twin) == Compiler.geometryKey(second))
            #expect(twin.fingerprint != second.fingerprint)
        } else {
            Issue.record("twin refused")
        }
        // A crown window moved by 32: another key.
        let moved: FountainRecipe = Self.withCrowns(recipe, [[5, 744, 1_000]])
        if let other = try? Compiler.level(from: moved, id: "bf-b", budget: 60) {
            #expect(Compiler.geometryKey(other) != Compiler.geometryKey(second))
        } else {
            Issue.record("moved crown refused")
        }
        #expect(Compiler.geometryKey(second).count == 64)
    }

    @Test func ideasFollowTheDefinitions() {
        for fixture in Self.fixtures() {
            guard let level = Self.build(fixture.recipe),
                  let witness = Self.acceptedWitness(fixture.recipe, level: level) else { continue }
            #expect(Compiler.ideas(level, witness: witness) == fixture.ideas, "\(fixture.name)")
        }
    }

    @Test func ideasAreIntroducedBandByBand() {
        let bands: [Int] = [0, 0, 1, 1, 2, 2, 3, 3, 4, 4]
        let ideas: [FountainIdea] = [.oneCrown, .lower, .twoSlots, .lid, .modeDial, .fixedSlot, .pumpBinds, .trough,
                                     .wideBasin, .practice]
        #expect(ideas.count == FountainIdea.allCases.count)
        for index in 0..<ideas.count {
            #expect(Compiler.introduction(of: ideas[index]) == bands[index], "\(ideas[index])")
            let one: Set<FountainIdea> = [ideas[index]]
            #expect(Compiler.isTaught(one, band: bands[index]))
            if bands[index] > 0 { #expect(!Compiler.isTaught(one, band: bands[index] - 1)) }
        }
        // The fixtures of bands 1 … 5 are each taught in their own band and not before.
        let fixtureBands: [String: Int] = ["one": 0, "lower": 0, "two": 1, "lid": 1, "modeAndFixed": 2,
                                           "binding": 3, "wide": 4]
        for fixture in Self.fixtures() {
            let band: Int = fixtureBands[fixture.name] ?? -1
            #expect(Compiler.isTaught(fixture.ideas, band: band), "\(fixture.name)")
            if band > 0 { #expect(!Compiler.isTaught(fixture.ideas, band: band - 1), "\(fixture.name)") }
        }
    }

    // MARK: Variety and band refusals

    @Test func varietySpecAndBandRefusals() {
        #expect(Compiler.varietySpec.scope == "r03-g07")
        #expect(Compiler.varietySpec.palettes == ["spring", "lagoon", "ember", "moonwell", "aurora"])
        let manifest: FountainCurriculumManifest = FountainCurriculumManifest.standard
        let varieties: [LevelVariety] = LevelVarietyPlanner.planCurriculum(
            Compiler.varietySpec, seed: manifest.seed, bands: manifest.shapes.count,
            perBand: FountainCurriculumManifest.perBand)
        #expect(varieties.count == manifest.shapes.count * FountainCurriculumManifest.perBand)
        for variety in varieties {
            let glow: Double = variety.values["glow"] ?? -1
            let swell: Double = variety.values["swell"] ?? -1
            let speed: Double = variety.values["rippleSpeed"] ?? -1
            #expect(glow >= 0.6 && glow <= 1.0)
            #expect(swell >= 0.85 && swell <= 1.15)
            #expect(speed >= 0.8 && speed <= 1.2)
        }
        #expect(Self.bandRefusal(manifest, band: manifest.shapes.count)
                == .shape(band: manifest.shapes.count, reason: "band"))
        #expect(Self.bandRefusal(manifest, band: -1) == .shape(band: -1, reason: "band"))
    }

    /// Band 0 with moves 30 … 30 (beyond the 2L = 4 steps of one amplitude slot) and one attempt: the first generated
    /// level (global index 2) is exhausted with one "noCandidate", the shared filler's counts passed through unchanged.
    @Test func unfillableBandReportsTheFillerCounts() {
        let standard: FountainCurriculumManifest = FountainCurriculumManifest.standard
        guard let first = standard.shapes.first else {
            Issue.record("no shapes")
            return
        }
        let impossible: FountainBandShape = FountainBandShape(
            name: first.name, rings: first.rings, slots: first.slots, adjustable: first.adjustable, full: first.full,
            modes: first.modes, fixed: first.fixed, limit: first.limit, binds: first.binds, crowns: first.crowns,
            halfWidth: first.halfWidth, lids: first.lids, moves: 30...30, slack: first.slack, attempts: 1)
        var shapes: [FountainBandShape] = standard.shapes
        shapes[0] = impossible
        let manifest: FountainCurriculumManifest
        do {
            manifest = try FountainCurriculumManifest(id: standard.id, seed: standard.seed, shapes: shapes,
                                                      authored: standard.authored)
        } catch {
            Issue.record("manifest refused: \(error)")
            return
        }
        #expect(Self.bandRefusal(manifest, band: 0) == .exhausted(band: 0, level: 2, rejections: ["noCandidate": 1]))
    }

    /// The refusal of `compileBand`, or nil when the band compiles.
    static func bandRefusal(_ manifest: FountainCurriculumManifest, band: Int) -> FountainCurriculumError? {
        do {
            _ = try Compiler.compileBand(manifest, band: band)
            return nil
        } catch {
            return error
        }
    }
}
