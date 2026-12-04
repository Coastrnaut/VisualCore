// RippleClockworkCompiler — feature R03-G02-03 T-R03G0203-005 (agent A) (FR-R03G0203-001 … 008; SC-R03G0203-001 …
// 003, 005; clarifications 2, 3, 4 and 5; research D1, D2, D3, D5; contract
// specs/r03-g02-03-procedural-level-compiler-and-autho/contracts/curriculum.md). The compiler of the Ripple Clockwork
// curriculum: the exact level of a recipe, the seeded recipe generator of a band shape, the acceptance checks, the
// geometry key, the idea tags a level uses and the deterministic compilation of a manifest (or one band of it) into
// levels.
//
// Level of a recipe (research D2): a shell level with the recipe's id, gears, dials and selectors and one stand-in node
// validates them and gives the effective gears of the target (`RippleClockworkField.effectiveGears`). Node i sits at
// tick T_i: the 5 hold-tick positions p_h = position(target gears, (T_i + h) mod 512), h = 0 … 4, give the centre
// (componentwise mean rounded half away from zero) and the radius ⌈max_h |p_h − centre|⌉ + margin (exact Int64
// squared distances and an exact integer square root rounded up). A volume spec (tick, offset, axis, radius) gives the
// capsule a = position(target gears, tick) + offset, b = a + axis. Check order: the shell (id, gears, dials, ratios,
// controls), the target (one in-range step per dial, `dial(index:reason: "target")`, then one in-range index per
// selector, `ratio(index:reason: "target")`), each node tick (`node(index:reason: "tick")`) and margin
// (`node(index:reason: "radius")`), each volume tick (`volume(index:reason: "tick")`), offset (`"a"`) and axis
// (`"b"`) beyond ±2,000,000, then the final level (nodes, volumes, budget).
//
// Generation (research D3, spec clarification 4): gear count in the shape's range; gear 0 radius 16,384 … 32,768, each
// next radius ⌊previous · u / 100⌋ with u in 30 … 70, at least 256; lift within ±⌊radius / 4⌋; base ratios distinct
// from 1 … 5 (1 … 8 beyond 5 gears); base phases 0 … 65,535. Dials on gears 0, 1, … (the largest), steps from the
// shape's list; selectors on the last gears in gear order, each with the shape's count of distinct sorted ratios from
// 1 … 8; at most 2,048 settings. Target random; start drawn uniformly, up to 64 times, until its move cost lies in the
// shape's moves (else nil). Node count in the shape's range, ticks increasing with at least 16 free ticks between hold
// windows (also across the wrap 511 → 0). Volume count in the shape's range; each at a tick more than 8 ticks
// (circular) from every hold tick (up to 16 tries, else nil), radius 2,048 … 6,144, offset from the target position
// at that tick outward from the centroid of the target's 512-tick cycle by clearance + radius, axis components within
// ±⌊radius / 2⌋. Margin and slack are the shape's; idea and note nil. Every draw comes from the given `SeededRandom`
// in this fixed order: gears, dials, selectors, target, start, nodes, volumes.
//
// Acceptance order (plan §Architecture): the target solves (`judge`) or "targetFails"; `solveDetailed` with the
// 1,000,000 work budget → "trivial", "unsolvable", "undecided"; a minimal-cost solving count other than 1 →
// "ambiguous"; moves outside the range → "outOfBand"; moves + slack above 50 → "overBudget"; no contrast →
// "noContrast"; `RippleClockworkReplay.verify` on the level rebuilt with budget min(50, moves + slack) false →
// "unverified". Since the target is judged first, "unsolvable" cannot follow a solving target; it stays as a
// fail-closed key.
//
// Compilation (clarifications 3, 4, 5; research D5): per band the authored recipes first (2 per band, in written order;
// checked at budget 50 with moves 1 … 50, refused with `recipe(index:reason:)`), then 18 generated levels, filled by
// the shared `CurriculumBandFiller` (R03-G03-03): attempt k of global level i seeded with derive(levelSeed(i), k) where
// levelSeed(i) = derive(seed, i) (exactly `LevelManifest.levelSeed`); rejection keys noCandidate, invalidLevel,
// targetFails, trivial, unsolvable, undecided, ambiguous, outOfBand, overBudget, noContrast, unverified, duplicate
// (fingerprint or geometry key already seen in the band). Generated levels are sorted by (moves, fingerprint of the
// "rc-key" level); ids rc-001 … rc-100 from the global index; final budget min(50, moves + slack); variety from
// `LevelVarietyPlanner` over all levels of the manifest, so `compileBand` depends only on the manifest and the band
// index and `compile` equals the concatenation of its bands. Integers only in the rules; no clock, no system random
// source, no file input.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Why a candidate level was rejected: one of the stable rejection keys.
///
/// Keys: "noCandidate", "invalidLevel", "targetFails", "trivial", "unsolvable", "undecided", "ambiguous",
/// "outOfBand", "overBudget", "noContrast", "unverified", "duplicate". Cost: O(1).
public struct ClockRejection: Error, Sendable, Equatable {
    /// The rejection key.
    public let reason: String

    /// A rejection with `reason` (not checked). Cost: O(1).
    public init(reason: String) {
        self.reason = reason
    }
}

/// The Ripple Clockwork level compiler (see the file header for the rules). Pure and deterministic.
public enum RippleClockworkCompiler {
    /// The solver work budget per candidate: 1,000,000 visited search nodes.
    public static let workBudget: Int = 1_000_000

    /// The id of the solve and geometry-key levels.
    static let keyID: String = "rc-key"
    /// The budget levels are solved with before their final budget is known (also the largest budget).
    static let solveBudget: Int = 50
    /// The authored recipes per band.
    static let authoredPerBand: Int = 2
    /// The largest setting count of a generated level.
    static let maxSettings: Int = 2_048
    /// The tries for a start whose cost lies in the shape's moves.
    static let startTries: Int = 64
    /// The free ticks required between two hold windows of a generated level.
    static let nodeGap: Int = 16
    /// The circular distance a generated volume's tick keeps beyond every hold tick.
    static let volumeTickGap: Int = 8
    /// The tries per generated volume tick.
    static let volumeTries: Int = 16
    /// The radius range of generated volumes.
    static let generatedVolumeRadii: ClosedRange<Int> = 2_048...6_144
    /// The radius range of a generated gear 0.
    static let firstGearRadii: ClosedRange<Int> = 16_384...32_768
    /// The percentage range of each next generated gear radius.
    static let radiusFalloff: ClosedRange<Int> = 30...70
    /// The smallest generated gear radius.
    static let smallestGearRadius: Int = 256
    /// The largest offset or axis component a recipe volume may carry (keeps the sums exact).
    static let offsetLimit: Int = 2_000_000

    // MARK: Level of a recipe

    /// The exact level of `recipe` with `id` and `budget`: nodes centred on the target's hold-tick positions, volumes
    /// placed relative to the target's path (research D2; see the file header).
    ///
    /// Range: any recipe; refused values throw. Deterministic and identical on every platform (integer positions,
    /// exact rounding and square roots). Cost: O((nodes · 5 + volumes) · gears) positions plus two level validations.
    /// - Throws: the first ``RippleClockworkError`` in the order of the file header.
    public static func level(from recipe: ClockRecipe, id: String,
                             budget: Int) throws(RippleClockworkError) -> RippleClockworkLevel {
        let shell: RippleClockworkLevel = try shellLevel(id: id, gears: recipe.gears, dials: recipe.dials,
                                                         ratios: recipe.ratios)
        try checkTarget(recipe.target, level: shell)
        let gears: [ClockGear] = RippleClockworkField.effectiveGears(shell, recipe.target)
        var nodes: [ClockNode] = []
        for index in 0..<recipe.nodeTicks.count {
            let tick: Int = recipe.nodeTicks[index]
            guard RippleClockworkLevel.ticks.contains(tick) else { throw .node(index: index, reason: "tick") }
            let limit: Int = RippleClockworkLevel.radii.upperBound
            guard recipe.margin >= -limit && recipe.margin <= limit else {
                throw .node(index: index, reason: "radius")
            }
            let points: [GridPoint] = holdPositions(gears, tick: tick)
            let centre: GridPoint = roundedMean(points)
            var farthest: Int64 = 0
            for point in points { farthest = max(farthest, squaredDistance(point, centre)) }
            let radius: Int = Int(ceilSquareRoot(farthest)) + recipe.margin
            nodes.append(ClockNode(order: index, centre: centre, radius: radius, tick: tick))
        }
        var volumes: [ClockVolume] = []
        for index in 0..<recipe.volumes.count {
            let spec: ClockVolumeSpec = recipe.volumes[index]
            guard RippleClockworkLevel.ticks.contains(spec.tick) else { throw .volume(index: index, reason: "tick") }
            guard bounded(spec.offset) else { throw .volume(index: index, reason: "a") }
            guard bounded(spec.axis) else { throw .volume(index: index, reason: "b") }
            let p: GridPoint = RippleClockworkField.position(gears, tick: spec.tick)
            let a: GridPoint = GridPoint(x: p.x + spec.offset.x, y: p.y + spec.offset.y, z: p.z + spec.offset.z)
            let b: GridPoint = GridPoint(x: a.x + spec.axis.x, y: a.y + spec.axis.y, z: a.z + spec.axis.z)
            volumes.append(ClockVolume(a: a, b: b, radius: spec.radius))
        }
        return try RippleClockworkLevel(id: id, gears: recipe.gears, dials: recipe.dials, ratios: recipe.ratios,
                                        nodes: nodes, volumes: volumes, budget: budget)
    }

    // MARK: Generation

    /// A random recipe inside `shape`, drawing only from `random` in a fixed order (see the file header); nil when no
    /// fitting candidate is found (a shape outside the level ranges, more than 2,048 settings, no start with a cost
    /// in the shape's moves after 64 tries, or no free volume tick after 16 tries).
    ///
    /// Range: any shape; one within the data-model ranges (gears 1 … 8, dials and selectors at most the gear count,
    /// steps powers of two 4 … 1,024, ratio choices 2 … 8, nodes 1 … 12, volumes 0 … 16) gives recipes. Deterministic:
    /// the same shape and generator state give the same recipe and leave the same state. Cost: O(gears + controls ·
    /// 64 + nodes · 5 · gears) positions plus one 512-position cycle when the recipe has volumes.
    public static func generate(_ shape: ClockBandShape, random: inout SeededRandom) -> ClockRecipe? {
        guard fits(shape) else { return nil }
        let gears: [ClockGear] = drawGears(shape, random: &random)
        var dials: [PhaseDial] = []
        var settings: Int = 1
        for d in 0..<shape.dials {
            let steps: Int = shape.steps[random.int(0...(shape.steps.count - 1))]
            dials.append(PhaseDial(gear: d, steps: steps, start: 0))
            settings = min(settings * steps, maxSettings + 1)
        }
        var allowed: [[Int]] = []
        for _ in 0..<shape.selectors {
            allowed.append(drawRatios(count: shape.ratioChoices, random: &random))
            settings = min(settings * shape.ratioChoices, maxSettings + 1)
        }
        guard settings <= maxSettings else { return nil }
        var targetSteps: [Int] = []
        for dial in dials { targetSteps.append(random.int(0...(dial.steps - 1))) }
        var targetIndices: [Int] = []
        for list in allowed { targetIndices.append(random.int(0...(list.count - 1))) }
        let target: ClockSettings = ClockSettings(dialSteps: targetSteps, ratioIndices: targetIndices)
        var selectors: [RatioSelector] = []
        for s in 0..<allowed.count {
            selectors.append(RatioSelector(gear: gears.count - allowed.count + s, allowed: allowed[s], start: 0))
        }
        guard let start = drawStart(shape, dials: dials, selectors: selectors, target: target,
                                    random: &random) else { return nil }
        var startedDials: [PhaseDial] = []
        for d in 0..<dials.count {
            startedDials.append(PhaseDial(gear: dials[d].gear, steps: dials[d].steps, start: start.dialSteps[d]))
        }
        var startedSelectors: [RatioSelector] = []
        for s in 0..<selectors.count {
            startedSelectors.append(RatioSelector(gear: selectors[s].gear, allowed: selectors[s].allowed,
                                                  start: start.ratioIndices[s]))
        }
        let nodeTicks: [Int] = drawNodeTicks(shape, random: &random)
        let shell: RippleClockworkLevel
        do {
            shell = try shellLevel(id: keyID, gears: gears, dials: startedDials, ratios: startedSelectors)
        } catch {
            return nil
        }
        let targetGears: [ClockGear] = RippleClockworkField.effectiveGears(shell, target)
        guard let volumes = drawVolumes(shape, gears: targetGears, nodeTicks: nodeTicks,
                                        random: &random) else { return nil }
        return ClockRecipe(gears: gears, dials: startedDials, ratios: startedSelectors, target: target,
                           nodeTicks: nodeTicks, margin: shape.margin, volumes: volumes, slack: shape.slack,
                           idea: nil, note: nil)
    }

    // MARK: Acceptance

    /// The acceptance checks of a candidate level in order (see the file header): the accepted witness, or the
    /// rejection with its key. The duplicate check needs the compilation's history and is made there.
    ///
    /// Range: any checked level; `target` any settings (a wrong shape or an out-of-range value is "targetFails");
    /// `moves` any range; `slack` any integer. Deterministic. Cost: one judgement, one `solveDetailed` within
    /// ``workBudget``, the contrast judgements, one level validation and one replay.
    public static func accept(_ level: RippleClockworkLevel, target: ClockSettings, moves: ClosedRange<Int>,
                              slack: Int) -> Result<ClockWitness, ClockRejection> {
        guard inRange(target, level: level), RippleClockworkField.judge(level, target).isSolved else {
            return .failure(ClockRejection(reason: "targetFails"))
        }
        let outcome: (ClockSolveResult, Int)
        do {
            outcome = try RippleClockworkSolver.solveDetailed(level, start: nil, budget: workBudget)
        } catch {
            return .failure(ClockRejection(reason: "undecided"))
        }
        let witness: ClockWitness
        switch outcome.0 {
        case .trivial: return .failure(ClockRejection(reason: "trivial"))
        case .unsolvable: return .failure(ClockRejection(reason: "unsolvable"))
        case .undecided: return .failure(ClockRejection(reason: "undecided"))
        case .solved(let found): witness = found
        }
        guard outcome.1 == 1 else { return .failure(ClockRejection(reason: "ambiguous")) }
        guard moves.contains(witness.moveCount) else { return .failure(ClockRejection(reason: "outOfBand")) }
        guard witness.moveCount + slack <= solveBudget else {
            return .failure(ClockRejection(reason: "overBudget"))
        }
        guard witness.contrast != nil else { return .failure(ClockRejection(reason: "noContrast")) }
        guard let finalLevel = rebudgeted(level, budget: min(solveBudget, witness.moveCount + slack)),
              RippleClockworkReplay.verify(finalLevel, witness: witness) else {
            return .failure(ClockRejection(reason: "unverified"))
        }
        return .success(witness)
    }

    /// The geometry key: the fingerprint of `level` rebuilt with id "rc-key", every dial start 0 and every selector
    /// start 0 (same gears, nodes, volumes, budget and certificate), so levels differing only in id and starts share
    /// it.
    ///
    /// Deterministic (64 lowercase hex characters). Cost: one level validation and one encoding.
    public static func geometryKey(_ level: RippleClockworkLevel) -> String {
        Self.key(level, budget: level.budget)
    }

    /// Which ideas a level uses (data model, spec clarification 4); `oneDial` always, never `practice`.
    ///
    /// `nodeOrder` with 2 or more nodes; `twoDials` with 2 or more dials; `volume` with a volume; `ratio` with a
    /// selector; `threeDials` with 3 or more dials; `twoRatios` with 2 or more selectors. Deterministic; cost O(1).
    public static func ideas(_ level: RippleClockworkLevel) -> Set<ClockIdea> {
        var result: Set<ClockIdea> = [.oneDial]
        if level.nodes.count >= 2 { result.insert(.nodeOrder) }
        if level.dials.count >= 2 { result.insert(.twoDials) }
        if !level.volumes.isEmpty { result.insert(.volume) }
        if !level.ratios.isEmpty { result.insert(.ratio) }
        if level.dials.count >= 3 { result.insert(.threeDials) }
        if level.ratios.count >= 2 { result.insert(.twoRatios) }
        return result
    }

    // MARK: Compilation

    /// One accepted level before ordering.
    private struct Accepted: Sendable {
        let recipe: ClockRecipe
        let witness: ClockWitness
        /// The fingerprint of the "rc-key" level at budget 50 (the sort key after the moves).
        let fingerprint: String
        let key: String
    }

    /// Compiles `manifest` into its curriculum: the concatenation of ``compileBand(_:band:)`` for every band, the
    /// summed rejection counts, and a final check that no geometry key repeats across bands.
    ///
    /// Deterministic: a pure function of the manifest (no clock, no system random source, no file input). Cost: the
    /// sum of the band compilations plus one key per level.
    /// - Throws: the first band's error (see ``compileBand(_:band:)``); a geometry key that repeats across bands gives
    ///   ``ClockCurriculumError/exhausted(band:level:rejections:)`` for the later level with `["duplicate": 1]`.
    public static func compile(_ manifest: ClockCurriculumManifest) throws(ClockCurriculumError) -> ClockCurriculum {
        var entries: [ClockCurriculumEntry] = []
        var totals: [String: Int] = [:]
        for band in 0..<manifest.shapes.count {
            let part: (entries: [ClockCurriculumEntry], rejections: [String: Int]) =
                try compileDetailed(manifest, band: band)
            entries.append(contentsOf: part.entries)
            for (key, value) in part.rejections { totals[key, default: 0] += value }
        }
        var seen: Set<String> = []
        for entry in entries {
            guard seen.insert(Self.key(entry.level, budget: solveBudget)).inserted else {
                throw .exhausted(band: entry.band, level: entry.index, rejections: ["duplicate": 1])
            }
        }
        return ClockCurriculum(id: manifest.id, seed: manifest.seed, entries: entries, rejections: totals)
    }

    /// Compiles band `band` of `manifest`: its authored recipes, then its generated levels sorted by (moves,
    /// fingerprint), with global indices, ids, final budgets and variety exactly as in ``compile(_:)``.
    ///
    /// Deterministic; depends only on the manifest and `band` (seeds from global level indices). Cost: at most
    /// (perBand − 2) · attempts candidates, each one generation, one level build and one acceptance, plus the
    /// authored checks, the final builds and one variety plan of the whole manifest.
    /// - Throws: ``ClockCurriculumError/shape(band:reason:)`` ("band") for a band outside the manifest;
    ///   ``ClockCurriculumError/manifest(_:)`` ("authored") when the band has fewer than 2 authored recipes;
    ///   ``ClockCurriculumError/recipe(index:reason:)`` for an authored recipe the level refuses (its reason code),
    ///   that fails acceptance (the rejection key) or that repeats a key of the band ("duplicate");
    ///   ``ClockCurriculumError/exhausted(band:level:rejections:)`` for a generated level without an accepted attempt,
    ///   with that level's rejection counts.
    public static func compileBand(_ manifest: ClockCurriculumManifest,
                                   band: Int) throws(ClockCurriculumError) -> [ClockCurriculumEntry] {
        try compileDetailed(manifest, band: band).entries
    }

    /// One band's entries and the rejection counts of its generated levels.
    static func compileDetailed(
        _ manifest: ClockCurriculumManifest, band: Int
    ) throws(ClockCurriculumError) -> (entries: [ClockCurriculumEntry], rejections: [String: Int]) {
        guard band >= 0 && band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        let perBand: Int = ClockCurriculumManifest.perBand
        guard manifest.authored.count >= (band + 1) * authoredPerBand else { throw .manifest("authored") }
        let shape: ClockBandShape = manifest.shapes[band]
        var seen: Set<String> = []
        var ordered: [(recipe: ClockRecipe, witness: ClockWitness)] = []
        for position in 0..<authoredPerBand {
            let authoredIndex: Int = band * authoredPerBand + position
            let recipe: ClockRecipe = manifest.authored[authoredIndex]
            let witness: ClockWitness = try checkAuthored(recipe, index: authoredIndex, seen: &seen)
            ordered.append((recipe: recipe, witness: witness))
        }
        let fill: CurriculumBandFill<Accepted>
        do throws(CurriculumFillError) {
            fill = try CurriculumBandFiller.fill(band: band, perBand: perBand, authored: authoredPerBand,
                                                 attempts: shape.attempts, seed: manifest.seed,
                                                 seen: seen) { (random: inout SeededRandom, seen: Set<String>) in
                filled(shape, random: &random, seen: seen)
            }
        } catch {
            switch error {
            case .exhausted(let band, let level, let rejections):
                throw .exhausted(band: band, level: level, rejections: rejections)
            case .shape(let reason):
                throw .shape(band: band, reason: reason)
            }
        }
        let totals: [String: Int] = fill.rejections
        let generated: [Accepted] = fill.generated.map { (candidate: CurriculumCandidate<Accepted>) -> Accepted in
            candidate.value
        }
        for accepted in generated { ordered.append((recipe: accepted.recipe, witness: accepted.witness)) }
        let entries: [ClockCurriculumEntry] = try finalEntries(manifest, band: band, ordered: ordered)
        return (entries: entries, rejections: totals)
    }

    /// Checks one authored recipe at budget 50 with moves 1 … 50 and records its key and fingerprint.
    private static func checkAuthored(_ recipe: ClockRecipe, index: Int,
                                      seen: inout Set<String>) throws(ClockCurriculumError) -> ClockWitness {
        let level: RippleClockworkLevel
        do throws(RippleClockworkError) {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            throw .recipe(index: index, reason: error.reasonCode)
        }
        let witness: ClockWitness
        switch accept(level, target: recipe.target, moves: 1...solveBudget, slack: recipe.slack) {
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

    /// One generation attempt in the shared filler's form: order = moves, the "rc-key" fingerprint and the geometry
    /// key (``candidate(_:random:seen:)``).
    private static func filled(_ shape: ClockBandShape, random: inout SeededRandom,
                               seen: Set<String>) -> Result<CurriculumCandidate<Accepted>, CurriculumRejection> {
        switch candidate(shape, random: &random, seen: seen) {
        case .success(let accepted):
            return .success(CurriculumCandidate(value: accepted, order: accepted.witness.moveCount,
                                                fingerprint: accepted.fingerprint, key: accepted.key))
        case .failure(let rejection):
            return .failure(CurriculumRejection(reason: rejection.reason))
        }
    }

    /// One generation attempt: the accepted candidate or the rejection key.
    private static func candidate(_ shape: ClockBandShape, random: inout SeededRandom,
                                  seen: Set<String>) -> Result<Accepted, ClockRejection> {
        guard let recipe = generate(shape, random: &random) else {
            return .failure(ClockRejection(reason: "noCandidate"))
        }
        let level: RippleClockworkLevel
        do {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            return .failure(ClockRejection(reason: "invalidLevel"))
        }
        let witness: ClockWitness
        switch accept(level, target: recipe.target, moves: shape.moves, slack: recipe.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): return .failure(rejection)
        }
        let key: String = geometryKey(level)
        let fingerprint: String = level.fingerprint
        guard !seen.contains(key), !seen.contains(fingerprint) else {
            return .failure(ClockRejection(reason: "duplicate"))
        }
        return .success(Accepted(recipe: recipe, witness: witness, fingerprint: fingerprint, key: key))
    }

    /// The entries of `band` in final order: global indices, ids rc-001 …, final budgets, witness fields and variety.
    private static func finalEntries(
        _ manifest: ClockCurriculumManifest, band: Int, ordered: [(recipe: ClockRecipe, witness: ClockWitness)]
    ) throws(ClockCurriculumError) -> [ClockCurriculumEntry] {
        let perBand: Int = ClockCurriculumManifest.perBand
        let varieties: [LevelVariety] = plannedVariety(manifest)
        var entries: [ClockCurriculumEntry] = []
        for position in 0..<ordered.count {
            let index: Int = band * perBand + position
            let recipe: ClockRecipe = ordered[position].recipe
            let witness: ClockWitness = ordered[position].witness
            let id: String = levelID(index)
            let budget: Int = min(solveBudget, witness.moveCount + recipe.slack)
            let level: RippleClockworkLevel
            do throws(RippleClockworkError) {
                level = try Self.level(from: recipe, id: id, budget: budget)
            } catch {
                throw .recipe(index: index, reason: error.reasonCode)
            }
            guard index < varieties.count else { throw .manifest("variety") }
            entries.append(ClockCurriculumEntry(
                index: index, band: band, level: level, target: witness.target, moves: witness.moves,
                moveCount: witness.moveCount, solvingSettings: witness.solvingSettings, contrast: witness.contrast,
                idea: recipe.idea, note: recipe.note, palette: varieties[index].paletteID,
                variety: varieties[index].values))
        }
        return entries
    }

    /// The id of global level `index`: "rc-" and index + 1 with at least 3 digits.
    static func levelID(_ index: Int) -> String {
        let number: String = String(index + 1)
        let padding: String = String(repeating: "0", count: max(0, 3 - number.count))
        return "rc-" + padding + number
    }

    /// The variety of every level of `manifest` (shapes · perBand levels): seeds derive(seed, i), bands i / perBand.
    static func plannedVariety(_ manifest: ClockCurriculumManifest) -> [LevelVariety] {
        let perBand: Int = ClockCurriculumManifest.perBand
        var seeds: [UInt64] = []
        var bands: [Int] = []
        for index in 0..<(manifest.shapes.count * perBand) {
            seeds.append(SeedDerivation.derive(manifest.seed, index: UInt64(index)))
            bands.append(index / perBand)
        }
        return LevelVarietyPlanner.plan(varietySpec, seeds: seeds, bands: bands)
    }

    /// The variety specification of the curriculum (research D5).
    static var varietySpec: VarietySpec {
        do {
            return try VarietySpec(scope: "r03-g02", palettes: ["brass", "tide", "ember", "aurora", "dusk"],
                                   ranges: [VarietyRange(name: "glow", lower: 0.6, upper: 1.0),
                                            VarietyRange(name: "hueShift", lower: -0.08, upper: 0.08),
                                            VarietyRange(name: "rippleScale", lower: 0.8, upper: 1.2)])
        } catch {
            preconditionFailure("the fixed variety specification is valid: \(error)")
        }
    }

    // MARK: Level helpers

    /// A checked level of `gears`, `dials` and `ratios` with one stand-in node, no volumes and budget 1.
    static func shellLevel(id: String, gears: [ClockGear], dials: [PhaseDial],
                           ratios: [RatioSelector]) throws(RippleClockworkError) -> RippleClockworkLevel {
        let standIn: ClockNode = ClockNode(order: 0, centre: GridPoint(x: 0, y: 0, z: 0), radius: 1, tick: 0)
        return try RippleClockworkLevel(id: id, gears: gears, dials: dials, ratios: ratios, nodes: [standIn],
                                        volumes: [], budget: 1)
    }

    /// Refuses a target without one in-range step per dial, then without one in-range index per selector.
    private static func checkTarget(_ target: ClockSettings,
                                    level: RippleClockworkLevel) throws(RippleClockworkError) {
        guard target.dialSteps.count == level.dials.count else {
            throw .dial(index: target.dialSteps.count, reason: "target")
        }
        for d in 0..<level.dials.count
        where target.dialSteps[d] < 0 || target.dialSteps[d] >= level.dials[d].steps {
            throw .dial(index: d, reason: "target")
        }
        guard target.ratioIndices.count == level.ratios.count else {
            throw .ratio(index: target.ratioIndices.count, reason: "target")
        }
        for s in 0..<level.ratios.count
        where target.ratioIndices[s] < 0 || target.ratioIndices[s] >= level.ratios[s].allowed.count {
            throw .ratio(index: s, reason: "target")
        }
    }

    /// Whether `target` holds one in-range value per control of `level`.
    private static func inRange(_ target: ClockSettings, level: RippleClockworkLevel) -> Bool {
        do throws(RippleClockworkError) {
            try checkTarget(target, level: level)
            return true
        } catch {
            return false
        }
    }

    /// `level` with another budget (nil when the budget is refused).
    private static func rebudgeted(_ level: RippleClockworkLevel, budget: Int) -> RippleClockworkLevel? {
        try? RippleClockworkLevel(id: level.id, gears: level.gears, dials: level.dials, ratios: level.ratios,
                                  nodes: level.nodes, volumes: level.volumes, budget: budget,
                                  certifiedImpossible: level.certifiedImpossible)
    }

    /// The fingerprint of `level` with id "rc-key", starts 0 and `budget`.
    static func key(_ level: RippleClockworkLevel, budget: Int) -> String {
        var dials: [PhaseDial] = []
        for dial in level.dials { dials.append(PhaseDial(gear: dial.gear, steps: dial.steps, start: 0)) }
        var ratios: [RatioSelector] = []
        for selector in level.ratios {
            ratios.append(RatioSelector(gear: selector.gear, allowed: selector.allowed, start: 0))
        }
        do {
            let keyed: RippleClockworkLevel = try RippleClockworkLevel(
                id: keyID, gears: level.gears, dials: dials, ratios: ratios, nodes: level.nodes,
                volumes: level.volumes, budget: budget, certifiedImpossible: level.certifiedImpossible)
            return keyed.fingerprint
        } catch {
            preconditionFailure("a checked level with starts 0 is always valid: \(error)")
        }
    }

    // MARK: Generation helpers

    /// Whether `shape` can give a checked level at all (counts within the level ranges, steps powers of two).
    private static func fits(_ shape: ClockBandShape) -> Bool {
        guard shape.gears.lowerBound >= RippleClockworkLevel.gearCounts.lowerBound,
              shape.gears.upperBound <= RippleClockworkLevel.gearCounts.upperBound else { return false }
        guard shape.dials >= 0, shape.dials <= shape.gears.lowerBound,
              shape.selectors >= 0, shape.selectors <= shape.gears.lowerBound,
              shape.selectors <= RippleClockworkLevel.selectorCounts.upperBound,
              shape.dials + shape.selectors >= 1 else { return false }
        guard shape.dials == 0 || !shape.steps.isEmpty else { return false }
        for steps in shape.steps {
            let powerOfTwo: Bool = steps > 0 && (steps & (steps - 1)) == 0
            guard powerOfTwo, RippleClockworkLevel.dialSteps.contains(steps) else { return false }
        }
        guard shape.selectors == 0 || RippleClockworkLevel.allowedCounts.contains(shape.ratioChoices) else {
            return false
        }
        guard shape.nodes.lowerBound >= 1, shape.nodes.upperBound <= RippleClockworkLevel.nodeCounts.upperBound,
              shape.volumes.lowerBound >= 0,
              shape.volumes.upperBound <= RippleClockworkLevel.volumeCounts.upperBound else { return false }
        return true
    }

    /// The gears: falling radii, small lifts, distinct base ratios, random phases.
    private static func drawGears(_ shape: ClockBandShape, random: inout SeededRandom) -> [ClockGear] {
        let count: Int = random.int(shape.gears)
        var pool: [Int] = []
        for ratio in 1...(count <= 5 ? 5 : 8) { pool.append(ratio) }
        var gears: [ClockGear] = []
        var radius: Int = random.int(firstGearRadii)
        for index in 0..<count {
            if index > 0 { radius = max(smallestGearRadius, radius * random.int(radiusFalloff) / 100) }
            let reach: Int = radius / 4
            let lift: Int = random.int(-reach...reach)
            let ratio: Int = pool.remove(at: random.int(0...(pool.count - 1)))
            let phase: Int = random.int(RippleClockworkLevel.phases)
            gears.append(ClockGear(radius: radius, lift: lift, ratio: ratio, phase: phase))
        }
        return gears
    }

    /// `count` distinct ratios from 1 … 8, sorted.
    private static func drawRatios(count: Int, random: inout SeededRandom) -> [Int] {
        var pool: [Int] = []
        for ratio in RippleClockworkLevel.gearRatios { pool.append(ratio) }
        var chosen: [Int] = []
        for _ in 0..<count { chosen.append(pool.remove(at: random.int(0...(pool.count - 1)))) }
        return chosen.sorted()
    }

    /// A uniformly drawn start whose move cost to `target` lies in the shape's moves; nil after 64 tries.
    private static func drawStart(_ shape: ClockBandShape, dials: [PhaseDial], selectors: [RatioSelector],
                                  target: ClockSettings, random: inout SeededRandom) -> ClockSettings? {
        for _ in 0..<startTries {
            var steps: [Int] = []
            var cost: Int = 0
            for d in 0..<dials.count {
                let count: Int = dials[d].steps
                let step: Int = random.int(0...(count - 1))
                steps.append(step)
                let forward: Int = ((target.dialSteps[d] - step) % count + count) % count
                cost += min(forward, count - forward)
            }
            var indices: [Int] = []
            for s in 0..<selectors.count {
                let index: Int = random.int(0...(selectors[s].allowed.count - 1))
                indices.append(index)
                cost += abs(target.ratioIndices[s] - index)
            }
            if shape.moves.contains(cost) { return ClockSettings(dialSteps: steps, ratioIndices: indices) }
        }
        return nil
    }

    /// Node ticks: a count in the shape's range, increasing, at least 16 free ticks between hold windows (also across
    /// the wrap), within 0 … 511.
    private static func drawNodeTicks(_ shape: ClockBandShape, random: inout SeededRandom) -> [Int] {
        let count: Int = random.int(shape.nodes)
        let spacing: Int = RippleClockworkLevel.hold + nodeGap
        let cycle: Int = RippleClockworkLevel.cycle
        let first: Int = random.int(0...(cycle - 1 - spacing * (count - 1)))
        var ticks: [Int] = [first]
        for j in 1..<max(1, count) {
            let lower: Int = ticks[j - 1] + spacing
            let upper: Int = min(cycle - 1, first + cycle - spacing) - spacing * (count - 1 - j)
            ticks.append(random.int(lower...max(lower, upper)))
        }
        return ticks
    }

    /// Volumes off the target path (see the file header); nil when a volume finds no free tick in 16 tries.
    private static func drawVolumes(_ shape: ClockBandShape, gears: [ClockGear], nodeTicks: [Int],
                                    random: inout SeededRandom) -> [ClockVolumeSpec]? {
        let count: Int = random.int(shape.volumes)
        if count == 0 { return [] }
        var cycle: [GridPoint] = []
        for t in 0..<RippleClockworkLevel.cycle { cycle.append(RippleClockworkField.position(gears, tick: t)) }
        let centroid: GridPoint = roundedMean(cycle)
        var result: [ClockVolumeSpec] = []
        for _ in 0..<count {
            var free: Int? = nil
            for _ in 0..<volumeTries {
                let drawn: Int = random.int(RippleClockworkLevel.ticks)
                if clearOfWindows(drawn, nodeTicks: nodeTicks) {
                    free = drawn
                    break
                }
            }
            guard let tick = free else { return nil }
            let radius: Int = random.int(generatedVolumeRadii)
            let p: GridPoint = cycle[tick]
            let u: GridPoint = GridPoint(x: p.x - centroid.x, y: p.y - centroid.y, z: p.z - centroid.z)
            let length: Int = Int(ceilSquareRoot(squaredDistance(u, GridPoint(x: 0, y: 0, z: 0))))
            let distance: Int = shape.clearance + radius
            let offset: GridPoint
            if length == 0 {
                offset = GridPoint(x: distance, y: 0, z: 0)
            } else {
                offset = GridPoint(x: roundedQuotient(u.x * distance, length),
                                   y: roundedQuotient(u.y * distance, length),
                                   z: roundedQuotient(u.z * distance, length))
            }
            let reach: Int = radius / 2
            let axis: GridPoint = GridPoint(x: random.int(-reach...reach), y: random.int(-reach...reach),
                                            z: random.int(-reach...reach))
            result.append(ClockVolumeSpec(tick: tick, offset: offset, axis: axis, radius: radius))
        }
        return result
    }

    /// Whether `tick` is more than 8 ticks (circular) from every hold tick of `nodeTicks`.
    static func clearOfWindows(_ tick: Int, nodeTicks: [Int]) -> Bool {
        let cycle: Int = RippleClockworkLevel.cycle
        for start in nodeTicks {
            for h in 0..<RippleClockworkLevel.hold {
                let held: Int = (start + h) % cycle
                let forward: Int = ((tick - held) % cycle + cycle) % cycle
                if min(forward, cycle - forward) <= volumeTickGap { return false }
            }
        }
        return true
    }

    // MARK: Exact helpers

    /// The positions of `gears` at the hold ticks (tick + h) mod 512, h = 0 … 4.
    static func holdPositions(_ gears: [ClockGear], tick: Int) -> [GridPoint] {
        var result: [GridPoint] = []
        for h in 0..<RippleClockworkLevel.hold {
            result.append(RippleClockworkField.position(gears, tick: (tick + h) % RippleClockworkLevel.cycle))
        }
        return result
    }

    /// Whether every coordinate of `point` lies within ±2,000,000.
    private static func bounded(_ point: GridPoint) -> Bool {
        abs(point.x) <= offsetLimit && abs(point.y) <= offsetLimit && abs(point.z) <= offsetLimit
    }

    /// The componentwise mean of `points` (at least one) rounded half away from zero (exact integers).
    static func roundedMean(_ points: [GridPoint]) -> GridPoint {
        var sx: Int = 0
        var sy: Int = 0
        var sz: Int = 0
        for point in points {
            sx += point.x
            sy += point.y
            sz += point.z
        }
        let n: Int = max(1, points.count)
        return GridPoint(x: roundedQuotient(sx, n), y: roundedQuotient(sy, n), z: roundedQuotient(sz, n))
    }

    /// value / divisor (divisor > 0) rounded half away from zero.
    static func roundedQuotient(_ value: Int, _ divisor: Int) -> Int {
        let magnitude: Int = (abs(value) * 2 + divisor) / (2 * divisor)
        return value < 0 ? -magnitude : magnitude
    }

    /// The exact Int64 squared distance between two grid points.
    static func squaredDistance(_ a: GridPoint, _ b: GridPoint) -> Int64 {
        let dx: Int64 = Int64(a.x - b.x)
        let dy: Int64 = Int64(a.y - b.y)
        let dz: Int64 = Int64(a.z - b.z)
        return dx * dx + dy * dy + dz * dz
    }

    /// The smallest r ≥ 0 with r² ≥ `value` (0 for value ≤ 0), exact integer arithmetic (value below 2⁶⁰).
    static func ceilSquareRoot(_ value: Int64) -> Int64 {
        if value <= 0 { return 0 }
        var high: Int64 = 1
        while high * high < value { high <<= 1 }
        if high == 1 { return 1 }
        var low: Int64 = high >> 1
        while high - low > 1 {
            let mid: Int64 = (low + high) / 2
            if mid * mid >= value { high = mid } else { low = mid }
        }
        return high
    }
}
