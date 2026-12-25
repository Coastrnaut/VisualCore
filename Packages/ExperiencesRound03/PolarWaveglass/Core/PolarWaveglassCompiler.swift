// PolarWaveglassCompiler — feature R03-G09-03 T-R03G0903-010, 017 and 021 (agent B) (FR-R03G0903-001, 003 … 009,
// 011, 012; SC-R03G0903-001 … 003, 005, 007; clarifications 2 … 5 and the clarify session; research D2 … D5, D10;
// contract specs/r03-g09-03-procedural-level-compiler-and-autho/contracts/curriculum.md). The compiler of the Polar
// Waveglass curriculum: the exact level of a recipe, the constructive seeded generator of a band shape from a hidden
// target with its twin exclusion, the uniqueness repair, the acceptance checks through the shared
// `CurriculumAcceptance.verdict`, the geometry key (the dihedral images of the rim included), the ideas a level uses
// and the deterministic compilation of a manifest (or one band of it) through the shared `CurriculumBandAssembly`.
// Modelled on Phase Prism's compiler (R03-G08-03); the start draw and the competitor pick are the shared
// `CurriculumDraw` steps (research D1), never a copy.
//
// Generation (research D2), every draw from the given `SeededRandom` in this fixed order, at most 64 crystal draws; a
// draw that breaks a rule below is redrawn. (1) The lens count `int(lenses)` and the dial count `int(dials)`. (2) The
// target petals: `partialShuffle([1, 2, 3, 4, 5, 6], count: lenses)`, so pairwise distinct (two lenses of one petal
// count can trade amplitude and twist with an identical rim). (3) The dial slots: `partialShuffle` of every (lens,
// kind) with kind among the shape's kinds (lens-major, kinds in `PolarDial` order: petals, amplitude, twist), taken in
// that order, a twist beyond the shape's twist dials skipped, until the dial count is met (too few: redraw). (4) Per
// lens in order: the target amplitude `int(1 … maxAmplitude)`, the target twist `int(0 … 23)`; for a petal dial a list
// of size `int(listSizes)` (at most 6): the target and the first size − 1 of a `partialShuffle` of the other petal
// counts, sorted; for an amplitude dial likewise of size min(`int(listSizes)`, maxAmplitude) from 1 … maxAmplitude; a
// dial that does not turn holds the target alone. (5) Rule "swap": two lenses whose target values each lie in the
// other's domains (its petals and amplitude in the other's lists, its twist equal to the other's or the other's twist
// adjustable) give the identical rim at the swapped setting. (6) The base 16 · Σ largest allowed amplitude +
// `int(8 … 32)` (above 255: redraw). (7) Rule "crests": a target rim of 0 or more than 12 strict crests; the gates are
// the crests in spoke order, each window the crest radius widened by `int(halfWidth)` below and then above, clamped
// to 1 … 511. (8) The shard count `int(shards)`; the sectors `partialShuffle(0 ..< 24, count:)`; per sector in that
// order a gap `int(1 … 6)`, a height `int(0 … 8)` and a side `int(0 … 1)`: side 1 places the band lo − gap − height …
// lo − gap below the target's swept interval lo … hi when that is at least 1, otherwise hi + gap … hi + gap + height
// above it (above 511: redraw); stored sorted by (sector, lo, hi). (9) The "pw-key" level at budget 60 must validate
// and the target must be a board the judgement solves (else redraw). (10) The start: `CurriculumDraw.start` on the
// target's domain-index vector with half widths 6 (twist) and ⌊|allowed| / 2⌋ (petal or amplitude dial), the shape's
// moves and 64 tries, `distance` = `PolarWaveglassRim.dialSteps` to the target and `solves` = the judgement; none:
// nil (`noCandidate`). Slack is the shape's; idea and note nil.
//
// Repair (research D3): while the solver reports more than one solving setting (at most 16 rounds), the competitor
// is `CurriculumDraw.competitor` of the target's domain-index vector over the certificate's solutions (odometer
// order). `repair(_:competitor:maxShards:)` narrows the lowest gate whose competitor radius differs from the target's
// (hi = competitor − 1 above, lo = competitor + 1 below; the target stays inside), else adds a shard in the first
// sector 0 … 23 whose swept interval differs where the competitor exceeds the target ([target hi + 1, competitor hi]
// above or [competitor lo, target lo − 1] below), while the shards stay below `maxShards` (the shape's most) and the
// shard is new. No separator, or 16 rounds without uniqueness: "ambiguous"; no certificate: "uncertified".
//
// Acceptance (contract; clarify Q1): the target is a board of the level that the judgement solves ("targetFails");
// then `PolarWaveglassSolver.solve` with the 4,000,000 work budget (a thrown `PolarSolverError` is "invalidLevel");
// then `CurriculumAcceptance.verdict` with every check ("trivial", "unsolvable", "undecided", "uncertified",
// "ambiguous", "targetFails", "outOfBand", "overBudget" above 60, "noContrast", "unverified"), its replay
// `PolarWaveglassReplay.verify` on the level rebuilt with budget moves + slack. The candidate step adds "noCandidate"
// (a generate nil), "invalidLevel" (a refused level), "ambiguous" and "uncertified" from the repair, then "untaught"
// (an idea introduced after the band) and "duplicate" (the fingerprint or the geometry key already in the filler's
// seen set).
//
// Geometry key (research D5): `CanonicalJSON.fingerprint` of {base, lenses sorted by their canonical encoding, gates
// sorted by spoke, shards sorted by (sector, lo, hi)}, the smallest (as strings) over the images under the rotations
// by k spokes that every lens admits (petals · k mod 24 equal over its allowed petals; spoke s → s + k, sector → sector
// + k, twist t → t + petals · k) each with and without the reflection (spoke s → −s, sector k → −k − 1, twist
// t → −t), all mod 24: at most 48 images. Start values and windows are part of it; id, budget, version and
// `certifiedImpossible` are not.
//
// Ideas (spec "Ideas"): `twistDial` a twist-adjustable lens; `amplitudeDial` an amplitude-adjustable lens; `petalDial`
// a petal-adjustable lens; `shard` at least one shard; `twoModes` 2 or more lenses; `fixedLens` a lens with no
// adjustable dial; `twinTwists` 2 or more twist-adjustable lenses; `threeModes` 3 or more lenses; `fourModes` 4 lenses;
// never `practice`. Introduced (band indices 0 … 4 = spec bands 1 … 5): band 0 `twistDial`, `amplitudeDial`; band 1
// `petalDial`, `shard`; band 2 `twoModes`, `fixedLens`; band 3 `twinTwists`, `threeModes`; band 4 `fourModes`,
// `practice`.
//
// Compilation (clarifications 3, 4; research D4, D10): per band `CurriculumBandAssembly.assemble` with the 2 authored
// recipes first in written order (checked at budget 60 with moves 1 … 60 and their own slack, never repaired, then the
// idea and duplicate checks; refused with `recipe(index:reason:)`), then the 18 generated levels of the shared filler
// (seeds from the manifest seed by the global level index, then by the attempt; sorted by (moves, fingerprint of the
// "pw-key" level at budget 60)); ids pw-001 … pw-100 from the global index (`CurriculumText.levelID`); final budget
// moves + slack; world index / 10 + 1 and tier equal to the world; variety from `LevelVarietyPlanner.planCurriculum`
// over all levels of the manifest, so `compileBand` depends only on the manifest and the band index and `compile`
// equals the concatenation of its bands. Integers only in the rules; no clock, no system random source, no file input.
//
// R03-G10-03 T-R03G1003-007 (research D1; contracts/curriculum-lifts.md "Polar Waveglass adoption"): the repair loop,
// the domain vector, the witness acceptance, the least geometry key and the band join are the shared
// `CurriculumRepair.repaired`, `CurriculumDraw.indices`, `CurriculumAcceptance.accept`,
// `CanonicalJSON.leastFingerprint` and `CurriculumBandAssembly.joinBands`; checks, rejection keys, errors and draws are
// unchanged, so the stored curriculum stays byte for byte.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// The Polar Waveglass level compiler (see the file header for the rules). Pure and deterministic.
public enum PolarWaveglassCompiler {
    /// The solver work budget per solve: 4,000,000 visited search nodes (`PolarWaveglassSolver.defaultBudget`; every
    /// level of the band table holds at most 5,184 settings).
    public static let workBudget: Int = 4_000_000

    /// The most repair rounds per candidate: 16.
    static let maxRepairs: Int = 16
    /// The id of the solve and key levels.
    static let keyID: String = "pw-key"
    /// The id prefix of catalog levels.
    static let idPrefix: String = "pw"
    /// The budget levels are solved with before their final budget is known (also the largest budget).
    static let solveBudget: Int = 60
    /// The crystal draws per candidate.
    static let drawTries: Int = 64
    /// The draws for a start whose dial steps lie in the shape's moves.
    static let startTries: Int = 64
    /// The largest offset of a twist dial in a start draw: 6 steps.
    static let twistOffset: Int = 6
    /// The most crests a target rim may have: 12 (one gate per crest).
    static let maxCrests: Int = 12
    /// The widest window half-width a shape may draw: 16.
    static let maxHalfWidth: Int = 16
    /// The longest move range a shape may ask for: 32.
    static let maxMoves: Int = 32
    /// The most adjustable dials a shape may ask for: 12 (three per lens).
    static let maxDials: Int = 12
    /// The petal counts a lens may show: 1 … 6.
    static let petalCounts: [Int] = [1, 2, 3, 4, 5, 6]

    // MARK: Level of a recipe

    /// The exact level of `recipe` with `id` and `budget`: its base, lenses (with their start values, allowed lists
    /// and twist flags), gates and shards as given. The target is not read (``accept(_:target:moves:slack:)``
    /// checks it).
    ///
    /// Range: any recipe; the level's own ranges apply. Deterministic. Cost: one level validation,
    /// O(lenses · |allowed| + gates + shards²).
    /// - Throws: the first ``PolarWaveglassError`` of the level initializer.
    public static func level(from recipe: PolarRecipe, id: String,
                             budget: Int) throws(PolarWaveglassError) -> PolarWaveglassLevel {
        try PolarWaveglassLevel(id: id, base: recipe.base, lenses: recipe.lenses, gates: recipe.gates,
                                shards: recipe.shards, budget: budget)
    }

    // MARK: Generation

    /// A random recipe within `shape` (research D2; see the file header), drawing only from `random` in a fixed order;
    /// nil when no candidate fits: a shape outside the level ranges (before any draw), 64 crystal draws that each
    /// break a rule, or no start within the shape's moves after 64 start draws.
    ///
    /// The target petals are pairwise distinct, no two lenses can swap their target values, the target rim has 1 … 12
    /// crests and the gates are exactly those crests with windows holding their radii, and every shard lies clear of
    /// the target's swept interval, so the judgement solves the target, a board of the level. The start differs from
    /// the target, does not solve and lies within the shape's moves of it. Deterministic: the same shape and generator
    /// state give the same recipe and leave the same state. Cost: at most 64 crystal draws, each O(lenses · 24 +
    /// shards) integer steps, one level validation and one judgement, then at most 64 start draws, each at most one
    /// dial-step count and one judgement.
    public static func generate(_ shape: PolarBandShape, random: inout SeededRandom) -> PolarRecipe? {
        guard fits(shape) else { return nil }
        for _ in 0..<drawTries {
            guard let draft = drawCrystal(shape, random: &random) else { continue }
            guard let start = drawStart(draft.level, target: draft.target, moves: shape.moves,
                                        random: &random) else { return nil }
            var lenses: [PolarWaveglassLevel.Lens] = []
            for index in 0..<draft.level.lenses.count {
                let lens: PolarWaveglassLevel.Lens = draft.level.lenses[index]
                lenses.append(PolarWaveglassLevel.Lens(
                    petals: start.petals[index], allowedPetals: lens.allowedPetals,
                    amplitude: start.amplitudes[index], allowedAmplitudes: lens.allowedAmplitudes,
                    twist: start.twists[index], twistAdjustable: lens.twistAdjustable))
            }
            return PolarRecipe(base: draft.level.base, lenses: lenses, gates: draft.level.gates,
                               shards: draft.level.shards, target: draft.target, slack: shape.slack, idea: nil,
                               note: nil)
        }
        return nil
    }

    /// A disk and its hidden target, before the start is drawn.
    struct Draft {
        /// The "pw-key" level at budget 60 with every lens at its target values.
        let level: PolarWaveglassLevel
        /// The hidden target setting.
        let target: PolarSetting
    }

    /// One crystal draw (steps 1 … 9 of the file header): the draft, or nil when it breaks a rule (redraw).
    static func drawCrystal(_ shape: PolarBandShape, random: inout SeededRandom) -> Draft? {
        // (1) Lens and dial counts.
        let lensCount: Int = random.int(shape.lenses)
        let dialCount: Int = random.int(shape.dials)
        // (2) Distinct target petals.
        let petals: [Int] = random.partialShuffle(petalCounts, count: lensCount)
        // (3) Dial slots.
        var slots: [PolarVariable] = []
        for lens in 0..<lensCount {
            for kind in PolarDial.allCases where shape.kinds.contains(kind) {
                slots.append(PolarVariable(lens: lens, dial: kind))
            }
        }
        let shuffled: [PolarVariable] = random.partialShuffle(slots, count: slots.count)
        var chosen: Set<PolarVariable> = []
        var twists: Int = 0
        for slot in shuffled {
            if chosen.count == dialCount { break }
            if slot.dial == .twist {
                if twists >= shape.twistDials { continue }
                twists += 1
            }
            chosen.insert(slot)
        }
        guard chosen.count == dialCount else { return nil }
        // (4) Target values and allowed lists.
        var lenses: [PolarWaveglassLevel.Lens] = []
        var amplitudes: [Int] = []
        var turns: [Int] = []
        for index in 0..<lensCount {
            let amplitude: Int = random.int(1...shape.maxAmplitude)
            let twist: Int = random.int(0...(PolarWaveglassLevel.spokes - 1))
            var allowedPetals: [Int] = [petals[index]]
            if chosen.contains(PolarVariable(lens: index, dial: .petals)) {
                let size: Int = min(random.int(shape.listSizes), petalCounts.count)
                allowedPetals = list(around: petals[index], from: petalCounts, size: size, random: &random)
            }
            var allowedAmplitudes: [Int] = [amplitude]
            if chosen.contains(PolarVariable(lens: index, dial: .amplitude)) {
                let size: Int = min(random.int(shape.listSizes), shape.maxAmplitude)
                allowedAmplitudes = list(around: amplitude, from: Array(1...shape.maxAmplitude), size: size,
                                         random: &random)
            }
            lenses.append(PolarWaveglassLevel.Lens(
                petals: petals[index], allowedPetals: allowedPetals, amplitude: amplitude,
                allowedAmplitudes: allowedAmplitudes, twist: twist,
                twistAdjustable: chosen.contains(PolarVariable(lens: index, dial: .twist))))
            amplitudes.append(amplitude)
            turns.append(twist)
        }
        let target: PolarSetting = PolarSetting(petals: petals, amplitudes: amplitudes, twists: turns)
        // (5) The swap rule.
        guard !hasSwap(lenses, target: target) else { return nil }
        // (6) The base.
        var reach: Int = 0
        for lens in lenses { reach += PolarWaveglassLevel.tableScale * lens.largestAmplitude }
        let base: Int = reach + random.int(8...32)
        guard PolarWaveglassLevel.baseRange.contains(base) else { return nil }
        // (7) The crest rule and the gates.
        let rim: [Int] = rimRadii(base: base, lenses: lenses, target: target)
        let crests: [Int] = CyclicProfile.crests(rim)
        guard !crests.isEmpty, crests.count <= maxCrests else { return nil }
        var gates: [PolarWaveglassLevel.Gate] = []
        for spoke in crests {
            let below: Int = random.int(shape.halfWidth)
            let above: Int = random.int(shape.halfWidth)
            let radius: Int = rim[spoke]
            gates.append(PolarWaveglassLevel.Gate(
                spoke: spoke, lo: max(PolarWaveglassLevel.radiusRange.lowerBound, radius - below),
                hi: min(PolarWaveglassLevel.radiusRange.upperBound, radius + above)))
        }
        // (8) Shards clear of the target's sweeps.
        let shardCount: Int = random.int(shape.shards)
        let sectors: [Int] = random.partialShuffle(Array(0..<PolarWaveglassLevel.spokes), count: shardCount)
        var shards: [PolarWaveglassLevel.Shard] = []
        for sector in sectors {
            let gap: Int = random.int(1...6)
            let height: Int = random.int(0...8)
            let side: Int = random.int(0...1)
            guard let swept = CyclicProfile.sweep(rim, segment: sector) else { return nil }
            let shard: PolarWaveglassLevel.Shard
            if side == 1 && swept.lowerBound - gap - height >= PolarWaveglassLevel.radiusRange.lowerBound {
                shard = PolarWaveglassLevel.Shard(sector: sector, lo: swept.lowerBound - gap - height,
                                                  hi: swept.lowerBound - gap)
            } else {
                shard = PolarWaveglassLevel.Shard(sector: sector, lo: swept.upperBound + gap,
                                                  hi: swept.upperBound + gap + height)
            }
            guard PolarWaveglassLevel.radiusRange.contains(shard.lo),
                  PolarWaveglassLevel.radiusRange.contains(shard.hi) else { return nil }
            shards.append(shard)
        }
        shards.sort(by: shardOrder)
        // (9) The level and its target.
        guard let level = try? PolarWaveglassLevel(id: keyID, base: base, lenses: lenses, gates: gates,
                                                   shards: shards, budget: solveBudget) else { return nil }
        guard PolarWaveglassPuzzle(level: level).isBoard(target),
              PolarWaveglassRim.judge(level, target) == .solved else { return nil }
        return Draft(level: level, target: target)
    }

    /// `value` and the first `size` − 1 of a `partialShuffle` of the other entries of `values` (ascending), sorted.
    static func list(around value: Int, from values: [Int], size: Int,
                     random: inout SeededRandom) -> [Int] {
        var others: [Int] = []
        for candidate in values where candidate != value { others.append(candidate) }
        var result: [Int] = [value]
        result.append(contentsOf: random.partialShuffle(others, count: size - 1))
        return result.sorted()
    }

    /// Up to 64 start draws (step 10 of the file header): `CurriculumDraw.start` on the target's domain-index vector
    /// with half widths 6 (twist) and ⌊|allowed| / 2⌋, the first draw that differs from the target, does not solve
    /// and lies within `moves` dial steps of it, as a setting; nil otherwise.
    static func drawStart(_ level: PolarWaveglassLevel, target: PolarSetting, moves: ClosedRange<Int>,
                          random: inout SeededRandom) -> PolarSetting? {
        guard let goal = domainVector(level, target) else { return nil }
        var sizes: [Int] = []
        var halfWidths: [Int] = []
        for variable in PolarWaveglassRim.variables(level) {
            let size: Int = PolarWaveglassRim.domain(level, variable).count
            sizes.append(size)
            halfWidths.append(variable.dial == .twist ? twistOffset : size / 2)
        }
        let distance: ([Int]) -> Int? = { (values: [Int]) -> Int? in
            guard let setting = PolarWaveglassRim.setting(level, values: values) else { return nil }
            return PolarWaveglassRim.dialSteps(level, from: setting, to: target)
        }
        let solves: ([Int]) -> Bool = { (values: [Int]) -> Bool in
            guard let setting = PolarWaveglassRim.setting(level, values: values) else { return false }
            return PolarWaveglassRim.judge(level, setting) == .solved
        }
        guard let drawn = CurriculumDraw.start(target: goal, sizes: sizes, halfWidths: halfWidths, moves: moves,
                                               tries: startTries, random: &random, distance: distance,
                                               solves: solves) else { return nil }
        return PolarWaveglassRim.setting(level, values: drawn)
    }

    // MARK: Twin exclusion

    /// The first twin-exclusion rule (research D2) that `level` breaks at `target`, in the order "swap" (two lenses
    /// whose target values each lie in the other's domains) and "crests" (a target rim of 0 or more than 12 strict
    /// crests); nil when it breaks neither. `target` must hold one entry per lens in each list. Deterministic.
    /// Cost: O(lenses² · |allowed| + lenses · 24).
    static func twinRule(_ level: PolarWaveglassLevel, target: PolarSetting) -> String? {
        if hasSwap(level.lenses, target: target) { return "swap" }
        let crests: [Int] = CyclicProfile.crests(PolarWaveglassRim.radii(level, target))
        if crests.isEmpty || crests.count > maxCrests { return "crests" }
        return nil
    }

    /// Whether two lenses can swap their target values: lens j's target petals and amplitude lie in lens i's allowed
    /// lists and its twist equals lens i's target twist or lens i's twist turns, and the same from j to i, for target
    /// values that differ (the swapped setting is then another setting with the identical rim).
    static func hasSwap(_ lenses: [PolarWaveglassLevel.Lens], target: PolarSetting) -> Bool {
        guard target.petals.count == lenses.count, target.amplitudes.count == lenses.count,
              target.twists.count == lenses.count else { return false }
        for first in 0..<lenses.count {
            for second in (first + 1)..<max(first + 1, lenses.count) {
                let same: Bool = target.petals[first] == target.petals[second]
                    && target.amplitudes[first] == target.amplitudes[second]
                    && target.twists[first] == target.twists[second]
                if same { continue }
                if holds(lenses[first], target: target, index: first, value: second)
                    && holds(lenses[second], target: target, index: second, value: first) {
                    return true
                }
            }
        }
        return false
    }

    /// Whether `lens` (lens `index` of the level) can show lens `value`'s target values.
    static func holds(_ lens: PolarWaveglassLevel.Lens, target: PolarSetting, index: Int, value: Int) -> Bool {
        lens.allowedPetals.contains(target.petals[value])
            && lens.allowedAmplitudes.contains(target.amplitudes[value])
            && (lens.twistAdjustable || target.twists[value] == target.twists[index])
    }

    // MARK: Repair

    /// `recipe` with one window narrowed or one shard added that separates its target from `competitor` (research
    /// D3; see the file header): the lowest gate whose competitor radius differs from the target's has its window
    /// narrowed to exclude the competitor's radius (the target's stays inside); else the first sector 0 … 23 whose
    /// swept interval differs where the competitor exceeds the target gains a shard covering only the competitor's
    /// excess. Nil when the recipe's level is refused, `competitor` or the target is not a board of it, `competitor`
    /// equals the target, the radii and sweeps leave no separator, or the needed shard would make `maxShards` (or 24)
    /// shards be exceeded or is already present.
    ///
    /// Range: any recipe, setting and `maxShards`. Deterministic (no random source). Cost: one level validation, two
    /// rims and O(gates + 24 + shards log shards).
    public static func repair(_ recipe: PolarRecipe, competitor: PolarSetting,
                              maxShards: Int) -> PolarRecipe? {
        guard let level = try? Self.level(from: recipe, id: keyID, budget: solveBudget) else { return nil }
        let puzzle: PolarWaveglassPuzzle = PolarWaveglassPuzzle(level: level)
        guard competitor != recipe.target, puzzle.isBoard(competitor), puzzle.isBoard(recipe.target) else {
            return nil
        }
        let wanted: [Int] = PolarWaveglassRim.radii(level, recipe.target)
        let rival: [Int] = PolarWaveglassRim.radii(level, competitor)
        for index in 0..<recipe.gates.count {
            let gate: PolarWaveglassLevel.Gate = recipe.gates[index]
            let goal: Int = wanted[gate.spoke]
            let other: Int = rival[gate.spoke]
            guard goal != other else { continue }
            var gates: [PolarWaveglassLevel.Gate] = recipe.gates
            if other > goal {
                gates[index] = PolarWaveglassLevel.Gate(spoke: gate.spoke, lo: gate.lo, hi: min(gate.hi, other - 1))
            } else {
                gates[index] = PolarWaveglassLevel.Gate(spoke: gate.spoke, lo: max(gate.lo, other + 1), hi: gate.hi)
            }
            return replacing(recipe, gates: gates, shards: recipe.shards)
        }
        for sector in 0..<PolarWaveglassLevel.spokes {
            guard let goal = CyclicProfile.sweep(wanted, segment: sector),
                  let other = CyclicProfile.sweep(rival, segment: sector) else { return nil }
            let shard: PolarWaveglassLevel.Shard
            if other.upperBound > goal.upperBound {
                shard = PolarWaveglassLevel.Shard(sector: sector, lo: goal.upperBound + 1, hi: other.upperBound)
            } else if other.lowerBound < goal.lowerBound {
                shard = PolarWaveglassLevel.Shard(sector: sector, lo: other.lowerBound, hi: goal.lowerBound - 1)
            } else {
                continue
            }
            guard recipe.shards.count < min(maxShards, PolarWaveglassLevel.maxShards),
                  !recipe.shards.contains(shard) else { return nil }
            var shards: [PolarWaveglassLevel.Shard] = recipe.shards
            shards.append(shard)
            shards.sort(by: shardOrder)
            return replacing(recipe, gates: recipe.gates, shards: shards)
        }
        return nil
    }

    /// `recipe` after the repair rounds of the candidate step (research D3): each round builds the "pw-key" level at
    /// budget 60 and solves it; while it is solved with more than one solving setting, the certificate's first
    /// solution other than the target's domain-index vector (`CurriculumDraw.competitor`) is the competitor and
    /// ``repair(_:competitor:maxShards:)`` narrows one window or adds one shard. The recipe as it stands when the
    /// level is unique, not solved (acceptance reports why) or its target is not a board; "invalidLevel" for a refused
    /// level or solve; "uncertified" for a solve with more than one solving setting and no certificate; "ambiguous"
    /// when no competitor, no separator or no round is left.
    ///
    /// The loop is the shared `CurriculumRepair.repaired` (R03-G10-03, research D1) with `maxRounds` ``maxRepairs``:
    /// its probe builds and solves the level of the current recipe and its repair converts the competitor's domain
    /// indices to a setting of that level (``PolarWaveglassRim/setting(_:values:)``; nil is "ambiguous") before
    /// ``repair(_:competitor:maxShards:)``.
    ///
    /// Deterministic. Cost: at most ``maxRepairs`` + 1 level validations and solves within ``workBudget``.
    static func repaired(_ recipe: PolarRecipe, maxShards: Int) -> Result<PolarRecipe, CurriculumRejection> {
        // The level the last probe built; the repair of a round always follows the probe of the same recipe.
        var probed: PolarWaveglassLevel? = nil
        return CurriculumRepair.repaired(
            recipe, maxRounds: maxRepairs,
            probe: { (current: PolarRecipe) -> Result<CurriculumProbe, CurriculumRejection> in
                let level: PolarWaveglassLevel
                do throws(PolarWaveglassError) {
                    level = try Self.level(from: current, id: Self.keyID, budget: Self.solveBudget)
                } catch {
                    return .failure(CurriculumRejection(reason: "invalidLevel"))
                }
                probed = level
                let result: PolarSolverResult
                do {
                    result = try PolarWaveglassSolver.solve(level, start: nil, budget: Self.workBudget)
                } catch {
                    return .failure(CurriculumRejection(reason: "invalidLevel"))
                }
                guard case .solved(let witness) = result, witness.solutionCount > 1 else { return .success(.settled) }
                guard let certificate = witness.certificate else {
                    return .failure(CurriculumRejection(reason: "uncertified"))
                }
                guard let goal = Self.domainVector(level, current.target) else { return .success(.settled) }
                return .success(.ambiguous(goal: goal, solutions: certificate.solutions))
            },
            repair: { (current: PolarRecipe, rival: [Int]) -> PolarRecipe? in
                guard let level = probed, let setting = PolarWaveglassRim.setting(level, values: rival) else {
                    return nil
                }
                return Self.repair(current, competitor: setting, maxShards: maxShards)
            })
    }

    /// The domain-index vector of `setting` over ``PolarWaveglassRim/variables(_:)`` (the shared
    /// `CurriculumDraw.indices` of its values and the variables' domains); nil when a value is not in its variable's
    /// domain or `setting` does not hold one entry per lens in each list.
    static func domainVector(_ level: PolarWaveglassLevel, _ setting: PolarSetting) -> [Int]? {
        let lenses: Int = level.lenses.count
        guard setting.petals.count == lenses, setting.amplitudes.count == lenses,
              setting.twists.count == lenses else { return nil }
        var values: [Int] = []
        var domains: [[Int]] = []
        for variable in PolarWaveglassRim.variables(level) {
            values.append(PolarWaveglassSolver.value(of: variable, in: setting))
            domains.append(PolarWaveglassRim.domain(level, variable))
        }
        return CurriculumDraw.indices(values: values, domains: domains)
    }

    /// The first of `solutions` (odometer order) other than `goal` (`CurriculumDraw.competitor`), as a setting
    /// (``PolarWaveglassRim/setting(_:values:)``); nil when every solution is `goal` or the first other one is not a
    /// vector of the level.
    static func competitor(_ level: PolarWaveglassLevel, goal: [Int], solutions: [[Int]]) -> PolarSetting? {
        guard let vector = CurriculumDraw.competitor(goal: goal, solutions: solutions) else { return nil }
        return PolarWaveglassRim.setting(level, values: vector)
    }

    // MARK: Acceptance

    /// The acceptance checks of a candidate level in order (see the file header; after the target and solve checks,
    /// the shared `CurriculumAcceptance.accept` of the solver's witness): the accepted witness, or the rejection with
    /// its key ("targetFails", "invalidLevel", "trivial", "unsolvable", "undecided", "uncertified",
    /// "ambiguous", "outOfBand", "overBudget", "noContrast" or "unverified"). The idea and duplicate checks need the
    /// band and the compilation's history and are made by the candidate step.
    ///
    /// Range: any checked level; `target` any setting (not a board of the level, or not solved, is "targetFails");
    /// `moves` any range; `slack` any integer (a replay budget outside 1 … 60 does not replay: "unverified").
    /// Deterministic. Cost: one judgement, one solve within ``workBudget`` (with its contrast judgements), at most one
    /// level validation and one replay.
    public static func accept(_ level: PolarWaveglassLevel, target: PolarSetting, moves: ClosedRange<Int>,
                              slack: Int) -> Result<PolarWitness, CurriculumRejection> {
        let puzzle: PolarWaveglassPuzzle = PolarWaveglassPuzzle(level: level)
        guard puzzle.isBoard(target), PolarWaveglassRim.judge(level, target) == .solved else {
            return .failure(CurriculumRejection(reason: "targetFails"))
        }
        let result: PolarSolverResult
        do {
            result = try PolarWaveglassSolver.solve(level, start: nil, budget: workBudget)
        } catch {
            return .failure(CurriculumRejection(reason: "invalidLevel"))
        }
        let found: PolarWitness?
        let kind: CurriculumSolveKind
        switch result {
        case .solved(let witness):
            found = witness
            kind = .solved
        case .trivial:
            found = nil
            kind = .trivial
        case .unsolvable:
            found = nil
            kind = .unsolvable
        case .undecided:
            found = nil
            kind = .undecided
        }
        return CurriculumAcceptance.accept(
            found, kind: kind,
            summary: { (witness: PolarWitness) -> CurriculumSolveSummary in
                CurriculumSolveSummary(
                    kind: .solved, certified: witness.certificate != nil, unique: witness.solutionCount == 1,
                    targetMatches: witness.target == target, moveCount: witness.moveCount,
                    hasContrast: witness.contrast != nil)
            },
            moves: moves, slack: slack, largestBudget: solveBudget,
            replays: { (witness: PolarWitness) -> Bool in
                guard let finalLevel = rebudgeted(level, budget: witness.moveCount + slack) else { return false }
                return PolarWaveglassReplay.verify(finalLevel, witness: witness)
            })
    }

    // MARK: Geometry key

    /// The geometry key of `level` (research D5; see the file header): the smallest (as strings) of the
    /// `CanonicalJSON.fingerprint`s of its disk's images under every admitted rotation, each with and without the
    /// reflection, with lenses sorted by their canonical encoding, gates by spoke and shards by (sector, lo, hi).
    /// Levels that differ only in id, budget, version or flag, that list the same lenses or shards in another order,
    /// or that are mirror images or admitted rotations of each other share it; a moved window or shard changes it.
    ///
    /// The least of the images' fingerprints is the shared `CanonicalJSON.leastFingerprint` (R03-G10-03, research
    /// D1). Rotation 0 is always admitted, so the images are never empty; the fallback (the unrotated, unreflected
    /// image's fingerprint) is kept for safety.
    ///
    /// Deterministic (64 lowercase hex characters). Cost: at most 48 images, each O(lenses log lenses + gates +
    /// shards log shards) plus one encoding and hash of at most 4 lenses, 12 gates and 24 shards.
    public static func geometryKey(_ level: PolarWaveglassLevel) -> String {
        var images: [KeyDisk] = []
        for rotation in 0..<PolarWaveglassLevel.spokes where admits(level.lenses, rotation: rotation) {
            for reflected in [false, true] {
                images.append(image(level, rotation: rotation, reflected: reflected))
            }
        }
        return CanonicalJSON.leastFingerprint(images)
            ?? CanonicalJSON.fingerprint(image(level, rotation: 0, reflected: false))
    }

    /// Whether every lens admits the rotation by `rotation` spokes: petals · rotation mod 24 is the same for all its
    /// allowed petal counts (always for a fixed petal count).
    static func admits(_ lenses: [PolarWaveglassLevel.Lens], rotation: Int) -> Bool {
        for lens in lenses {
            var shift: Int? = nil
            for petals in lens.allowedPetals {
                let turned: Int = RingTurns.wrapped(petals * rotation, count: PolarWaveglassLevel.spokes)
                if let known = shift, known != turned { return false }
                shift = turned
            }
        }
        return true
    }

    /// The disk of the geometry key: base and the sorted lenses, gates and shards.
    struct KeyDisk: Encodable {
        let base: Int
        let lenses: [PolarWaveglassLevel.Lens]
        let gates: [PolarWaveglassLevel.Gate]
        let shards: [PolarWaveglassLevel.Shard]
    }

    /// The image of `level` under the rotation by `rotation` spokes, then the reflection when `reflected`, with its
    /// items sorted (see ``geometryKey(_:)``).
    static func image(_ level: PolarWaveglassLevel, rotation: Int, reflected: Bool) -> KeyDisk {
        let spokes: Int = PolarWaveglassLevel.spokes
        var lenses: [PolarWaveglassLevel.Lens] = []
        for lens in level.lenses {
            var twist: Int = RingTurns.wrapped(lens.twist + lens.petals * rotation, count: spokes)
            if reflected { twist = RingTurns.wrapped(-twist, count: spokes) }
            lenses.append(PolarWaveglassLevel.Lens(petals: lens.petals, allowedPetals: lens.allowedPetals,
                                                   amplitude: lens.amplitude,
                                                   allowedAmplitudes: lens.allowedAmplitudes, twist: twist,
                                                   twistAdjustable: lens.twistAdjustable))
        }
        var gates: [PolarWaveglassLevel.Gate] = []
        for gate in level.gates {
            var spoke: Int = RingTurns.wrapped(gate.spoke + rotation, count: spokes)
            if reflected { spoke = RingTurns.wrapped(-spoke, count: spokes) }
            gates.append(PolarWaveglassLevel.Gate(spoke: spoke, lo: gate.lo, hi: gate.hi))
        }
        var shards: [PolarWaveglassLevel.Shard] = []
        for shard in level.shards {
            var sector: Int = RingTurns.wrapped(shard.sector + rotation, count: spokes)
            if reflected { sector = RingTurns.wrapped(-sector - 1, count: spokes) }
            shards.append(PolarWaveglassLevel.Shard(sector: sector, lo: shard.lo, hi: shard.hi))
        }
        return keyDisk(base: level.base, lenses: lenses, gates: gates, shards: shards)
    }

    /// One image of a disk with its items sorted (see ``geometryKey(_:)``): lenses by their canonical encoding, gates
    /// by spoke, shards by (sector, lo, hi).
    static func keyDisk(base: Int, lenses: [PolarWaveglassLevel.Lens], gates: [PolarWaveglassLevel.Gate],
                        shards: [PolarWaveglassLevel.Shard]) -> KeyDisk {
        var texts: [String] = []
        for lens in lenses {
            let data: Data = (try? CanonicalJSON.data(lens)) ?? Data()
            texts.append(String(decoding: data, as: UTF8.self))
        }
        let order: [Int] = Array(0..<lenses.count).sorted { (a: Int, b: Int) -> Bool in texts[a] < texts[b] }
        var orderedLenses: [PolarWaveglassLevel.Lens] = []
        for index in order { orderedLenses.append(lenses[index]) }
        let orderedGates: [PolarWaveglassLevel.Gate] = gates.sorted { (a: PolarWaveglassLevel.Gate,
                                                                       b: PolarWaveglassLevel.Gate) -> Bool in
            a.spoke < b.spoke
        }
        return KeyDisk(base: base, lenses: orderedLenses, gates: orderedGates, shards: shards.sorted(by: shardOrder))
    }

    // MARK: Ideas

    /// The ideas a level uses (spec "Ideas"; see the file header): `twistDial`, `amplitudeDial`, `petalDial`,
    /// `shard`, `twoModes`, `fixedLens`, `twinTwists`, `threeModes` and `fourModes` by their rules; never `practice`.
    ///
    /// Range: any checked level. Deterministic. Cost: O(lenses).
    public static func ideas(_ level: PolarWaveglassLevel) -> Set<PolarIdea> {
        var result: Set<PolarIdea> = []
        var twistDials: Int = 0
        for lens in level.lenses {
            if lens.twistAdjustable {
                result.insert(.twistDial)
                twistDials += 1
            }
            if lens.amplitudeAdjustable { result.insert(.amplitudeDial) }
            if lens.petalsAdjustable { result.insert(.petalDial) }
            if !lens.isAdjustable { result.insert(.fixedLens) }
        }
        if !level.shards.isEmpty { result.insert(.shard) }
        if level.lenses.count >= 2 { result.insert(.twoModes) }
        if twistDials >= 2 { result.insert(.twinTwists) }
        if level.lenses.count >= 3 { result.insert(.threeModes) }
        if level.lenses.count >= 4 { result.insert(.fourModes) }
        return result
    }

    /// The band (0 … 4) whose authored levels introduce `idea` (spec "Ideas"): band 0 `twistDial`, `amplitudeDial`;
    /// band 1 `petalDial`, `shard`; band 2 `twoModes`, `fixedLens`; band 3 `twinTwists`, `threeModes`; band 4
    /// `fourModes`, `practice`. Deterministic. Cost: O(1).
    static func introduction(of idea: PolarIdea) -> Int {
        switch idea {
        case .twistDial, .amplitudeDial: 0
        case .petalDial, .shard: 1
        case .twoModes, .fixedLens: 2
        case .twinTwists, .threeModes: 3
        case .fourModes, .practice: 4
        }
    }

    /// Whether every idea of `ideas` is introduced in band `band` or earlier.
    static func isTaught(_ ideas: Set<PolarIdea>, band: Int) -> Bool {
        for idea in ideas where introduction(of: idea) > band { return false }
        return true
    }

    // MARK: Compilation

    /// One accepted level before ordering: its recipe (with any repairs) and witness.
    struct Accepted: Sendable {
        let recipe: PolarRecipe
        let witness: PolarWitness
    }

    /// Compiles `manifest` into its curriculum: the concatenation of ``compileBand(_:band:)`` for every band, the
    /// summed rejection counts, and a final check that no geometry key repeats across bands (the shared
    /// `CurriculumBandAssembly.joinBands`, R03-G10-03).
    ///
    /// Deterministic: a pure function of the manifest (no clock, no system random source, no file input). Cost: the
    /// sum of the band compilations plus one key per level.
    /// - Throws: the first band's error (see ``compileBand(_:band:)``); a geometry key that repeats across bands gives
    ///   ``PolarCurriculumError/exhausted(band:level:rejections:)`` for the later level with `["duplicate": 1]`.
    public static func compile(_ manifest: PolarCurriculumManifest) throws(PolarCurriculumError) -> PolarCurriculum {
        let joined: (entries: [PolarCurriculumEntry], rejections: [String: Int]) = try CurriculumBandAssembly.joinBands(
            bandCount: manifest.shapes.count, as: PolarCurriculumError.self,
            band: { (band: Int) throws(PolarCurriculumError) -> (entries: [PolarCurriculumEntry],
                                                                 rejections: [String: Int]) in
                try Self.compileDetailed(manifest, band: band)
            },
            key: { (entry: PolarCurriculumEntry) -> String in Self.geometryKey(entry.level) },
            position: { (entry: PolarCurriculumEntry) -> (band: Int, level: Int) in
                (band: entry.band, level: entry.index)
            })
        return PolarCurriculum(id: manifest.id, seed: manifest.seed, entries: joined.entries,
                               rejections: joined.rejections)
    }

    /// Compiles band `band` of `manifest`: its 2 authored recipes, then its generated levels sorted by (moves,
    /// fingerprint), with global indices, ids, final budgets, world, tier and variety exactly as in ``compile(_:)``.
    ///
    /// Deterministic; depends only on the manifest and `band` (seeds from global level indices). Cost: at most
    /// (perBand − 2) · attempts candidates, each one generation (at most 64 crystal and 64 start draws), up to
    /// ``maxRepairs`` + 2 level builds and solves and one acceptance, plus the authored checks, the final builds and
    /// one variety plan of the manifest.
    /// - Throws: ``PolarCurriculumError/shape(band:reason:)`` ("band") for a band outside the manifest, or the shared
    ///   filler's shape refusal; ``PolarCurriculumError/manifest(_:)`` ("authored") when the band has fewer than 2
    ///   authored recipes; ``PolarCurriculumError/recipe(index:reason:)`` for an authored recipe the level refuses (its
    ///   refused field's reason code), that fails acceptance (the rejection key), that uses an idea introduced after
    ///   its band ("untaught") or that repeats a key or fingerprint of the band ("duplicate");
    ///   ``PolarCurriculumError/exhausted(band:level:rejections:)`` for a generated level without an accepted attempt,
    ///   with that level's rejection counts.
    public static func compileBand(_ manifest: PolarCurriculumManifest,
                                   band: Int) throws(PolarCurriculumError) -> [PolarCurriculumEntry] {
        try compileDetailed(manifest, band: band).entries
    }

    /// One band's entries and the rejection counts of its generated levels.
    static func compileDetailed(
        _ manifest: PolarCurriculumManifest, band: Int
    ) throws(PolarCurriculumError) -> (entries: [PolarCurriculumEntry], rejections: [String: Int]) {
        // The shared assembly refuses the same band index first; the shape is read only after this check.
        guard band >= 0 && band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        let shape: PolarBandShape = manifest.shapes[band]
        let assembled: CurriculumBandAssembled<Accepted> = try CurriculumBandAssembly.assemble(
            band: band, shapeCount: manifest.shapes.count, perBand: PolarCurriculumManifest.perBand,
            authored: PolarCurriculumManifest.authoredPerBand, authoredCount: manifest.authored.count,
            attempts: shape.attempts, seed: manifest.seed, as: PolarCurriculumError.self,
            check: { (index: Int, seen: inout Set<String>) throws(PolarCurriculumError) -> Accepted in
                try Self.checkAuthored(manifest.authored[index], index: index, band: band, seen: &seen)
            },
            candidate: { (random: inout SeededRandom, known: Set<String>) -> Result<CurriculumCandidate<Accepted>,
                                                                                   CurriculumRejection> in
                Self.candidate(shape, band: band, random: &random, seen: known)
            })
        let entries: [PolarCurriculumEntry] = try finalEntries(manifest, band: band, ordered: assembled.values)
        return (entries: entries, rejections: assembled.rejections)
    }

    /// Checks one authored recipe at budget 60 with moves 1 … 60 and its own slack (never repaired), then its ideas
    /// against `band`, and records its key and fingerprint.
    static func checkAuthored(_ recipe: PolarRecipe, index: Int, band: Int,
                              seen: inout Set<String>) throws(PolarCurriculumError) -> Accepted {
        let level: PolarWaveglassLevel
        do throws(PolarWaveglassError) {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            throw .recipe(index: index, reason: error.reasonCode)
        }
        let witness: PolarWitness
        switch accept(level, target: recipe.target, moves: 1...solveBudget, slack: recipe.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): throw .recipe(index: index, reason: rejection.reason)
        }
        guard isTaught(ideas(level), band: band) else {
            throw .recipe(index: index, reason: "untaught")
        }
        let key: String = geometryKey(level)
        let fingerprint: String = level.fingerprint
        guard !seen.contains(key), !seen.contains(fingerprint) else {
            throw .recipe(index: index, reason: "duplicate")
        }
        seen.insert(key)
        seen.insert(fingerprint)
        return Accepted(recipe: recipe, witness: witness)
    }

    /// One generation attempt for band `band`: generate, build, repair (within the shape's most shards), rebuild,
    /// accept, the idea check and the duplicate check; the candidate (order = moves, fingerprint and key of the
    /// "pw-key" level at budget 60) or the rejection key.
    static func candidate(_ shape: PolarBandShape, band: Int, random: inout SeededRandom,
                          seen: Set<String>) -> Result<CurriculumCandidate<Accepted>, CurriculumRejection> {
        guard let recipe = generate(shape, random: &random) else {
            return .failure(CurriculumRejection(reason: "noCandidate"))
        }
        do {
            _ = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            return .failure(CurriculumRejection(reason: "invalidLevel"))
        }
        let fixed: PolarRecipe
        switch repaired(recipe, maxShards: shape.shards.upperBound) {
        case .success(let found): fixed = found
        case .failure(let rejection): return .failure(rejection)
        }
        let level: PolarWaveglassLevel
        do {
            level = try Self.level(from: fixed, id: keyID, budget: solveBudget)
        } catch {
            return .failure(CurriculumRejection(reason: "invalidLevel"))
        }
        let witness: PolarWitness
        switch accept(level, target: fixed.target, moves: shape.moves, slack: fixed.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): return .failure(rejection)
        }
        guard isTaught(ideas(level), band: band) else {
            return .failure(CurriculumRejection(reason: "untaught"))
        }
        let key: String = geometryKey(level)
        let fingerprint: String = level.fingerprint
        guard !seen.contains(key), !seen.contains(fingerprint) else {
            return .failure(CurriculumRejection(reason: "duplicate"))
        }
        return .success(CurriculumCandidate(value: Accepted(recipe: fixed, witness: witness),
                                            order: witness.moveCount, fingerprint: fingerprint, key: key))
    }

    /// The entries of `band` in final order: global indices, ids pw-001 …, final budgets moves + slack, world, tier,
    /// witness fields and variety.
    private static func finalEntries(_ manifest: PolarCurriculumManifest, band: Int,
                                     ordered: [Accepted]) throws(PolarCurriculumError) -> [PolarCurriculumEntry] {
        let perBand: Int = PolarCurriculumManifest.perBand
        let varieties: [LevelVariety] = LevelVarietyPlanner.planCurriculum(varietySpec, seed: manifest.seed,
                                                                           bands: manifest.shapes.count,
                                                                           perBand: perBand)
        var entries: [PolarCurriculumEntry] = []
        for position in 0..<ordered.count {
            let index: Int = band * perBand + position
            let recipe: PolarRecipe = ordered[position].recipe
            let witness: PolarWitness = ordered[position].witness
            let level: PolarWaveglassLevel
            do throws(PolarWaveglassError) {
                level = try Self.level(from: recipe, id: CurriculumText.levelID(prefix: idPrefix, index: index),
                                       budget: witness.moveCount + recipe.slack)
            } catch {
                throw .recipe(index: index, reason: error.reasonCode)
            }
            guard index < varieties.count else { throw .manifest("variety") }
            // The stored work is the solver's visited count on the final level (contracts/curriculum.md); the search
            // does not read the budget, so it equals the accepted witness's work.
            let result: PolarSolverResult
            do throws(PolarSolverError) {
                result = try PolarWaveglassSolver.solve(level, start: nil, budget: workBudget)
            } catch {
                throw .recipe(index: index, reason: "unverified")
            }
            guard case .solved(let final) = result else { throw .recipe(index: index, reason: "unverified") }
            let work: Int = final.work
            let world: Int = index / 10 + 1
            entries.append(PolarCurriculumEntry(
                index: index, band: band, world: world, tier: world,
                authored: position < PolarCurriculumManifest.authoredPerBand, level: level, target: witness.target,
                moves: witness.moves, moveCount: witness.moveCount, changedVariables: witness.changedVariables,
                solutionCount: witness.solutionCount, work: work, contrast: witness.contrast,
                idea: recipe.idea, note: recipe.note, palette: varieties[index].paletteID,
                variety: varieties[index].values))
        }
        return entries
    }

    /// The variety specification of the curriculum (research D10): scope "r03-g09", palettes moonglass, tidepool,
    /// nacre, aurora and ember, shimmer 0.6 … 1.0, bloom 0.8 … 1.2, ripple 0.85 … 1.15.
    static var varietySpec: VarietySpec {
        do {
            return try VarietySpec(scope: "r03-g09", palettes: ["moonglass", "tidepool", "nacre", "aurora", "ember"],
                                   ranges: [VarietyRange(name: "shimmer", lower: 0.6, upper: 1.0),
                                            VarietyRange(name: "bloom", lower: 0.8, upper: 1.2),
                                            VarietyRange(name: "ripple", lower: 0.85, upper: 1.15)])
        } catch {
            preconditionFailure("the fixed variety specification is valid: \(error)")
        }
    }

    // MARK: Helpers

    /// Whether `shape` can give a checked level at all: lenses within 1 … 4; dials within 1 … 12 with dials.upper ≤
    /// 3 · lenses.upper; twist dials within 0 … lenses.upper; kinds non-empty and distinct; list sizes within 2 … 6;
    /// maxAmplitude within 1 … 4 (at least 2 when amplitude dials may be drawn); shards within 0 … 24; half widths
    /// within 0 … 16; moves within 1 … 32.
    static func fits(_ shape: PolarBandShape) -> Bool {
        guard CurriculumText.isWithin(shape.lenses, PolarWaveglassLevel.lensRange),
              CurriculumText.isWithin(shape.dials, 1...maxDials),
              shape.dials.upperBound <= 3 * shape.lenses.upperBound,
              shape.twistDials >= 0, shape.twistDials <= shape.lenses.upperBound,
              !shape.kinds.isEmpty, Set(shape.kinds).count == shape.kinds.count,
              CurriculumText.isWithin(shape.listSizes, 2...petalCounts.count),
              PolarWaveglassLevel.amplitudeRange.contains(shape.maxAmplitude),
              CurriculumText.isWithin(shape.shards, 0...PolarWaveglassLevel.maxShards),
              CurriculumText.isWithin(shape.halfWidth, 0...maxHalfWidth),
              CurriculumText.isWithin(shape.moves, 1...maxMoves) else { return false }
        return !shape.kinds.contains(.amplitude) || shape.maxAmplitude >= 2
    }

    /// The 24 radii of a disk of `base` and `lenses` at `target` (the rim of ``PolarWaveglassRim/radii(_:_:)``,
    /// computed before the level exists): base + Σ amplitude · C[(petals · j − twist) mod 24].
    static func rimRadii(base: Int, lenses: [PolarWaveglassLevel.Lens], target: PolarSetting) -> [Int] {
        let spokes: Int = PolarWaveglassLevel.spokes
        var result: [Int] = Array(repeating: base, count: spokes)
        for lens in 0..<lenses.count {
            for spoke in 0..<spokes {
                let index: Int = RingTurns.wrapped(target.petals[lens] * spoke - target.twists[lens], count: spokes)
                result[spoke] += target.amplitudes[lens] * PolarWaveglassRim.table[index]
            }
        }
        return result
    }

    /// The order of shards: sector, then lo, then hi.
    static func shardOrder(_ a: PolarWaveglassLevel.Shard, _ b: PolarWaveglassLevel.Shard) -> Bool {
        if a.sector != b.sector { return a.sector < b.sector }
        if a.lo != b.lo { return a.lo < b.lo }
        return a.hi < b.hi
    }

    /// `level` with another budget (nil when the budget is refused).
    private static func rebudgeted(_ level: PolarWaveglassLevel, budget: Int) -> PolarWaveglassLevel? {
        try? PolarWaveglassLevel(id: level.id, base: level.base, lenses: level.lenses, gates: level.gates,
                                 shards: level.shards, budget: budget, certifiedImpossible: level.certifiedImpossible)
    }

    /// `recipe` with `gates` and `shards` in place of its own.
    private static func replacing(_ recipe: PolarRecipe, gates: [PolarWaveglassLevel.Gate],
                                  shards: [PolarWaveglassLevel.Shard]) -> PolarRecipe {
        PolarRecipe(base: recipe.base, lenses: recipe.lenses, gates: gates, shards: shards, target: recipe.target,
                    slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }
}
