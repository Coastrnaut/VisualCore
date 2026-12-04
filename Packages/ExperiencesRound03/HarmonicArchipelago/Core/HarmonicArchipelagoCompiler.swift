// HarmonicArchipelagoCompiler — feature R03-G04-03 T-R03G0403-009 (agent B) (FR-R03G0403-003 … 009, 011, 012;
// SC-R03G0403-001 … 003, 006, 007; clarifications 2 … 4; research D2, D3, D4, D8; contract
// specs/r03-g04-03-procedural-level-compiler-and-autho/contracts/curriculum.md). The compiler of the Harmonic
// Archipelago curriculum: the exact level of a recipe, the constructive seeded generator of a band shape, the
// uniqueness repair, the acceptance checks, the geometry key, the ideas a level uses and the deterministic compilation
// of a manifest (or one band of it) into levels through the shared `CurriculumBandFiller`. Modelled on Prism
// Symphony's compiler (R03-G03-03).
//
// Generation (research D2), unit u = 16,384 grid units, every draw from the given `SeededRandom` in this fixed order.
// (1) Islands: island 0 sits in lattice cell (0, 0) and draws its height c in 2 … 6; each island i ≥ 1 draws a parent
// in 0 … i − 1, then one of the parent's free neighbour cells (offsets dx then dy in −1 … 1, (0, 0) skipped, in that
// order; free when no island holds it and both coordinates lie in −3 … 3; none free: nil), then its height c in
// 2 … 6. The anchor of cell (a, b) at height c is (4u · a, 4u · b, u · c). Bridge i − 1 joins the parent (from) to
// island i (to) with the shape's segments, so the bridges form a tree. (2) Oscillators: the tuned count (shape range;
// more than the islands: nil), the tuned islands being the first of a partial Fisher–Yates over the islands; then per
// island in level order: a tuned island draws its `modeCount` distinct mode numbers as the first of a partial
// Fisher–Yates over 1 … 6 (sorted), its amplitude 2 · (u/4 … u/2) and its phase 8,192 · (0 … 7) + (1,024 … 7,168)
// (the residue rule of clarification 2 for 4 steps) and has `stepCount` steps; a fixed island draws one mode 1 … 6,
// its amplitude 2 · (u/8 … u/4) and its phase 0 … 65,535 and has one step. (3) Overtones: the count (shape range;
// more than the bridges: nil), the bridges being the first of a partial Fisher–Yates over them; then per chosen bridge
// in level order one fixed mode: mode 1 … 8, amplitude 2 · (u/16 … u/8), phase 0 … 65,535. (4) Drift: shape range.
// Clearance u/8 when the shape has it, else 0 (no draw). (5) Target: per tuned island in level order its mode index,
// then its phase step (fixed islands 0). (6) Stones: per bridge in level order the count (shape range), then the first
// `count` of a partial Fisher–Yates over the samples k in 2 … M − 2 whose target lift at tick 0 (sample z minus the
// base line's z) has magnitude at least u/4, sorted by k (too few: nil); a stone's centre is the rounded mean of
// sample k over the ticks 0 … 6 and its radius u/8 plus the largest distance from that centre to the 7 positions
// (rounded up); its order is its rank by k. (7) Volumes: the count (shape range); each takes up to 16 tries of (per
// tuned island a mode index then a phase step, a bridge, k in 2 … M − 2), a try whose setting equals the target being
// spent, and keeps the first whose sample at tick 0 lies farther than 3 · u/8 from every target sample of every
// bridge at every tick: a sphere (a = b) of radius u/8 there (no try fits: nil). (8) Start: up to 64 draws of per
// tuned island a mode index then a phase step until the tune distance Σ `RingTurns.distance` to the target lies in
// the shape's tunes (else nil); fixed controls start at 0. Slack is the shape's; idea and note nil.
//
// Repair (research D3): at most `maxRepairs` rounds, each a solve of the level (id "ha-key", budget 50, work budget
// 1,000,000); while it reports more than one solving setting and a certificate, the certificate's first solution
// (odometer order) other than the recipe's target gives one added constraint the target meets and that solution
// breaks: with fewer than 24 stones, the first (bridge, k) in bridge then sample order with k in 2 … M − 2, fewer
// than 6 stones on the bridge, no stone of the bridge whose centre has sample k's x and y, a target lift of at least
// u/4 at tick 0 and the competitor's tick-0 sample farther than 3 · u/8 from the target's: a stone there as in step 6,
// its order its rank by position along the bridge (later orders of that bridge move up by one); else, with fewer
// volumes than both 16 and the shape's most (`volumes.upperBound`, so a band never shows a storm before it is
// taught), a sphere of radius u/8 at the competitor's first tick-0 sample (bridge then k order, k in 2 … M − 2) that
// lies farther than 3 · u/8 from every target sample of every bridge at every tick; else the recipe as it stands.
//
// Acceptance order (plan §Architecture): the target holds one in-range mode index and phase step per island and
// solves (`judge`), else "targetFails"; `HarmonicArchipelagoSolver.solve` with the 1,000,000 work budget gives
// "trivial", "unsolvable" or "undecided" unless solved; no certificate → "uncertified"; a solving count other than 1 →
// "ambiguous"; tunes outside the range → "outOfBand"; tunes + slack above 50 → "overBudget"; no contrast →
// "noContrast"; `HarmonicArchipelagoReplay.verify` on the level rebuilt with budget min(50, tunes + slack) false →
// "unverified". The generator adds "noCandidate" and "invalidLevel", the band filler's candidate step "duplicate"
// (fingerprint or geometry key already seen). Since the target is judged first, "unsolvable" cannot follow; since
// every single tune from a unique level's target leaves its only solving setting, "noContrast" cannot follow
// "ambiguous"; both stay as fail-closed keys.
//
// Compilation (clarifications 3, 4; research D4, D8): per band the 2 authored recipes first in written order (checked
// at budget 50 with tunes 1 … 50 and their own slack; refused with `recipe(index:reason:)`), then the 18 generated
// levels of `CurriculumBandFiller.fill` (level seed derive(seed, i) for global index i, attempt k seeded with
// derive(levelSeed, k); sorted by (tunes, fingerprint of the "ha-key" level at budget 50)); ids ha-001 … ha-100 from
// the global index; final budget min(50, tunes + slack); variety from `LevelVarietyPlanner` over all levels of the
// manifest, so `compileBand` depends only on the manifest and the band index and `compile` equals the concatenation of
// its bands. Integers only in the rules; no clock, no system random source, no file input.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// The Harmonic Archipelago level compiler (see the file header for the rules). Pure and deterministic.
public enum HarmonicArchipelagoCompiler {
    /// The solver work budget per solve: 1,000,000 visited search nodes.
    public static let workBudget: Int = 1_000_000
    /// The most repair rounds per candidate (research D3): 3.
    public static let maxRepairs: Int = 3
    /// The generation unit u (research D2): 16,384 grid units.
    public static let unit: Int = 16_384

    /// The id of the solve and geometry-key levels.
    static let keyID: String = "ha-key"
    /// The budget levels are solved with before their final budget is known (also the largest budget).
    static let solveBudget: Int = 50
    /// The draws for a start whose tune distance lies in the shape's tunes.
    static let startTries: Int = 64
    /// The tries per storm volume.
    static let volumeTries: Int = 16
    /// The lattice cells' coordinate range, −3 … 3.
    static let cellRange: ClosedRange<Int> = -3...3
    /// The island heights in units, 2 … 6.
    static let heightRange: ClosedRange<Int> = 2...6
    /// The mode numbers generated oscillators use, 1 … 6.
    static let generatedModes: ClosedRange<Int> = 1...6
    /// The 8 neighbour offsets in draw order: dx outer, dy inner, each −1 … 1, (0, 0) skipped.
    static let neighbours: [(dx: Int, dy: Int)] = [(-1, -1), (-1, 0), (-1, 1), (0, -1), (0, 1), (1, -1), (1, 0),
                                                    (1, 1)]

    // MARK: Level of a recipe

    /// The exact level of `recipe`: its islands (with their starts), bridges, stones, volumes, clearance and drift,
    /// with `id` and `budget`. The target is not read (``accept(_:target:tunes:slack:)`` checks it).
    ///
    /// Range: any recipe; the level's own ranges apply. Deterministic. Cost: one level validation.
    /// - Throws: the first ``HarmonicArchipelagoError`` of the level initializer.
    public static func level(from recipe: ArchipelagoRecipe, id: String,
                             budget: Int) throws(HarmonicArchipelagoError) -> HarmonicArchipelagoLevel {
        try HarmonicArchipelagoLevel(id: id, islands: recipe.islands, bridges: recipe.bridges, stones: recipe.stones,
                                     volumes: recipe.volumes, clearance: recipe.clearance, drift: recipe.drift,
                                     budget: budget)
    }

    // MARK: Generation

    /// A random recipe within `shape` (research D2; see the file header), drawing only from `random` in a fixed order;
    /// nil when no candidate fits (a shape outside the level ranges, no free neighbour cell, too few raised samples for
    /// the stones, no clear volume within 16 tries or no start in the shape's tunes within 64 draws).
    ///
    /// The target passes every stone (they sit on its own walkway) and misses every volume (they lie clear of it) by
    /// construction; bridge clearance is not steered, so the target may still fail on a crossing
    /// (``accept(_:target:tunes:slack:)`` reports "targetFails"). Deterministic: the same shape and generator state
    /// give the same recipe and leave the same state. Cost: O(islands · 8 + bridges · 7 · M samples + volumes · 16 ·
    /// (M + bridges · 7 · M) + 64 · islands) integer steps.
    public static func generate(_ shape: ArchipelagoBandShape, random: inout SeededRandom) -> ArchipelagoRecipe? {
        guard fits(shape) else { return nil }
        let count: Int = shape.islands
        guard let layout = drawLayout(count: count, random: &random) else { return nil }
        let tunedCount: Int = random.int(shape.tuned)
        guard tunedCount >= 1 && tunedCount <= count else { return nil }
        let tuned: Set<Int> = Set(partialShuffle(Array(0..<count), count: tunedCount, random: &random))
        var shapes: [(amplitude: Int, modes: [Int], steps: Int, phase: Int)] = []
        let u: Int = unit
        for island in 0..<count {
            if tuned.contains(island) {
                let drawn: [Int] = partialShuffle(Array(generatedModes), count: shape.modeCount, random: &random)
                let modes: [Int] = drawn.sorted()
                let amplitude: Int = 2 * random.int((u / 4)...(u / 2))
                let phase: Int = 8_192 * random.int(0...7) + random.int(1_024...7_168)
                shapes.append((amplitude: amplitude, modes: modes, steps: shape.stepCount, phase: phase))
            } else {
                let mode: Int = random.int(generatedModes)
                let amplitude: Int = 2 * random.int((u / 8)...(u / 4))
                let phase: Int = random.int(HarmonicArchipelagoLevel.phases)
                shapes.append((amplitude: amplitude, modes: [mode], steps: 1, phase: phase))
            }
        }
        let bridgeCount: Int = count - 1
        let overtoneCount: Int = random.int(shape.overtones)
        guard overtoneCount >= 0 && overtoneCount <= bridgeCount else { return nil }
        let overtoned: Set<Int> = Set(partialShuffle(Array(0..<bridgeCount), count: overtoneCount, random: &random))
        var bridges: [ArchipelagoBridge] = []
        for bridge in 0..<bridgeCount {
            var fixed: [StandingMode] = []
            if overtoned.contains(bridge) {
                let mode: Int = random.int(1...8)
                let amplitude: Int = 2 * random.int((u / 16)...(u / 8))
                let phase: Int = random.int(HarmonicArchipelagoLevel.phases)
                guard let overtone = StandingMode(mode: mode, amplitude: amplitude, phase: phase) else { return nil }
                fixed.append(overtone)
            }
            bridges.append(ArchipelagoBridge(from: layout.parents[bridge + 1], to: bridge + 1,
                                             segments: shape.segments, fixed: fixed))
        }
        let drift: Int = random.int(shape.drift)
        let clearance: Int = shape.clearance ? u / 8 : 0
        var targetModes: [Int] = Array(repeating: 0, count: count)
        var targetSteps: [Int] = Array(repeating: 0, count: count)
        for island in 0..<count where tuned.contains(island) {
            targetModes[island] = random.int(0...(shape.modeCount - 1))
            targetSteps[island] = random.int(0...(shape.stepCount - 1))
        }
        let target: ArchipelagoSettings = ArchipelagoSettings(modes: targetModes, steps: targetSteps)
        var islands: [ArchipelagoIsland] = []
        for island in 0..<count {
            let part: (amplitude: Int, modes: [Int], steps: Int, phase: Int) = shapes[island]
            islands.append(ArchipelagoIsland(anchor: layout.anchors[island], amplitude: part.amplitude,
                                             modes: part.modes, startMode: targetModes[island], steps: part.steps,
                                             startStep: targetSteps[island], phase: part.phase))
        }
        let draft: HarmonicArchipelagoLevel
        do {
            draft = try HarmonicArchipelagoLevel(id: keyID, islands: islands, bridges: bridges, clearance: clearance,
                                                 drift: drift, budget: solveBudget)
        } catch {
            return nil
        }
        let walkways: [[[GridPoint]]] = tickSamples(draft, settings: target)
        var stones: [ArchipelagoStone] = []
        for bridge in 0..<bridgeCount {
            let stoneCount: Int = random.int(shape.stonesPerBridge)
            let m: Int = bridges[bridge].segments
            var raised: [Int] = []
            for k in 2...(m - 2) where abs(lift(draft, bridge: bridge, sample: walkways[bridge][0][k], k: k)) >= u / 4 {
                raised.append(k)
            }
            guard stoneCount >= 0 && stoneCount <= raised.count else { return nil }
            let chosen: [Int] = partialShuffle(raised, count: stoneCount, random: &random).sorted()
            for order in 0..<chosen.count {
                stones.append(stone(bridge: bridge, order: order, k: chosen[order], walkways: walkways))
            }
        }
        let volumeCount: Int = random.int(shape.volumes)
        guard volumeCount >= 0 else { return nil }
        var volumes: [ArchipelagoVolume] = []
        for _ in 0..<volumeCount {
            var found: ArchipelagoVolume? = nil
            for _ in 0..<volumeTries {
                let other: ArchipelagoSettings = drawSettings(shape, count: count, tuned: tuned, random: &random)
                let bridge: Int = random.int(0...(bridgeCount - 1))
                let k: Int = random.int(2...(bridges[bridge].segments - 2))
                if other == target { continue }
                let point: GridPoint = HarmonicArchipelagoField.samples(draft, bridge: bridge, settings: other,
                                                                        tick: 0)[k]
                if isClear(point, of: walkways) {
                    found = ArchipelagoVolume(a: point, b: point, radius: u / 8)
                    break
                }
            }
            guard let volume = found else { return nil }
            volumes.append(volume)
        }
        guard let start = drawStart(shape, count: count, tuned: tuned, target: target, random: &random) else {
            return nil
        }
        var started: [ArchipelagoIsland] = []
        for island in 0..<count {
            let part: ArchipelagoIsland = islands[island]
            started.append(ArchipelagoIsland(anchor: part.anchor, amplitude: part.amplitude, modes: part.modes,
                                             startMode: start.modes[island], steps: part.steps,
                                             startStep: start.steps[island], phase: part.phase))
        }
        return ArchipelagoRecipe(islands: started, bridges: bridges, stones: stones, volumes: volumes,
                                 clearance: clearance, drift: drift, target: target, slack: shape.slack, idea: nil,
                                 note: nil)
    }

    // MARK: Repair

    /// The recipe with at most ``maxRepairs`` added stones or storm volumes that cut extra solving settings (research
    /// D3; see the file header), never past 6 stones on a bridge, 24 stones in all or the fewer of 16 and the shape's
    /// most volumes (`volumes.upperBound`). Returns `recipe` unchanged when its level is refused, unsolved, undecided,
    /// already unique, without a certificate, with a target out of range, or when no constraint can be added.
    ///
    /// The target still passes every added stone (it sits on the target's walkway) and misses every added volume (it
    /// lies clear of the target); the judge checks both again in ``accept(_:target:tunes:slack:)``. Deterministic (no
    /// random source). Cost: at most ``maxRepairs`` level validations and solves within ``workBudget``, plus one pass
    /// over the certificate's solutions and O(bridges · M · bridges · 7 · M) distance tests per round.
    public static func repair(_ recipe: ArchipelagoRecipe, shape: ArchipelagoBandShape) -> ArchipelagoRecipe {
        var current: ArchipelagoRecipe = recipe
        for _ in 0..<maxRepairs {
            guard let next = repairStep(current, shape: shape) else { return current }
            current = next
        }
        return current
    }

    /// One repair round: the recipe with one added stone or volume, or nil when nothing is (or can be) added.
    static func repairStep(_ recipe: ArchipelagoRecipe, shape: ArchipelagoBandShape) -> ArchipelagoRecipe? {
        let level: HarmonicArchipelagoLevel
        do {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            return nil
        }
        guard inRange(recipe.target, level: level) else { return nil }
        let result: ArchipelagoSolverResult
        do {
            result = try HarmonicArchipelagoSolver.solve(level, start: nil, budget: workBudget)
        } catch {
            return nil
        }
        let witness: ArchipelagoWitness
        switch result {
        case .solved(let found), .trivial(let found): witness = found
        case .unsolvable, .undecided: return nil
        }
        guard witness.solvingSettings > 1, let certificate = witness.certificate,
              let other = firstOtherSolution(level, certificate: certificate, target: recipe.target) else { return nil }
        let walkways: [[[GridPoint]]] = tickSamples(level, settings: recipe.target)
        var rivals: [[GridPoint]] = []
        for bridge in 0..<level.bridges.count {
            rivals.append(HarmonicArchipelagoField.samples(level, bridge: bridge, settings: other, tick: 0))
        }
        if let added = cuttingStone(recipe, level: level, walkways: walkways, rivals: rivals) {
            return replacing(recipe, stones: added, volumes: recipe.volumes)
        }
        let most: Int = min(HarmonicArchipelagoLevel.maxVolumes, shape.volumes.upperBound)
        guard recipe.volumes.count < most else { return nil }
        for bridge in 0..<level.bridges.count {
            let m: Int = level.bridges[bridge].segments
            for k in 2...(m - 2) where isClear(rivals[bridge][k], of: walkways) {
                let point: GridPoint = rivals[bridge][k]
                let volume: ArchipelagoVolume = ArchipelagoVolume(a: point, b: point, radius: unit / 8)
                return replacing(recipe, stones: recipe.stones, volumes: recipe.volumes + [volume])
            }
        }
        return nil
    }

    /// The stones of `recipe` with the first cutting stone inserted (see the file header), or nil when none fits.
    private static func cuttingStone(_ recipe: ArchipelagoRecipe, level: HarmonicArchipelagoLevel,
                                     walkways: [[[GridPoint]]], rivals: [[GridPoint]]) -> [ArchipelagoStone]? {
        guard recipe.stones.count < HarmonicArchipelagoLevel.maxStones else { return nil }
        let reach: Int = 3 * unit / 8
        for bridge in 0..<level.bridges.count {
            var mine: [ArchipelagoStone] = []
            for stone in recipe.stones where stone.bridge == bridge { mine.append(stone) }
            guard mine.count < HarmonicArchipelagoLevel.maxStonesPerBridge else { continue }
            let m: Int = level.bridges[bridge].segments
            for k in 2...(m - 2) {
                let here: GridPoint = walkways[bridge][0][k]
                var taken: Bool = false
                for stone in mine where stone.centre.x == here.x && stone.centre.y == here.y { taken = true }
                guard !taken, abs(lift(level, bridge: bridge, sample: here, k: k)) >= unit / 4,
                      squaredDistance(here, rivals[bridge][k]) > reach * reach else { continue }
                let added: ArchipelagoStone = stone(bridge: bridge, order: 0, k: k, walkways: walkways)
                let position: Int = along(level, bridge: bridge, point: added.centre)
                var order: Int = 0
                for stone in mine where along(level, bridge: bridge, point: stone.centre) < position { order += 1 }
                var stones: [ArchipelagoStone] = []
                for stone in recipe.stones {
                    if stone.bridge == bridge && stone.order >= order {
                        stones.append(ArchipelagoStone(bridge: bridge, order: stone.order + 1, centre: stone.centre,
                                                       radius: stone.radius))
                    } else {
                        stones.append(stone)
                    }
                }
                stones.append(ArchipelagoStone(bridge: bridge, order: order, centre: added.centre,
                                               radius: added.radius))
                stones.sort { (a: ArchipelagoStone, b: ArchipelagoStone) -> Bool in
                    a.bridge != b.bridge ? a.bridge < b.bridge : a.order < b.order
                }
                return stones
            }
        }
        return nil
    }

    /// The certificate's first solution (odometer order) whose full settings (fixed controls 0) differ from `target`.
    private static func firstOtherSolution(_ level: HarmonicArchipelagoLevel, certificate: ProductRefutation,
                                           target: ArchipelagoSettings) -> ArchipelagoSettings? {
        var variables: [(island: Int, phase: Bool)] = []
        for index in 0..<level.islands.count {
            if level.islands[index].hasModeControl { variables.append((island: index, phase: false)) }
            if level.islands[index].hasPhaseControl { variables.append((island: index, phase: true)) }
        }
        for solution in certificate.solutions where solution.count == variables.count {
            var modes: [Int] = Array(repeating: 0, count: level.islands.count)
            var steps: [Int] = Array(repeating: 0, count: level.islands.count)
            for position in 0..<variables.count {
                let variable: (island: Int, phase: Bool) = variables[position]
                if variable.phase {
                    steps[variable.island] = solution[position]
                } else {
                    modes[variable.island] = solution[position]
                }
            }
            let settings: ArchipelagoSettings = ArchipelagoSettings(modes: modes, steps: steps)
            if settings != target { return settings }
        }
        return nil
    }

    // MARK: Acceptance

    /// The acceptance checks of a candidate level in order (see the file header): the accepted witness, or the
    /// rejection with its key ("targetFails", "trivial", "unsolvable", "undecided", "uncertified", "ambiguous",
    /// "outOfBand", "overBudget", "noContrast" or "unverified"). The duplicate check needs the compilation's history
    /// and is made by the band filler's candidate step.
    ///
    /// Range: any checked level; `target` any settings (a wrong count or an out-of-range value is "targetFails");
    /// `tunes` any range; `slack` any integer. Deterministic. Cost: one judgement, one solve within ``workBudget``
    /// (with its contrast judgements), one level validation and one replay.
    public static func accept(_ level: HarmonicArchipelagoLevel, target: ArchipelagoSettings, tunes: ClosedRange<Int>,
                              slack: Int) -> Result<ArchipelagoWitness, CurriculumRejection> {
        guard inRange(target, level: level), HarmonicArchipelagoField.judge(level, settings: target).isSolved else {
            return .failure(CurriculumRejection(reason: "targetFails"))
        }
        let result: ArchipelagoSolverResult
        do {
            result = try HarmonicArchipelagoSolver.solve(level, start: nil, budget: workBudget)
        } catch {
            return .failure(CurriculumRejection(reason: "undecided"))
        }
        let witness: ArchipelagoWitness
        switch result {
        case .trivial: return .failure(CurriculumRejection(reason: "trivial"))
        case .unsolvable: return .failure(CurriculumRejection(reason: "unsolvable"))
        case .undecided: return .failure(CurriculumRejection(reason: "undecided"))
        case .solved(let found): witness = found
        }
        guard witness.certificate != nil else { return .failure(CurriculumRejection(reason: "uncertified")) }
        guard witness.solvingSettings == 1 else { return .failure(CurriculumRejection(reason: "ambiguous")) }
        guard tunes.contains(witness.tuneCount) else { return .failure(CurriculumRejection(reason: "outOfBand")) }
        guard witness.tuneCount + slack <= solveBudget else {
            return .failure(CurriculumRejection(reason: "overBudget"))
        }
        guard witness.contrast != nil else { return .failure(CurriculumRejection(reason: "noContrast")) }
        guard let finalLevel = rebudgeted(level, budget: min(solveBudget, witness.tuneCount + slack)),
              HarmonicArchipelagoReplay.verify(finalLevel, witness: witness) else {
            return .failure(CurriculumRejection(reason: "unverified"))
        }
        return .success(witness)
    }

    /// The geometry key: the fingerprint of `level` rebuilt with id "ha-key" and every island's start mode index and
    /// start step 0 (same islands' oscillators, bridges, stones, volumes, clearance, drift, budget and flag), so levels
    /// differing only in id and starts share it.
    ///
    /// Deterministic (64 lowercase hex characters). Cost: one level validation and one encoding.
    public static func geometryKey(_ level: HarmonicArchipelagoLevel) -> String {
        key(level, budget: level.budget)
    }

    /// The ideas a level and its witness use (spec clarification 3, data model): `oneBridge` always; `tuneBack` when a
    /// witness tune is −1; `sharedIsland` with an island on 2 or more bridges; `storm` with a volume; `clearance` with
    /// a clearance above 0; `overtone` with a bridge holding fixed modes; `drift` with a drift above 0; never
    /// `practice`.
    ///
    /// Deterministic. Cost: O(islands + bridges + tunes).
    public static func ideas(_ level: HarmonicArchipelagoLevel,
                             witness: ArchipelagoWitness) -> Set<ArchipelagoIdea> {
        var result: Set<ArchipelagoIdea> = [.oneBridge]
        for move in witness.tunes where move.by == -1 { result.insert(.tuneBack) }
        var touching: [Int] = Array(repeating: 0, count: level.islands.count)
        for bridge in level.bridges {
            if bridge.from >= 0 && bridge.from < touching.count { touching[bridge.from] += 1 }
            if bridge.to >= 0 && bridge.to < touching.count { touching[bridge.to] += 1 }
            if !bridge.fixed.isEmpty { result.insert(.overtone) }
        }
        for count in touching where count >= 2 { result.insert(.sharedIsland) }
        if !level.volumes.isEmpty { result.insert(.storm) }
        if level.clearance > 0 { result.insert(.clearance) }
        if level.drift > 0 { result.insert(.drift) }
        return result
    }

    // MARK: Compilation

    /// One accepted level before ordering: its recipe (with any repairs) and witness.
    struct Accepted: Sendable {
        let recipe: ArchipelagoRecipe
        let witness: ArchipelagoWitness
    }

    /// Compiles `manifest` into its curriculum: the concatenation of ``compileBand(_:band:)`` for every band, the
    /// summed rejection counts, and a final check that no geometry key repeats across bands.
    ///
    /// Deterministic: a pure function of the manifest (no clock, no system random source, no file input). Cost: the
    /// sum of the band compilations plus one key per level.
    /// - Throws: the first band's error (see ``compileBand(_:band:)``); a geometry key that repeats across bands gives
    ///   ``ArchipelagoCurriculumError/exhausted(band:level:rejections:)`` for the later level with `["duplicate": 1]`.
    public static func compile(
        _ manifest: ArchipelagoCurriculumManifest
    ) throws(ArchipelagoCurriculumError) -> ArchipelagoCurriculum {
        var entries: [ArchipelagoCurriculumEntry] = []
        var totals: [String: Int] = [:]
        for band in 0..<manifest.shapes.count {
            let part: (entries: [ArchipelagoCurriculumEntry], rejections: [String: Int]) =
                try compileDetailed(manifest, band: band)
            entries.append(contentsOf: part.entries)
            for (reason, count) in part.rejections { totals[reason, default: 0] += count }
        }
        var seen: Set<String> = []
        for entry in entries {
            guard seen.insert(key(entry.level, budget: solveBudget)).inserted else {
                throw .exhausted(band: entry.band, level: entry.index, rejections: ["duplicate": 1])
            }
        }
        return ArchipelagoCurriculum(id: manifest.id, seed: manifest.seed, entries: entries, rejections: totals)
    }

    /// Compiles band `band` of `manifest`: its 2 authored recipes, then its generated levels sorted by (tunes,
    /// fingerprint), with global indices, ids, final budgets and variety exactly as in ``compile(_:)``.
    ///
    /// Deterministic; depends only on the manifest and `band` (seeds from global level indices). Cost: at most
    /// (perBand − 2) · attempts candidates, each one generation, up to two level builds, up to ``maxRepairs`` repair
    /// solves and one acceptance, plus the authored checks, the final builds and one variety plan of the manifest.
    /// - Throws: ``ArchipelagoCurriculumError/shape(band:reason:)`` ("band") for a band outside the manifest;
    ///   ``ArchipelagoCurriculumError/manifest(_:)`` ("authored") when the band has fewer than 2 authored recipes;
    ///   ``ArchipelagoCurriculumError/recipe(index:reason:)`` for an authored recipe the level refuses (its refused
    ///   field), that fails acceptance (the rejection key) or that repeats a key of the band ("duplicate");
    ///   ``ArchipelagoCurriculumError/exhausted(band:level:rejections:)`` for a generated level without an accepted
    ///   attempt, with that level's rejection counts (the shared filler's refusal, same values).
    public static func compileBand(_ manifest: ArchipelagoCurriculumManifest,
                                   band: Int) throws(ArchipelagoCurriculumError) -> [ArchipelagoCurriculumEntry] {
        try compileDetailed(manifest, band: band).entries
    }

    /// One band's entries and the rejection counts of its generated levels.
    static func compileDetailed(
        _ manifest: ArchipelagoCurriculumManifest, band: Int
    ) throws(ArchipelagoCurriculumError) -> (entries: [ArchipelagoCurriculumEntry], rejections: [String: Int]) {
        guard band >= 0 && band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        let perBand: Int = ArchipelagoCurriculumManifest.perBand
        let authoredPerBand: Int = ArchipelagoCurriculumManifest.authoredPerBand
        guard manifest.authored.count >= (band + 1) * authoredPerBand else { throw .manifest("authored") }
        let shape: ArchipelagoBandShape = manifest.shapes[band]
        var seen: Set<String> = []
        var ordered: [Accepted] = []
        for position in 0..<authoredPerBand {
            let authoredIndex: Int = band * authoredPerBand + position
            let recipe: ArchipelagoRecipe = manifest.authored[authoredIndex]
            let witness: ArchipelagoWitness = try checkAuthored(recipe, index: authoredIndex, seen: &seen)
            ordered.append(Accepted(recipe: recipe, witness: witness))
        }
        let filled: CurriculumBandFill<Accepted>
        do throws(CurriculumFillError) {
            filled = try CurriculumBandFiller.fill(
                band: band, perBand: perBand, authored: authoredPerBand, attempts: shape.attempts,
                seed: manifest.seed, seen: seen
            ) { (random: inout SeededRandom, known: Set<String>) -> Result<CurriculumCandidate<Accepted>,
                                                                          CurriculumRejection> in
                Self.candidate(shape, random: &random, seen: known)
            }
        } catch {
            switch error {
            case .exhausted(let failedBand, let level, let rejections):
                throw .exhausted(band: failedBand, level: level, rejections: rejections)
            case .shape(let reason):
                throw .shape(band: band, reason: reason)
            }
        }
        for accepted in filled.generated { ordered.append(accepted.value) }
        let entries: [ArchipelagoCurriculumEntry] = try finalEntries(manifest, band: band, ordered: ordered)
        return (entries: entries, rejections: filled.rejections)
    }

    /// Checks one authored recipe at budget 50 with tunes 1 … 50 and its own slack, and records its key and
    /// fingerprint.
    private static func checkAuthored(_ recipe: ArchipelagoRecipe, index: Int,
                                      seen: inout Set<String>) throws(ArchipelagoCurriculumError)
        -> ArchipelagoWitness {
        let level: HarmonicArchipelagoLevel
        do throws(HarmonicArchipelagoError) {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            throw .recipe(index: index, reason: error.field)
        }
        let witness: ArchipelagoWitness
        switch accept(level, target: recipe.target, tunes: 1...solveBudget, slack: recipe.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): throw .recipe(index: index, reason: rejection.reason)
        }
        let key: String = geometryKey(level)
        let fingerprint: String = level.fingerprint
        guard !seen.contains(key), !seen.contains(fingerprint) else {
            throw .recipe(index: index, reason: "duplicate")
        }
        seen.insert(key)
        seen.insert(fingerprint)
        return witness
    }

    /// One generation attempt: generate, build, repair, rebuild, accept and the duplicate check; the candidate
    /// (order = tunes, fingerprint and key of the "ha-key" level at budget 50) or the rejection key.
    static func candidate(_ shape: ArchipelagoBandShape, random: inout SeededRandom,
                          seen: Set<String>) -> Result<CurriculumCandidate<Accepted>, CurriculumRejection> {
        guard let recipe = generate(shape, random: &random) else {
            return .failure(CurriculumRejection(reason: "noCandidate"))
        }
        do {
            _ = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            return .failure(CurriculumRejection(reason: "invalidLevel"))
        }
        let repaired: ArchipelagoRecipe = repair(recipe, shape: shape)
        let level: HarmonicArchipelagoLevel
        do {
            level = try Self.level(from: repaired, id: keyID, budget: solveBudget)
        } catch {
            return .failure(CurriculumRejection(reason: "invalidLevel"))
        }
        let witness: ArchipelagoWitness
        switch accept(level, target: repaired.target, tunes: shape.tunes, slack: repaired.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): return .failure(rejection)
        }
        let key: String = geometryKey(level)
        let fingerprint: String = level.fingerprint
        guard !seen.contains(key), !seen.contains(fingerprint) else {
            return .failure(CurriculumRejection(reason: "duplicate"))
        }
        return .success(CurriculumCandidate(value: Accepted(recipe: repaired, witness: witness),
                                            order: witness.tuneCount, fingerprint: fingerprint, key: key))
    }

    /// The entries of `band` in final order: global indices, ids ha-001 …, final budgets, witness fields and variety.
    private static func finalEntries(_ manifest: ArchipelagoCurriculumManifest, band: Int,
                                     ordered: [Accepted]) throws(ArchipelagoCurriculumError)
        -> [ArchipelagoCurriculumEntry] {
        let perBand: Int = ArchipelagoCurriculumManifest.perBand
        let varieties: [LevelVariety] = plannedVariety(manifest)
        var entries: [ArchipelagoCurriculumEntry] = []
        for position in 0..<ordered.count {
            let index: Int = band * perBand + position
            let recipe: ArchipelagoRecipe = ordered[position].recipe
            let witness: ArchipelagoWitness = ordered[position].witness
            let budget: Int = min(solveBudget, witness.tuneCount + recipe.slack)
            let level: HarmonicArchipelagoLevel
            do throws(HarmonicArchipelagoError) {
                level = try Self.level(from: recipe, id: levelID(index), budget: budget)
            } catch {
                throw .recipe(index: index, reason: error.field)
            }
            guard index < varieties.count else { throw .manifest("variety") }
            entries.append(ArchipelagoCurriculumEntry(
                index: index, band: band, level: level, target: witness.target, tunes: witness.tunes,
                tuneCount: witness.tuneCount, fewestMoves: witness.fewestMoves,
                solvingSettings: witness.solvingSettings, contrast: witness.contrast, idea: recipe.idea,
                note: recipe.note, palette: varieties[index].paletteID, variety: varieties[index].values))
        }
        return entries
    }

    /// The id of global level `index`: "ha-" and index + 1 with at least 3 digits.
    static func levelID(_ index: Int) -> String {
        let number: String = String(index + 1)
        let padding: String = String(repeating: "0", count: max(0, 3 - number.count))
        return "ha-" + padding + number
    }

    /// The variety of every level of `manifest` (shapes · perBand levels): seeds derive(seed, i), bands i / perBand.
    static func plannedVariety(_ manifest: ArchipelagoCurriculumManifest) -> [LevelVariety] {
        let perBand: Int = ArchipelagoCurriculumManifest.perBand
        var seeds: [UInt64] = []
        var bands: [Int] = []
        for index in 0..<(manifest.shapes.count * perBand) {
            seeds.append(SeedDerivation.derive(manifest.seed, index: UInt64(index)))
            bands.append(index / perBand)
        }
        return LevelVarietyPlanner.plan(varietySpec, seeds: seeds, bands: bands)
    }

    /// The variety specification of the curriculum (research D8).
    static var varietySpec: VarietySpec {
        do {
            return try VarietySpec(scope: "r03-g04", palettes: ["lagoon", "aurora", "ember", "tidal", "dusk"],
                                   ranges: [VarietyRange(name: "glow", lower: 0.6, upper: 1.0),
                                            VarietyRange(name: "hueShift", lower: -0.08, upper: 0.08),
                                            VarietyRange(name: "membraneScale", lower: 0.8, upper: 1.2)])
        } catch {
            preconditionFailure("the fixed variety specification is valid: \(error)")
        }
    }

    // MARK: Level helpers

    /// Whether `target` holds one in-range mode index and phase step per island of `level`.
    private static func inRange(_ target: ArchipelagoSettings, level: HarmonicArchipelagoLevel) -> Bool {
        let count: Int = level.islands.count
        guard target.modes.count == count && target.steps.count == count else { return false }
        for index in 0..<count {
            let island: ArchipelagoIsland = level.islands[index]
            if target.modes[index] < 0 || target.modes[index] >= island.modes.count { return false }
            if target.steps[index] < 0 || target.steps[index] >= island.steps { return false }
        }
        return true
    }

    /// `level` with another budget (nil when the budget is refused).
    private static func rebudgeted(_ level: HarmonicArchipelagoLevel, budget: Int) -> HarmonicArchipelagoLevel? {
        try? HarmonicArchipelagoLevel(id: level.id, islands: level.islands, bridges: level.bridges,
                                      stones: level.stones, volumes: level.volumes, clearance: level.clearance,
                                      drift: level.drift, budget: budget,
                                      certifiedImpossible: level.certifiedImpossible)
    }

    /// The fingerprint of `level` with id "ha-key", every start mode index and start step 0 and `budget`.
    static func key(_ level: HarmonicArchipelagoLevel, budget: Int) -> String {
        var islands: [ArchipelagoIsland] = []
        for island in level.islands {
            islands.append(ArchipelagoIsland(anchor: island.anchor, amplitude: island.amplitude, modes: island.modes,
                                             startMode: 0, steps: island.steps, startStep: 0, phase: island.phase))
        }
        do {
            let keyed: HarmonicArchipelagoLevel = try HarmonicArchipelagoLevel(
                id: keyID, islands: islands, bridges: level.bridges, stones: level.stones, volumes: level.volumes,
                clearance: level.clearance, drift: level.drift, budget: budget,
                certifiedImpossible: level.certifiedImpossible)
            return keyed.fingerprint
        } catch {
            preconditionFailure("a checked level with starts 0 is always valid: \(error)")
        }
    }

    /// `recipe` with `stones` and `volumes` in place of its own.
    private static func replacing(_ recipe: ArchipelagoRecipe, stones: [ArchipelagoStone],
                                  volumes: [ArchipelagoVolume]) -> ArchipelagoRecipe {
        ArchipelagoRecipe(islands: recipe.islands, bridges: recipe.bridges, stones: stones, volumes: volumes,
                          clearance: recipe.clearance, drift: recipe.drift, target: recipe.target,
                          slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }

    // MARK: Generation helpers

    /// Whether `shape` can give a checked level at all (counts within the level ranges).
    static func fits(_ shape: ArchipelagoBandShape) -> Bool {
        guard HarmonicArchipelagoLevel.islandCounts.contains(shape.islands),
              shape.tuned.lowerBound >= 1, shape.tuned.upperBound <= shape.islands,
              shape.modeCount >= 1, shape.modeCount <= generatedModes.count,
              HarmonicArchipelagoLevel.stepCounts.contains(shape.stepCount),
              shape.modeCount > 1 || shape.stepCount > 1,
              shape.stonesPerBridge.lowerBound >= 0,
              shape.stonesPerBridge.upperBound <= HarmonicArchipelagoLevel.maxStonesPerBridge,
              shape.volumes.lowerBound >= 0, shape.volumes.upperBound <= HarmonicArchipelagoLevel.maxVolumes,
              shape.overtones.lowerBound >= 0, shape.overtones.upperBound <= shape.islands - 1,
              shape.drift.lowerBound >= HarmonicArchipelagoLevel.drifts.lowerBound,
              shape.drift.upperBound <= HarmonicArchipelagoLevel.drifts.upperBound,
              HarmonicArchipelagoLevel.segmentCounts.contains(shape.segments) else { return false }
        return true
    }

    /// The first `count` entries of a Fisher–Yates pass from the front of `values` (entry i swapped with a drawn
    /// entry i … n − 1); all of them, shuffled, when `count` ≥ n.
    static func partialShuffle<T>(_ values: [T], count: Int, random: inout SeededRandom) -> [T] {
        var result: [T] = values
        let total: Int = result.count
        let taken: Int = max(0, min(count, total))
        for index in 0..<taken {
            let other: Int = random.int(index...(total - 1))
            result.swapAt(index, other)
        }
        return Array(result.prefix(taken))
    }

    /// The island anchors and parents of step (1): island 0 in cell (0, 0), each later island in a free neighbour cell
    /// of a drawn parent (parent of island 0: −1); nil when a parent has no free neighbour cell.
    private static func drawLayout(count: Int,
                                   random: inout SeededRandom) -> (anchors: [GridPoint], parents: [Int])? {
        var cells: [(x: Int, y: Int)] = [(x: 0, y: 0)]
        var parents: [Int] = [-1]
        var heights: [Int] = [random.int(heightRange)]
        for island in 1..<max(1, count) {
            let parent: Int = random.int(0...(island - 1))
            var free: [(x: Int, y: Int)] = []
            for offset in neighbours {
                let x: Int = cells[parent].x + offset.dx
                let y: Int = cells[parent].y + offset.dy
                guard cellRange.contains(x), cellRange.contains(y) else { continue }
                var held: Bool = false
                for cell in cells where cell.x == x && cell.y == y { held = true }
                if !held { free.append((x: x, y: y)) }
            }
            guard !free.isEmpty else { return nil }
            cells.append(free[random.int(0...(free.count - 1))])
            parents.append(parent)
            heights.append(random.int(heightRange))
        }
        var anchors: [GridPoint] = []
        for island in 0..<cells.count {
            anchors.append(GridPoint(x: 4 * unit * cells[island].x, y: 4 * unit * cells[island].y,
                                     z: unit * heights[island]))
        }
        return (anchors: anchors, parents: parents)
    }

    /// One uniform setting: per tuned island in level order a mode index then a phase step; fixed islands 0.
    private static func drawSettings(_ shape: ArchipelagoBandShape, count: Int, tuned: Set<Int>,
                                     random: inout SeededRandom) -> ArchipelagoSettings {
        var modes: [Int] = Array(repeating: 0, count: count)
        var steps: [Int] = Array(repeating: 0, count: count)
        for island in 0..<count where tuned.contains(island) {
            modes[island] = random.int(0...(shape.modeCount - 1))
            steps[island] = random.int(0...(shape.stepCount - 1))
        }
        return ArchipelagoSettings(modes: modes, steps: steps)
    }

    /// Up to 64 uniform settings until the tune distance to `target` lies in the shape's tunes; nil otherwise.
    private static func drawStart(_ shape: ArchipelagoBandShape, count: Int, tuned: Set<Int>,
                                  target: ArchipelagoSettings, random: inout SeededRandom) -> ArchipelagoSettings? {
        for _ in 0..<startTries {
            let start: ArchipelagoSettings = drawSettings(shape, count: count, tuned: tuned, random: &random)
            var distance: Int = 0
            for island in 0..<count where tuned.contains(island) {
                distance += RingTurns.distance(from: start.modes[island], to: target.modes[island],
                                               count: shape.modeCount)
                distance += RingTurns.distance(from: start.steps[island], to: target.steps[island],
                                               count: shape.stepCount)
            }
            if shape.tunes.contains(distance) { return start }
        }
        return nil
    }

    /// The samples of every bridge of `level` at `settings` for the ticks 0 … 6: [bridge][tick][sample].
    static func tickSamples(_ level: HarmonicArchipelagoLevel, settings: ArchipelagoSettings) -> [[[GridPoint]]] {
        var result: [[[GridPoint]]] = []
        for bridge in 0..<level.bridges.count {
            var ticks: [[GridPoint]] = []
            for tick in 0..<HarmonicArchipelagoLevel.hold {
                ticks.append(HarmonicArchipelagoField.samples(level, bridge: bridge, settings: settings, tick: tick))
            }
            result.append(ticks)
        }
        return result
    }

    /// The lift of `sample` (sample `k` of `bridge`): its z minus the base line's z, the field's rounded
    /// (P · (M − k) + Q · k) / M.
    static func lift(_ level: HarmonicArchipelagoLevel, bridge: Int, sample: GridPoint, k: Int) -> Int {
        let shape: ArchipelagoBridge = level.bridges[bridge]
        let m: Int = shape.segments
        let p: GridPoint = level.islands[shape.from].anchor
        let q: GridPoint = level.islands[shape.to].anchor
        let base: Int64 = GridPoint.roundedQuotient(Int64(p.z * (m - k) + q.z * k), Int64(m))
        return sample.z - Int(base)
    }

    /// The stone `order` of `bridge` on target sample `k`: the rounded mean of its 7 tick positions, radius u/8 plus
    /// the largest distance from that centre to them (rounded up).
    private static func stone(bridge: Int, order: Int, k: Int, walkways: [[[GridPoint]]]) -> ArchipelagoStone {
        let ticks: [[GridPoint]] = walkways[bridge]
        var sx: Int64 = 0
        var sy: Int64 = 0
        var sz: Int64 = 0
        for tick in ticks {
            sx += Int64(tick[k].x)
            sy += Int64(tick[k].y)
            sz += Int64(tick[k].z)
        }
        let n: Int64 = Int64(ticks.count)
        let centre: GridPoint = GridPoint(x: Int(GridPoint.roundedQuotient(sx, n)),
                                          y: Int(GridPoint.roundedQuotient(sy, n)),
                                          z: Int(GridPoint.roundedQuotient(sz, n)))
        var farthest: Int = 0
        for tick in ticks { farthest = max(farthest, squaredDistance(centre, tick[k])) }
        return ArchipelagoStone(bridge: bridge, order: order, centre: centre, radius: unit / 8 + ceilRoot(farthest))
    }

    /// Whether `point` lies farther than 3 · u/8 from every sample of every bridge at every tick of `walkways`.
    private static func isClear(_ point: GridPoint, of walkways: [[[GridPoint]]]) -> Bool {
        let reach: Int = 3 * unit / 8
        for ticks in walkways {
            for tick in ticks {
                for sample in tick where squaredDistance(point, sample) <= reach * reach { return false }
            }
        }
        return true
    }

    /// The position of `point` along `bridge` in the anchor plane: (point − P) · (Q − P) over x and y.
    private static func along(_ level: HarmonicArchipelagoLevel, bridge: Int, point: GridPoint) -> Int {
        let shape: ArchipelagoBridge = level.bridges[bridge]
        let p: GridPoint = level.islands[shape.from].anchor
        let q: GridPoint = level.islands[shape.to].anchor
        return (point.x - p.x) * (q.x - p.x) + (point.y - p.y) * (q.y - p.y)
    }

    /// The exact squared distance of two grid points (coordinates within ±1,000,000, so no overflow).
    static func squaredDistance(_ a: GridPoint, _ b: GridPoint) -> Int {
        let dx: Int = a.x - b.x
        let dy: Int = a.y - b.y
        let dz: Int = a.z - b.z
        return dx * dx + dy * dy + dz * dz
    }

    /// The least integer r ≥ 0 with r² ≥ `value` (value ≥ 0).
    static func ceilRoot(_ value: Int) -> Int {
        if value <= 0 { return 0 }
        var root: Int = Int(Double(value).squareRoot())
        while root * root < value { root += 1 }
        while root > 0 && (root - 1) * (root - 1) >= value { root -= 1 }
        return root
    }
}
