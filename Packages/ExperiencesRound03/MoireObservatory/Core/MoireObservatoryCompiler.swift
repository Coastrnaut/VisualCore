// MoireObservatoryCompiler — feature R03-G22-03 T-R03G2203-012, -013, -015 and -017 (agent C) (FR-R03G2203-001, -002,
// -004, -005, -007 … -009, -011, -012; research D1 … D5, D7, D11, D12; contract
// specs/r03-g22-03-procedural-level-compiler-and-autho/contracts/compiler.md). The compiler of the Moire Observatory
// curriculum: the seeded draft of a hidden setting, the enumeration of the revealing settings, the separating repair
// through the shared `CurriculumRepair.repaired`, the start through the shared `CurriculumDraw.start`, the acceptance
// through the R03-G22-02 solver and the shared `CurriculumAcceptance.accept`, the idea gate, the geometry key over the
// eight sky symmetries and the deterministic compilation of a manifest (one band, or one slot of a band) through the
// shared `CurriculumBandAssembly` and `CurriculumBandFiller`. Every game-free step is the shared VisualCore one; the
// draft, the repair rule, the ideas and the key's image layout are game rules and stay here.
//
// Draft (research D3, the normative draw order; every draw is `SeededRandom.int(_:)` over an inclusive range, also for
// a range of one value): 1 width, height; 2 one period per layer; 3 one index over the lexicographic combinations of
// the pre-locked layers; 4 per layer in index order its hidden rotation, a free layer from its period's unaliased
// rotations ascending, a pre-locked layer from 0 … 7; 5 the anchor x, then y, each offset then lighting the anchor (no
// draw); 6 no draw: more hidden stars than the most targets plus the most allowance `strays`, fewer than the least
// targets `sparse`; 7 the target count, then the targets one at a time among the remaining stars in row-major order,
// the allowance the stars left over; 8 the veil count 0 … min(2, most forbidden), then the veils one at a time among
// the remaining dark points in row-major order. The start then draws one shift per free dial and try. Nothing else
// draws.
//
// Repair (research D5): while more than one setting reveals, the competitor is the first revealing setting other than
// the hidden one. Among the separators, a hidden stray the competitor does not light becomes a target (while the
// targets are below the band's most; the allowance drops by one) or a competitor star the hidden setting does not light
// becomes forbidden (while the forbidden points are below the band's most): the one leaving the fewest revealing
// settings, on a tie a target before a forbidden point, then the lowest row-major point. Without a separator the lowest
// free layer where the competitor differs is locked (while the locks are below the band's most and 2 layers are free);
// else `ambiguous`, as after 16 rounds.
//
// Candidate: draft (`strays`, `sparse`), repair (`ambiguous`), start (`outOfBand`), the "mo-key" level (`invalidLevel`,
// a guard), then `finish`: the pre-check (`outOfBand`), the solve and the shared acceptance, the idea gate (`untaught`)
// and the key or fingerprint already seen (`duplicate`), in that order.
//
// Compilation: per band the 2 authored recipes (one candidate each at derive(derive(S, 1000 + i), k)), then the 18
// generated levels of the shared filler (level seed derive(S, 20 · band + position), attempt seed derive(levelSeed, k))
// sorted by (moves, "mo-key" fingerprint); ids mo-001 … mo-100; budget moves + slack; world index / 10 + 1, tier =
// world; palette and variety from `LevelVarietyPlanner` (scope "r03-g22"). Integers only in the rules; no clock, no
// system random source, no file input.
import VisualCoreMath
import VisualCoreSimulation

/// The Moire Observatory level compiler (see the file header for the rules). A namespace without state: every member is
/// pure and deterministic; the costs are given per member.
public enum MoireObservatoryCompiler {
    typealias Manifest = MoireObservatoryCurriculumManifest

    /// The most repair rounds of a generated candidate (the shared repair's `maxRounds`).
    ///
    /// Range: always 16. Cost: O(1). Deterministic.
    public static let maxRepairs: Int = 16
    /// The most start draws of a candidate (the shared start's `tries`).
    ///
    /// Range: always 32. Cost: O(1). Deterministic.
    public static let startTries: Int = 32
    /// The largest shift of a dial away from its hidden value in a start draw.
    ///
    /// Range: always 1. Cost: O(1). Deterministic.
    public static let halfWidth: Int = 1
    /// The most forbidden points a draft draws (its veils number 0 … min(2, the band's most forbidden points)).
    ///
    /// Range: always 2. Cost: O(1). Deterministic.
    public static let mostVeils: Int = 2
    /// The solver work budget of an acceptance: `MoireObservatorySolver.defaultBudget`.
    ///
    /// Range: always 40,000 visited search nodes, above the whole tree of any valid level. Cost: O(1). Deterministic.
    public static let workBudget: Int = MoireObservatorySolver.defaultBudget

    /// The layer count from which a level uses `trio`: 3.
    static let trioLayers: Int = 3
    /// The side from which a level uses `wide`: 9 points.
    static let wideSide: Int = 9
    /// The period from which a level uses `fine`: 5.
    static let finePeriod: Int = 5
    /// The layer count from which a level uses `quartet`: 4.
    static let quartetLayers: Int = 4
    /// The target count from which a level uses `cluster`: 5.
    static let clusterTargets: Int = 5
    /// The base index of the authored search seeds: 1,000 (recipe i searches derive(derive(S, 1000 + i), k)).
    static let authoredSeedBase: UInt64 = 1_000

    // MARK: Public rules

    /// The rotations of `period` that no other rotation aliases, ascending: the hidden pool of a free layer. Two
    /// rotations alias when one normal is a unit multiple of the other modulo the period; they then light the same
    /// point sets at matching offsets on every sky.
    ///
    /// Range: 2 gives [], 3 gives [0, 4], 4 and 5 give [0, 2, 4, 6], 6 gives 0 … 7; a period below 1 gives []. Cost:
    /// O(56 · period²). Deterministic.
    public static func unaliasedRotations(period: Int) -> [Int] {
        guard period >= 1 else { return [] }
        var result: [Int] = []
        for rotation in 0..<MoireObservatoryLevel.rotationCount {
            var alone: Bool = true
            for other in 0..<MoireObservatoryLevel.rotationCount where other != rotation {
                if isAliased(rotation, other, period: period) { alone = false }
            }
            if alone { result.append(rotation) }
        }
        return result
    }

    /// Every setting that reveals `level` (`MoireObservatorySky.physicalJudge` is `solved`; the locked layers keep
    /// their stored dials), in odometer order: free layers ascending, the first slowest, rotation before offset.
    ///
    /// Range: any checked level; at most 8 dials per free layer, so at most 512 settings for three free layers (4,096
    /// for four). Exact: a revealing setting lights every target, and for a rotation exactly one offset lights the
    /// first target. Cost: at most 32 layer masks of at most 144 points and one mask product per combination.
    /// Deterministic.
    public static func revealing(_ level: MoireObservatoryLevel) -> [MoireSetting] {
        revealing(Draft(level))
    }

    /// The geometry key of `level`: the least `CanonicalJSON` fingerprint over its images under the eight
    /// `GridSymmetry` cases. Levels that differ only by a symmetry of the sky, the order of their layers, the dials of
    /// their free layers, aliased dials of a locked layer, id, budget or flag share it.
    ///
    /// Range: any checked level; 64 lowercase hex characters. Cost: 8 images, each one encoding, one SHA-256 and one
    /// image dial per locked layer. Deterministic.
    public static func geometryKey(_ level: MoireObservatoryLevel) -> String {
        var images: [KeyImage] = []
        for symmetry in GridSymmetry.allCases { images.append(keyImage(level, under: symmetry)) }
        if let least = CanonicalJSON.leastFingerprint(images) { return least }
        return CanonicalJSON.fingerprint(keyImage(level, under: .identity))
    }

    /// The ideas `level` and the witness edits `witness` use (spec "Ideas"): `turn` a rotation edit, `slide` an offset
    /// edit, `trio` 3 or more layers, `veil` a forbidden point, `lock` a locked layer, `stray` an allowance of 1 or
    /// more, `wide` a side of 9 or more, `fine` a period of 5 or more, `quartet` 4 layers, `cluster` 5 or more targets.
    ///
    /// Range: any checked level and any edits. Cost: O(edits + layers). Deterministic.
    public static func ideas(_ level: MoireObservatoryLevel, witness: [MoireDialEdit]) -> Set<MoireObservatoryIdea> {
        var result: Set<MoireObservatoryIdea> = []
        for edit in witness {
            switch edit.dial {
            case .rotation: result.insert(.turn)
            case .offset: result.insert(.slide)
            }
        }
        if level.layerCount >= trioLayers { result.insert(.trio) }
        if !level.forbiddenX.isEmpty { result.insert(.veil) }
        if !level.locked.isEmpty { result.insert(.lock) }
        if level.allowance >= 1 { result.insert(.stray) }
        if max(level.width, level.height) >= wideSide { result.insert(.wide) }
        for period in level.periods where period >= finePeriod { result.insert(.fine) }
        if level.layerCount >= quartetLayers { result.insert(.quartet) }
        if level.targetX.count >= clusterTargets { result.insert(.cluster) }
        return result
    }

    /// The acceptance of a candidate level: the R03-G22-02 solver from the level's start within ``workBudget``, then
    /// the shared `CurriculumAcceptance.accept` (trivial, unsolvable, undecided, uncertified, ambiguous, targetFails,
    /// outOfBand, overBudget, noContrast, unverified) with the largest budget 40 and the replay
    /// `MoireObservatoryReplay.verify` on the level rebuilt with budget moves + `slack`.
    ///
    /// Range: any checked level; `target` any setting (one other than the solver's is "targetFails"); any `moves`;
    /// `slack` any integer (a replay budget outside 1 … 40 does not replay: "unverified"). Cost: one solve (at most
    /// 32,761 nodes for a valid level), one level validation and one replay. Deterministic.
    public static func accept(_ level: MoireObservatoryLevel, target: MoireSetting, moves: ClosedRange<Int>,
                              slack: Int) -> Result<MoireWitness, CurriculumRejection> {
        accept(level, target: target, moves: moves, slack: slack, budget: workBudget)
    }

    // MARK: Compilation

    /// Compiles `manifest` into its curriculum: every band as ``compileBand(_:band:)`` gives it, joined in order
    /// through the shared `CurriculumBandAssembly.joinBands`, with the summed rejection counts.
    ///
    /// Range: any checked manifest. Cost: the sum of the band compilations (about 1,000 attempts for the standard
    /// manifest) plus one geometry key per level. Deterministic: a pure function of the manifest.
    /// - Throws: the first band's error; a geometry key repeated across bands gives
    ///   ``MoireObservatoryCurriculumError/exhausted(band:level:rejections:)`` for the later level with
    ///   `["duplicate": 1]`. No partial catalog is returned.
    public static func compile(_ manifest: MoireObservatoryCurriculumManifest)
        throws(MoireObservatoryCurriculumError) -> MoireObservatoryCurriculum {
        try compile(manifest, onBand: { (_: Int, _: [String: Int]) -> Void in })
    }

    /// Compiles band `band` of `manifest`: its 2 authored recipes, then its 18 generated levels sorted by (moves,
    /// "mo-key" fingerprint), with the ids, budgets, worlds, palettes and variety of the whole catalog.
    ///
    /// Range: any checked manifest; `band` any `Int` (outside the manifest refused). Cost: at most 18 · attempts
    /// candidates, 2 authored candidates, 20 level validations and one variety plan. Deterministic; depends only on
    /// the arguments.
    /// - Throws: ``MoireObservatoryCurriculumError/shape(band:reason:)`` ("band") for a band outside the manifest;
    ///   ``MoireObservatoryCurriculumError/recipe(index:reason:)`` for a refused authored recipe;
    ///   ``MoireObservatoryCurriculumError/exhausted(band:level:rejections:)`` for a level without an accepted attempt,
    ///   with that level's rejection counts.
    public static func compileBand(_ manifest: MoireObservatoryCurriculumManifest,
                                   band: Int) throws(MoireObservatoryCurriculumError)
        -> [MoireObservatoryCurriculumEntry] {
        try compileDetailed(manifest, band: band).entries
    }

    /// Compiles the single generated slot `slot` of band `band` with the seen set `seen` (the keys and "mo-key"
    /// fingerprints of the band's authored levels and of its lower slots), exactly as the band compilation fills it.
    /// The entry carries the id, world, tier, palette and variety of index 20 · band + slot, because its final index
    /// depends on the sort of the whole band.
    ///
    /// Range: any checked manifest; `band` 0 … 4 and `slot` 2 … 19 (outside refused); any seen set. Cost: at most the
    /// band's attempts candidates, one level validation and one variety plan. Deterministic.
    /// - Throws: ``MoireObservatoryCurriculumError/shape(band:reason:)`` ("band", then "position");
    ///   ``MoireObservatoryCurriculumError/exhausted(band:level:rejections:)`` when no attempt is accepted.
    public static func compileSlot(_ manifest: MoireObservatoryCurriculumManifest, band: Int, slot: Int,
                                   seen: Set<String>) throws(MoireObservatoryCurriculumError)
        -> MoireObservatoryCurriculumEntry {
        guard band >= 0, band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        guard slot >= Manifest.authoredPerBand, slot < Manifest.perBand else {
            throw .shape(band: band, reason: "position")
        }
        let shape: MoireObservatoryBandShape = manifest.shapes[band]
        let filled: CurriculumSlotFill<Accepted> = try CurriculumBandFiller.fillOne(
            band: band, perBand: Manifest.perBand, position: slot, attempts: shape.attempts, seed: manifest.seed,
            seen: seen, as: MoireObservatoryCurriculumError.self,
            candidate: { (random: inout SeededRandom, known: Set<String>)
                -> Result<CurriculumCandidate<Accepted>, CurriculumRejection> in
                Self.candidate(shape, band: band, random: &random, seen: known)
            })
        let accepted: Accepted = filled.candidate.value.placed(slot: slot, attempt: filled.attempt)
        return try entry(band: band, index: band * Manifest.perBand + slot, accepted: accepted, recipe: nil,
                         varieties: varieties(manifest))
    }
}

// MARK: - Sky masks

/// A set of sky points as three 64-bit words, bit y · width + x of the sky's row-major order.
///
/// Range: bits 0 … 191 (a sky has at most 144 points). Every member costs O(1) unless stated. Deterministic.
struct MoireSkyMask: Sendable, Equatable {
    /// Bits 0 … 63.
    var low: UInt64 = 0
    /// Bits 64 … 127.
    var middle: UInt64 = 0
    /// Bits 128 … 191.
    var high: UInt64 = 0

    /// The empty mask.
    static let none: MoireSkyMask = MoireSkyMask()

    /// The mask of `points` on a sky of `width` columns. Cost: O(points).
    static func points(_ points: [MoirePoint], width: Int) -> MoireSkyMask {
        var result: MoireSkyMask = MoireSkyMask()
        for point in points { result.insert(point.y * width + point.x) }
        return result
    }

    /// The points `dial` lights on a sky of `width` × `height`. Cost: O(width · height).
    static func lit(_ dial: MoireObservatorySky.Dial, width: Int, height: Int) -> MoireSkyMask {
        var result: MoireSkyMask = MoireSkyMask()
        for y in 0..<height {
            for x in 0..<width where MoireObservatorySky.lights(dial, MoirePoint(x: x, y: y)) {
                result.insert(y * width + x)
            }
        }
        return result
    }

    /// Adds bit `index` (0 … 191).
    mutating func insert(_ index: Int) {
        let bit: UInt64 = UInt64(1) << UInt64(index % 64)
        switch index / 64 {
        case 0: low |= bit
        case 1: middle |= bit
        default: high |= bit
        }
    }

    /// Whether bit `index` (0 … 191) is set.
    func contains(_ index: Int) -> Bool {
        let bit: UInt64 = UInt64(1) << UInt64(index % 64)
        switch index / 64 {
        case 0: return low & bit != 0
        case 1: return middle & bit != 0
        default: return high & bit != 0
        }
    }

    /// The bits in both masks.
    func intersection(_ other: MoireSkyMask) -> MoireSkyMask {
        MoireSkyMask(low: low & other.low, middle: middle & other.middle, high: high & other.high)
    }

    /// The bits of this mask that are not in `other`.
    func subtracting(_ other: MoireSkyMask) -> MoireSkyMask {
        MoireSkyMask(low: low & ~other.low, middle: middle & ~other.middle, high: high & ~other.high)
    }

    /// The number of set bits.
    var count: Int {
        low.nonzeroBitCount + middle.nonzeroBitCount + high.nonzeroBitCount
    }
}

// MARK: - Draft

extension MoireObservatoryCompiler {
    /// A drawn sky with its hidden setting: what a level holds except its start, id and budget.
    ///
    /// Range: the values of a checked level (unchecked by the memberwise initializer). Deterministic.
    struct Draft: Sendable, Equatable {
        /// The width of the sky, 4 … 12 for a drafted sky.
        let width: Int
        /// The height of the sky, 4 … 12 for a drafted sky.
        let height: Int
        /// The period of every layer.
        let periods: [Int]
        /// The locked layers, ascending.
        let locked: [Int]
        /// The hidden setting (the target of the level).
        let hidden: MoireSetting
        /// The sky point every layer lights under the hidden setting.
        let anchor: MoirePoint
        /// The targets, row-major.
        let targets: [MoirePoint]
        /// The forbidden points, row-major.
        let forbidden: [MoirePoint]
        /// The stray allowance.
        let allowance: Int
    }

    /// A draft that exactly one setting reveals, and the repair rounds made.
    struct Repaired: Sendable, Equatable {
        /// The repaired draft.
        let draft: Draft
        /// The repair rounds made, 0 … ``MoireObservatoryCompiler/maxRepairs``.
        let rounds: Int
    }

    /// Draws a sky in the order of the file header (research D3).
    ///
    /// Range: a shape the manifest accepts. Fails with "strays" or "sparse"; "invalidLevel" for a period without an
    /// unaliased rotation (never for a checked shape). Deterministic: draws only from `random`. Cost: at most 40 draws
    /// and one star mask.
    static func draft(_ shape: MoireObservatoryBandShape,
                      random: inout SeededRandom) -> Result<Draft, CurriculumRejection> {
        // 1, 2
        let width: Int = random.int(shape.sides)
        let height: Int = random.int(shape.sides)
        var periods: [Int] = []
        for _ in 0..<shape.layers { periods.append(random.int(shape.periods)) }
        // 3
        let choices: [[Int]] = combinations(of: shape.layers, choosing: shape.prelocked)
        let locked: [Int] = choices[random.int(0...(choices.count - 1))]
        // 4
        var rotations: [Int] = []
        for layer in 0..<shape.layers {
            if locked.contains(layer) {
                rotations.append(random.int(0...(MoireObservatoryLevel.rotationCount - 1)))
                continue
            }
            let pool: [Int] = unaliasedRotations(period: periods[layer])
            guard !pool.isEmpty else { return .failure(reject("invalidLevel")) }
            rotations.append(pool[random.int(0...(pool.count - 1))])
        }
        // 5
        let anchorX: Int = random.int(0...(width - 1))
        let anchorY: Int = random.int(0...(height - 1))
        let anchor: MoirePoint = MoirePoint(x: anchorX, y: anchorY)
        var offsets: [Int] = []
        for layer in 0..<shape.layers {
            offsets.append(lightingOffset(rotation: rotations[layer], period: periods[layer], point: anchor))
        }
        let hidden: MoireSetting = MoireSetting(rotations: rotations, offsets: offsets)
        let bare: Draft = Draft(width: width, height: height, periods: periods, locked: locked, hidden: hidden,
                                anchor: anchor, targets: [], forbidden: [], allowance: 0)
        // 6
        let shown: MoireSkyMask = bare.stars(hidden)
        let count: Int = shown.count
        if count > shape.targets.upperBound + shape.mostAllowance { return .failure(reject("strays")) }
        if count < shape.targets.lowerBound { return .failure(reject("sparse")) }
        // 7
        let least: Int = max(shape.targets.lowerBound, count - shape.mostAllowance)
        let targetCount: Int = random.int(least...min(shape.targets.upperBound, count))
        let targets: [MoirePoint] = drawn(targetCount, from: bare.points(where: { shown.contains($0) }),
                                          random: &random)
        // 8: every layer leaves most of the sky dark, so the dark points always outnumber the veils
        let veilCount: Int = random.int(0...min(mostVeils, shape.mostForbidden))
        let forbidden: [MoirePoint] = drawn(veilCount, from: bare.points(where: { !shown.contains($0) }),
                                            random: &random)
        return .success(Draft(width: width, height: height, periods: periods, locked: locked, hidden: hidden,
                              anchor: anchor, targets: targets, forbidden: forbidden,
                              allowance: count - targetCount))
    }

    /// `count` points drawn one at a time without replacement from `pool` (an index over the points left, in order),
    /// sorted row-major.
    ///
    /// Range: 0 ≤ count ≤ pool.count (fewer points when the pool runs out). Deterministic: one draw per point.
    /// Cost: O(count · pool).
    static func drawn(_ count: Int, from pool: [MoirePoint], random: inout SeededRandom) -> [MoirePoint] {
        var left: [MoirePoint] = pool
        var result: [MoirePoint] = []
        while result.count < count, !left.isEmpty {
            result.append(left.remove(at: random.int(0...(left.count - 1))))
        }
        return result.sorted()
    }

    /// The combinations of `size` indices out of 0 ..< `count`, each ascending, in lexicographic order; [[]] for size
    /// 0.
    ///
    /// Range: count 0 … 4 layers here; a size outside 0 … count gives []. Deterministic. Cost: O(2^count · count).
    static func combinations(of count: Int, choosing size: Int) -> [[Int]] {
        guard size >= 0, size <= count else { return [] }
        var partial: [[Int]] = [[]]
        for _ in 0..<size {
            var longer: [[Int]] = []
            for prefix in partial {
                let start: Int = (prefix.last ?? -1) + 1
                for next in start..<max(start, count) { longer.append(prefix + [next]) }
            }
            partial = longer
        }
        return partial
    }

    /// The one offset 0 … period − 1 at which a layer of `rotation` and `period` lights `point`.
    ///
    /// Range: rotation 0 … 7, period 1 or more. Deterministic. Cost: O(1).
    static func lightingOffset(rotation: Int, period: Int, point: MoirePoint) -> Int {
        let normal: (a: Int, b: Int) = MoireObservatorySky.normals[rotation]
        return RingTurns.wrapped(-(normal.a * point.x + normal.b * point.y), count: period)
    }

    /// Whether the normals of `rotation` and `other` are unit multiples of each other modulo `period`.
    ///
    /// Range: rotations 0 … 7, period 1 or more. Deterministic. Cost: O(period²).
    static func isAliased(_ rotation: Int, _ other: Int, period: Int) -> Bool {
        let from: (a: Int, b: Int) = MoireObservatorySky.normals[rotation]
        let onto: (a: Int, b: Int) = MoireObservatorySky.normals[other]
        for factor in 0..<period {
            let matches: Bool = (factor * from.a - onto.a) % period == 0 && (factor * from.b - onto.b) % period == 0
            if !matches { continue }
            for inverse in 0..<period where (factor * inverse) % period == 1 % period { return true }
        }
        return false
    }
}

extension MoireObservatoryCompiler.Draft {
    /// The sky of `level` with its start as the hidden setting and its first target as the anchor; the enumeration
    /// ``MoireObservatoryCompiler/revealing(_:)-(MoireObservatoryLevel)`` reads only the locked layers' dials of it.
    ///
    /// Range: any checked level. Deterministic. Cost: O(level size).
    init(_ level: MoireObservatoryLevel) {
        let points: [MoirePoint] = level.targets
        self.init(width: level.width, height: level.height, periods: level.periods, locked: level.locked,
                  hidden: level.startSetting, anchor: points.first ?? MoirePoint(x: 0, y: 0), targets: points,
                  forbidden: level.forbidden, allowance: level.allowance)
    }

    /// The free layers, ascending. Cost: O(layers · locked). Deterministic.
    var freeLayers: [Int] {
        var result: [Int] = []
        for layer in 0..<periods.count where !locked.contains(layer) { result.append(layer) }
        return result
    }

    /// The dial vector [rotation, offset, …] of `setting` over the free layers ascending (domain index = value).
    /// Range: a setting with one dial pair per layer. Cost: O(layers). Deterministic.
    func vector(_ setting: MoireSetting) -> [Int] {
        var result: [Int] = []
        for layer in freeLayers {
            result.append(setting.rotations[layer])
            result.append(setting.offsets[layer])
        }
        return result
    }

    /// The setting of the dial vector `vector`: the free layers take its values, the locked layers keep the hidden
    /// setting's. Range: two values per free layer. Cost: O(layers). Deterministic.
    func setting(_ vector: [Int]) -> MoireSetting {
        var rotations: [Int] = hidden.rotations
        var offsets: [Int] = hidden.offsets
        for (position, layer) in freeLayers.enumerated() {
            rotations[layer] = vector[2 * position]
            offsets[layer] = vector[2 * position + 1]
        }
        return MoireSetting(rotations: rotations, offsets: offsets)
    }

    /// The points layer `layer` lights at `rotation` and `offset`. Range: rotation 0 … 7, any offset. Cost: O(width ·
    /// height). Deterministic.
    func lit(layer: Int, rotation: Int, offset: Int) -> MoireSkyMask {
        let normal: (a: Int, b: Int) = MoireObservatorySky.normals[rotation]
        let dial: MoireObservatorySky.Dial = MoireObservatorySky.Dial(period: periods[layer], a: normal.a,
                                                                      b: normal.b, offset: offset)
        return MoireSkyMask.lit(dial, width: width, height: height)
    }

    /// The stars of `setting`: the points every layer lights. Range: a setting with one dial pair per layer, rotations
    /// 0 … 7. Cost: O(layers · width · height). Deterministic.
    func stars(_ setting: MoireSetting) -> MoireSkyMask {
        var result: MoireSkyMask = lit(layer: 0, rotation: setting.rotations[0], offset: setting.offsets[0])
        for layer in 1..<periods.count {
            result = result.intersection(lit(layer: layer, rotation: setting.rotations[layer],
                                             offset: setting.offsets[layer]))
        }
        return result
    }

    /// The sky points whose row-major index passes `keep`, in row-major order. Cost: one call per point.
    /// Deterministic for a deterministic `keep`.
    func points(where keep: (_ index: Int) -> Bool) -> [MoirePoint] {
        var result: [MoirePoint] = []
        for index in 0..<(width * height) where keep(index) {
            result.append(MoirePoint(x: index % width, y: index / width))
        }
        return result
    }

    /// This draft with other locks, targets, forbidden points or allowance. Cost: O(1). Deterministic.
    func with(locked: [Int]? = nil, targets: [MoirePoint]? = nil, forbidden: [MoirePoint]? = nil,
              allowance: Int? = nil) -> MoireObservatoryCompiler.Draft {
        MoireObservatoryCompiler.Draft(width: width, height: height, periods: periods, locked: locked ?? self.locked,
                                       hidden: hidden, anchor: anchor, targets: targets ?? self.targets,
                                       forbidden: forbidden ?? self.forbidden, allowance: allowance ?? self.allowance)
    }
}

// MARK: - Repair and start

extension MoireObservatoryCompiler {
    /// Every setting that reveals `draft` in odometer order (see the public form); it reads only the locked layers'
    /// dials of the hidden setting.
    ///
    /// Range: a draft with one or more targets (none gives []). Deterministic. Cost: at most 8 masks per layer and one
    /// mask product per combination, at most 512 for three free layers.
    static func revealing(_ draft: Draft) -> [MoireSetting] {
        guard let first = draft.targets.first else { return [] }
        let targets: MoireSkyMask = MoireSkyMask.points(draft.targets, width: draft.width)
        let forbidden: MoireSkyMask = MoireSkyMask.points(draft.forbidden, width: draft.width)
        var partial: [(setting: MoireSetting, stars: MoireSkyMask)] = []
        let everywhere: [MoirePoint] = draft.points(where: { (_: Int) -> Bool in true })
        partial.append((setting: draft.hidden, stars: MoireSkyMask.points(everywhere, width: draft.width)))
        for layer in 0..<draft.periods.count {
            let period: Int = draft.periods[layer]
            var options: [(rotation: Int, offset: Int, stars: MoireSkyMask)] = []
            if draft.locked.contains(layer) {
                let rotation: Int = draft.hidden.rotations[layer]
                let offset: Int = draft.hidden.offsets[layer]
                options.append((rotation: rotation, offset: offset,
                                stars: draft.lit(layer: layer, rotation: rotation, offset: offset)))
            } else {
                for rotation in 0..<MoireObservatoryLevel.rotationCount {
                    let offset: Int = lightingOffset(rotation: rotation, period: period, point: first)
                    options.append((rotation: rotation, offset: offset,
                                    stars: draft.lit(layer: layer, rotation: rotation, offset: offset)))
                }
            }
            // Only a dial that lights every target can reveal; the first layer stays slowest.
            options.removeAll { (option: (rotation: Int, offset: Int, stars: MoireSkyMask)) -> Bool in
                option.stars.intersection(targets) != targets
            }
            var longer: [(setting: MoireSetting, stars: MoireSkyMask)] = []
            for prefix in partial {
                for option in options {
                    var rotations: [Int] = prefix.setting.rotations
                    var offsets: [Int] = prefix.setting.offsets
                    rotations[layer] = option.rotation
                    offsets[layer] = option.offset
                    longer.append((setting: MoireSetting(rotations: rotations, offsets: offsets),
                                   stars: prefix.stars.intersection(option.stars)))
                }
            }
            partial = longer
        }
        var result: [MoireSetting] = []
        for found in partial where found.stars.intersection(forbidden) == MoireSkyMask.none
            && found.stars.count - draft.targets.count <= draft.allowance {
            result.append(found.setting)
        }
        return result
    }

    /// `draft` changed so that `competitor` (a dial vector of its free layers) no longer reveals it, by the rule of the
    /// file header: the best separator, else a lock on the lowest free layer where the competitor differs, else nil.
    ///
    /// Range: a draft its hidden setting reveals and a competitor that reveals it (a vector of another length or with a
    /// value outside its dial gives nil). Deterministic; draws nothing. Cost: one enumeration and O(points · revealing
    /// settings) star tests.
    static func repair(_ draft: Draft, competitor: [Int], shape: MoireObservatoryBandShape) -> Draft? {
        let free: [Int] = draft.freeLayers
        guard competitor.count == 2 * free.count else { return nil }
        for (position, layer) in free.enumerated() {
            let rotation: Int = competitor[2 * position]
            let offset: Int = competitor[2 * position + 1]
            guard rotation >= 0, rotation < MoireObservatoryLevel.rotationCount, offset >= 0,
                  offset < draft.periods[layer] else { return nil }
        }
        let shown: MoireSkyMask = draft.stars(draft.hidden)
        let rival: MoireSkyMask = draft.stars(draft.setting(competitor))
        let strays: MoireSkyMask = shown.subtracting(MoireSkyMask.points(draft.targets, width: draft.width))
        var skies: [MoireSkyMask] = []
        for setting in revealing(draft) { skies.append(draft.stars(setting)) }
        // Targets before forbidden points and row-major inside each, so a strictly smaller count decides the order.
        var best: (left: Int, draft: Draft)? = nil
        if draft.targets.count < shape.targets.upperBound {
            let apart: MoireSkyMask = strays.subtracting(rival)
            for point in draft.points(where: { apart.contains($0) }) {
                var left: Int = 0
                for sky in skies where sky.contains(point.y * draft.width + point.x) { left += 1 }
                if let current = best, current.left <= left { continue }
                best = (left: left, draft: draft.with(targets: (draft.targets + [point]).sorted(),
                                                      allowance: draft.allowance - 1))
            }
        }
        if draft.forbidden.count < shape.mostForbidden {
            let apart: MoireSkyMask = rival.subtracting(shown)
            for point in draft.points(where: { apart.contains($0) }) {
                var left: Int = 0
                for sky in skies where !sky.contains(point.y * draft.width + point.x) { left += 1 }
                if let current = best, current.left <= left { continue }
                best = (left: left, draft: draft.with(forbidden: (draft.forbidden + [point]).sorted()))
            }
        }
        if let best { return best.draft }
        guard draft.locked.count < shape.mostLocked, free.count >= 2 else { return nil }
        let goal: [Int] = draft.vector(draft.hidden)
        for (position, layer) in free.enumerated() {
            let same: Bool = competitor[2 * position] == goal[2 * position]
                && competitor[2 * position + 1] == goal[2 * position + 1]
            if !same { return draft.with(locked: (draft.locked + [layer]).sorted()) }
        }
        return nil
    }

    /// `draft` after the shared `CurriculumRepair.repaired` with at most `maxRounds` rounds: a probe is settled at one
    /// revealing setting, else ambiguous with the revealing settings in odometer order; the repair is
    /// ``repair(_:competitor:shape:)``. Every refusal is "ambiguous".
    ///
    /// Range: any draft its hidden setting reveals. Deterministic; draws nothing. Cost: at most maxRounds + 1 probes
    /// and maxRounds repairs, each one or two enumerations.
    static func repaired(_ draft: Draft, shape: MoireObservatoryBandShape,
                         maxRounds: Int = maxRepairs) -> Result<Repaired, CurriculumRejection> {
        var rounds: Int = 0
        let found: Result<Draft, CurriculumRejection> = CurriculumRepair.repaired(
            draft, maxRounds: maxRounds,
            probe: { (current: Draft) -> Result<CurriculumProbe, CurriculumRejection> in
                let settings: [MoireSetting] = Self.revealing(current)
                if settings.count == 1 { return .success(.settled) }
                var solutions: [[Int]] = []
                for setting in settings { solutions.append(current.vector(setting)) }
                return .success(.ambiguous(goal: current.vector(current.hidden), solutions: solutions))
            },
            repair: { (current: Draft, competitor: [Int]) -> Draft? in
                guard let next = Self.repair(current, competitor: competitor, shape: shape) else { return nil }
                rounds += 1
                return next
            })
        switch found {
        case .success(let settled): return .success(Repaired(draft: settled, rounds: rounds))
        case .failure(let rejection): return .failure(rejection)
        }
    }

    /// The start of `draft` through the shared `CurriculumDraw.start` over the free layers' dial vectors: sizes [8, p]
    /// per free layer, half width ``halfWidth``, the shape's moves, ``startTries`` tries; the distance is the number of
    /// differing dials (one edit sets one dial to any value) and a draw solves when it is one of the draft's revealing
    /// settings, which equals the physical judgement. "outOfBand" when no try fits.
    ///
    /// Range: a repaired draft. Deterministic: one draw per free dial and try. Cost: one enumeration and at most 32
    /// tries.
    static func started(_ draft: Draft, shape: MoireObservatoryBandShape,
                        random: inout SeededRandom) -> Result<MoireSetting, CurriculumRejection> {
        let target: [Int] = draft.vector(draft.hidden)
        var sizes: [Int] = []
        for layer in draft.freeLayers {
            sizes.append(MoireObservatoryLevel.rotationCount)
            sizes.append(draft.periods[layer])
        }
        var solutions: [[Int]] = []
        for setting in revealing(draft) { solutions.append(draft.vector(setting)) }
        let halfWidths: [Int] = Array(repeating: halfWidth, count: target.count)
        guard let start = CurriculumDraw.start(
            target: target, sizes: sizes, halfWidths: halfWidths, moves: shape.moves, tries: startTries,
            random: &random,
            distance: { (draw: [Int]) -> Int? in
                Self.changedDials(draft.setting(draw), draft.hidden)
            },
            solves: { (draw: [Int]) -> Bool in solutions.contains(draw) }) else {
            return .failure(reject("outOfBand"))
        }
        return .success(draft.setting(start))
    }

    /// The number of dials in which two settings differ; a dial only one of them has counts as different.
    ///
    /// Range: any settings; 0 … 8 for boards of one level. Deterministic. Cost: O(layers).
    static func changedDials(_ first: MoireSetting, _ second: MoireSetting) -> Int {
        var result: Int = 0
        for (left, right) in [(first.rotations, second.rotations), (first.offsets, second.offsets)] {
            result += abs(left.count - right.count)
            for index in 0..<min(left.count, right.count) where left[index] != right[index] { result += 1 }
        }
        return result
    }
}

// MARK: - Acceptance

extension MoireObservatoryCompiler {
    /// The pre-check before the solve: "outOfBand" when the number of dials in which the level's start and `target`
    /// differ lies outside `moves`, else nil.
    ///
    /// Range: any level, setting and range. Deterministic. Cost: O(layers).
    static func precheck(_ level: MoireObservatoryLevel, target: MoireSetting,
                         moves: ClosedRange<Int>) -> CurriculumRejection? {
        moves.contains(changedDials(level.startSetting, target)) ? nil : reject("outOfBand")
    }

    /// The public acceptance with the solver work budget `budget` (one the solver refuses gives "invalidLevel", one
    /// below the search's size "undecided").
    ///
    /// Range, cost and determinism as the public form.
    static func accept(_ level: MoireObservatoryLevel, target: MoireSetting, moves: ClosedRange<Int>, slack: Int,
                       budget: Int) -> Result<MoireWitness, CurriculumRejection> {
        let result: MoireSolverResult
        do {
            result = try MoireObservatorySolver.solve(level, start: nil, budget: budget)
        } catch {
            return .failure(reject("invalidLevel"))
        }
        var witness: MoireWitness? = nil
        let kind: CurriculumSolveKind
        switch result {
        case .solved(let found):
            witness = found
            kind = .solved
        case .trivial: kind = .trivial
        case .unsolvable: kind = .unsolvable
        case .undecided: kind = .undecided
        }
        return CurriculumAcceptance.accept(
            witness, kind: kind,
            summary: { (found: MoireWitness) -> CurriculumSolveSummary in
                CurriculumSolveSummary(kind: .solved, certified: found.certificate != nil, unique: found.isUnique,
                                       targetMatches: found.target == target, moveCount: found.moveCount,
                                       hasContrast: found.contrast != nil)
            },
            moves: moves, slack: slack, largestBudget: Manifest.keyBudget,
            replays: { (found: MoireWitness) -> Bool in
                guard let stored = rebuilt(level, id: level.id, budget: found.moveCount + slack) else { return false }
                return MoireObservatoryReplay.verify(stored, witness: found)
            })
    }

    /// The stages after the "mo-key" level in order: ``precheck(_:target:moves:)`` ("outOfBand"), the acceptance with
    /// the shape's moves and slack (its verdicts), an idea introduced after band `band` ("untaught"), the geometry key
    /// or the level's fingerprint in `seen` ("duplicate"); the witness when every stage passes.
    ///
    /// Range: `level` the "mo-key" level of a candidate (id "mo-key", budget 40); any shape, band index and seen set.
    /// Deterministic. Cost: one acceptance, one geometry key and one fingerprint.
    static func finish(_ level: MoireObservatoryLevel, target: MoireSetting, shape: MoireObservatoryBandShape,
                       band: Int, seen: Set<String>) -> Result<MoireWitness, CurriculumRejection> {
        if let refusal = precheck(level, target: target, moves: shape.moves) { return .failure(refusal) }
        let witness: MoireWitness
        switch accept(level, target: target, moves: shape.moves, slack: shape.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): return .failure(rejection)
        }
        let taught: Bool = CurriculumIdeas.isTaught(
            ideas(level, witness: witness.moves), band: band,
            introduction: { (idea: MoireObservatoryIdea) -> Int in idea.band })
        guard taught else { return .failure(reject("untaught")) }
        if seen.contains(geometryKey(level)) || seen.contains(level.fingerprint) {
            return .failure(reject("duplicate"))
        }
        return .success(witness)
    }

    /// `level` with another id and budget, every other field kept; nil when the level is refused.
    ///
    /// Range: any checked level, id and budget. Deterministic. Cost: one level validation.
    static func rebuilt(_ level: MoireObservatoryLevel, id: String, budget: Int) -> MoireObservatoryLevel? {
        do {
            return try MoireObservatoryLevel(
                version: level.version, id: id, width: level.width, height: level.height, periods: level.periods,
                rotations: level.rotations, offsets: level.offsets, locked: level.locked, targetX: level.targetX,
                targetY: level.targetY, forbiddenX: level.forbiddenX, forbiddenY: level.forbiddenY,
                allowance: level.allowance, budget: budget, certifiedImpossible: level.certifiedImpossible)
        } catch {
            return nil
        }
    }

    /// The rejection of `reason`. Cost: O(1). Deterministic.
    static func reject(_ reason: String) -> CurriculumRejection {
        CurriculumRejection(reason: reason)
    }
}

// MARK: - Geometry key (research D12)

extension MoireObservatoryCompiler {
    /// One symmetric image of a level for the geometry key (keys sorted by the canonical encoder).
    struct KeyImage: Encodable, Equatable, Sendable {
        /// The stray allowance.
        let allowance: Int
        /// The column of every image forbidden point (row-major).
        let forbiddenX: [Int]
        /// The row of every image forbidden point.
        let forbiddenY: [Int]
        /// The height of the image sky.
        let height: Int
        /// Per layer [period, 0, 0, 0] when free, [period, 1, rotation, offset] of its image dial when locked; sorted.
        let layers: [[Int]]
        /// The column of every image target (row-major).
        let targetX: [Int]
        /// The row of every image target.
        let targetY: [Int]
        /// The width of the image sky.
        let width: Int
    }

    /// The image of `level` under `symmetry` (a row-column swap exchanges width and height). The free layers' dials,
    /// id, budget and flag are not part of it.
    ///
    /// Range: any checked level and symmetry. Deterministic. Cost: O(points log points) and one image dial per locked
    /// layer.
    static func keyImage(_ level: MoireObservatoryLevel, under symmetry: GridSymmetry) -> KeyImage {
        var layers: [[Int]] = []
        for layer in 0..<level.layerCount {
            if level.locked.contains(layer) {
                let dial: (rotation: Int, offset: Int) = imageDial(level, layer: layer, under: symmetry)
                layers.append([level.periods[layer], 1, dial.rotation, dial.offset])
            } else {
                layers.append([level.periods[layer], 0, 0, 0])
            }
        }
        layers.sort { (left: [Int], right: [Int]) -> Bool in left.lexicographicallyPrecedes(right) }
        let targets: [MoirePoint] = images(level.targets, of: level, under: symmetry).sorted()
        let forbidden: [MoirePoint] = images(level.forbidden, of: level, under: symmetry).sorted()
        let swaps: Bool = swapsSides(symmetry)
        return KeyImage(allowance: level.allowance, forbiddenX: forbidden.map(\.x), forbiddenY: forbidden.map(\.y),
                        height: swaps ? level.width : level.height, layers: layers, targetX: targets.map(\.x),
                        targetY: targets.map(\.y), width: swaps ? level.height : level.width)
    }

    /// The least dial (rotation, then offset) whose lit set on the image sky equals the image of the points layer
    /// `layer` lights at its stored dials; (−1, −1) when none does (never expected: the normal ring is closed under
    /// the eight symmetries).
    ///
    /// Range: a layer of the level. Deterministic. Cost: at most 48 dials, each compared point by point up to its
    /// first difference (at most 144 points).
    static func imageDial(_ level: MoireObservatoryLevel, layer: Int,
                          under symmetry: GridSymmetry) -> (rotation: Int, offset: Int) {
        let period: Int = level.periods[layer]
        var sky: [MoirePoint] = []
        for y in 0..<level.height {
            for x in 0..<level.width { sky.append(MoirePoint(x: x, y: y)) }
        }
        var wanted: [Bool] = []
        for point in sky {
            wanted.append(MoireObservatorySky.lights(level, level.startSetting, layer: layer, point: point))
        }
        let moved: [MoirePoint] = images(sky, of: level, under: symmetry)
        for rotation in 0..<MoireObservatoryLevel.rotationCount {
            let normal: (a: Int, b: Int) = MoireObservatorySky.normals[rotation]
            for offset in 0..<period {
                let dial: MoireObservatorySky.Dial = MoireObservatorySky.Dial(period: period, a: normal.a,
                                                                              b: normal.b, offset: offset)
                var equal: Bool = moved.count == wanted.count
                for index in 0..<moved.count where MoireObservatorySky.lights(dial, moved[index]) != wanted[index] {
                    equal = false
                    break
                }
                if equal { return (rotation: rotation, offset: offset) }
            }
        }
        return (rotation: -1, offset: -1)
    }

    /// The images of `points` under `symmetry`, in the same order, on the image sky (``swapsSides(_:)``): the shared
    /// `CellGrid.transposedImage(of:under:)` for a row-column swap, `CellGrid.image(of:under:)` otherwise, on the grid
    /// of height rows and width columns.
    ///
    /// Range: points of the level's sky (another point is left out). Deterministic. Cost: O(points).
    static func images(_ points: [MoirePoint], of level: MoireObservatoryLevel,
                       under symmetry: GridSymmetry) -> [MoirePoint] {
        guard let grid = CellGrid(rows: level.height, columns: level.width) else { return [] }
        let swaps: Bool = swapsSides(symmetry)
        let columns: Int = swaps ? level.height : level.width
        var result: [MoirePoint] = []
        for point in points {
            guard let cell = grid.index(row: point.y, column: point.x) else { continue }
            let image: Int? = swaps ? grid.transposedImage(of: cell, under: symmetry)
                : grid.image(of: cell, under: symmetry)
            if let image { result.append(MoirePoint(x: image % columns, y: image / columns)) }
        }
        return result
    }

    /// Whether `symmetry` swaps rows and columns (quarterTurn, threeQuarterTurn, transpose, antiTranspose). Range: the
    /// eight cases. Cost: O(1). Deterministic.
    static func swapsSides(_ symmetry: GridSymmetry) -> Bool {
        switch symmetry {
        case .identity, .halfTurn, .mirrorRows, .mirrorColumns: return false
        case .quarterTurn, .threeQuarterTurn, .transpose, .antiTranspose: return true
        }
    }

    /// The seen-set strings of a catalog entry, as the compilation recorded them: its geometry key, then the
    /// fingerprint of its "mo-key" level (id "mo-key", budget 40; left out when that level is refused, never for a
    /// checked entry).
    ///
    /// Range: any entry. Deterministic. Cost: one geometry key, one level validation and one fingerprint.
    static func seenKeys(of entry: MoireObservatoryCurriculumEntry) -> [String] {
        var result: [String] = [geometryKey(entry.level)]
        if let keyed = rebuilt(entry.level, id: Manifest.keyID, budget: Manifest.keyBudget) {
            result.append(keyed.fingerprint)
        }
        return result
    }
}

// MARK: - Candidates and entries

extension MoireObservatoryCompiler {
    /// One accepted level before ordering.
    struct Accepted: Sendable {
        /// The "mo-key" level at the drawn start (the solver reads neither id nor budget, so its witness is the stored
        /// level's).
        let level: MoireObservatoryLevel
        /// The slack added to the moves for the stored budget.
        let slack: Int
        /// The acceptance witness.
        let witness: MoireWitness
        /// The repair rounds made, 0 … 16.
        let repairs: Int
        /// The authored position 0 or 1, or the filler position 2 … 19.
        let slot: Int
        /// The accepted attempt (0-based), or the authored recipe's search index k.
        let attempt: Int

        /// This value at another slot and attempt. Cost: O(1). Deterministic.
        func placed(slot: Int, attempt: Int) -> Accepted {
            Accepted(level: level, slack: slack, witness: witness, repairs: repairs, slot: slot, attempt: attempt)
        }
    }

    /// One attempt for band `band` in the stages of the file header; the candidate (order = moves, the "mo-key"
    /// fingerprint, the geometry key; slot and attempt 0, stamped by the caller) or the first rejection.
    ///
    /// Range: a shape the manifest accepts, any band index and seen set. Deterministic: draws only from `random` (the
    /// draft, then the start). Cost: one draft, at most 17 probes, one start and one
    /// ``finish(_:target:shape:band:seen:)``.
    static func candidate(_ shape: MoireObservatoryBandShape, band: Int, random: inout SeededRandom,
                          seen: Set<String>) -> Result<CurriculumCandidate<Accepted>, CurriculumRejection> {
        let drafted: Draft
        switch draft(shape, random: &random) {
        case .success(let found): drafted = found
        case .failure(let rejection): return .failure(rejection)
        }
        let fixed: Repaired
        switch repaired(drafted, shape: shape) {
        case .success(let found): fixed = found
        case .failure(let rejection): return .failure(rejection)
        }
        let start: MoireSetting
        switch started(fixed.draft, shape: shape, random: &random) {
        case .success(let found): start = found
        case .failure(let rejection): return .failure(rejection)
        }
        guard let level = keyLevel(fixed.draft, start: start) else { return .failure(reject("invalidLevel")) }
        switch finish(level, target: fixed.draft.hidden, shape: shape, band: band, seen: seen) {
        case .failure(let rejection): return .failure(rejection)
        case .success(let witness):
            let accepted: Accepted = Accepted(level: level, slack: shape.slack, witness: witness,
                                              repairs: fixed.rounds, slot: 0, attempt: 0)
            return .success(CurriculumCandidate(value: accepted, order: witness.moveCount,
                                                fingerprint: level.fingerprint, key: geometryKey(level)))
        }
    }

    /// The "mo-key" level of `draft` at `start` (id "mo-key", budget 40); nil when the level is refused.
    ///
    /// Range: any draft and start. Deterministic. Cost: one level validation.
    static func keyLevel(_ draft: Draft, start: MoireSetting) -> MoireObservatoryLevel? {
        do {
            return try MoireObservatoryLevel(
                id: Manifest.keyID, width: draft.width, height: draft.height, periods: draft.periods,
                rotations: start.rotations, offsets: start.offsets, locked: draft.locked,
                targetX: draft.targets.map(\.x), targetY: draft.targets.map(\.y),
                forbiddenX: draft.forbidden.map(\.x), forbiddenY: draft.forbidden.map(\.y),
                allowance: draft.allowance, budget: Manifest.keyBudget)
        } catch {
            return nil
        }
    }

    /// Checks authored recipe `index` (i = 2 · band + position): one candidate of its band's shape at the seed
    /// derive(derive(S, 1000 + i), search) with the seen set `seen`; its level must use the recipe's idea and, at
    /// position 0, must not use the idea of the band's second recipe. Records its key and "mo-key" fingerprint in
    /// `seen` and returns the level at slot = position and attempt = search.
    ///
    /// Range: a recipe of a checked manifest. Deterministic. Cost: one candidate.
    /// - Throws: ``MoireObservatoryCurriculumError/recipe(index:reason:)`` with the candidate's own rejection reason,
    ///   "idea" when the idea rule fails, or "band" for a band outside the manifest (never for a checked manifest).
    @discardableResult
    static func checkAuthored(_ recipe: MoireObservatoryRecipe, index: Int,
                              manifest: MoireObservatoryCurriculumManifest,
                              seen: inout Set<String>) throws(MoireObservatoryCurriculumError) -> Accepted {
        let band: Int = recipe.band
        guard band >= 0, band < manifest.shapes.count, index >= 0, recipe.search >= 0 else {
            throw .recipe(index: index, reason: "band")
        }
        let base: UInt64 = SeedDerivation.derive(manifest.seed, index: authoredSeedBase + UInt64(index))
        var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(base, index: UInt64(recipe.search)))
        let found: CurriculumCandidate<Accepted>
        switch candidate(manifest.shapes[band], band: band, random: &random, seen: seen) {
        case .success(let accepted): found = accepted
        case .failure(let rejection): throw .recipe(index: index, reason: rejection.reason)
        }
        let used: Set<MoireObservatoryIdea> = ideas(found.value.level, witness: found.value.witness.moves)
        guard used.contains(recipe.idea) else { throw .recipe(index: index, reason: "idea") }
        let second: Int = band * Manifest.authoredPerBand + 1
        if recipe.position == 0, second < manifest.authored.count, used.contains(manifest.authored[second].idea) {
            throw .recipe(index: index, reason: "idea")
        }
        seen.insert(found.key)
        seen.insert(found.fingerprint)
        return found.value.placed(slot: recipe.position, attempt: recipe.search)
    }

    /// The public compilation, calling `onBand` with each band's index and rejection counts as the band finishes (a
    /// band's attempts are its 18 generated levels plus the sum of its counts); the result is the same.
    ///
    /// Range, cost, determinism and errors as the public form.
    static func compile(_ manifest: MoireObservatoryCurriculumManifest,
                        onBand: (_ band: Int, _ rejections: [String: Int]) -> Void)
        throws(MoireObservatoryCurriculumError) -> MoireObservatoryCurriculum {
        let joined: (entries: [MoireObservatoryCurriculumEntry], rejections: [String: Int]) =
            try CurriculumBandAssembly.joinBands(
                bandCount: manifest.shapes.count, as: MoireObservatoryCurriculumError.self,
                band: { (band: Int) throws(MoireObservatoryCurriculumError)
                    -> (entries: [MoireObservatoryCurriculumEntry], rejections: [String: Int]) in
                    let part: (entries: [MoireObservatoryCurriculumEntry], rejections: [String: Int]) =
                        try Self.compileDetailed(manifest, band: band)
                    onBand(band, part.rejections)
                    return part
                },
                key: { (entry: MoireObservatoryCurriculumEntry) -> String in Self.geometryKey(entry.level) },
                position: { (entry: MoireObservatoryCurriculumEntry) -> (band: Int, level: Int) in
                    (band: entry.band, level: entry.index)
                })
        return MoireObservatoryCurriculum(id: manifest.id, seed: manifest.seed, entries: joined.entries,
                                          rejections: joined.rejections)
    }

    /// One band's entries and the rejection counts of its generated levels. The filler asks for positions, then
    /// attempts, in ascending order and ends a position at its first accepted attempt, so the closure counts both and
    /// stamps every accepted candidate with its slot (2 … 19) and attempt.
    ///
    /// Range, cost, determinism and errors as ``compileBand(_:band:)``.
    static func compileDetailed(_ manifest: MoireObservatoryCurriculumManifest,
                                band: Int) throws(MoireObservatoryCurriculumError)
        -> (entries: [MoireObservatoryCurriculumEntry], rejections: [String: Int]) {
        guard band >= 0, band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        let shape: MoireObservatoryBandShape = manifest.shapes[band]
        var slot: Int = Manifest.authoredPerBand
        var attempt: Int = 0
        let assembled: CurriculumBandAssembled<Accepted> = try CurriculumBandAssembly.assemble(
            band: band, shapeCount: manifest.shapes.count, perBand: Manifest.perBand,
            authored: Manifest.authoredPerBand, authoredCount: manifest.authored.count, attempts: shape.attempts,
            seed: manifest.seed, as: MoireObservatoryCurriculumError.self,
            check: { (index: Int, seen: inout Set<String>) throws(MoireObservatoryCurriculumError) -> Accepted in
                try Self.checkAuthored(manifest.authored[index], index: index, manifest: manifest, seen: &seen)
            },
            candidate: { (random: inout SeededRandom, known: Set<String>)
                -> Result<CurriculumCandidate<Accepted>, CurriculumRejection> in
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
        let plan: [LevelVariety] = varieties(manifest)
        var entries: [MoireObservatoryCurriculumEntry] = []
        for (position, accepted) in assembled.values.enumerated() {
            let recipe: MoireObservatoryRecipe? = position < Manifest.authoredPerBand
                ? manifest.authored[band * Manifest.authoredPerBand + position] : nil
            entries.append(try entry(band: band, index: band * Manifest.perBand + position, accepted: accepted,
                                     recipe: recipe, varieties: plan))
        }
        return (entries: entries, rejections: assembled.rejections)
    }

    /// A ``compileSlot(_:band:slot:seen:)`` entry moved to catalog index `index` of its band: the level rebuilt with
    /// that index's id and the same budget, world, tier, palette and variety of `index`; every other field kept.
    ///
    /// Range: `index` 0 … 99 inside the entry's band. Deterministic. Cost: one level validation and one variety plan.
    /// - Throws: ``MoireObservatoryCurriculumError/shape(band:reason:)`` ("position") for an index outside the entry's
    ///   band; ``MoireObservatoryCurriculumError/recipe(index:reason:)`` when the level is refused (never for a
    ///   compiled entry).
    static func placed(_ entry: MoireObservatoryCurriculumEntry, manifest: MoireObservatoryCurriculumManifest,
                       index: Int) throws(MoireObservatoryCurriculumError) -> MoireObservatoryCurriculumEntry {
        let plan: [LevelVariety] = varieties(manifest)
        guard index >= 0, index < plan.count, index / Manifest.perBand == entry.band else {
            throw .shape(band: entry.band, reason: "position")
        }
        let id: String = CurriculumText.levelID(prefix: MoireObservatoryCurriculum.idPrefix, index: index)
        guard let level = rebuilt(entry.level, id: id, budget: entry.level.budget) else {
            throw .recipe(index: index, reason: "invalidLevel")
        }
        let world: Int = MoireObservatoryCurriculum.world(of: index)
        return MoireObservatoryCurriculumEntry(
            index: index, band: entry.band, world: world, tier: world, slot: entry.slot, attempt: entry.attempt,
            authored: entry.authored, level: level, target: entry.target, moves: entry.moves,
            moveCount: entry.moveCount, solutionCount: entry.solutionCount, work: entry.work, repairs: entry.repairs,
            contrast: entry.contrast, idea: entry.idea, note: entry.note, palette: plan[index].paletteID,
            variety: plan[index].values)
    }

    /// The catalog entry of `accepted` at catalog index `index` of band `band`: the level rebuilt with id mo-<index +
    /// 1> and budget moves + slack, the witness fields, the recipe's idea and note (an entry is authored exactly when
    /// it has a recipe), palette and variety of `index`.
    ///
    /// Range: an accepted candidate and an index of the plan. Deterministic. Cost: one level validation.
    /// - Throws: ``MoireObservatoryCurriculumError/recipe(index:reason:)`` with "invalidLevel" or "noContrast" (guards:
    ///   never for an accepted candidate).
    static func entry(band: Int, index: Int, accepted: Accepted, recipe: MoireObservatoryRecipe?,
                      varieties: [LevelVariety]) throws(MoireObservatoryCurriculumError)
        -> MoireObservatoryCurriculumEntry {
        let witness: MoireWitness = accepted.witness
        let id: String = CurriculumText.levelID(prefix: MoireObservatoryCurriculum.idPrefix, index: index)
        guard let level = rebuilt(accepted.level, id: id, budget: witness.moveCount + accepted.slack) else {
            throw .recipe(index: index, reason: "invalidLevel")
        }
        guard let contrast = witness.contrast else { throw .recipe(index: index, reason: "noContrast") }
        let world: Int = MoireObservatoryCurriculum.world(of: index)
        return MoireObservatoryCurriculumEntry(
            index: index, band: band, world: world, tier: world, slot: accepted.slot, attempt: accepted.attempt,
            authored: recipe != nil, level: level, target: witness.target, moves: witness.moves,
            moveCount: witness.moveCount, solutionCount: witness.solutionCount, work: witness.work,
            repairs: accepted.repairs, contrast: contrast, idea: recipe?.idea, note: recipe?.note,
            palette: varieties[index].paletteID, variety: varieties[index].values)
    }

    /// The variety plan of every level of `manifest` (``varietySpec``, its seed, 20 per band).
    ///
    /// Range: any checked manifest; 100 values. Deterministic. Cost: O(levels).
    static func varieties(_ manifest: MoireObservatoryCurriculumManifest) -> [LevelVariety] {
        LevelVarietyPlanner.planCurriculum(varietySpec, seed: manifest.seed, bands: manifest.shapes.count,
                                           perBand: Manifest.perBand)
    }

    /// The variety specification of the curriculum (FR-R03G2203-011): scope "r03-g22", palettes dusk, aurora, nebula,
    /// ember and deepfield; fringeGlow 0.8 … 1.2, shimmer 0.85 … 1.15, driftPace 0.9 … 1.1. Built once; deterministic.
    static let varietySpec: VarietySpec = {
        do {
            return try VarietySpec(scope: "r03-g22", palettes: ["dusk", "aurora", "nebula", "ember", "deepfield"],
                                   ranges: [VarietyRange(name: "fringeGlow", lower: 0.8, upper: 1.2),
                                            VarietyRange(name: "shimmer", lower: 0.85, upper: 1.15),
                                            VarietyRange(name: "driftPace", lower: 0.9, upper: 1.1)])
        } catch {
            preconditionFailure("the fixed variety specification is valid: \(error)")
        }
    }()
}
