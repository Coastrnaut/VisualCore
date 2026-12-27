// AuroraGeodeCompiler — feature R03-G23-03 T-R03G2303-010, 012 and 016 (agent A) (FR-R03G2303-001, -002, -004 …
// -010, -012; research D1 … D5; contracts compiler.md and placement-counter.md of
// specs/r03-g23-03-procedural-level-compiler-and-autho/contracts). The compiler of the Aurora Geode curriculum: a
// seeded draft of a hidden setting, the aurora it lights as the target, the exact placement counter and the lock
// repair over it, the walked start, the acceptance after the R03-G23-02 solver, the idea gate, the geometry and goal
// keys, and the deterministic compilation of a manifest, of one band or of one generated slot. Every game-free step is
// a shared VisualCore one: `CurriculumRepair`, `PuzzleWalk`, `PuzzleReplay`, `CurriculumAcceptance`,
// `CurriculumIdeas`, `CurriculumBandAssembly`, `CurriculumBandFiller`, `CellGrid` images, `IndexPermutations`,
// `CanonicalJSON.leastFingerprint` and `LevelVarietyPlanner`.
//
// Draws of one attempt (normative; every one is `SeededRandom.int(_:)`, taken also when its range has one value):
// 1 width, height; 2 the cuts NE, NW, SW, SE, each 0 … min(mostCut, min(width, height) − 2); 3 the source count;
// 4 per source an index into the interior points left (row-major, the drawn point removed), then an aim 0 … 7; 5 the
// pre-lock count and per lock an index into the unlocked sources in ascending order; after the repair 6 the walk
// length and one draw per walk step.
//
// One attempt: carrier level (one source at the centre; refused → `shape`), draft (too few points → `invalidLevel`),
// target = the aurora of the hidden setting, repair (`targetFails`, `ambiguous`), walked start (`walk`), key level (id
// "ag-key", budget 40; a start that solves → `invalidLevel`), then `finish`: lower bound outside the moves
// (`outOfBand`), solve and shared acceptance (its reasons), ideas (`untaught`), geometry key or "ag-key" fingerprint
// already seen (`duplicate`), a third level of one goal in the band (`repeatGoal`).
//
// Unique means one placement: a set of (point, aim) values of the free sources, on distinct points not held by a
// locked source, whose aurora with the locked sources' equals the target. The aurora is the union of the sources'
// fans, so the counter lists the candidates whose fan lies inside the target and the sets of them whose union with the
// locked fans is the target; none is lost and none counted twice. Interchangeable free sources make f! solving
// settings of one placement, so the solver's count is placements · f!.
//
// Seeds (S the manifest seed, "derive" `SeedDerivation.derive`): authored recipe i, search k:
// derive(derive(S, 1000 + i), k); generated slot s of band b, attempt k: derive(derive(S, 20 · b + s), k).
// Generated levels sort by (move count, "ag-key" fingerprint); then ids ag-001 … ag-100, budgets moves + slack, world =
// tier = index / 10 + 1 and the variety of the index are set. Integers only; no clock, no system random source, no
// file input; dictionaries and sets serve lookup only.

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// The Aurora Geode level compiler (see the file header for the rules).
///
/// A namespace without state: every member is a pure function of its arguments, deterministic on every platform.
public enum AuroraGeodeCompiler {
    /// The solver's work budget for every acceptance: 1,000,000 (`AuroraGeodeSolver.defaultBudget`), above the whole
    /// tree of any level with two free sources.
    ///
    /// Range: one fixed value. Cost: O(1). Deterministic.
    public static let workBudget: Int = AuroraGeodeSolver.defaultBudget

    /// The most repair rounds (added locks) of one attempt: 3.
    ///
    /// Range: one fixed value. Cost: O(1). Deterministic.
    public static let maxRepairs: Int = 3

    /// The curriculum of `manifest`: every band in order, joined by the shared `CurriculumBandAssembly.joinBands`.
    ///
    /// Range: any checked manifest. Cost: the sum of the bands (for the standard manifest 4,106 attempts, 110 solves
    /// and about 36 s in a debug build) and one geometry key per level. Deterministic: a function of the manifest.
    /// - Throws: the first band's error, as ``compileBand(_:band:)``; a geometry key shared by two bands gives
    ///   ``AuroraGeodeCurriculumError/exhausted(band:level:rejections:)`` for the later level with `["duplicate": 1]`.
    ///   No partial catalog is returned.
    public static func compile(_ manifest: AuroraGeodeCurriculumManifest)
        throws(AuroraGeodeCurriculumError) -> AuroraGeodeCurriculum {
        try compile(manifest, observe: ignored)
    }

    /// The 20 entries of band index `band` as ``compile(_:)`` places them: its two authored levels, then its 18
    /// generated ones by move count.
    ///
    /// Range: any checked manifest; `band` any integer, refused outside 0 … 4. Cost: two authored attempts and at most
    /// 18 times the shape's attempts, each one draft with its counts and at most one solve. Deterministic.
    /// - Throws: ``AuroraGeodeCurriculumError/shape(band:reason:)`` with "band";
    ///   ``AuroraGeodeCurriculumError/recipe(index:reason:)`` for a refused authored level;
    ///   ``AuroraGeodeCurriculumError/exhausted(band:level:rejections:)`` for a slot without an accepted attempt.
    public static func compileBand(_ manifest: AuroraGeodeCurriculumManifest, band: Int)
        throws(AuroraGeodeCurriculumError) -> [AuroraGeodeCurriculumEntry] {
        try compileDetailed(manifest, band: band, observe: ignored).entries
    }

    /// The generated level of filler position `slot` in band index `band`, exactly as the band's compilation fills it
    /// when `seen` and `goals` hold what the slots before it left: the geometry keys and "ag-key" fingerprints, and
    /// the number of levels per goal key, of the authored levels and the generated ones of lower slots.
    ///
    /// The entry stands at index band · 20 + slot, with the id, world, tier and variety of that index; its place in
    /// the catalog follows from the band's sort. Range: any checked manifest; band 0 … 4 and slot 2 … 19, others
    /// refused. Cost: at most the shape's attempts. Deterministic.
    /// - Throws: ``AuroraGeodeCurriculumError/shape(band:reason:)`` with "band" or "position";
    ///   ``AuroraGeodeCurriculumError/exhausted(band:level:rejections:)`` when no attempt is accepted.
    public static func compileSlot(_ manifest: AuroraGeodeCurriculumManifest, band: Int, slot: Int, seen: Set<String>,
                                   goals: [String: Int])
        throws(AuroraGeodeCurriculumError) -> AuroraGeodeCurriculumEntry {
        try compileSlot(manifest, band: band, slot: slot, seen: seen, goals: goals, observe: ignored)
    }

    /// The witness of `level` when the shared `CurriculumAcceptance` accepts it with every check, else the first
    /// rejection: `trivial`, `unsolvable` (also a stranded start), `undecided`, `uncertified`, `ambiguous` (not one
    /// placement, or another one than `hidden`'s), `targetFails`, `outOfBand` (moves), `overBudget` (moves + slack
    /// above 40), `noContrast`, `unverified` (the witness does not replay on the level at budget moves + slack).
    ///
    /// Range: any checked level; `hidden` the setting expected to solve it; any move range and slack. Cost: one solve
    /// within ``workBudget``, one contrast and one replay. Deterministic.
    public static func accept(_ level: AuroraGeodeLevel, hidden: AuroraGeodeSetting, moves: ClosedRange<Int>,
                              slack: Int) -> Result<AuroraGeodeWitness, CurriculumRejection> {
        accept(level, hidden: hidden, moves: moves, slack: slack, onSolve: { (_: AuroraGeodeSolverResult) -> Void in })
    }

    /// The ideas `level` uses with `witness`: `turn` and `trek` from the witness's edits, `spill` and `overlap` from
    /// the fans of its target, the others from the level alone (the cases of ``AuroraGeodeIdea`` state each rule).
    ///
    /// Range: any checked level and any witness (a malformed target sends no band and never traps). Cost: O(moves)
    /// and one readout. Deterministic.
    public static func ideas(_ level: AuroraGeodeLevel, witness: AuroraGeodeWitness) -> Set<AuroraGeodeIdea> {
        var result: Set<AuroraGeodeIdea> = []
        var steps: [Int: Int] = [:]
        for move in witness.moves {
            switch move.kind {
            case .turn: result.insert(.turn)
            case .step: steps[move.source, default: 0] += 1
            }
        }
        if (steps.values.max() ?? 0) >= trekSteps { result.insert(.trek) }
        let fans: [[[Int]]] = AuroraGeodeCrystal.readout(level, witness.target).exits
        var lit: Set<Int> = []
        for fan in fans {
            var own: Set<Int> = []
            for band in 0..<fan.count {
                if fan[band].count >= 2 { result.insert(.spill) }
                for facet in fan[band] { own.insert(maskBit(facet: facet, band: band)) }
            }
            if !lit.isDisjoint(with: own) { result.insert(.overlap) }
            lit.formUnion(own)
        }
        if level.freeSources.count >= 2 { result.insert(.twin) }
        if !level.locked.isEmpty { result.insert(.anchor) }
        if level.cuts.contains(where: { $0 > 0 }) { result.insert(.bevel) }
        if level.cuts.allSatisfy({ $0 > 0 }) { result.insert(.prism) }
        if level.sourceCount >= trioSources { result.insert(.trio) }
        if max(level.width, level.height) >= wideSide { result.insert(.wide) }
        return result
    }

    /// The geometry key of `level`: the least fingerprint over its images under the eight lattice symmetries and every
    /// order of its sources, each rebuilt with id "ag-key" and budget 40. Levels that are mirrored, turned or relabeled
    /// copies share it; the start, the locks and the target are part of it, the id, budget and flag are not.
    ///
    /// Range: any checked level. Cost: 8 · n! images for n sources (48 for three, 192 for four), each one level check,
    /// one encoding and one SHA-256. Deterministic: 64 lowercase hexadecimal characters.
    public static func geometryKey(_ level: AuroraGeodeLevel) -> String {
        let relabelings: [[Int]] = IndexPermutations.all(count: level.sourceCount)
        var images: [AuroraGeodeLevel] = []
        images.reserveCapacity(GridSymmetry.allCases.count * relabelings.count)
        for symmetry in GridSymmetry.allCases {
            for relabeling in relabelings {
                if let mapped = image(level, under: symmetry, relabeling: relabeling) { images.append(mapped) }
            }
        }
        // A checked level always has its identity image, so the fallback cannot be read.
        return CanonicalJSON.leastFingerprint(images) ?? level.fingerprint
    }

    /// The goal key of `level`: the least fingerprint, over its eight symmetry images, of the size, cuts, targets,
    /// locked sources (sorted) and number of free sources. Levels that differ only by a symmetry, the order of their
    /// sources or the start of their free sources share it.
    ///
    /// Range: any checked level. Cost: 8 images, each one level check, one encoding and one SHA-256. Deterministic: 64
    /// lowercase hexadecimal characters.
    public static func goalKey(_ level: AuroraGeodeLevel) -> String {
        let identity: [Int] = Array(0..<level.sourceCount)
        var images: [GoalImage] = []
        for symmetry in GridSymmetry.allCases {
            if let mapped = image(level, under: symmetry, relabeling: identity) { images.append(GoalImage(mapped)) }
        }
        return CanonicalJSON.leastFingerprint(images) ?? CanonicalJSON.fingerprint(GoalImage(level))
    }
}

// MARK: - Constants and values

extension AuroraGeodeCompiler {
    typealias Manifest = AuroraGeodeCurriculumManifest
    typealias Entry = AuroraGeodeCurriculumEntry
    /// What a compilation reports as it goes. The compiler reads no clock; a caller takes times in its own closure.
    typealias Observer = (Event) -> Void
    /// The outcome of one attempt: the accepted candidate or its rejection.
    typealias Candidate = Result<CurriculumCandidate<Accepted>, CurriculumRejection>

    /// The targets of a shell level: band 0 on the east facet alone, which no setting lights, because every source
    /// lights three bands; so a shell may start at the hidden setting.
    static let shellTargets: [Int] = [1, 0, 0, 0, 0, 0, 0, 0]
    /// The id of the carrier level: "ag-shell".
    static let carrierID: String = "ag-shell"
    /// The base index of the authored seeds: 1,000.
    static let authoredSeedBase: UInt64 = 1_000
    /// The most levels of one band with the same goal: 2.
    static let goalCap: Int = 2
    /// The steps of one source from which a witness uses `trek`: 4.
    static let trekSteps: Int = 4
    /// The source count from which a level uses `trio`: 3.
    static let trioSources: Int = 3
    /// The side from which a level uses `wide`: 8.
    static let wideSide: Int = 8

    /// The variety of the curriculum: scope "r03-g23", five palettes and three renderer factors.
    static let varietySpec: VarietySpec = {
        do {
            return try VarietySpec(scope: "r03-g23",
                                   palettes: ["amethyst", "citrine", "quartz", "tourmaline", "obsidian"],
                                   ranges: [VarietyRange(name: "causticGlow", lower: 0.8, upper: 1.2),
                                            VarietyRange(name: "facetSheen", lower: 0.85, upper: 1.15),
                                            VarietyRange(name: "shimmerPace", lower: 0.9, upper: 1.1)])
        } catch {
            preconditionFailure("the fixed variety specification is valid: \(error)")
        }
    }()

    /// The observer of the public functions: it ignores every event.
    private static func ignored(_ event: Event) {}

    /// The rejection of `reason`. Cost: O(1).
    private static func reject(_ reason: String) -> CurriculumRejection {
        CurriculumRejection(reason: reason)
    }

    /// A drawn crystal with its hidden setting and the sources locked before the repair.
    struct GeodeDraft: Sendable, Equatable {
        /// The width, 4 … 10.
        let width: Int
        /// The height, 4 … 10.
        let height: Int
        /// The cuts NE, NW, SW, SE.
        let cuts: [Int]
        /// The hidden setting: every source at an interior point of its own.
        let hidden: AuroraGeodeSetting
        /// The pre-locked sources, ascending.
        let prelocked: [Int]
    }

    /// What the counter found: the candidates in point order then aim order, the placements as ascending candidate
    /// indices in lexicographic order, and the calls of `AuroraGeodeCrystal.exits` it made.
    struct PlacementCount: Sendable, Equatable {
        /// The (point, aim) values whose fan lies inside the target.
        let candidates: [AuroraGeodeSource]
        /// The placements, each one candidate index per free source.
        let placements: [[Int]]
        /// The `exits` calls: eight per interior point not held by a locked source and eight per locked source.
        let exits: Int
    }

    /// The locks after the repair.
    struct Repaired: Sendable, Equatable {
        /// The locked sources, ascending, the pre-locked ones included.
        let locked: [Int]
        /// The locks the repair added, 0 … 3.
        let rounds: Int
        /// The placements of the last count: 1 for a settled draft.
        let placements: Int
    }

    /// What ``finish(_:hidden:shape:band:seen:goals:onSolve:)`` computed for an accepted key level.
    struct Finished: Sendable {
        /// The accepted witness.
        let witness: AuroraGeodeWitness
        /// The geometry key.
        let key: String
        /// The fingerprint of the key level.
        let fingerprint: String
        /// The goal key.
        let goal: String
    }

    /// One accepted level before its band is ordered.
    struct Accepted: Sendable {
        /// The key level: id "ag-key", budget 40, the walked start.
        let level: AuroraGeodeLevel
        /// The slack added to the moves for the stored budget.
        let slack: Int
        /// The accepted witness.
        let witness: AuroraGeodeWitness
        /// The locks the repair added.
        let repairs: Int
        /// The goal key.
        let goal: String
        /// The authored position 0 or 1, or the filler position 2 … 19.
        let slot: Int
        /// The accepted attempt, or the search index of a recipe.
        let attempt: Int

        /// This value at another slot and attempt. Cost: O(1).
        func placed(slot: Int, attempt: Int) -> Accepted {
            Accepted(level: level, slack: slack, witness: witness, repairs: repairs, goal: goal, slot: slot,
                     attempt: attempt)
        }
    }

    /// One solver run beside the count of the draft it judged.
    struct SolveRecord: Sendable, Equatable {
        /// The band index.
        let band: Int
        /// The placements the counter found for the final locks.
        let placements: Int
        /// The free sources f of the level.
        let freeSources: Int
        /// The solver's count of solving settings; nil only when it was undecided.
        let solutionCount: Int?
        /// The solver's work.
        let work: Int

        /// Whether the two counts agree: `solutionCount` = placements · f!. False for an undecided solve.
        var agrees: Bool {
            solutionCount == placements * AuroraGeodeCompiler.factorial(freeSources)
        }
    }

    /// One reported step of a compilation.
    enum Event: Sendable, Equatable {
        /// One placement count with its `exits` calls.
        case counted(band: Int, exits: Int)
        /// One solver run.
        case solved(SolveRecord)
        /// One accepted slot; for an authored one `attempt` is its search index.
        case filled(band: Int, slot: Int, attempt: Int)
        /// One whole band with the rejections of its generated slots.
        case compiled(band: Int, rejections: [String: Int])
    }

    /// `count`! for 0 … 4 sources. Cost: O(count).
    static func factorial(_ count: Int) -> Int {
        var result: Int = 1
        for factor in 1..<(max(count, 1) + 1) { result *= factor }
        return result
    }
}

// MARK: - Draft

extension AuroraGeodeCompiler {
    /// The carrier level that lists a crystal's interior before any source is drawn: one source at (width / 2,
    /// height / 2) aimed east, the shell targets, budget 1. Nil when the loader refuses it, which for sides 4 … 10 and
    /// cuts of at most min(width, height) − 2 happens exactly when a side of the crystal is shorter than 1.
    /// Cost: one level check. Deterministic.
    static func carrier(width: Int, height: Int, cuts: [Int]) -> AuroraGeodeLevel? {
        let centre: AuroraGeodeSource = AuroraGeodeSource(x: width / 2, y: height / 2, aim: 0)
        return checkedLevel(id: carrierID, width: width, height: height, cuts: cuts, sources: [centre], locked: [],
                            targets: shellTargets, budget: 1)
    }

    /// The draft of one attempt: draws 1 … 5 of the file header. "shape" for a carrier the loader refuses,
    /// "invalidLevel" when the crystal has fewer interior points than sources (after the source count's draw).
    ///
    /// Cost: one level check, one interior scan and 8 + 2 · sources + locks draws. Deterministic: the same shape and
    /// generator state give the same draft and leave the same state.
    static func draft(_ shape: AuroraGeodeBandShape, random: inout SeededRandom)
        -> Result<GeodeDraft, CurriculumRejection> {
        let width: Int = random.int(shape.sides)
        let height: Int = random.int(shape.sides)
        let most: Int = max(0, min(shape.mostCut, min(width, height) - 2))
        var cuts: [Int] = []
        for _ in 0..<AuroraGeodeLevel.cutCount { cuts.append(random.int(0...most)) }
        guard let carrier = Self.carrier(width: width, height: height, cuts: cuts) else {
            return .failure(reject("shape"))
        }
        var points: [GridPoint] = AuroraGeodeCrystal.interior(carrier)
        let count: Int = random.int(shape.sources)
        guard count >= 1, count <= points.count else { return .failure(reject("invalidLevel")) }
        var sources: [AuroraGeodeSource] = []
        for _ in 0..<count {
            let point: GridPoint = points.remove(at: random.int(0...(points.count - 1)))
            let aim: Int = random.int(0...(AuroraGeodeLevel.compassCount - 1))
            sources.append(AuroraGeodeSource(x: Int(point.x), y: Int(point.y), aim: aim))
        }
        var unlocked: [Int] = Array(0..<count)
        var prelocked: [Int] = []
        let locks: Int = random.int(shape.prelocked)
        guard locks >= 0, locks < count else { return .failure(reject("invalidLevel")) }
        for _ in 0..<locks { prelocked.append(unlocked.remove(at: random.int(0...(unlocked.count - 1)))) }
        prelocked.sort()
        return .success(GeodeDraft(width: width, height: height, cuts: cuts,
                                   hidden: AuroraGeodeSetting(sources: sources), prelocked: prelocked))
    }

    /// The shell of `draft` with the locks `locked`: the hidden setting as start, the shell targets, id "ag-key",
    /// budget 40. Nil when the loader refuses it, never for a draft with at least one free source.
    /// Cost: one level check. Deterministic.
    static func shell(_ draft: GeodeDraft, locked: [Int]) -> AuroraGeodeLevel? {
        checkedLevel(id: Manifest.keyID, width: draft.width, height: draft.height, cuts: draft.cuts,
                     sources: draft.hidden.sources, locked: locked, targets: shellTargets, budget: Manifest.keyBudget)
    }

    /// The target of `draft`: the aurora its hidden setting lights, eight masks by compass index. Nil when the shell is
    /// refused. Cost: one level check and one readout. Deterministic.
    static func targets(of draft: GeodeDraft) -> [Int]? {
        guard let shell = Self.shell(draft, locked: draft.prelocked) else { return nil }
        return AuroraGeodeCrystal.aurora(shell, draft.hidden)
    }

    /// The checked level of the given parts, or nil when the loader refuses it. Cost: one level check.
    private static func checkedLevel(id: String, width: Int, height: Int, cuts: [Int], sources: [AuroraGeodeSource],
                                     locked: [Int], targets: [Int], budget: Int) -> AuroraGeodeLevel? {
        var columns: [Int] = []
        var rows: [Int] = []
        var aims: [Int] = []
        for source in sources {
            columns.append(source.x)
            rows.append(source.y)
            aims.append(source.aim)
        }
        do {
            return try AuroraGeodeLevel(id: id, width: width, height: height, cuts: cuts, sourceX: columns,
                                        sourceY: rows, aims: aims, locked: locked, targets: targets, budget: budget)
        } catch {
            return nil
        }
    }
}

// MARK: - Placement counter and repair

extension AuroraGeodeCompiler {
    /// The bit of band `band` on facet `facet` in a 24-bit aurora mask: 3 · facet + band.
    static func maskBit(facet: Int, band: Int) -> Int {
        AuroraGeodeLevel.bandCount * facet + band
    }

    /// The masks of the eight fans of a source at (`x`, `y`), by aim: its eight rays are read once
    /// (`AuroraGeodeCrystal.exits`, both facets of a corner), and band b of aim a is the ray along a + b − 1.
    /// Cost: eight `exits` calls. Deterministic.
    static func fans(_ level: AuroraGeodeLevel, x: Int, y: Int) -> [Int] {
        let directions: Int = AuroraGeodeLevel.compassCount
        var rays: [[Int]] = []
        for direction in 0..<directions {
            rays.append(AuroraGeodeCrystal.exits(level, x: x, y: y, direction: direction))
        }
        var result: [Int] = []
        for aim in 0..<directions {
            var mask: Int = 0
            for band in 0..<AuroraGeodeLevel.bandCount {
                for facet in rays[RingTurns.wrapped(aim + band - 1, count: directions)] {
                    mask |= 1 << maskBit(facet: facet, band: band)
                }
            }
            result.append(mask)
        }
        return result
    }

    /// Every placement of the free sources of `level` that lights exactly `targets` with the locked sources at their
    /// stored places (see the file header). The level's own targets and the start of its free sources are not read.
    /// Nil unless one or two sources are free.
    ///
    /// Range: any checked level; `targets` eight masks by compass index. Cost: eight `exits` calls per interior point
    /// not held by a locked source (at most 81) and per locked source, and at most 209,628 pair tests. Exact;
    /// deterministic.
    static func placements(_ level: AuroraGeodeLevel, targets: [Int]) -> PlacementCount? {
        let free: Int = level.freeSources.count
        guard free == 1 || free == 2 else { return nil }
        var wanted: Int = 0
        for facet in 0..<targets.count { wanted |= targets[facet] << maskBit(facet: facet, band: 0) }
        var exits: Int = 0
        var lit: Int = 0
        var held: Set<GridPoint> = []
        let stored: [AuroraGeodeSource] = level.startSetting.sources
        for source in level.locked {
            let fixed: AuroraGeodeSource = stored[source]
            lit |= fans(level, x: fixed.x, y: fixed.y)[fixed.aim]
            exits += AuroraGeodeLevel.compassCount
            held.insert(GridPoint(x: fixed.x, y: fixed.y, z: 0))
        }
        var candidates: [AuroraGeodeSource] = []
        var masks: [Int] = []
        var points: [Int] = []
        let interior: [GridPoint] = AuroraGeodeCrystal.interior(level)
        for index in 0..<interior.count where !held.contains(interior[index]) {
            let x: Int = Int(interior[index].x)
            let y: Int = Int(interior[index].y)
            let own: [Int] = fans(level, x: x, y: y)
            exits += AuroraGeodeLevel.compassCount
            for aim in 0..<own.count where own[aim] & ~wanted == 0 {
                candidates.append(AuroraGeodeSource(x: x, y: y, aim: aim))
                masks.append(own[aim])
                points.append(index)
            }
        }
        var found: [[Int]] = []
        for first in 0..<candidates.count {
            let one: Int = masks[first] | lit
            if free == 1 {
                if one == wanted { found.append([first]) }
                continue
            }
            for second in (first + 1)..<max(candidates.count, first + 1)
            where one | masks[second] == wanted && points[second] != points[first] {
                found.append([first, second])
            }
        }
        return PlacementCount(candidates: candidates, placements: found, exits: exits)
    }

    /// The locks of `draft` that leave its hidden placement the only one, through the shared
    /// `CurriculumRepair.repaired` with at most ``maxRepairs`` rounds.
    ///
    /// Probe: count for the current locks; the hidden placement must be listed ("targetFails", which cannot fire); one
    /// placement settles. Repair, against the first other placement: "ambiguous" when `mostLocked` sources are locked
    /// or fewer than two are free; else lock, at its hidden value, the free source whose hidden value the competitor
    /// does not use and the fewest placements contain, the lowest index on a tie. `onCount` receives every count.
    ///
    /// Range: a draft whose free sources number 1 or 2 ("invalidLevel" for others or a refused shell). Cost: at most
    /// four counts. No draw; deterministic.
    static func repaired(_ draft: GeodeDraft, targets: [Int], mostLocked: Int, onCount: (PlacementCount) -> Void)
        -> Result<Repaired, CurriculumRejection> {
        let hidden: [AuroraGeodeSource] = draft.hidden.sources
        // The shared loop calls the probe and then the repair for the same locks, so the repair reads the last count.
        var last: PlacementCount = PlacementCount(candidates: [], placements: [], exits: 0)
        var rounds: Int = 0
        let settled: Result<[Int], CurriculumRejection> = CurriculumRepair.repaired(
            draft.prelocked, maxRounds: maxRepairs,
            probe: { (locked: [Int]) -> Result<CurriculumProbe, CurriculumRejection> in
                guard let level = shell(draft, locked: locked),
                      let count = placements(level, targets: targets) else { return .failure(reject("invalidLevel")) }
                onCount(count)
                last = count
                var goal: [Int] = []
                for source in level.freeSources {
                    guard let index = count.candidates.firstIndex(of: hidden[source]) else {
                        return .failure(reject("targetFails"))
                    }
                    goal.append(index)
                }
                goal.sort()
                guard count.placements.contains(goal) else { return .failure(reject("targetFails")) }
                if count.placements.count == 1 { return .success(.settled) }
                return .success(.ambiguous(goal: goal, solutions: count.placements))
            },
            repair: { (locked: [Int], competitor: [Int]) -> [Int]? in
                guard let source = separator(hidden, locked: locked, competitor: competitor, count: last,
                                             mostLocked: mostLocked) else { return nil }
                rounds += 1
                return (locked + [source]).sorted()
            })
        switch settled {
        case .success(let locked):
            return .success(Repaired(locked: locked, rounds: rounds, placements: last.placements.count))
        case .failure(let rejection):
            return .failure(rejection)
        }
    }

    /// The source the repair locks (its rule is in ``repaired(_:targets:mostLocked:onCount:)``), or nil.
    /// Cost: O(sources · placements). Deterministic.
    private static func separator(_ hidden: [AuroraGeodeSource], locked: [Int], competitor: [Int],
                                  count: PlacementCount, mostLocked: Int) -> Int? {
        guard locked.count < mostLocked, hidden.count - locked.count >= 2 else { return nil }
        var best: (source: Int, left: Int)? = nil
        for source in 0..<hidden.count where !locked.contains(source) {
            guard let value = count.candidates.firstIndex(of: hidden[source]), !competitor.contains(value) else {
                continue
            }
            var left: Int = 0
            for placement in count.placements where placement.contains(value) { left += 1 }
            if let known = best, known.left <= left { continue }
            best = (source: source, left: left)
        }
        return best?.source
    }
}

// MARK: - Start, key level and acceptance

extension AuroraGeodeCompiler {
    /// The start: one draw of the walk length in `walk`, then the shared `PuzzleWalk.walk` from the hidden setting on
    /// the shell with the final locks, and the end of those edits by `PuzzleReplay.replayed`. "walk" when any of them
    /// gives none, which cannot fire for a draft. The end may be the hidden setting again or another one that solves;
    /// the key level refuses it.
    ///
    /// Cost: one level check and at most 60 edits per step. Deterministic: 1 + steps draws.
    static func started(_ draft: GeodeDraft, locked: [Int], walk: ClosedRange<Int>, random: inout SeededRandom)
        -> Result<AuroraGeodeSetting, CurriculumRejection> {
        let steps: Int = random.int(walk)
        guard let level = shell(draft, locked: locked) else { return .failure(reject("walk")) }
        let puzzle: AuroraGeodePuzzle = AuroraGeodePuzzle(level: level)
        guard let edits = PuzzleWalk.walk(puzzle, from: draft.hidden, steps: steps, random: &random),
              let end = PuzzleReplay.replayed(puzzle, moves: edits, from: draft.hidden) else {
            return .failure(reject("walk"))
        }
        return .success(end)
    }

    /// The key level of `draft`: the walked start, the final locks and the target, id "ag-key", budget 40.
    /// "invalidLevel" when the loader refuses it, for example because the start already solves.
    /// Cost: one level check. Deterministic.
    static func keyLevel(_ draft: GeodeDraft, locked: [Int], start: AuroraGeodeSetting, targets: [Int])
        -> Result<AuroraGeodeLevel, CurriculumRejection> {
        guard let level = checkedLevel(id: Manifest.keyID, width: draft.width, height: draft.height, cuts: draft.cuts,
                                       sources: start.sources, locked: locked, targets: targets,
                                       budget: Manifest.keyBudget) else { return .failure(reject("invalidLevel")) }
        return .success(level)
    }

    /// A lower bound of the edits from the level's start to the placement of `hidden`: over the relabelings of the free
    /// sources, the least sum of 1 for a different aim plus the compass distance of the points (the larger coordinate
    /// distance). Never above the true count, which other sources in the way can only raise. `Int.max` when `hidden`
    /// has another number of sources.
    /// Cost: O(f! · f). Deterministic.
    static func lowerBound(_ level: AuroraGeodeLevel, hidden: AuroraGeodeSetting) -> Int {
        let start: [AuroraGeodeSource] = level.startSetting.sources
        let goal: [AuroraGeodeSource] = hidden.sources
        guard goal.count == start.count else { return Int.max }
        let free: [Int] = level.freeSources
        var least: Int = Int.max
        for order in IndexPermutations.all(count: free.count) {
            var total: Int = 0
            for position in 0..<free.count {
                let from: AuroraGeodeSource = start[free[position]]
                let to: AuroraGeodeSource = goal[free[order[position]]]
                total += max(abs(from.x - to.x), abs(from.y - to.y)) + (from.aim == to.aim ? 0 : 1)
            }
            least = min(least, total)
        }
        return least
    }

    /// ``accept(_:hidden:moves:slack:)`` calling `onSolve` once with the solver's result.
    static func accept(_ level: AuroraGeodeLevel, hidden: AuroraGeodeSetting, moves: ClosedRange<Int>, slack: Int,
                       onSolve: (AuroraGeodeSolverResult) -> Void)
        -> Result<AuroraGeodeWitness, CurriculumRejection> {
        let result: AuroraGeodeSolverResult
        do {
            result = try AuroraGeodeSolver.solve(level, start: nil, budget: workBudget)
        } catch {
            // Cannot fire: a checked level's start is a board and the budget is in range.
            return .failure(reject("invalidLevel"))
        }
        onSolve(result)
        var solved: AuroraGeodeWitness? = nil
        let kind: CurriculumSolveKind
        switch result {
        case .solved(let witness):
            solved = witness
            kind = .solved
        case .trivial: kind = .trivial
        case .stranded, .unsolvable: kind = .unsolvable
        case .undecided: kind = .undecided
        }
        let wanted: [AuroraGeodeSource]? = placement(of: hidden, in: level)
        return CurriculumAcceptance.accept(
            solved, kind: kind,
            summary: { (witness: AuroraGeodeWitness) -> CurriculumSolveSummary in
                let reached: [AuroraGeodeSource]? = placement(of: witness.target, in: level)
                return CurriculumSolveSummary(
                    kind: .solved, certified: witness.certificate != nil,
                    unique: isOnePlacement(level, witness: witness, wanted: wanted),
                    targetMatches: wanted != nil && reached == wanted, moveCount: witness.moveCount,
                    hasContrast: witness.contrast != nil)
            },
            moves: moves, slack: slack, largestBudget: Manifest.keyBudget,
            replays: { (witness: AuroraGeodeWitness) -> Bool in
                guard let stored = rebuilt(level, id: level.id, budget: witness.moveCount + slack) else { return false }
                return AuroraGeodeReplay.verify(stored, witness: witness)
            })
    }

    /// Whether the solving settings of `level` are the f! relabelings of the placement `wanted` and nothing else:
    /// `solutionCount` = f! and every solution of the certificate is `wanted` up to the order of the free sources.
    /// Cost: O(certificate), at most f! solutions converted. Deterministic.
    static func isOnePlacement(_ level: AuroraGeodeLevel, witness: AuroraGeodeWitness,
                               wanted: [AuroraGeodeSource]?) -> Bool {
        guard let wanted, witness.solutionCount == factorial(level.freeSources.count) else { return false }
        for values in witness.certificate?.solutions ?? [] {
            guard let setting = AuroraGeodeCrystal.setting(level, values: values),
                  placement(of: setting, in: level) == wanted else { return false }
        }
        return true
    }

    /// The placement of `setting`: the values of the level's free sources, sorted by row, column and aim, so that
    /// relabelings are equal. Nil when the setting has another number of sources. Cost: O(f log f). Deterministic.
    static func placement(of setting: AuroraGeodeSetting, in level: AuroraGeodeLevel) -> [AuroraGeodeSource]? {
        guard setting.sources.count == level.sourceCount else { return nil }
        var result: [AuroraGeodeSource] = []
        for source in level.freeSources { result.append(setting.sources[source]) }
        result.sort(by: precedes)
        return result
    }

    /// The order of ``placement(of:in:)``: by row, then column, then aim.
    private static func precedes(_ left: AuroraGeodeSource, _ right: AuroraGeodeSource) -> Bool {
        if left.y != right.y { return left.y < right.y }
        if left.x != right.x { return left.x < right.x }
        return left.aim < right.aim
    }

    /// The last checks of a key level in order: ``lowerBound(_:hidden:)`` outside the shape's moves ("outOfBand",
    /// before any solve), the acceptance with the shape's moves and slack (its reasons), an idea introduced after band
    /// index `band` ("untaught"), the geometry key or the level's fingerprint in `seen` ("duplicate"), and
    /// ``goalCap`` levels of the goal already in `goals` ("repeatGoal"). Each key is computed once.
    ///
    /// Range: `level` a key level (id "ag-key", budget 40). Cost: at most one solve and 8 · (n! + 1) images.
    /// Deterministic. `onSolve` is called at most once.
    static func finish(_ level: AuroraGeodeLevel, hidden: AuroraGeodeSetting, shape: AuroraGeodeBandShape, band: Int,
                       seen: Set<String>, goals: [String: Int], onSolve: (AuroraGeodeSolverResult) -> Void)
        -> Result<Finished, CurriculumRejection> {
        guard shape.moves.contains(lowerBound(level, hidden: hidden)) else { return .failure(reject("outOfBand")) }
        let witness: AuroraGeodeWitness
        switch accept(level, hidden: hidden, moves: shape.moves, slack: shape.slack, onSolve: onSolve) {
        case .success(let found): witness = found
        case .failure(let rejection): return .failure(rejection)
        }
        guard CurriculumIdeas.isTaught(ideas(level, witness: witness), band: band, introduction: introduction) else {
            return .failure(reject("untaught"))
        }
        let key: String = geometryKey(level)
        let fingerprint: String = level.fingerprint
        guard !seen.contains(key), !seen.contains(fingerprint) else { return .failure(reject("duplicate")) }
        let goal: String = goalKey(level)
        guard goals[goal, default: 0] < goalCap else { return .failure(reject("repeatGoal")) }
        return .success(Finished(witness: witness, key: key, fingerprint: fingerprint, goal: goal))
    }

    /// The band index that introduces `idea`: `turn`, `spill` 0; `twin`, `anchor` 1; `bevel`, `prism` 2; `trio`,
    /// `overlap` 3; `wide`, `trek` 4. The idea gate reads this, not the shapes' `ideas`. Cost: O(1).
    static func introduction(of idea: AuroraGeodeIdea) -> Int {
        switch idea {
        case .turn, .spill: 0
        case .twin, .anchor: 1
        case .bevel, .prism: 2
        case .trio, .overlap: 3
        case .wide, .trek: 4
        }
    }
}

// MARK: - Keys

extension AuroraGeodeCompiler {
    /// What ``goalKey(_:)`` hashes of one image: everything but the free sources' starts, the id and the budget.
    private struct GoalImage: Encodable {
        /// The width.
        let width: Int
        /// The height.
        let height: Int
        /// The cuts NE, NW, SW, SE.
        let cuts: [Int]
        /// The target masks by compass index.
        let targets: [Int]
        /// The locked sources as [x, y, aim], sorted.
        let locked: [[Int]]
        /// The number of free sources.
        let free: Int

        /// The goal of `level`. Cost: O(sources log sources).
        init(_ level: AuroraGeodeLevel) {
            width = level.width
            height = level.height
            cuts = level.cuts
            targets = level.targets
            var fixed: [[Int]] = []
            for source in level.locked {
                fixed.append([level.sourceX[source], level.sourceY[source], level.aims[source]])
            }
            fixed.sort { (left: [Int], right: [Int]) -> Bool in left.lexicographicallyPrecedes(right) }
            locked = fixed
            free = level.freeSources.count
        }
    }

    /// The image of `level` under a symmetry of the lattice and an order of its sources (new source k is old source
    /// `relabeling[k]`), with id "ag-key" and budget 40 and without the flag.
    ///
    /// The lattice points are the cells of a `CellGrid` of height + 1 rows and width + 1 columns; the four symmetries
    /// that swap rows and columns map into the transposed crystal. Aims, cut corners and target facets follow the
    /// compass; a reflection reverses the order of the bands, so bits 0 and 2 of every target exchange. An image of a
    /// solved setting solves the image of the level. Nil for a `relabeling` that is no order of the sources or an image
    /// the loader refuses, never for a checked level and an order of its sources.
    ///
    /// Cost: one level check. Deterministic.
    static func image(_ level: AuroraGeodeLevel, under symmetry: GridSymmetry, relabeling: [Int])
        -> AuroraGeodeLevel? {
        guard relabeling.sorted() == Array(0..<level.sourceCount),
              let grid = CellGrid(rows: level.height + 1, columns: level.width + 1) else { return nil }
        let swaps: Bool
        let mirrors: Bool
        switch symmetry {
        case .identity, .halfTurn: (swaps, mirrors) = (false, false)
        case .mirrorRows, .mirrorColumns: (swaps, mirrors) = (false, true)
        case .quarterTurn, .threeQuarterTurn: (swaps, mirrors) = (true, false)
        case .transpose, .antiTranspose: (swaps, mirrors) = (true, true)
        }
        let mapped: CellGrid = swaps ? grid.transposed : grid
        guard let compass = compassImages(grid, under: symmetry) else { return nil }
        var sources: [AuroraGeodeSource] = []
        var locked: [Int] = []
        for position in 0..<relabeling.count {
            let old: Int = relabeling[position]
            guard let cell = grid.index(row: level.sourceY[old], column: level.sourceX[old]),
                  let moved = swaps ? grid.transposedImage(of: cell, under: symmetry)
                                    : grid.image(of: cell, under: symmetry) else { return nil }
            sources.append(AuroraGeodeSource(x: mapped.column(of: moved), y: mapped.row(of: moved),
                                             aim: compass[level.aims[old]]))
            if level.locked.contains(old) { locked.append(position) }
        }
        // Corner k of `cuts` (NE, NW, SW, SE) is compass index 2k + 1.
        var cuts: [Int] = level.cuts
        for corner in 0..<level.cuts.count { cuts[compass[2 * corner + 1] / 2] = level.cuts[corner] }
        var targets: [Int] = level.targets
        for facet in 0..<level.targets.count {
            let mask: Int = level.targets[facet]
            targets[compass[facet]] = mirrors ? (mask & 2) | (mask & 1) << 2 | mask >> 2 : mask
        }
        return checkedLevel(id: Manifest.keyID, width: mapped.columns - 1, height: mapped.rows - 1, cuts: cuts,
                            sources: sources, locked: locked, targets: targets, budget: Manifest.keyBudget)
    }

    /// The image of every compass index under `symmetry`: the sum of the images of its axis steps
    /// (`CellGrid.stepImage`; axis 0 changes the column x, axis 1 the row y). Nil never for a symmetry of the lattice.
    /// Cost: at most 16 step images. Deterministic.
    private static func compassImages(_ grid: CellGrid, under symmetry: GridSymmetry) -> [Int]? {
        var result: [Int] = []
        for direction in AuroraGeodeCrystal.compass {
            var image: (dx: Int, dy: Int) = (dx: 0, dy: 0)
            for (axis, sign) in [(0, direction.dx), (1, direction.dy)] where sign != 0 {
                guard let step = grid.stepImage(axis: axis, sign: sign, under: symmetry) else { return nil }
                if step.axis == 0 { image.dx += step.sign } else { image.dy += step.sign }
            }
            let wanted: (dx: Int, dy: Int) = image
            guard let index = AuroraGeodeCrystal.compass.firstIndex(where: { (other: (dx: Int, dy: Int)) -> Bool in
                other.dx == wanted.dx && other.dy == wanted.dy
            }) else { return nil }
            result.append(index)
        }
        return result
    }

    /// The two texts an entry leaves in the band's seen set: its geometry key and the fingerprint of its level at id
    /// "ag-key" and budget 40. Cost: one geometry key, one level check and one fingerprint. Deterministic.
    static func seenKeys(of entry: Entry) -> [String] {
        var result: [String] = [geometryKey(entry.level)]
        if let level = rebuilt(entry.level, id: Manifest.keyID, budget: Manifest.keyBudget) {
            result.append(level.fingerprint)
        }
        return result
    }

    /// `level` with another id and budget, every other field and the flag kept; nil when the loader refuses them.
    /// Cost: one level check. Deterministic.
    static func rebuilt(_ level: AuroraGeodeLevel, id: String, budget: Int) -> AuroraGeodeLevel? {
        do {
            return try AuroraGeodeLevel(version: level.version, id: id, width: level.width, height: level.height,
                                        cuts: level.cuts, sourceX: level.sourceX, sourceY: level.sourceY,
                                        aims: level.aims, locked: level.locked, targets: level.targets,
                                        budget: budget, certifiedImpossible: level.certifiedImpossible)
        } catch {
            return nil
        }
    }
}

// MARK: - Compilation

extension AuroraGeodeCompiler {
    /// One attempt for band index `band` (see the file header): the accepted candidate, ordered by its moves and the
    /// fingerprint of its key level, with slot and attempt 0 for the caller to stamp, or the first rejection.
    ///
    /// Cost: one draft, at most four counts, one walk and at most one solve. Deterministic: every draw is from
    /// `random`. `observe` receives each count and the solve.
    static func candidate(_ shape: AuroraGeodeBandShape, band: Int, random: inout SeededRandom, seen: Set<String>,
                          goals: [String: Int], observe: Observer) -> Candidate {
        let drafted: GeodeDraft
        switch draft(shape, random: &random) {
        case .success(let value): drafted = value
        case .failure(let rejection): return .failure(rejection)
        }
        guard let targets = Self.targets(of: drafted) else { return .failure(reject("invalidLevel")) }
        let fixed: Repaired
        switch repaired(drafted, targets: targets, mostLocked: shape.mostLocked,
                        onCount: { (count: PlacementCount) -> Void in
                            observe(.counted(band: band, exits: count.exits))
                        }) {
        case .success(let value): fixed = value
        case .failure(let rejection): return .failure(rejection)
        }
        let start: AuroraGeodeSetting
        switch started(drafted, locked: fixed.locked, walk: shape.walk, random: &random) {
        case .success(let value): start = value
        case .failure(let rejection): return .failure(rejection)
        }
        let level: AuroraGeodeLevel
        switch keyLevel(drafted, locked: fixed.locked, start: start, targets: targets) {
        case .success(let value): level = value
        case .failure(let rejection): return .failure(rejection)
        }
        let finished: Finished
        switch finish(level, hidden: drafted.hidden, shape: shape, band: band, seen: seen, goals: goals,
                      onSolve: { (result: AuroraGeodeSolverResult) -> Void in
                          observe(.solved(record(result, band: band, level: level, placements: fixed.placements)))
                      }) {
        case .success(let value): finished = value
        case .failure(let rejection): return .failure(rejection)
        }
        let accepted: Accepted = Accepted(level: level, slack: shape.slack, witness: finished.witness,
                                          repairs: fixed.rounds, goal: finished.goal, slot: 0, attempt: 0)
        return .success(CurriculumCandidate(value: accepted, order: finished.witness.moveCount,
                                            fingerprint: finished.fingerprint, key: finished.key))
    }

    /// The record of one solve of `level`, whose draft had `placements` placements at its final locks. Cost: O(1).
    private static func record(_ result: AuroraGeodeSolverResult, band: Int, level: AuroraGeodeLevel,
                               placements: Int) -> SolveRecord {
        let solutions: Int?
        let work: Int
        switch result {
        case .solved(let witness), .trivial(let witness): (solutions, work) = (witness.solutionCount, witness.work)
        case .stranded(let count, _, let spent, _): (solutions, work) = (count, spent)
        case .unsolvable(let spent, _): (solutions, work) = (0, spent)
        case .undecided(let spent): (solutions, work) = (nil, spent)
        }
        return SolveRecord(band: band, placements: placements, freeSources: level.freeSources.count,
                           solutionCount: solutions, work: work)
    }

    /// The level of the authored recipe at `index`: the one attempt of its seed, stamped with its position and search
    /// index. The level must use the recipe's idea and, at position 0, must not use the idea of the band's position-1
    /// recipe. Records its key and fingerprint in `seen` and its goal in `goals`.
    ///
    /// Cost: one attempt. Deterministic.
    /// - Throws: ``AuroraGeodeCurriculumError/recipe(index:reason:)`` with the attempt's own rejection reason, "idea",
    ///   or "band" for a recipe whose band has no shape (never in a checked manifest).
    static func checkAuthored(_ recipe: AuroraGeodeRecipe, index: Int, manifest: Manifest, seen: inout Set<String>,
                              goals: inout [String: Int], observe: Observer)
        throws(AuroraGeodeCurriculumError) -> Accepted {
        guard manifest.shapes.indices.contains(recipe.band), index >= 0, recipe.search >= 0 else {
            throw .recipe(index: index, reason: "band")
        }
        let base: UInt64 = SeedDerivation.derive(manifest.seed, index: authoredSeedBase + UInt64(index))
        var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(base, index: UInt64(recipe.search)))
        let found: CurriculumCandidate<Accepted>
        switch candidate(manifest.shapes[recipe.band], band: recipe.band, random: &random, seen: seen, goals: goals,
                         observe: observe) {
        case .success(let value): found = value
        case .failure(let rejection): throw .recipe(index: index, reason: rejection.reason)
        }
        let used: Set<AuroraGeodeIdea> = ideas(found.value.level, witness: found.value.witness)
        guard used.contains(recipe.idea) else { throw .recipe(index: index, reason: "idea") }
        if recipe.position == 0, manifest.authored.indices.contains(index + 1),
           used.contains(manifest.authored[index + 1].idea) {
            throw .recipe(index: index, reason: "idea")
        }
        seen.insert(found.key)
        seen.insert(found.fingerprint)
        goals[found.value.goal, default: 0] += 1
        observe(.filled(band: recipe.band, slot: recipe.position, attempt: recipe.search))
        return found.value.placed(slot: recipe.position, attempt: recipe.search)
    }

    /// The two authored entries of band index `band` at their stored indices, from fresh seen keys and goals.
    ///
    /// Cost: two attempts and one variety plan. Deterministic.
    /// - Throws: ``AuroraGeodeCurriculumError/shape(band:reason:)`` with "band", or the error of
    ///   ``checkAuthored(_:index:manifest:seen:goals:observe:)``.
    static func authoredSlots(_ manifest: Manifest, band: Int, observe: Observer)
        throws(AuroraGeodeCurriculumError) -> [Entry] {
        guard manifest.shapes.indices.contains(band) else { throw .shape(band: band, reason: "band") }
        let plan: [LevelVariety] = varieties(manifest)
        var seen: Set<String> = []
        var goals: [String: Int] = [:]
        var entries: [Entry] = []
        for position in 0..<Manifest.authoredPerBand {
            let index: Int = band * Manifest.authoredPerBand + position
            let accepted: Accepted = try checkAuthored(manifest.authored[index], index: index, manifest: manifest,
                                                       seen: &seen, goals: &goals, observe: observe)
            entries.append(try entry(manifest, index: band * Manifest.perBand + position, accepted: accepted,
                                     varieties: plan))
        }
        return entries
    }

    /// ``compile(_:)`` reporting every ``Event`` to `observe`. The result does not depend on the observer.
    static func compile(_ manifest: Manifest, observe: Observer)
        throws(AuroraGeodeCurriculumError) -> AuroraGeodeCurriculum {
        let joined: (entries: [Entry], rejections: [String: Int]) = try CurriculumBandAssembly.joinBands(
            bandCount: manifest.shapes.count, as: AuroraGeodeCurriculumError.self,
            band: { (band: Int) throws(AuroraGeodeCurriculumError) -> (entries: [Entry], rejections: [String: Int]) in
                try compileDetailed(manifest, band: band, observe: observe)
            },
            key: { (entry: Entry) -> String in geometryKey(entry.level) },
            position: { (entry: Entry) -> (band: Int, level: Int) in (band: entry.band, level: entry.index) })
        return AuroraGeodeCurriculum(id: manifest.id, seed: manifest.seed, entries: joined.entries,
                                     rejections: joined.rejections)
    }

    /// The entries of band index `band` in final order and the rejections of its generated slots, through the shared
    /// `CurriculumBandAssembly.assemble`. The goal counts live here: the shared seen set holds keys and fingerprints
    /// only. The filler asks for positions and attempts in ascending order and leaves a position at its first accepted
    /// attempt, so the candidate closure counts both.
    ///
    /// Cost and errors: as ``compileBand(_:band:)``. Deterministic.
    static func compileDetailed(_ manifest: Manifest, band: Int, observe: Observer)
        throws(AuroraGeodeCurriculumError) -> (entries: [Entry], rejections: [String: Int]) {
        guard manifest.shapes.indices.contains(band) else { throw .shape(band: band, reason: "band") }
        let shape: AuroraGeodeBandShape = manifest.shapes[band]
        var goals: [String: Int] = [:]
        var slot: Int = Manifest.authoredPerBand
        var attempt: Int = 0
        let assembled: CurriculumBandAssembled<Accepted> = try CurriculumBandAssembly.assemble(
            band: band, shapeCount: manifest.shapes.count, perBand: Manifest.perBand,
            authored: Manifest.authoredPerBand, authoredCount: manifest.authored.count, attempts: shape.attempts,
            seed: manifest.seed, as: AuroraGeodeCurriculumError.self,
            check: { (index: Int, seen: inout Set<String>) throws(AuroraGeodeCurriculumError) -> Accepted in
                try checkAuthored(manifest.authored[index], index: index, manifest: manifest, seen: &seen,
                                  goals: &goals, observe: observe)
            },
            candidate: { (random: inout SeededRandom, seen: Set<String>) -> Candidate in
                switch candidate(shape, band: band, random: &random, seen: seen, goals: goals, observe: observe) {
                case .success(let found):
                    let stamped: CurriculumCandidate<Accepted> = CurriculumCandidate(
                        value: found.value.placed(slot: slot, attempt: attempt), order: found.order,
                        fingerprint: found.fingerprint, key: found.key)
                    observe(.filled(band: band, slot: slot, attempt: attempt))
                    goals[found.value.goal, default: 0] += 1
                    slot += 1
                    attempt = 0
                    return .success(stamped)
                case .failure(let rejection):
                    attempt += 1
                    return .failure(rejection)
                }
            })
        let plan: [LevelVariety] = varieties(manifest)
        var entries: [Entry] = []
        for position in 0..<assembled.values.count {
            entries.append(try entry(manifest, index: band * Manifest.perBand + position,
                                     accepted: assembled.values[position], varieties: plan))
        }
        observe(.compiled(band: band, rejections: assembled.rejections))
        return (entries: entries, rejections: assembled.rejections)
    }

    /// ``compileSlot(_:band:slot:seen:goals:)`` reporting its counts, solves and accepted attempt to `observe`,
    /// through the shared `CurriculumBandFiller.fillOne`.
    static func compileSlot(_ manifest: Manifest, band: Int, slot: Int, seen: Set<String>, goals: [String: Int],
                            observe: Observer) throws(AuroraGeodeCurriculumError) -> Entry {
        guard manifest.shapes.indices.contains(band) else { throw .shape(band: band, reason: "band") }
        guard slot >= Manifest.authoredPerBand, slot < Manifest.perBand else {
            throw .shape(band: band, reason: "position")
        }
        let shape: AuroraGeodeBandShape = manifest.shapes[band]
        let filled: CurriculumSlotFill<Accepted> = try CurriculumBandFiller.fillOne(
            band: band, perBand: Manifest.perBand, position: slot, attempts: shape.attempts, seed: manifest.seed,
            seen: seen, as: AuroraGeodeCurriculumError.self,
            candidate: { (random: inout SeededRandom, known: Set<String>) -> Candidate in
                candidate(shape, band: band, random: &random, seen: known, goals: goals, observe: observe)
            })
        observe(.filled(band: band, slot: slot, attempt: filled.attempt))
        return try entry(manifest, index: band * Manifest.perBand + slot,
                         accepted: filled.candidate.value.placed(slot: slot, attempt: filled.attempt),
                         varieties: varieties(manifest))
    }

    /// `entry` moved to catalog index `index` of its band: the id, world, tier, palette and variety of that index,
    /// every other field kept. Cost: one level check, one goal key and one variety plan. Deterministic.
    /// - Throws: ``AuroraGeodeCurriculumError/shape(band:reason:)`` with "position" for an index outside the band.
    static func placed(_ entry: Entry, manifest: Manifest, index: Int) throws(AuroraGeodeCurriculumError) -> Entry {
        guard index >= 0, AuroraGeodeCurriculum.band(of: index) == entry.band else {
            throw .shape(band: entry.band, reason: "position")
        }
        let accepted: Accepted = Accepted(level: entry.level, slack: entry.level.budget - entry.moveCount,
                                          witness: AuroraGeodeCurriculum.witness(entry), repairs: entry.repairs,
                                          goal: goalKey(entry.level), slot: entry.slot, attempt: entry.attempt)
        return try Self.entry(manifest, index: index, accepted: accepted, varieties: varieties(manifest))
    }

    /// The catalog entry of `accepted` at `index`: the level with id ag-NNN and budget moves + slack, the witness, the
    /// world, tier and variety of the index; a slot below 2 is authored and takes its recipe's idea and note.
    ///
    /// Cost: one level check. Deterministic.
    /// - Throws: ``AuroraGeodeCurriculumError/shape(band:reason:)`` with "position" for an index without a variety or a
    ///   recipe, "level" for a refused final level or a witness without a contrast; none fires for an accepted value.
    static func entry(_ manifest: Manifest, index: Int, accepted: Accepted, varieties: [LevelVariety])
        throws(AuroraGeodeCurriculumError) -> Entry {
        let band: Int = AuroraGeodeCurriculum.band(of: index)
        guard varieties.indices.contains(index) else { throw .shape(band: band, reason: "position") }
        var recipe: AuroraGeodeRecipe? = nil
        if accepted.slot < Manifest.authoredPerBand {
            let place: Int = band * Manifest.authoredPerBand + accepted.slot
            guard manifest.authored.indices.contains(place) else { throw .shape(band: band, reason: "position") }
            recipe = manifest.authored[place]
        }
        let witness: AuroraGeodeWitness = accepted.witness
        let id: String = CurriculumText.levelID(prefix: AuroraGeodeCurriculum.idPrefix, index: index)
        guard let level = rebuilt(accepted.level, id: id, budget: witness.moveCount + accepted.slack),
              let contrast = witness.contrast else { throw .shape(band: band, reason: "level") }
        let world: Int = AuroraGeodeCurriculum.world(of: index)
        return Entry(index: index, band: band, world: world, tier: world, slot: accepted.slot,
                     attempt: accepted.attempt, authored: recipe != nil, level: level, target: witness.target,
                     moves: witness.moves, moveCount: witness.moveCount, solutionCount: witness.solutionCount,
                     work: witness.work, repairs: accepted.repairs, contrast: contrast, idea: recipe?.idea,
                     note: recipe?.note, palette: varieties[index].paletteID, variety: varieties[index].values)
    }

    /// The variety of every catalog index of `manifest`: `LevelVarietyPlanner.planCurriculum` with ``varietySpec``, the
    /// manifest's seed, its bands and 20 levels each. Cost: O(bands · 20). Deterministic.
    static func varieties(_ manifest: Manifest) -> [LevelVariety] {
        LevelVarietyPlanner.planCurriculum(varietySpec, seed: manifest.seed, bands: manifest.shapes.count,
                                           perBand: Manifest.perBand)
    }
}
