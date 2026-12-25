// SurfaceSonataCompiler — feature R03-G14-03 T-R03G1403-010, 017 and 021 (agent C) (spec clarifications 2 … 5 and the
// clarify session Q1 … Q4; research D2 … D5; contract
// specs/r03-g14-03-procedural-level-compiler-and-autho/contracts/curriculum.md). The compiler of the Surface Sonata
// curriculum: the exact level of a recipe, the constructive seeded generator of a band shape from a hidden target, the
// rest maps of a recipe through the shared `CyclicProfile.rests`, the exact screen for a second solving setting, the
// aimed uniqueness repair, the start draw, the acceptance checks through the shared `CurriculumAcceptance.accept`, the
// geometry key over the reflection and patch order, the ideas a level uses and the deterministic compilation of a
// manifest (one band of it, or one generated slot of a band) through the shared `CurriculumBandAssembly` and
// `CurriculumBandFiller.fillOne`. Modelled on Spectrum Garden's compiler (R03-G13-03); the repair loop, the
// competitor pick, the start draw, the acceptance verdict, the idea gate, the least fingerprint, the band driver, the
// rest map, the harmonic sum and the descent are the shared VisualCore steps, never a copy. The bead placement, the
// repair rule, the screen and the geometry key are game rules and stay here.
//
// Heights: a recipe has no level while its start equals its target (a level whose start solves is refused), so the
// compiler reads its heights as the membrane does: `CyclicProfile.harmonicSum` over ``SurfaceSonataMembrane/table``
// with the amplitudes, the frequencies and the offsets 2 · phase (the tests pin equality with
// `SurfaceSonataMembrane.heights` on built levels). Whether a setting solves the recipe's beads is read through the
// level initializer: the level built at a setting is refused with `startSolved` exactly when `physicalJudge` solves it.
//
// Generation (spec clarification 2 steps 1 … 5; research D2), every draw from the given `SeededRandom` through
// `int(_:)` in this fixed order: (1) P = `int(patches)`, m = the shape's turnable count; patches 0 ..< m turnable and
// m ..< P pinned (m below 1 or above P or P outside 1 … 4: "invalidLevel", never for a checked manifest); (2) the m
// turnable amplitudes as a Fisher–Yates prefix of [1, 2, 3, 4] (position i swapped with `int(i … 3)`; m above 4 or two
// equal turnable amplitudes: "twin", which a draw never gives), then each pinned amplitude `int(1 … 4)`; (3) per patch
// in order the target frequency `int(1 … 4)` then the target phase `int(0 … 11)`; (4) per bead (the shape's count) the
// samples x in 0 ..< 24, ascending, whose descent at the target settles (`CyclicProfile.rests` not nil), that are not
// yet a bead and whose rest no earlier bead uses; none: "crowded"; else the sample `eligible[int(0 … count − 1)]`; the
// beads are then sorted ascending; (5) per bead in ascending order a cradle length L = `int(cradleLengths)` and an
// offset o = `int(0 … L − 1)`; the cradle starts at (rest − o) mod 24, so the target rest lies inside it. The draft has
// start = target, the shape's slack, no idea and no note.
//
// Screen (research D3): the turnable settings in the solver's entry order (the first turnable patch's frequency
// outermost, the last turnable patch's phase innermost; frequency 1 … 4 and phase 0 … 11 ascending), the pinned
// patches at their target, judged on per-patch height tables table[k][12 · (f − 1) + p][x] (one `harmonicSum` term
// each) plus the pinned sum: a setting solves exactly when no bead's `CyclicProfile.descent` teeters, every rest lies
// in its bead's cradle ((rest − cradle start) mod 24 < length, the level's `inCradle`) and no two beads share a rest,
// the `physicalJudge` rule, with an exit at the first failing bead. The first solving setting other than the target,
// or nil.
//
// Repair (spec clarification 2 step 6; clarify Q2): `CurriculumRepair.repaired` with at most 8 rounds. The probe
// requires the target to solve ("targetFails"; a refusal other than `startSolved` is "invalidLevel"), then runs the
// screen: nil `settled`, a setting s `ambiguous(goal: the target's domain indices, solutions: [s's indices])`, domain
// indices [frequency − 1, phase] per turnable patch in solver entry order. The repair against the competitor c: (a)
// the first bead, in bead order, whose cradle is longer than 1 and whose rest under c differs from its target rest (or
// teeters) gets the length-1 cradle at its target rest; else (b) while the beads are fewer than the shape's most, the
// first sample x = (offset + k) mod 24, k = 0 … 23, that is not a bead, settles at the target on a rest no bead uses
// and rests elsewhere (or teeters) under c becomes a bead (beads kept ascending, cradles aligned) with the length-1
// cradle at its target rest; else nil ("ambiguous"). The offset is drawn `int(0 … 23)` once per candidate, after the
// draft and before the repair loop.
//
// Start (step 7): after the repair, n = `int(moves)`, then `CurriculumDraw.start` over the turnable patches' target
// domain indices (sizes [4, 12] per patch, half widths [the shape's frequency shift, 6], moves n … n, 64 tries); the
// distance is the line distance of every wrapped frequency index plus the `RingTurns.distance` of every phase; a draw
// solves when the level built at it is refused (`startSolved`, the level's own `physicalJudge`); nil: "noCandidate".
// The pinned patches keep their target.
//
// Acceptance (spec clarification 4): `physicalJudge` solves the target ("targetFails", before any solve);
// `SurfaceSonataSolver.solve` from the level's start within the 4,000,000 work budget (a thrown `SonataSolverError` is
// "invalidLevel"); then `CurriculumAcceptance.accept` with kind `solved` and the witness, or `trivial`, `unsolvable`
// or `undecided` without; summary certified, unique, target match, move count, contrast; largest budget 60; the replay
// `SurfaceSonataReplay.verify` on the level rebuilt with budget moves + slack ("unverified" when it is refused). The
// candidate step adds "turnsMismatch" (moves other than n), "untaught" (`CurriculumIdeas.isTaught`) and "duplicate"
// (the geometry key or the fingerprint of the "ss-key" level at budget 60 already seen). Rejection keys, in the order
// they can arise: twin, crowded, targetFails, ambiguous, noCandidate, invalidLevel, trivial, unsolvable, undecided,
// uncertified, outOfBand, overBudget, noContrast, unverified, turnsMismatch, untaught, duplicate.
//
// Geometry key (clarify Q3): `CanonicalJSON.leastFingerprint` over 2 texts (identity, reflection) of {"beads": the
// sorted [start, cradle start, cradle length], "patches": the sorted [pinned 0 or 1, amplitude, target frequency,
// target phase]}. The reflection x → −x maps phase p to (12 − p) mod 12, bead b to (24 − b) mod 24 and a cradle (s, L)
// to ((25 − s − L) mod 24, L). Sorting removes the patch order; id, budget, slack, start, idea and note are not keyed.
//
// Ideas (spec "Ideas"): `settle` always; `wrap` a witness phase turn from 11 by +1 or from 0 by −1 (replayed from the
// level's start); `stop` a witness frequency turn; `pinned` a pinned patch; `pair` 2 or more turnable patches;
// `chorus` 3 or more beads; `wide` a cradle of length 2 or more; `teeter` a contrast judgement with a teetering bead;
// `trio` 3 turnable patches; `clash` a contrast judgement with colliding beads. Introduced (band indices 0 … 4):
// `settle`, `wrap`; `stop`, `pinned`; `pair`, `chorus`; `wide`, `teeter`; `trio`, `clash`.
//
// Compilation (clarifications 3, 5; research D5): per band `CurriculumBandAssembly.assemble` with the 2 authored
// recipes first in written order (moves 1 … 27, their own slack, the repair loop with 0 rounds, so a second solving
// setting is "ambiguous", then the idea and duplicate checks; refused with `recipe(index:reason:)`; never against the
// band shape), then the 18 generated levels of the shared filler sorted by (moves, fingerprint of the "ss-key" level).
// The filler calls the candidate closure for positions in ascending order and attempts in ascending order, ending a
// position at its first accepted attempt, so the closure counts both and stamps every accepted candidate with its slot
// (filler position 2 … 19) and attempt (0-based); ``SurfaceSonataCompiler/compileSlot(_:band:slot:seen:)`` reaches
// the same slot through the shared `CurriculumBandFiller.fillOne`, whose attempt index is the same number. An authored
// entry's slot is its position 0 or 1, its attempt 0. Ids ss-001 … ss-100 (`CurriculumText.levelID`); final budget
// moves + slack; world index / 10 + 1 and tier equal to the world; palette and variety from
// `LevelVarietyPlanner.planCurriculum` over all levels of the manifest (scope "r03-g14"); `compile` joins the bands
// through `CurriculumBandAssembly.joinBands`, which refuses a geometry key repeated across bands. Integers only in the
// rules; no clock, no system random source, no file input.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// The Surface Sonata level compiler (see the file header for the rules). A namespace without state: every member
/// is pure and deterministic; the costs are given per member.
public enum SurfaceSonataCompiler {
    typealias Level = SurfaceSonataLevel
    typealias Membrane = SurfaceSonataMembrane

    /// The solver work budget per acceptance solve: 4,000,000 visited search nodes
    /// (`SurfaceSonataSolver.defaultBudget`). Range: one fixed value. Cost: O(1). Deterministic.
    public static let workBudget: Int = 4_000_000

    /// The most repair rounds (shrunk cradles or added beads) per generated candidate: 8.
    /// Range: one fixed value. Cost: O(1). Deterministic.
    public static let maxRepairs: Int = 8

    /// The start draws per candidate: 64.
    static let startTries: Int = 64
    /// The largest offset of a phase from its target in a start draw: 6.
    static let phaseHalfWidth: Int = 6
    /// The id of the solve and key levels: "ss-key".
    static let keyID: String = "ss-key"
    /// The id prefix of catalog levels.
    static let idPrefix: String = "ss"
    /// The budget levels are solved with before their final budget is known (60, also the largest budget).
    static let solveBudget: Int = 60
    /// The move range authored recipes are checked against: 1 … 27.
    static let authoredMoves: ClosedRange<Int> = 1...27
    /// The samples of the membrane ring: 24.
    static let sampleCount: Int = SurfaceSonataLevel.samples
    /// The phases of the phase ring: 12.
    static let phaseCount: Int = SurfaceSonataLevel.phaseCount
    /// The frequencies of the frequency line: 4 (1 … 4).
    static let frequencyCount: Int = SurfaceSonataLevel.frequencyRange.count
    /// The values of one turnable patch in the membrane's form 12 · (frequency − 1) + phase: 48.
    static let domainSize: Int = SurfaceSonataMembrane.domainSize

    // MARK: Level of a recipe

    /// The exact level of `recipe` with `id` and `budget`: its amplitudes, pins, beads and cradles as given and its
    /// start as the frequencies and phases. The target is not read (``accept(_:target:moves:slack:)`` checks it).
    ///
    /// Range: any recipe; the level's own ranges apply. Deterministic. Cost: one level validation and one judgement
    /// of the start, O(24 · (patches + beads) + beads²).
    /// - Throws: the first ``SurfaceSonataError`` of the level initializer.
    public static func level(from recipe: SonataRecipe, id: String,
                             budget: Int) throws(SurfaceSonataError) -> SurfaceSonataLevel {
        try build(recipe, setting: recipe.start, id: id, budget: budget)
    }

    /// The level of `recipe` whose start is `setting` (instead of the recipe's start), with `id` and `budget`.
    static func build(_ recipe: SonataRecipe, setting: SonataSetting, id: String,
                      budget: Int) throws(SurfaceSonataError) -> SurfaceSonataLevel {
        try SurfaceSonataLevel(id: id, amplitudes: recipe.amplitudes, frequencies: setting.frequencies,
                               phases: setting.phases, pinned: recipe.pinned, beads: recipe.beads,
                               cradleStarts: recipe.cradleStarts, cradleLengths: recipe.cradleLengths, budget: budget)
    }

    /// `recipe` with other beads and cradles and/or another start.
    static func copy(_ recipe: SonataRecipe, beads: [Int]? = nil, cradleStarts: [Int]? = nil,
                     cradleLengths: [Int]? = nil, start: SonataSetting? = nil) -> SonataRecipe {
        SonataRecipe(amplitudes: recipe.amplitudes, pinned: recipe.pinned, target: recipe.target,
                     beads: beads ?? recipe.beads, cradleStarts: cradleStarts ?? recipe.cradleStarts,
                     cradleLengths: cradleLengths ?? recipe.cradleLengths, start: start ?? recipe.start,
                     slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }

    /// The recipe of a catalog entry: the level's amplitudes, pins, beads, cradles and start, the entry's target, the
    /// slack budget − moves, its idea and note. Its geometry key and "ss-key" level are those the compilation saw.
    static func recipe(of entry: SonataCurriculumEntry) -> SonataRecipe {
        let level: SurfaceSonataLevel = entry.level
        return SonataRecipe(amplitudes: level.amplitudes, pinned: level.pinned, target: entry.target,
                            beads: level.beads, cradleStarts: level.cradleStarts, cradleLengths: level.cradleLengths,
                            start: level.startSetting, slack: level.budget - entry.moveCount, idea: entry.idea,
                            note: entry.note)
    }

    // MARK: Settings and domain indices

    /// The patches of `recipe` that are not pinned, ascending (the solver's variables).
    static func turnable(_ recipe: SonataRecipe) -> [Int] {
        var result: [Int] = []
        for patch in 0..<recipe.amplitudes.count where !recipe.pinned.contains(patch) { result.append(patch) }
        return result
    }

    /// Whether `setting` holds one frequency and one phase per patch of `recipe`.
    static func fits(_ recipe: SonataRecipe, _ setting: SonataSetting) -> Bool {
        setting.frequencies.count == recipe.amplitudes.count && setting.phases.count == recipe.amplitudes.count
    }

    /// The domain indices of `setting` in solver entry order: [frequency − 1, phase] per turnable patch of `recipe`;
    /// nil when the setting does not fit the recipe.
    static func indices(_ recipe: SonataRecipe, _ setting: SonataSetting) -> [Int]? {
        guard fits(recipe, setting) else { return nil }
        var result: [Int] = []
        for patch in turnable(recipe) {
            result.append(setting.frequencies[patch] - SurfaceSonataLevel.frequencyRange.lowerBound)
            result.append(setting.phases[patch])
        }
        return result
    }

    /// The target's domain indices (the goal of the repair and the start draw); nil on a count mismatch.
    static func goal(_ recipe: SonataRecipe) -> [Int]? {
        indices(recipe, recipe.target)
    }

    /// `recipe`'s target with the turnable patches at domain indices `values` (solver entry order); nil on a count
    /// mismatch or an index outside 0 ..< 4 (frequency) or 0 ..< 12 (phase).
    static func setting(_ recipe: SonataRecipe, indices values: [Int]) -> SonataSetting? {
        let patches: [Int] = turnable(recipe)
        guard values.count == 2 * patches.count, fits(recipe, recipe.target) else { return nil }
        var result: SonataSetting = recipe.target
        for position in 0..<patches.count {
            let frequency: Int = values[2 * position]
            let phase: Int = values[2 * position + 1]
            guard frequency >= 0, frequency < frequencyCount, phase >= 0, phase < phaseCount else { return nil }
            result.frequencies[patches[position]] = frequency + SurfaceSonataLevel.frequencyRange.lowerBound
            result.phases[patches[position]] = phase
        }
        return result
    }

    // MARK: Heights and rests

    /// The 24 heights of `recipe`'s membrane at `setting`: `CyclicProfile.harmonicSum` over
    /// ``SurfaceSonataMembrane/table`` with the amplitudes, frequencies and offsets 2 · phase (equal to
    /// `SurfaceSonataMembrane.heights` of any level of the recipe); [] when the setting does not fit the recipe or the
    /// sum overflows.
    static func heights(_ recipe: SonataRecipe, _ setting: SonataSetting) -> [Int] {
        guard fits(recipe, setting) else { return [] }
        var offsets: [Int] = []
        for phase in setting.phases {
            let doubled: (partialValue: Int, overflow: Bool) = phase.multipliedReportingOverflow(by: 2)
            guard !doubled.overflow else { return [] }
            offsets.append(doubled.partialValue)
        }
        return CyclicProfile.harmonicSum(table: Membrane.table, amplitudes: recipe.amplitudes,
                                         frequencies: setting.frequencies, offsets: offsets) ?? []
    }

    /// The rest map of `recipe`'s membrane at `setting` (clarify Q1): for every sample 0 … 23 where a bead started
    /// there comes to rest, nil where it teeters (`CyclicProfile.rests` of the heights).
    ///
    /// Range: any recipe and setting; [] when the setting does not hold one frequency and one phase per patch (or an
    /// unchecked value overflows). Deterministic. Cost: O(24 · patches + 24²).
    public static func rests(_ recipe: SonataRecipe, _ setting: SonataSetting) -> [Int?] {
        CyclicProfile.rests(heights(recipe, setting))
    }

    // MARK: Generation

    /// A random draft within `shape` (spec clarification 2 steps 1 … 5; see the file header), drawing only from
    /// `random` in the fixed order of the contract: the recipe with start = target, slack the shape's, no idea and no
    /// note, or the first rejection ("twin", "crowded"; "invalidLevel" for a shape outside the level ranges).
    ///
    /// The turnable amplitudes are distinct, the pinned patches are m ..< P, every bead settles at the target on a
    /// rest no other bead uses, inside its cradle, and the beads are ascending. Range: any shape. Deterministic: the
    /// same shape and generator state give the same result and leave the same state. Cost: O(24² · beads) for the
    /// rest map and the bead draw.
    public static func generate(_ shape: SonataBandShape,
                                random: inout SeededRandom) -> Result<SonataRecipe, CurriculumRejection> {
        // (1) Shape.
        let patchCount: Int = random.int(shape.patches)
        let turnableCount: Int = shape.turnable
        guard turnableCount >= 1, turnableCount <= patchCount, patchCount <= SurfaceSonataLevel.maxPatches else {
            return .failure(reject("invalidLevel"))
        }
        let amplitudeRange: ClosedRange<Int> = SurfaceSonataLevel.amplitudeRange
        guard turnableCount <= amplitudeRange.count else { return .failure(reject("twin")) }
        // (2) Amplitudes: a Fisher–Yates prefix of [1, 2, 3, 4], then the pinned ones.
        var pool: [Int] = Array(amplitudeRange)
        for index in 0..<turnableCount { pool.swapAt(index, random.int(index...(pool.count - 1))) }
        var amplitudes: [Int] = Array(pool[0..<turnableCount])
        guard Set(amplitudes).count == amplitudes.count else { return .failure(reject("twin")) }
        for _ in turnableCount..<patchCount { amplitudes.append(random.int(amplitudeRange)) }
        let pinned: [Int] = Array(turnableCount..<patchCount)
        // (3) Target.
        var frequencies: [Int] = []
        var phases: [Int] = []
        for _ in 0..<patchCount {
            frequencies.append(random.int(SurfaceSonataLevel.frequencyRange))
            phases.append(random.int(SurfaceSonataLevel.phaseRange))
        }
        let target: SonataSetting = SonataSetting(frequencies: frequencies, phases: phases)
        let bare: SonataRecipe = SonataRecipe(amplitudes: amplitudes, pinned: pinned, target: target, beads: [],
                                              cradleStarts: [], cradleLengths: [], start: target, slack: shape.slack,
                                              idea: nil, note: nil)
        let map: [Int?] = rests(bare, target)
        guard map.count == sampleCount else { return .failure(reject("invalidLevel")) }
        // (4) Beads: the settled samples whose rest is still free.
        var beads: [Int] = []
        var used: Set<Int> = []
        for _ in 0..<max(0, shape.beads) {
            var eligible: [Int] = []
            for sample in 0..<sampleCount where !beads.contains(sample) {
                guard let rest = map[sample], !used.contains(rest) else { continue }
                eligible.append(sample)
            }
            guard !eligible.isEmpty else { return .failure(reject("crowded")) }
            let chosen: Int = eligible[random.int(0...(eligible.count - 1))]
            beads.append(chosen)
            if let rest = map[chosen] { used.insert(rest) }
        }
        beads.sort()
        // (5) Cradles around the target rests.
        var cradleStarts: [Int] = []
        var cradleLengths: [Int] = []
        for bead in beads {
            guard let rest = map[bead] else { return .failure(reject("crowded")) }
            let length: Int = random.int(shape.cradleLengths)
            guard length >= 1 else { return .failure(reject("invalidLevel")) }
            let offset: Int = random.int(0...(length - 1))
            cradleStarts.append(RingTurns.wrapped(rest - offset, count: sampleCount))
            cradleLengths.append(length)
        }
        return .success(copy(bare, beads: beads, cradleStarts: cradleStarts, cradleLengths: cradleLengths))
    }

    // MARK: Screen

    /// The first setting other than the target, in the solver's entry order, that solves `recipe`'s beads (research
    /// D3; see the file header), or nil when the target is the only one (or the recipe is malformed: a target that
    /// does not fit, mismatched bead lists, a bead outside 0 … 23, or no or more than 3 turnable patches).
    ///
    /// Judged exactly as `physicalJudge`: no bead teeters, every rest lies in its cradle and no two beads share a
    /// rest; the target itself is not judged. Range: any recipe (an amplitude, target frequency or target phase
    /// outside its level range gives nil). Deterministic (no random source). Cost: 48 · m
    /// height tables of 24 values, then at most 48^m settings (at most 110,592); prefix sums of the pinned and outer
    /// turnable patches are recomputed only from the lowest changed position, so a setting costs 24 additions (24 · k
    /// when k positions changed) and at most one descent per bead (exit at the first failing bead).
    public static func screen(_ recipe: SonataRecipe) -> SonataSetting? {
        let patchCount: Int = recipe.amplitudes.count
        guard fits(recipe, recipe.target), recipe.cradleStarts.count == recipe.beads.count,
              recipe.cradleLengths.count == recipe.beads.count else { return nil }
        for bead in recipe.beads where bead < 0 || bead >= sampleCount { return nil }
        for patch in 0..<patchCount {
            guard SurfaceSonataLevel.amplitudeRange.contains(recipe.amplitudes[patch]),
                  SurfaceSonataLevel.frequencyRange.contains(recipe.target.frequencies[patch]),
                  SurfaceSonataLevel.phaseRange.contains(recipe.target.phases[patch]) else { return nil }
        }
        let free: [Int] = turnable(recipe)
        guard !free.isEmpty, free.count <= SurfaceSonataLevel.maxTurnable else { return nil }
        // The pinned sum at the target.
        var amplitudes: [Int] = []
        var frequencies: [Int] = []
        var offsets: [Int] = []
        for patch in 0..<patchCount where recipe.pinned.contains(patch) {
            amplitudes.append(recipe.amplitudes[patch])
            frequencies.append(recipe.target.frequencies[patch])
            offsets.append(2 * recipe.target.phases[patch])
        }
        guard let base = CyclicProfile.harmonicSum(table: Membrane.table, amplitudes: amplitudes,
                                                   frequencies: frequencies, offsets: offsets) else { return nil }
        // One table per turnable patch: tables[i][value] are the 24 heights of that patch alone at value
        // 12 · (frequency − 1) + phase.
        var tables: [[[Int]]] = []
        for patch in free {
            var rows: [[Int]] = []
            for value in 0..<domainSize {
                let frequency: Int = value / phaseCount + SurfaceSonataLevel.frequencyRange.lowerBound
                guard let row = CyclicProfile.harmonicSum(table: Membrane.table,
                                                          amplitudes: [recipe.amplitudes[patch]],
                                                          frequencies: [frequency],
                                                          offsets: [2 * (value % phaseCount)]) else { return nil }
                rows.append(row)
            }
            tables.append(rows)
        }
        var center: [Int] = []
        for patch in free {
            center.append(phaseCount * (recipe.target.frequencies[patch] - 1) + recipe.target.phases[patch])
        }
        var total: Int = 1
        for _ in free { total *= domainSize }
        // partials[k] = the pinned sum plus the first k turnable patches at their current values, so a step of the
        // odometer recomputes only the partial sums from the lowest changed position on (24 additions per setting
        // for the innermost patch instead of 24 per turnable patch).
        var values: [Int] = Array(repeating: 0, count: free.count)
        var partials: [[Int]] = Array(repeating: base, count: free.count + 1)
        var changed: Int = 0
        for _ in 0..<total {
            for position in changed..<free.count {
                let row: [Int] = tables[position][values[position]]
                for sample in 0..<sampleCount {
                    partials[position + 1][sample] = partials[position][sample] + row[sample]
                }
            }
            if values != center && settles(partials[free.count], recipe) {
                var found: SonataSetting = recipe.target
                for position in 0..<free.count {
                    found.frequencies[free[position]] = values[position] / phaseCount + 1
                    found.phases[free[position]] = values[position] % phaseCount
                }
                return found
            }
            var position: Int = free.count - 1
            while position >= 0 {
                values[position] += 1
                if values[position] < domainSize { break }
                values[position] = 0
                position -= 1
            }
            changed = max(position, 0)
        }
        return nil
    }

    /// Whether every bead of `recipe` settles on `heights` (no teeter), inside its cradle, on a rest no earlier bead
    /// took: the `physicalJudge` rule, stopping at the first failing bead.
    static func settles(_ heights: [Int], _ recipe: SonataRecipe) -> Bool {
        var taken: [Int] = []
        for bead in 0..<recipe.beads.count {
            guard let roll = CyclicProfile.descent(heights, from: recipe.beads[bead]), !roll.teeters else {
                return false
            }
            let offset: Int = RingTurns.wrapped(roll.rest - recipe.cradleStarts[bead], count: sampleCount)
            guard offset < recipe.cradleLengths[bead], !taken.contains(roll.rest) else { return false }
            taken.append(roll.rest)
        }
        return true
    }

    // MARK: Repair

    /// `recipe` changed so that `competitor` no longer solves it while the target still does (spec clarification 2
    /// step 6; see the file header): the first wide cradle (in bead order) whose bead rests elsewhere or teeters under
    /// `competitor` shrinks to the length-1 cradle at its target rest; otherwise, while the beads are fewer than
    /// `mostBeads`, the first separating sample scanned from `offset` becomes a bead with the length-1 cradle at its
    /// target rest (beads kept ascending). Nil when neither applies or a setting does not fit the recipe. Start,
    /// target, slack, idea and note are kept.
    ///
    /// Range: any recipe and setting; `mostBeads` any `Int` (at most 4 for a checked shape); `offset` any `Int`
    /// (wrapped onto 0 … 23). Deterministic (no random source). Cost: two rest maps, O(24 · patches + 24²), plus
    /// O(24 · beads).
    public static func repair(_ recipe: SonataRecipe, competitor: SonataSetting,
                              mostBeads: Int, offset: Int) -> SonataRecipe? {
        let wanted: [Int?] = rests(recipe, recipe.target)
        let rival: [Int?] = rests(recipe, competitor)
        guard wanted.count == sampleCount, rival.count == sampleCount,
              recipe.cradleStarts.count == recipe.beads.count, recipe.cradleLengths.count == recipe.beads.count else {
            return nil
        }
        for bead in recipe.beads where bead < 0 || bead >= sampleCount { return nil }
        // (a) Shrink the first wide cradle the competitor leaves.
        for index in 0..<recipe.beads.count where recipe.cradleLengths[index] > 1 {
            guard let rest = wanted[recipe.beads[index]] else { continue }
            if rival[recipe.beads[index]] != rest {
                var starts: [Int] = recipe.cradleStarts
                var lengths: [Int] = recipe.cradleLengths
                starts[index] = rest
                lengths[index] = 1
                return copy(recipe, cradleStarts: starts, cradleLengths: lengths)
            }
        }
        // (b) Add a separating bead while the band allows another.
        guard recipe.beads.count < mostBeads else { return nil }
        var used: Set<Int> = []
        for bead in recipe.beads {
            if let rest = wanted[bead] { used.insert(rest) }
        }
        for step in 0..<sampleCount {
            let sample: Int = RingTurns.wrapped(offset % sampleCount + step, count: sampleCount)
            guard !recipe.beads.contains(sample), let rest = wanted[sample], !used.contains(rest),
                  rival[sample] != rest else { continue }
            var position: Int = recipe.beads.count
            for index in 0..<recipe.beads.count where recipe.beads[index] > sample {
                position = index
                break
            }
            var beads: [Int] = recipe.beads
            var starts: [Int] = recipe.cradleStarts
            var lengths: [Int] = recipe.cradleLengths
            beads.insert(sample, at: position)
            starts.insert(rest, at: position)
            lengths.insert(1, at: position)
            return copy(recipe, beads: beads, cradleStarts: starts, cradleLengths: lengths)
        }
        return nil
    }

    /// A recipe after the repair loop and the number of rounds it took.
    struct Repaired: Sendable {
        /// The settled recipe.
        let recipe: SonataRecipe
        /// The repair rounds made, 0 … the loop's limit.
        let rounds: Int
    }

    /// `recipe` after the repair rounds (see the file header) through the shared `CurriculumRepair.repaired` with
    /// `maxRounds` rounds (default ``maxRepairs``), the probe ``probe(_:)`` and
    /// ``repair(_:competitor:mostBeads:offset:)`` with `mostBeads` and `offset`; and the rounds made.
    ///
    /// Deterministic. Cost: at most `maxRounds` + 1 probes (each one level validation and one screen) and `maxRounds`
    /// repairs.
    static func repaired(_ recipe: SonataRecipe, mostBeads: Int, offset: Int,
                         maxRounds: Int = maxRepairs) -> Result<Repaired, CurriculumRejection> {
        var rounds: Int = 0
        let settled: Result<SonataRecipe, CurriculumRejection> = CurriculumRepair.repaired(
            recipe, maxRounds: maxRounds,
            probe: { (current: SonataRecipe) -> Result<CurriculumProbe, CurriculumRejection> in
                Self.probe(current)
            },
            repair: { (current: SonataRecipe, competitor: [Int]) -> SonataRecipe? in
                guard let rival = Self.setting(current, indices: competitor),
                      let fixed = Self.repair(current, competitor: rival, mostBeads: mostBeads, offset: offset) else {
                    return nil
                }
                rounds += 1
                return fixed
            })
        switch settled {
        case .success(let found): return .success(Repaired(recipe: found, rounds: rounds))
        case .failure(let rejection): return .failure(rejection)
        }
    }

    /// One repair round's probe (clarify Q2, research D3): "invalidLevel" for a target that does not fit; the level
    /// built at the target must be refused with `startSolved` (built: "targetFails"; another refusal:
    /// "invalidLevel"); then ``screen(_:)``: nil `settled`, a setting `ambiguous(goal:solutions:)` with it as the only
    /// solution, both as domain indices.
    static func probe(_ recipe: SonataRecipe) -> Result<CurriculumProbe, CurriculumRejection> {
        guard let center = goal(recipe) else { return .failure(reject("invalidLevel")) }
        if let rejection = targetRejection(recipe) { return .failure(rejection) }
        guard let rival = screen(recipe) else { return .success(.settled) }
        guard let values = indices(recipe, rival) else { return .failure(reject("invalidLevel")) }
        return .success(.ambiguous(goal: center, solutions: [values]))
    }

    /// Nil when `physicalJudge` solves the target of `recipe` (the "ss-key" level built at the target is refused with
    /// `startSolved`); "targetFails" when that level is built (its start, the target, does not solve); "invalidLevel"
    /// for any other refusal.
    static func targetRejection(_ recipe: SonataRecipe) -> CurriculumRejection? {
        do throws(SurfaceSonataError) {
            _ = try build(recipe, setting: recipe.target, id: keyID, budget: solveBudget)
            return reject("targetFails")
        } catch {
            return error.code == .startSolved ? nil : reject("invalidLevel")
        }
    }

    // MARK: Start

    /// `recipe` with its start drawn around the target (step 7; see the file header): `CurriculumDraw.start` over the
    /// turnable patches' target domain indices with sizes [4, 12], half widths [`frequencyShift`, 6], `moves` and 64
    /// tries, the frequency line distance plus the phase ring distance, and "solves" read through the level
    /// initializer (`startSolved`, or any refusal, skips the draw); pinned patches keep their target. Nil when no try
    /// gives a start or the target does not fit.
    ///
    /// Deterministic: 64 · 2m `int` draws at most. Cost: at most 64 level validations.
    static func started(_ recipe: SonataRecipe, moves: ClosedRange<Int>, frequencyShift: Int,
                        random: inout SeededRandom) -> SonataRecipe? {
        guard let center = goal(recipe) else { return nil }
        var sizes: [Int] = []
        var widths: [Int] = []
        for _ in 0..<(center.count / 2) {
            sizes.append(frequencyCount)
            widths.append(frequencyShift)
            sizes.append(phaseCount)
            widths.append(phaseHalfWidth)
        }
        let drawn: [Int]? = CurriculumDraw.start(
            target: center, sizes: sizes, halfWidths: widths, moves: moves, tries: startTries, random: &random,
            distance: { (draw: [Int]) -> Int? in
                guard draw.count == center.count else { return nil }
                var total: Int = 0
                var index: Int = 0
                while index + 1 < draw.count {
                    total += abs(draw[index] - center[index])
                    total += RingTurns.distance(from: draw[index + 1], to: center[index + 1], count: phaseCount)
                    index += 2
                }
                return total
            },
            solves: { (draw: [Int]) -> Bool in
                guard let setting = Self.setting(recipe, indices: draw) else { return true }
                do throws(SurfaceSonataError) {
                    _ = try Self.build(recipe, setting: setting, id: keyID, budget: solveBudget)
                    return false
                } catch {
                    return true
                }
            })
        guard let values = drawn, let start = setting(recipe, indices: values) else { return nil }
        return copy(recipe, start: start)
    }

    // MARK: Acceptance

    /// The acceptance checks of a candidate level in order (see the file header): the accepted witness, or the
    /// rejection with its key ("targetFails", "invalidLevel", "trivial", "unsolvable", "undecided", "uncertified",
    /// "ambiguous", "outOfBand", "overBudget", "noContrast" or "unverified"). The move-count, idea and duplicate checks
    /// need the draw, the band and the compilation's history and are made by the candidate step.
    ///
    /// Range: any checked level; `target` any setting (one `physicalJudge` does not solve is "targetFails", before
    /// any solve); `moves` any range; `slack` any integer (a replay budget outside 1 … 60 does not replay:
    /// "unverified"). Deterministic. Cost: one judgement, one solve from the level's start within ``workBudget``
    /// (at most 122,357 nodes, with its contrast judgements), at most one level validation and one replay.
    public static func accept(_ level: SurfaceSonataLevel, target: SonataSetting, moves: ClosedRange<Int>,
                              slack: Int) -> Result<SonataWitness, CurriculumRejection> {
        accept(level, target: target, moves: moves, slack: slack, budget: workBudget)
    }

    /// ``accept(_:target:moves:slack:)`` with the solver work budget `budget` (a budget the solver refuses gives
    /// "invalidLevel").
    static func accept(_ level: SurfaceSonataLevel, target: SonataSetting, moves: ClosedRange<Int>, slack: Int,
                       budget: Int) -> Result<SonataWitness, CurriculumRejection> {
        guard Membrane.physicalJudge(level, target) == .solved else { return .failure(reject("targetFails")) }
        let result: SonataSolverResult
        do {
            result = try SurfaceSonataSolver.solve(level, start: nil, budget: budget)
        } catch {
            return .failure(reject("invalidLevel"))
        }
        let witness: SonataWitness?
        let kind: CurriculumSolveKind
        switch result {
        case .solved(let found):
            witness = found
            kind = .solved
        case .trivial:
            witness = nil
            kind = .trivial
        case .unsolvable:
            witness = nil
            kind = .unsolvable
        case .undecided:
            witness = nil
            kind = .undecided
        }
        return CurriculumAcceptance.accept(
            witness, kind: kind,
            summary: { (found: SonataWitness) -> CurriculumSolveSummary in
                CurriculumSolveSummary(kind: .solved, certified: found.certificate != nil, unique: found.isUnique,
                                       targetMatches: found.target == target, moveCount: found.moveCount,
                                       hasContrast: found.contrast != nil)
            },
            moves: moves, slack: slack, largestBudget: solveBudget,
            replays: { (found: SonataWitness) -> Bool in
                guard let finalLevel = rebudgeted(level, budget: found.moveCount + slack) else { return false }
                return SurfaceSonataReplay.verify(finalLevel, witness: found)
            })
    }

    // MARK: Geometry key

    /// The geometry key of `recipe` (clarify Q3; see the file header): the smaller (as strings) of the
    /// `CanonicalJSON` fingerprints of its identity and reflected key texts {beads, patches}. Recipes that differ only
    /// in patch order, start, slack, idea or note share it, and so does a reflected recipe; a moved bead, a changed
    /// cradle, amplitude, pin or target changes it.
    ///
    /// Range: any recipe (lists of unequal length are keyed as far as they go). Deterministic (64 lowercase hex
    /// characters). Cost: 2 texts, each O(patches log patches + beads log beads), one encoding and one SHA-256 each.
    public static func geometryKey(_ recipe: SonataRecipe) -> String {
        let texts: [KeyText] = [keyText(recipe, reflected: false), keyText(recipe, reflected: true)]
        return CanonicalJSON.leastFingerprint(texts) ?? CanonicalJSON.fingerprint(texts[0])
    }

    /// One key text of `recipe`: its beads as [start, cradle start, cradle length] and its patches as [pinned 0 or 1,
    /// amplitude, target frequency, target phase], each list sorted; reflected x → −x when `reflected`.
    static func keyText(_ recipe: SonataRecipe, reflected: Bool) -> KeyText {
        var beads: [[Int]] = []
        let beadCount: Int = min(recipe.beads.count, recipe.cradleStarts.count, recipe.cradleLengths.count)
        for index in 0..<beadCount {
            let bead: Int = recipe.beads[index]
            let start: Int = recipe.cradleStarts[index]
            let length: Int = recipe.cradleLengths[index]
            if reflected {
                beads.append([RingTurns.wrapped(-bead, count: sampleCount),
                              RingTurns.wrapped(1 - start - length, count: sampleCount), length])
            } else {
                beads.append([bead, start, length])
            }
        }
        var patches: [[Int]] = []
        let patchCount: Int = min(recipe.amplitudes.count, recipe.target.frequencies.count,
                                  recipe.target.phases.count)
        for patch in 0..<patchCount {
            let phase: Int = recipe.target.phases[patch]
            patches.append([recipe.pinned.contains(patch) ? 1 : 0, recipe.amplitudes[patch],
                            recipe.target.frequencies[patch],
                            reflected ? RingTurns.wrapped(-phase, count: phaseCount) : phase])
        }
        return KeyText(beads: sorted(beads), patches: sorted(patches))
    }

    /// `rows` sorted lexicographically.
    static func sorted(_ rows: [[Int]]) -> [[Int]] {
        rows.sorted { (left: [Int], right: [Int]) -> Bool in left.lexicographicallyPrecedes(right) }
    }

    /// The key text of the geometry key: the beads with their cradles and the patches at the target, without id,
    /// budget, start, slack, idea or note.
    struct KeyText: Encodable, Equatable {
        let beads: [[Int]]
        let patches: [[Int]]
    }

    /// The seen-set strings of a catalog entry, as the compilation recorded them: its geometry key, then the
    /// fingerprint of its "ss-key" level at budget 60 (nil when that level is refused).
    static func seenKeys(of entry: SonataCurriculumEntry) -> [String] {
        let keyed: SonataRecipe = Self.recipe(of: entry)
        var result: [String] = [geometryKey(keyed)]
        if let keyLevel = try? Self.level(from: keyed, id: keyID, budget: solveBudget) {
            result.append(keyLevel.fingerprint)
        }
        return result
    }

    // MARK: Ideas

    /// The ideas a level uses (spec "Ideas"; see the file header): `settle` always, then `wrap` and `stop` from
    /// `witness`'s turns replayed from the level's start, `pinned`, `pair`, `chorus`, `wide` and `trio` from the
    /// level, and `teeter` and `clash` from the witness's contrast judgement.
    ///
    /// Range: any checked level and any witness (a turn the level refuses is skipped). Deterministic. Cost:
    /// O(moves · patches + beads).
    public static func ideas(_ level: SurfaceSonataLevel, witness: SonataWitness) -> Set<SonataIdea> {
        var result: Set<SonataIdea> = [.settle]
        var current: SonataSetting = level.startSetting
        for move in witness.moves {
            let patch: Int = move.control / 2
            if move.control % 2 == 0 {
                result.insert(.stop)
            } else if patch >= 0, patch < current.phases.count {
                let phase: Int = current.phases[patch]
                if (phase == phaseCount - 1 && move.direction == 1) || (phase == 0 && move.direction == -1) {
                    result.insert(.wrap)
                }
            }
            if let next = Membrane.turned(level, current, move) { current = next }
        }
        let turnableCount: Int = level.turnablePatches.count
        if !level.pinned.isEmpty { result.insert(.pinned) }
        if turnableCount >= 2 { result.insert(.pair) }
        if level.beads.count >= 3 { result.insert(.chorus) }
        for length in level.cradleLengths where length >= 2 { result.insert(.wide) }
        if turnableCount >= 3 { result.insert(.trio) }
        if let contrast = witness.contrast, case .unsettled(let teetering, _, let colliding) = contrast.reason {
            if !teetering.isEmpty { result.insert(.teeter) }
            if !colliding.isEmpty { result.insert(.clash) }
        }
        return result
    }

    /// The band (0 … 4) whose authored levels introduce `idea` (spec "Ideas"): band 0 `settle`, `wrap`; band 1
    /// `stop`, `pinned`; band 2 `pair`, `chorus`; band 3 `wide`, `teeter`; band 4 `trio`, `clash`.
    /// Deterministic. Cost: O(1).
    static func introduction(of idea: SonataIdea) -> Int {
        switch idea {
        case .settle, .wrap: 0
        case .stop, .pinned: 1
        case .pair, .chorus: 2
        case .wide, .teeter: 3
        case .trio, .clash: 4
        }
    }

    /// Whether every idea of `ideas` is introduced in band `band` or earlier (the shared `CurriculumIdeas.isTaught`
    /// with ``introduction(of:)``).
    static func isTaught(_ ideas: Set<SonataIdea>, band: Int) -> Bool {
        CurriculumIdeas.isTaught(ideas, band: band, introduction: { (idea: SonataIdea) -> Int in
            introduction(of: idea)
        })
    }

    // MARK: Compilation

    /// One accepted level before ordering: its settled recipe (with its drawn start), witness, repair rounds, slot
    /// (filler position, or the authored position) and accepted attempt (0 for authored levels).
    struct Accepted: Sendable {
        let recipe: SonataRecipe
        let witness: SonataWitness
        let repairs: Int
        let slot: Int
        let attempt: Int

        /// This value at another slot and attempt.
        func placed(slot: Int, attempt: Int) -> Accepted {
            Accepted(recipe: recipe, witness: witness, repairs: repairs, slot: slot, attempt: attempt)
        }
    }

    /// Compiles `manifest` into its curriculum: ``compileBand(_:band:)`` for every band joined in order through the
    /// shared `CurriculumBandAssembly.joinBands`, the summed rejection counts, and a geometry key repeated across the
    /// catalog refused.
    ///
    /// Range: any checked manifest. Deterministic: a pure function of the manifest (no clock, no system random
    /// source, no file input). Cost: the sum of the band compilations plus one geometry key per level.
    /// - Throws: the first band's error (see ``compileBand(_:band:)``); a geometry key that repeats across bands gives
    ///   ``SonataCurriculumError/exhausted(band:level:rejections:)`` for the later level with `["duplicate": 1]`.
    public static func compile(_ manifest: SonataCurriculumManifest)
        throws(SonataCurriculumError) -> SurfaceSonataCurriculum {
        let joined: (entries: [SonataCurriculumEntry], rejections: [String: Int]) =
            try CurriculumBandAssembly.joinBands(
                bandCount: manifest.shapes.count, as: SonataCurriculumError.self,
                band: { (band: Int) throws(SonataCurriculumError)
                    -> (entries: [SonataCurriculumEntry], rejections: [String: Int]) in
                    try Self.compileDetailed(manifest, band: band)
                },
                key: { (entry: SonataCurriculumEntry) -> String in
                    Self.geometryKey(Self.recipe(of: entry))
                },
                position: { (entry: SonataCurriculumEntry) -> (band: Int, level: Int) in
                    (band: entry.band, level: entry.index)
                })
        return SurfaceSonataCurriculum(id: manifest.id, seed: manifest.seed, entries: joined.entries,
                                       rejections: joined.rejections)
    }

    /// Compiles band `band` of `manifest`: its 2 authored recipes, then its generated levels sorted by (moves,
    /// fingerprint), with global indices, ids, final budgets, world, tier, slot, attempt, repairs, palette and variety
    /// exactly as in ``compile(_:)``.
    ///
    /// Range: any checked manifest; `band` any `Int` (outside the manifest refused). Deterministic; depends only on
    /// the manifest and `band` (seeds from global level indices). Cost: at most (perBand − 2) · attempts candidates,
    /// each one generation, up to ``maxRepairs`` + 1 screens (at most 110,592 settings each), one start draw, one
    /// acceptance solve (at most 122,357 nodes) and one geometry key, plus the authored checks, the final builds and
    /// one variety plan of the manifest.
    /// - Throws: ``SonataCurriculumError/shape(band:reason:)`` ("band") for a band outside the manifest, or the shared
    ///   filler's shape refusal; ``SonataCurriculumError/manifest(_:)`` ("authored") when the band has fewer than 2
    ///   authored recipes; ``SonataCurriculumError/recipe(index:reason:)`` for an authored recipe the level refuses
    ///   (its refused field's reason code), whose target fails or that has a second solving setting (the rejection
    ///   key, "ambiguous"), that fails acceptance (the rejection key), that uses an idea introduced after its band
    ///   ("untaught") or that repeats a key or fingerprint of the band ("duplicate");
    ///   ``SonataCurriculumError/exhausted(band:level:rejections:)`` for a generated level without an accepted
    ///   attempt, with that level's rejection counts.
    public static func compileBand(_ manifest: SonataCurriculumManifest,
                                   band: Int) throws(SonataCurriculumError) -> [SonataCurriculumEntry] {
        try compileDetailed(manifest, band: band).entries
    }

    /// One band's entries and the rejection counts of its generated levels (see the file header for how each
    /// generated candidate is stamped with its slot and attempt).
    static func compileDetailed(
        _ manifest: SonataCurriculumManifest, band: Int
    ) throws(SonataCurriculumError) -> (entries: [SonataCurriculumEntry], rejections: [String: Int]) {
        // The shared assembly refuses the same band index first; the shape is read only after this check.
        guard band >= 0 && band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        let shape: SonataBandShape = manifest.shapes[band]
        let authored: Int = SonataCurriculumManifest.authoredPerBand
        var slot: Int = authored
        var attempt: Int = 0
        let assembled: CurriculumBandAssembled<Accepted> = try CurriculumBandAssembly.assemble(
            band: band, shapeCount: manifest.shapes.count, perBand: SonataCurriculumManifest.perBand,
            authored: authored, authoredCount: manifest.authored.count, attempts: shape.attempts,
            seed: manifest.seed, as: SonataCurriculumError.self,
            check: { (index: Int, seen: inout Set<String>) throws(SonataCurriculumError) -> Accepted in
                try Self.checkAuthored(manifest.authored[index], index: index, band: band, seen: &seen)
            },
            candidate: { (random: inout SeededRandom, known: Set<String>) -> Result<CurriculumCandidate<Accepted>,
                                                                                   CurriculumRejection> in
                // The filler calls this for positions, then attempts, in ascending order and ends a position at its
                // first accepted attempt, so the two counters name the filler's slot and attempt index.
                switch Self.candidate(shape, band: band, random: &random, seen: known) {
                case .success(let found):
                    let stamped: CurriculumCandidate<Accepted> = CurriculumCandidate(
                        value: found.value.placed(slot: slot, attempt: attempt), order: found.order,
                        fingerprint: found.fingerprint, key: found.key)
                    slot += 1
                    attempt = 0
                    return .success(stamped)
                case .failure(let rejection):
                    attempt += 1
                    return .failure(rejection)
                }
            })
        let entries: [SonataCurriculumEntry] = try finalEntries(manifest, band: band, ordered: assembled.values)
        return (entries: entries, rejections: assembled.rejections)
    }

    /// Compiles the single generated slot `slot` (2 … 19) of band `band` through the shared
    /// `CurriculumBandFiller.fillOne` with the seen set `seen` (the band's authored keys and "ss-key" fingerprints
    /// plus those of the generated entries of earlier slots, ``seenKeys(of:)``), exactly as the band compilation
    /// fills it (research D5).
    ///
    /// The entry is finalized at the slot's filler index band · 20 + slot (id, budget, world, tier, palette and
    /// variety of that index), because its final index depends on the sort of the whole band;
    /// ``placed(_:manifest:index:)`` moves it to the index the stored catalog gives it, after which it equals the
    /// stored entry. Range: any checked manifest, any band and slot (outside refused). Deterministic. Cost: at most
    /// the shape's attempts candidates (see ``compileBand(_:band:)``), one final build and one variety plan.
    /// - Throws: ``SonataCurriculumError/shape(band:reason:)`` ("band" for a band outside the manifest, "position" for
    ///   a slot outside 2 … 19); ``SonataCurriculumError/exhausted(band:level:rejections:)`` when no attempt is
    ///   accepted, with the slot's global index and own counts; ``SonataCurriculumError/recipe(index:reason:)`` when
    ///   the final level is refused (never for an accepted candidate).
    public static func compileSlot(_ manifest: SonataCurriculumManifest, band: Int, slot: Int,
                                   seen: Set<String>) throws(SonataCurriculumError) -> SonataCurriculumEntry {
        guard band >= 0 && band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        let perBand: Int = SonataCurriculumManifest.perBand
        guard slot >= SonataCurriculumManifest.authoredPerBand && slot < perBand else {
            throw .shape(band: band, reason: "position")
        }
        let shape: SonataBandShape = manifest.shapes[band]
        let filled: CurriculumSlotFill<Accepted> = try CurriculumBandFiller.fillOne(
            band: band, perBand: perBand, position: slot, attempts: shape.attempts, seed: manifest.seed, seen: seen,
            as: SonataCurriculumError.self,
            candidate: { (random: inout SeededRandom, known: Set<String>) -> Result<CurriculumCandidate<Accepted>,
                                                                                   CurriculumRejection> in
                Self.candidate(shape, band: band, random: &random, seen: known)
            })
        let accepted: Accepted = filled.candidate.value.placed(slot: slot, attempt: filled.attempt)
        return try entry(manifest, band: band, index: band * perBand + slot, accepted: accepted, authored: false,
                         varieties: varieties(manifest))
    }

    /// `entry` moved to catalog index `index` of its band: the level rebuilt with id ss-<index + 1> and the same
    /// budget, world, tier, palette and variety of `index`; every other field kept.
    /// - Throws: ``SonataCurriculumError/shape(band:reason:)`` ("position") for an index outside the entry's band;
    ///   ``SonataCurriculumError/recipe(index:reason:)`` when the level is refused (never for a compiled entry);
    ///   ``SonataCurriculumError/manifest(_:)`` ("variety") when the plan has no such index.
    static func placed(_ entry: SonataCurriculumEntry, manifest: SonataCurriculumManifest,
                       index: Int) throws(SonataCurriculumError) -> SonataCurriculumEntry {
        let perBand: Int = SonataCurriculumManifest.perBand
        guard index >= 0, index / perBand == entry.band else { throw .shape(band: entry.band, reason: "position") }
        let accepted: Accepted = Accepted(
            recipe: recipe(of: entry),
            witness: SonataWitness(target: entry.target, moves: entry.turns, changedEntries: 0,
                                   solutionCount: entry.solutionCount, work: entry.work, contrast: entry.contrast,
                                   certificate: nil, contradictsFlag: false),
            repairs: entry.repairs, slot: entry.slot, attempt: entry.attempt)
        return try Self.entry(manifest, band: entry.band, index: index, accepted: accepted, authored: entry.authored,
                              varieties: varieties(manifest))
    }

    /// Checks one authored recipe (see the file header): the "ss-key" level at budget 60 (its reason code), the
    /// repair loop with 0 rounds (the target must solve: "targetFails"; a second solving setting: "ambiguous"),
    /// acceptance with moves 1 … 27 and its own slack, its ideas against `band` ("untaught"), and records its
    /// geometry key and fingerprint in `seen` (a known one: "duplicate"). The band shape is never consulted. Returns
    /// the recipe and its witness at its own position in the band, attempt 0, 0 repairs.
    @discardableResult
    static func checkAuthored(_ recipe: SonataRecipe, index: Int, band: Int,
                              seen: inout Set<String>) throws(SonataCurriculumError) -> Accepted {
        let level: SurfaceSonataLevel
        do throws(SurfaceSonataError) {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            throw .recipe(index: index, reason: error.reasonCode)
        }
        switch repaired(recipe, mostBeads: recipe.beads.count, offset: 0, maxRounds: 0) {
        case .success: break
        case .failure(let rejection): throw .recipe(index: index, reason: rejection.reason)
        }
        let witness: SonataWitness
        switch accept(level, target: recipe.target, moves: authoredMoves, slack: recipe.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): throw .recipe(index: index, reason: rejection.reason)
        }
        guard isTaught(ideas(level, witness: witness), band: band) else {
            throw .recipe(index: index, reason: "untaught")
        }
        let key: String = geometryKey(recipe)
        let fingerprint: String = level.fingerprint
        guard !seen.contains(key), !seen.contains(fingerprint) else {
            throw .recipe(index: index, reason: "duplicate")
        }
        seen.insert(key)
        seen.insert(fingerprint)
        let position: Int = index - band * SonataCurriculumManifest.authoredPerBand
        return Accepted(recipe: recipe, witness: witness, repairs: 0, slot: position, attempt: 0)
    }

    /// One generation attempt for band `band` (see the file header): generate, the repair offset, repair, start,
    /// build, accept, the move-count check, the idea check and the duplicate check; the candidate (order = moves,
    /// fingerprint of the "ss-key" level at budget 60, key the geometry key; slot and attempt 0, stamped by the
    /// caller) or the rejection key.
    static func candidate(_ shape: SonataBandShape, band: Int, random: inout SeededRandom,
                          seen: Set<String>) -> Result<CurriculumCandidate<Accepted>, CurriculumRejection> {
        let draft: SonataRecipe
        switch generate(shape, random: &random) {
        case .success(let found): draft = found
        case .failure(let rejection): return .failure(rejection)
        }
        let offset: Int = random.int(0...(sampleCount - 1))
        let fixed: Repaired
        switch repaired(draft, mostBeads: shape.mostBeads, offset: offset) {
        case .success(let found): fixed = found
        case .failure(let rejection): return .failure(rejection)
        }
        let drawn: Int = random.int(shape.moves)
        guard let recipe = started(fixed.recipe, moves: drawn...drawn, frequencyShift: shape.frequencyShift,
                                   random: &random) else {
            return .failure(reject("noCandidate"))
        }
        let level: SurfaceSonataLevel
        do {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            return .failure(reject("invalidLevel"))
        }
        let witness: SonataWitness
        switch accept(level, target: recipe.target, moves: shape.moves, slack: recipe.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): return .failure(rejection)
        }
        guard witness.moveCount == drawn else { return .failure(reject("turnsMismatch")) }
        guard isTaught(ideas(level, witness: witness), band: band) else { return .failure(reject("untaught")) }
        let key: String = geometryKey(recipe)
        let fingerprint: String = level.fingerprint
        guard !seen.contains(key), !seen.contains(fingerprint) else { return .failure(reject("duplicate")) }
        let accepted: Accepted = Accepted(recipe: recipe, witness: witness, repairs: fixed.rounds, slot: 0, attempt: 0)
        return .success(CurriculumCandidate(value: accepted, order: witness.moveCount, fingerprint: fingerprint,
                                            key: key))
    }

    /// The entries of `band` in final order: global indices, ids ss-001 …, final budgets moves + slack, world, tier,
    /// slot, attempt, repairs, witness fields, palette and variety. The witness found on the "ss-key" level is the
    /// witness of the final level: the solver reads neither the id nor the budget.
    static func finalEntries(
        _ manifest: SonataCurriculumManifest, band: Int, ordered: [Accepted]
    ) throws(SonataCurriculumError) -> [SonataCurriculumEntry] {
        let plan: [LevelVariety] = varieties(manifest)
        var entries: [SonataCurriculumEntry] = []
        for position in 0..<ordered.count {
            let index: Int = band * SonataCurriculumManifest.perBand + position
            entries.append(try entry(manifest, band: band, index: index, accepted: ordered[position],
                                     authored: position < SonataCurriculumManifest.authoredPerBand,
                                     varieties: plan))
        }
        return entries
    }

    /// The catalog entry of `accepted` at catalog index `index` of band `band`.
    static func entry(_ manifest: SonataCurriculumManifest, band: Int, index: Int, accepted: Accepted, authored: Bool,
                      varieties: [LevelVariety]) throws(SonataCurriculumError) -> SonataCurriculumEntry {
        let recipe: SonataRecipe = accepted.recipe
        let witness: SonataWitness = accepted.witness
        let level: SurfaceSonataLevel
        do throws(SurfaceSonataError) {
            level = try Self.level(from: recipe, id: CurriculumText.levelID(prefix: idPrefix, index: index),
                                   budget: witness.moveCount + recipe.slack)
        } catch {
            throw .recipe(index: index, reason: error.reasonCode)
        }
        guard index >= 0, index < varieties.count else { throw .manifest("variety") }
        let world: Int = index / 10 + 1
        return SonataCurriculumEntry(
            index: index, band: band, world: world, tier: world, slot: accepted.slot, attempt: accepted.attempt,
            authored: authored, level: level, target: witness.target, turns: witness.moves,
            moveCount: witness.moveCount, solutionCount: witness.solutionCount, work: witness.work,
            repairs: accepted.repairs, contrast: witness.contrast, idea: recipe.idea, note: recipe.note,
            palette: varieties[index].paletteID, variety: varieties[index].values)
    }

    /// The variety plan of every level of `manifest` (``varietySpec``, its seed, its band count, 20 per band).
    static func varieties(_ manifest: SonataCurriculumManifest) -> [LevelVariety] {
        LevelVarietyPlanner.planCurriculum(varietySpec, seed: manifest.seed, bands: manifest.shapes.count,
                                           perBand: SonataCurriculumManifest.perBand)
    }

    /// `level` with another budget (nil when the budget is refused).
    static func rebudgeted(_ level: SurfaceSonataLevel, budget: Int) -> SurfaceSonataLevel? {
        try? SurfaceSonataLevel(version: level.version, id: level.id, amplitudes: level.amplitudes,
                                frequencies: level.frequencies, phases: level.phases, pinned: level.pinned,
                                beads: level.beads, cradleStarts: level.cradleStarts,
                                cradleLengths: level.cradleLengths, budget: budget,
                                certifiedImpossible: level.certifiedImpossible)
    }

    /// The variety specification of the curriculum: scope "r03-g14", palettes nocturne, violet, tide, ember and
    /// aurora; membraneGlow 0.8 … 1.2 (iridescent membrane glow), beadSheen 0.85 … 1.15 (bead highlight strength),
    /// waveTempo 0.9 … 1.1 (standing-wave animation pace).
    static let varietySpec: VarietySpec = {
        do {
            return try VarietySpec(scope: "r03-g14", palettes: ["nocturne", "violet", "tide", "ember", "aurora"],
                                   ranges: [VarietyRange(name: "membraneGlow", lower: 0.8, upper: 1.2),
                                            VarietyRange(name: "beadSheen", lower: 0.85, upper: 1.15),
                                            VarietyRange(name: "waveTempo", lower: 0.9, upper: 1.1)])
        } catch {
            preconditionFailure("the fixed variety specification is valid: \(error)")
        }
    }()

    /// The rejection of `reason`.
    static func reject(_ reason: String) -> CurriculumRejection {
        CurriculumRejection(reason: reason)
    }
}
