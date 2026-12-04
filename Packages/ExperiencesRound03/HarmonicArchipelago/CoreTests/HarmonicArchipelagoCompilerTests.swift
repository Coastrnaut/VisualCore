// HarmonicArchipelagoCompilerTests — feature R03-G04-03 T-R03G0403-008 (agent B) (FR-R03G0403-003 … 009, 011;
// SC-R03G0403-001 … 003, 005, 007; clarifications 2 … 4; research D2, D3, D8; contracts/curriculum.md). The
// compiler's pieces on fixed and seeded inputs, never the full catalog (the curriculum tests compile that, one band
// per case):
// - construction: 6 fixed recipes (one bridge; a −1 tune; a shared island with clearance; a storm; a fixed overtone;
//   drift 16) give exactly their parts as a level and their target solves; the level's own refusals pass through;
// - generation: 20 seeded draws per standard band shape stay inside the shape (islands in neighbouring lattice cells,
//   tree bridges, tuned count with mode and step counts, amplitudes, phase residues 1,024 … 7,168 modulo 8,192,
//   overtones, stones, volumes, clearance, drift, segments, slack); every target passes its stones and misses its
//   volumes at all 7 ticks (only an unsteered clearance crossing may fail it, and at most 1 in 5 do); the start's tune
//   distance lies in the shape's tunes; the same seed gives the same recipe and state;
// - repair: a mirror level (modes [1, 2] of amplitude u, a base-line stone at sample 4) with 6 solving settings becomes
//   unique after one added stone on the target's crest at sample 2 (orders renumbered); a low-amplitude copy has no
//   raised sample and no clear competitor sample, so it stays ambiguous; a stoneless level gets one storm volume on
//   its first competitor's walkway only when the shape allows a volume;
// - acceptance: targetFails (wrong count, out of range, a target that does not solve), trivial, ambiguous, outOfBand,
//   overBudget and accepted levels; "unsolvable" and "noContrast" cannot follow the target check and the ambiguity
//   check, shown on the levels that would give them; every accepted level's certificate re-checks to 1 with
//   `HarmonicArchipelagoReplay.verifyCertificate` and an in-test brute force over every setting (at most 4,096) with
//   the public judge finds exactly the witness target at the witness's tune count; seeded band 1 and 2 candidates that
//   pass every check pass the same brute force;
// - geometry key: equal for levels differing only in id and starts, different when a stone or a volume moves; ideas:
//   the data model's idea-use rules; ids, the variety plan (research D8), a band outside the manifest and an
//   unfillable band (tunes 30 … 30 in band 1, one attempt) refused with the shared filler's counts.
// The fixed levels' solution counts and repairs come from an independent float model of the rules (margins of at
// least 100 grid units). Solver work is kept small: about 30 solves of levels with at most 144 settings; generation
// checks judge the target instead of solving it. Explicit types, plain loops, no nested closures.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import HarmonicArchipelagoCore

@Suite struct HarmonicArchipelagoCompilerTests {
    typealias Compiler = HarmonicArchipelagoCompiler
    typealias Level = HarmonicArchipelagoLevel
    typealias Fx = ArchipelagoFixtures

    /// The fixed seed of the seeded draws.
    static let seed: UInt64 = 0x5230_3347_3034_0300
    /// Seeded generate draws per band shape.
    static let drawsPerShape: Int = 20
    /// Seeded attempts per band when looking for accepted candidates.
    static let acceptAttempts: Int = 12
    /// The largest setting count the brute force enumerates.
    static let bruteCap: Int = 4_096
    /// The generation unit u.
    static let u: Int = HarmonicArchipelagoCompiler.unit

    // MARK: Builders

    /// A recipe of slack 3 without idea or note; the target from its mode indices and phase steps.
    static func recipe(_ islands: [ArchipelagoIsland], _ bridges: [ArchipelagoBridge],
                       stones: [ArchipelagoStone] = [], volumes: [ArchipelagoVolume] = [], clearance: Int = 0,
                       drift: Int = 0, modes: [Int], steps: [Int], slack: Int = 3) -> ArchipelagoRecipe {
        ArchipelagoRecipe(islands: islands, bridges: bridges, stones: stones, volumes: volumes, clearance: clearance,
                          drift: drift, target: ArchipelagoSettings(modes: modes, steps: steps), slack: slack,
                          idea: nil, note: nil)
    }

    /// `recipe` with island 0 starting at mode index `mode` and phase step `step`.
    static func withStart(_ recipe: ArchipelagoRecipe, mode: Int, step: Int) -> ArchipelagoRecipe {
        var islands: [ArchipelagoIsland] = recipe.islands
        let first: ArchipelagoIsland = islands[0]
        islands[0] = ArchipelagoIsland(anchor: first.anchor, amplitude: first.amplitude, modes: first.modes,
                                       startMode: mode, steps: first.steps, startStep: step, phase: first.phase)
        return ArchipelagoRecipe(islands: islands, bridges: recipe.bridges, stones: recipe.stones,
                                 volumes: recipe.volumes, clearance: recipe.clearance, drift: recipe.drift,
                                 target: recipe.target, slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }

    /// `recipe` with `stones` and `volumes` in place of its own.
    static func withParts(_ recipe: ArchipelagoRecipe, stones: [ArchipelagoStone],
                          volumes: [ArchipelagoVolume]) -> ArchipelagoRecipe {
        ArchipelagoRecipe(islands: recipe.islands, bridges: recipe.bridges, stones: stones, volumes: volumes,
                          clearance: recipe.clearance, drift: recipe.drift, target: recipe.target,
                          slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }

    /// `recipe` with the target `modes` / `steps`.
    static func withTarget(_ recipe: ArchipelagoRecipe, modes: [Int], steps: [Int]) -> ArchipelagoRecipe {
        ArchipelagoRecipe(islands: recipe.islands, bridges: recipe.bridges, stones: recipe.stones,
                          volumes: recipe.volumes, clearance: recipe.clearance, drift: recipe.drift,
                          target: ArchipelagoSettings(modes: modes, steps: steps), slack: recipe.slack,
                          idea: recipe.idea, note: recipe.note)
    }

    // MARK: Fixed recipes (8 segments; checked with the float model of the rules)

    /// The mode-1 crest stone of the span, (4,000, 0, 2,000), radius 100.
    static let crest: ArchipelagoStone = Fx.stone(0, 0, Fx.point(4_000, 0, 2_000), radius: 100)

    /// One bridge from the driver (modes [1, 2], 4 steps, start mode index 1, step 2) to a quiet island; only mode
    /// index 0, step 0 of 8 settings passes the crest; witness +1 on the mode, +1, +1 on the phase (3 tunes).
    static func oneBridge() -> ArchipelagoRecipe {
        recipe([Fx.driver(Fx.west, startMode: 1, startStep: 2), Fx.quiet(Fx.east)], [Fx.bridge(0, 1)],
               stones: [crest], modes: [0, 0], steps: [0, 0])
    }

    /// Modes [1, 2, 3] from mode index 1: stones at sample 2 (2,000, 0, 1,707) and the crest; only mode index 0,
    /// step 0 of 12 passes both (mode 3 at step 0 misses the crest, at step 2 the first stone); one −1 tune.
    static func tuneBack() -> ArchipelagoRecipe {
        recipe([Fx.driver(Fx.west, modes: [1, 2, 3], startMode: 1), Fx.quiet(Fx.east)], [Fx.bridge(0, 1)],
               stones: [Fx.stone(0, 0, Fx.point(2_000, 0, 1_707), radius: 100),
                        Fx.stone(0, 1, Fx.point(4_000, 0, 2_000), radius: 100)], modes: [0, 0],
               steps: [0, 0])
    }

    /// The driver on two bridges (to `east` and `north`), a crest stone on each, clearance 300 (3 tunes).
    static func sharedIsland() -> ArchipelagoRecipe {
        recipe([Fx.driver(Fx.west, startMode: 1, startStep: 2), Fx.quiet(Fx.east), Fx.quiet(Fx.north)],
               [Fx.bridge(0, 1), Fx.bridge(0, 2)],
               stones: [crest, Fx.stone(1, 0, Fx.point(0, 4_000, 2_000), radius: 100)], clearance: 300,
               modes: [0, 0, 0], steps: [0, 0, 0])
    }

    /// The span with a storm sphere at the mirrored crest (4,000, 0, 0), radius 300 (3 tunes).
    static func storm() -> ArchipelagoRecipe {
        recipe([Fx.driver(Fx.west, startMode: 1, startStep: 2), Fx.quiet(Fx.east)], [Fx.bridge(0, 1)],
               stones: [crest], volumes: [Fx.volume(Fx.point(4_000, 0, 0), Fx.point(4_000, 0, 0), radius: 300)],
               modes: [0, 0], steps: [0, 0])
    }

    /// The span whose bridge holds the fixed mode 2 of amplitude 400 at phase 16,384 (adds 0 at drift 0; 3 tunes).
    static func overtone() -> ArchipelagoRecipe {
        recipe([Fx.driver(Fx.west, startMode: 1, startStep: 2), Fx.quiet(Fx.east)],
               [Fx.bridge(0, 1, fixed: [Fx.mode(2, 400, 16_384)])], stones: [crest], modes: [0, 0], steps: [0, 0])
    }

    /// A driver of amplitude 10,000 at drift 16 (the crest moves under a unit over the 7 ticks), a stone at
    /// (4,000, 0, 11,000), radius 150 (3 tunes).
    static func drifting() -> ArchipelagoRecipe {
        recipe([Fx.driver(Fx.west, amplitude: 10_000, startMode: 1, startStep: 2), Fx.quiet(Fx.east)],
               [Fx.bridge(0, 1)], stones: [Fx.stone(0, 0, Fx.point(4_000, 0, 11_000), radius: 150)], drift: 16,
               modes: [0, 0], steps: [0, 0])
    }

    /// The 6 fixed recipes, their witness tune counts and the ideas their levels use.
    static func fixtures() -> [(recipe: ArchipelagoRecipe, tunes: Int, ideas: Set<ArchipelagoIdea>)] {
        var result: [(recipe: ArchipelagoRecipe, tunes: Int, ideas: Set<ArchipelagoIdea>)] = []
        let one: Set<ArchipelagoIdea> = [.oneBridge]
        let back: Set<ArchipelagoIdea> = [.oneBridge, .tuneBack]
        let shared: Set<ArchipelagoIdea> = [.oneBridge, .sharedIsland, .clearance]
        let stormy: Set<ArchipelagoIdea> = [.oneBridge, .storm]
        let fixed: Set<ArchipelagoIdea> = [.oneBridge, .overtone]
        let moving: Set<ArchipelagoIdea> = [.oneBridge, .drift]
        result.append((recipe: oneBridge(), tunes: 3, ideas: one))
        result.append((recipe: tuneBack(), tunes: 1, ideas: back))
        result.append((recipe: sharedIsland(), tunes: 3, ideas: shared))
        result.append((recipe: storm(), tunes: 3, ideas: stormy))
        result.append((recipe: overtone(), tunes: 3, ideas: fixed))
        result.append((recipe: drifting(), tunes: 3, ideas: moving))
        return result
    }

    /// The far-scale anchors of the repair levels: (0, 0, 3u) and (4u, 0, 3u), 8 segments of 8,192 apart.
    static let farWest: GridPoint = Fx.point(0, 0, 49_152)
    static let farEast: GridPoint = Fx.point(65_536, 0, 49_152)

    /// The mirror level: a driver of amplitude `amplitude` (modes [1, 2], 4 steps, phase 0, start mode index 0,
    /// step 0) to a quiet island, one base-line stone at sample 4 (32,768, 0, 49,152) of radius u/8; target mode
    /// index 1 (mode 2), step 0. At amplitude u its 6 solving settings are mode 1 at the flat steps 1 and 3 and mode 2
    /// at every step (sin 2π · 4 / 8 = 0); the repair's stone at sample 2 (mode 2's crest) leaves only the target.
    static func mirror(amplitude: Int = 16_384) -> ArchipelagoRecipe {
        recipe([Fx.driver(farWest, amplitude: amplitude), Fx.quiet(farEast)], [Fx.bridge(0, 1)],
               stones: [Fx.stone(0, 0, Fx.point(32_768, 0, 49_152), radius: 2_048)], modes: [1, 0], steps: [0, 0])
    }

    /// The stoneless level: a driver of amplitude 8,192 at phase 4,096 (modes [1, 2], 4 steps, start mode index 0,
    /// step 1) to a quiet island; every one of its 8 settings solves; target mode index 0, step 1, whose lift stays
    /// under u/4 (at most 8,192 · cos 112.5° ≈ 3,135), so no stone fits and the first competitor (0, 0) gets a volume.
    static func stoneless() -> ArchipelagoRecipe {
        let driver: ArchipelagoIsland = Fx.island(farWest, amplitude: 8_192, modes: [1, 2], startMode: 0, steps: 4,
                                                  startStep: 1, phase: 4_096)
        return recipe([driver, Fx.quiet(farEast)], [Fx.bridge(0, 1)], modes: [0, 0], steps: [1, 0])
    }

    /// A repair test shape: 2 islands, 1 tuned of 2 modes and 4 steps, 8 segments, `volumes` volumes, tunes 1 … 3.
    static func repairShape(volumes: ClosedRange<Int>) -> ArchipelagoBandShape {
        ArchipelagoBandShape(name: "repair", islands: 2, tuned: 1...1, modeCount: 2, stepCount: 4,
                             stonesPerBridge: 1...6, volumes: volumes, clearance: false, overtones: 0...0,
                             drift: 0...0, segments: 8, tunes: 1...3, slack: 3, attempts: 10)
    }

    // MARK: Helpers

    /// The level of `recipe` with id "ha-test" and `budget`, or nil (recorded as an issue).
    static func build(_ recipe: ArchipelagoRecipe, budget: Int = 50) -> Level? {
        do {
            return try Compiler.level(from: recipe, id: "ha-test", budget: budget)
        } catch {
            Issue.record("recipe refused: \(error)")
            return nil
        }
    }

    /// The level refusal of `recipe` with `id` and `budget`, or nil when it is accepted.
    static func refusal(_ recipe: ArchipelagoRecipe, id: String, budget: Int) -> HarmonicArchipelagoError? {
        do {
            _ = try Compiler.level(from: recipe, id: id, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// The product over islands of modes · steps.
    static func settingCount(_ level: Level) -> Int {
        var total: Int = 1
        for island in level.islands { total *= island.modes.count * island.steps }
        return total
    }

    /// The tune distance Σ `RingTurns.distance` over every control from `a` to `b`.
    static func distance(_ level: Level, from a: ArchipelagoSettings, to b: ArchipelagoSettings) -> Int {
        var total: Int = 0
        for index in 0..<level.islands.count {
            let island: ArchipelagoIsland = level.islands[index]
            total += RingTurns.distance(from: a.modes[index], to: b.modes[index], count: island.modes.count)
            total += RingTurns.distance(from: a.steps[index], to: b.steps[index], count: island.steps)
        }
        return total
    }

    /// Every setting of `level` (odometer order: islands in order, mode then step, the last fastest) judged with the
    /// public judge; the solving ones.
    static func bruteSolutions(_ level: Level) -> [ArchipelagoSettings] {
        let count: Int = level.islands.count
        var modes: [Int] = Array(repeating: 0, count: count)
        var steps: [Int] = Array(repeating: 0, count: count)
        var solutions: [ArchipelagoSettings] = []
        for _ in 0..<settingCount(level) {
            let settings: ArchipelagoSettings = ArchipelagoSettings(modes: modes, steps: steps)
            if HarmonicArchipelagoField.judge(level, settings: settings).isSolved { solutions.append(settings) }
            var island: Int = count - 1
            while island >= 0 {
                steps[island] += 1
                if steps[island] < level.islands[island].steps { break }
                steps[island] = 0
                modes[island] += 1
                if modes[island] < level.islands[island].modes.count { break }
                modes[island] = 0
                island -= 1
            }
        }
        return solutions
    }

    /// The acceptance outcome of `recipe`'s level: the rejection key or "accepted".
    static func outcome(_ recipe: ArchipelagoRecipe, tunes: ClosedRange<Int>, slack: Int = 3) -> String {
        guard let level = build(recipe) else { return "refused" }
        switch Compiler.accept(level, target: recipe.target, tunes: tunes, slack: slack) {
        case .success: return "accepted"
        case .failure(let rejection): return rejection.reason
        }
    }

    /// The witness of an accepted recipe at tunes 1 … 50, or nil (recorded as an issue).
    static func acceptedWitness(_ recipe: ArchipelagoRecipe, level: Level) -> ArchipelagoWitness? {
        switch Compiler.accept(level, target: recipe.target, tunes: 1...50, slack: recipe.slack) {
        case .success(let witness):
            return witness
        case .failure(let rejection):
            Issue.record("rejected: \(rejection.reason)")
            return nil
        }
    }

    /// An accepted level's witness against the replay, the certificate re-check and the brute force with the public
    /// judge (levels of at most 4,096 settings).
    static func confirmAccepted(_ level: Level, witness: ArchipelagoWitness) {
        #expect(witness.solvingSettings == 1)
        #expect(HarmonicArchipelagoReplay.verify(level, witness: witness))
        if let certificate = witness.certificate {
            do {
                let proven: Int = try HarmonicArchipelagoReplay.verifyCertificate(level, certificate)
                #expect(proven == 1)
            } catch {
                Issue.record("certificate refused: \(error)")
            }
        } else {
            Issue.record("no certificate")
        }
        guard settingCount(level) <= bruteCap else { return }
        let solutions: [ArchipelagoSettings] = bruteSolutions(level)
        let expected: [ArchipelagoSettings] = [witness.target]
        #expect(solutions == expected)
        #expect(distance(level, from: level.startSettings, to: witness.target) == witness.tuneCount)
    }

    // MARK: Construction

    @Test func levelsCarryTheirRecipeAndTheTargetSolves() {
        let fixtures: [(recipe: ArchipelagoRecipe, tunes: Int, ideas: Set<ArchipelagoIdea>)] = Self.fixtures()
        #expect(fixtures.count == 6)
        for fixture in fixtures {
            let recipe: ArchipelagoRecipe = fixture.recipe
            guard let level = Self.build(recipe, budget: 12) else { continue }
            #expect(level.id == "ha-test")
            #expect(level.budget == 12)
            #expect(level.islands == recipe.islands)
            #expect(level.bridges == recipe.bridges)
            #expect(level.stones == recipe.stones)
            #expect(level.volumes == recipe.volumes)
            #expect(level.clearance == recipe.clearance)
            #expect(level.drift == recipe.drift)
            #expect(!level.certifiedImpossible)
            #expect(HarmonicArchipelagoField.judge(level, settings: recipe.target).isSolved)
        }
        let base: ArchipelagoRecipe = Self.oneBridge()
        #expect(Self.refusal(base, id: "Bad", budget: 50) == HarmonicArchipelagoError(field: "id"))
        #expect(Self.refusal(base, id: "ha-test", budget: 0) == HarmonicArchipelagoError(field: "budget"))
        let lost: ArchipelagoRecipe = Self.withParts(base, stones: [Fx.stone(1, 0, Fx.point(0, 0, 0), radius: 10)],
                                                     volumes: [])
        #expect(Self.refusal(lost, id: "ha-test", budget: 50) == HarmonicArchipelagoError(field: "stone.bridge"))
    }

    // MARK: Generation

    @Test func seededDrawsStayInsideTheirShape() {
        let shapes: [ArchipelagoBandShape] = ArchipelagoCurriculumManifest.standard.shapes
        #expect(shapes.count == 5)
        for band in 0..<shapes.count {
            let shape: ArchipelagoBandShape = shapes[band]
            var produced: Int = 0
            var solved: Int = 0
            for draw in 0..<Self.drawsPerShape {
                let index: UInt64 = UInt64(band * Self.drawsPerShape + draw)
                var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed, index: index))
                guard let recipe = Compiler.generate(shape, random: &random) else { continue }
                produced += 1
                if Self.checkInside(recipe, shape: shape) { solved += 1 }
            }
            // The float model of the clarification-2 table produces about 91, 85, 73, 72 and 25 % of draws (band 5
            // mostly lacks raised samples on its 8-segment bridges), and about 98 % of their targets solve.
            let least: Int = band < 4 ? 5 : 1
            #expect(produced >= least, "band \(band) produced \(produced)")
            #expect(solved * 5 >= produced * 4, "band \(band) solved \(solved) of \(produced)")
        }
    }

    /// The same seed gives the same recipe and leaves the same generator state.
    @Test func generationIsDeterministic() {
        let shapes: [ArchipelagoBandShape] = ArchipelagoCurriculumManifest.standard.shapes
        for band in 0..<shapes.count {
            var first: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed, index: UInt64(band)))
            var second: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed, index: UInt64(band)))
            let a: ArchipelagoRecipe? = Compiler.generate(shapes[band], random: &first)
            let b: ArchipelagoRecipe? = Compiler.generate(shapes[band], random: &second)
            #expect(a == b)
            #expect(first == second)
        }
    }

    /// Every bound of `shape` on `recipe`, the target's stones and volumes at every tick and the start's tune
    /// distance; true when the target solves (a failure may only be a clearance crossing).
    static func checkInside(_ recipe: ArchipelagoRecipe, shape: ArchipelagoBandShape) -> Bool {
        #expect(recipe.slack == shape.slack)
        #expect(recipe.idea == nil)
        #expect(recipe.note == nil)
        #expect(recipe.islands.count == shape.islands)
        #expect(recipe.clearance == (shape.clearance ? u / 8 : 0))
        #expect(shape.drift.contains(recipe.drift))
        let cell: Int = 4 * u
        var tuned: Int = 0
        for index in 0..<recipe.islands.count {
            let island: ArchipelagoIsland = recipe.islands[index]
            #expect(island.anchor.x % cell == 0 && abs(island.anchor.x / cell) <= 3)
            #expect(island.anchor.y % cell == 0 && abs(island.anchor.y / cell) <= 3)
            #expect(island.anchor.z % u == 0 && island.anchor.z / u >= 2 && island.anchor.z / u <= 6)
            for other in 0..<index {
                let earlier: GridPoint = recipe.islands[other].anchor
                #expect(earlier.x != island.anchor.x || earlier.y != island.anchor.y)
            }
            for mode in island.modes { #expect(mode >= 1 && mode <= 6) }
            if island.isAdjustable {
                tuned += 1
                #expect(island.modes.count == shape.modeCount)
                #expect(island.steps == shape.stepCount)
                #expect(island.amplitude % 2 == 0 && island.amplitude >= u / 2 && island.amplitude <= u)
                let residue: Int = island.phase % 8_192
                #expect(residue >= 1_024 && residue <= 7_168)
            } else {
                #expect(island.modes.count == 1 && island.steps == 1)
                #expect(island.amplitude % 2 == 0 && island.amplitude >= u / 4 && island.amplitude <= u / 2)
                #expect(island.startMode == 0 && island.startStep == 0)
                #expect(recipe.target.modes[index] == 0 && recipe.target.steps[index] == 0)
            }
        }
        #expect(shape.tuned.contains(tuned))
        #expect(recipe.bridges.count == shape.islands - 1)
        var overtones: Int = 0
        for index in 0..<recipe.bridges.count {
            let bridge: ArchipelagoBridge = recipe.bridges[index]
            #expect(bridge.to == index + 1 && bridge.from >= 0 && bridge.from <= index)
            #expect(bridge.segments == shape.segments)
            if bridge.from >= 0 && bridge.from < recipe.islands.count && bridge.to < recipe.islands.count {
                let p: GridPoint = recipe.islands[bridge.from].anchor
                let q: GridPoint = recipe.islands[bridge.to].anchor
                #expect(abs(p.x - q.x) <= cell && abs(p.y - q.y) <= cell)
            }
            var count: Int = 0
            for stone in recipe.stones where stone.bridge == index {
                count += 1
                #expect(stone.radius >= u / 8)
            }
            #expect(shape.stonesPerBridge.contains(count))
            if !bridge.fixed.isEmpty {
                overtones += 1
                #expect(bridge.fixed.count == 1)
                for mode in bridge.fixed { #expect(mode.amplitude >= u / 8 && mode.amplitude <= u / 4) }
            }
        }
        #expect(shape.overtones.contains(overtones))
        #expect(shape.volumes.contains(recipe.volumes.count))
        for volume in recipe.volumes {
            #expect(volume.a == volume.b)
            #expect(volume.radius == u / 8)
        }
        guard let level = build(recipe) else { return false }
        let turns: Int = distance(level, from: level.startSettings, to: recipe.target)
        #expect(shape.tunes.contains(turns))
        let judgement: ArchipelagoJudgement = HarmonicArchipelagoField.judge(level, settings: recipe.target)
        switch judgement.reason {
        case nil:
            return true
        case .crossing?:
            return false
        case let other?:
            Issue.record("the target fails a stone or a volume: \(other)")
            return false
        }
    }

    // MARK: Repair

    @Test func repairAddsAStoneUntilUnique() {
        let before: ArchipelagoRecipe = Self.mirror()
        guard let original = Self.build(before) else { return }
        #expect(Self.bruteSolutions(original).count == 6)
        let shape: ArchipelagoBandShape = Self.repairShape(volumes: 0...0)
        guard let stepped = Compiler.repairStep(before, shape: shape) else {
            Issue.record("no repair")
            return
        }
        guard let level = Self.build(stepped) else { return }
        #expect(stepped.stones.count == 2)
        let crest: [GridPoint] = HarmonicArchipelagoField.samples(level, bridge: 0, settings: before.target, tick: 0)
        if stepped.stones.count == 2 {
            let added: ArchipelagoStone = stepped.stones[0]
            #expect(added.bridge == 0 && added.order == 0)
            #expect(added.centre == crest[2])
            #expect(added.centre.x == 16_384 && added.centre.y == 0)
            #expect(added.radius == Self.u / 8)
            let kept: ArchipelagoStone = stepped.stones[1]
            #expect(kept.order == 1)
            #expect(kept.centre == before.stones[0].centre)
        }
        let expected: [ArchipelagoSettings] = [before.target]
        #expect(Self.bruteSolutions(level) == expected)
        #expect(Compiler.repairStep(stepped, shape: shape) == nil)
        let repaired: ArchipelagoRecipe = Compiler.repair(before, shape: shape)
        #expect(repaired == stepped)
        #expect(repaired.islands == before.islands)
        #expect(repaired.bridges == before.bridges)
        #expect(repaired.volumes == before.volumes)
        #expect(repaired.target == before.target)
        #expect(repaired.slack == before.slack)
        switch Compiler.accept(level, target: repaired.target, tunes: 1...3, slack: 3) {
        case .success(let witness):
            #expect(witness.tuneCount == 1)
            Self.confirmAccepted(level, witness: witness)
        case .failure(let rejection):
            Issue.record("repaired level rejected: \(rejection.reason)")
        }
    }

    @Test func repairStaysWithinItsLimits() {
        let low: ArchipelagoRecipe = Self.mirror(amplitude: 3_000)
        let open: ArchipelagoBandShape = Self.repairShape(volumes: 0...16)
        #expect(Compiler.repair(low, shape: open) == low)
        #expect(Self.outcome(low, tunes: 1...3) == "ambiguous")

        let bare: ArchipelagoRecipe = Self.stoneless()
        #expect(Compiler.repair(bare, shape: Self.repairShape(volumes: 0...0)) == bare)
        let one: ArchipelagoBandShape = Self.repairShape(volumes: 0...1)
        guard let stepped = Compiler.repairStep(bare, shape: one), let level = Self.build(bare) else {
            Issue.record("no volume repair")
            return
        }
        let competitor: ArchipelagoSettings = ArchipelagoSettings(modes: [0, 0], steps: [0, 0])
        let walkway: [GridPoint] = HarmonicArchipelagoField.samples(level, bridge: 0, settings: competitor, tick: 0)
        let expected: [ArchipelagoVolume] = [ArchipelagoVolume(a: walkway[2], b: walkway[2], radius: Self.u / 8)]
        #expect(stepped.volumes == expected)
        #expect(stepped.stones.isEmpty)
        #expect(Compiler.repair(bare, shape: one) == stepped)
        guard let cut = Self.build(stepped) else { return }
        #expect(HarmonicArchipelagoField.judge(cut, settings: bare.target).isSolved)
        #expect(!HarmonicArchipelagoField.judge(cut, settings: competitor).isSolved)
        #expect(Compiler.repairStep(stepped, shape: one) == nil)

        let unique: ArchipelagoRecipe = Self.oneBridge()
        #expect(Compiler.repair(unique, shape: open) == unique)
    }

    // MARK: Acceptance

    @Test func fixedRecipesAreAcceptedUniqueAndMinimal() {
        for fixture in Self.fixtures() {
            guard let level = Self.build(fixture.recipe),
                  let witness = Self.acceptedWitness(fixture.recipe, level: level) else { continue }
            #expect(witness.tuneCount == fixture.tunes)
            #expect(witness.target == fixture.recipe.target)
            #expect(witness.contrast != nil)
            Self.confirmAccepted(level, witness: witness)
        }
    }

    @Test func eachRejectionReason() {
        let base: ArchipelagoRecipe = Self.oneBridge()
        #expect(Self.outcome(base, tunes: 1...10) == "accepted")
        #expect(Self.outcome(Self.withStart(base, mode: 0, step: 0), tunes: 1...10) == "trivial")
        #expect(Self.outcome(base, tunes: 4...5) == "outOfBand")
        #expect(Self.outcome(base, tunes: 1...2) == "outOfBand")
        #expect(Self.outcome(base, tunes: 3...3) == "accepted")
        #expect(Self.outcome(base, tunes: 1...10, slack: 47) == "accepted")
        #expect(Self.outcome(base, tunes: 1...10, slack: 48) == "overBudget")
        #expect(Self.outcome(Self.withTarget(base, modes: [1, 0], steps: [0, 0]), tunes: 1...10) == "targetFails")
        #expect(Self.outcome(Self.withTarget(base, modes: [0], steps: [0]), tunes: 1...10) == "targetFails")
        #expect(Self.outcome(Self.withTarget(base, modes: [2, 0], steps: [0, 0]), tunes: 1...10) == "targetFails")
        #expect(Self.outcome(Self.withTarget(base, modes: [0, 0], steps: [0, 1]), tunes: 1...10) == "targetFails")
        #expect(Self.outcome(Self.mirror(), tunes: 1...10) == "ambiguous")
    }

    /// "unsolvable" and "noContrast" cannot follow the target check and the ambiguity check: a level that no setting
    /// solves fails its target first, and a level where every setting solves is trivial (and ambiguous) first.
    @Test func unreachableKeysStayFailClosed() {
        let high: ArchipelagoStone = Fx.stone(0, 0, Fx.point(4_000, 0, 50_000), radius: 100)
        let none: ArchipelagoRecipe = Self.withParts(Self.oneBridge(), stones: [high], volumes: [])
        guard let unsolvable = Self.build(none) else { return }
        #expect(Self.outcome(none, tunes: 1...10) == "targetFails")
        do {
            let result: ArchipelagoSolverResult = try HarmonicArchipelagoSolver.solve(unsolvable, start: nil,
                                                                                    budget: Compiler.workBudget)
            if case .unsolvable = result {} else { Issue.record("expected unsolvable, got \(result)") }
        } catch {
            Issue.record("solve refused: \(error)")
        }
        let all: ArchipelagoRecipe = Self.withStart(Self.withParts(Self.oneBridge(), stones: [], volumes: []),
                                                    mode: 0, step: 0)
        guard let everything = Self.build(all) else { return }
        #expect(Self.outcome(all, tunes: 1...10) == "trivial")
        do {
            let result: ArchipelagoSolverResult = try HarmonicArchipelagoSolver.solve(everything, start: nil,
                                                                                    budget: Compiler.workBudget)
            if case .trivial(let witness) = result {
                #expect(witness.contrast == nil)
                #expect(witness.solvingSettings == 8)
            } else {
                Issue.record("expected trivial, got \(result)")
            }
        } catch {
            Issue.record("solve refused: \(error)")
        }
    }

    /// Seeded band 1 and 2 candidates that pass every check also pass the brute force.
    @Test func acceptedSeededCandidatesPassTheBruteForce() {
        let shapes: [ArchipelagoBandShape] = ArchipelagoCurriculumManifest.standard.shapes
        let keys: Set<String> = ["noCandidate", "invalidLevel", "targetFails", "trivial", "unsolvable", "undecided",
                                 "uncertified", "ambiguous", "outOfBand", "overBudget", "noContrast", "unverified",
                                 "duplicate"]
        for band in 0..<min(2, shapes.count) {
            let shape: ArchipelagoBandShape = shapes[band]
            var accepted: Int = 0
            for attempt in 0..<Self.acceptAttempts where accepted < 2 {
                let index: UInt64 = UInt64(10_000 + band * 100 + attempt)
                var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed, index: index))
                switch Compiler.candidate(shape, random: &random, seen: []) {
                case .success(let found):
                    let recipe: ArchipelagoRecipe = found.value.recipe
                    let witness: ArchipelagoWitness = found.value.witness
                    guard let level = Self.build(recipe) else { continue }
                    accepted += 1
                    #expect(found.order == witness.tuneCount)
                    let keyed: Level? = try? Compiler.level(from: recipe, id: Compiler.keyID, budget: 50)
                    #expect(found.fingerprint == keyed?.fingerprint)
                    #expect(found.key == Compiler.geometryKey(level))
                    #expect(shape.tunes.contains(witness.tuneCount))
                    #expect(witness.tuneCount + recipe.slack <= 50)
                    #expect(witness.target == recipe.target)
                    Self.confirmAccepted(level, witness: witness)
                case .failure(let rejection):
                    #expect(keys.contains(rejection.reason))
                }
            }
            #expect(accepted >= 1, "band \(band) accepted \(accepted)")
        }
    }

    /// A candidate whose fingerprint or geometry key is already seen is a duplicate.
    @Test func seenKeysGiveDuplicates() {
        let shape: ArchipelagoBandShape = ArchipelagoCurriculumManifest.standard.shapes[0]
        for attempt in 0..<Self.acceptAttempts {
            let index: UInt64 = UInt64(20_000 + attempt)
            var first: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed, index: index))
            guard case .success(let found) = Compiler.candidate(shape, random: &first, seen: []) else { continue }
            var byKey: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed, index: index))
            var byFingerprint: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed, index: index))
            let keyed: Result<CurriculumCandidate<Compiler.Accepted>, CurriculumRejection> =
                Compiler.candidate(shape, random: &byKey, seen: [found.key])
            let printed: Result<CurriculumCandidate<Compiler.Accepted>, CurriculumRejection> =
                Compiler.candidate(shape, random: &byFingerprint, seen: [found.fingerprint])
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
        let base: ArchipelagoRecipe = Self.oneBridge()
        let moved: ArchipelagoStone = Fx.stone(0, 0, Fx.point(4_000, 0, 2_010), radius: 100)
        let side: ArchipelagoVolume = Fx.volume(Fx.point(0, 3_000, 0), Fx.point(8_000, 3_000, 0), radius: 500)
        do {
            let a: Level = try Compiler.level(from: base, id: "ha-a", budget: 50)
            let b: Level = try Compiler.level(from: Self.withStart(base, mode: 0, step: 3), id: "ha-b", budget: 50)
            let c: Level = try Compiler.level(from: Self.withParts(base, stones: [moved], volumes: []), id: "ha-a",
                                              budget: 50)
            let d: Level = try Compiler.level(from: Self.withParts(base, stones: [Self.crest], volumes: [side]),
                                              id: "ha-a", budget: 50)
            #expect(a.fingerprint != b.fingerprint)
            #expect(Compiler.geometryKey(a) == Compiler.geometryKey(b))
            #expect(Compiler.geometryKey(a) != Compiler.geometryKey(c))
            #expect(Compiler.geometryKey(a) != Compiler.geometryKey(d))
            #expect(Compiler.geometryKey(a).count == 64)
            #expect(Compiler.key(a, budget: 50) == Compiler.geometryKey(b))
        } catch {
            Issue.record("recipe refused: \(error)")
        }
    }

    @Test func ideasFollowTheDefinitions() {
        for fixture in Self.fixtures() {
            guard let level = Self.build(fixture.recipe),
                  let witness = Self.acceptedWitness(fixture.recipe, level: level) else { continue }
            #expect(Compiler.ideas(level, witness: witness) == fixture.ideas)
            #expect(!Compiler.ideas(level, witness: witness).contains(.practice))
        }
        let target: ArchipelagoSettings = ArchipelagoSettings(modes: [0, 0], steps: [0, 0])
        let still: ArchipelagoWitness = ArchipelagoWitness(target: target, tunes: [], fewestMoves: 0,
                                                           solvingSettings: 1, work: 1, contrast: nil,
                                                           certificate: nil)
        let backMove: HarmonicArchipelagoPuzzle.Move = HarmonicArchipelagoPuzzle.Move(island: 0, phase: true, by: -1)
        let back: ArchipelagoWitness = ArchipelagoWitness(target: target, tunes: [backMove], fewestMoves: 1,
                                                          solvingSettings: 1, work: 1, contrast: nil,
                                                          certificate: nil)
        guard let plain = Self.build(Self.oneBridge()) else { return }
        let one: Set<ArchipelagoIdea> = [.oneBridge]
        let turned: Set<ArchipelagoIdea> = [.oneBridge, .tuneBack]
        #expect(Compiler.ideas(plain, witness: still) == one)
        #expect(Compiler.ideas(plain, witness: back) == turned)
        let everything: ArchipelagoRecipe = Self.recipe(
            [Fx.driver(Fx.west), Fx.quiet(Fx.east), Fx.quiet(Fx.north)],
            [Fx.bridge(0, 1, fixed: [Fx.mode(3, 200, 0)]), Fx.bridge(2, 0)],
            volumes: [Fx.volume(Fx.point(0, 3_000, 0), Fx.point(8_000, 3_000, 0), radius: 500)], clearance: 300,
            drift: 8, modes: [0, 0, 0], steps: [0, 0, 0])
        guard let rich = Self.build(everything) else { return }
        let all: Set<ArchipelagoIdea> = [.oneBridge, .tuneBack, .sharedIsland, .storm, .clearance, .overtone, .drift]
        #expect(Compiler.ideas(rich, witness: back) == all)
    }

    // MARK: Ids, variety and band refusals

    @Test func idsVarietyAndBandRefusals() {
        #expect(Compiler.levelID(0) == "ha-001")
        #expect(Compiler.levelID(41) == "ha-042")
        #expect(Compiler.levelID(99) == "ha-100")
        let manifest: ArchipelagoCurriculumManifest = ArchipelagoCurriculumManifest.standard
        let varieties: [LevelVariety] = Compiler.plannedVariety(manifest)
        #expect(varieties.count == manifest.shapes.count * ArchipelagoCurriculumManifest.perBand)
        var bands: [Int] = []
        for index in 0..<varieties.count { bands.append(index / ArchipelagoCurriculumManifest.perBand) }
        #expect(LevelVarietyPlanner.issues(varieties, spec: Compiler.varietySpec, bands: bands).isEmpty)
        #expect(Compiler.varietySpec.scope == "r03-g04")
        let palettes: Set<String> = ["lagoon", "aurora", "ember", "tidal", "dusk"]
        for variety in varieties {
            #expect(palettes.contains(variety.paletteID))
            let glow: Double = variety.values["glow"] ?? -1
            let hue: Double = variety.values["hueShift"] ?? -1
            let scale: Double = variety.values["membraneScale"] ?? -1
            #expect(glow >= 0.6 && glow <= 1.0)
            #expect(hue >= -0.08 && hue <= 0.08)
            #expect(scale >= 0.8 && scale <= 1.2)
        }
        #expect(Self.bandRefusal(manifest, band: manifest.shapes.count)
                == .shape(band: manifest.shapes.count, reason: "band"))
        #expect(Self.bandRefusal(manifest, band: -1) == .shape(band: -1, reason: "band"))
    }

    /// Band 1 with tunes 30 … 30 (beyond its largest distance 3) and one attempt: the first generated level (global
    /// index 2) is exhausted with one "noCandidate", the shared filler's counts passed through unchanged.
    @Test func unfillableBandReportsTheFillerCounts() {
        let standard: ArchipelagoCurriculumManifest = ArchipelagoCurriculumManifest.standard
        guard let first = standard.shapes.first else {
            Issue.record("no shapes")
            return
        }
        let impossible: ArchipelagoBandShape = ArchipelagoBandShape(
            name: first.name, islands: first.islands, tuned: first.tuned, modeCount: first.modeCount,
            stepCount: first.stepCount, stonesPerBridge: first.stonesPerBridge, volumes: first.volumes,
            clearance: first.clearance, overtones: first.overtones, drift: first.drift, segments: first.segments,
            tunes: 30...30, slack: first.slack, attempts: 1)
        var shapes: [ArchipelagoBandShape] = standard.shapes
        shapes[0] = impossible
        let manifest: ArchipelagoCurriculumManifest
        do {
            manifest = try ArchipelagoCurriculumManifest(id: standard.id, seed: standard.seed, shapes: shapes,
                                                         authored: standard.authored)
        } catch {
            Issue.record("manifest refused: \(error)")
            return
        }
        #expect(Self.bandRefusal(manifest, band: 0) == .exhausted(band: 0, level: 2, rejections: ["noCandidate": 1]))
    }

    /// The refusal of `compileBand`, or nil when the band compiles.
    static func bandRefusal(_ manifest: ArchipelagoCurriculumManifest, band: Int) -> ArchipelagoCurriculumError? {
        do {
            _ = try Compiler.compileBand(manifest, band: band)
            return nil
        } catch {
            return error
        }
    }
}
