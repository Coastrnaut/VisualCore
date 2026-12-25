// ColorVaultsCompiler — feature R03-G16-03 T-R03G1603-005, 012 and 017 (agent A) (spec clarifications 2 … 5, the
// clarify session Q1 … Q5 of 2026-12-25, §Ideas; research D2 … D5; contract
// specs/r03-g16-03-procedural-level-compiler-and-autho/contracts/curriculum.md). The compiler of the Color Vaults
// curriculum: the exact level of a recipe, what every chamber shows at a setting (computed as the field does, before
// any level exists), the twin test through the shared `CurriculumIdeas.firstTwin`, the constructive seeded generator of
// a band shape from a clash-free hidden target, the screen for a second solving setting, the aimed uniqueness repair
// through the shared `CurriculumRepair.repaired`, the start draw through the shared `CurriculumDraw.start`, the
// acceptance checks through the shared `CurriculumAcceptance.accept`, the geometry key over the two hue orientations of
// the canonical tree, the ideas a level uses and the deterministic compilation of a manifest (one band of it, or one
// generated slot of a band) through the shared `CurriculumBandAssembly` and `CurriculumBandFiller.fillOne`. Modelled on
// Interference Orchard's compiler (R03-G15-03); every game-free step is the shared VisualCore one, never a copy. The
// tree draw, the clash-free target draw, the chamber targets, the repair rule, the observable key of the twin test and
// the geometry key are game rules and stay here.
//
// Shown (clarify Q1): chamber 0 shows `HueStep(wrapping: source)` and is lit; chamber k shows hue[parent].adding(shift
// k) and is lit when its parent is lit and the hue is not `isOnArc(from: HueStep(wrapping: filter start k), width:
// filter width k)`. What a chamber shows is the hue's raw value where lit and 12 where dark. A setting shorter than the
// chambers reads the recipe's start for the missing entries (0 where the start is short too); extra entries are
// ignored. Whether a setting solves is always the field's own `physicalJudge`, read through the level initializer: the
// level built at a setting is refused with `startSolved` exactly when `physicalJudge` solves it.
//
// Solver entry order: the turnable gates (chambers 1 … n − 1 not pinned) ascending, the first outermost (slowest) and
// the last innermost, shifts 0 … 11 ascending; pinned gates at their target shift.
//
// Generation (clarify Q2, the single source of the draw order), every draw from the given `SeededRandom` through
// `int(_:)` in this fixed order: n = `int(chambers)`; for k = 1 … n − 1 the parent `open[int(0 … count − 1)]`, open the
// earlier chambers in index order at depth 2 or less holding fewer than 3 chambers; the turnable gates as a
// Fisher–Yates prefix of length m of [1 … n − 1] (position i swapped with `int(i … n − 2)`), both parts then sorted;
// the source `int(0 … 11)`; per gate k its filter width `int(widths)` then, for a width above 0 only, its filter start
// `int(0 … 11)` (start 0 for width 0); per gate k its target shift `allowed[int(0 … count − 1)]` over the shifts 0 … 11
// ascending that leave chamber k dark or give it a hue other than its lit parent's and its earlier lit siblings'; the
// twin test ("twin"); the first target `lit[int(0 … count − 1)]` over the lit inner chambers ascending (none: "dark");
// the pool of the other lit chambers and, where the shape allows dark targets, the dark ones, ascending (fewer than the
// drawn count − 1: "crowded"); per further target `pool.remove(at: int(0 … count − 1))`; a lit chamber's target is its
// hue, a dark one's 12. The draft has start = target, the shape's slack, no idea and no note. A shape outside the level
// ranges (chambers outside 2 … 12, turnable outside 1 … min(4, n − 1), widths outside 0 … 6) is "invalidLevel".
//
// Candidate (clarify Q2): generate; the repair offset `int(0 … n − 2)`, drawn once; the repair loop
// (`CurriculumRepair.repaired`, at most 8 rounds; the probe: the "cv-key" level at budget 60 built at the target must
// be refused with `startSolved` (built: "targetFails"; another refusal: "invalidLevel"), then ``screen(_:)``: nil
// `settled`, a setting `ambiguous(goal: the target's turnable shifts, solutions: [its turnable shifts])`); the repair
// round against the competitor (``repair(_:competitor:mostTargets:dark:offset:)``; nil, or spent rounds: "ambiguous");
// n′ = `int(moves)`; the start through `CurriculumDraw.start` (sizes 12, half widths 6, moves n′ … n′, 64 tries, the
// distance Σ `RingTurns.distance(from:to:count: 12)`, a draw solves when its level is refused with `startSolved`; nil:
// "noCandidate"); the level ("invalidLevel"); acceptance (`physicalJudge` of the target "targetFails", then
// `ColorVaultsSolver.solve` within the 4,000,000 work budget, a thrown `VaultSolverError` "invalidLevel", then the
// shared verdict: certified, unique, target match, moves, contrast, largest budget 60, the replay
// `ColorVaultsReplay.verify` on the level rebuilt with budget moves + slack, the flag kept, a refused rebuild
// "unverified"); moves = n′ ("turnsMismatch"); the idea gate ("untaught"); the geometry key or the "cv-key" fingerprint
// already seen ("duplicate"). Rejection keys, in the order they can arise: twin, dark, crowded, targetFails,
// invalidLevel, ambiguous, noCandidate, trivial, unsolvable, undecided, uncertified, outOfBand, overBudget, noContrast,
// unverified, turnsMismatch, untaught, duplicate.
//
// Geometry key (clarify Q3; research D5): `CanonicalJSON.leastFingerprint` over 2 images, as drawn and hue-reflected,
// each a tree of nodes {"gate": [pinned 0 or 1, target shift, filter start, filter width, target], "inner": the child
// nodes sorted ascending by their `CanonicalJSON.fingerprint`} rooted at chamber 0 ([0, 0, 0, 0, −1]); hues relative to
// the source: as drawn a filter start a gives a − source and a hue target t gives t − source; reflected the shift δ
// gives −δ, a filter start a of width w gives −(a − source) − w + 1 and a hue target t gives −(t − source) (all mod
// 12); a width-0 gate keys filter start 0 in both images after the transform; dark and none stay 12 and −1. The start,
// budget, slack, id, idea and note are not keyed.
//
// Ideas (spec §Ideas): `hue` always; `wrap` a witness turn from shift 11 by +1 or from 0 by −1 (replayed from the
// level's start); `nest` a target on a chamber with a turnable gate among its strict ancestors other than chamber 0;
// `pinned` a pinned gate; `pair` 2 or more turnable gates; `shade` a dark target; `clash` a contrast judgement listing
// a clash; `leak` a contrast judgement listing a leak; `trio` 3 turnable gates; `crowd` 6 or more targets. Introduced
// (band indices 0 … 4): `hue`, `wrap`; `nest`, `pinned`; `pair`, `shade`; `clash`, `leak`; `trio`, `crowd`.
//
// Compilation (clarifications 3, 5; research D5): per band `CurriculumBandAssembly.assemble` with the 2 authored
// recipes first in written order (the twin test "twin", the "cv-key" level at budget 60 (its reason code), the repair
// loop with 0 rounds ("targetFails", "ambiguous"), acceptance with moves 1 … 24 and the recipe's own slack, the idea
// check against its band, the seen check; refused with `recipe(index:reason:)`; never against the band shape), then the
// 18 generated levels of the shared filler sorted by (moves, fingerprint of the "cv-key" level). The filler calls the
// candidate closure for positions in ascending order and attempts in ascending order, ending a position at its first
// accepted attempt, so the closure counts both and stamps every accepted candidate with its slot (filler position 2 …
// 19) and attempt (0-based); ``ColorVaultsCompiler/compileSlot(_:band:slot:seen:)`` reaches the same slot through the
// shared `CurriculumBandFiller.fillOne`. An authored entry's slot is its position 0 or 1, its attempt 0. Ids cv-001 …
// cv-100 (`CurriculumText.levelID`); final budget moves + slack; world index / 10 + 1 and tier equal to the world;
// palette and variety from `LevelVarietyPlanner.planCurriculum` over all levels of the manifest (scope "r03-g16");
// `compile` joins the bands through `CurriculumBandAssembly.joinBands` with the geometry key alone and the position
// (band, index). Integers only in the rules; no clock, no system random source, no file input.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// The Color Vaults level compiler (see the file header for the rules). A namespace without state: every member is
/// pure and deterministic; the costs are given per member.
public enum ColorVaultsCompiler {
    typealias Level = ColorVaultsLevel
    typealias Field = ColorVaultsField

    /// The solver work budget per acceptance solve: 4,000,000 visited search nodes
    /// (`ColorVaultsSolver.defaultBudget`). Range: one fixed value. Cost: O(1). Deterministic.
    public static let workBudget: Int = ColorVaultsSolver.defaultBudget

    /// The most repair rounds (added targets) per generated candidate: 8.
    /// Range: one fixed value. Cost: O(1). Deterministic.
    public static let maxRepairs: Int = 8

    /// The start draws per candidate: 64.
    static let startTries: Int = 64
    /// The largest offset of a shift from its target in a start draw: 6.
    static let shiftHalfWidth: Int = 6
    /// The id of the solve and key levels: "cv-key" (``VaultCurriculumManifest/keyID``).
    static let keyID: String = VaultCurriculumManifest.keyID
    /// The id prefix of catalog levels.
    static let idPrefix: String = "cv"
    /// The budget levels are solved with before their final budget is known (60, also the largest budget;
    /// ``VaultCurriculumManifest/keyBudget``).
    static let solveBudget: Int = VaultCurriculumManifest.keyBudget
    /// The move range authored recipes are checked against: 1 … 24.
    static let authoredMoves: ClosedRange<Int> = 1...24
    /// The shifts of a gate and the steps of the hue ring: 12.
    static let ring: Int = ColorVaultsField.domainSize
    /// What a dark chamber shows, and the stored dark target: 12.
    static let darkShown: Int = ColorVaultsLevel.darkTarget
    /// The stored value of no target: −1.
    static let noTarget: Int = ColorVaultsLevel.noTarget
    /// The deepest chamber that may still hold a new chamber in the tree draw: depth 2.
    static let openDepth: Int = ColorVaultsLevel.maxDepth - 1
    /// The most turnable gates the twin test and the screen walk: 4 (12⁴ = 20,736 settings).
    static let mostTurnable: Int = ColorVaultsLevel.maxTurnable
    /// The fewest targets that make a level `crowd`: 6.
    static let crowdTargets: Int = 6

    // MARK: Level of a recipe

    /// The exact level of `recipe` with `id` and `budget`: its parents, source, filter starts and widths, pinned gates
    /// and chamber targets as given and its start as the shifts. The hidden target is not read
    /// (``accept(_:target:moves:slack:)`` checks it).
    ///
    /// Range: any recipe; the level's own ranges apply. Deterministic. Cost: one level validation and one judgement of
    /// the start, O(chambers²).
    /// - Throws: the first ``ColorVaultsError`` of the level initializer (`startSolved` when the start solves).
    public static func level(from recipe: VaultRecipe, id: String,
                             budget: Int) throws(ColorVaultsError) -> ColorVaultsLevel {
        try build(recipe, setting: recipe.start, id: id, budget: budget)
    }

    /// The level of `recipe` whose start is `setting` (instead of the recipe's start), with `id` and `budget`.
    static func build(_ recipe: VaultRecipe, setting: VaultSetting, id: String,
                      budget: Int) throws(ColorVaultsError) -> ColorVaultsLevel {
        try ColorVaultsLevel(id: id, parents: recipe.parents, source: recipe.source, shifts: setting.shifts,
                             filterStarts: recipe.filterStarts, filterWidths: recipe.filterWidths,
                             pinned: recipe.pinned, targets: recipe.targets, budget: budget)
    }

    /// `recipe` with other chamber targets and/or another start.
    static func copy(_ recipe: VaultRecipe, targets: [Int]? = nil, start: VaultSetting? = nil) -> VaultRecipe {
        VaultRecipe(parents: recipe.parents, source: recipe.source, filterStarts: recipe.filterStarts,
                    filterWidths: recipe.filterWidths, pinned: recipe.pinned, target: recipe.target,
                    targets: targets ?? recipe.targets, start: start ?? recipe.start, slack: recipe.slack,
                    idea: recipe.idea, note: recipe.note)
    }

    /// The recipe of a catalog entry: the level's parents, source, filters, pins, chamber targets and start, the
    /// entry's target, the slack budget − moves, its idea and note. Its geometry key and "cv-key" level are those the
    /// compilation saw.
    static func recipe(of entry: VaultCurriculumEntry) -> VaultRecipe {
        let level: ColorVaultsLevel = entry.level
        return VaultRecipe(parents: level.parents, source: level.source, filterStarts: level.filterStarts,
                           filterWidths: level.filterWidths, pinned: level.pinned, target: entry.target,
                           targets: level.targets, start: level.startSetting, slack: level.budget - entry.moveCount,
                           idea: entry.idea, note: entry.note)
    }

    // MARK: Settings

    /// Whether `recipe` has the shape every walk needs: at least 2 chambers, parent 0 = −1 and every other parent an
    /// earlier chamber, and one filter start, filter width, chamber target and target shift per chamber.
    static func isWellFormed(_ recipe: VaultRecipe) -> Bool {
        let count: Int = recipe.parents.count
        guard count >= ColorVaultsLevel.minChambers, recipe.parents[0] == -1 else { return false }
        let lengths: [Int] = [recipe.filterStarts.count, recipe.filterWidths.count, recipe.targets.count,
                              recipe.target.shifts.count]
        for length in lengths where length != count { return false }
        for chamber in 1..<count where recipe.parents[chamber] < 0 || recipe.parents[chamber] >= chamber {
            return false
        }
        return true
    }

    /// The gates of `recipe` that are not pinned, ascending (the solver's variables): chambers 1 … n − 1.
    static func turnable(_ recipe: VaultRecipe) -> [Int] {
        var result: [Int] = []
        for chamber in 1..<max(recipe.parents.count, 1) where !recipe.pinned.contains(chamber) {
            result.append(chamber)
        }
        return result
    }

    /// The target's turnable shifts in solver entry order (the goal of the repair and the start draw); nil when the
    /// target does not hold one shift per chamber.
    static func goal(_ recipe: VaultRecipe) -> [Int]? {
        indices(recipe, recipe.target)
    }

    /// The turnable shifts of `setting` in solver entry order; nil when the setting does not hold one shift per
    /// chamber.
    static func indices(_ recipe: VaultRecipe, _ setting: VaultSetting) -> [Int]? {
        guard setting.shifts.count == recipe.parents.count else { return nil }
        var result: [Int] = []
        for gate in turnable(recipe) { result.append(setting.shifts[gate]) }
        return result
    }

    /// `recipe`'s target with the turnable gates at `values` (solver entry order); nil on a count mismatch or a value
    /// outside 0 … 11.
    static func setting(_ recipe: VaultRecipe, indices values: [Int]) -> VaultSetting? {
        let gates: [Int] = turnable(recipe)
        guard values.count == gates.count, recipe.target.shifts.count == recipe.parents.count else { return nil }
        var result: VaultSetting = recipe.target
        for position in 0..<gates.count {
            let value: Int = values[position]
            guard value >= 0, value < ring else { return nil }
            result.shifts[gates[position]] = value
        }
        return result
    }

    /// Whether `setting` is a setting of `recipe` the walks can meet: one shift 0 … 11 per chamber, shift 0 for the
    /// outer vault and every pinned gate at its target shift.
    static func isSetting(_ recipe: VaultRecipe, _ setting: VaultSetting) -> Bool {
        let count: Int = recipe.parents.count
        guard setting.shifts.count == count, recipe.target.shifts.count == count, setting.shifts.first == 0 else {
            return false
        }
        for shift in setting.shifts where shift < 0 || shift >= ring { return false }
        for gate in recipe.pinned where gate >= 1 && gate < count {
            if setting.shifts[gate] != recipe.target.shifts[gate] { return false }
        }
        return true
    }

    /// The turnable settings of a recipe in solver entry order (the first gate slowest, shifts 0 … 11 ascending), every
    /// other entry as in `base` (the pinned gates at their target).
    struct Odometer: Sequence, IteratorProtocol {
        /// The setting every yielded setting starts from.
        let base: VaultSetting
        /// The turnable gates, ascending.
        let gates: [Int]
        /// The current shift of every gate.
        var values: [Int]
        /// Whether every setting was yielded.
        var finished: Bool

        /// The settings of `gates` over `base`; `base` must hold an entry for every gate.
        init(base: VaultSetting, gates: [Int]) {
            self.base = base
            self.gates = gates
            self.values = Array(repeating: 0, count: gates.count)
            self.finished = false
        }

        /// The next setting in solver entry order, or nil after the last.
        mutating func next() -> VaultSetting? {
            guard !finished else { return nil }
            var setting: VaultSetting = base
            for position in 0..<gates.count { setting.shifts[gates[position]] = values[position] }
            var position: Int = gates.count - 1
            while position >= 0 {
                values[position] += 1
                if values[position] < ColorVaultsCompiler.ring { break }
                values[position] = 0
                position -= 1
            }
            if position < 0 { finished = true }
            return setting
        }
    }

    /// The turnable settings of `recipe` in solver entry order, the pinned gates at their target; nil when the recipe
    /// is not well formed or has no or more than 4 turnable gates.
    static func settings(_ recipe: VaultRecipe) -> Odometer? {
        let gates: [Int] = turnable(recipe)
        guard isWellFormed(recipe), !gates.isEmpty, gates.count <= mostTurnable else { return nil }
        return Odometer(base: recipe.target, gates: gates)
    }

    // MARK: Shown

    /// What every chamber of `recipe` shows at `setting`, in chamber order (clarify Q1; see the file header): the
    /// hue's raw value 0 … 11 where lit and 12 where dark; chamber 0 shows the source and is always lit.
    ///
    /// A setting shorter than the chambers reads the recipe's start for the missing entries (0 where the start is
    /// short too); extra entries are ignored; entry 0 is never read. Equal to `ColorVaultsField.hues` (raw value) where
    /// `ColorVaultsField.lit` and 12 where dark on every level built from the recipe. Range: any recipe and setting;
    /// [] when the recipe has no chamber, filter lists of another length than its parents, or a parent that is not an
    /// earlier chamber. Deterministic; never traps. Cost: O(chambers).
    public static func shown(_ recipe: VaultRecipe, _ setting: VaultSetting) -> [Int] {
        let count: Int = recipe.parents.count
        guard count >= 1, recipe.filterStarts.count == count, recipe.filterWidths.count == count else { return [] }
        for chamber in 1..<count where recipe.parents[chamber] < 0 || recipe.parents[chamber] >= chamber { return [] }
        var hues: [HueStep] = [HueStep(wrapping: recipe.source)]
        var light: [Bool] = [true]
        for chamber in 1..<count {
            var shift: Int = 0
            if chamber < setting.shifts.count {
                shift = setting.shifts[chamber]
            } else if chamber < recipe.start.shifts.count {
                shift = recipe.start.shifts[chamber]
            }
            let parent: Int = recipe.parents[chamber]
            let hue: HueStep = hues[parent].adding(shift)
            let absorbed: Bool = hue.isOnArc(from: HueStep(wrapping: recipe.filterStarts[chamber]),
                                             width: recipe.filterWidths[chamber])
            hues.append(hue)
            light.append(light[parent] && !absorbed)
        }
        var result: [Int] = []
        for chamber in 0..<count { result.append(light[chamber] ? hues[chamber].rawValue : darkShown) }
        return result
    }

    // MARK: Twin test and screen

    /// The first turnable setting of `recipe` other than its target, in the solver's entry order (pinned gates at their
    /// target), that shows the same thing as the target in every inner chamber (`CurriculumIdeas.firstTwin`, key
    /// ``shown(_:_:)`` without chamber 0): a setting no chamber target can tell from the target. Nil when the target
    /// has no twin, or the recipe is malformed (lists of unequal length, a parent that is not an earlier chamber, no or
    /// more than 4 turnable gates).
    ///
    /// The chamber targets are not read. Range: any recipe. Deterministic (no random source). Cost: at most 12^m
    /// settings of m turnable gates (at most 1,728 for a catalog level, 20,736 at most), one ``shown(_:_:)`` each,
    /// O(chambers); the walk stops at the first twin.
    public static func twin(_ recipe: VaultRecipe) -> VaultSetting? {
        guard let walk = settings(recipe) else { return nil }
        return CurriculumIdeas.firstTwin(walk, target: recipe.target,
                                         key: { (setting: VaultSetting) -> [Int] in
                                             Array(Self.shown(recipe, setting).dropFirst())
                                         })
    }

    /// The first turnable setting of `recipe` other than the target, in the solver's entry order (pinned gates at
    /// their target), that solves the recipe: the level built at it is refused with `startSolved` (research D3). Nil
    /// when none does, or the recipe is malformed (see ``twin(_:)``) or refused for another reason.
    ///
    /// The level is built at most until one setting is accepted; that level is then judged with
    /// `ColorVaultsField.physicalJudge` at every later setting, which is the same test (the initializer refuses exactly
    /// the settings `physicalJudge` solves, and a full setting reads none of the level's own shifts); a refusal other
    /// than `startSolved` refuses every setting alike, so the walk ends with nil. Range: any recipe. Deterministic (no
    /// random source). Cost: at most 12^m settings (1,728 for a catalog level), one judgement each, O(chambers²).
    public static func screen(_ recipe: VaultRecipe) -> VaultSetting? {
        guard let walk = settings(recipe) else { return nil }
        var judged: ColorVaultsLevel? = nil
        for setting in walk where setting != recipe.target {
            if let level = judged {
                if Field.physicalJudge(level, setting) == .solved { return setting }
                continue
            }
            do throws(ColorVaultsError) {
                judged = try build(recipe, setting: setting, id: keyID, budget: solveBudget)
            } catch {
                return error.code == .startSolved ? setting : nil
            }
        }
        return nil
    }

    // MARK: Generation

    /// A random draft within `shape` (clarify Q2; see the file header), drawing only from `random` in the fixed order
    /// of the contract: the recipe with start = target, the shape's slack, no idea and no note, or the first rejection
    /// ("twin", "dark", "crowded"; "invalidLevel" only for a shape outside the level ranges).
    ///
    /// The tree keeps depth 3 or less and at most 3 chambers in one; the pinned gates are the gates outside the
    /// Fisher–Yates prefix; a width-0 gate stores filter start 0; the hidden target never clashes and has no twin; the
    /// first target is a hue target on a lit inner chamber, every target holds at the hidden target and dark targets
    /// appear only where the shape allows them. Range: any shape. Deterministic: the same shape and generator state
    /// give the same result and leave the same state. Cost: O(chambers²) for the draws plus the twin test, at most 12^m
    /// settings of O(chambers) each.
    public static func generate(_ shape: VaultBandShape,
                                random: inout SeededRandom) -> Result<VaultRecipe, CurriculumRejection> {
        // (1) Shape: the tree, the turnable gates, the source and the filters.
        let count: Int = random.int(shape.chambers)
        let turnableCount: Int = shape.turnable
        guard count >= ColorVaultsLevel.minChambers, count <= ColorVaultsLevel.maxChambers, turnableCount >= 1,
              turnableCount <= count - 1, turnableCount <= mostTurnable, shape.widths.lowerBound >= 0,
              shape.widths.upperBound <= ColorVaultsLevel.maxFilterWidth else {
            return .failure(reject("invalidLevel"))
        }
        var parents: [Int] = [-1]
        var depths: [Int] = [0]
        var held: [Int] = Array(repeating: 0, count: count)
        for chamber in 1..<count {
            var open: [Int] = []
            for earlier in 0..<chamber where depths[earlier] <= openDepth
                && held[earlier] < ColorVaultsLevel.maxChildren {
                open.append(earlier)
            }
            guard !open.isEmpty else { return .failure(reject("invalidLevel")) }
            let parent: Int = open[random.int(0...(open.count - 1))]
            parents.append(parent)
            depths.append(depths[parent] + 1)
            held[parent] += 1
        }
        var gates: [Int] = Array(1..<count)
        for index in 0..<turnableCount { gates.swapAt(index, random.int(index...(count - 2))) }
        let pinned: [Int] = Array(gates[turnableCount...]).sorted()
        let source: Int = random.int(0...(ring - 1))
        var starts: [Int] = [0]
        var widths: [Int] = [0]
        for _ in 1..<count {
            let width: Int = random.int(shape.widths)
            widths.append(width)
            starts.append(width > 0 ? random.int(0...(ring - 1)) : 0)
        }
        // (2) The clash-free hidden target, gate by gate.
        var shifts: [Int] = [0]
        var hues: [HueStep] = [HueStep(wrapping: source)]
        var light: [Bool] = [true]
        for chamber in 1..<count {
            let parent: Int = parents[chamber]
            var taken: [HueStep] = []
            if light[parent] {
                taken.append(hues[parent])
                for sibling in 1..<chamber where parents[sibling] == parent && light[sibling] {
                    taken.append(hues[sibling])
                }
            }
            let arc: HueStep = HueStep(wrapping: starts[chamber])
            var allowed: [Int] = []
            for shift in 0..<ring {
                let hue: HueStep = hues[parent].adding(shift)
                let dark: Bool = !light[parent] || hue.isOnArc(from: arc, width: widths[chamber])
                if dark || !taken.contains(hue) { allowed.append(shift) }
            }
            guard !allowed.isEmpty else { return .failure(reject("invalidLevel")) }
            let shift: Int = allowed[random.int(0...(allowed.count - 1))]
            let hue: HueStep = hues[parent].adding(shift)
            shifts.append(shift)
            hues.append(hue)
            light.append(light[parent] && !hue.isOnArc(from: arc, width: widths[chamber]))
        }
        let target: VaultSetting = VaultSetting(shifts: shifts)
        var targets: [Int] = Array(repeating: noTarget, count: count)
        let bare: VaultRecipe = VaultRecipe(parents: parents, source: source, filterStarts: starts,
                                            filterWidths: widths, pinned: pinned, target: target, targets: targets,
                                            start: target, slack: shape.slack, idea: nil, note: nil)
        // (3) The twin test, before any target is drawn.
        if twin(bare) != nil { return .failure(reject("twin")) }
        // (4) The chamber targets: the first a hue target on a lit inner chamber, then lit or (allowed) dark ones.
        var lit: [Int] = []
        for chamber in 1..<count where light[chamber] { lit.append(chamber) }
        guard !lit.isEmpty else { return .failure(reject("dark")) }
        let first: Int = lit[random.int(0...(lit.count - 1))]
        var pool: [Int] = []
        for chamber in 1..<count where chamber != first && (light[chamber] || shape.dark) { pool.append(chamber) }
        let further: Int = max(0, shape.targets - 1)
        guard pool.count >= further else { return .failure(reject("crowded")) }
        var chosen: [Int] = [first]
        for _ in 0..<further { chosen.append(pool.remove(at: random.int(0...(pool.count - 1)))) }
        for chamber in chosen { targets[chamber] = light[chamber] ? hues[chamber].rawValue : darkShown }
        return .success(copy(bare, targets: targets))
    }

    // MARK: Repair

    /// `recipe` with one chamber target added so that `competitor` no longer solves it while the target still does
    /// (clarify Q2; see the file header): the first inner chamber, scanning chambers 1 + (offset + j) mod (n − 1) for j
    /// = 0 … n − 2, that has no target, is allowed (a dark chamber only with `dark`) and shows something else under
    /// `competitor` than at the target gets what it shows at the target (its hue where lit, 12 where dark). Nil when
    /// the competitor is not a setting of the recipe (one shift 0 … 11 per chamber, shift 0 outside, pinned gates at
    /// their target), the targets already number `mostTargets` or more, or no chamber separates. Everything else is
    /// kept.
    ///
    /// Range: any recipe and setting; `mostTargets` any `Int` (at most 11 for a checked shape); `offset` any `Int`
    /// (wrapped onto the inner chambers). Deterministic (no random source). Cost: two ``shown(_:_:)``, O(chambers).
    public static func repair(_ recipe: VaultRecipe, competitor: VaultSetting, mostTargets: Int, dark: Bool,
                              offset: Int) -> VaultRecipe? {
        guard isWellFormed(recipe), isSetting(recipe, competitor) else { return nil }
        var placed: Int = 0
        for value in recipe.targets where value != noTarget { placed += 1 }
        guard placed < mostTargets else { return nil }
        let wanted: [Int] = shown(recipe, recipe.target)
        let other: [Int] = shown(recipe, competitor)
        let inner: Int = recipe.parents.count - 1
        guard inner >= 1, wanted.count == inner + 1, other.count == inner + 1 else { return nil }
        let first: Int = RingTurns.wrapped(offset, count: inner)
        for step in 0..<inner {
            let chamber: Int = 1 + (first + step) % inner
            guard recipe.targets[chamber] == noTarget else { continue }
            guard wanted[chamber] != darkShown || dark else { continue }
            guard other[chamber] != wanted[chamber] else { continue }
            var targets: [Int] = recipe.targets
            targets[chamber] = wanted[chamber]
            return copy(recipe, targets: targets)
        }
        return nil
    }

    /// A recipe after the repair loop and the number of rounds it took.
    struct Repaired: Sendable {
        /// The settled recipe.
        let recipe: VaultRecipe
        /// The repair rounds made, 0 … the loop's limit.
        let rounds: Int
    }

    /// `recipe` after the repair rounds (see the file header) through the shared `CurriculumRepair.repaired` with
    /// `maxRounds` rounds (default ``maxRepairs``), the probe ``probe(_:)`` and
    /// ``repair(_:competitor:mostTargets:dark:offset:)`` with `mostTargets`, `dark` and `offset`; and the rounds made.
    ///
    /// Deterministic. Cost: at most `maxRounds` + 1 probes (each one level validation and one screen) and `maxRounds`
    /// repairs.
    static func repaired(_ recipe: VaultRecipe, mostTargets: Int, dark: Bool, offset: Int,
                         maxRounds: Int = maxRepairs) -> Result<Repaired, CurriculumRejection> {
        var rounds: Int = 0
        let settled: Result<VaultRecipe, CurriculumRejection> = CurriculumRepair.repaired(
            recipe, maxRounds: maxRounds,
            probe: { (current: VaultRecipe) -> Result<CurriculumProbe, CurriculumRejection> in
                Self.probe(current)
            },
            repair: { (current: VaultRecipe, competitor: [Int]) -> VaultRecipe? in
                guard let rival = Self.setting(current, indices: competitor),
                      let fixed = Self.repair(current, competitor: rival, mostTargets: mostTargets, dark: dark,
                                              offset: offset) else {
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

    /// One repair round's probe (clarify Q2, research D3): "invalidLevel" for a target that does not hold one shift
    /// per chamber; the level built at the target must be refused with `startSolved` (built: "targetFails"; another
    /// refusal: "invalidLevel"); then ``screen(_:)``: nil `settled`, a setting `ambiguous(goal:solutions:)` with it as
    /// the only solution, both as turnable shifts in solver entry order.
    static func probe(_ recipe: VaultRecipe) -> Result<CurriculumProbe, CurriculumRejection> {
        guard let center = goal(recipe) else { return .failure(reject("invalidLevel")) }
        if let rejection = targetRejection(recipe) { return .failure(rejection) }
        guard let rival = screen(recipe) else { return .success(.settled) }
        guard let values = indices(recipe, rival) else { return .failure(reject("invalidLevel")) }
        return .success(.ambiguous(goal: center, solutions: [values]))
    }

    /// Nil when `physicalJudge` solves the target of `recipe` (the "cv-key" level built at the target is refused with
    /// `startSolved`); "targetFails" when that level is built (its start, the target, does not solve); "invalidLevel"
    /// for any other refusal.
    static func targetRejection(_ recipe: VaultRecipe) -> CurriculumRejection? {
        do throws(ColorVaultsError) {
            _ = try build(recipe, setting: recipe.target, id: keyID, budget: solveBudget)
            return reject("targetFails")
        } catch {
            return error.code == .startSolved ? nil : reject("invalidLevel")
        }
    }

    // MARK: Start

    /// `recipe` with its start drawn around the target (see the file header): `CurriculumDraw.start` over the turnable
    /// target shifts with sizes 12, half widths 6, `moves` and 64 tries, the distance Σ
    /// `RingTurns.distance(from:to:count: 12)`, and "solves" read through the level initializer (`startSolved`); the
    /// pinned gates keep their target. Nil when no try gives a start or the target does not hold one shift per
    /// chamber.
    ///
    /// Deterministic: 64 · m `int` draws at most. Cost: at most 64 level validations.
    static func started(_ recipe: VaultRecipe, moves: ClosedRange<Int>, random: inout SeededRandom) -> VaultRecipe? {
        guard let center = goal(recipe) else { return nil }
        let sizes: [Int] = Array(repeating: ring, count: center.count)
        let widths: [Int] = Array(repeating: shiftHalfWidth, count: center.count)
        let drawn: [Int]? = CurriculumDraw.start(
            target: center, sizes: sizes, halfWidths: widths, moves: moves, tries: startTries, random: &random,
            distance: { (draw: [Int]) -> Int? in
                guard draw.count == center.count else { return nil }
                var total: Int = 0
                for index in 0..<draw.count {
                    total += RingTurns.distance(from: draw[index], to: center[index], count: ring)
                }
                return total
            },
            solves: { (draw: [Int]) -> Bool in
                guard let setting = Self.setting(recipe, indices: draw) else { return true }
                do throws(ColorVaultsError) {
                    _ = try Self.build(recipe, setting: setting, id: keyID, budget: solveBudget)
                    return false
                } catch {
                    return error.code == .startSolved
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
    /// Range: any checked level; `target` any setting (one `physicalJudge` does not solve is "targetFails", before any
    /// solve); `moves` any range; `slack` any integer (a replay budget outside 1 … 60 does not replay: "unverified").
    /// Deterministic. Cost: one judgement, one solve from the level's start within ``workBudget`` (at most 1,885 nodes
    /// for 3 turnable gates, 22,621 for 4), its contrast judgements, at most one level validation and one replay.
    public static func accept(_ level: ColorVaultsLevel, target: VaultSetting, moves: ClosedRange<Int>,
                              slack: Int) -> Result<VaultWitness, CurriculumRejection> {
        accept(level, target: target, moves: moves, slack: slack, budget: workBudget)
    }

    /// ``accept(_:target:moves:slack:)`` with the solver work budget `budget` (a budget the solver refuses gives
    /// "invalidLevel").
    static func accept(_ level: ColorVaultsLevel, target: VaultSetting, moves: ClosedRange<Int>, slack: Int,
                       budget: Int) -> Result<VaultWitness, CurriculumRejection> {
        guard Field.physicalJudge(level, target) == .solved else { return .failure(reject("targetFails")) }
        let result: VaultSolverResult
        do {
            result = try ColorVaultsSolver.solve(level, start: nil, budget: budget)
        } catch {
            return .failure(reject("invalidLevel"))
        }
        let witness: VaultWitness?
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
            summary: { (found: VaultWitness) -> CurriculumSolveSummary in
                CurriculumSolveSummary(kind: .solved, certified: found.certificate != nil, unique: found.isUnique,
                                       targetMatches: found.target == target, moveCount: found.moveCount,
                                       hasContrast: found.contrast != nil)
            },
            moves: moves, slack: slack, largestBudget: solveBudget,
            replays: { (found: VaultWitness) -> Bool in
                guard let finalLevel = rebudgeted(level, budget: found.moveCount + slack) else { return false }
                return ColorVaultsReplay.verify(finalLevel, witness: found)
            })
    }

    // MARK: Geometry key

    /// One node of the key tree: the gate's five keyed values and its inner chambers' nodes, sorted by their
    /// `CanonicalJSON.fingerprint`.
    struct KeyNode: Encodable, Equatable, Sendable {
        /// [pinned 0 or 1, target shift, filter start, filter width, target], hues relative to the source.
        let gate: [Int]
        /// The nodes of the chambers directly inside, sorted ascending by their fingerprint.
        let inner: [KeyNode]
    }

    /// The geometry key of `recipe` (clarify Q3; research D5; see the file header): the least `CanonicalJSON`
    /// fingerprint over its two key trees, as drawn and hue-reflected. Recipes that differ only in a hue rotation (the
    /// source, every filter start of a non-zero width and every hue target moved alike), a hue reflection, the order of
    /// sibling chambers, the start, slack, idea or note share it; a changed tree, pin, filter width or arc, target
    /// shift or chamber target changes it.
    ///
    /// Range: any recipe (a missing entry is keyed as 0, a chamber target outside 0 … 11 as given; a parent that is not
    /// an earlier chamber holds nothing). Deterministic (64 lowercase hex characters). Cost: 2 trees, each O(chambers)
    /// nodes with one fingerprint per node for the sibling sort, one encoding and one SHA-256 each.
    public static func geometryKey(_ recipe: VaultRecipe) -> String {
        let images: [KeyNode] = [keyTree(recipe, reflected: false), keyTree(recipe, reflected: true)]
        return CanonicalJSON.leastFingerprint(images) ?? CanonicalJSON.fingerprint(images[0])
    }

    /// The key tree of `recipe`, as drawn or hue-reflected (see the file header).
    static func keyTree(_ recipe: VaultRecipe, reflected: Bool) -> KeyNode {
        node(recipe, chamber: 0, reflected: reflected)
    }

    /// The key node of `chamber` and everything inside it.
    static func node(_ recipe: VaultRecipe, chamber: Int, reflected: Bool) -> KeyNode {
        var inner: [KeyNode] = []
        for child in (chamber + 1)..<max(recipe.parents.count, chamber + 1) where recipe.parents[child] == chamber {
            inner.append(node(recipe, chamber: child, reflected: reflected))
        }
        var keyed: [(text: String, node: KeyNode)] = []
        for child in inner { keyed.append((text: CanonicalJSON.fingerprint(child), node: child)) }
        keyed.sort { (left: (text: String, node: KeyNode), right: (text: String, node: KeyNode)) -> Bool in
            left.text < right.text
        }
        var sorted: [KeyNode] = []
        for entry in keyed { sorted.append(entry.node) }
        return KeyNode(gate: gate(recipe, chamber: chamber, reflected: reflected), inner: sorted)
    }

    /// The five keyed values of `chamber`'s gate: [0, 0, 0, 0, −1] for the outer vault.
    static func gate(_ recipe: VaultRecipe, chamber: Int, reflected: Bool) -> [Int] {
        guard chamber >= 1 else { return [0, 0, 0, 0, noTarget] }
        let source: Int = recipe.source
        let shift: Int = entry(recipe.target.shifts, chamber)
        let width: Int = entry(recipe.filterWidths, chamber)
        let start: Int = entry(recipe.filterStarts, chamber)
        let target: Int = recipe.targets.count > chamber ? recipe.targets[chamber] : noTarget
        let keyedShift: Int = RingTurns.wrapped(reflected ? -shift : shift, count: ring)
        var keyedStart: Int = RingTurns.wrapped(reflected ? -(start - source) - width + 1 : start - source, count: ring)
        if width == 0 { keyedStart = 0 }
        var keyedTarget: Int = target
        if target >= 0 && target < ring {
            keyedTarget = RingTurns.wrapped(reflected ? -(target - source) : target - source, count: ring)
        }
        return [recipe.pinned.contains(chamber) ? 1 : 0, keyedShift, keyedStart, width, keyedTarget]
    }

    /// `list[index]`, or 0 outside the list.
    static func entry(_ list: [Int], _ index: Int) -> Int {
        index >= 0 && index < list.count ? list[index] : 0
    }

    /// The seen-set strings of a catalog entry, as the compilation recorded them: its geometry key, then the
    /// fingerprint of its "cv-key" level at budget 60 (left out when that level is refused).
    static func seenKeys(of entry: VaultCurriculumEntry) -> [String] {
        let keyed: VaultRecipe = Self.recipe(of: entry)
        var result: [String] = [geometryKey(keyed)]
        if let keyLevel = try? Self.level(from: keyed, id: keyID, budget: solveBudget) {
            result.append(keyLevel.fingerprint)
        }
        return result
    }

    // MARK: Ideas

    /// The ideas a level uses (spec §Ideas; see the file header): `hue` always, then `wrap` from `witness`'s turns
    /// replayed from the level's start, `nest`, `pinned`, `pair`, `shade`, `trio` and `crowd` from the level, and
    /// `clash` and `leak` from the witness's contrast judgement.
    ///
    /// Range: any checked level and any witness (a turn the level refuses is skipped). Deterministic. Cost:
    /// O(moves · chambers + chambers²).
    public static func ideas(_ level: ColorVaultsLevel, witness: VaultWitness) -> Set<VaultIdea> {
        var result: Set<VaultIdea> = [.hue]
        var current: VaultSetting = level.startSetting
        for move in witness.moves {
            if move.control >= 0, move.control < current.shifts.count {
                let shift: Int = current.shifts[move.control]
                if (shift == ring - 1 && move.direction == 1) || (shift == 0 && move.direction == -1) {
                    result.insert(.wrap)
                }
            }
            if let next = Field.turned(level, current, move) { current = next }
        }
        let gates: [Int] = level.turnableGates
        var targetCount: Int = 0
        for chamber in 1..<level.chamberCount where level.targets[chamber] != noTarget {
            targetCount += 1
            var above: Int = level.parents[chamber]
            while above > 0 {
                if gates.contains(above) { result.insert(.nest) }
                above = level.parents[above]
            }
        }
        if !level.pinned.isEmpty { result.insert(.pinned) }
        if gates.count >= 2 { result.insert(.pair) }
        if level.targets.contains(darkShown) { result.insert(.shade) }
        if gates.count >= 3 { result.insert(.trio) }
        if targetCount >= crowdTargets { result.insert(.crowd) }
        if let contrast = witness.contrast, case .unmatched(_, let leaks, let clashes) = contrast.reason {
            if !clashes.isEmpty { result.insert(.clash) }
            if !leaks.isEmpty { result.insert(.leak) }
        }
        return result
    }

    /// The band (0 … 4) whose authored levels introduce `idea` (spec §Ideas): band 0 `hue`, `wrap`; band 1 `nest`,
    /// `pinned`; band 2 `pair`, `shade`; band 3 `clash`, `leak`; band 4 `trio`, `crowd`. Deterministic. Cost: O(1).
    static func introduction(of idea: VaultIdea) -> Int {
        switch idea {
        case .hue, .wrap: 0
        case .nest, .pinned: 1
        case .pair, .shade: 2
        case .clash, .leak: 3
        case .trio, .crowd: 4
        }
    }

    /// Whether every idea of `ideas` is introduced in band `band` or earlier (the shared `CurriculumIdeas.isTaught`
    /// with ``introduction(of:)``).
    static func isTaught(_ ideas: Set<VaultIdea>, band: Int) -> Bool {
        CurriculumIdeas.isTaught(ideas, band: band, introduction: { (idea: VaultIdea) -> Int in
            introduction(of: idea)
        })
    }

    // MARK: Compilation

    /// One accepted level before ordering: its settled recipe (with its drawn start), witness, repair rounds, slot
    /// (filler position, or the authored position) and accepted attempt (0 for authored levels).
    struct Accepted: Sendable {
        let recipe: VaultRecipe
        let witness: VaultWitness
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
    ///   ``VaultCurriculumError/exhausted(band:level:rejections:)`` for the later level with `["duplicate": 1]`.
    public static func compile(_ manifest: VaultCurriculumManifest)
        throws(VaultCurriculumError) -> ColorVaultsCurriculum {
        let joined: (entries: [VaultCurriculumEntry], rejections: [String: Int]) =
            try CurriculumBandAssembly.joinBands(
                bandCount: manifest.shapes.count, as: VaultCurriculumError.self,
                band: { (band: Int) throws(VaultCurriculumError)
                    -> (entries: [VaultCurriculumEntry], rejections: [String: Int]) in
                    try Self.compileDetailed(manifest, band: band)
                },
                key: { (entry: VaultCurriculumEntry) -> String in
                    Self.geometryKey(Self.recipe(of: entry))
                },
                position: { (entry: VaultCurriculumEntry) -> (band: Int, level: Int) in
                    (band: entry.band, level: entry.index)
                })
        return ColorVaultsCurriculum(id: manifest.id, seed: manifest.seed, entries: joined.entries,
                                     rejections: joined.rejections)
    }

    /// Compiles band `band` of `manifest`: its 2 authored recipes, then its generated levels sorted by (moves,
    /// fingerprint), with global indices, ids, final budgets, world, tier, slot, attempt, repairs, palette and variety
    /// exactly as in ``compile(_:)``.
    ///
    /// Range: any checked manifest; `band` any `Int` (outside the manifest refused). Deterministic; depends only on the
    /// manifest and `band` (seeds from global level indices). Cost: at most (perBand − 2) · attempts candidates, each
    /// one generation (with its twin test, at most 1,728 settings), up to ``maxRepairs`` + 1 screens (at most 1,728
    /// settings each), one start draw, one acceptance solve (at most 1,885 nodes) and one geometry key, plus the
    /// authored checks, the final builds and one variety plan of the manifest.
    /// - Throws: ``VaultCurriculumError/shape(band:reason:)`` ("band") for a band outside the manifest, or the shared
    ///   filler's shape refusal; ``VaultCurriculumError/manifest(_:)`` ("authored") when the band has fewer than 2
    ///   authored recipes; ``VaultCurriculumError/recipe(index:reason:)`` for an authored recipe whose target has a
    ///   twin ("twin"), that the level refuses (its refused field's reason code), whose target fails or that has a
    ///   second solving setting (the rejection key, "ambiguous"), that fails acceptance (the rejection key), that uses
    ///   an idea introduced after its band ("untaught") or that repeats a key or fingerprint of the band ("duplicate");
    ///   ``VaultCurriculumError/exhausted(band:level:rejections:)`` for a generated level without an accepted attempt,
    ///   with that level's rejection counts.
    public static func compileBand(_ manifest: VaultCurriculumManifest,
                                   band: Int) throws(VaultCurriculumError) -> [VaultCurriculumEntry] {
        try compileDetailed(manifest, band: band).entries
    }

    /// One band's entries and the rejection counts of its generated levels (see the file header for how each generated
    /// candidate is stamped with its slot and attempt).
    static func compileDetailed(
        _ manifest: VaultCurriculumManifest, band: Int
    ) throws(VaultCurriculumError) -> (entries: [VaultCurriculumEntry], rejections: [String: Int]) {
        // The shared assembly refuses the same band index first; the shape is read only after this check.
        guard band >= 0 && band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        let shape: VaultBandShape = manifest.shapes[band]
        let authored: Int = VaultCurriculumManifest.authoredPerBand
        var slot: Int = authored
        var attempt: Int = 0
        let assembled: CurriculumBandAssembled<Accepted> = try CurriculumBandAssembly.assemble(
            band: band, shapeCount: manifest.shapes.count, perBand: VaultCurriculumManifest.perBand,
            authored: authored, authoredCount: manifest.authored.count, attempts: shape.attempts,
            seed: manifest.seed, as: VaultCurriculumError.self,
            check: { (index: Int, seen: inout Set<String>) throws(VaultCurriculumError) -> Accepted in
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
        let entries: [VaultCurriculumEntry] = try finalEntries(manifest, band: band, ordered: assembled.values)
        return (entries: entries, rejections: assembled.rejections)
    }

    /// Compiles the single generated slot `slot` (2 … 19) of band `band` through the shared
    /// `CurriculumBandFiller.fillOne` with the seen set `seen` (the band's authored keys and "cv-key" fingerprints plus
    /// those of the generated entries of earlier slots, ``seenKeys(of:)``), exactly as the band compilation fills it
    /// (research D6).
    ///
    /// The entry is finalized at the slot's filler index band · 20 + slot (id, budget, world, tier, palette and variety
    /// of that index), because its final index depends on the sort of the whole band; ``placed(_:manifest:index:)``
    /// moves it to the index the stored catalog gives it, after which it equals the stored entry. Range: any checked
    /// manifest, any band and slot (outside refused). Deterministic. Cost: at most the shape's attempts candidates (see
    /// ``compileBand(_:band:)``), one final build and one variety plan.
    /// - Throws: ``VaultCurriculumError/shape(band:reason:)`` ("band" for a band outside the manifest, "position" for a
    ///   slot outside 2 … 19); ``VaultCurriculumError/exhausted(band:level:rejections:)`` when no attempt is accepted,
    ///   with the slot's global index and own counts; ``VaultCurriculumError/recipe(index:reason:)`` when the final
    ///   level is refused (never for an accepted candidate).
    public static func compileSlot(_ manifest: VaultCurriculumManifest, band: Int, slot: Int,
                                   seen: Set<String>) throws(VaultCurriculumError) -> VaultCurriculumEntry {
        guard band >= 0 && band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        let perBand: Int = VaultCurriculumManifest.perBand
        guard slot >= VaultCurriculumManifest.authoredPerBand && slot < perBand else {
            throw .shape(band: band, reason: "position")
        }
        let shape: VaultBandShape = manifest.shapes[band]
        let filled: CurriculumSlotFill<Accepted> = try CurriculumBandFiller.fillOne(
            band: band, perBand: perBand, position: slot, attempts: shape.attempts, seed: manifest.seed, seen: seen,
            as: VaultCurriculumError.self,
            candidate: { (random: inout SeededRandom, known: Set<String>) -> Result<CurriculumCandidate<Accepted>,
                                                                                   CurriculumRejection> in
                Self.candidate(shape, band: band, random: &random, seen: known)
            })
        let accepted: Accepted = filled.candidate.value.placed(slot: slot, attempt: filled.attempt)
        return try entry(manifest, band: band, index: band * perBand + slot, accepted: accepted, authored: false,
                         varieties: varieties(manifest))
    }

    /// `entry` moved to catalog index `index` of its band: the level rebuilt with id cv-<index + 1> and the same
    /// budget, world, tier, palette and variety of `index`; every other field kept.
    /// - Throws: ``VaultCurriculumError/shape(band:reason:)`` ("position") for an index outside the entry's band;
    ///   ``VaultCurriculumError/recipe(index:reason:)`` when the level is refused (never for a compiled entry);
    ///   ``VaultCurriculumError/manifest(_:)`` ("variety") when the plan has no such index.
    static func placed(_ entry: VaultCurriculumEntry, manifest: VaultCurriculumManifest,
                       index: Int) throws(VaultCurriculumError) -> VaultCurriculumEntry {
        let perBand: Int = VaultCurriculumManifest.perBand
        guard index >= 0, index / perBand == entry.band else { throw .shape(band: entry.band, reason: "position") }
        let accepted: Accepted = Accepted(
            recipe: recipe(of: entry),
            witness: VaultWitness(target: entry.target, moves: entry.turns, changedEntries: 0,
                                  solutionCount: entry.solutionCount, work: entry.work, contrast: entry.contrast,
                                  certificate: nil, contradictsFlag: false),
            repairs: entry.repairs, slot: entry.slot, attempt: entry.attempt)
        return try Self.entry(manifest, band: entry.band, index: index, accepted: accepted, authored: entry.authored,
                              varieties: varieties(manifest))
    }

    /// Checks one authored recipe (see the file header): the twin test ("twin"), the "cv-key" level at budget 60 (its
    /// reason code), the repair loop with 0 rounds (the target must solve: "targetFails"; a second solving setting:
    /// "ambiguous"), acceptance with moves 1 … 24 and its own slack, its ideas against `band` ("untaught"), and records
    /// its geometry key and fingerprint in `seen` (a known one: "duplicate"). The band shape is never consulted.
    /// Returns the recipe and its witness at its own position in the band, attempt 0, 0 repairs.
    @discardableResult
    static func checkAuthored(_ recipe: VaultRecipe, index: Int, band: Int,
                              seen: inout Set<String>) throws(VaultCurriculumError) -> Accepted {
        if twin(recipe) != nil { throw .recipe(index: index, reason: "twin") }
        let level: ColorVaultsLevel
        do throws(ColorVaultsError) {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            throw .recipe(index: index, reason: error.reasonCode)
        }
        var placedTargets: Int = 0
        for value in recipe.targets where value != noTarget { placedTargets += 1 }
        switch repaired(recipe, mostTargets: placedTargets, dark: false, offset: 0, maxRounds: 0) {
        case .success: break
        case .failure(let rejection): throw .recipe(index: index, reason: rejection.reason)
        }
        let witness: VaultWitness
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
        let position: Int = index - band * VaultCurriculumManifest.authoredPerBand
        return Accepted(recipe: recipe, witness: witness, repairs: 0, slot: position, attempt: 0)
    }

    /// One generation attempt for band `band` (see the file header): generate, the repair offset, repair, start, build,
    /// accept, the move-count check, the idea check and the duplicate check; the candidate (order = moves, fingerprint
    /// of the "cv-key" level at budget 60, key the geometry key; slot and attempt 0, stamped by the caller) or the
    /// rejection key.
    static func candidate(_ shape: VaultBandShape, band: Int, random: inout SeededRandom,
                          seen: Set<String>) -> Result<CurriculumCandidate<Accepted>, CurriculumRejection> {
        let draft: VaultRecipe
        switch generate(shape, random: &random) {
        case .success(let found): draft = found
        case .failure(let rejection): return .failure(rejection)
        }
        let inner: Int = draft.parents.count - 1
        guard inner >= 1 else { return .failure(reject("invalidLevel")) }
        let offset: Int = random.int(0...(inner - 1))
        let fixed: Repaired
        switch repaired(draft, mostTargets: shape.mostTargets, dark: shape.dark, offset: offset) {
        case .success(let found): fixed = found
        case .failure(let rejection): return .failure(rejection)
        }
        let drawn: Int = random.int(shape.moves)
        guard let recipe = started(fixed.recipe, moves: drawn...drawn, random: &random) else {
            return .failure(reject("noCandidate"))
        }
        let level: ColorVaultsLevel
        do {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            return .failure(reject("invalidLevel"))
        }
        let witness: VaultWitness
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

    /// The entries of `band` in final order: global indices, ids cv-001 …, final budgets moves + slack, world, tier,
    /// slot, attempt, repairs, witness fields, palette and variety. The witness found on the "cv-key" level is the
    /// witness of the final level: the solver reads neither the id nor the budget.
    static func finalEntries(
        _ manifest: VaultCurriculumManifest, band: Int, ordered: [Accepted]
    ) throws(VaultCurriculumError) -> [VaultCurriculumEntry] {
        let plan: [LevelVariety] = varieties(manifest)
        var entries: [VaultCurriculumEntry] = []
        for position in 0..<ordered.count {
            let index: Int = band * VaultCurriculumManifest.perBand + position
            entries.append(try entry(manifest, band: band, index: index, accepted: ordered[position],
                                     authored: position < VaultCurriculumManifest.authoredPerBand,
                                     varieties: plan))
        }
        return entries
    }

    /// The catalog entry of `accepted` at catalog index `index` of band `band`.
    static func entry(_ manifest: VaultCurriculumManifest, band: Int, index: Int, accepted: Accepted,
                      authored: Bool, varieties: [LevelVariety]) throws(VaultCurriculumError)
        -> VaultCurriculumEntry {
        let recipe: VaultRecipe = accepted.recipe
        let witness: VaultWitness = accepted.witness
        let level: ColorVaultsLevel
        do throws(ColorVaultsError) {
            level = try Self.level(from: recipe, id: CurriculumText.levelID(prefix: idPrefix, index: index),
                                   budget: witness.moveCount + recipe.slack)
        } catch {
            throw .recipe(index: index, reason: error.reasonCode)
        }
        guard index >= 0, index < varieties.count else { throw .manifest("variety") }
        let world: Int = index / 10 + 1
        return VaultCurriculumEntry(
            index: index, band: band, world: world, tier: world, slot: accepted.slot, attempt: accepted.attempt,
            authored: authored, level: level, target: witness.target, turns: witness.moves,
            moveCount: witness.moveCount, solutionCount: witness.solutionCount, work: witness.work,
            repairs: accepted.repairs, contrast: witness.contrast, idea: recipe.idea, note: recipe.note,
            palette: varieties[index].paletteID, variety: varieties[index].values)
    }

    /// The variety plan of every level of `manifest` (``varietySpec``, its seed, its band count, 20 per band).
    static func varieties(_ manifest: VaultCurriculumManifest) -> [LevelVariety] {
        LevelVarietyPlanner.planCurriculum(varietySpec, seed: manifest.seed, bands: manifest.shapes.count,
                                           perBand: VaultCurriculumManifest.perBand)
    }

    /// `level` with another budget (nil when the budget is refused); the `certifiedImpossible` flag is kept.
    static func rebudgeted(_ level: ColorVaultsLevel, budget: Int) -> ColorVaultsLevel? {
        try? ColorVaultsLevel(version: level.version, id: level.id, parents: level.parents, source: level.source,
                              shifts: level.shifts, filterStarts: level.filterStarts,
                              filterWidths: level.filterWidths, pinned: level.pinned, targets: level.targets,
                              budget: budget, certifiedImpossible: level.certifiedImpossible)
    }

    /// The variety specification of the curriculum: scope "r03-g16", palettes prism, amber, glacier, orchid and ember;
    /// glassSheen 0.85 … 1.15 (faceted glass highlight), poolGlow 0.8 … 1.2 (refracted pool emission), tubePulse
    /// 0.9 … 1.1 (light-tube animation pace).
    static let varietySpec: VarietySpec = {
        do {
            return try VarietySpec(scope: "r03-g16", palettes: ["prism", "amber", "glacier", "orchid", "ember"],
                                   ranges: [VarietyRange(name: "glassSheen", lower: 0.85, upper: 1.15),
                                            VarietyRange(name: "poolGlow", lower: 0.8, upper: 1.2),
                                            VarietyRange(name: "tubePulse", lower: 0.9, upper: 1.1)])
        } catch {
            preconditionFailure("the fixed variety specification is valid: \(error)")
        }
    }()

    /// The rejection of `reason`.
    static func reject(_ reason: String) -> CurriculumRejection {
        CurriculumRejection(reason: reason)
    }
}
