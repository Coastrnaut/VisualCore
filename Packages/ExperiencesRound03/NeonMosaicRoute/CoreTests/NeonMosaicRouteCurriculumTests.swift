// NeonMosaicRouteCurriculumTests — feature R03-G12-03 T-R03G1203-011, 014, 018, 020, 022 (agent D)
// (FR-R03G1203-001 … 012; SC-R03G1203-001 … 007; clarifications 3 … 6 and clarify Q4; research D4 … D7;
// contracts/curriculum.md). Each band of the standard manifest is compiled once per process (a shared static per band,
// `Compiler.compileDetailed`; `PROBE curriculum-compile-seconds <s> band <b>`, no time assertion; band 5 never twice)
// and the fresh catalog is checked: 100 entries, 20 per band in band order, ids nm-001 … nm-100, world index / 10 + 1
// and tier = world; per level the solver finds the stored witness with exactly one solving arrangement and a
// certificate that `NeonMosaicRouteReplay.verifyCertificate` re-checks to 1, the witness verifies with
// `NeonMosaicRouteReplay.verify`, its actions (`NeonMosaicRouteReplay.actions(for:level:)`: the swaps, then a commit)
// played through `NeonMosaicRoutePlay` leave it solved at the target with swapCount = swaps.count ≤ budget = swapCount
// + slack ≤ 60, and the contrast breaks the wave with the stored judgement; on bands 1 … 4 (at most 5,040
// arrangements) a brute force over every distinct permutation of the movable hues with
// `NeonMosaicRouteWave.physicalJudge` finds exactly the target and `PuzzleValidator.certify` with
// `NeonMosaicRoutePuzzle` (uniqueness `.goal`) is valid with shortest == swapCount; 0 duplicate fingerprints and
// geometry keys; a quarter-turned copy of a square-board level and a half-turned, reflected, hue-shifted and negated
// copy of a catalog level share its geometry key, pass the authored check on their own and are refused `duplicate`
// once the key is seen. The 10 authored recipes pass the compiler's acceptance on their own and use their idea and no
// later one; the first 2 entries of each band are the authored recipes in order with idea and note; `practice` is never
// used; generated swap counts never decrease within a band and the band medians of the 18 generated levels rise
// strictly; palettes and variety values equal `LevelVarietyPlanner.planCurriculum` of the compiler's variety
// specification for the standard seed.
//
// The stored resource (`NeonMosaicRouteCurriculum.load()`, decoded once per process): its digest equals a pinned
// constant ("RECORD" until the writing run and two host runs agree; the test prints `PROBE curriculum-digest <value>`);
// each stored band encodes byte for byte equal to the fresh band; the stored rejection totals equal the sum of the
// fresh bands'; the file is the canonical encoding (sorted keys, final LF) of what it decodes to. With
// `VC_WRITE_CURRICULUM=<path>` the full catalog is compiled (`Compiler.compile`, the only compilation in that run) and
// written there instead, and every test that needs a fresh band returns at once. Another seed changes band 1's first
// drawn recipe and none of its authored levels; seeds 0 and UInt64.max are accepted. Refusals carry
// "r3-g12.curriculum": manifest, shape and recipe refusals in the check order, a band with 1 attempt and an
// unreachable swap range fails with `.exhausted` and no partial catalog, stored-form refusals (schema 2, tampered
// digest, noncanonical or refused level, bad swap or contrast row, bad reason text, a target that is no board, a
// witness that does not verify, wrong world, tier or swap count). Explicit types, plain loops (no nested literals),
// typed throws through `Result`; no `catch let … as`; no wall-clock assertion.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import NeonMosaicRouteCore

@Suite struct NeonMosaicRouteCurriculumTests {
    typealias Curriculum = NeonMosaicRouteCurriculum
    typealias Manifest = MosaicCurriculumManifest
    typealias Compiler = NeonMosaicRouteCompiler
    typealias Level = NeonMosaicRouteLevel
    typealias Entry = MosaicCurriculumEntry
    typealias Puzzle = NeonMosaicRoutePuzzle
    typealias Replay = NeonMosaicRouteReplay
    typealias Wave = NeonMosaicRouteWave
    typealias Play = NeonMosaicRoutePlay

    /// The pinned catalog digest ("RECORD" until the writing run and two host runs agree, T-R03G1203-027).
    static let pinnedDigest: String = "182963610db3781490345efd45470fba7c8785070f5cf57c8acae05300f4811e"
    /// The 0-based band in which each idea is introduced (spec "Ideas", research D6).
    static let introductionBand: [MosaicIdea: Int] = [
        .swap: 0, .pin: 0, .wall: 1, .stride: 1, .echo: 2, .backward: 2, .bigBoard: 3, .crowd: 3, .maze: 4,
    ]
    /// The authored ideas in written order (spec "Ideas").
    static let authoredIdeas: [MosaicIdea] = [
        .swap, .pin, .wall, .stride, .echo, .backward, .bigBoard, .crowd, .maze, .practice,
    ]
    /// The standard seed: the archive's first-row seed `c20858c7204b` (clarification 6).
    static let standardSeed: UInt64 = 0x0000_c208_58c7_204b
    /// The largest arrangement count checked by the brute force and `PuzzleValidator.certify` (bands 1 … 4).
    static let bruteForceCap: Int = 5_040
    /// The bands checked by the brute force: 0 … 3.
    static let bruteForceBands: Int = 4
    /// The largest level budget: 60.
    static let budgetCap: Int = 60
    /// The output path of the test-only write switch, or nil.
    static let writePath: String? = {
        guard let path = ProcessInfo.processInfo.environment["VC_WRITE_CURRICULUM"], !path.isEmpty else { return nil }
        return path
    }()

    // MARK: Shared work

    /// The stored catalog, decoded once per process.
    static let loaded: Result<Curriculum, MosaicCurriculumError> = Result { () throws(MosaicCurriculumError) in
        try Curriculum.load()
    }

    /// A band's fresh entries and rejection counts.
    typealias BandPart = (entries: [Entry], rejections: [String: Int])

    /// Band 0 of the standard manifest, compiled once per process.
    static let band0: Result<BandPart, MosaicCurriculumError> = timedBand(0)
    /// Band 1 of the standard manifest, compiled once per process.
    static let band1: Result<BandPart, MosaicCurriculumError> = timedBand(1)
    /// Band 2 of the standard manifest, compiled once per process.
    static let band2: Result<BandPart, MosaicCurriculumError> = timedBand(2)
    /// Band 3 of the standard manifest, compiled once per process.
    static let band3: Result<BandPart, MosaicCurriculumError> = timedBand(3)
    /// Band 4 of the standard manifest, compiled once per process.
    static let band4: Result<BandPart, MosaicCurriculumError> = timedBand(4)

    /// The shared compilation of `band` (entries and rejection counts).
    static func freshPart(_ band: Int) -> Result<BandPart, MosaicCurriculumError> {
        switch band {
        case 0: band0
        case 1: band1
        case 2: band2
        case 3: band3
        default: band4
        }
    }

    /// Compiles `band` of the standard manifest (`compileDetailed`, whose entries are `compileBand`'s), printing
    /// `PROBE curriculum-compile-seconds <s> band <band>`.
    static func timedBand(_ band: Int) -> Result<BandPart, MosaicCurriculumError> {
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let result: Result<BandPart, MosaicCurriculumError> = Result { () throws(MosaicCurriculumError) in
            try Compiler.compileDetailed(Manifest.standard, band: band)
        }
        print("PROBE curriculum-compile-seconds \(seconds(clock.now - started)) band \(band)")
        return result
    }

    /// A duration in seconds with three decimals.
    static func seconds(_ duration: Duration) -> String {
        let value: Double = Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
        return String(format: "%.3f", value)
    }

    /// Whether this run compiles the bands (false in a `VC_WRITE_CURRICULUM` run, which compiles only once).
    static var compilesBands: Bool { writePath == nil }

    /// Entry `index` of the fresh catalog (only its band is compiled).
    static func freshEntry(_ index: Int) throws -> Entry {
        let band: Int = index / Manifest.perBand
        let entries: [Entry] = try freshPart(band).get().entries
        let position: Int = index - bandStart(band)
        try #require(position >= 0 && position < entries.count, "band \(band) has \(entries.count) entries")
        return entries[position]
    }

    /// The fresh catalog: the five shared bands in order, rejections summed (the cross-band duplicate check of
    /// `compile` is proven by `noDuplicateFingerprintsOrGeometry`).
    static func freshCatalog() throws -> Curriculum {
        var entries: [Entry] = []
        var rejections: [String: Int] = [:]
        for band in 0..<Manifest.bandCount {
            let part: BandPart = try freshPart(band).get()
            entries.append(contentsOf: part.entries)
            for (key, value) in part.rejections { rejections[key, default: 0] += value }
        }
        return Curriculum(id: Manifest.standard.id, seed: Manifest.standard.seed, entries: entries,
                          rejections: rejections)
    }

    /// The stored catalog, or its load error.
    static func catalog() throws -> Curriculum {
        try loaded.get()
    }

    /// The standard manifest with another seed (same shapes and authored recipes), or nil when refused.
    static func reseeded(_ seed: UInt64) -> Manifest? {
        let standard: Manifest = Manifest.standard
        let result: Result<Manifest, MosaicCurriculumError> = Result { () throws(MosaicCurriculumError) in
            try Manifest(id: standard.id, seed: seed, shapes: standard.shapes, authored: standard.authored)
        }
        switch result {
        case .success(let manifest): return manifest
        case .failure: return nil
        }
    }

    // MARK: Helpers

    /// The id of catalog index `index`: "nm-" and index + 1 in three digits.
    static func levelID(_ index: Int) -> String {
        CurriculumText.levelID(prefix: "nm", index: index)
    }

    /// The first catalog index of `band`.
    static func bandStart(_ band: Int) -> Int {
        band * Manifest.perBand
    }

    /// The slack of `entry`: its authored recipe's, or its band shape's.
    static func slack(of entry: Entry) -> Int {
        let position: Int = entry.index - bandStart(entry.band)
        if position < Manifest.authoredPerBand {
            return Manifest.standard.authored[entry.band * Manifest.authoredPerBand + position].slack
        }
        return Manifest.standard.shapes[entry.band].slack
    }

    /// The witness stored in `entry`, as `NeonMosaicRouteReplay.verify` takes it (`work` is the search nodes).
    static func witness(_ entry: Entry) -> MosaicWitness {
        MosaicWitness(target: entry.target, swaps: entry.swaps, solutionCount: entry.solutionCount,
                      searchWork: entry.work, states: entry.states, contrast: entry.contrast, certificate: nil,
                      contradictsFlag: false)
    }

    /// The recipe of `entry`'s level and target with its slack, no idea and no note.
    static func recipe(of entry: Entry) -> MosaicRecipe {
        let level: Level = entry.level
        return MosaicRecipe(rows: level.rows, columns: level.columns, walls: level.walls, delta: level.delta,
                            source: level.source, target: entry.target, pinned: level.pinned,
                            start: level.startArrangement, slack: slack(of: entry), idea: nil, note: nil)
    }

    /// The next permutation of `values` in ascending lexicographic order (duplicates allowed), or false after the
    /// last one.
    static func nextPermutation(_ values: inout [Int]) -> Bool {
        guard values.count > 1 else { return false }
        var pivot: Int = values.count - 2
        while pivot >= 0 && values[pivot] >= values[pivot + 1] { pivot -= 1 }
        guard pivot >= 0 else { return false }
        var swapAt: Int = values.count - 1
        while values[swapAt] <= values[pivot] { swapAt -= 1 }
        values.swapAt(pivot, swapAt)
        var low: Int = pivot + 1
        var high: Int = values.count - 1
        while low < high {
            values.swapAt(low, high)
            low += 1
            high -= 1
        }
        return true
    }

    /// Every arrangement the public physical judgement solves, over every distinct permutation of the movable start
    /// hues (pinned squares at their level hue), and the number of permutations visited. Cost: one judgement per
    /// arrangement; call only up to ``bruteForceCap``.
    static func bruteForce(_ level: Level) -> (solutions: [MosaicArrangement], visited: Int) {
        let open: [Int] = level.openSquares
        var positions: [Int] = []
        var hues: [Int] = []
        for index in 0..<open.count where !level.pinned.contains(open[index]) {
            positions.append(index)
            hues.append(level.hues[index])
        }
        hues.sort()
        var found: [MosaicArrangement] = []
        var visited: Int = 0
        var more: Bool = true
        while more {
            var arrangement: MosaicArrangement = level.startArrangement
            for slot in 0..<positions.count { arrangement.hues[positions[slot]] = hues[slot] }
            visited += 1
            if Wave.physicalJudge(level, arrangement) == .solved { found.append(arrangement) }
            more = nextPermutation(&hues)
        }
        return (solutions: found, visited: visited)
    }

    /// The refusal `body` throws, or nil when it succeeds.
    static func refusal(_ body: () throws(MosaicCurriculumError) -> Void) -> MosaicCurriculumError? {
        let result: Result<Void, MosaicCurriculumError> = Result { () throws(MosaicCurriculumError) in
            try body()
        }
        switch result {
        case .success: return nil
        case .failure(let error): return error
        }
    }

    /// The manifest of seed 1 with `shapes`, `authored` and `id`, or its refusal.
    static func refusal(shapes: [MosaicBandShape], authored: [MosaicRecipe],
                        id: String = "neon-mosaic-route") -> MosaicCurriculumError? {
        refusal { () throws(MosaicCurriculumError) in
            _ = try Manifest(id: id, seed: 1, shapes: shapes, authored: authored)
        }
    }

    /// `shape` with other values (nil keeps the shape's own).
    static func reshaped(_ shape: MosaicBandShape, name: String? = nil, sizes: [MosaicBoardSize]? = nil,
                         walls: ClosedRange<Int>? = nil, deltas: [Int]? = nil, movable: ClosedRange<Int>? = nil,
                         extraPins: ClosedRange<Int>? = nil, arrangements: Int? = nil, walk: ClosedRange<Int>? = nil,
                         moves: ClosedRange<Int>? = nil, slack: Int? = nil, ideas: Set<MosaicIdea>? = nil,
                         attempts: Int? = nil) -> MosaicBandShape {
        MosaicBandShape(name: name ?? shape.name, sizes: sizes ?? shape.sizes, walls: walls ?? shape.walls,
                        deltas: deltas ?? shape.deltas, movable: movable ?? shape.movable,
                        extraPins: extraPins ?? shape.extraPins, arrangements: arrangements ?? shape.arrangements,
                        walk: walk ?? shape.walk, moves: moves ?? shape.moves, slack: slack ?? shape.slack,
                        ideas: ideas ?? shape.ideas, attempts: attempts ?? shape.attempts)
    }

    /// `recipe` with other parts (nil keeps the recipe's own).
    static func rebuilt(_ recipe: MosaicRecipe, rows: Int? = nil, delta: Int? = nil,
                        target: MosaicArrangement? = nil, pinned: [Int]? = nil, start: MosaicArrangement? = nil,
                        slack: Int? = nil, idea: MosaicIdea?? = nil, note: String?? = nil) -> MosaicRecipe {
        MosaicRecipe(rows: rows ?? recipe.rows, columns: recipe.columns, walls: recipe.walls,
                     delta: delta ?? recipe.delta, source: recipe.source, target: target ?? recipe.target,
                     pinned: pinned ?? recipe.pinned, start: start ?? recipe.start, slack: slack ?? recipe.slack,
                     idea: idea ?? recipe.idea, note: note ?? recipe.note)
    }

    /// The median of `values` (non-empty).
    static func median(_ values: [Int]) -> Double {
        let sorted: [Int] = values.sorted()
        let middle: Int = sorted.count / 2
        if sorted.count % 2 == 1 { return Double(sorted[middle]) }
        return Double(sorted[middle - 1] + sorted[middle]) / 2
    }

    /// The first recipe drawn for generated catalog index `index` of `shape` under `seed`: attempt k draws from
    /// `SeededRandom(derive(levelSeed, k))` with levelSeed = derive(seed, index) (the shared band filler's seeds).
    static func firstDrawn(_ shape: MosaicBandShape, seed: UInt64, index: Int) -> MosaicRecipe? {
        let levelSeed: UInt64 = SeedDerivation.derive(seed, index: UInt64(index))
        for attempt in 0..<max(0, shape.attempts) {
            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(levelSeed, index: UInt64(attempt)))
            if case .success(let recipe) = Compiler.generate(shape, random: &random) { return recipe }
        }
        return nil
    }

    // MARK: Exact images (spec clarification "Exact symmetries", research D4)

    /// One exact map: a board symmetry, then every hue h → (±h + shift) mod 12, with δ → 12 − δ when negated.
    struct TwinMap {
        let label: String
        let symmetry: GridSymmetry
        let shift: Int
        let negated: Bool
    }

    /// `hue` under `map`, on the ring of 12.
    static func mappedHue(_ hue: Int, map: TwinMap) -> Int {
        let signed: Int = map.negated ? -hue : hue
        return ((signed + map.shift) % 12 + 12) % 12
    }

    /// The image of `recipe` under `map`: walls, source and pins mapped through `CellGrid.image(of:under:)` and sorted,
    /// target and start hues re-listed in row-major order of the mapped open squares; slack kept; no idea, no note.
    static func image(of recipe: MosaicRecipe, map: TwinMap) throws -> MosaicRecipe {
        let grid: CellGrid = try #require(CellGrid(rows: recipe.rows, columns: recipe.columns))
        var open: [Int] = []
        for square in 0..<grid.count where !recipe.walls.contains(square) { open.append(square) }
        var walls: [Int] = []
        for wall in recipe.walls { walls.append(try #require(grid.image(of: wall, under: map.symmetry))) }
        walls.sort()
        let source: Int = try #require(grid.image(of: recipe.source, under: map.symmetry))
        var pinned: [Int] = []
        for pin in recipe.pinned { pinned.append(try #require(grid.image(of: pin, under: map.symmetry))) }
        pinned.sort()
        var targetAt: [Int: Int] = [:]
        var startAt: [Int: Int] = [:]
        for index in 0..<open.count {
            let moved: Int = try #require(grid.image(of: open[index], under: map.symmetry))
            targetAt[moved] = mappedHue(recipe.target.hues[index], map: map)
            startAt[moved] = mappedHue(recipe.start.hues[index], map: map)
        }
        var target: [Int] = []
        var start: [Int] = []
        for square in targetAt.keys.sorted() {
            target.append(targetAt[square] ?? -1)
            start.append(startAt[square] ?? -1)
        }
        let delta: Int = map.negated ? 12 - recipe.delta : recipe.delta
        return MosaicRecipe(rows: recipe.rows, columns: recipe.columns, walls: walls, delta: delta, source: source,
                            target: MosaicArrangement(hues: target), pinned: pinned,
                            start: MosaicArrangement(hues: start), slack: recipe.slack, idea: nil, note: nil)
    }

    /// A level's content without id and budget (the part the geometry key covers).
    static func content(_ level: Level) -> String {
        "\(level.rows)x\(level.columns) w\(level.walls) d\(level.delta) s\(level.source) h\(level.hues) "
            + "p\(level.pinned)"
    }

    /// Whether `twin` passes the authored check with nothing seen and is refused `duplicate` once `key` is seen.
    static func expectRefusedTwin(_ twin: MosaicRecipe, key: String, band: Int, label: String) {
        var fresh: Set<String> = []
        let accepted: MosaicCurriculumError? = refusal { () throws(MosaicCurriculumError) in
            _ = try Compiler.checkAuthored(twin, index: 0, band: band, seen: &fresh)
        }
        #expect(accepted == nil, "\(label): \(String(describing: accepted))")
        var seen: Set<String> = [key]
        let refused: MosaicCurriculumError? = refusal { () throws(MosaicCurriculumError) in
            _ = try Compiler.checkAuthored(twin, index: 0, band: band, seen: &seen)
        }
        #expect(refused == .recipe(index: 0, reason: "duplicate"), "\(label)")
        #expect(refused?.reasonCode == "r3-g12.curriculum", "\(label)")
    }

    // MARK: Standard manifest

    @Test func standardManifestShape() {
        let standard: Manifest = Manifest.standard
        #expect(standard.id == "neon-mosaic-route")
        #expect(standard.seed == Self.standardSeed)
        #expect(CurriculumText.seedHex(standard.seed) == "0000c20858c7204b")
        #expect(Curriculum.schema == 1)
        #expect(Curriculum.resourceName == "NeonMosaicRouteCurriculum")
        #expect(Manifest.perBand == 20)
        #expect(Manifest.authoredPerBand == 2)
        #expect(Manifest.bandCount == 5)
        #expect(Manifest.maxNoteLength == 80)
        #expect(Manifest.maxIDLength == 64)
        #expect(standard.shapes.count == 5)
        #expect(standard.authored.count == 10)
        // The spec's band table.
        let names: [String] = ["first-light", "walls-and-strides", "echoes", "big-boards", "mazes"]
        var sizes: [[MosaicBoardSize]] = []
        sizes.append([MosaicBoardSize(rows: 2, columns: 3), MosaicBoardSize(rows: 3, columns: 3)])
        sizes.append([MosaicBoardSize(rows: 3, columns: 3), MosaicBoardSize(rows: 3, columns: 4)])
        sizes.append([MosaicBoardSize(rows: 3, columns: 4), MosaicBoardSize(rows: 4, columns: 4)])
        sizes.append([MosaicBoardSize(rows: 4, columns: 4), MosaicBoardSize(rows: 4, columns: 5)])
        sizes.append([MosaicBoardSize(rows: 5, columns: 5), MosaicBoardSize(rows: 5, columns: 6)])
        let walls: [ClosedRange<Int>] = [0...0, 0...2, 0...2, 0...2, 3...5]
        let wide: [Int] = [1, 4, 5, 7, 8, 11]
        let deltas: [[Int]] = [[1], [1, 5], wide, wide, wide]
        let movable: [ClosedRange<Int>] = [3...4, 4...5, 5...6, 6...7, 7...8]
        let extraPins: [ClosedRange<Int>] = [1...5, 2...6, 4...9, 6...11, 9...18]
        let arrangements: [Int] = [24, 120, 720, 5_040, 40_320]
        let walk: [ClosedRange<Int>] = [1...3, 2...8, 3...10, 4...14, 5...20]
        let moves: [ClosedRange<Int>] = [1...3, 2...5, 4...6, 5...8, 7...10]
        let slack: [Int] = [4, 3, 3, 2, 2]
        for band in 0..<standard.shapes.count {
            let shape: MosaicBandShape = standard.shapes[band]
            #expect(shape.name == names[band], "band \(band)")
            #expect(shape.sizes == sizes[band], "band \(band)")
            #expect(shape.walls == walls[band], "band \(band)")
            #expect(shape.deltas == deltas[band], "band \(band)")
            #expect(shape.movable == movable[band], "band \(band)")
            #expect(shape.extraPins == extraPins[band], "band \(band)")
            #expect(shape.arrangements == arrangements[band], "band \(band)")
            #expect(shape.walk == walk[band], "band \(band)")
            #expect(shape.moves == moves[band], "band \(band)")
            #expect(shape.slack == slack[band], "band \(band)")
            #expect(shape.attempts == 2_000, "band \(band)")
            // A band's ideas are exactly those introduced in it or earlier; never `practice`.
            var expected: Set<MosaicIdea> = []
            for (idea, introduced) in Self.introductionBand where introduced <= band { expected.insert(idea) }
            #expect(shape.ideas == expected, "band \(band)")
        }
        var ideas: [MosaicIdea?] = []
        for recipe in standard.authored { ideas.append(recipe.idea) }
        let expectedIdeas: [MosaicIdea?] = Self.authoredIdeas
        #expect(ideas == expectedIdeas)
        for index in 0..<standard.authored.count {
            let recipe: MosaicRecipe = standard.authored[index]
            let note: String = recipe.note ?? ""
            #expect(!note.isEmpty && note.count <= Manifest.maxNoteLength, "\(note)")
            #expect(recipe.walls == recipe.walls.sorted(), "authored \(index) walls not sorted")
            #expect(recipe.pinned == recipe.pinned.sorted(), "authored \(index) pins not sorted")
            #expect(recipe.pinned.contains(recipe.source), "authored \(index)")
            #expect(recipe.start != recipe.target, "authored \(index)")
            #expect(recipe.start.hues.count == recipe.target.hues.count, "authored \(index)")
            #expect((0...10).contains(recipe.slack), "authored \(index)")
        }
    }

    // MARK: Authored recipes (T-R03G1203-019, 020)

    @Test(arguments: 0..<10) func authoredRecipePassesTheChecks(index: Int) throws {
        let recipe: MosaicRecipe = Manifest.standard.authored[index]
        let band: Int = index / Manifest.authoredPerBand
        let catalogIndex: Int = Self.bandStart(band) + index % Manifest.authoredPerBand
        #expect(recipe.idea == Self.authoredIdeas[index], "authored \(index)")
        let level: Level = try Compiler.level(from: recipe, id: Self.levelID(catalogIndex), budget: Self.budgetCap)
        #expect(level.startArrangement == recipe.start, "authored \(index)")
        #expect(level.arrangementCount <= Manifest.standard.shapes[Manifest.bandCount - 1].arrangements,
                "authored \(index) arrangements \(level.arrangementCount)")
        let accepted: Result<MosaicWitness, CurriculumRejection> = Compiler.accept(
            level, target: recipe.target, moves: 1...Self.budgetCap, slack: recipe.slack)
        guard case .success(let witness) = accepted else {
            Issue.record("authored \(index) refused: \(accepted)")
            return
        }
        #expect(witness.solutionCount == 1, "authored \(index)")
        #expect(witness.target == recipe.target, "authored \(index)")
        #expect(witness.swapCount + recipe.slack <= Self.budgetCap, "authored \(index)")
        #expect(witness.contrast != nil, "authored \(index)")
        let certificate: ProductRefutation = try #require(witness.certificate, "authored \(index)")
        #expect(try Replay.verifyCertificate(level, certificate) == 1, "authored \(index)")
        if level.arrangementCount <= Self.bruteForceCap {
            let found: (solutions: [MosaicArrangement], visited: Int) = Self.bruteForce(level)
            let expected: [MosaicArrangement] = [recipe.target]
            #expect(found.solutions == expected, "authored \(index)")
            #expect(found.visited == level.arrangementCount, "authored \(index)")
        }
        print("PROBE curriculum-authored \(index) swaps \(witness.swapCount) arrangements \(level.arrangementCount) "
              + "work \(witness.work) certificate \(certificate.entries.count)")

        let used: Set<MosaicIdea> = Compiler.ideas(level)
        #expect(!used.contains(.practice), "authored \(index)")
        if let idea = recipe.idea, idea != .practice {
            #expect(used.contains(idea), "authored \(index) does not use \(idea): \(used)")
        }
        for idea in used {
            let introduced: Int = Self.introductionBand[idea] ?? Int.max
            #expect(introduced <= band, "authored \(index) uses \(idea) before band \(introduced)")
        }
    }

    // MARK: Catalog (SC-001; T-R03G1203-011)

    @Test func catalogShapeAndIDs() throws {
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.freshCatalog()
        #expect(catalog.id == "neon-mosaic-route")
        #expect(catalog.seed == Manifest.standard.seed)
        #expect(catalog.entries.count == Manifest.bandCount * Manifest.perBand)
        for i in 0..<catalog.entries.count {
            let entry: Entry = catalog.entries[i]
            #expect(entry.index == i)
            #expect(entry.band == i / Manifest.perBand)
            #expect(entry.world == i / 10 + 1, "\(entry.level.id)")
            #expect(entry.tier == entry.world, "\(entry.level.id)")
            #expect(entry.authored == (i % Manifest.perBand < Manifest.authoredPerBand), "\(entry.level.id)")
            #expect(entry.level.id == Self.levelID(i))
            #expect(entry.swapCount == entry.swaps.count, "\(entry.level.id)")
            #expect(entry.swapCount >= 1, "\(entry.level.id)")
            #expect(entry.swapCount <= entry.level.budget, "\(entry.level.id)")
            #expect(entry.level.budget <= Self.budgetCap, "\(entry.level.id)")
            #expect(entry.solutionCount == 1, "\(entry.level.id)")
            #expect(!entry.level.certifiedImpossible, "\(entry.level.id)")
            #expect(entry.level.startArrangement != entry.target, "\(entry.level.id)")
        }
        #expect(Self.levelID(0) == "nm-001")
        #expect(Self.levelID(99) == "nm-100")
        var rejected: Int = 0
        for (_, count) in catalog.rejections { rejected += count }
        print("PROBE curriculum-rejections \(rejected) \(catalog.rejections)")
    }

    /// SC-R03G1203-001, 002: the solver re-finds the stored witness with one solution and a certificate re-checked to
    /// 1; the witness verifies and replays through the public play with a commit; the contrast breaks the wave.
    @Test(arguments: 0..<100) func uniqueCertifiedAnswerAndWitness(index: Int) throws {
        guard Self.compilesBands else { return }
        let entry: Entry = try Self.freshEntry(index)
        let level: Level = entry.level
        let id: String = level.id
        #expect(entry.index == index, "\(id)")

        let result: MosaicSolverResult = try NeonMosaicRouteSolver.solve(level, start: nil,
                                                                         budget: Compiler.workBudget)
        guard case .solved(let solved) = result else {
            Issue.record("\(id) does not solve: \(result)")
            return
        }
        #expect(solved.solutionCount == 1, "\(id)")
        #expect(solved.target == entry.target, "\(id)")
        #expect(solved.swaps == entry.swaps, "\(id)")
        #expect(solved.searchWork == entry.work, "\(id)")
        #expect(solved.states == entry.states, "\(id)")
        #expect(solved.contrast == entry.contrast, "\(id)")
        #expect(!solved.contradictsFlag, "\(id)")
        let certificate: ProductRefutation = try #require(solved.certificate, "\(id) has no certificate")
        #expect(try Replay.verifyCertificate(level, certificate) == 1, "\(id)")

        #expect(Replay.verify(level, witness: Self.witness(entry)), "\(id)")
        let slack: Int = Self.slack(of: entry)
        #expect(level.budget == entry.swapCount + slack, "\(id)")
        #expect(level.budget <= Self.budgetCap, "\(id)")
        if entry.authored {
            #expect((1...Self.budgetCap).contains(entry.swapCount), "\(id)")
        } else {
            #expect(Manifest.standard.shapes[entry.band].moves.contains(entry.swapCount), "\(id)")
        }

        // The witness actions (swaps, then a commit) played through the public play.
        var play: Play = Play(level: level)
        let actions: [NeonMosaicRouteAction] = Replay.actions(for: Self.witness(entry), level: level)
        #expect(actions.count == entry.swapCount + 1, "\(id)")
        for action in actions {
            if case .failure(let rejection) = play.apply(action) {
                Issue.record("\(id) refuses \(action): \(rejection)")
            }
        }
        #expect(play.outcome == .solved, "\(id)")
        #expect(play.arrangement == entry.target, "\(id)")
        #expect(play.moves == entry.swapCount, "\(id)")

        let contrast: MosaicContrast = try #require(entry.contrast, "\(id) has no contrast")
        let puzzle: Puzzle = Puzzle(level: level)
        let moved: MosaicArrangement = try #require(puzzle.apply(contrast.swap, to: entry.target), "\(id)")
        let judgement: MosaicJudgement = Wave.physicalJudge(level, moved)
        #expect(judgement != .solved, "\(id)")
        #expect(judgement == contrast.judgement, "\(id)")
    }

    // MARK: Uniqueness (SC-002, SC-003; T-R03G1203-018)

    /// The brute force over every distinct permutation of the movable hues with the public physical judgement and
    /// `PuzzleValidator.certify` agree with count 1 on every level of bands 1 … 4 (at most 5,040 arrangements).
    @Test(arguments: 0..<80) func bruteForceAndCertify(index: Int) throws {
        guard Self.compilesBands else { return }
        let entry: Entry = try Self.freshEntry(index)
        let level: Level = entry.level
        #expect(entry.band < Self.bruteForceBands, "\(level.id)")
        #expect(level.arrangementCount <= Self.bruteForceCap, "\(level.id) arrangements \(level.arrangementCount)")
        guard level.arrangementCount <= Self.bruteForceCap else { return }

        let found: (solutions: [MosaicArrangement], visited: Int) = Self.bruteForce(level)
        let expected: [MosaicArrangement] = [entry.target]
        #expect(found.solutions == expected, "\(level.id): solving arrangements \(found.solutions)")
        #expect(found.visited == level.arrangementCount, "\(level.id)")

        // The search stops at the solved state; every reachable arrangement lies within the arrangement count.
        let puzzle: Puzzle = Puzzle(level: level)
        let depth: Int = min(FairnessBudget.maxLength, max(entry.swapCount, level.arrangementCount))
        let branching: Int = max(1, level.grid.pairs.count)
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: depth, maxBranching: branching,
                                                        nodeBudget: 1_000_000)
        let puzzleLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(
            rulesID: puzzle.rulesID, start: puzzle.start, solution: entry.swaps, uniqueness: .goal, budget: budget)
        let certificate: PuzzleCertificate = PuzzleValidator.certify(puzzleLevel, rules: puzzle)
        #expect(certificate.verdict == .valid, "\(level.id)")
        #expect(certificate.shortest == entry.swapCount, "\(level.id)")
        #expect(certificate.solvedStates == 1, "\(level.id)")
    }

    @Test func noDuplicateFingerprintsOrGeometry() throws {
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.freshCatalog()
        var fingerprints: Set<String> = []
        var keys: Set<String> = []
        var largest: Int = 0
        var withWalls: Int = 0
        for entry in catalog.entries {
            fingerprints.insert(entry.level.fingerprint)
            keys.insert(Compiler.geometryKey(entry.level, target: entry.target))
            largest = max(largest, entry.level.arrangementCount)
            if !entry.level.walls.isEmpty { withWalls += 1 }
        }
        #expect(fingerprints.count == catalog.entries.count)
        #expect(keys.count == catalog.entries.count)
        print("PROBE curriculum-largest-space \(largest)")
        print("PROBE curriculum-levels-with-walls \(withWalls)")
    }

    /// SC-R03G1203-003: a quarter-turned copy of the first generated square-board level and a half-turned, reflected,
    /// hue-shifted and negated copy of the first generated level of band 2 share the level's geometry key, are among
    /// its images, solve only at their mapped target, pass the authored check on their own and are refused
    /// `duplicate` by the seen check once the key is known. Each twin is checked against the last band, where every
    /// idea is taught (negation turns δ 1 into δ 11, `backward`), so only the key decides.
    @Test func copiesShareTheKeyAndAreRefused() throws {
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.freshCatalog()
        let lastBand: Int = Manifest.bandCount - 1

        var cases: [(Entry, TwinMap)] = []
        var square: Entry? = nil
        for entry in catalog.entries where square == nil && !entry.authored
            && entry.level.rows == entry.level.columns {
            square = entry
        }
        let squareEntry: Entry = try #require(square, "no generated square-board level")
        cases.append((squareEntry, TwinMap(label: "quarter-turned", symmetry: .quarterTurn, shift: 0,
                                           negated: false)))
        let other: Entry = catalog.entries[Self.bandStart(1) + Manifest.authoredPerBand]
        cases.append((other, TwinMap(label: "half-turned", symmetry: .halfTurn, shift: 0, negated: false)))
        cases.append((other, TwinMap(label: "reflected", symmetry: .mirrorRows, shift: 0, negated: false)))
        cases.append((other, TwinMap(label: "hue-shifted", symmetry: .identity, shift: 5, negated: false)))
        cases.append((other, TwinMap(label: "negated", symmetry: .identity, shift: 0, negated: true)))

        for (entry, map) in cases {
            let level: Level = entry.level
            let label: String = "\(map.label) copy of \(level.id)"
            let key: String = Compiler.geometryKey(level, target: entry.target)
            let original: MosaicRecipe = Self.recipe(of: entry)
            let twin: MosaicRecipe = try Self.image(of: original, map: map)
            let built: Level = try Compiler.level(from: twin, id: level.id, budget: level.budget)
            if built.fingerprint == level.fingerprint { print("PROBE curriculum-twin-self-image \(label)") }
            if map.shift != 0 || map.negated { #expect(built.fingerprint != level.fingerprint, "\(label)") }
            #expect(Compiler.geometryKey(built, target: twin.target) == key, "\(label)")
            #expect(Wave.physicalJudge(built, twin.target) == .solved, "\(label)")
            // The twin's key level (its target as hues) is one of the original's images, id and budget aside.
            let twinKey: MosaicRecipe = Self.rebuilt(twin, start: twin.target)
            let keyLevel: Level = try Compiler.level(from: twinKey, id: level.id, budget: level.budget)
            var images: Set<String> = []
            for image in Compiler.images(level, target: entry.target) { images.insert(Self.content(image)) }
            #expect(images.contains(Self.content(keyLevel)), "\(label) is not among the images")
            if built.arrangementCount <= Self.bruteForceCap {
                let found: (solutions: [MosaicArrangement], visited: Int) = Self.bruteForce(built)
                let expected: [MosaicArrangement] = [twin.target]
                #expect(found.solutions == expected, "\(label)")
            }
            Self.expectRefusedTwin(twin, key: key, band: lastBand, label: label)
        }
    }

    // MARK: Variety (FR-011; T-R03G1203-011)

    @Test func varietyFromThePlanner() throws {
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.freshCatalog()
        let spec: VarietySpec = Compiler.varietySpec
        let planned: [LevelVariety] = LevelVarietyPlanner.planCurriculum(
            spec, seed: Manifest.standard.seed, bands: Manifest.bandCount, perBand: Manifest.perBand)
        #expect(planned.count == catalog.entries.count)
        let palettes: Set<String> = Set(spec.palettes)
        for index in 0..<min(planned.count, catalog.entries.count) {
            let entry: Entry = catalog.entries[index]
            #expect(palettes.contains(entry.palette), "\(entry.level.id) palette \(entry.palette)")
            #expect(entry.palette == planned[index].paletteID, "\(entry.level.id)")
            #expect(entry.variety == planned[index].values, "\(entry.level.id)")
        }
    }

    // MARK: Digest and resource (SC-004; T-R03G1203-014)

    @Test func digestIsPinned() throws {
        let catalog: Curriculum = try Self.catalog()
        let digest: String = catalog.digest
        print("PROBE curriculum-digest \(digest)")
        #expect(digest.count == 64)
        if Self.pinnedDigest == "RECORD" {
            Issue.record("pin the curriculum digest \(digest) after two agreeing host runs")
        } else {
            #expect(digest == Self.pinnedDigest)
        }
    }

    @Test func digestFollowsClarificationFive() throws {
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.freshCatalog()
        var text: String = catalog.id + "\n"
        for entry in catalog.entries {
            var hues: [String] = []
            for value in entry.target.hues { hues.append(String(value)) }
            text += "\(entry.level.fingerprint) \(entry.swapCount) " + hues.joined(separator: ",") + "\n"
        }
        #expect(catalog.digest == StableHash.sha256Hex(Array(text.utf8)))
        let entry: Entry = try #require(catalog.entries.first)
        let line: String = Curriculum.digestLine(entry)
        #expect(line == entry.level.fingerprint + " " + String(entry.swapCount) + " " + entry.target.line)
        #expect(line.split(separator: " ").count == 3)
    }

    @Test(arguments: 0..<5) func bandEqualsFreshCompile(band: Int) throws {
        guard Self.compilesBands else { return }
        let fresh: [Entry] = try Self.freshPart(band).get().entries
        let catalog: Curriculum = try Self.catalog()
        let lower: Int = Self.bandStart(band)
        try #require(catalog.entries.count >= lower + Manifest.perBand)
        var stored: [Entry] = []
        for index in lower..<(lower + Manifest.perBand) { stored.append(catalog.entries[index]) }
        #expect(fresh.count == Manifest.perBand)
        let freshPart: Curriculum = Curriculum(id: catalog.id, seed: catalog.seed, entries: fresh, rejections: [:])
        let storedPart: Curriculum = Curriculum(id: catalog.id, seed: catalog.seed, entries: stored, rejections: [:])
        let freshBytes: Data = freshPart.encoded()
        let storedBytes: Data = storedPart.encoded()
        #expect(freshBytes == storedBytes, "band \(band) differs from a fresh compile")
        if freshBytes != storedBytes {
            print("PROBE curriculum-band-mismatch \(band) \(freshPart.digest)")
        }
        // compileBand returns the same entries as the detailed compilation; checked on bands 1–4 only, so band 5 is
        // never compiled twice.
        if band < 4 {
            let plain: [Entry] = try Compiler.compileBand(Manifest.standard, band: band)
            #expect(plain == fresh, "band \(band)")
        }
    }

    /// The stored rejection totals equal the sum of the five fresh bands' counts.
    @Test func rejectionTotalsEqualFreshCompile() throws {
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.catalog()
        let fresh: Curriculum = try Self.freshCatalog()
        #expect(fresh.rejections == catalog.rejections)
    }

    @Test func writeFreshCatalogWhenAsked() throws {
        guard let path = Self.writePath else { return }
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let fresh: Curriculum = try Compiler.compile(Manifest.standard)
        print("PROBE curriculum-compile-seconds \(Self.seconds(clock.now - started))")
        let data: Data = fresh.encoded()
        try data.write(to: URL(fileURLWithPath: path))
        print("PROBE curriculum-digest \(fresh.digest)")
        print("PROBE curriculum-written \(data.count)")
        let decoded: Curriculum = try Curriculum.decode(data)
        #expect(decoded == fresh)
    }

    @Test func resourceIsCanonicalAndRoundTrips() throws {
        let catalog: Curriculum = try Self.catalog()
        let data: Data = catalog.encoded()
        #expect(data.last == 0x0A)
        let stored: Data = try Curriculum.resourceBytes()
        #expect(stored == data, "the bundled resource is not the canonical encoding of its catalog")
        // Sorted keys: the document opens with its first key in byte order and ends with one LF.
        let text: String = String(decoding: stored, as: UTF8.self)
        #expect(text.hasPrefix("{\"digest\":\""))
        #expect(text.hasSuffix("}\n"))
        #expect(!text.contains("\r"))
        print("PROBE curriculum-bytes \(stored.count)")
        #expect(stored.count < 1_000_000)
        let decoded: Curriculum = try Curriculum.decode(stored)
        #expect(decoded == catalog)
        #expect(decoded.encoded() == data)
        #expect(decoded.digest == catalog.digest)
        #expect(catalog.entries.count == Manifest.bandCount * Manifest.perBand)
    }

    /// `decode(encoded())` returns the fresh catalog (before any resource exists).
    @Test func freshCatalogRoundTrips() throws {
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.freshCatalog()
        let data: Data = catalog.encoded()
        #expect(data.last == 0x0A)
        let text: String = String(decoding: data, as: UTF8.self)
        #expect(text.hasPrefix("{\"digest\":\""))
        #expect(text.hasSuffix("}\n"))
        let decoded: Curriculum = try Curriculum.decode(data)
        #expect(decoded == catalog)
        #expect(decoded.encoded() == data)
    }

    /// US2 scenario 2 (band 1 only): another seed changes band 1's first drawn recipe and none of its authored levels.
    @Test func anotherSeedChangesOnlyGeneratedLevels() throws {
        let standard: Manifest = Manifest.standard
        let other: Manifest = try #require(Self.reseeded(standard.seed ^ 1))
        #expect(other.authored == standard.authored)
        let band: Int = 0
        // The first generated position of the band: authored recipes use no draw.
        let index: Int = Self.bandStart(band) + Manifest.authoredPerBand
        let shape: MosaicBandShape = standard.shapes[band]
        let first: MosaicRecipe? = Self.firstDrawn(shape, seed: standard.seed, index: index)
        let second: MosaicRecipe? = Self.firstDrawn(shape, seed: other.seed, index: index)
        #expect(first != nil && second != nil, "band \(band)")
        #expect(first != second, "band \(band): another seed draws the same first recipe")
        for position in 0..<Manifest.authoredPerBand {
            let catalogIndex: Int = Self.bandStart(band) + position
            let mine: MosaicRecipe = standard.authored[band * Manifest.authoredPerBand + position]
            let theirs: MosaicRecipe = other.authored[band * Manifest.authoredPerBand + position]
            let id: String = Self.levelID(catalogIndex)
            let built: Level = try Compiler.level(from: mine, id: id, budget: Self.budgetCap)
            let rebuilt: Level = try Compiler.level(from: theirs, id: id, budget: Self.budgetCap)
            #expect(rebuilt == built, "\(id)")
        }
    }

    // MARK: Teaching (SC-005, SC-006; T-R03G1203-020)

    @Test func authoredLevelsOpenEachBand() throws {
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.freshCatalog()
        let authored: [MosaicRecipe] = Manifest.standard.authored
        for band in 0..<Manifest.bandCount {
            for position in 0..<Manifest.perBand {
                let entry: Entry = catalog.entries[Self.bandStart(band) + position]
                guard position < Manifest.authoredPerBand else {
                    #expect(entry.idea == nil && entry.note == nil, "\(entry.level.id)")
                    #expect(!entry.authored, "\(entry.level.id)")
                    continue
                }
                let recipe: MosaicRecipe = authored[band * Manifest.authoredPerBand + position]
                #expect(entry.authored, "\(entry.level.id)")
                #expect(entry.idea != nil && entry.idea == recipe.idea, "\(entry.level.id)")
                #expect(entry.note != nil && entry.note == recipe.note, "\(entry.level.id)")
                let note: String = entry.note ?? ""
                #expect(!note.isEmpty && note.count <= Manifest.maxNoteLength, "\(entry.level.id)")
                let rebuilt: Level = try Compiler.level(from: recipe, id: entry.level.id, budget: entry.level.budget)
                #expect(rebuilt == entry.level, "\(entry.level.id)")
                #expect(entry.target == recipe.target, "\(entry.level.id)")
                #expect(entry.level.startArrangement == recipe.start, "\(entry.level.id)")
                #expect(entry.level.budget == entry.swapCount + recipe.slack, "\(entry.level.id)")
            }
        }
    }

    @Test func noIdeaBeforeItsIntroduction() throws {
        for idea in MosaicIdea.allCases where idea != .practice {
            #expect(Compiler.introduction(of: idea) == Self.introductionBand[idea], "\(idea)")
        }
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.freshCatalog()
        for index in 0..<Self.authoredIdeas.count {
            let catalogIndex: Int = Self.bandStart(index / Manifest.authoredPerBand) + index % Manifest.authoredPerBand
            #expect(catalog.entries[catalogIndex].idea == Self.authoredIdeas[index], "authored \(index)")
        }
        var counts: [MosaicIdea: Int] = [:]
        for entry in catalog.entries {
            let used: Set<MosaicIdea> = Compiler.ideas(entry.level)
            #expect(!used.contains(.practice), "\(entry.level.id)")
            #expect(used.contains(.swap), "\(entry.level.id)")
            for idea in used {
                counts[idea, default: 0] += 1
                let introduced: Int = Self.introductionBand[idea] ?? Int.max
                #expect(introduced <= entry.band, "\(entry.level.id) uses \(idea) before band \(introduced)")
                if !entry.authored {
                    #expect(Manifest.standard.shapes[entry.band].ideas.contains(idea), "\(entry.level.id) \(idea)")
                }
            }
            if let idea = entry.idea, idea != .practice {
                #expect(used.contains(idea), "\(entry.level.id) does not use \(idea)")
            }
        }
        print("PROBE curriculum-idea-counts \(counts)")
    }

    @Test func swapsRiseWithinAndAcrossBands() throws {
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.freshCatalog()
        var medians: [Double] = []
        for band in 0..<Manifest.bandCount {
            var swaps: [Int] = []
            for position in Manifest.authoredPerBand..<Manifest.perBand {
                swaps.append(catalog.entries[Self.bandStart(band) + position].swapCount)
            }
            #expect(swaps.count == 18, "band \(band)")
            for i in 1..<swaps.count {
                #expect(swaps[i - 1] <= swaps[i], "band \(band) swaps \(swaps)")
            }
            let shape: MosaicBandShape = Manifest.standard.shapes[band]
            for value in swaps { #expect(shape.moves.contains(value), "band \(band) swaps \(value)") }
            medians.append(Self.median(swaps))
        }
        print("PROBE curriculum-band-medians \(medians)")
        for band in 1..<medians.count {
            #expect(medians[band - 1] < medians[band], "medians \(medians)")
        }
    }

    // MARK: Refusals and exhaustion (SC-007; T-R03G1203-022)

    @Test func manifestRefusalsCarryTheReasonCode() throws {
        let standard: Manifest = Manifest.standard
        let shapes: [MosaicBandShape] = standard.shapes
        let authored: [MosaicRecipe] = standard.authored
        var shapes4: [MosaicBandShape] = shapes
        shapes4.removeLast()
        var authored9: [MosaicRecipe] = authored
        authored9.removeLast()

        // Shape refusals, one per field and bound, in the check order.
        var shapeCases: [(Int, MosaicBandShape, String)] = []
        shapeCases.append((0, Self.reshaped(shapes[0], name: ""), "name"))
        shapeCases.append((0, Self.reshaped(shapes[0], name: String(repeating: "b", count: 33)), "name"))
        shapeCases.append((0, Self.reshaped(shapes[0], sizes: []), "sizes"))
        var fiveSizes: [MosaicBoardSize] = []
        for side in 2...6 { fiveSizes.append(MosaicBoardSize(rows: side, columns: side)) }
        shapeCases.append((0, Self.reshaped(shapes[0], sizes: fiveSizes), "sizes"))
        shapeCases.append((1, Self.reshaped(shapes[1], sizes: [MosaicBoardSize(rows: 7, columns: 3)]), "sizes"))
        shapeCases.append((1, Self.reshaped(shapes[1], sizes: [MosaicBoardSize(rows: 3, columns: 1)]), "sizes"))
        shapeCases.append((1, Self.reshaped(shapes[1], walls: -1...2), "walls"))
        shapeCases.append((4, Self.reshaped(shapes[4], walls: 3...35), "walls"))
        shapeCases.append((2, Self.reshaped(shapes[2], deltas: []), "deltas"))
        shapeCases.append((2, Self.reshaped(shapes[2], deltas: [0, 1]), "deltas"))
        shapeCases.append((2, Self.reshaped(shapes[2], deltas: [11, 12]), "deltas"))
        shapeCases.append((2, Self.reshaped(shapes[2], deltas: [5, 1]), "deltas"))
        shapeCases.append((2, Self.reshaped(shapes[2], deltas: [1, 1]), "deltas"))
        shapeCases.append((3, Self.reshaped(shapes[3], movable: 1...7), "movable"))
        shapeCases.append((3, Self.reshaped(shapes[3], movable: 6...35), "movable"))
        shapeCases.append((3, Self.reshaped(shapes[3], extraPins: -1...11), "extraPins"))
        shapeCases.append((3, Self.reshaped(shapes[3], extraPins: 6...35), "extraPins"))
        shapeCases.append((3, Self.reshaped(shapes[3], arrangements: 0), "arrangements"))
        shapeCases.append((3, Self.reshaped(shapes[3], arrangements: 1_000_001), "arrangements"))
        shapeCases.append((4, Self.reshaped(shapes[4], walk: 0...20), "walk"))
        shapeCases.append((4, Self.reshaped(shapes[4], walk: 5...61), "walk"))
        shapeCases.append((3, Self.reshaped(shapes[3], moves: 0...3), "moves"))
        shapeCases.append((3, Self.reshaped(shapes[3], moves: 5...51), "moves"))
        shapeCases.append((4, Self.reshaped(shapes[4], slack: 11), "slack"))
        shapeCases.append((4, Self.reshaped(shapes[4], slack: -1), "slack"))
        var practising: Set<MosaicIdea> = shapes[1].ideas
        practising.insert(.practice)
        shapeCases.append((1, Self.reshaped(shapes[1], ideas: practising), "ideas"))
        shapeCases.append((0, Self.reshaped(shapes[0], attempts: 0), "attempts"))
        shapeCases.append((4, Self.reshaped(shapes[4], attempts: 10_001), "attempts"))

        // Recipe refusals, generic over the authored recipes (no value of agent E's recipes is assumed beyond the
        // checked rules: the source pinned, the start a non-solving board).
        var recipeCases: [(Int, MosaicRecipe, String)] = []
        recipeCases.append((0, Self.rebuilt(authored[0], rows: 7), "r3-g12.size"))
        recipeCases.append((1, Self.rebuilt(authored[1], delta: 0), "r3-g12.delta"))
        var withoutSource: [Int] = []
        for pin in authored[2].pinned where pin != authored[2].source { withoutSource.append(pin) }
        recipeCases.append((2, Self.rebuilt(authored[2], pinned: withoutSource), "r3-g12.pinned"))
        // The start never solves a catalog level (one solving arrangement, the target, which differs from it).
        recipeCases.append((3, Self.rebuilt(authored[3], target: authored[3].start), "target"))
        var longer: MosaicArrangement = authored[4].target
        longer.hues.append(longer.hues.last ?? 0)
        recipeCases.append((4, Self.rebuilt(authored[4], target: longer), "target"))
        recipeCases.append((4, Self.rebuilt(authored[4], target: MosaicArrangement(hues: [])), "target"))
        recipeCases.append((5, Self.rebuilt(authored[5], start: authored[5].target), "start"))
        recipeCases.append((6, Self.rebuilt(authored[6], slack: 11), "slack"))
        recipeCases.append((6, Self.rebuilt(authored[6], slack: -1), "slack"))
        let missingIdea: MosaicIdea? = nil
        recipeCases.append((7, Self.rebuilt(authored[7], idea: .some(missingIdea)), "idea"))
        let tooLong: String? = String(repeating: "n", count: 81)
        recipeCases.append((8, Self.rebuilt(authored[8], note: .some(tooLong)), "note"))
        let empty: String? = ""
        recipeCases.append((9, Self.rebuilt(authored[9], note: .some(empty)), "note"))
        let missingNote: String? = nil
        recipeCases.append((0, Self.rebuilt(authored[0], note: .some(missingNote)), "note"))

        var cases: [(MosaicCurriculumError?, MosaicCurriculumError)] = []
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: "Neon_Mosaic"), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: ""), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: String(repeating: "m", count: 65)),
                      .manifest("id")))
        cases.append((Self.refusal(shapes: shapes4, authored: authored), .manifest("shapes")))
        cases.append((Self.refusal(shapes: shapes, authored: authored9), .manifest("authored")))
        for (band, shape, reason) in shapeCases {
            var list: [MosaicBandShape] = shapes
            list[band] = shape
            cases.append((Self.refusal(shapes: list, authored: authored), .shape(band: band, reason: reason)))
        }
        for (index, recipe, reason) in recipeCases {
            var list: [MosaicRecipe] = authored
            list[index] = recipe
            cases.append((Self.refusal(shapes: shapes, authored: list), .recipe(index: index, reason: reason)))
        }
        // The id is checked before the shapes, the shape count before the recipe count, the shapes before the
        // recipes, an earlier band before a later one, an earlier recipe before a later one.
        var both: [MosaicBandShape] = shapes
        both[4] = Self.reshaped(shapes[4], slack: 11)
        var bothRecipes: [MosaicRecipe] = authored
        bothRecipes[0] = Self.rebuilt(authored[0], slack: 11)
        bothRecipes[9] = Self.rebuilt(authored[9], delta: 0)
        cases.append((Self.refusal(shapes: both, authored: bothRecipes, id: "Mosaic"), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes4, authored: authored9), .manifest("shapes")))
        cases.append((Self.refusal(shapes: both, authored: bothRecipes), .shape(band: 4, reason: "slack")))
        both[1] = Self.reshaped(shapes[1], attempts: 10_001)
        cases.append((Self.refusal(shapes: both, authored: bothRecipes), .shape(band: 1, reason: "attempts")))
        cases.append((Self.refusal(shapes: shapes, authored: bothRecipes), .recipe(index: 0, reason: "slack")))
        // Within one shape the earlier field is named first (moves before slack before ideas before attempts).
        var manyIdeas: Set<MosaicIdea> = shapes[2].ideas
        manyIdeas.insert(.practice)
        let many: MosaicBandShape = Self.reshaped(shapes[2], moves: 0...3, slack: 11, ideas: manyIdeas,
                                                  attempts: 10_001)
        var manyList: [MosaicBandShape] = shapes
        manyList[2] = many
        cases.append((Self.refusal(shapes: manyList, authored: authored), .shape(band: 2, reason: "moves")))
        // Within one recipe the level rules come first (a refused level before a bad slack and note).
        var worst: [MosaicRecipe] = authored
        worst[3] = Self.rebuilt(authored[3], delta: 12, slack: 11, note: .some(tooLong))
        cases.append((Self.refusal(shapes: shapes, authored: worst), .recipe(index: 3, reason: "r3-g12.delta")))

        #expect(cases.count >= 6)
        for (found, expected) in cases {
            #expect(found == expected)
            #expect(found?.reasonCode == "r3-g12.curriculum")
        }
        #expect(Self.refusal(shapes: shapes, authored: authored) == nil)
        #expect(Self.refusal(shapes: shapes, authored: authored, id: String(repeating: "m", count: 64)) == nil)
    }

    @Test func oneAttemptBandIsExhausted() throws {
        let standard: Manifest = Manifest.standard
        var shapes: [MosaicBandShape] = standard.shapes
        // At most 24 arrangements of at most 4 movable tiles: no start lies 40 … 50 swaps from its target.
        shapes[0] = Self.reshaped(shapes[0], moves: 40...50, attempts: 1)
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: shapes,
                                              authored: standard.authored)
        let found: MosaicCurriculumError? = Self.refusal { () throws(MosaicCurriculumError) in
            _ = try Compiler.compileBand(manifest, band: 0)
        }
        #expect(found?.reasonCode == "r3-g12.curriculum")
        guard case .some(.exhausted(let band, let level, let rejections)) = found else {
            Issue.record("expected exhaustion, found \(String(describing: found))")
            return
        }
        #expect(band == 0)
        #expect(level == Manifest.authoredPerBand)
        var total: Int = 0
        for (_, count) in rejections { total += count }
        #expect(total == 1, "rejections \(rejections)")
        print("PROBE curriculum-exhausted \(rejections)")
        // No partial catalog: the whole compilation refuses with the same error (band 0 is compiled first).
        let whole: MosaicCurriculumError? = Self.refusal { () throws(MosaicCurriculumError) in
            _ = try Compiler.compile(manifest)
        }
        #expect(whole == found)
    }

    @Test func storedFormRefusalsCarryTheReasonCode() {
        let empty: Curriculum = Curriculum(id: "refusal", seed: 1, entries: [], rejections: [:])
        let text: String = String(decoding: empty.encoded(), as: UTF8.self)
        let schemaTwo: Data = Data(text.replacingOccurrences(of: "\"schema\":1", with: "\"schema\":2").utf8)
        let zeros: String = String(repeating: "0", count: 64)
        let tampered: Data = Data(text.replacingOccurrences(of: empty.digest, with: zeros).utf8)
        let shortSeed: Data = Data(text.replacingOccurrences(of: "\"0000000000000001\"", with: "\"1\"").utf8)
        let upperSeed: Data = Data(text.replacingOccurrences(of: "\"0000000000000001\"",
                                                             with: "\"000000000000000A\"").utf8)
        let malformed: Data = Data("{\"schema\":1,\"entries\":[".utf8)
        let placeholder: Data = Data("{}\n".utf8)
        var inputs: [(Data, MosaicCurriculumError)] = []
        inputs.append((schemaTwo, .schema(2)))
        inputs.append((tampered, .digest))
        inputs.append((shortSeed, .resource))
        inputs.append((upperSeed, .resource))
        inputs.append((malformed, .resource))
        inputs.append((placeholder, .resource))
        for (data, expected) in inputs {
            let found: MosaicCurriculumError? = Self.refusal { () throws(MosaicCurriculumError) in
                _ = try Curriculum.decode(data)
            }
            #expect(found == expected)
            #expect(found?.reasonCode == "r3-g12.curriculum")
        }
        let accepted: MosaicCurriculumError? = Self.refusal { () throws(MosaicCurriculumError) in
            _ = try Curriculum.decode(empty.encoded())
        }
        #expect(accepted == nil)
    }

    /// The stored row text `["<first id>","<second id>"]` of `pair` on `level`.
    static func rowText(_ pair: CellPair, level: Level) throws -> String {
        let first: String = try #require(Wave.squareID(level, square: pair.first))
        let second: String = try #require(Wave.squareID(level, square: pair.second))
        return "[\"\(first)\",\"\(second)\"]"
    }

    /// A stored entry whose level is noncanonical or out of range, whose swap or contrast row names no allowed swap of
    /// the level or is malformed, whose swap count, contrast text, idea, target, world or tier is wrong, or whose
    /// witness does not verify is refused as `resource`; a tampered digest as `digest`. The entry is the first of the
    /// fresh band 0 (an authored level with idea, note and contrast).
    @Test func malformedStoredEntriesAreRefused() throws {
        guard Self.compilesBands else { return }
        let entry: Entry = try Self.freshEntry(0)
        let level: Level = entry.level
        let single: Curriculum = Curriculum(id: Manifest.standard.id, seed: Manifest.standard.seed, entries: [entry],
                                            rejections: [:])
        let text: String = String(decoding: single.encoded(), as: UTF8.self)
        var bad: [String] = []

        // Swap rows: reversed, a wall or off-board id, a noncanonical id, a pinned square, not adjacent, 1 or 3 ids.
        let swap: CellPair = try #require(entry.swaps.first)
        let row: String = "\"swaps\":[" + (try Self.rowText(swap, level: level))
        #expect(text.contains(row))
        let firstID: String = try #require(Wave.squareID(level, square: swap.first))
        let secondID: String = try #require(Wave.squareID(level, square: swap.second))
        bad.append(text.replacingOccurrences(of: row, with: "\"swaps\":[[\"\(secondID)\",\"\(firstID)\"]"))
        bad.append(text.replacingOccurrences(of: row, with: "\"swaps\":[[\"r9c9\",\"\(secondID)\"]"))
        bad.append(text.replacingOccurrences(of: row, with: "\"swaps\":[[\"r0\(firstID.dropFirst())\","
                                                + "\"\(secondID)\"]"))
        bad.append(text.replacingOccurrences(of: row, with: "\"swaps\":[[\"\(firstID)\"]"))
        bad.append(text.replacingOccurrences(of: row, with: "\"swaps\":[[\"\(firstID)\",\"\(secondID)\","
                                                + "\"\(secondID)\"]"))
        if let source = Wave.squareID(level, square: level.source) {
            bad.append(text.replacingOccurrences(of: row, with: "\"swaps\":[[\"\(source)\",\"\(secondID)\"]"))
        }
        var far: String? = nil
        for square in level.movableSquares where far == nil && square > swap.first
            && !level.grid.neighbours(of: swap.first).contains(square) {
            far = Wave.squareID(level, square: square)
        }
        if let far {
            bad.append(text.replacingOccurrences(of: row, with: "\"swaps\":[[\"\(firstID)\",\"\(far)\"]"))
        }

        let count: String = "\"swapCount\":\(entry.swapCount),"
        #expect(text.contains(count))
        bad.append(text.replacingOccurrences(of: count, with: "\"swapCount\":\(entry.swapCount + 1),"))

        let idea: String = "\"idea\":\"" + (entry.idea?.rawValue ?? "") + "\""
        #expect(text.contains(idea))
        bad.append(text.replacingOccurrences(of: idea, with: "\"idea\":\"spirals\""))

        // Contrast: a reason text other than the judgement the level gives, and a swap row it does not allow.
        let contrast: MosaicContrast = try #require(entry.contrast)
        let reason: String = "\"reason\":\"" + contrast.judgement.canonicalText + "\""
        #expect(text.contains(reason))
        bad.append(text.replacingOccurrences(of: reason, with: "\"reason\":\"solved\""))
        bad.append(text.replacingOccurrences(of: reason, with: "\"reason\":\"impossible\""))
        bad.append(text.replacingOccurrences(of: reason, with: "\"reason\":\"stalled:99,99\""))
        bad.append(text.replacingOccurrences(of: reason, with: "\"reason\":\"forked:99:0,1\""))
        bad.append(text.replacingOccurrences(of: reason, with: "\"reason\":\""
                                                + contrast.judgement.canonicalText + " \""))
        let contrastRow: String = "\"swap\":" + (try Self.rowText(contrast.swap, level: level))
        #expect(text.contains(contrastRow))
        let contrastFirst: String = try #require(Wave.squareID(level, square: contrast.swap.first))
        let contrastSecond: String = try #require(Wave.squareID(level, square: contrast.swap.second))
        bad.append(text.replacingOccurrences(of: contrastRow, with: "\"swap\":[\"\(contrastSecond)\","
                                                + "\"\(contrastFirst)\"]"))
        bad.append(text.replacingOccurrences(of: contrastRow, with: "\"swap\":[\"\(contrastFirst)\"]"))

        // Target: the start (a board that does not solve, so the witness does not verify) and a hue too many.
        let target: String = "\"target\":[" + CurriculumText.joined(entry.target.hues) + "],"
        #expect(text.contains(target))
        bad.append(text.replacingOccurrences(of: target, with: "\"target\":["
                                                + CurriculumText.joined(level.hues) + "],"))
        bad.append(text.replacingOccurrences(of: target, with: "\"target\":["
                                                + CurriculumText.joined(entry.target.hues) + ",0],"))

        // World and tier: the world is the entry's last key, the tier sits before `variety`.
        let world: String = "\"world\":\(entry.world)}"
        #expect(text.contains(world))
        bad.append(text.replacingOccurrences(of: world, with: "\"world\":\(entry.world + 1)}"))
        let tier: String = "\"tier\":\(entry.tier),"
        #expect(text.contains(tier))
        bad.append(text.replacingOccurrences(of: tier, with: "\"tier\":\(entry.tier + 1),"))

        // A level object with an unknown key re-encodes to bytes the level decoder calls noncanonical.
        let levelStart: String = "\"level\":{\"budget\":\(level.budget),"
        #expect(text.contains(levelStart))
        bad.append(text.replacingOccurrences(of: levelStart, with: "\"level\":{\"aaa\":0,\"budget\":"
                                                + "\(level.budget),"))
        // A budget of 0 is refused by the level rules.
        bad.append(text.replacingOccurrences(of: levelStart, with: "\"level\":{\"budget\":0,"))
        // A budget below the swap count: the play refuses the last swap, so the witness does not verify.
        if entry.swapCount >= 2 {
            bad.append(text.replacingOccurrences(of: levelStart, with: "\"level\":{\"budget\":"
                                                    + "\(entry.swapCount - 1),"))
        }

        for corrupted in bad {
            #expect(corrupted != text)
            // The entry checks run before the digest check, so each corruption is refused as `resource`.
            let found: MosaicCurriculumError? = Self.refusal { () throws(MosaicCurriculumError) in
                _ = try Curriculum.decode(Data(corrupted.utf8))
            }
            #expect(found == .resource, "\(String(describing: found))")
            #expect(found?.reasonCode == "r3-g12.curriculum")
        }
        let zeros: String = String(repeating: "0", count: 64)
        let tampered: String = text.replacingOccurrences(of: single.digest, with: zeros)
        let digestRefusal: MosaicCurriculumError? = Self.refusal { () throws(MosaicCurriculumError) in
            _ = try Curriculum.decode(Data(tampered.utf8))
        }
        #expect(digestRefusal == .digest)
        let intact: MosaicCurriculumError? = Self.refusal { () throws(MosaicCurriculumError) in
            _ = try Curriculum.decode(Data(text.utf8))
        }
        #expect(intact == nil)
    }

    /// The stored-text helpers on a hand-made 2 × 3 level (δ 1, source 0 pinned, the snake 0, 1, 2, 5, 4, 3 lit at its
    /// start): rows parse only as ordered, adjacent, unpinned pairs of canonical square ids; a contrast reason must be
    /// the failing judgement the level gives.
    @Test func storedTextRoundTrips() throws {
        let level: Level = try Level(id: "nm-text", rows: 2, columns: 3, delta: 1, source: 0,
                                     hues: [0, 1, 2, 5, 4, 3], pinned: [0], budget: 5)
        #expect(Wave.physicalJudge(level, level.startArrangement) == .solved)
        #expect(Curriculum.swap(first: "r0c1", second: "r0c2", level: level) == CellPair(first: 1, second: 2))
        #expect(Curriculum.swap(first: "r0c1", second: "r1c1", level: level) == CellPair(first: 1, second: 4))
        #expect(Curriculum.swap(first: "r1c1", second: "r1c2", level: level) == CellPair(first: 4, second: 5))
        var refused: [(String, String)] = []
        refused.append(("r0c2", "r0c1"))
        refused.append(("r0c0", "r0c1"))
        refused.append(("r0c1", "r1c2"))
        refused.append(("r0c1", "r0c1"))
        refused.append(("r0c1", "r2c1"))
        refused.append(("r01c1", "r0c2"))
        refused.append(("R0c1", "r0c2"))
        refused.append(("r0c", "r0c2"))
        refused.append(("r-0c1", "r0c2"))
        refused.append(("", "r0c2"))
        refused.append(("r0c1", "r0c2 "))
        for (first, second) in refused {
            #expect(Curriculum.swap(first: first, second: second, level: level) == nil, "\(first) \(second)")
        }

        let target: MosaicArrangement = level.startArrangement
        let pair: CellPair = CellPair(first: 1, second: 2)
        let moved: MosaicArrangement = try #require(Puzzle(level: level).apply(pair, to: target))
        let judgement: MosaicJudgement = Wave.physicalJudge(level, moved)
        #expect(judgement == .stalled(at: 0, covered: 1))
        #expect(judgement.canonicalText == "stalled:0,1")
        let found: MosaicContrast? = Curriculum.contrast(swap: pair, reason: "stalled:0,1", target: target,
                                                         level: level)
        #expect(found == MosaicContrast(swap: pair, judgement: judgement))
        var reasons: [String] = ["", "solved", "impossible", "stalled:0,2", "stalled:00,1", "stalled:0,1,", "forked"]
        reasons.append("Stalled:0,1")
        for reason in reasons {
            #expect(Curriculum.contrast(swap: pair, reason: reason, target: target, level: level) == nil, "\(reason)")
        }
        // A swap the puzzle refuses at the target (the pinned source, or not a neighbour pair).
        #expect(Curriculum.contrast(swap: CellPair(first: 0, second: 1), reason: "stalled:0,1", target: target,
                                    level: level) == nil)
        #expect(Curriculum.contrast(swap: CellPair(first: 1, second: 5), reason: "stalled:0,1", target: target,
                                    level: level) == nil)
    }

    @Test func extremeSeedsAreAccepted() {
        let zero: Manifest? = Self.reseeded(0)
        let largest: Manifest? = Self.reseeded(UInt64.max)
        #expect(zero?.seed == 0)
        #expect(largest?.seed == UInt64.max)
        #expect(CurriculumText.seedHex(UInt64.max) == "ffffffffffffffff")
        #expect(CurriculumText.seedHex(0) == "0000000000000000")
        var catalogs: [Curriculum] = []
        catalogs.append(Curriculum(id: "seeds", seed: 0, entries: [], rejections: [:]))
        catalogs.append(Curriculum(id: "seeds", seed: UInt64.max, entries: [], rejections: [:]))
        for catalog in catalogs {
            let decoded: Result<Curriculum, MosaicCurriculumError> = Result { () throws(MosaicCurriculumError) in
                try Curriculum.decode(catalog.encoded())
            }
            #expect((try? decoded.get()) == catalog)
        }
    }
}
