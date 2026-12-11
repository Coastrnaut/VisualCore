// GradientLocksmithCompiler — feature R03-G06-03 T-R03G0603-011 (agent B) (FR-R03G0603-001 … 009, 011, 012;
// SC-R03G0603-001 … 003, 005 … 007; clarifications 2 … 4 and second-pass clarifications 1, 2, 4; research D2, D3,
// D4, D8; plan §Architecture, §Fail-closed and analysis amendment A2; contract
// specs/r03-g06-03-procedural-level-compiler-and-autho/contracts/curriculum.md). The compiler of the Gradient
// Locksmith curriculum: the exact level of a recipe, the constructive seeded generator of a band shape, the uniqueness
// repair, the acceptance checks, the geometry key, the ideas a level uses and the deterministic compilation of a
// manifest (or one band of it) into levels through the shared `CurriculumBandAssembly`. Modelled on Color Alchemy
// Spires' compiler (R03-G05-03).
//
// Generation (research D2), every draw from the given `SeededRandom` in this fixed order. (1) Kinds: the sector count
// S (shape range), the free count and the geared count (shape ranges); the fixed-ring count W − 1 − free − geared must
// lie in the shape's fixed-ring range (else nil); a full Fisher–Yates (`SeededRandom.partialShuffle`) of the kinds
// (free, then geared, then fixed, by count) over wheels 1 … W − 1, wheel 0 fixed; then, for each geared wheel in wheel
// order, a driver drawn uniformly among the wheels 1 ..< w that are not fixed and whose chain depth is below the
// shape's chain limit (none: nil) and a sign (a draw of 0 … 1: 0 gives +1, 1 gives −1). (2) Target: an offset
// 0 … S − 1 per non-fixed wheel in wheel order (fixed wheels 0). (3) Paintings: wheel by wheel, at most 8 draws each;
// a draw paints sector q = 0 … S − 1 with a hue drawn uniformly from 0 … 11 without the previous sector's hue, sector
// 0's hue (for the last sector) and, from wheel 1 on, the hue the inner wheel shows at the target at spoke
// (q + t_w) mod S (the spoke where sector q sits at the target); a periodic draw is drawn again; 8 periodic draws: nil.
// Every seam place of the target thus shows two different hues. (4) Pins: the pin count (shape range), a partial
// Fisher–Yates of that many places among the seam places (seam-major, then spoke) outside fixed–fixed seams; fewer
// places than the shape's least pin count: nil; each pin takes the target's δ (outer − inner hue mod 12, 1 … 11) and
// the pins are sorted by (seam, spoke). (5) Start: at most 64 draws, each a turn −⌊S/2⌋ … ⌊S/2⌋ per free wheel in
// wheel order, until Σ|turn| lies in the shape's moves (else nil); the start is the target displaced by −turn on each
// free wheel, by sign · the driver's displacement on each geared wheel (in wheel order, so chains compose), and 0 on
// fixed wheels, all reduced into 0 … S − 1. Slack is the shape's; idea and note nil.
//
// Repair (research D3, second-pass clarification 2): at most `maxRepairs` rounds, each a solve of the level (id
// "gl-key", budget 60, work budget 1,000,000); while it reports more than one opening setting and a certificate, the
// certificate's first solution (odometer order) other than the target's free offsets is the competitor, and
// `repair(_:competitor:maxPins:)` adds one pin at the first unpinned seam place (seam, then spoke; fixed–fixed seams
// skipped) whose outer − inner hue difference at the competitor's full offsets
// (`GradientLocksmithLock.prefixOffsets`) differs from the target's, with the target's δ; no such place, or the pin
// count at the band's maximum: the recipe as it stands (then rejected as "ambiguous").
//
// Acceptance order (plan §Architecture): the target is a board of the level that the judgement opens ("targetFails");
// `GradientLocksmithSolver.solve` with the 1,000,000 work budget gives "trivial", "unsolvable" or "undecided" unless
// solved; no certificate → "uncertified"; an opening count other than 1 → "ambiguous"; a witness target other than the
// given target → "targetFails"; turns outside the range → "outOfBand"; turns + slack above 60 → "overBudget"; no
// contrast → "noContrast"; `GradientLocksmithReplay.verify` on the level rebuilt with budget min(60, turns + slack)
// false → "unverified" (all after the solve through the shared `CurriculumAcceptance.verdict`). The generator adds
// "noCandidate" and "invalidLevel" (a refused level), the candidate step "untaught" (an idea introduced after the band)
// and "duplicate" (fingerprint or geometry key already in the filler's seen set; plan amendment A2). The level refuses
// a start that already opens, so "trivial" cannot follow; since the target is judged first, "unsolvable" cannot follow;
// a unique level always has a contrast (every single turn from the one opening setting reaches another setting, which
// does not open); all three stay as fail-closed keys.
//
// Geometry key (spec clarification 4): the least, over the S spoke rotations k and the 12 hue shifts c, of
// `CanonicalJSON.fingerprint` of {sectors, wheels: [{hues rotated by k (new[(i + k) mod S] = old[i]) plus c mod 12,
// kind, driver?, sign?}], pins: [{delta, seam, spoke: (spoke + k) mod S}] sorted by (seam, spoke)}; id, budget, starts
// and the flag are left out.
//
// Ideas (spec "Ideas", contract): `onePin` always; `turnBack` a witness turn of direction −1; `twoWheels` at least 2
// free wheels; `outerSeam` a pin on seam ≥ 1; `gearWith` / `gearAgainst` a geared wheel of sign +1 / −1; `fixedRing` a
// fixed wheel other than wheel 0; `chain` a geared wheel whose driver is geared; `bigLock` 6 wheels or S ≥ 11; never
// `practice`. Introduced (band indices 0 … 4 = spec bands 1 … 5): band 0 `onePin`, `turnBack`; band 1 `twoWheels`,
// `outerSeam`; band 2 `gearWith`, `gearAgainst`; band 3 `fixedRing`, `chain`; band 4 `bigLock`, `practice`.
//
// Compilation (clarifications 3, 4; research D4, D8): per band the 2 authored recipes first in written order (checked
// at budget 60 with turns 1 … 60 and their own slack; refused with `recipe(index:reason:)`), then the 18 generated
// levels of `CurriculumBandFiller.fill` inside `CurriculumBandAssembly.assemble`, which also guards the band and the
// authored count (level seed derive(seed, i) for global index i, attempt k seeded with derive(levelSeed, k); sorted by
// (turns, fingerprint of the "gl-key" level at budget 60)); ids gl-001 … gl-100 from the global index
// (`CurriculumText.levelID`); final budget min(60, turns + slack); variety from `LevelVarietyPlanner.planCurriculum`
// over all levels of the manifest, so `compileBand` depends only on the manifest and the band index and `compile`
// equals the concatenation of its bands. Integers only in the rules; no clock, no system random source, no file input.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// The Gradient Locksmith level compiler (see the file header for the rules). Pure and deterministic.
public enum GradientLocksmithCompiler {
    /// The solver work budget per solve: 1,000,000 visited search nodes.
    public static let workBudget: Int = 1_000_000
    /// The most repair rounds per candidate (research D3): 3.
    public static let maxRepairs: Int = 3

    /// The id of the solve and key levels.
    static let keyID: String = "gl-key"
    /// The id prefix of catalog levels.
    static let idPrefix: String = "gl"
    /// The budget levels are solved with before their final budget is known (also the largest budget).
    static let solveBudget: Int = 60
    /// The draws per wheel painting.
    static let paintTries: Int = 8
    /// The draws for a start whose turn count lies in the shape's moves.
    static let startTries: Int = 64

    // MARK: Level of a recipe

    /// The exact level of `recipe` with `id` and `budget`: wheel w painted `paintings[w]`, of kind `kinds[w]`, with
    /// `drivers[w]`, `signs[w]` and start `start[w]`; the pins as given. The target is not read
    /// (``accept(_:target:moves:slack:)`` checks it).
    ///
    /// Range: any recipe; the level's own ranges apply. Deterministic. Cost: one level validation (with one
    /// judgement of the start).
    /// - Throws: ``GradientLocksmithError/wheels(_:)`` with the wheel count when the paintings are not 2 … 6, or
    ///   with the length of the first of kinds, drivers, signs and start whose count differs from the paintings';
    ///   ``GradientLocksmithError/wheel(index:reason:)`` ("hue") for the first hue outside 0 … 11; else the first
    ///   ``GradientLocksmithError`` of the level initializer.
    public static func level(from recipe: LockRecipe, id: String,
                             budget: Int) throws(GradientLocksmithError) -> GradientLocksmithLevel {
        let count: Int = recipe.paintings.count
        guard GradientLocksmithLevel.wheelRange.contains(count) else { throw .wheels(count) }
        guard recipe.kinds.count == count else { throw .wheels(recipe.kinds.count) }
        guard recipe.drivers.count == count else { throw .wheels(recipe.drivers.count) }
        guard recipe.signs.count == count else { throw .wheels(recipe.signs.count) }
        guard recipe.start.count == count else { throw .wheels(recipe.start.count) }
        var wheels: [LockWheel] = []
        wheels.reserveCapacity(count)
        for index in 0..<count {
            var hues: [HueStep] = []
            for value in recipe.paintings[index] {
                guard let hue = HueStep(value) else { throw .wheel(index: index, reason: "hue") }
                hues.append(hue)
            }
            wheels.append(LockWheel(hues: hues, kind: recipe.kinds[index], driver: recipe.drivers[index],
                                    sign: recipe.signs[index], start: recipe.start[index]))
        }
        return try GradientLocksmithLevel(id: id, sectors: recipe.sectors, wheels: wheels, pins: recipe.pins,
                                          budget: budget)
    }

    // MARK: Generation

    /// A random recipe within `shape` (research D2; see the file header), drawing only from `random` in a fixed order;
    /// nil when no candidate fits (a shape outside the level ranges, a fixed-ring count outside the shape, a geared
    /// wheel without an allowed driver, 8 periodic paintings of one wheel, too few seam places for the least pin count
    /// or no start within the shape's moves after 64 draws). A shape outside the level ranges returns nil before any
    /// draw.
    ///
    /// The target shows two different hues at every seam place and every pin carries the target's δ, so the
    /// judgement opens it, and the start is the target turned back along the gear train, so the target is a board of
    /// the level (``accept(_:target:moves:slack:)`` checks both again). Deterministic: the same shape and generator
    /// state give the same recipe and leave the same state. Cost: O(W · 8 · S · 12 + W · S + 64 · W) integer steps, a
    /// few thousand at the limits.
    public static func generate(_ shape: LockBandShape, random: inout SeededRandom) -> LockRecipe? {
        guard fits(shape) else { return nil }
        let wheels: Int = shape.wheels
        // (1) Kinds, drivers and signs.
        let sectors: Int = random.int(shape.sectors)
        let freeCount: Int = random.int(shape.free)
        let gearedCount: Int = random.int(shape.geared)
        let fixedCount: Int = wheels - 1 - freeCount - gearedCount
        guard freeCount >= 1, gearedCount >= 0, fixedCount >= 0, shape.fixedRings.contains(fixedCount) else {
            return nil
        }
        var pool: [WheelKind] = Array(repeating: .free, count: freeCount)
        pool.append(contentsOf: Array(repeating: WheelKind.geared, count: gearedCount))
        pool.append(contentsOf: Array(repeating: WheelKind.fixed, count: fixedCount))
        let kinds: [WheelKind] = [.fixed] + random.partialShuffle(pool, count: pool.count)
        var drivers: [Int?] = Array(repeating: nil, count: wheels)
        var signs: [Int?] = Array(repeating: nil, count: wheels)
        var depths: [Int] = Array(repeating: 0, count: wheels)
        for wheel in 1..<wheels where kinds[wheel] == .geared {
            var options: [Int] = []
            for driver in 1..<wheel where kinds[driver] != .fixed && depths[driver] < shape.chain {
                options.append(driver)
            }
            guard !options.isEmpty else { return nil }
            let driver: Int = options[random.int(0...(options.count - 1))]
            drivers[wheel] = driver
            signs[wheel] = random.int(0...1) == 0 ? 1 : -1
            depths[wheel] = depths[driver] + 1
        }
        // (2) Target.
        var target: [Int] = []
        for wheel in 0..<wheels { target.append(kinds[wheel] == .fixed ? 0 : random.int(0...(sectors - 1))) }
        // (3) Paintings.
        var paintings: [[Int]] = []
        for wheel in 0..<wheels {
            guard let painting = drawPainting(sectors: sectors, wheel: wheel, target: target, inner: paintings.last,
                                              random: &random) else { return nil }
            paintings.append(painting)
        }
        // (4) Pins.
        var places: [(seam: Int, spoke: Int)] = []
        for seam in 0..<(wheels - 1) where !(kinds[seam] == .fixed && kinds[seam + 1] == .fixed) {
            for spoke in 0..<sectors { places.append((seam: seam, spoke: spoke)) }
        }
        let pinCount: Int = random.int(shape.pins)
        let chosen: [(seam: Int, spoke: Int)] = random.partialShuffle(places, count: pinCount)
        guard chosen.count >= shape.pins.lowerBound, chosen.count >= 1 else { return nil }
        var pins: [LockPin] = []
        for place in chosen {
            let delta: Int = difference(paintings, sectors: sectors, offsets: target, seam: place.seam,
                                        spoke: place.spoke)
            pins.append(LockPin(seam: place.seam, spoke: place.spoke, delta: delta))
        }
        pins.sort(by: pinOrder)
        // (5) Start.
        guard let start = drawStart(shape, sectors: sectors, kinds: kinds, drivers: drivers, signs: signs,
                                    target: target, random: &random) else { return nil }
        return LockRecipe(sectors: sectors, paintings: paintings, kinds: kinds, drivers: drivers, signs: signs,
                          target: target, pins: pins, start: start, slack: shape.slack, idea: nil, note: nil)
    }

    // MARK: Repair

    /// `recipe` with one more pin that its target keeps and `competitor` breaks (research D3; see the file header):
    /// the first unpinned seam place, by (seam, spoke) outside fixed–fixed seams, where the outer − inner hue
    /// difference at the competitor's full offsets differs from the target's, pinned with the target's δ. Nil when the
    /// recipe already holds `maxPins` pins (or 60), its level (id "gl-key", budget 60) is refused, the competitor does
    /// not hold one offset per free wheel, the target does not hold one offset per wheel, or no place fits (for
    /// example a competitor equal to the target).
    ///
    /// `competitor` holds the free-wheel offsets in wheel order (a certificate solution); its full offsets are
    /// `GradientLocksmithLock.prefixOffsets(level, free: competitor)`. The target still opens the changed recipe (the
    /// pin carries its δ) and the competitor no longer does (the pin fails there). Deterministic (no random source).
    /// Cost: one level validation plus O(W · S) shown hues.
    public static func repair(_ recipe: LockRecipe, competitor: [Int], maxPins: Int) -> LockRecipe? {
        guard recipe.pins.count < maxPins, recipe.pins.count < GradientLocksmithLevel.pinRange.upperBound else {
            return nil
        }
        let level: GradientLocksmithLevel
        do {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            return nil
        }
        let wheels: Int = level.wheels.count
        guard competitor.count == level.freeWheels.count, recipe.target.count == wheels else { return nil }
        let rival: LockOffsets = GradientLocksmithLock.prefixOffsets(level, free: competitor).offsets
        let goal: LockOffsets = LockOffsets(wheels: recipe.target)
        var pinned: Set<Int> = []
        for pin in recipe.pins { pinned.insert(pin.seam * level.sectors + pin.spoke) }
        for seam in 0..<(wheels - 1) where !(recipe.kinds[seam] == .fixed && recipe.kinds[seam + 1] == .fixed) {
            for spoke in 0..<level.sectors where !pinned.contains(seam * level.sectors + spoke) {
                let want: Int = shownDifference(level, offsets: goal, seam: seam, spoke: spoke)
                let got: Int = shownDifference(level, offsets: rival, seam: seam, spoke: spoke)
                guard want != got, want != 0 else { continue }
                var pins: [LockPin] = recipe.pins
                pins.append(LockPin(seam: seam, spoke: spoke, delta: want))
                pins.sort(by: pinOrder)
                return replacing(recipe, pins: pins)
            }
        }
        return nil
    }

    /// `recipe` after at most ``maxRepairs`` rounds of ``repair(_:competitor:maxPins:)`` (research D3): each round
    /// solves the "gl-key" level at budget 60 and, while it is solved with more than one opening setting and a
    /// certificate, repairs against the certificate's first solution other than the target's free offsets. Returns the
    /// recipe as it stands when its level is refused, unsolved, undecided, unique, uncertified, or when no pin fits.
    ///
    /// Deterministic. Cost: at most ``maxRepairs`` level validations and solves within ``workBudget`` plus one pass
    /// over each certificate's solutions.
    static func repairRounds(_ recipe: LockRecipe, maxPins: Int) -> LockRecipe {
        var current: LockRecipe = recipe
        for _ in 0..<maxRepairs {
            guard let rival = competitor(current),
                  let next = repair(current, competitor: rival, maxPins: maxPins) else { return current }
            current = next
        }
        return current
    }

    /// The certificate's first solution (odometer order) other than the recipe target's free offsets; nil when the
    /// level is refused, not solved with more than one opening setting, without a certificate, or when the target
    /// does not hold one offset per wheel.
    static func competitor(_ recipe: LockRecipe) -> [Int]? {
        let level: GradientLocksmithLevel
        do {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            return nil
        }
        guard recipe.target.count == level.wheels.count else { return nil }
        let result: LockSolverResult
        do {
            result = try GradientLocksmithSolver.solve(level, start: nil, budget: workBudget)
        } catch {
            return nil
        }
        let witness: LockWitness
        switch result {
        case .solved(let found), .trivial(let found): witness = found
        case .unsolvable, .undecided: return nil
        }
        guard witness.openingSettings > 1, let certificate = witness.certificate else { return nil }
        var goal: [Int] = []
        for wheel in level.freeWheels { goal.append(recipe.target[wheel]) }
        for solution in certificate.solutions where solution != goal { return solution }
        return nil
    }

    // MARK: Acceptance

    /// The acceptance checks of a candidate level in order (see the file header): the accepted witness, or the
    /// rejection with its key ("targetFails", "trivial", "unsolvable", "undecided", "uncertified", "ambiguous",
    /// "outOfBand", "overBudget", "noContrast" or "unverified"). The checks after the solve are the shared
    /// `CurriculumAcceptance.verdict` with every check (certificate and witness target included) and the rebudgeted
    /// replay as its last one. The idea and duplicate checks need the band and the compilation's history and are
    /// made by the band filler's candidate step.
    ///
    /// Range: any checked level; `target` any offsets (not a board of the level, or not opened, is "targetFails");
    /// `moves` any range; `slack` any integer. Deterministic. Cost: one judgement, one solve within ``workBudget``
    /// (with its contrast judgements), one level validation and one replay.
    public static func accept(_ level: GradientLocksmithLevel, target: LockOffsets, moves: ClosedRange<Int>,
                              slack: Int) -> Result<LockWitness, CurriculumRejection> {
        let puzzle: GradientLocksmithPuzzle = GradientLocksmithPuzzle(level: level)
        guard puzzle.isBoard(target), puzzle.isSolved(target) else {
            return .failure(CurriculumRejection(reason: "targetFails"))
        }
        let result: LockSolverResult
        do {
            result = try GradientLocksmithSolver.solve(level, start: nil, budget: workBudget)
        } catch {
            return .failure(CurriculumRejection(reason: "undecided"))
        }
        let kind: CurriculumSolveKind
        let found: LockWitness?
        switch result {
        case .trivial: kind = .trivial; found = nil
        case .unsolvable: kind = .unsolvable; found = nil
        case .undecided: kind = .undecided; found = nil
        case .solved(let solved): kind = .solved; found = solved
        }
        // The verdict reads no field but `kind` unless the kind is `solved`, so the neutral values of an unsolved
        // result are never judged.
        let summary: CurriculumSolveSummary = CurriculumSolveSummary(
            kind: kind, certified: found.map { $0.certificate != nil }, unique: found?.openingSettings == 1,
            targetMatches: found.map { $0.target == target }, moveCount: found?.turnCount ?? 0,
            hasContrast: found?.contrast != nil)
        let rejection: CurriculumRejection? = CurriculumAcceptance.verdict(
            summary, moves: moves, slack: slack, largestBudget: solveBudget,
            replays: {
                guard let witness = found,
                      let finalLevel = rebudgeted(level, budget: min(solveBudget, witness.turnCount + slack)) else {
                    return false
                }
                return GradientLocksmithReplay.verify(finalLevel, witness: witness)
            })
        if let rejection { return .failure(rejection) }
        // Unreachable: the verdict accepts only a solved summary, which has a witness; fail closed all the same.
        guard let witness = found else { return .failure(CurriculumRejection(reason: "undecided")) }
        return .success(witness)
    }

    // MARK: Geometry key

    /// The geometry key of `level` (spec clarification 4; see the file header): the least `CanonicalJSON.fingerprint`
    /// over the S spoke rotations and the 12 hue shifts of the lock without id, budget, starts or flag. Levels that
    /// differ only in id, budget and starts, or by turning every painting and pin together, or by one hue shift of
    /// every sector, share it.
    ///
    /// Deterministic (64 lowercase hex characters). Cost: 12 · S encodings and hashes of at most 72 hues and 60 pins.
    public static func geometryKey(_ level: GradientLocksmithLevel) -> String {
        let sectors: Int = level.sectors
        var least: String? = nil
        for turn in 0..<sectors {
            for shift in 0..<HueStep.count {
                var wheels: [KeyWheel] = []
                for wheel in level.wheels {
                    var hues: [Int] = Array(repeating: 0, count: sectors)
                    for index in 0..<min(sectors, wheel.hues.count) {
                        hues[(index + turn) % sectors] = (wheel.hues[index].rawValue + shift) % HueStep.count
                    }
                    wheels.append(KeyWheel(hues: hues, kind: wheel.kind.rawValue, driver: wheel.driver,
                                           sign: wheel.sign))
                }
                var pins: [LockPin] = []
                for pin in level.pins {
                    pins.append(LockPin(seam: pin.seam, spoke: (pin.spoke + turn) % sectors, delta: pin.delta))
                }
                pins.sort(by: pinOrder)
                let text: String = CanonicalJSON.fingerprint(KeyLock(sectors: sectors, wheels: wheels, pins: pins))
                if let current = least, current <= text { continue }
                least = text
            }
        }
        return least ?? ""
    }

    /// A wheel of the geometry key: hues, kind and, for a geared wheel only, driver and sign (nil values omitted).
    struct KeyWheel: Encodable {
        let hues: [Int]
        let kind: String
        let driver: Int?
        let sign: Int?
    }

    /// The lock of the geometry key: sectors, wheels and pins.
    struct KeyLock: Encodable {
        let sectors: Int
        let wheels: [KeyWheel]
        let pins: [LockPin]
    }

    // MARK: Ideas

    /// The ideas a level and its witness use (spec "Ideas"; see the file header): `onePin` always; `turnBack`,
    /// `twoWheels`, `outerSeam`, `gearWith`, `gearAgainst`, `fixedRing`, `chain` and `bigLock` by their rules; never
    /// `practice`.
    ///
    /// Deterministic. Cost: O(W + pins + turns).
    public static func ideas(_ level: GradientLocksmithLevel, witness: LockWitness) -> Set<LockIdea> {
        var result: Set<LockIdea> = [.onePin]
        for move in witness.turns where move.direction == -1 { result.insert(.turnBack) }
        if level.freeWheels.count >= 2 { result.insert(.twoWheels) }
        for pin in level.pins where pin.seam >= 1 { result.insert(.outerSeam) }
        for index in 0..<level.wheels.count {
            let wheel: LockWheel = level.wheels[index]
            switch wheel.kind {
            case .geared:
                result.insert(wheel.sign == -1 ? .gearAgainst : .gearWith)
                if let driver = wheel.driver, driver >= 0, driver < level.wheels.count,
                   level.wheels[driver].kind == .geared {
                    result.insert(.chain)
                }
            case .fixed:
                if index > 0 { result.insert(.fixedRing) }
            case .free:
                break
            }
        }
        if level.wheels.count == 6 || level.sectors >= 11 { result.insert(.bigLock) }
        return result
    }

    /// The band (0 … 4) whose authored levels introduce `idea` (spec "Ideas"): band 0 `onePin`, `turnBack`; band 1
    /// `twoWheels`, `outerSeam`; band 2 `gearWith`, `gearAgainst`; band 3 `fixedRing`, `chain`; band 4 `bigLock`,
    /// `practice`. Deterministic. Cost: O(1).
    static func introduction(of idea: LockIdea) -> Int {
        switch idea {
        case .onePin, .turnBack: 0
        case .twoWheels, .outerSeam: 1
        case .gearWith, .gearAgainst: 2
        case .fixedRing, .chain: 3
        case .bigLock, .practice: 4
        }
    }

    /// Whether every idea of `ideas` is introduced in band `band` or earlier.
    static func isTaught(_ ideas: Set<LockIdea>, band: Int) -> Bool {
        for idea in ideas where introduction(of: idea) > band { return false }
        return true
    }

    // MARK: Compilation

    /// One accepted level before ordering: its recipe (with any repairs) and witness.
    struct Accepted: Sendable {
        let recipe: LockRecipe
        let witness: LockWitness
    }

    /// Compiles `manifest` into its curriculum: the concatenation of ``compileBand(_:band:)`` for every band, the
    /// summed rejection counts, and a final check that no geometry key repeats across bands.
    ///
    /// Deterministic: a pure function of the manifest (no clock, no system random source, no file input). Cost: the
    /// sum of the band compilations plus one key per level.
    /// - Throws: the first band's error (see ``compileBand(_:band:)``); a geometry key that repeats across bands gives
    ///   ``LockCurriculumError/exhausted(band:level:rejections:)`` for the later level with `["duplicate": 1]`.
    public static func compile(_ manifest: LockCurriculumManifest) throws(LockCurriculumError) -> LockCurriculum {
        var entries: [LockCurriculumEntry] = []
        var totals: [String: Int] = [:]
        for band in 0..<manifest.shapes.count {
            let part: (entries: [LockCurriculumEntry], rejections: [String: Int]) =
                try compileDetailed(manifest, band: band)
            entries.append(contentsOf: part.entries)
            for (reason, count) in part.rejections { totals[reason, default: 0] += count }
        }
        var seen: Set<String> = []
        for entry in entries {
            guard seen.insert(geometryKey(entry.level)).inserted else {
                throw .exhausted(band: entry.band, level: entry.index, rejections: ["duplicate": 1])
            }
        }
        return LockCurriculum(id: manifest.id, seed: manifest.seed, entries: entries, rejections: totals)
    }

    /// Compiles band `band` of `manifest`: its 2 authored recipes, then its generated levels sorted by (turns,
    /// fingerprint), with global indices, ids, final budgets and variety exactly as in ``compile(_:)``.
    ///
    /// Deterministic; depends only on the manifest and `band` (seeds from global level indices). Cost: at most
    /// (perBand − 2) · attempts candidates, each one generation, up to two level builds, up to ``maxRepairs`` repair
    /// solves and one acceptance, plus the authored checks, the final builds and one variety plan of the manifest.
    /// - Throws: ``LockCurriculumError/shape(band:reason:)`` ("band") for a band outside the manifest, or the shared
    ///   filler's shape refusal; ``LockCurriculumError/manifest(_:)`` ("authored") when the band has fewer than 2
    ///   authored recipes; ``LockCurriculumError/recipe(index:reason:)`` for an authored recipe the level refuses (its
    ///   refused field's reason code), that fails acceptance (the rejection key) or that repeats a key or fingerprint
    ///   of the band ("duplicate"); ``LockCurriculumError/exhausted(band:level:rejections:)`` for a generated level
    ///   without an accepted attempt, with that level's rejection counts (the shared filler's refusal, same values).
    public static func compileBand(_ manifest: LockCurriculumManifest,
                                   band: Int) throws(LockCurriculumError) -> [LockCurriculumEntry] {
        try compileDetailed(manifest, band: band).entries
    }

    /// One band's entries and the rejection counts of its generated levels.
    static func compileDetailed(
        _ manifest: LockCurriculumManifest, band: Int
    ) throws(LockCurriculumError) -> (entries: [LockCurriculumEntry], rejections: [String: Int]) {
        let shapes: [LockBandShape] = manifest.shapes
        // The band guard is CurriculumBandAssembly's; read attempts only for a band inside the manifest.
        let attempts: Int = band >= 0 && band < shapes.count ? shapes[band].attempts : 1
        let assembled: CurriculumBandAssembled<Accepted> = try CurriculumBandAssembly.assemble(
            band: band, shapeCount: shapes.count, perBand: LockCurriculumManifest.perBand,
            authored: LockCurriculumManifest.authoredPerBand, authoredCount: manifest.authored.count,
            attempts: attempts, seed: manifest.seed, as: LockCurriculumError.self
        ) { (index: Int, seen: inout Set<String>) throws(LockCurriculumError) -> Accepted in
            let recipe: LockRecipe = manifest.authored[index]
            let witness: LockWitness = try Self.checkAuthored(recipe, index: index, seen: &seen)
            return Accepted(recipe: recipe, witness: witness)
        } candidate: { (random: inout SeededRandom, known: Set<String>) -> Result<CurriculumCandidate<Accepted>,
                                                                                  CurriculumRejection> in
            Self.candidate(shapes[band], band: band, random: &random, seen: known)
        }
        let entries: [LockCurriculumEntry] = try finalEntries(manifest, band: band, ordered: assembled.values)
        return (entries: entries, rejections: assembled.rejections)
    }

    /// Checks one authored recipe at budget 60 with turns 1 … 60 and its own slack, and records its key and
    /// fingerprint.
    private static func checkAuthored(_ recipe: LockRecipe, index: Int,
                                      seen: inout Set<String>) throws(LockCurriculumError) -> LockWitness {
        let level: GradientLocksmithLevel
        do throws(GradientLocksmithError) {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            throw .recipe(index: index, reason: error.reasonCode)
        }
        let witness: LockWitness
        switch accept(level, target: LockOffsets(wheels: recipe.target), moves: 1...solveBudget,
                      slack: recipe.slack) {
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

    /// One generation attempt for band `band`: generate, build, repair, rebuild, accept, the idea check and the
    /// duplicate check; the candidate (order = turns, fingerprint and key of the "gl-key" level at budget 60) or the
    /// rejection key.
    static func candidate(_ shape: LockBandShape, band: Int, random: inout SeededRandom,
                          seen: Set<String>) -> Result<CurriculumCandidate<Accepted>, CurriculumRejection> {
        guard let recipe = generate(shape, random: &random) else {
            return .failure(CurriculumRejection(reason: "noCandidate"))
        }
        do {
            _ = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            return .failure(CurriculumRejection(reason: "invalidLevel"))
        }
        let repaired: LockRecipe = repairRounds(recipe, maxPins: shape.pins.upperBound)
        let level: GradientLocksmithLevel
        do {
            level = try Self.level(from: repaired, id: keyID, budget: solveBudget)
        } catch {
            return .failure(CurriculumRejection(reason: "invalidLevel"))
        }
        let witness: LockWitness
        switch accept(level, target: LockOffsets(wheels: repaired.target), moves: shape.moves,
                      slack: repaired.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): return .failure(rejection)
        }
        guard isTaught(ideas(level, witness: witness), band: band) else {
            return .failure(CurriculumRejection(reason: "untaught"))
        }
        let key: String = geometryKey(level)
        let fingerprint: String = level.fingerprint
        guard !seen.contains(key), !seen.contains(fingerprint) else {
            return .failure(CurriculumRejection(reason: "duplicate"))
        }
        return .success(CurriculumCandidate(value: Accepted(recipe: repaired, witness: witness),
                                            order: witness.turnCount, fingerprint: fingerprint, key: key))
    }

    /// The entries of `band` in final order: global indices, ids gl-001 …, final budgets, witness fields and variety.
    private static func finalEntries(_ manifest: LockCurriculumManifest, band: Int,
                                     ordered: [Accepted]) throws(LockCurriculumError) -> [LockCurriculumEntry] {
        let perBand: Int = LockCurriculumManifest.perBand
        let varieties: [LevelVariety] = LevelVarietyPlanner.planCurriculum(varietySpec, seed: manifest.seed,
                                                                           bands: manifest.shapes.count,
                                                                           perBand: perBand)
        var entries: [LockCurriculumEntry] = []
        for position in 0..<ordered.count {
            let index: Int = band * perBand + position
            let recipe: LockRecipe = ordered[position].recipe
            let witness: LockWitness = ordered[position].witness
            let budget: Int = min(solveBudget, witness.turnCount + recipe.slack)
            let level: GradientLocksmithLevel
            do throws(GradientLocksmithError) {
                level = try Self.level(from: recipe, id: CurriculumText.levelID(prefix: idPrefix, index: index),
                                       budget: budget)
            } catch {
                throw .recipe(index: index, reason: error.reasonCode)
            }
            guard index < varieties.count else { throw .manifest("variety") }
            entries.append(LockCurriculumEntry(
                index: index, band: band, level: level, target: witness.target, turns: witness.turns,
                turnCount: witness.turnCount, changedWheels: witness.changedWheels,
                openingSettings: witness.openingSettings, contrast: witness.contrast, idea: recipe.idea,
                note: recipe.note, palette: varieties[index].paletteID, variety: varieties[index].values))
        }
        return entries
    }

    /// The variety specification of the curriculum (research D8): scope "r03-g06", palettes iris, opal, aurora, nacre
    /// and corona, glow 0.6 … 1.0, hueShift −0.08 … 0.08, ringScale 0.85 … 1.15.
    static var varietySpec: VarietySpec {
        do {
            return try VarietySpec(scope: "r03-g06", palettes: ["iris", "opal", "aurora", "nacre", "corona"],
                                   ranges: [VarietyRange(name: "glow", lower: 0.6, upper: 1.0),
                                            VarietyRange(name: "hueShift", lower: -0.08, upper: 0.08),
                                            VarietyRange(name: "ringScale", lower: 0.85, upper: 1.15)])
        } catch {
            preconditionFailure("the fixed variety specification is valid: \(error)")
        }
    }

    // MARK: Level helpers

    /// `level` with another budget (nil when the budget is refused).
    private static func rebudgeted(_ level: GradientLocksmithLevel, budget: Int) -> GradientLocksmithLevel? {
        try? GradientLocksmithLevel(id: level.id, sectors: level.sectors, wheels: level.wheels, pins: level.pins,
                                    budget: budget, certifiedImpossible: level.certifiedImpossible)
    }

    /// `recipe` with `pins` in place of its own.
    private static func replacing(_ recipe: LockRecipe, pins: [LockPin]) -> LockRecipe {
        LockRecipe(sectors: recipe.sectors, paintings: recipe.paintings, kinds: recipe.kinds,
                   drivers: recipe.drivers, signs: recipe.signs, target: recipe.target, pins: pins,
                   start: recipe.start, slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }

    /// The outer − inner hue difference (0 … 11) the level shows at seam place (`seam`, `spoke`) under `offsets`.
    static func shownDifference(_ level: GradientLocksmithLevel, offsets: LockOffsets, seam: Int,
                                spoke: Int) -> Int {
        let inner: Int = GradientLocksmithLock.shown(level, offsets: offsets, wheel: seam, spoke: spoke).rawValue
        let outer: Int = GradientLocksmithLock.shown(level, offsets: offsets, wheel: seam + 1, spoke: spoke).rawValue
        return ((outer - inner) % HueStep.count + HueStep.count) % HueStep.count
    }

    /// The order of pins: seam, then spoke.
    static func pinOrder(_ a: LockPin, _ b: LockPin) -> Bool {
        a.seam != b.seam ? a.seam < b.seam : a.spoke < b.spoke
    }

    // MARK: Generation helpers

    /// Whether `shape` can give a checked level at all: sectors within 3 … 12, wheels 2 … 6, at least one free wheel
    /// possible, non-negative geared, chain and fixed-ring counts, pins within 1 … 60 and moves at least 1.
    static func fits(_ shape: LockBandShape) -> Bool {
        CurriculumText.isWithin(shape.sectors, GradientLocksmithLevel.sectorRange)
            && GradientLocksmithLevel.wheelRange.contains(shape.wheels)
            && shape.free.upperBound >= 1 && shape.free.lowerBound >= 0
            && shape.geared.lowerBound >= 0 && shape.chain >= 0 && shape.fixedRings.lowerBound >= 0
            && CurriculumText.isWithin(shape.pins, GradientLocksmithLevel.pinRange)
            && shape.moves.lowerBound >= 1
    }

    /// The hue painting `paintings[wheel]` shows at `spoke` under `offsets` (the shown-hue rule
    /// `hues[w][(p − r_w) mod S]`), as a raw value.
    static func shownHue(_ paintings: [[Int]], sectors: Int, offsets: [Int], wheel: Int, spoke: Int) -> Int {
        let sector: Int = ((spoke - offsets[wheel]) % sectors + sectors) % sectors
        return paintings[wheel][sector]
    }

    /// The outer − inner hue difference (0 … 11) of `paintings` at seam place (`seam`, `spoke`) under `offsets`.
    static func difference(_ paintings: [[Int]], sectors: Int, offsets: [Int], seam: Int, spoke: Int) -> Int {
        let inner: Int = shownHue(paintings, sectors: sectors, offsets: offsets, wheel: seam, spoke: spoke)
        let outer: Int = shownHue(paintings, sectors: sectors, offsets: offsets, wheel: seam + 1, spoke: spoke)
        return ((outer - inner) % HueStep.count + HueStep.count) % HueStep.count
    }

    /// Whether some turn of 1 … S − 1 maps `hues` onto itself.
    static func isPeriodic(_ hues: [Int]) -> Bool {
        let count: Int = hues.count
        for turn in 1..<max(count, 1) {
            var same: Bool = true
            for index in 0..<count where hues[index] != hues[(index + turn) % count] {
                same = false
                break
            }
            if same { return true }
        }
        return false
    }

    /// At most 8 draws of the painting of `wheel` (step 3 of the file header): neighbouring sectors different
    /// (cyclically) and, from wheel 1 on, each sector's hue different from the hue `inner` shows at the target at the
    /// spoke where the sector sits; the first aperiodic draw, or nil.
    private static func drawPainting(sectors: Int, wheel: Int, target: [Int], inner: [Int]?,
                                     random: inout SeededRandom) -> [Int]? {
        for _ in 0..<paintTries {
            var hues: [Int] = []
            for sector in 0..<sectors {
                var excluded: [Int] = []
                if sector > 0 { excluded.append(hues[sector - 1]) }
                if sector == sectors - 1 { excluded.append(hues[0]) }
                if let below = inner, wheel > 0 {
                    let spoke: Int = (sector + target[wheel]) % sectors
                    let innerSector: Int = ((spoke - target[wheel - 1]) % sectors + sectors) % sectors
                    excluded.append(below[innerSector])
                }
                var allowed: [Int] = []
                for hue in 0..<HueStep.count where !excluded.contains(hue) { allowed.append(hue) }
                hues.append(allowed[random.int(0...(allowed.count - 1))])
            }
            if !isPeriodic(hues) { return hues }
        }
        return nil
    }

    /// Up to 64 start draws (step 5 of the file header): the target turned back by the first drawn free-wheel turns
    /// whose Σ|turn| lies in the shape's moves, geared wheels following their drivers; nil otherwise.
    private static func drawStart(_ shape: LockBandShape, sectors: Int, kinds: [WheelKind], drivers: [Int?],
                                  signs: [Int?], target: [Int], random: inout SeededRandom) -> [Int]? {
        let half: Int = sectors / 2
        for _ in 0..<startTries {
            var displacement: [Int] = Array(repeating: 0, count: kinds.count)
            var total: Int = 0
            for wheel in 0..<kinds.count where kinds[wheel] == .free {
                let turn: Int = random.int((-half)...half)
                displacement[wheel] = -turn
                total += abs(turn)
            }
            guard shape.moves.contains(total) else { continue }
            for wheel in 0..<kinds.count where kinds[wheel] == .geared {
                displacement[wheel] = (signs[wheel] ?? 1) * displacement[drivers[wheel] ?? 0]
            }
            var start: [Int] = []
            for wheel in 0..<kinds.count {
                let moved: Int = ((target[wheel] + displacement[wheel]) % sectors + sectors) % sectors
                start.append(kinds[wheel] == .fixed ? 0 : moved)
            }
            return start
        }
        return nil
    }
}
