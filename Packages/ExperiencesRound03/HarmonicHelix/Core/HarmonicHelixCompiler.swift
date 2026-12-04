// HarmonicHelixCompiler — feature R03-G01-03 T-R03G0103-005 (agent A) (FR-R03G0103-001 … 009, 011, 012;
// SC-R03G0103-001 … 003, 005 … 007; clarifications 2, 3, 4 and 5; research D2, D3, D5; contract
// specs/r03-g01-03-procedural-level-compiler-and-autho/contracts/curriculum.md). The compiler of the Harmonic Helix
// curriculum: the exact level of a recipe, the seeded recipe generator of a band shape, the acceptance checks, the
// geometry key, the idea tags a level uses and the deterministic compilation of a manifest into 100 levels.
//
// Level of a recipe (research D2): a provisional level with the recipe's spirals, dials and spin and one stand-in ring
// gives the target's samples (rings and volumes never change samples). For spiral s and ring order o at sample k the
// points p_t = samples(spiral s, steps target, spin tick t)[k], t = 0 … 5, give the centre (componentwise rounded mean,
// half away from zero) and the radius max(128, ⌈max_t |p_t − centre|⌉ + ringMargin) (exact integer square root).
// Volumes are spheres (a == b). The recipe is checked in this order: the provisional level (id, spirals, dials), the
// target (one in-range step per dial, `dial(index:reason: "target")`), the ring samples (one list per spiral,
// `ring(index: count, reason: "samples")`; each index 0 … samples − 1, `ring(index: i, reason: "sample")`), then the
// final level (rings, volumes, budget, spin); a spin out of range builds the provisional level with spin 0, so the
// final level reports it in the level's own order.
//
// Generation (research D3): spirals as the shape says, rise 1,024 and the shape's samples; per axis a count of moving
// harmonics in the shape's range with amplitudes ±(4,096 … 16,384), frequencies from {512, 768, 1,024} (the
// `HarmonicKernel` limit is 1,024 phase units per tick, so 1 024 · 32 samples is half a turn) and random phases, the
// first y harmonic sharing the first x harmonic's frequency a quarter turn ahead (a helix); with 2 or 3 spirals each
// spiral but a middle one carries one extra constant x harmonic (frequency 0, phase 16,384, amplitude ±32,768) that
// offsets it by ±32,768 grid units (the ±40,000 of the plan does not fit one harmonic). Dials: a count in the shape's
// range per spiral, each on a distinct moving harmonic, steps from the shape's list with the spiral's product at most
// `maxSettingsPerSpiral`. Target random; start offsets drawn so the total circular distance lies in the shape's moves
// (nil when impossible); rings strictly increasing, at least 3 apart, within 2 … samples − 3, margin 96; spin a
// multiple of 16 in the shape's range; volumes spheres of radius 1,024 … 4,096 placed outward from a non-ring target
// sample at tick 0 by radius + 64 + 32 + that sample's largest move over the hold ticks (0 without spin), kept only
// when every target segment of every spiral at every hold tick is certainly farther than radius + 64 (exact integer
// squared point distances first, then `SegmentDistance` verdicts), at most 8 tries per volume, else nil. Every draw
// comes from the given `SeededRandom` in this fixed order: spirals, dials, target, start, rings, spin, volumes.
//
// Acceptance order (clarification 2): `solveDetailed` with the 1,000,000 work budget → trivial, unsolvable, undecided;
// any per-spiral tie count other than 1 → ambiguous; moves outside the range → outOfBand; moves above the level budget
// → overBudget; no contrast → noContrast; `HarmonicHelixReplay.verify` false → unverified.
//
// Compilation (clarifications 3, 4, 5; research D5): bands in order; authored recipes first (budget 50, refused with
// `recipe(index:reason:)`), then 18 generated levels per band, attempt k of level i seeded with
// derive(derive(seed, i), k); rejection keys noCandidate, invalidLevel, trivial, unsolvable, undecided, targetFails,
// ambiguous, outOfBand, overBudget, noContrast, unverified, duplicate. Generated levels are sorted by (moves, geometry
// key); ids hh-001 … hh-100; final budget min(50, moves + slack); variety from `LevelVarietyPlanner`. Integers only in
// the rules; no clock, no system random source, no file input.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Why a candidate level was rejected: one of the stable rejection keys.
///
/// Keys: "noCandidate", "invalidLevel", "trivial", "unsolvable", "undecided", "targetFails", "ambiguous",
/// "outOfBand", "overBudget", "noContrast", "unverified", "duplicate". Cost: O(1).
public struct HelixRejection: Error, Sendable, Equatable {
    /// The rejection key.
    public let reason: String

    /// A rejection with `reason` (not checked). Cost: O(1).
    public init(reason: String) {
        self.reason = reason
    }
}

/// The Harmonic Helix level compiler (see the file header for the rules). Pure and deterministic.
public enum HarmonicHelixCompiler {
    /// The solver work budget per candidate: 1,000,000 judged spiral settings.
    public static let workBudget: Int = 1_000_000
    /// The clearance in grid units a generated volume keeps beyond its radius from every target segment: 64.
    public static let volumeClearance: Int = 64
    /// The smallest ring radius in grid units: 128.
    public static let minimumRingRadius: Int = 128

    /// The id of the provisional and geometry-key levels.
    static let keyID: String = "hh-key"
    /// The budget levels are solved with before their final budget is known.
    static let solveBudget: Int = 50
    /// The ring margin of generated recipes in grid units.
    static let generatedRingMargin: Int = 96
    /// The rise of generated spirals in grid units per sample.
    static let generatedRise: Int = 1_024
    /// The frequencies of generated moving harmonics, phase units per sample.
    static let generatedFrequencies: [Int] = [512, 768, 1_024]
    /// The amplitude magnitudes of generated moving harmonics.
    static let generatedAmplitudes: ClosedRange<Int> = 4_096...16_384
    /// The x offset of a spiral of a multi-spiral level, carried by a constant harmonic.
    static let spiralOffset: Int = 32_768
    /// The radius range of generated volumes.
    static let generatedVolumeRadii: ClosedRange<Int> = 1_024...4_096
    /// The extra outward distance of a generated volume beyond radius + clearance.
    static let volumeGap: Int = 32
    /// The tries per generated volume.
    static let volumeTries: Int = 8
    /// The smallest gap between ring samples of a generated spiral.
    static let ringGap: Int = 3

    // MARK: Level of a recipe

    /// The exact level of `recipe` with `id` and `budget`: rings centred on the target's samples over the hold ticks,
    /// volumes as spheres (research D2; see the file header).
    ///
    /// Range: any recipe; refused values throw. Deterministic and identical on every platform (integer samples,
    /// exact rounding and square roots). Cost: O(spirals · hold · samples · harmonics) plus one level validation.
    /// - Throws: the first ``HarmonicHelixError`` in the order of the file header.
    public static func level(from recipe: HelixRecipe, id: String,
                             budget: Int) throws(HarmonicHelixError) -> HarmonicHelixLevel {
        let provisionalSpin: Int = HarmonicHelixLevel.spins.contains(recipe.spin) ? recipe.spin : 0
        let standIn: HelixRing = HelixRing(spiral: 0, order: 0, centre: GridPoint(x: 0, y: 0, z: 0), radius: 1)
        let provisional: HarmonicHelixLevel = try HarmonicHelixLevel(
            id: id, spirals: recipe.spirals, dials: recipe.dials, rings: [standIn], volumes: [],
            budget: 1, spin: provisionalSpin)
        guard recipe.target.count == recipe.dials.count else {
            throw .dial(index: recipe.target.count, reason: "target")
        }
        for index in 0..<recipe.target.count
        where recipe.target[index] < 0 || recipe.target[index] >= recipe.dials[index].steps {
            throw .dial(index: index, reason: "target")
        }
        guard recipe.ringSamples.count == recipe.spirals.count else {
            throw .ring(index: recipe.ringSamples.count, reason: "samples")
        }
        var flat: Int = 0
        for spiral in 0..<recipe.spirals.count {
            for k in recipe.ringSamples[spiral] {
                guard k >= 0, k < recipe.spirals[spiral].samples else { throw .ring(index: flat, reason: "sample") }
                flat += 1
            }
        }
        var rings: [HelixRing] = []
        for spiral in 0..<recipe.spirals.count where !recipe.ringSamples[spiral].isEmpty {
            let ticks: [[GridPoint]] = holdSamples(provisional, spiral: spiral, steps: recipe.target)
            let samples: [Int] = recipe.ringSamples[spiral]
            for order in 0..<samples.count {
                var points: [GridPoint] = []
                for tick in ticks { points.append(tick[samples[order]]) }
                let centre: GridPoint = roundedMean(points)
                var farthest: Int = 0
                for point in points { farthest = max(farthest, squaredDistance(point, centre)) }
                let radius: Int = max(minimumRingRadius, ceilSquareRoot(farthest) + recipe.ringMargin)
                rings.append(HelixRing(spiral: spiral, order: order, centre: centre, radius: radius))
            }
        }
        var volumes: [HelixVolume] = []
        for spec in recipe.volumes {
            volumes.append(HelixVolume(a: spec.centre, b: spec.centre, radius: spec.radius))
        }
        return try HarmonicHelixLevel(id: id, spirals: recipe.spirals, dials: recipe.dials, rings: rings,
                                      volumes: volumes, budget: budget, spin: recipe.spin)
    }

    // MARK: Generation

    /// A random recipe inside `shape`, drawing only from `random` in a fixed order (see the file header); nil when no
    /// fitting candidate is found (start distance impossible, ring spacing impossible, a volume without clearance
    /// after 8 tries, or a derived value the level refuses).
    ///
    /// Range: a shape within the data-model ranges (spirals 1 … 3, dials 1 … 2 per spiral, steps powers of two, rings
    /// 1 … 4, volumes 0 … 4, spin 0 … 256, samples ≥ 2). Deterministic: the same shape and generator state give the
    /// same recipe and leave the same state. Cost: O(spirals · samples · harmonics · hold) for the target samples plus
    /// O(volumes · 8 · spirals · hold · samples) clearance tests.
    public static func generate(_ shape: HelixBandShape, random: inout SeededRandom) -> HelixRecipe? {
        guard shape.spirals >= 1, shape.samples >= 2, !shape.steps.isEmpty else { return nil }
        var spirals: [HelixSpiral] = []
        var moving: [[(axis: HelixAxis, harmonic: Int)]] = []
        for index in 0..<shape.spirals {
            let drawn: (spiral: HelixSpiral, moving: [(axis: HelixAxis, harmonic: Int)]) =
                drawSpiral(shape, index: index, random: &random)
            spirals.append(drawn.spiral)
            moving.append(drawn.moving)
        }
        guard let dials = drawDials(shape, moving: moving, random: &random) else { return nil }
        var target: [Int] = []
        for dial in dials { target.append(random.int(0...(dial.steps - 1))) }
        guard let start = drawStart(shape, dials: dials, target: target, random: &random) else { return nil }
        var startedDials: [HelixDial] = []
        for index in 0..<dials.count {
            let dial: HelixDial = dials[index]
            startedDials.append(HelixDial(spiral: dial.spiral, axis: dial.axis, harmonic: dial.harmonic,
                                          steps: dial.steps, start: start[index]))
        }
        var ringSamples: [[Int]] = []
        for _ in 0..<shape.spirals {
            guard let samples = drawRingSamples(shape, random: &random) else { return nil }
            ringSamples.append(samples)
        }
        guard let spin = drawSpin(shape, random: &random) else { return nil }
        let volumes: [HelixVolumeSpec]
        do {
            let standIn: HelixRing = HelixRing(spiral: 0, order: 0, centre: GridPoint(x: 0, y: 0, z: 0), radius: 1)
            let provisional: HarmonicHelixLevel = try HarmonicHelixLevel(
                id: keyID, spirals: spirals, dials: startedDials, rings: [standIn], volumes: [], budget: 1,
                spin: spin)
            guard let drawn = drawVolumes(shape, level: provisional, target: target, ringSamples: ringSamples,
                                          random: &random) else { return nil }
            volumes = drawn
        } catch {
            return nil
        }
        return HelixRecipe(spirals: spirals, dials: startedDials, target: target, ringSamples: ringSamples,
                           ringMargin: generatedRingMargin, volumes: volumes, spin: spin, slack: shape.slack,
                           idea: nil, note: nil)
    }

    // MARK: Acceptance

    /// The acceptance checks of a candidate level in order (see the file header): the accepted witness, or the
    /// rejection with its key.
    ///
    /// Range: any checked level; `moves` any range. Deterministic. Cost: one `solveDetailed` within ``workBudget``
    /// (at most spirals + Σ per-spiral settings spiral checks), the contrast judgements and one replay.
    public static func accept(_ level: HarmonicHelixLevel,
                              moves: ClosedRange<Int>) -> Result<HelixWitness, HelixRejection> {
        let outcome: (HelixSolveResult, [Int])
        do {
            outcome = try HarmonicHelixSolver.solveDetailed(level, start: nil, budget: workBudget)
        } catch {
            return .failure(HelixRejection(reason: "undecided"))
        }
        let witness: HelixWitness
        switch outcome.0 {
        case .trivial: return .failure(HelixRejection(reason: "trivial"))
        case .unsolvable: return .failure(HelixRejection(reason: "unsolvable"))
        case .undecided: return .failure(HelixRejection(reason: "undecided"))
        case .solved(let found): witness = found
        }
        for ties in outcome.1 where ties != 1 { return .failure(HelixRejection(reason: "ambiguous")) }
        guard moves.contains(witness.moves) else { return .failure(HelixRejection(reason: "outOfBand")) }
        guard witness.moves <= level.budget else { return .failure(HelixRejection(reason: "overBudget")) }
        guard witness.contrast != nil else { return .failure(HelixRejection(reason: "noContrast")) }
        guard HarmonicHelixReplay.verify(level, witness: witness) else {
            return .failure(HelixRejection(reason: "unverified"))
        }
        return .success(witness)
    }

    /// The geometry key: the fingerprint of `level` rebuilt with id "hh-key" and every dial start 0 (same budget,
    /// spin and everything else), so levels differing only in id and start share it.
    ///
    /// Deterministic (64 lowercase hex characters). Cost: one level validation and one encoding.
    public static func geometryKey(_ level: HarmonicHelixLevel) -> String {
        var dials: [HelixDial] = []
        for dial in level.dials {
            dials.append(HelixDial(spiral: dial.spiral, axis: dial.axis, harmonic: dial.harmonic, steps: dial.steps,
                                   start: 0))
        }
        do {
            let keyed: HarmonicHelixLevel = try HarmonicHelixLevel(
                id: keyID, spirals: level.spirals, dials: dials, rings: level.rings, volumes: level.volumes,
                budget: level.budget, spin: level.spin, certifiedImpossible: level.certifiedImpossible)
            return keyed.fingerprint
        } catch {
            preconditionFailure("a checked level with starts 0 is always valid: \(error)")
        }
    }

    /// Which ideas a level uses (spec FR-008 definitions); oneDial always.
    ///
    /// `ringOrder` when a spiral has 2 or more rings; `twoDials` when a spiral has 2 or more dials; `volume` with a
    /// volume; `twoSpirals` with 2 or more spirals; `threeSpirals` with 3; `spin` when spin > 0; never `practice`.
    /// Deterministic; cost O(spirals · (rings + dials)).
    public static func ideas(of level: HarmonicHelixLevel) -> Set<HelixIdea> {
        var result: Set<HelixIdea> = [.oneDial]
        for spiral in 0..<level.spirals.count {
            var rings: Int = 0
            for ring in level.rings where ring.spiral == spiral { rings += 1 }
            if rings >= 2 { result.insert(.ringOrder) }
            var dials: Int = 0
            for dial in level.dials where dial.spiral == spiral { dials += 1 }
            if dials >= 2 { result.insert(.twoDials) }
        }
        if !level.volumes.isEmpty { result.insert(.volume) }
        if level.spirals.count >= 2 { result.insert(.twoSpirals) }
        if level.spirals.count >= 3 { result.insert(.threeSpirals) }
        if level.spin > 0 { result.insert(.spin) }
        return result
    }

    // MARK: Compilation

    /// One accepted level before ordering.
    private struct Accepted {
        let recipe: HelixRecipe
        let witness: HelixWitness
        let key: String
    }

    /// Compiles `manifest` into the 100-level curriculum (see the file header and the contract).
    ///
    /// Deterministic: a pure function of the manifest (no clock, no system random source, no file input).
    /// Cost: at most 80 · attempts candidates, each one generation, two level builds and one acceptance (≤ 3 · 256 + 3
    /// spiral checks under the standard shapes), plus 100 final builds and one variety plan.
    /// - Throws: ``HelixCurriculumError/recipe(index:reason:)`` for an authored recipe that is refused (the level's
    ///   reason code), whose target does not solve ("targetFails"), that fails acceptance (the rejection key) or that
    ///   repeats a geometry key ("duplicate"); ``HelixCurriculumError/exhausted(band:level:rejections:)`` for a
    ///   generated level without an accepted attempt, with that level's rejection counts.
    public static func compile(_ manifest: HelixCurriculumManifest) throws(HelixCurriculumError) -> HelixCurriculum {
        let perBand: Int = HelixCurriculumManifest.perBand
        let authoredPerBand: Int = HelixCurriculumManifest.authoredPerBand
        var seen: Set<String> = []
        var totals: [String: Int] = [:]
        var ordered: [(recipe: HelixRecipe, witness: HelixWitness)] = []
        for band in 0..<manifest.shapes.count {
            let shape: HelixBandShape = manifest.shapes[band]
            for position in 0..<authoredPerBand {
                let authoredIndex: Int = band * authoredPerBand + position
                let recipe: HelixRecipe = manifest.authored[authoredIndex]
                let witness: HelixWitness = try checkAuthored(recipe, index: authoredIndex, seen: &seen)
                ordered.append((recipe: recipe, witness: witness))
            }
            var generated: [Accepted] = []
            for position in authoredPerBand..<perBand {
                let index: Int = band * perBand + position
                var counts: [String: Int] = [:]
                let levelSeed: UInt64 = SeedDerivation.derive(manifest.seed, index: UInt64(index))
                var found: Accepted? = nil
                for attempt in 0..<max(0, shape.attempts) {
                    var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(levelSeed,
                                                                                        index: UInt64(attempt)))
                    switch candidate(shape, random: &random, seen: seen) {
                    case .success(let accepted):
                        found = accepted
                    case .failure(let rejection):
                        counts[rejection.reason, default: 0] += 1
                    }
                    if found != nil { break }
                }
                for (key, value) in counts { totals[key, default: 0] += value }
                guard let accepted = found else { throw .exhausted(band: band, level: index, rejections: counts) }
                seen.insert(accepted.key)
                generated.append(accepted)
            }
            generated.sort { (a: Accepted, b: Accepted) -> Bool in
                a.witness.moves != b.witness.moves ? a.witness.moves < b.witness.moves : a.key < b.key
            }
            for accepted in generated { ordered.append((recipe: accepted.recipe, witness: accepted.witness)) }
        }
        let entries: [HelixCurriculumEntry] = try finalEntries(manifest, ordered: ordered)
        return HelixCurriculum(id: manifest.id, seed: manifest.seed, entries: entries, rejections: totals)
    }

    /// Checks one authored recipe at budget 50 and records its geometry key.
    private static func checkAuthored(_ recipe: HelixRecipe, index: Int,
                                      seen: inout Set<String>) throws(HelixCurriculumError) -> HelixWitness {
        let level: HarmonicHelixLevel
        do throws(HarmonicHelixError) {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            throw .recipe(index: index, reason: error.reasonCode)
        }
        guard HarmonicHelixField.judge(level, steps: recipe.target).isSolved else {
            throw .recipe(index: index, reason: "targetFails")
        }
        let witness: HelixWitness
        switch accept(level, moves: 1...solveBudget) {
        case .success(let found): witness = found
        case .failure(let rejection): throw .recipe(index: index, reason: rejection.reason)
        }
        let key: String = geometryKey(level)
        guard seen.insert(key).inserted else { throw .recipe(index: index, reason: "duplicate") }
        return witness
    }

    /// One generation attempt: the accepted candidate or the rejection key.
    private static func candidate(_ shape: HelixBandShape, random: inout SeededRandom,
                                  seen: Set<String>) -> Result<Accepted, HelixRejection> {
        guard let recipe = generate(shape, random: &random) else {
            return .failure(HelixRejection(reason: "noCandidate"))
        }
        let level: HarmonicHelixLevel
        do {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            return .failure(HelixRejection(reason: "invalidLevel"))
        }
        guard HarmonicHelixField.judge(level, steps: recipe.target).isSolved else {
            return .failure(HelixRejection(reason: "targetFails"))
        }
        let witness: HelixWitness
        switch accept(level, moves: shape.moves) {
        case .success(let found): witness = found
        case .failure(let rejection): return .failure(rejection)
        }
        let key: String = geometryKey(level)
        guard !seen.contains(key) else { return .failure(HelixRejection(reason: "duplicate")) }
        return .success(Accepted(recipe: recipe, witness: witness, key: key))
    }

    /// The entries in final order: ids hh-001 …, final budgets, witness fields and variety.
    private static func finalEntries(
        _ manifest: HelixCurriculumManifest, ordered: [(recipe: HelixRecipe, witness: HelixWitness)]
    ) throws(HelixCurriculumError) -> [HelixCurriculumEntry] {
        let perBand: Int = HelixCurriculumManifest.perBand
        var seeds: [UInt64] = []
        var bands: [Int] = []
        for index in 0..<ordered.count {
            seeds.append(SeedDerivation.derive(manifest.seed, index: UInt64(index)))
            bands.append(index / perBand)
        }
        let varieties: [LevelVariety] = LevelVarietyPlanner.plan(varietySpec, seeds: seeds, bands: bands)
        var entries: [HelixCurriculumEntry] = []
        for index in 0..<ordered.count {
            let recipe: HelixRecipe = ordered[index].recipe
            let witness: HelixWitness = ordered[index].witness
            let id: String = String(format: "hh-%03d", index + 1)
            let budget: Int = min(solveBudget, witness.moves + recipe.slack)
            let level: HarmonicHelixLevel
            do throws(HarmonicHelixError) {
                level = try Self.level(from: recipe, id: id, budget: budget)
            } catch {
                throw .recipe(index: index, reason: error.reasonCode)
            }
            entries.append(HelixCurriculumEntry(
                index: index, band: index / perBand, level: level, target: witness.target, turns: witness.turns,
                moves: witness.moves, solvingSettings: witness.solvingSettings, contrast: witness.contrast,
                idea: recipe.idea, note: recipe.note, palette: varieties[index].paletteID,
                variety: varieties[index].values))
        }
        return entries
    }

    /// The variety specification of the curriculum (research D5).
    static var varietySpec: VarietySpec {
        do {
            return try VarietySpec(scope: "r03-g01", palettes: ["aurora", "ember", "tide", "verdant", "dusk"],
                                   ranges: [VarietyRange(name: "glow", lower: 0.6, upper: 1.0),
                                            VarietyRange(name: "hueShift", lower: -0.08, upper: 0.08),
                                            VarietyRange(name: "braidTwist", lower: 0.0, upper: 0.3)])
        } catch {
            preconditionFailure("the fixed variety specification is valid: \(error)")
        }
    }

    // MARK: Generation helpers

    /// One spiral of `shape` and its moving harmonics (axis, index) the dials may turn.
    private static func drawSpiral(
        _ shape: HelixBandShape, index: Int, random: inout SeededRandom
    ) -> (spiral: HelixSpiral, moving: [(axis: HelixAxis, harmonic: Int)]) {
        let low: Int = max(1, shape.harmonics.lowerBound)
        let high: Int = max(low, min(HarmonicKernel.maxCount - 1, shape.harmonics.upperBound))
        let xCount: Int = random.int(low...high)
        let yCount: Int = random.int(low...high)
        var xs: [Harmonic] = []
        for _ in 0..<xCount { xs.append(drawHarmonic(random: &random)) }
        var ys: [Harmonic] = []
        for i in 0..<yCount {
            let drawn: Harmonic = drawHarmonic(random: &random)
            if i == 0 {
                let phase: Int32 = (xs[0].phase + 16_384) & 0xFFFF
                ys.append(Harmonic(amplitude: drawn.amplitude, frequency: xs[0].frequency, phase: phase))
            } else {
                ys.append(drawn)
            }
        }
        var moving: [(axis: HelixAxis, harmonic: Int)] = []
        for i in 0..<xCount { moving.append((.x, i)) }
        for i in 0..<yCount { moving.append((.y, i)) }
        if let offset = offset(spiral: index, of: shape.spirals) {
            xs.append(Harmonic(amplitude: Int32(offset), frequency: 0, phase: 16_384))
        }
        let spiral: HelixSpiral = HelixSpiral(x: xs, y: ys, rise: generatedRise, samples: shape.samples)
        return (spiral, moving)
    }

    /// The constant x offset of spiral `index` of `count`: none for a single spiral; −, + for two; −, none, + for
    /// three.
    static func offset(spiral index: Int, of count: Int) -> Int? {
        switch count {
        case 2: return index == 0 ? -spiralOffset : spiralOffset
        case 3: return index == 1 ? nil : (index == 0 ? -spiralOffset : spiralOffset)
        default: return nil
        }
    }

    /// One moving harmonic: amplitude ±(4,096 … 16,384), a frequency from the list, a random phase.
    private static func drawHarmonic(random: inout SeededRandom) -> Harmonic {
        let magnitude: Int = random.int(generatedAmplitudes)
        let negative: Bool = random.int(0...1) == 1
        let frequency: Int = generatedFrequencies[random.int(0...(generatedFrequencies.count - 1))]
        let phase: Int = random.int(0...65_535)
        return Harmonic(amplitude: Int32(negative ? -magnitude : magnitude), frequency: Int32(frequency),
                        phase: Int32(phase))
    }

    /// The dials of every spiral (start 0 for now): a count in the shape's range, distinct moving harmonics, steps
    /// with the spiral's product at most `maxSettingsPerSpiral`; nil when no steps fit.
    private static func drawDials(_ shape: HelixBandShape, moving: [[(axis: HelixAxis, harmonic: Int)]],
                                  random: inout SeededRandom) -> [HelixDial]? {
        var dials: [HelixDial] = []
        let smallest: Int = shape.steps.min() ?? 1
        for spiral in 0..<moving.count {
            let low: Int = max(1, shape.dialsPerSpiral.lowerBound)
            let high: Int = min(moving[spiral].count, shape.dialsPerSpiral.upperBound)
            guard low <= high else { return nil }
            let count: Int = random.int(low...high)
            var pool: [(axis: HelixAxis, harmonic: Int)] = moving[spiral]
            var product: Int = 1
            for j in 0..<count {
                let remaining: Int = count - 1 - j
                var reserve: Int = 1
                for _ in 0..<remaining { reserve *= smallest }
                var choices: [Int] = []
                for steps in shape.steps where product * steps * reserve <= shape.maxSettingsPerSpiral {
                    choices.append(steps)
                }
                guard !choices.isEmpty else { return nil }
                let steps: Int = choices[random.int(0...(choices.count - 1))]
                product *= steps
                let pick: Int = random.int(0...(pool.count - 1))
                let aim: (axis: HelixAxis, harmonic: Int) = pool.remove(at: pick)
                dials.append(HelixDial(spiral: spiral, axis: aim.axis, harmonic: aim.harmonic, steps: steps,
                                       start: 0))
            }
        }
        return dials
    }

    /// Start steps whose total circular distance from `target` lies in the shape's moves; nil when impossible.
    private static func drawStart(_ shape: HelixBandShape, dials: [HelixDial], target: [Int],
                                  random: inout SeededRandom) -> [Int]? {
        var caps: [Int] = []
        var capacity: Int = 0
        for dial in dials {
            caps.append(dial.steps / 2)
            capacity += dial.steps / 2
        }
        let low: Int = max(0, shape.moves.lowerBound)
        let high: Int = min(capacity, shape.moves.upperBound)
        guard low <= high else { return nil }
        var remaining: Int = random.int(low...high)
        var start: [Int] = []
        for index in 0..<dials.count {
            var rest: Int = 0
            for later in (index + 1)..<dials.count { rest += caps[later] }
            let lower: Int = max(0, remaining - rest)
            let upper: Int = min(caps[index], remaining)
            let distance: Int = random.int(lower...upper)
            remaining -= distance
            let steps: Int = dials[index].steps
            let sign: Int = random.int(0...1) == 1 ? -1 : 1
            start.append(((target[index] + sign * distance) % steps + steps) % steps)
        }
        return start
    }

    /// Ring sample indices: a count in the shape's range, strictly increasing, at least 3 apart, within
    /// 2 … samples − 3; nil when they cannot fit.
    private static func drawRingSamples(_ shape: HelixBandShape, random: inout SeededRandom) -> [Int]? {
        let low: Int = max(1, shape.ringsPerSpiral.lowerBound)
        let high: Int = max(low, shape.ringsPerSpiral.upperBound)
        let count: Int = random.int(low...high)
        let first: Int = 2
        let last: Int = shape.samples - 3
        guard last - first >= ringGap * (count - 1) else { return nil }
        var result: [Int] = []
        var next: Int = first
        for j in 0..<count {
            let upper: Int = last - ringGap * (count - 1 - j)
            let k: Int = random.int(next...upper)
            result.append(k)
            next = k + ringGap
        }
        return result
    }

    /// A spin in the shape's range that is a multiple of 16; nil when the range holds none.
    private static func drawSpin(_ shape: HelixBandShape, random: inout SeededRandom) -> Int? {
        let low: Int = (max(0, shape.spin.lowerBound) + 15) / 16
        let high: Int = max(0, shape.spin.upperBound) / 16
        guard low <= high else { return nil }
        return random.int(low...high) * 16
    }

    /// Sphere volumes near the target with clearance (see the file header); nil when one does not fit in 8 tries.
    private static func drawVolumes(_ shape: HelixBandShape, level: HarmonicHelixLevel, target: [Int],
                                    ringSamples: [[Int]], random: inout SeededRandom) -> [HelixVolumeSpec]? {
        let low: Int = max(0, shape.volumes.lowerBound)
        let high: Int = max(low, shape.volumes.upperBound)
        let count: Int = random.int(low...high)
        if count == 0 { return [] }
        var ticks: [[[GridPoint]]] = []
        for spiral in 0..<level.spirals.count {
            ticks.append(holdSamples(level, spiral: spiral, steps: target))
        }
        var result: [HelixVolumeSpec] = []
        for _ in 0..<count {
            var placed: HelixVolumeSpec? = nil
            for _ in 0..<volumeTries {
                let spiral: Int = random.int(0...(level.spirals.count - 1))
                var free: [Int] = []
                for k in 0..<level.spirals[spiral].samples where !ringSamples[spiral].contains(k) { free.append(k) }
                guard !free.isEmpty else { continue }
                let k: Int = free[random.int(0...(free.count - 1))]
                let radius: Int = random.int(generatedVolumeRadii)
                let point: GridPoint = ticks[spiral][0][k]
                var spread: Int = 0
                for tick in ticks[spiral] { spread = max(spread, squaredDistance(tick[k], point)) }
                let reach: Int = radius + volumeClearance + volumeGap + ceilSquareRoot(spread)
                let centre: GridPoint = outward(point, axisX: offset(spiral: spiral, of: level.spirals.count) ?? 0,
                                                distance: reach)
                if clears(centre, radius: radius + volumeClearance, ticks: ticks) {
                    placed = HelixVolumeSpec(centre: centre, radius: radius)
                    break
                }
            }
            guard let volume = placed else { return nil }
            result.append(volume)
        }
        return result
    }

    /// `point` moved `distance` grid units away from the spiral axis (x = axisX, y = 0) in the xy plane (along +x
    /// when the point lies on the axis), rounded half away from zero.
    private static func outward(_ point: GridPoint, axisX: Int, distance: Int) -> GridPoint {
        let dx: Double = Double(point.x - axisX)
        let dy: Double = Double(point.y)
        let length: Double = (dx * dx + dy * dy).squareRoot()
        if length == 0 { return GridPoint(x: point.x + distance, y: point.y, z: point.z) }
        let x: Int = Int((Double(point.x) + dx / length * Double(distance)).rounded(.toNearestOrAwayFromZero))
        let y: Int = Int((Double(point.y) + dy / length * Double(distance)).rounded(.toNearestOrAwayFromZero))
        return GridPoint(x: x, y: y, z: point.z)
    }

    /// Whether a sphere at `centre` is certainly farther than `reach` from every segment of every spiral at every
    /// hold tick: exact integer squared distances to the sample points first, then `SegmentDistance` verdicts.
    static func clears(_ centre: GridPoint, radius reach: Int, ticks: [[[GridPoint]]]) -> Bool {
        guard HarmonicHelixLevel.coordinateRange.contains(centre.x),
              HarmonicHelixLevel.coordinateRange.contains(centre.y),
              HarmonicHelixLevel.coordinateRange.contains(centre.z) else { return false }
        let reachSquared: Int = reach * reach
        for spiral in ticks {
            for points in spiral {
                for point in points where squaredDistance(point, centre) <= reachSquared { return false }
            }
        }
        let c: Vec3 = vector(centre)
        guard let axis = try? Segment3(c, c) else { return false }
        for spiral in ticks {
            for points in spiral {
                for j in 0..<(points.count - 1) {
                    guard let segment = try? Segment3(vector(points[j]), vector(points[j + 1])) else { return false }
                    let d2: Double = SegmentDistance.squared(point: c, segment: segment)
                    let bound: Double = SegmentDistance.bound(segment, axis)
                    guard let verdict = try? SegmentDistance.verdict(distanceSquared: d2, radius: Double(reach),
                                                                     bound: bound),
                          verdict == .outside else { return false }
                }
            }
        }
        return true
    }

    // MARK: Exact helpers

    /// The samples of `spiral` at `steps` for spin ticks 0 … hold − 1.
    static func holdSamples(_ level: HarmonicHelixLevel, spiral: Int, steps: [Int]) -> [[GridPoint]] {
        var result: [[GridPoint]] = []
        for tick in 0..<HarmonicHelixLevel.hold {
            result.append(HarmonicHelixField.samples(level, spiral: spiral, steps: steps, spinTick: tick))
        }
        return result
    }

    /// The componentwise mean of `points` rounded half away from zero (exact integers).
    static func roundedMean(_ points: [GridPoint]) -> GridPoint {
        var sx: Int = 0
        var sy: Int = 0
        var sz: Int = 0
        for point in points {
            sx += point.x
            sy += point.y
            sz += point.z
        }
        let n: Int = points.count
        return GridPoint(x: roundedQuotient(sx, n), y: roundedQuotient(sy, n), z: roundedQuotient(sz, n))
    }

    /// value / divisor (divisor > 0) rounded half away from zero: `GridPoint.roundedQuotient` on Int64 (Int is
    /// 64-bit on every supported platform, so the conversions are exact).
    static func roundedQuotient(_ value: Int, _ divisor: Int) -> Int {
        Int(GridPoint.roundedQuotient(Int64(value), Int64(divisor)))
    }

    /// The exact squared distance between two grid points.
    static func squaredDistance(_ a: GridPoint, _ b: GridPoint) -> Int {
        let dx: Int = a.x - b.x
        let dy: Int = a.y - b.y
        let dz: Int = a.z - b.z
        return dx * dx + dy * dy + dz * dz
    }

    /// The smallest r ≥ 0 with r² ≥ `value` (value ≥ 0), exact.
    static func ceilSquareRoot(_ value: Int) -> Int {
        if value <= 0 { return 0 }
        var r: Int = Int(Double(value).squareRoot())
        while r * r < value { r += 1 }
        while r > 0 && (r - 1) * (r - 1) >= value { r -= 1 }
        return r
    }

    /// The exact `Double` vector of a grid point.
    private static func vector(_ point: GridPoint) -> Vec3 {
        Vec3(Double(point.x), Double(point.y), Double(point.z))
    }
}
