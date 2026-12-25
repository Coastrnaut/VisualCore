// SinewaveSculptorCompilerTests — feature R03-G11-03 T-R03G1103-008, 015, 020 (unit part) and 023 (agent C)
// (FR-R03G1103-001 … 009, 012; SC-R03G1103-001 … 003, 005, 007; spec §Counterexamples, research D2 … D6). The
// compiler's exact level of a recipe and its refusals; generation from every standard band shape with every rule
// restated and checked independently (twin rule, windows, aimed voids, start), its determinism and its refusal of a
// shape outside the level ranges; the three spec counterexamples with the spec's numbers (CX1 the renumbering twin, CX2
// the silent harmonic, CX3 the quarter-turn copy); every one of the 192 images of three levels against the loop
// setting by setting; the uniqueness repair and its limits; every acceptance rejection a real level reaches; the
// geometry key under void reorder, a quarter turn, the reflection and a renumbering; the ideas and their introduction;
// and the compilation of a small five-band manifest (the catalog equals the concatenation of its bands, ids, budgets,
// worlds, variety) with its authored and cross-band refusals.
//
// Every fixed level's samples, settings, solution count, witness moves, changed variables, contrast and repair voids
// below were computed with the independent exact Python model of the R03-G11-01/02 rules (scratchpad g1102/model,
// which reproduces every R03-G11-01/02 pin, and the lead's g1103 counterexample script, 2026-12-25) and are restated
// here; the tests recompute them from the loop (brute force over every setting with `physicalJudge`), never from the
// compiler. Seeds derive from one fixed constant (`SeedDerivation`); no clock, no system random source. Loops, not
// nested literals, build the expectations.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SinewaveSculptorCore

@Suite struct SinewaveSculptorCompilerTests {
    typealias Compiler = SinewaveSculptorCompiler
    typealias Level = SinewaveSculptorLevel
    typealias Loop = SinewaveSculptorLoop
    typealias Move = SinewaveSculptorPuzzle.Move
    typealias Manifest = SculptorCurriculumManifest

    /// The seed every draw of this suite derives from.
    static let seed: UInt64 = SeedDerivation.derive(0x5353_434F_4D50_494C, label: "compiler-tests")

    // MARK: Building blocks

    /// The harmonic of `frequency` starting at `amplitude` over `amplitudes` and at `phase` over `phases`.
    static func harmonic(_ frequency: Int, _ amplitude: Int, _ amplitudes: [Int], _ phase: Int,
                         _ phases: [Int]) -> Level.Harmonic {
        Level.Harmonic(frequency: frequency, amplitude: amplitude, allowedAmplitudes: amplitudes, phase: phase,
                       allowedPhases: phases)
    }

    /// The box `xLo` … `xHi` × `yLo` … `yHi`.
    static func box(_ xLo: Int, _ xHi: Int, _ yLo: Int, _ yHi: Int) -> Level.Box {
        Level.Box(xLo: xLo, xHi: xHi, yLo: yLo, yHi: yHi)
    }

    /// The point box at (`x`, `y`).
    static func point(_ x: Int, _ y: Int) -> Level.Box { box(x, x, y, y) }

    /// The setting of amplitudes `amplitudes` and phases `phases`.
    static func board(_ amplitudes: [Int], _ phases: [Int]) -> LoopSetting {
        LoopSetting(amplitudes: amplitudes, phases: phases)
    }

    /// `times` moves of `dial` by `direction`.
    static func steps(_ dial: LoopDial, _ direction: Int, _ times: Int = 1) -> [Move] {
        var result: [Move] = []
        for _ in 0..<times { result.append(Move(dial: dial, direction: direction)) }
        return result
    }

    /// A recipe of the given parts, slack 3.
    static func recipe(_ harmonics: [Level.Harmonic], _ windows: [Level.Box], _ voids: [Level.Box] = [],
                       target: LoopSetting, slack: Int = 3) -> SculptorRecipe {
        SculptorRecipe(harmonics: harmonics, windows: windows, voids: voids, target: target, slack: slack, idea: nil,
                       note: nil)
    }

    /// The whole coordinate plane as one window.
    static let plane: Level.Box = box(-512, 512, -512, 512)

    /// Every phase 0 … 23.
    static let ring: [Int] = Array(0...23)

    // MARK: Fixtures

    /// One fixed recipe with what the model derived for it (budget 60, moves 1 … 60).
    struct Fixture {
        let name: String
        let recipe: SculptorRecipe
        let settings: Int
        let moves: [Move]
        let changed: Int
        let contrast: SculptorContrast
        let ideas: Set<SculptorIdea>
    }

    /// A contrast: `dial` by `direction` earns `reason`.
    static func contrast(_ dial: LoopDial, _ direction: Int, _ reason: LoopJudgement) -> SculptorContrast {
        SculptorContrast(move: Move(dial: dial, direction: direction), reason: reason)
    }

    static let amp0: LoopDial = .amplitude(harmonic: 0)
    static let amp1: LoopDial = .amplitude(harmonic: 1)
    static let phase0: LoopDial = .phase(harmonic: 0)
    static let phase1: LoopDial = .phase(harmonic: 1)
    static let missed: LoopJudgement = .missedWindow(window: 0)

    /// Band 1, one amplitude dial.
    static let a0: Fixture = Fixture(
        name: "a0",
        recipe: recipe([harmonic(1, 4, [3, 4, 5, 6], 2, [2]), harmonic(3, 2, [2], 7, [7])],
                       [box(146, 158, 152, 164), box(-190, -178, 152, 164), box(-22, -10, -136, -124)],
                       target: board([6, 2], [2, 7])),
        settings: 4, moves: steps(amp0, 1, 2), changed: 1, contrast: contrast(amp0, -1, missed),
        ideas: [.amplitudeDial])

    /// Band 1, one phase dial (the move wraps).
    static let a1: Fixture = Fixture(
        name: "a1",
        recipe: recipe([harmonic(1, 5, [5], 0, [0, 1, 2, 3]), harmonic(2, 2, [2], 4, [4])],
                       [box(141, 153, 165, 177), box(-129, -117, -22, -10), box(-30, -18, -161, -149)],
                       target: board([5, 2], [3, 4])),
        settings: 4, moves: steps(phase0, -1), changed: 1, contrast: contrast(phase0, 1, missed),
        ideas: [.phaseDial])

    /// Band 2, a void (the repair of `a2Open`).
    static let a2: Fixture = Fixture(
        name: "a2",
        recipe: recipe([harmonic(1, 4, [3, 4, 5, 6], 2, [2]), harmonic(3, 2, [2], 7, [7])],
                       [box(122, 182, 128, 188), box(-214, -154, 128, 188), box(-46, 14, -160, -100)],
                       [point(124, 142)], target: board([6, 2], [2, 7])),
        settings: 4, moves: steps(amp0, 1, 2), changed: 1,
        contrast: contrast(amp0, -1, .voidTouched(void: 0, edge: 0)), ideas: [.amplitudeDial, .void])

    /// Band 2, two dials.
    static let a3: Fixture = Fixture(
        name: "a3",
        recipe: recipe([harmonic(1, 3, [3, 4, 5], 0, [0]), harmonic(2, 2, [2], 0, [0, 1, 2, 3])],
                       [box(178, 190, 26, 38), box(-70, -58, 42, 54), box(-126, -114, -86, -74)],
                       target: board([4, 2], [0, 2])),
        settings: 12, moves: steps(amp0, 1) + steps(phase1, 1, 2), changed: 2, contrast: contrast(amp0, 1, missed),
        ideas: [.amplitudeDial, .phaseDial, .twoDials])

    /// Band 3, a negative frequency.
    static let a4: Fixture = Fixture(
        name: "a4",
        recipe: recipe([harmonic(1, 5, [5], 0, [0, 1, 2, 3]), harmonic(-3, 2, [2], 6, [6])],
                       [box(134, 146, 138, 150), box(-146, -134, 138, 150), box(-6, 6, -102, -90)],
                       target: board([5, 2], [2, 6])),
        settings: 4, moves: steps(phase0, 1, 2), changed: 1, contrast: contrast(phase0, 1, missed),
        ideas: [.phaseDial, .counterRotation])

    /// Band 3, a silence list (the start is silent).
    static let a5: Fixture = Fixture(
        name: "a5",
        recipe: recipe([harmonic(1, 5, [5], 1, [1]), harmonic(2, 0, [0, 1, 2], 5, [5])],
                       [box(165, 177, 96, 108), box(-75, -63, 63, 75), box(-108, -96, -177, -165)],
                       target: board([5, 2], [1, 5])),
        settings: 3, moves: steps(amp1, 1, 2), changed: 1, contrast: contrast(amp1, -1, missed),
        ideas: [.amplitudeDial, .silence])

    /// Band 4, three dials.
    static let a6: Fixture = Fixture(
        name: "a6",
        recipe: recipe([harmonic(1, 4, [4, 5, 6], 0, [0, 1, 2]), harmonic(2, 2, [2], 5, [5, 6, 7])],
                       [box(149, 161, 98, 110), box(-65, -53, 77, 89), box(-102, -90, -193, -181)],
                       target: board([5, 2], [1, 6])),
        settings: 27, moves: steps(amp0, 1) + steps(phase0, 1) + steps(phase1, 1), changed: 3,
        contrast: contrast(amp0, 1, missed), ideas: [.amplitudeDial, .phaseDial, .twoDials, .threeDials])

    /// Band 4, a chain of five windows.
    static let a7: Fixture = Fixture(
        name: "a7",
        recipe: recipe([harmonic(1, 5, [5], 0, [0, 1, 2, 3, 4]), harmonic(3, 2, [2], 1, [1])],
                       [box(171, 183, 125, 137), box(-118, -106, 78, 90), box(-177, -165, 16, 28),
                        box(50, 62, -198, -186), box(87, 99, -62, -50)],
                       target: board([5, 2], [3, 1])),
        settings: 5, moves: steps(phase0, -1, 2), changed: 1, contrast: contrast(phase0, 1, missed),
        ideas: [.phaseDial, .windowChain])

    /// Band 5, four harmonics.
    static let a8: Fixture = Fixture(
        name: "a8",
        recipe: recipe([harmonic(1, 4, [4], 0, [0, 1, 2, 3]), harmonic(2, 2, [2], 3, [3]), harmonic(3, 1, [1], 5, [5]),
                        harmonic(-2, 1, [1], 7, [7])],
                       [box(152, 164, 166, 178), box(-77, -65, 21, 33), box(-88, -76, -24, -12),
                        box(-11, 1, -187, -175)],
                       target: board([4, 2, 1, 1], [2, 3, 5, 7])),
        settings: 4, moves: steps(phase0, 1, 2), changed: 1, contrast: contrast(phase0, 1, missed),
        ideas: [.phaseDial, .counterRotation, .fourHarmonics])

    /// Band 5, four harmonics with two dials.
    static let a9: Fixture = Fixture(
        name: "a9",
        recipe: recipe([harmonic(1, 3, [3, 4, 5], 1, [1]), harmonic(4, 2, [2], 0, [0, 1, 2, 3]),
                        harmonic(2, 1, [1], 2, [2]), harmonic(-3, 1, [1], 9, [9])],
                       [box(200, 212, 119, 131), box(-51, -39, 156, 168), box(-64, -52, -7, 5),
                        box(75, 87, -108, -96)],
                       target: board([5, 2, 1, 1], [1, 3, 2, 9])),
        settings: 12, moves: steps(amp0, 1, 2) + steps(phase1, -1), changed: 2, contrast: contrast(amp0, -1, missed),
        ideas: [.amplitudeDial, .phaseDial, .twoDials, .counterRotation, .fourHarmonics])

    static let fixtures: [Fixture] = [a0, a1, a2, a3, a4, a5, a6, a7, a8, a9]

    /// `a2` without its void: 2 solving settings, (6, 2; 2, 7) and (5, 2; 2, 7); the repair adds the point void
    /// (124, 142).
    static let a2Open: SculptorRecipe = recipe(
        [harmonic(1, 4, [3, 4, 5, 6], 2, [2]), harmonic(3, 2, [2], 7, [7])],
        [box(122, 182, 128, 188), box(-214, -154, 128, 188), box(-46, 14, -160, -100)], target: board([6, 2], [2, 7]))

    /// CX1 (spec counterexample 1): phases {0, 1} and {0, 2}, point windows at the target's samples 0, 8 and 16; the
    /// start (1, 2) is the target's renumbering twin.
    static let cx1: SculptorRecipe = recipe(
        [harmonic(1, 6, [6], 1, [0, 1]), harmonic(2, 2, [2], 2, [0, 2])],
        [point(256, 0), point(-128, 112), point(-128, -112)], target: board([6, 2], [0, 0]))

    /// CX2 (spec counterexample 2): harmonic 1 at frequency 3 with amplitudes {0, 2} and phases {0, 4}, point windows
    /// at the silent target's samples 0, 6, 12 and 18.
    static let cx2: SculptorRecipe = recipe(
        [harmonic(1, 5, [5], 0, [0]), harmonic(3, 2, [0, 2], 0, [0, 4])],
        [point(160, 0), point(0, 160), point(-160, 0), point(0, -160)], target: board([5, 0], [0, 0]))

    /// The CX3 harmonics with the start (4, 3; 0, 5).
    static let cx3Harmonics: [Level.Harmonic] = [harmonic(1, 4, [4, 5, 6], 0, [0, 1, 2, 3]),
                                                 harmonic(-2, 3, [3], 5, [5])]

    /// CX3 (spec counterexample 3): 1 solution, (6, 3; 2, 5), at 4 steps.
    static let cx3: SculptorRecipe = recipe(
        cx3Harmonics, [box(186, 198, 183, 195), box(-267, -255, 66, 78), box(63, 75, -267, -255)],
        target: board([6, 3], [2, 5]))

    /// The quarter-turn image of CX3, written by hand: phases and lists + 6, windows (x, y) → (−y, x).
    static let cx3Turned: SculptorRecipe = recipe(
        [harmonic(1, 4, [4, 5, 6], 6, [6, 7, 8, 9]), harmonic(-2, 3, [3], 11, [11])],
        [box(-195, -183, 186, 198), box(-78, -66, -267, -255), box(255, 267, 63, 75)],
        target: board([6, 3], [8, 11]))

    /// The reflection of CX3, written by hand: (f, p) → (−f, −p), windows (x, y) → (x, −y).
    static let cx3Reflected: SculptorRecipe = recipe(
        [harmonic(-1, 4, [4, 5, 6], 0, [0, 21, 22, 23]), harmonic(2, 3, [3], 19, [19])],
        [box(186, 198, -195, -183), box(-267, -255, -78, -66), box(63, 75, 255, 267)],
        target: board([6, 3], [22, 19]))

    /// The renumbering of CX3 by one sample, written by hand: every phase + f, harmonics listed in the other order.
    static let cx3Renumbered: SculptorRecipe = recipe(
        [harmonic(-2, 3, [3], 3, [3]), harmonic(1, 4, [4, 5, 6], 1, [1, 2, 3, 4])],
        [box(186, 198, 183, 195), box(-267, -255, 66, 78), box(63, 75, -267, -255)],
        target: board([3, 6], [3, 3]))

    /// The CX3 harmonics with every window widened to half-width `half` around the target's samples 0, 8 and 16.
    static func widened(_ half: Int) -> SculptorRecipe {
        let centres: [(Int, Int)] = [(192, 189), (-261, 72), (69, -261)]
        var windows: [Level.Box] = []
        for (x, y) in centres { windows.append(box(x - half, x + half, y - half, y + half)) }
        return recipe(cx3Harmonics, windows, target: board([6, 3], [2, 5]))
    }

    /// The 8 repair voids of `widened(60)`, in stored (sorted) order.
    static let wide60Voids: [Level.Box] = [point(116, 185), point(136, 157), point(139, 208), point(148, 125),
                                           point(162, 231), point(164, 173), point(179, 133), point(210, 141)]

    /// 69,120 settings, 68,280 of which solve (every one but those whose loop touches the start's sample (160, 0)):
    /// more than a certificate holds; the start does not solve.
    static let uncertifiable: SculptorRecipe = recipe(
        [harmonic(1, 1, [1, 2, 3, 4, 5], 0, ring), harmonic(2, 2, [2], 0, ring), harmonic(3, 2, [2], 0, ring)],
        [plane], [point(160, 0)], target: board([5, 2, 2], [0, 0, 0]))

    // MARK: Helpers

    /// The "ss-key" level of `recipe` at budget 60.
    static func build(_ recipe: SculptorRecipe) throws -> Level {
        try Compiler.level(from: recipe, id: Compiler.keyID, budget: Compiler.solveBudget)
    }

    /// Every setting of `level` that the physical judgement solves, by brute force (odometer order).
    static func bruteSolutions(_ level: Level) -> [LoopSetting] {
        var result: [LoopSetting] = []
        for setting in Compiler.settings(level) where Loop.physicalJudge(level, setting) == .solved {
            result.append(setting)
        }
        return result
    }

    /// The rejection key of `result`, or "accepted".
    static func outcome(_ result: Result<SculptorWitness, CurriculumRejection>) -> String {
        switch result {
        case .success: "accepted"
        case .failure(let rejection): rejection.reason
        }
    }

    /// The rejection key of a repair, or "settled".
    static func outcome(_ result: Result<SculptorRecipe, CurriculumRejection>) -> String {
        switch result {
        case .success: "settled"
        case .failure(let rejection): rejection.reason
        }
    }

    /// The judgement without a touching edge's index (which a renumbering moves).
    static func verdict(_ judgement: LoopJudgement) -> String {
        switch judgement {
        case .voidTouched(let void, _): "voidTouched:\(void)"
        default: judgement.canonicalText
        }
    }

    /// Whether a closed edge of the loop through `points` meets `box`, restated with the shared segment test.
    static func touches(_ box: Level.Box, _ points: [LoopPoint]) -> Bool {
        let grid: GridBox2? = box.gridBox
        for edge in 0..<points.count {
            let from: LoopPoint = points[edge]
            let to: LoopPoint = points[(edge + 1) % points.count]
            if grid?.meetsSegment(from: (x: from.x, y: from.y), to: (x: to.x, y: to.y)) != false { return true }
        }
        return false
    }

    /// `point` reflected (x, y) → (x, −y) when `reflected`, then turned (x, y) → (−y, x) `turns` times.
    static func mapped(_ point: LoopPoint, turns: Int, reflected: Bool) -> LoopPoint {
        var x: Int = point.x
        var y: Int = reflected ? -point.y : point.y
        for _ in 0..<turns {
            let turned: Int = -y
            y = x
            x = turned
        }
        return LoopPoint(x: x, y: y)
    }

    /// `setting` of `level` carried into an image: each phase p of a harmonic of frequency f becomes
    /// ±(p + f · shift) + 6 · turns on the ring of 24.
    static func mapped(_ setting: LoopSetting, of level: Level, turns: Int, reflected: Bool,
                       shift: Int) -> LoopSetting {
        var phases: [Int] = []
        for index in 0..<level.harmonics.count {
            let renumbered: Int = setting.phases[index] + level.harmonics[index].frequency * shift
            let signed: Int = reflected ? -renumbered : renumbered
            phases.append(((signed + 6 * turns) % 24 + 24) % 24)
        }
        return LoopSetting(amplitudes: setting.amplitudes, phases: phases)
    }

    /// The repair loop by hand: rounds until the brute-force solutions are one or the repair has no separator (at
    /// most `limit` rounds).
    static func handRepair(_ start: SculptorRecipe, limit: Int) throws -> (recipe: SculptorRecipe, rounds: Int) {
        var current: SculptorRecipe = start
        var rounds: Int = 0
        while rounds < limit {
            let level: Level = try build(current)
            let solutions: [LoopSetting] = bruteSolutions(level)
            if solutions.count <= 1 { break }
            var rival: LoopSetting? = nil
            for setting in solutions where setting != current.target && rival == nil { rival = setting }
            guard let competitor = rival, let next = Compiler.repair(current, competitor: competitor) else { break }
            current = next
            rounds += 1
        }
        return (recipe: current, rounds: rounds)
    }

    /// A shape (defaults: the small manifest's band 2 shape).
    static func shape(name: String = "small", harmonics: ClosedRange<Int> = 2...2, negative: Bool = false,
                      silence: Bool = false, dials: ClosedRange<Int> = 1...2, amplitudeList: ClosedRange<Int> = 2...3,
                      phaseList: ClosedRange<Int> = 3...4, windows: ClosedRange<Int> = 2...3,
                      voids: ClosedRange<Int> = 0...1, halfWidth: ClosedRange<Int> = 6...16,
                      ideas: Set<SculptorIdea> = [.amplitudeDial, .phaseDial, .void, .twoDials],
                      moves: ClosedRange<Int> = 1...3, slack: Int = 3, attempts: Int = 200) -> SculptorBandShape {
        SculptorBandShape(name: name, harmonics: harmonics, negative: negative, silence: silence, dials: dials,
                          amplitudeList: amplitudeList, phaseList: phaseList, windows: windows, voids: voids,
                          halfWidth: halfWidth, ideas: ideas, moves: moves, slack: slack, attempts: attempts)
    }

    /// The five shapes of the small manifest: 2 harmonics, one dial in band 1 and one or two later, phase lists
    /// 3 … 4, no void in band 1 and at most one later, negative frequencies and silence from band 3, cumulative
    /// ideas without `practice`, 200 attempts.
    static var smallShapes: [SculptorBandShape] {
        let added: [[SculptorIdea]] = [[.amplitudeDial, .phaseDial], [.void, .twoDials], [.counterRotation, .silence],
                                       [.threeDials, .windowChain], [.fourHarmonics]]
        var ideas: Set<SculptorIdea> = []
        var result: [SculptorBandShape] = []
        for band in 0..<added.count {
            for idea in added[band] { ideas.insert(idea) }
            result.append(shape(name: "small-\(band + 1)", negative: band >= 2, silence: band >= 2,
                                dials: band == 0 ? 1...1 : 1...2, voids: band == 0 ? 0...0 : 0...1, ideas: ideas))
        }
        return result
    }

    /// The ten authored recipes of the small manifest: the band fixtures with their tags and notes.
    static var smallAuthored: [SculptorRecipe] {
        let tags: [SculptorIdea] = [.amplitudeDial, .phaseDial, .void, .twoDials, .counterRotation, .silence,
                                    .threeDials, .windowChain, .fourHarmonics, .practice]
        var result: [SculptorRecipe] = []
        for index in 0..<fixtures.count {
            result.append(fixtures[index].recipe.tagged(tags[index], note: "Fixture \(fixtures[index].name)."))
        }
        return result
    }

    /// The small manifest with `authored` (default: the ten fixtures) and `shapes`.
    static func smallManifest(authored: [SculptorRecipe]? = nil,
                              shapes: [SculptorBandShape]? = nil) throws -> SculptorCurriculumManifest {
        try SculptorCurriculumManifest(id: "ss-small-test", seed: seed, shapes: shapes ?? smallShapes,
                                       authored: authored ?? smallAuthored)
    }

    // MARK: Level of a recipe (T-R03G1103-008)

    @Test(arguments: 0..<10) func levelOfAFixtureIsExact(index: Int) throws {
        let fixture: Fixture = Self.fixtures[index]
        let recipe: SculptorRecipe = fixture.recipe
        let level: Level = try Compiler.level(from: recipe, id: "ss-007", budget: 9)
        #expect(level.id == "ss-007" && level.budget == 9 && level.version == 1, "\(fixture.name)")
        #expect(level.harmonics == recipe.harmonics, "\(fixture.name)")
        #expect(level.windows == recipe.windows && level.voids == recipe.voids, "\(fixture.name)")
        #expect(level.startSetting == recipe.start, "\(fixture.name)")
        #expect(level.settingCount == fixture.settings, "\(fixture.name)")
        #expect(!level.certifiedImpossible, "\(fixture.name)")
        let other: SculptorRecipe = recipe.retargeted(LoopSetting(amplitudes: [], phases: []))
        #expect(try Compiler.level(from: other, id: "ss-007", budget: 9) == level, "target not read")
    }

    @Test func levelRefusalsPassThrough() {
        let recipe: SculptorRecipe = Self.a2.recipe
        let cases: [(id: String, budget: Int, voids: [Level.Box], code: String)] = [
            ("Bad Id", 9, recipe.voids, "r3-g11.id"),
            ("ss-001", 61, recipe.voids, "r3-g11.budget"),
            ("ss-001", 9, [Self.box(5, 4, 0, 0)], "r3-g11.void"),
        ]
        for item in cases {
            let changed: SculptorRecipe = recipe.replacingVoids(item.voids)
            do throws(SinewaveSculptorError) {
                _ = try Compiler.level(from: changed, id: item.id, budget: item.budget)
                Issue.record("\(item.code) not refused")
            } catch {
                #expect(error.reasonCode == item.code)
            }
        }
    }

    // MARK: Generation (T-R03G1103-008, 015)

    @Test(arguments: 0..<5) func generationFromAStandardBand(band: Int) throws {
        let shape: SculptorBandShape = Manifest.standard.shapes[band]
        let drawLimit: Int = 400
        var recipes: [SculptorRecipe] = []
        var draws: Int = 0
        while recipes.count < 20 && draws < drawLimit {
            let drawSeed: UInt64 = SeedDerivation.derive(Self.seed, index: UInt64(band * drawLimit + draws))
            draws += 1
            var random: SeededRandom = SeededRandom(seed: drawSeed)
            guard let recipe = Compiler.generate(shape, random: &random) else { continue }
            var again: SeededRandom = SeededRandom(seed: drawSeed)
            #expect(Compiler.generate(shape, random: &again) == recipe, "band \(band) draw \(draws)")
            #expect(again == random, "band \(band) draw \(draws): generator state")
            try Self.confirmShape(recipe, shape: shape, band: band)
            recipes.append(recipe)
        }
        #expect(recipes.count == 20, "band \(band): \(recipes.count) recipes in \(draws) draws")
        print("PROBE compiler-generation band \(band + 1) recipes \(recipes.count) draws \(draws)")
    }

    /// Restates every generation rule of the compiler's file header for one recipe of `shape`.
    static func confirmShape(_ recipe: SculptorRecipe, shape: SculptorBandShape, band: Int) throws {
        let level: Level = try build(recipe)
        let target: LoopSetting = recipe.target
        #expect(recipe.slack == shape.slack && recipe.idea == nil && recipe.note == nil)
        #expect(shape.harmonics.contains(level.harmonics.count))
        #expect(level.harmonics[0].frequency == 1, "harmonic 0 at frequency 1")
        var frequencies: Set<Int> = []
        var dials: Int = 0
        for index in 0..<level.harmonics.count {
            let item: Level.Harmonic = level.harmonics[index]
            frequencies.insert(item.frequency)
            #expect(item.frequency != 0 && (shape.negative || item.frequency > 0), "frequency \(item.frequency)")
            let amplitudes: [Int] = item.allowedAmplitudes
            #expect(amplitudes.contains(target.amplitudes[index]) && target.amplitudes[index] > 0)
            #expect(shape.silence || !amplitudes.contains(0), "silence only where allowed")
            if amplitudes.count > 1 {
                dials += 1
                #expect(shape.amplitudeList.contains(amplitudes.count))
                for offset in 1..<amplitudes.count { #expect(amplitudes[offset] == amplitudes[offset - 1] + 1) }
            }
            let phases: [Int] = item.allowedPhases
            #expect(phases.contains(target.phases[index]))
            if phases.count > 1 {
                dials += 1
                #expect(shape.phaseList.contains(phases.count))
                var gaps: Int = 0
                for offset in 0..<phases.count
                where (phases[(offset + 1) % phases.count] - phases[offset] + 24) % 24 != 1 {
                    gaps += 1
                }
                #expect(gaps == 1, "a contiguous run on the ring")
            }
        }
        #expect(frequencies.count == level.harmonics.count, "distinct frequencies")
        #expect(shape.dials.contains(dials))
        #expect(level.reach <= 16 && level.settingCount <= Compiler.enumerationLimit)
        #expect(shape.windows.contains(level.windows.count))
        #expect(level.voids.count <= shape.voids.upperBound)
        if band == 0 { #expect(level.voids.isEmpty, "band 1 draws no void") }
        let points: [LoopPoint] = Loop.samples(level, target)
        let widest: Int = shape.halfWidth.upperBound
        for window in level.windows {
            var centred: Bool = false
            for sample in points where window.xLo >= sample.x - widest && window.xHi <= sample.x + widest
                && window.yLo >= sample.y - widest && window.yHi <= sample.y + widest
                && window.xLo <= sample.x && sample.x <= window.xHi
                && window.yLo <= sample.y && sample.y <= window.yHi {
                centred = true
            }
            #expect(centred, "a window around a target sample")
        }
        #expect(SinewaveSculptorPuzzle(level: level).isBoard(target) && Loop.judge(level, target) == .solved)
        #expect(Compiler.twin(level, target: target) == nil, "identical-outcome twin")
        try confirmVoids(level, target: target)
        let start: LoopSetting = recipe.start
        #expect(start != target && Loop.judge(level, start) != .solved)
        let distance: Int = try #require(Loop.dialSteps(level, from: start, to: target))
        #expect(shape.moves.contains(distance), "start \(distance) dial steps from the target")
        let used: Set<SculptorIdea> = Compiler.ideas(level)
        #expect(Compiler.isTaught(used, band: band))
        if band == 0 { #expect(used.isDisjoint(with: [.void, .counterRotation, .silence, .twoDials])) }
        if band == 1 { #expect(used.isDisjoint(with: [.counterRotation, .silence])) }
    }

    /// Every void meets no target edge and refutes a setting the windows alone accept; voids are sorted.
    static func confirmVoids(_ level: Level, target: LoopSetting) throws {
        let points: [LoopPoint] = Loop.samples(level, target)
        let open: Level = try Level(id: "ss-open", harmonics: level.harmonics, windows: level.windows, budget: 60)
        for index in 0..<level.voids.count {
            let void: Level.Box = level.voids[index]
            if index > 0 { #expect(Compiler.boxOrder(level.voids[index - 1], void), "sorted voids") }
            #expect(!touches(void, points), "void \(index) meets the target's loop")
            #expect(!Compiler.meetsTarget(void, level, target))
            var refutes: Bool = false
            for setting in Compiler.settings(level) where !refutes && setting != target
                && Loop.physicalJudge(open, setting) == .solved {
                if touches(void, Loop.samples(level, setting)) { refutes = true }
            }
            #expect(refutes, "void \(index) refutes no setting the windows accept")
        }
    }

    @Test func shapesOutsideTheRangesGiveNilBeforeAnyDraw() {
        let bad: [SculptorBandShape] = [
            Self.shape(harmonics: 1...2), Self.shape(harmonics: 2...7), Self.shape(dials: 0...1),
            Self.shape(dials: 1...13), Self.shape(amplitudeList: 1...3), Self.shape(amplitudeList: 2...10),
            Self.shape(phaseList: 1...3), Self.shape(phaseList: 2...9), Self.shape(windows: 0...2),
            Self.shape(windows: 1...9), Self.shape(voids: 0...9), Self.shape(halfWidth: 0...65),
            Self.shape(moves: 0...3), Self.shape(moves: 1...33),
        ]
        for index in 0..<bad.count {
            var random: SeededRandom = SeededRandom(seed: Self.seed)
            let before: SeededRandom = random
            #expect(Compiler.generate(bad[index], random: &random) == nil, "shape \(index)")
            #expect(random == before, "shape \(index) drew")
        }
    }

    @Test func unreachableMovesGiveOneRejectionPerAttempt() throws {
        let far: SculptorBandShape = Self.shape(moves: 25...30, attempts: 5)
        for attempt in 0..<5 {
            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed, index: UInt64(attempt)))
            let result = Compiler.candidate(far, band: 1, random: &random, seen: [])
            guard case .failure(let rejection) = result else {
                Issue.record("attempt \(attempt) accepted")
                continue
            }
            #expect(rejection.reason == "noCandidate")
        }
        var shapes: [SculptorBandShape] = Self.smallShapes
        shapes[0] = Self.shape(dials: 1...1, voids: 0...0, ideas: [.amplitudeDial, .phaseDial], moves: 25...30,
                               attempts: 5)
        let manifest: SculptorCurriculumManifest = try Self.smallManifest(shapes: shapes)
        #expect(throws: SculptorCurriculumError.exhausted(band: 0, level: 2, rejections: ["noCandidate": 5])) {
            _ = try Compiler.compileBand(manifest, band: 0)
        }
    }

    // MARK: The spec counterexamples (T-R03G1103-015)

    @Test func cx1RenumberingTwin() throws {
        let level: Level = try Self.build(Self.cx1)
        let target: LoopSetting = Self.cx1.target
        let other: LoopSetting = Self.board([6, 2], [1, 2])
        let first: [LoopPoint] = Loop.samples(level, target)
        let second: [LoopPoint] = Loop.samples(level, other)
        let firstExpected: [LoopPoint] = [LoopPoint(x: 256, y: 0), LoopPoint(x: 242, y: 80), LoopPoint(x: 200, y: 152)]
        let secondExpected: [LoopPoint] = [LoopPoint(x: 242, y: 80), LoopPoint(x: 200, y: 152),
                                           LoopPoint(x: 138, y: 202)]
        #expect(Array(first.prefix(3)) == firstExpected)
        #expect(Array(second.prefix(3)) == secondExpected)
        for index in 0..<24 { #expect(second[index] == first[(index + 1) % 24], "renumbered by one at \(index)") }
        #expect(Compiler.outcomeKey(level, target) == Compiler.outcomeKey(level, other))
        #expect(Compiler.outcomeKey(level, target) != Compiler.outcomeKey(level, Self.board([6, 2], [0, 2])))
        #expect(level.startSetting == other)
        #expect(Self.bruteSolutions(level) == [target, other], "2 solutions")
        let result: SculptorSolverResult = try SinewaveSculptorSolver.solve(level)
        guard case .trivial(let witness) = result else {
            Issue.record("from (1, 2): \(result)")
            return
        }
        #expect(witness.solutionCount == 2 && witness.moves.isEmpty)
        #expect(Self.outcome(Compiler.accept(level, target: target, moves: 1...60, slack: 3)) == "trivial")
        #expect(Compiler.twin(level, target: target) == other)
        #expect(Compiler.repair(Self.cx1, competitor: other) == nil, "no void separates a twin")
    }

    @Test func cx2SilentHarmonic() throws {
        let level: Level = try Self.build(Self.cx2)
        let target: LoopSetting = Self.cx2.target
        let other: LoopSetting = Self.board([5, 0], [0, 4])
        #expect(Loop.samples(level, target) == Loop.samples(level, other), "identical samples at amplitude 0")
        #expect(Self.bruteSolutions(level) == [target, other], "2 solutions")
        let result: SculptorSolverResult = try SinewaveSculptorSolver.solve(level)
        guard case .solved(let witness) = result else {
            Issue.record("cx2: \(result)")
            return
        }
        #expect(witness.solutionCount == 2 && witness.target == target)
        #expect(Self.outcome(Compiler.accept(level, target: target, moves: 1...60, slack: 3)) == "ambiguous")
        #expect(Compiler.twin(level, target: target) == other)
        #expect(Compiler.repair(Self.cx2, competitor: other) == nil, "no void separates a twin")
        #expect(Self.outcome(Compiler.repaired(Self.cx2, band: Self.shape())) == "ambiguous")
    }

    @Test func cx3QuarterTurnCopy() throws {
        let level: Level = try Self.build(Self.cx3)
        let turned: Level = try Self.build(Self.cx3Turned)
        #expect(Self.bruteSolutions(level) == [Self.cx3.target])
        #expect(Self.bruteSolutions(turned) == [Self.cx3Turned.target])
        let settings: [LoopSetting] = Compiler.settings(level)
        let images: [LoopSetting] = Compiler.settings(turned)
        #expect(settings.count == 12 && images.count == 12)
        for index in 0..<settings.count {
            #expect(Self.mapped(settings[index], of: level, turns: 1, reflected: false, shift: 0) == images[index])
            #expect(Loop.physicalJudge(level, settings[index]) == Loop.physicalJudge(turned, images[index]))
            let original: [LoopPoint] = Loop.samples(level, settings[index])
            let shown: [LoopPoint] = Loop.samples(turned, images[index])
            for sample in 0..<24 {
                #expect(shown[sample] == Self.mapped(original[sample], turns: 1, reflected: false))
            }
        }
        for (recipe, built) in [(Self.cx3, level), (Self.cx3Turned, turned)] {
            guard case .success(let witness) = Compiler.accept(built, target: recipe.target, moves: 1...60,
                                                               slack: 3) else {
                Issue.record("cx3 refused")
                continue
            }
            #expect(witness.solutionCount == 1 && witness.moveCount == 4 && witness.target == recipe.target)
            #expect(witness.moves == Self.steps(Self.amp0, 1, 2) + Self.steps(Self.phase0, 1, 2))
        }
        #expect(level.fingerprint != turned.fingerprint)
        #expect(Compiler.geometryKey(level) == Compiler.geometryKey(turned))
        #expect(Compiler.image(level, turns: 1, reflected: false, shift: 0) == turned)
        #expect(Compiler.twin(level, target: Self.cx3.target) == nil)
    }

    // MARK: Images (T-R03G1103-015)

    @Test(arguments: 0..<3) func everyImageAgreesSettingBySetting(index: Int) throws {
        let recipes: [SculptorRecipe] = [Self.a2.recipe, Self.a6.recipe, Self.a9.recipe]
        let level: Level = try Self.build(recipes[index])
        let images: [Level] = Compiler.images(level)
        #expect(images.count == 192)
        #expect(images.first == level, "the level itself first")
        let settings: [LoopSetting] = Compiler.settings(level)
        var position: Int = 0
        for turns in 0..<4 {
            for reflected in [false, true] {
                for shift in 0..<24 {
                    let image: Level = images[position]
                    position += 1
                    #expect(image.id == level.id && image.budget == level.budget)
                    #expect(image.settingCount == level.settingCount)
                    #expect(Compiler.geometryKey(image) == Compiler.geometryKey(level) || position > 1 && false == true
                            || Compiler.geometryKey(image) == Compiler.geometryKey(level))
                    for setting in settings {
                        let carried: LoopSetting = Self.mapped(setting, of: level, turns: turns, reflected: reflected,
                                                               shift: shift)
                        let original: [LoopPoint] = Loop.samples(level, setting)
                        let shown: [LoopPoint] = Loop.samples(image, carried)
                        var exact: Bool = true
                        for sample in 0..<24 where shown[sample] != Self.mapped(original[(sample + shift) % 24],
                                                                                turns: turns, reflected: reflected) {
                            exact = false
                        }
                        #expect(exact, "image \(turns) \(reflected) \(shift) at \(setting.line)")
                        #expect(Self.verdict(Loop.physicalJudge(image, carried))
                                == Self.verdict(Loop.physicalJudge(level, setting)))
                    }
                }
            }
        }
    }

    // MARK: Repair (T-R03G1103-015, 016)

    @Test func repairAddsAPointVoidOffTheTarget() throws {
        let open: Level = try Self.build(Self.a2Open)
        let rival: LoopSetting = Self.board([5, 2], [2, 7])
        #expect(Self.bruteSolutions(open) == [rival, Self.a2Open.target])
        let fixed: SculptorRecipe = try #require(Compiler.repair(Self.a2Open, competitor: rival))
        #expect(fixed == Self.a2.recipe, "the point void (124, 142)")
        #expect(!Compiler.meetsTarget(Self.point(124, 142), open, Self.a2Open.target))
        guard case .success(let settled) = Compiler.repaired(Self.a2Open, band: Self.shape()) else {
            Issue.record("a2Open not repaired")
            return
        }
        #expect(settled == Self.a2.recipe)
        let noVoids: SculptorBandShape = Self.shape(dials: 1...1, voids: 0...0)
        #expect(Self.outcome(Compiler.repaired(Self.a2Open, band: noVoids)) == "ambiguous", "band 1 never repairs")
        #expect(Compiler.repair(Self.a2Open, competitor: Self.a2Open.target) == nil, "the target is no competitor")
        #expect(Compiler.repair(Self.a2Open, competitor: Self.board([7, 2], [2, 7])) == nil, "not a board")

        let narrow: SculptorRecipe = Self.widened(20)
        #expect(Self.bruteSolutions(try Self.build(narrow)).count == 2)
        guard case .success(let one) = Compiler.repaired(narrow, band: Self.shape()) else {
            Issue.record("widened(20) not repaired")
            return
        }
        #expect(one.voids == [Self.point(164, 173)])
        #expect(Self.bruteSolutions(try Self.build(one)) == [narrow.target])
    }

    @Test func repairStopsAtEightVoids() throws {
        let sixty: SculptorRecipe = Self.widened(60)
        #expect(Self.bruteSolutions(try Self.build(sixty)).count == 9)
        let manual: (recipe: SculptorRecipe, rounds: Int) = try Self.handRepair(sixty, limit: 16)
        #expect(manual.rounds == 8)
        guard case .success(let fixed) = Compiler.repaired(sixty, band: Self.shape()) else {
            Issue.record("widened(60) not repaired")
            return
        }
        #expect(fixed == manual.recipe && fixed.voids == Self.wide60Voids)
        #expect(Self.bruteSolutions(try Self.build(fixed)) == [sixty.target])
        #expect(Self.outcome(Compiler.accept(try Self.build(fixed), target: sixty.target, moves: 1...60,
                                             slack: 3)) == "accepted")

        let seventy: SculptorRecipe = Self.widened(70)
        #expect(Self.bruteSolutions(try Self.build(seventy)).count == 10)
        let stuck: (recipe: SculptorRecipe, rounds: Int) = try Self.handRepair(seventy, limit: 16)
        #expect(stuck.rounds == 8 && stuck.recipe.voids.count == 8)
        #expect(Self.bruteSolutions(try Self.build(stuck.recipe)).count == 2, "2 solutions left after 8 voids")
        #expect(Self.outcome(Compiler.repaired(seventy, band: Self.shape())) == "ambiguous")
    }

    @Test func tooManySolutionsAreUncertified() throws {
        let level: Level = try Self.build(Self.uncertifiable)
        #expect(level.settingCount == 69_120)
        #expect(Loop.judge(level, level.startSetting) != .solved)
        let result = Compiler.accept(level, target: Self.uncertifiable.target, moves: 1...60, slack: 3)
        #expect(Self.outcome(result) == "uncertified")
        #expect(Self.outcome(Compiler.repaired(Self.uncertifiable, band: Self.shape())) == "uncertified")
    }

    // MARK: Acceptance (T-R03G1103-008)

    @Test(arguments: 0..<10) func fixtureIsAcceptedExactly(index: Int) throws {
        let fixture: Fixture = Self.fixtures[index]
        let level: Level = try Self.build(fixture.recipe)
        #expect(Self.bruteSolutions(level) == [fixture.recipe.target], "\(fixture.name)")
        let result = Compiler.accept(level, target: fixture.recipe.target, moves: 1...60, slack: fixture.recipe.slack)
        guard case .success(let witness) = result else {
            Issue.record("\(fixture.name) refused: \(result)")
            return
        }
        #expect(witness.target == fixture.recipe.target && witness.solutionCount == 1, "\(fixture.name)")
        #expect(witness.moves == fixture.moves, "\(fixture.name)")
        #expect(witness.moveCount == fixture.moves.count && witness.changedVariables == fixture.changed)
        #expect(witness.contrast == fixture.contrast, "\(fixture.name)")
        let certificate: ProductRefutation = try #require(witness.certificate)
        #expect(try SinewaveSculptorReplay.verifyCertificate(level, certificate) == 1, "\(fixture.name)")
        let final: Level = try Compiler.level(from: fixture.recipe, id: "ss-final",
                                              budget: witness.moveCount + fixture.recipe.slack)
        #expect(SinewaveSculptorReplay.verify(final, witness: witness), "\(fixture.name) replays")
        #expect(Compiler.ideas(level) == fixture.ideas, "\(fixture.name)")
        #expect(Compiler.twin(level, target: fixture.recipe.target) == nil, "\(fixture.name)")
        guard case .success(let settled) = Compiler.repaired(fixture.recipe, band: Self.shape()) else {
            Issue.record("\(fixture.name) not settled")
            return
        }
        #expect(settled == fixture.recipe, "\(fixture.name) settled unchanged")
    }

    @Test func everyAcceptanceRejection() throws {
        let recipe: SculptorRecipe = Self.a2.recipe
        let level: Level = try Self.build(recipe)
        let target: LoopSetting = recipe.target
        let notBoard: LoopSetting = Self.board([7, 2], [2, 7])
        let unsolved: LoopSetting = Self.board([5, 2], [2, 7])
        #expect(Self.outcome(Compiler.accept(level, target: notBoard, moves: 1...60, slack: 3)) == "targetFails")
        #expect(Self.outcome(Compiler.accept(level, target: unsolved, moves: 1...60, slack: 3)) == "targetFails")
        let early = Compiler.accept(level, target: unsolved, moves: 1...60, slack: 3, budget: 0)
        #expect(Self.outcome(early) == "targetFails", "the target is judged before any solve")
        #expect(Self.outcome(Compiler.accept(level, target: target, moves: 3...5, slack: 3)) == "outOfBand")
        #expect(Self.outcome(Compiler.accept(level, target: target, moves: 1...60, slack: 59)) == "overBudget")
        #expect(Self.outcome(Compiler.accept(level, target: target, moves: 1...60, slack: 58)) == "accepted")
        #expect(Self.outcome(Compiler.accept(level, target: target, moves: 1...60, slack: -2)) == "unverified")
        let refused = Compiler.accept(level, target: target, moves: 1...60, slack: 3, budget: 0)
        #expect(Self.outcome(refused) == "invalidLevel", "a thrown SculptorSolverError")
        let starved = Compiler.accept(level, target: target, moves: 1...60, slack: 3, budget: 1)
        #expect(Self.outcome(starved) == "undecided")
        let trivial: Level = try Self.build(Self.cx1)
        #expect(Self.outcome(Compiler.accept(trivial, target: Self.cx1.target, moves: 1...60, slack: 3)) == "trivial")
        let pair: Level = try Self.build(Self.cx2)
        #expect(Self.outcome(Compiler.accept(pair, target: Self.cx2.target, moves: 1...60, slack: 3)) == "ambiguous")
        guard case .success(let witness) = Compiler.accept(level, target: target, moves: 1...60, slack: 3) else {
            Issue.record("a2 refused")
            return
        }
        #expect(witness.target == target)
        let final: Level = try Compiler.level(from: recipe, id: "ss-final", budget: witness.moveCount + 3)
        #expect(SinewaveSculptorReplay.verify(final, witness: witness))
    }

    @Test func seededCandidatesAreKeyedAndRefusedWhenSeenOrUntaught() throws {
        let shape: SculptorBandShape = Manifest.standard.shapes[2]
        var accepted: Int = 0
        var untaught: Int = 0
        for attempt in 0..<80 where accepted < 3 {
            let drawSeed: UInt64 = SeedDerivation.derive(Self.seed, index: UInt64(10_000 + attempt))
            var random: SeededRandom = SeededRandom(seed: drawSeed)
            guard case .success(let found) = Compiler.candidate(shape, band: 2, random: &random, seen: []) else {
                continue
            }
            accepted += 1
            let level: Level = try Self.build(found.value.recipe)
            #expect(found.key == Compiler.geometryKey(level) && found.fingerprint == level.fingerprint)
            #expect(found.order == found.value.witness.moveCount)
            #expect(Self.bruteSolutions(level) == [found.value.recipe.target], "brute force agrees")
            for known in [found.key, found.fingerprint] {
                var again: SeededRandom = SeededRandom(seed: drawSeed)
                let repeated = Compiler.candidate(shape, band: 2, random: &again, seen: [known])
                guard case .failure(let rejection) = repeated else {
                    Issue.record("a seen candidate was accepted")
                    continue
                }
                #expect(rejection.reason == "duplicate")
            }
            if !Compiler.isTaught(Compiler.ideas(level), band: 0) {
                var early: SeededRandom = SeededRandom(seed: drawSeed)
                guard case .failure(let rejection) = Compiler.candidate(shape, band: 0, random: &early,
                                                                        seen: []) else {
                    Issue.record("an untaught candidate was accepted")
                    continue
                }
                #expect(rejection.reason == "untaught")
                untaught += 1
            }
        }
        #expect(accepted == 3)
        #expect(untaught >= 1)
    }

    // MARK: Geometry key (T-R03G1103-015, 016)

    @Test func geometryKeyIgnoresIdBudgetAndVoidOrder() throws {
        var keys: Set<String> = []
        for fixture in Self.fixtures {
            let level: Level = try Self.build(fixture.recipe)
            let key: String = Compiler.geometryKey(level)
            #expect(key.count == 64, "\(fixture.name)")
            let renamed: Level = try Compiler.level(from: fixture.recipe, id: "ss-042", budget: 11)
            #expect(Compiler.geometryKey(renamed) == key, "\(fixture.name)")
            var windows: [Level.Box] = fixture.recipe.windows
            let first: Level.Box = windows[0]
            windows[0] = Self.box(first.xLo - 1, first.xHi, first.yLo, first.yHi)
            #expect(Compiler.geometryKey(try Self.build(fixture.recipe.replacingWindows(windows))) != key)
            keys.insert(key)
        }
        #expect(keys.count == Self.fixtures.count)
        let many: SculptorRecipe = Self.widened(60).replacingVoids(Self.wide60Voids)
        let reordered: SculptorRecipe = many.replacingVoids(Self.wide60Voids.reversed())
        let manyKey: String = Compiler.geometryKey(try Self.build(many))
        #expect(Compiler.geometryKey(try Self.build(reordered)) == manyKey, "void order")
        var moved: [Level.Box] = Self.wide60Voids
        moved[0] = Self.point(116, 186)
        #expect(Compiler.geometryKey(try Self.build(many.replacingVoids(moved))) != manyKey, "a moved void")
    }

    @Test func geometryKeyUnderTheExactSymmetries() throws {
        let key: String = Compiler.geometryKey(try Self.build(Self.cx3))
        let copies: [(String, SculptorRecipe)] = [("quarter turn", Self.cx3Turned), ("reflection", Self.cx3Reflected),
                                                  ("renumbering", Self.cx3Renumbered)]
        for (name, copy) in copies {
            let level: Level = try Self.build(copy)
            #expect(Compiler.geometryKey(level) == key, "\(name)")
            #expect(level.fingerprint != (try Self.build(Self.cx3)).fingerprint, "\(name)")
            #expect(Self.bruteSolutions(level) == [copy.target], "\(name): 1 solution")
            guard case .success(let witness) = Compiler.accept(level, target: copy.target, moves: 1...60,
                                                               slack: 3) else {
                Issue.record("\(name) refused")
                continue
            }
            #expect(witness.moveCount == 4, "\(name)")
        }
    }

    // MARK: Ideas (T-R03G1103-020)

    @Test func ideasAreIntroducedBandByBand() throws {
        let bands: [[SculptorIdea]] = [[.amplitudeDial, .phaseDial], [.void, .twoDials], [.counterRotation, .silence],
                                       [.threeDials, .windowChain], [.fourHarmonics, .practice]]
        for band in 0..<bands.count {
            for idea in bands[band] {
                #expect(Compiler.introduction(of: idea) == band, "\(idea)")
                #expect(Compiler.isTaught([idea], band: band) && !Compiler.isTaught([idea], band: band - 1))
            }
        }
        #expect(Set(SculptorIdea.allCases).count == 10)
        #expect(Compiler.isTaught([], band: -1))
        var covered: Set<SculptorIdea> = []
        for fixture in Self.fixtures {
            let used: Set<SculptorIdea> = Compiler.ideas(try Self.build(fixture.recipe))
            #expect(used == fixture.ideas, "\(fixture.name)")
            #expect(!used.contains(.practice))
            covered.formUnion(used)
        }
        #expect(covered.count == 9, "one level per idea")
        let spec: VarietySpec = Compiler.varietySpec
        #expect(spec.scope == "r03-g11" && spec.palettes.count == 5 && spec.ranges.count == 3)
    }

    // MARK: Compilation (T-R03G1103-008, 023)

    @Test func smallManifestCompilesBandByBand() throws {
        let manifest: SculptorCurriculumManifest = try Self.smallManifest()
        var entries: [SculptorCurriculumEntry] = []
        var rejections: [String: Int] = [:]
        for band in 0..<5 {
            let part = try Compiler.compileDetailed(manifest, band: band)
            #expect(part.entries.count == 20, "band \(band)")
            #expect(try Compiler.compileBand(manifest, band: band) == part.entries, "band \(band)")
            entries.append(contentsOf: part.entries)
            for (key, count) in part.rejections { rejections[key, default: 0] += count }
        }
        let catalog: SinewaveSculptorCurriculum = try Compiler.compile(manifest)
        #expect(catalog.entries == entries)
        #expect(catalog.rejections == rejections)
        #expect(catalog.id == manifest.id && catalog.seed == manifest.seed)
        let palettes: Set<String> = Set(Compiler.varietySpec.palettes)
        var keys: Set<String> = []
        for index in 0..<entries.count {
            let entry: SculptorCurriculumEntry = entries[index]
            #expect(entry.index == index && entry.band == index / 20)
            #expect(entry.level.id == CurriculumText.levelID(prefix: "ss", index: index))
            #expect(entry.world == index / 10 + 1 && entry.tier == entry.world)
            #expect(entry.authored == (index % 20 < 2))
            #expect(entry.moveCount == entry.moves.count && entry.solutionCount == 1)
            #expect(entry.level.budget >= entry.moveCount && entry.level.budget <= 60)
            #expect(palettes.contains(entry.palette))
            #expect(Compiler.isTaught(Compiler.ideas(entry.level), band: entry.band))
            if entry.authored {
                #expect(entry.idea == Self.smallAuthored[entry.band * 2 + index % 20].idea)
                #expect(entry.level.budget == entry.moveCount + 3)
            } else {
                #expect(entry.idea == nil && entry.note == nil)
                #expect(manifest.shapes[entry.band].moves.contains(entry.moveCount))
                #expect(entry.level.budget == entry.moveCount + manifest.shapes[entry.band].slack)
            }
            if index % 20 >= 3 && entries[index - 1].authored == false {
                #expect(entries[index - 1].moveCount <= entry.moveCount, "generated order")
            }
            let witness: SculptorWitness = SculptorWitness(
                target: entry.target, moves: entry.moves, changedVariables: entry.changedVariables,
                solutionCount: entry.solutionCount, work: entry.work, contrast: entry.contrast, certificate: nil,
                contradictsFlag: false)
            #expect(SinewaveSculptorReplay.verify(entry.level, witness: witness), "\(entry.level.id)")
            keys.insert(Compiler.geometryKey(entry.level))
        }
        #expect(keys.count == 100)
        print("PROBE compiler-small-manifest rejections \(rejections)")
    }

    @Test func authoredRecipesAreRefusedWithTheirReason() throws {
        var ambiguous: [SculptorRecipe] = Self.smallAuthored
        ambiguous[2] = Self.cx2.tagged(.void, note: "Twin.")
        let first: SculptorCurriculumManifest = try Self.smallManifest(authored: ambiguous)
        #expect(throws: SculptorCurriculumError.recipe(index: 2, reason: "ambiguous")) {
            _ = try Compiler.compileBand(first, band: 1)
        }

        var early: [SculptorRecipe] = Self.smallAuthored
        early[0] = Self.a8.recipe.tagged(.amplitudeDial, note: "Too early.")
        let second: SculptorCurriculumManifest = try Self.smallManifest(authored: early)
        #expect(throws: SculptorCurriculumError.recipe(index: 0, reason: "untaught")) {
            _ = try Compiler.compileBand(second, band: 0)
        }

        var repeated: [SculptorRecipe] = Self.smallAuthored
        repeated[1] = repeated[0]
        let third: SculptorCurriculumManifest = try Self.smallManifest(authored: repeated)
        #expect(throws: SculptorCurriculumError.recipe(index: 1, reason: "duplicate")) {
            _ = try Compiler.compileBand(third, band: 0)
        }

        var seen: Set<String> = []
        let checked = try Compiler.checkAuthored(Self.smallAuthored[0], index: 0, band: 0, seen: &seen)
        #expect(checked.witness.moves == Self.a0.moves && seen.count == 2)
        #expect(throws: SculptorCurriculumError.recipe(index: 0, reason: "duplicate")) {
            _ = try Compiler.checkAuthored(Self.smallAuthored[0], index: 0, band: 0, seen: &seen)
        }
        #expect(throws: SculptorCurriculumError.shape(band: 5, reason: "band")) {
            _ = try Compiler.compileBand(first, band: 5)
        }
    }

    @Test func imageAcrossBandsIsADuplicate() throws {
        let level: Level = try Self.build(Self.a6.recipe)
        let image: Level = try #require(Compiler.image(level, turns: 1, reflected: true, shift: 5))
        let target: LoopSetting = Self.mapped(Self.a6.recipe.target, of: level, turns: 1, reflected: true, shift: 5)
        let copy: SculptorRecipe = SculptorRecipe(harmonics: image.harmonics, windows: image.windows,
                                                  voids: image.voids, target: target, slack: 3,
                                                  idea: .fourHarmonics, note: "Its image.")
        #expect(Self.bruteSolutions(try Self.build(copy)) == [target], "the image is the same puzzle")
        var authored: [SculptorRecipe] = Self.smallAuthored
        authored[8] = copy
        let manifest: SculptorCurriculumManifest = try Self.smallManifest(authored: authored)
        #expect(throws: SculptorCurriculumError.exhausted(band: 4, level: 80, rejections: ["duplicate": 1])) {
            _ = try Compiler.compile(manifest)
        }
    }
}

fileprivate extension SculptorRecipe {
    /// This recipe with another target.
    func retargeted(_ target: LoopSetting) -> SculptorRecipe {
        SculptorRecipe(harmonics: harmonics, windows: windows, voids: voids, target: target, slack: slack, idea: idea,
                       note: note)
    }

    /// This recipe with other windows.
    func replacingWindows(_ windows: [SinewaveSculptorLevel.Box]) -> SculptorRecipe {
        SculptorRecipe(harmonics: harmonics, windows: windows, voids: voids, target: target, slack: slack, idea: idea,
                       note: note)
    }

    /// This recipe with other voids.
    func replacingVoids(_ voids: [SinewaveSculptorLevel.Box]) -> SculptorRecipe {
        SculptorRecipe(harmonics: harmonics, windows: windows, voids: voids, target: target, slack: slack, idea: idea,
                       note: note)
    }

    /// This recipe with an idea tag and a note.
    func tagged(_ idea: SculptorIdea, note: String) -> SculptorRecipe {
        SculptorRecipe(harmonics: harmonics, windows: windows, voids: voids, target: target, slack: slack, idea: idea,
                       note: note)
    }
}
