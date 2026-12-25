// InterferenceOrchardCurriculumTests — feature R03-G15-03 T-R03G1503-006, 009, 013, 015, 017 (agent D)
// (FR-R03G1503-001 … 012; SC-R03G1503-001 … 007; spec clarifications 2, 5, 6 and clarify Q2 … Q5; research D3 … D6;
// contracts/curriculum.md). The catalog under test is the bundled resource (`InterferenceOrchardCurriculum.load()`,
// decoded once per process; research D5): 100 entries, 20 per band in band order, ids io-001 … io-100, world
// index / 10 + 1 and tier = world; every witness verifies with `InterferenceOrchardReplay.verify` and its actions
// (`InterferenceOrchardReplay.actions(for:in:)`: the turns `.turn(dial:direction:tick:)`, then `.commit(tick:)`)
// played through `InterferenceOrchardPlay.apply(_:)` leave it solved at the target with moveCount = turns.count ≤
// budget = moveCount + slack ≤ 60; palettes and variety equal `LevelVarietyPlanner.planCurriculum` for the standard
// seed.
//
// Recompilation (research D5): bands 1 … 4 are compiled once per process (a shared static per band,
// `Compiler.compileBand`; `PROBE curriculum-compile-seconds <s> band <b>`, no time assertion) and each encodes byte
// for byte equal to the stored band. Band 5 is never compiled whole here (the probe test does that): one
// parameterized case per generated slot 2 … 19 runs `Compiler.compileSlot` with the seen set the filler would hold at
// that slot — the geometry keys and "io-key" fingerprints of the band's 2 authored levels and of the stored generated
// entries of earlier slots — and requires the stored entry of that slot (field by field, see `differences`).
//
// Uniqueness: bands 1 … 4 one case each, band 5 one case per level: the solver re-finds the stored witness with
// exactly one solving setting and a certificate that `InterferenceOrchardReplay.verifyCertificate` re-checks to 1, a
// contrast, moves in the band's range (authored: 1 … 27), and the exact screen finds no competitor; on bands 1 … 4 and
// the band-5 levels 82, 88, 94 and 99 a brute force over every setting of the turnable emitters (48^turnable) with
// `InterferenceOrchardField.physicalJudge` finds exactly the target and `PuzzleValidator.certify` with
// `InterferenceOrchardPuzzle` (uniqueness `.goal`) is valid with shortest == moveCount and one solved state; 0
// duplicate fingerprints and geometry keys; a mirrored copy, a copy shifted in a larger grid, an emitter-reordered copy
// and a copy with all three of a catalog level share its geometry key, solve only at their mapped target in the same
// moves, and are refused `duplicate` by the compiler's authored check right after the level itself
// (SC-R03G1503-003).
//
// Teaching: the first 2 entries of each band are the authored recipes in order with idea and note, moves 4, 3, 4, 4,
// 8, 5, 8, 7, 11, 16, slack 4, 4, 4, 4, 3, 3, 3, 3, 2, 2, 0 repairs, slot = position and attempt 0, and the contrasts
// of the spec's "Authored recipes" table (dial id, direction, judgement text; spots in row order, amendment R1); each
// authored recipe is unique as written (screen nil, solver count 1); no level uses an idea before its band; generated
// move counts never decrease within a band and the band medians of the 18 generated levels rise strictly.
//
// Resource: its digest equals a pinned constant ("RECORD" until the writing run and two host runs agree; the test
// prints `PROBE curriculum-digest <value>` and does not fail while the pin is "RECORD"); the file is the canonical
// encoding (sorted keys, final LF) of what it decodes to; the stored rejection totals equal the per-band sum of the
// stored generated entries' attempts (each slot's accepted attempt index equals its own rejection count). Compiling
// band 1 twice gives equal bytes; the seed + 1 changes a generated band-1 level and none of band 1's authored ones;
// seeds 0 and UInt64.max are accepted (band 1 only). Refusals carry "r3-g15.curriculum": manifest, shape and recipe
// refusals in the check order (`silent` first among the recipe checks), a band with 1 attempt and an unreachable move
// range fails with `.exhausted` and no partial catalog, stored-form refusals (schema 2, tampered digest, noncanonical
// or refused level, bad turn or contrast row, a pinned dial, direction 2, bad reason text, an unknown idea, a target
// that is not a setting, wrong world, tier, move count, slot, attempt or repairs). Explicit types, plain loops (no
// nested literals), typed throws through `Result`; no `catch let … as`; no wall-clock assertion.
//
// ASSUMPTIONS (agent C's compiler, beyond the contract): `Compiler.varietySpec` (internal `VarietySpec`, as Surface
// Sonata's); the seen set of `compileSlot` holds `geometryKey(recipe)` and the fingerprint of `level(from: recipe, id:
// "io-key", budget: 60)` of each earlier level; `compileSlot` returns the slot's entry with the final budget (moves +
// slack); its index, id, world, tier, palette and variety are not compared; `compileBand` checks the band's authored
// recipes first, in written order, with `recipe(index:reason:)` naming the index in `authored`.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import InterferenceOrchardCore

@Suite struct InterferenceOrchardCurriculumTests {
    typealias Curriculum = InterferenceOrchardCurriculum
    typealias Manifest = OrchardCurriculumManifest
    typealias Compiler = InterferenceOrchardCompiler
    typealias Level = InterferenceOrchardLevel
    typealias Entry = OrchardCurriculumEntry
    typealias Puzzle = InterferenceOrchardPuzzle
    typealias Replay = InterferenceOrchardReplay
    typealias Field = InterferenceOrchardField
    typealias Play = InterferenceOrchardPlay
    typealias Failure = OrchardCurriculumError

    /// The pinned catalog digest (pinned from `resource-write` and `host-core`, 2026-12-25).
    static let pinnedDigest: String = "37459da07785b0f613aa21397c75aaab27bbf0d5382737a6bb2c788fc9e6083c"
    /// The contrast judgement of each authored level in written order (spec "Authored recipes", amendment R1).
    static let authoredContrasts: [String] = [
        "unripe::0:", "unripe::0:", "unripe::0,1:", "unripe::0,1:", "unripe::1,2,3:", "unripe::1:", "unripe:1,2::",
        "unripe::0:2", "unripe::0,1:", "unripe:3,4,7::",
    ]
    /// The contrast dial of each authored level (spec "Authored recipes": every contrast turns a0).
    static let authoredContrastDials: [String] = ["a0", "a0", "a0", "a0", "a0", "a0", "a0", "a0", "a0", "a0"]
    /// The contrast direction of each authored level (spec "Authored recipes").
    static let authoredContrastDirections: [Int] = [-1, -1, -1, -1, -1, -1, 1, 1, -1, 1]
    /// The 0-based band in which each idea is introduced (spec "Ideas").
    static let introductionBand: [OrchardIdea: Int] = [
        .light: 0, .wrap: 0, .power: 1, .pinned: 1, .pair: 2, .dormant: 2, .scorch: 3, .wake: 3, .trio: 4, .crowd: 4,
    ]
    /// The authored ideas in written order (spec "Ideas").
    static let authoredIdeas: [OrchardIdea] = [
        .light, .wrap, .power, .pinned, .pair, .dormant, .scorch, .wake, .trio, .crowd,
    ]
    /// The authored levels' fewest turns (spec "Authored recipes").
    static let authoredMoves: [Int] = [4, 3, 4, 4, 8, 5, 8, 7, 11, 16]
    /// The authored levels' slack (budget − moves; spec "Authored recipes").
    static let authoredSlack: [Int] = [4, 4, 4, 4, 3, 3, 3, 3, 2, 2]
    /// The standard seed: the archive's first-row seed `3e65615476de` (clarification 6).
    static let standardSeed: UInt64 = 0x0000_3e65_6154_76de
    /// The catalog indices checked by the brute force and `certify`: bands 1 … 4 whole and band-5 levels 82, 88, 94
    /// and 99 (T-R03G1503-013).
    static let bruteForceIndices: [Int] = {
        var indices: [Int] = Array(0..<80)
        indices.append(82)
        indices.append(88)
        indices.append(94)
        indices.append(99)
        return indices
    }()
    /// The last band, 4 (every idea is taught there).
    static let lastBand: Int = 4
    /// The largest level budget: 60.
    static let budgetCap: Int = 60
    /// The authored move range: 1 … 27.
    static let authoredMoveRange: ClosedRange<Int> = 1...27
    /// The values of one turnable emitter: 48 (4 powers × 12 phases).
    static let emitterValues: Int = InterferenceOrchardField.domainSize
    /// The phase ring: 12.
    static let phases: Int = InterferenceOrchardLevel.phaseSteps

    // MARK: Shared work

    /// The stored catalog, decoded once per process.
    static let loaded: Result<Curriculum, Failure> = Result { () throws(Failure) in
        try Curriculum.load()
    }

    /// Band 0 of the standard manifest, compiled once per process.
    static let band0: Result<[Entry], Failure> = timedBand(0)
    /// Band 1 of the standard manifest, compiled once per process.
    static let band1: Result<[Entry], Failure> = timedBand(1)
    /// Band 2 of the standard manifest, compiled once per process.
    static let band2: Result<[Entry], Failure> = timedBand(2)
    /// Band 3 of the standard manifest, compiled once per process.
    static let band3: Result<[Entry], Failure> = timedBand(3)

    /// The shared compilation of `band` 0 … 3 (band 4 is recompiled per slot, never here).
    static func freshBand(_ band: Int) -> Result<[Entry], Failure> {
        switch band {
        case 0: band0
        case 1: band1
        case 2: band2
        default: band3
        }
    }

    /// Compiles `band` of the standard manifest (`compileBand`), printing
    /// `PROBE curriculum-compile-seconds <s> band <band>`.
    static func timedBand(_ band: Int) -> Result<[Entry], Failure> {
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let result: Result<[Entry], Failure> = Result { () throws(Failure) in
            try Compiler.compileBand(Manifest.standard, band: band)
        }
        print("PROBE curriculum-compile-seconds \(seconds(clock.now - started)) band \(band)")
        return result
    }

    /// A duration in seconds with three decimals.
    static func seconds(_ duration: Duration) -> String {
        let value: Double = Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
        return String(format: "%.3f", value)
    }

    /// The stored catalog, or its load error.
    static func catalog() throws -> Curriculum {
        try loaded.get()
    }

    /// Entry `index` of the stored catalog.
    static func storedEntry(_ index: Int) throws -> Entry {
        let entries: [Entry] = try catalog().entries
        try #require(index >= 0 && index < entries.count, "the catalog has \(entries.count) entries")
        return entries[index]
    }

    /// The stored entries of `band` in catalog order.
    static func storedBand(_ band: Int) throws -> [Entry] {
        let entries: [Entry] = try catalog().entries
        let lower: Int = bandStart(band)
        try #require(entries.count >= lower + Manifest.perBand, "the catalog has \(entries.count) entries")
        var result: [Entry] = []
        for index in lower..<(lower + Manifest.perBand) { result.append(entries[index]) }
        return result
    }

    /// The standard manifest with another seed (same shapes and authored recipes), or nil when refused.
    static func reseeded(_ seed: UInt64) -> Manifest? {
        let standard: Manifest = Manifest.standard
        let result: Result<Manifest, Failure> = Result { () throws(Failure) in
            try Manifest(id: standard.id, seed: seed, shapes: standard.shapes, authored: standard.authored)
        }
        switch result {
        case .success(let manifest): return manifest
        case .failure: return nil
        }
    }

    // MARK: Helpers

    /// The id of catalog index `index`: "io-" and index + 1 in three digits.
    static func levelID(_ index: Int) -> String {
        CurriculumText.levelID(prefix: "io", index: index)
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

    /// The witness stored in `entry`, as `InterferenceOrchardReplay.verify` takes it (no certificate).
    static func witness(_ entry: Entry) -> OrchardWitness {
        Curriculum.witness(entry)
    }

    /// The recipe of `entry`'s level and target: its grid, wave number, thresholds, emitter cells, pins, spots and
    /// growth flags, its start, slack = budget − moves; no idea and no note.
    static func recipe(of entry: Entry) -> OrchardRecipe {
        let level: Level = entry.level
        return OrchardRecipe(width: level.width, height: level.height, waveNumber: level.waveNumber,
                             lightThreshold: level.lightThreshold, scorchCap: level.scorchCap,
                             emitterCells: level.emitterCells, pinned: level.pinned, target: entry.target,
                             spotCells: level.spotCells, growth: level.growth, start: level.startSetting,
                             slack: level.budget - entry.moveCount)
    }

    /// The fingerprint of the "io-key" level of `recipe` at budget 60 (the compiler's duplicate fingerprint).
    static func keyFingerprint(_ recipe: OrchardRecipe) throws -> String {
        try Compiler.level(from: recipe, id: Manifest.keyID, budget: budgetCap).fingerprint
    }

    /// The seen-set members of `entries`: each one's geometry key and "io-key" fingerprint.
    static func seenKeys(_ entries: [Entry]) throws -> Set<String> {
        var seen: Set<String> = []
        for entry in entries {
            let made: OrchardRecipe = recipe(of: entry)
            seen.insert(Compiler.geometryKey(made))
            seen.insert(try keyFingerprint(made))
        }
        return seen
    }

    /// The names of the fields in which a freshly compiled slot entry differs from the stored one: the recipe (level
    /// geometry, start, target and slack), its "io-key" fingerprint, the witness fields, repairs, slot, attempt and
    /// the authored fields. Index-dependent fields (index, id, world, tier, palette, variety) are not compared.
    static func differences(_ fresh: Entry, _ stored: Entry) throws -> [String] {
        var names: [String] = []
        let freshRecipe: OrchardRecipe = recipe(of: fresh)
        let storedRecipe: OrchardRecipe = recipe(of: stored)
        if freshRecipe != storedRecipe { names.append("recipe") }
        if try keyFingerprint(freshRecipe) != keyFingerprint(storedRecipe) { names.append("fingerprint") }
        if fresh.level.budget != stored.level.budget { names.append("budget") }
        if fresh.target != stored.target { names.append("target") }
        if fresh.turns != stored.turns { names.append("turns") }
        if fresh.moveCount != stored.moveCount { names.append("moveCount") }
        if fresh.solutionCount != stored.solutionCount { names.append("solutionCount") }
        if fresh.work != stored.work { names.append("work") }
        if fresh.repairs != stored.repairs { names.append("repairs") }
        if fresh.contrast != stored.contrast { names.append("contrast") }
        if fresh.slot != stored.slot { names.append("slot") }
        if fresh.attempt != stored.attempt { names.append("attempt") }
        if fresh.authored != stored.authored { names.append("authored") }
        if fresh.idea != stored.idea { names.append("idea") }
        if fresh.note != stored.note { names.append("note") }
        return names
    }

    /// The solved witness of `level` from its start (nil unless `solved`; any other result is recorded as an issue).
    static func solved(_ level: Level) throws -> OrchardWitness? {
        let result: OrchardSolverResult = try InterferenceOrchardSolver.solve(level, start: nil,
                                                                             budget: Compiler.workBudget)
        switch result {
        case .solved(let found):
            return found
        case .trivial, .unsolvable:
            Issue.record("\(level.id) does not solve from its start: \(result)")
            return nil
        case .undecided(let work):
            Issue.record("\(level.id) undecided after \(work) nodes")
            return nil
        }
    }

    /// Every setting of the turnable emitters (odometer order over the 48 values of each, pinned emitters at their
    /// level values) that the public physical judgement solves, and the number of settings visited. Cost: one
    /// judgement per setting, 48^turnable.
    static func bruteForce(_ level: Level) -> (solutions: [OrchardSetting], visited: Int) {
        let count: Int = level.turnableEmitters.count
        var values: [Int] = Array(repeating: 0, count: count)
        var found: [OrchardSetting] = []
        var visited: Int = 0
        var more: Bool = true
        while more {
            if let setting = Field.setting(level, values: values) {
                visited += 1
                if Field.physicalJudge(level, setting) == .solved { found.append(setting) }
            }
            more = false
            var digit: Int = count - 1
            while digit >= 0 {
                values[digit] += 1
                if values[digit] < emitterValues {
                    more = true
                    break
                }
                values[digit] = 0
                digit -= 1
            }
        }
        return (solutions: found, visited: visited)
    }

    /// The refusal `body` throws, or nil when it succeeds.
    static func refusal(_ body: () throws(Failure) -> Void) -> Failure? {
        let result: Result<Void, Failure> = Result { () throws(Failure) in
            try body()
        }
        switch result {
        case .success: return nil
        case .failure(let error): return error
        }
    }

    /// The manifest of seed 1 with `shapes`, `authored` and `id`, or its refusal.
    static func refusal(shapes: [OrchardBandShape], authored: [OrchardRecipe],
                        id: String = "interference-orchard") -> Failure? {
        refusal { () throws(Failure) in
            _ = try Manifest(id: id, seed: 1, shapes: shapes, authored: authored)
        }
    }

    /// `shape` with other values (nil keeps the shape's own).
    static func reshaped(_ shape: OrchardBandShape, name: String? = nil, sides: ClosedRange<Int>? = nil,
                         emitters: ClosedRange<Int>? = nil, turnable: Int? = nil,
                         waveNumbers: ClosedRange<Int>? = nil, spots: Int? = nil, mostSpots: Int? = nil,
                         powerShift: Int? = nil, moves: ClosedRange<Int>? = nil, slack: Int? = nil,
                         attempts: Int? = nil) -> OrchardBandShape {
        OrchardBandShape(name: name ?? shape.name, sides: sides ?? shape.sides, emitters: emitters ?? shape.emitters,
                         turnable: turnable ?? shape.turnable, waveNumbers: waveNumbers ?? shape.waveNumbers,
                         spots: spots ?? shape.spots, mostSpots: mostSpots ?? shape.mostSpots,
                         dormant: shape.dormant, powerShift: powerShift ?? shape.powerShift,
                         moves: moves ?? shape.moves, slack: slack ?? shape.slack, ideas: shape.ideas,
                         attempts: attempts ?? shape.attempts)
    }

    /// `recipe` with other parts (nil keeps the recipe's own).
    static func rebuilt(_ recipe: OrchardRecipe, width: Int? = nil, emitterCells: [[Int]]? = nil,
                        pinned: [Int]? = nil, target: OrchardSetting? = nil, spotCells: [[Int]]? = nil,
                        growth: [Bool]? = nil, start: OrchardSetting? = nil, slack: Int? = nil,
                        idea: OrchardIdea?? = nil, note: String?? = nil) -> OrchardRecipe {
        OrchardRecipe(width: width ?? recipe.width, height: recipe.height, waveNumber: recipe.waveNumber,
                      lightThreshold: recipe.lightThreshold, scorchCap: recipe.scorchCap,
                      emitterCells: emitterCells ?? recipe.emitterCells, pinned: pinned ?? recipe.pinned,
                      target: target ?? recipe.target, spotCells: spotCells ?? recipe.spotCells,
                      growth: growth ?? recipe.growth, start: start ?? recipe.start, slack: slack ?? recipe.slack,
                      idea: idea ?? recipe.idea, note: note ?? recipe.note)
    }

    /// The median of `values` (non-empty).
    static func median(_ values: [Int]) -> Double {
        let sorted: [Int] = values.sorted()
        let middle: Int = sorted.count / 2
        if sorted.count % 2 == 1 { return Double(sorted[middle]) }
        return Double(sorted[middle - 1] + sorted[middle]) / 2
    }

    // MARK: Exact images (spec clarification "Exact symmetries", clarify Q3)

    /// The spots of `cells` and `growth` re-sorted into row order (y, then x), each keeping its growth flag.
    static func rowOrdered(_ cells: [[Int]], _ growth: [Bool]) -> (cells: [[Int]], growth: [Bool]) {
        var pairs: [(cell: [Int], growth: Bool)] = []
        for index in 0..<cells.count { pairs.append((cell: cells[index], growth: growth[index])) }
        pairs.sort { (a: (cell: [Int], growth: Bool), b: (cell: [Int], growth: Bool)) -> Bool in
            if a.cell[1] != b.cell[1] { return a.cell[1] < b.cell[1] }
            return a.cell[0] < b.cell[0]
        }
        var sortedCells: [[Int]] = []
        var sortedGrowth: [Bool] = []
        for pair in pairs {
            sortedCells.append(pair.cell)
            sortedGrowth.append(pair.growth)
        }
        return (cells: sortedCells, growth: sortedGrowth)
    }

    /// The mirror x → width − 1 − x of every emitter and spot cell (spots back in row order); the target, start,
    /// pins, thresholds and wave number kept (the intensity reads only Manhattan distances).
    static func mirrored(_ recipe: OrchardRecipe) -> OrchardRecipe {
        var emitters: [[Int]] = []
        for cell in recipe.emitterCells { emitters.append([recipe.width - 1 - cell[0], cell[1]]) }
        var spots: [[Int]] = []
        for cell in recipe.spotCells { spots.append([recipe.width - 1 - cell[0], cell[1]]) }
        let ordered: (cells: [[Int]], growth: [Bool]) = rowOrdered(spots, recipe.growth)
        return rebuilt(recipe, emitterCells: emitters, spotCells: ordered.cells, growth: ordered.growth,
                       idea: .some(nil), note: .some(nil))
    }

    /// Every emitter and spot shifted one column right in a grid one column wider (nil when the grid is already 8
    /// wide); spot order kept (a shift keeps row order).
    static func shifted(_ recipe: OrchardRecipe) -> OrchardRecipe? {
        guard recipe.width < InterferenceOrchardLevel.maxSide else { return nil }
        var emitters: [[Int]] = []
        for cell in recipe.emitterCells { emitters.append([cell[0] + 1, cell[1]]) }
        var spots: [[Int]] = []
        for cell in recipe.spotCells { spots.append([cell[0] + 1, cell[1]]) }
        return rebuilt(recipe, width: recipe.width + 1, emitterCells: emitters, spotCells: spots, idea: .some(nil),
                       note: .some(nil))
    }

    /// The emitters in reverse order (cells, target, start; pin k → count − 1 − k, sorted); spots kept.
    static func reordered(_ recipe: OrchardRecipe) -> OrchardRecipe {
        let count: Int = recipe.emitterCells.count
        var pinned: [Int] = []
        for pin in recipe.pinned { pinned.append(count - 1 - pin) }
        pinned.sort()
        let target: OrchardSetting = OrchardSetting(powers: Array(recipe.target.powers.reversed()),
                                                    phases: Array(recipe.target.phases.reversed()))
        let start: OrchardSetting = OrchardSetting(powers: Array(recipe.start.powers.reversed()),
                                                   phases: Array(recipe.start.phases.reversed()))
        return rebuilt(recipe, emitterCells: Array(recipe.emitterCells.reversed()), pinned: pinned, target: target,
                       start: start, idea: .some(nil), note: .some(nil))
    }

    /// `recipe` as an authored recipe: idea `light` (which every level uses) and a short note.
    static func tagged(_ recipe: OrchardRecipe, note: String) -> OrchardRecipe {
        rebuilt(recipe, idea: .some(.light), note: .some(note))
    }

    // MARK: Standard manifest

    @Test func standardManifestShape() {
        let standard: Manifest = Manifest.standard
        #expect(standard.id == "interference-orchard")
        #expect(standard.seed == Self.standardSeed)
        #expect(CurriculumText.seedHex(standard.seed) == "00003e65615476de")
        #expect(Curriculum.schema == 1)
        #expect(Curriculum.resourceName == "InterferenceOrchardCurriculum")
        #expect(Manifest.perBand == 20)
        #expect(Manifest.authoredPerBand == 2)
        #expect(Manifest.bandCount == 5)
        #expect(Manifest.maxNoteLength == 80)
        #expect(Manifest.maxIDLength == 64)
        #expect(standard.shapes.count == 5)
        #expect(standard.authored.count == 10)
        // The spec's band table.
        let names: [String] = ["first-light", "pinned-grove", "duet-grove", "scorch-grove", "full-orchard"]
        let sides: [ClosedRange<Int>] = [2...4, 3...5, 4...6, 5...7, 6...8]
        let emitters: [ClosedRange<Int>] = [1...1, 2...2, 2...3, 3...3, 3...4]
        let turnable: [Int] = [1, 1, 2, 2, 3]
        let waves: [ClosedRange<Int>] = [1...3, 1...4, 1...5, 1...6, 1...6]
        let spots: [Int] = [1, 2, 2, 3, 4]
        let mostSpots: [Int] = [3, 4, 5, 5, 10]
        let dormant: [Bool] = [false, false, true, true, true]
        let shifts: [Int] = [0, 3, 3, 3, 3]
        let moves: [ClosedRange<Int>] = [2...4, 3...6, 5...9, 7...12, 10...16]
        let slack: [Int] = [4, 4, 3, 3, 2]
        for band in 0..<standard.shapes.count {
            let shape: OrchardBandShape = standard.shapes[band]
            #expect(shape.name == names[band], "band \(band)")
            #expect(shape.sides == sides[band], "band \(band)")
            #expect(shape.emitters == emitters[band], "band \(band)")
            #expect(shape.turnable == turnable[band], "band \(band)")
            #expect(shape.waveNumbers == waves[band], "band \(band)")
            #expect(shape.spots == spots[band], "band \(band)")
            #expect(shape.mostSpots == mostSpots[band], "band \(band)")
            #expect(shape.dormant == dormant[band], "band \(band)")
            #expect(shape.powerShift == shifts[band], "band \(band)")
            #expect(shape.moves == moves[band], "band \(band)")
            #expect(shape.slack == slack[band], "band \(band)")
            #expect(shape.attempts == 2_000, "band \(band)")
            #expect(shape.moves.upperBound + shape.slack <= Self.budgetCap, "band \(band)")
            // A band's generated ideas are those introduced in it or earlier (spec table "Allowed").
            var expected: Set<OrchardIdea> = []
            for (idea, introduced) in Self.introductionBand where introduced <= band { expected.insert(idea) }
            #expect(shape.ideas == expected, "band \(band)")
        }
        var ideas: [OrchardIdea?] = []
        for recipe in standard.authored { ideas.append(recipe.idea) }
        let expectedIdeas: [OrchardIdea?] = Self.authoredIdeas
        #expect(ideas == expectedIdeas)
        for index in 0..<standard.authored.count {
            let recipe: OrchardRecipe = standard.authored[index]
            let note: String = recipe.note ?? ""
            #expect(!note.isEmpty && note.count <= Manifest.maxNoteLength, "\(note)")
            #expect(recipe.pinned == recipe.pinned.sorted(), "authored \(index) pins not sorted")
            let ordered: (cells: [[Int]], growth: [Bool]) = Self.rowOrdered(recipe.spotCells, recipe.growth)
            #expect(ordered.cells == recipe.spotCells, "authored \(index) spots not in row order")
            #expect(recipe.start != recipe.target, "authored \(index)")
            #expect(recipe.start.powers.count == recipe.emitterCells.count, "authored \(index)")
            #expect(recipe.target.phases.count == recipe.emitterCells.count, "authored \(index)")
            #expect(recipe.slack == Self.authoredSlack[index], "authored \(index)")
            #expect(!Manifest.isSilent(recipe), "authored \(index)")
        }
    }

    // MARK: Authored recipes (clarify Q5; T-R03G1503-015)

    /// Each authored recipe is unique as written: the exact screen finds no competitor, the solver counts 1 solution
    /// at the target in the stated moves with a certificate re-checked to 1 and the stated contrast; the ideas it
    /// uses are its band's or earlier and include its own; authored 7's and 10's contrasts scorch, authored 8's wakes.
    @Test(arguments: 0..<10) func authoredRecipeIsUniqueAsWritten(index: Int) throws {
        let recipe: OrchardRecipe = Manifest.standard.authored[index]
        let band: Int = index / Manifest.authoredPerBand
        #expect(recipe.idea == Self.authoredIdeas[index], "authored \(index)")
        let level: Level = try Compiler.level(from: recipe, id: Manifest.keyID, budget: Self.budgetCap)
        #expect(level.startSetting == recipe.start, "authored \(index)")
        #expect(Field.physicalJudge(level, recipe.target) == .solved, "authored \(index)")
        #expect(Compiler.screen(recipe) == nil, "authored \(index) has a competitor")
        let witness: OrchardWitness = try #require(try Self.solved(level), "authored \(index)")
        #expect(witness.solutionCount == 1, "authored \(index) solutions \(witness.solutionCount)")
        #expect(witness.target == recipe.target, "authored \(index)")
        #expect(witness.moveCount == Self.authoredMoves[index], "authored \(index) moves \(witness.moveCount)")
        let certificate: ProductRefutation = try #require(witness.certificate, "authored \(index) no certificate")
        #expect(try Replay.verifyCertificate(level, certificate) == 1, "authored \(index)")
        let contrast: OrchardContrast = try #require(witness.contrast, "authored \(index) has no contrast")
        print("PROBE curriculum-authored-contrast \(index) \(contrast.reason.canonicalText)")
        #expect(contrast.reason.canonicalText == Self.authoredContrasts[index], "authored \(index) contrast")
        #expect(Field.dialID(level, control: contrast.move.control) == Self.authoredContrastDials[index],
                "authored \(index) contrast dial")
        #expect(contrast.move.direction == Self.authoredContrastDirections[index], "authored \(index)")
        if case .unripe(let scorched, _, let woken) = contrast.reason {
            if recipe.idea == .scorch || recipe.idea == .crowd { #expect(!scorched.isEmpty, "authored \(index)") }
            if recipe.idea == .wake { #expect(!woken.isEmpty, "authored \(index)") }
        } else {
            Issue.record("authored \(index) contrast \(contrast.reason.canonicalText)")
        }
        let used: Set<OrchardIdea> = Compiler.ideas(level, witness: witness)
        #expect(used.contains(.light), "authored \(index)")
        if let idea = recipe.idea { #expect(used.contains(idea), "authored \(index) does not use \(idea)") }
        for idea in used {
            let introduced: Int = Self.introductionBand[idea] ?? Int.max
            #expect(introduced <= band, "authored \(index) uses \(idea) before band \(introduced)")
        }
    }

    // MARK: Catalog (SC-001; T-R03G1503-006)

    @Test func catalogShapeAndIDs() throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.id == "interference-orchard")
        #expect(catalog.seed == Manifest.standard.seed)
        #expect(catalog.entries.count == Manifest.bandCount * Manifest.perBand)
        for i in 0..<catalog.entries.count {
            let entry: Entry = catalog.entries[i]
            let position: Int = i % Manifest.perBand
            #expect(entry.index == i)
            #expect(entry.band == i / Manifest.perBand)
            #expect(entry.world == i / 10 + 1, "\(entry.level.id)")
            #expect(entry.tier == entry.world, "\(entry.level.id)")
            #expect(entry.authored == (position < Manifest.authoredPerBand), "\(entry.level.id)")
            #expect(entry.level.id == Self.levelID(i))
            #expect(entry.moveCount == entry.turns.count, "\(entry.level.id)")
            #expect(entry.moveCount >= 1, "\(entry.level.id)")
            #expect(entry.moveCount <= entry.level.budget, "\(entry.level.id)")
            #expect(entry.level.budget == entry.moveCount + Self.slack(of: entry), "\(entry.level.id)")
            #expect(entry.level.budget <= Self.budgetCap, "\(entry.level.id)")
            #expect(entry.solutionCount == 1, "\(entry.level.id)")
            #expect(!entry.level.certifiedImpossible, "\(entry.level.id)")
            #expect(entry.level.startSetting != entry.target, "\(entry.level.id)")
            #expect(entry.contrast != nil, "\(entry.level.id)")
            #expect((0...Compiler.maxRepairs).contains(entry.repairs), "\(entry.level.id)")
            // Every turnable target power is 1 … 3 (no silent emitter, counterexample 1).
            for emitter in entry.level.turnableEmitters {
                #expect((1...3).contains(entry.target.powers[emitter]), "\(entry.level.id) emitter \(emitter)")
            }
            // Spots in row order.
            let ordered: (cells: [[Int]], growth: [Bool]) = Self.rowOrdered(entry.level.spotCells, entry.level.growth)
            #expect(ordered.cells == entry.level.spotCells, "\(entry.level.id) spots not in row order")
            if entry.authored {
                #expect(entry.slot == position, "\(entry.level.id) slot \(entry.slot)")
                #expect(entry.attempt == 0, "\(entry.level.id)")
            } else {
                let attempts: Int = Manifest.standard.shapes[entry.band].attempts
                #expect((0..<attempts).contains(entry.attempt), "\(entry.level.id) attempt \(entry.attempt)")
                let shape: OrchardBandShape = Manifest.standard.shapes[entry.band]
                #expect(shape.sides.contains(entry.level.width), "\(entry.level.id)")
                #expect(shape.sides.contains(entry.level.height), "\(entry.level.id)")
                #expect(shape.emitters.contains(entry.level.emitterCells.count), "\(entry.level.id)")
                #expect(entry.level.turnableEmitters.count == shape.turnable, "\(entry.level.id)")
                #expect(shape.waveNumbers.contains(entry.level.waveNumber), "\(entry.level.id)")
                #expect(entry.level.spotCells.count >= shape.spots, "\(entry.level.id)")
                #expect(entry.level.spotCells.count <= shape.mostSpots, "\(entry.level.id)")
                if !shape.dormant { #expect(!entry.level.growth.contains(false), "\(entry.level.id)") }
            }
        }
        // Every generated slot 2 … 19 of a band appears exactly once.
        for band in 0..<Manifest.bandCount {
            var slots: [Int] = []
            for entry in try Self.storedBand(band) where !entry.authored { slots.append(entry.slot) }
            let expected: [Int] = Array(Manifest.authoredPerBand..<Manifest.perBand)
            #expect(slots.sorted() == expected, "band \(band) slots \(slots)")
        }
        #expect(Self.levelID(0) == "io-001")
        #expect(Self.levelID(99) == "io-100")
        var rejected: Int = 0
        for (_, count) in catalog.rejections { rejected += count }
        print("PROBE curriculum-rejections \(rejected) \(catalog.rejections)")
    }

    /// SC-R03G1503-001: every witness verifies; its actions (turns, then a commit) replay through the public play to
    /// `solved` at the target with moveCount = turns.count ≤ budget ≤ 60; the contrast unsolves the orchard with the
    /// stored judgement; moves lie in the band's range (authored: 1 … 27).
    @Test func witnessesVerifyAndReplay() throws {
        let catalog: Curriculum = try Self.catalog()
        for entry in catalog.entries {
            let level: Level = entry.level
            let id: String = level.id
            #expect(Replay.verify(level, witness: Self.witness(entry)), "\(id)")
            if entry.authored {
                #expect(Self.authoredMoveRange.contains(entry.moveCount), "\(id)")
            } else {
                #expect(Manifest.standard.shapes[entry.band].moves.contains(entry.moveCount), "\(id)")
            }
            var play: Play = Play(level: level)
            let actions: [InterferenceOrchardAction] = Replay.actions(for: Self.witness(entry), in: level)
            #expect(actions.count == entry.moveCount + 1, "\(id)")
            if let last = actions.last {
                #expect(last == .commit(tick: entry.moveCount + 1), "\(id)")
            }
            for action in actions {
                if case .failure(let rejection) = play.apply(action) {
                    Issue.record("\(id) refuses \(action): \(rejection)")
                }
            }
            #expect(play.outcome == .solved, "\(id)")
            #expect(play.setting == entry.target, "\(id)")
            #expect(play.moves == entry.moveCount, "\(id)")
            #expect(play.moves <= level.budget && level.budget <= Self.budgetCap, "\(id)")

            let contrast: OrchardContrast = try #require(entry.contrast, "\(id) has no contrast")
            let moved: OrchardSetting = try #require(Puzzle(level: level).apply(contrast.move, to: entry.target),
                                                     "\(id)")
            let judgement: OrchardJudgement = Field.physicalJudge(level, moved)
            #expect(judgement != .solved, "\(id)")
            #expect(judgement == contrast.reason, "\(id)")
        }
    }

    // MARK: Variety (FR-011; T-R03G1503-006)

    @Test func varietyFromThePlanner() throws {
        let catalog: Curriculum = try Self.catalog()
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

    // MARK: Uniqueness (SC-002; T-R03G1503-013)

    /// One stored level against the solver: solved with exactly one solution, the stored target, turns, work and
    /// contrast; the certificate re-checks to 1; the exact screen finds no competitor.
    static func checkUnique(_ entry: Entry) throws {
        let level: Level = entry.level
        let id: String = level.id
        let found: OrchardWitness = try #require(try solved(level), "\(id)")
        #expect(found.solutionCount == 1, "\(id) solutions \(found.solutionCount)")
        #expect(found.target == entry.target, "\(id)")
        #expect(found.moves == entry.turns, "\(id)")
        #expect(found.work == entry.work, "\(id)")
        #expect(found.contrast == entry.contrast, "\(id)")
        #expect(found.contrast != nil, "\(id) has no contrast")
        #expect(!found.contradictsFlag, "\(id)")
        #expect(found.changedEntries == Curriculum.changedEntries(level, target: entry.target), "\(id)")
        let certificate: ProductRefutation = try #require(found.certificate, "\(id) has no certificate")
        #expect(try Replay.verifyCertificate(level, certificate) == 1, "\(id)")
        #expect(Compiler.screen(recipe(of: entry)) == nil, "\(id): the screen finds a competitor")
    }

    /// Bands 1 … 4, one case each (at most 2,304 settings per level).
    @Test(arguments: 0..<4) func bandCertificatesRecheck(band: Int) throws {
        for entry in try Self.storedBand(band) { try Self.checkUnique(entry) }
    }

    /// Band 5, one case per level (110,592 settings each).
    @Test(arguments: 0..<20) func bandFiveCertificateRechecks(position: Int) throws {
        try Self.checkUnique(try Self.storedEntry(Self.bandStart(Self.lastBand) + position))
    }

    /// The brute force over every setting of the turnable emitters with the public physical judgement and
    /// `PuzzleValidator.certify` agree with count 1 on every level of bands 1 … 4 and on the band-5 levels 82, 88, 94
    /// and 99.
    @Test(arguments: InterferenceOrchardCurriculumTests.bruteForceIndices)
    func bruteForceAndCertify(index: Int) throws {
        let entry: Entry = try Self.storedEntry(index)
        let level: Level = entry.level

        let found: (solutions: [OrchardSetting], visited: Int) = Self.bruteForce(level)
        let expected: [OrchardSetting] = [entry.target]
        #expect(found.solutions == expected, "\(level.id): solving settings \(found.solutions)")
        #expect(found.visited == level.settingCount, "\(level.id)")

        // Every setting lies within 9 turns per turnable emitter (3 power steps, 6 phase steps) of the start; the
        // validator never moves on from the solving setting, so a setting beyond it may need a detour of 2 turns.
        // A depth of 9 per emitter plus 4 reaches the whole space.
        let puzzle: Puzzle = Puzzle(level: level)
        let turnable: Int = level.turnableEmitters.count
        let depth: Int = max(entry.moveCount, 9 * turnable + 4)
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: depth, maxBranching: 4 * turnable,
                                                        nodeBudget: FairnessBudget.maxNodes)
        let puzzleLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(
            rulesID: puzzle.rulesID, start: puzzle.start, solution: entry.turns, uniqueness: .goal, budget: budget)
        let certificate: PuzzleCertificate = PuzzleValidator.certify(puzzleLevel, rules: puzzle)
        #expect(certificate.verdict == .valid, "\(level.id)")
        #expect(certificate.shortest == entry.moveCount, "\(level.id)")
        #expect(certificate.solvedStates == 1, "\(level.id)")
        #expect(certificate.explored == level.settingCount, "\(level.id)")
    }

    @Test func noDuplicateFingerprintsOrGeometry() throws {
        let catalog: Curriculum = try Self.catalog()
        var fingerprints: Set<String> = []
        var keyFingerprints: Set<String> = []
        var keys: Set<String> = []
        for entry in catalog.entries {
            fingerprints.insert(entry.level.fingerprint)
            keyFingerprints.insert(try Self.keyFingerprint(Self.recipe(of: entry)))
            keys.insert(Compiler.geometryKey(Self.recipe(of: entry)))
        }
        #expect(fingerprints.count == catalog.entries.count)
        #expect(keyFingerprints.count == catalog.entries.count)
        #expect(keys.count == catalog.entries.count)
    }

    /// SC-R03G1503-003: a mirrored copy, a copy shifted one column right in a grid one column wider, an
    /// emitter-reordered copy and a copy with all three of the first generated level of band 3 share the level's
    /// geometry key, solve only at their mapped target in the same moves, and are refused `duplicate`: written as
    /// band 3's first authored recipe with the level itself as its second, the compiler's authored check accepts the
    /// copy (index 4) and refuses the level (index 5) as a duplicate.
    @Test func copiesShareTheKeyAndAreRefused() throws {
        let entry: Entry = try Self.storedEntry(Self.bandStart(2) + Manifest.authoredPerBand)
        let level: Level = entry.level
        let original: OrchardRecipe = Self.recipe(of: entry)
        try #require(original.emitterCells.count >= 2, "\(level.id) has one emitter")
        let rebuiltLevel: Level = try Compiler.level(from: original, id: level.id, budget: level.budget)
        #expect(rebuiltLevel == level, "the recipe of \(level.id) does not rebuild it")
        let key: String = Compiler.geometryKey(original)
        let fingerprint: String = try Self.keyFingerprint(original)
        let shiftedCopy: OrchardRecipe = try #require(Self.shifted(original), "\(level.id) is 8 columns wide")
        let allThree: OrchardRecipe = try #require(Self.shifted(Self.reordered(Self.mirrored(original))))

        var copies: [(String, OrchardRecipe, Bool)] = []
        copies.append(("mirrored", Self.mirrored(original), false))
        copies.append(("shifted", shiftedCopy, true))
        copies.append(("reordered", Self.reordered(original), true))
        copies.append(("all three", allThree, true))

        let standard: Manifest = Manifest.standard
        for (name, twin, changesFingerprint) in copies {
            let label: String = "\(name) copy of \(level.id)"
            let built: Level = try Compiler.level(from: twin, id: level.id, budget: Self.budgetCap)
            let twinFingerprint: String = try Self.keyFingerprint(twin)
            if twinFingerprint == fingerprint { print("PROBE curriculum-twin-self-image \(label)") }
            if changesFingerprint { #expect(twinFingerprint != fingerprint, "\(label)") }
            #expect(Compiler.geometryKey(twin) == key, "\(label)")
            #expect(Field.physicalJudge(built, twin.target) == .solved, "\(label)")
            let found: (solutions: [OrchardSetting], visited: Int) = Self.bruteForce(built)
            let expected: [OrchardSetting] = [twin.target]
            #expect(found.solutions == expected, "\(label)")
            let witness: OrchardWitness = try #require(try Self.solved(built), "\(label)")
            #expect(witness.moveCount == entry.moveCount, "\(label)")
            #expect(witness.solutionCount == 1, "\(label)")

            // The copy first, the level second, as band 3's authored recipes.
            var authored: [OrchardRecipe] = standard.authored
            authored[4] = Self.tagged(twin, note: "A copy of a catalog orchard.")
            authored[5] = Self.tagged(original, note: "The catalog orchard itself.")
            let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: standard.shapes,
                                                  authored: authored)
            let refused: Failure? = Self.refusal { () throws(Failure) in
                _ = try Compiler.compileBand(manifest, band: 2)
            }
            #expect(refused == .recipe(index: 5, reason: "duplicate"), "\(label): \(String(describing: refused))")
            #expect(refused?.reasonCode == "r3-g15.curriculum", "\(label)")
        }
    }

    // MARK: Digest and resource (SC-004; T-R03G1503-009)

    @Test func digestIsPinned() throws {
        let catalog: Curriculum = try Self.catalog()
        let digest: String = catalog.digest
        print("PROBE curriculum-digest \(digest)")
        #expect(digest.count == 64)
        if Self.pinnedDigest != "RECORD" {
            #expect(digest == Self.pinnedDigest)
        }
    }

    @Test func digestFollowsClarificationFive() throws {
        let catalog: Curriculum = try Self.catalog()
        var text: String = catalog.id + "\n"
        for entry in catalog.entries {
            var parts: [String] = []
            for emitter in 0..<entry.target.powers.count {
                parts.append("a\(emitter)=\(entry.target.powers[emitter]),p\(emitter)=\(entry.target.phases[emitter])")
            }
            text += "\(entry.level.fingerprint) \(entry.moveCount) " + parts.joined(separator: ";") + "\n"
        }
        #expect(catalog.digest == StableHash.sha256Hex(Array(text.utf8)))
        let entry: Entry = try #require(catalog.entries.first)
        let line: String = Curriculum.digestLine(entry)
        #expect(line == entry.level.fingerprint + " " + String(entry.moveCount) + " " + entry.target.line)
        #expect(line.split(separator: " ").count == 3)
    }

    /// Bands 1 … 4: the fresh compile (once per process) encodes byte for byte equal to the stored band.
    @Test(arguments: 0..<4) func bandEqualsFreshCompile(band: Int) throws {
        let fresh: [Entry] = try Self.freshBand(band).get()
        let catalog: Curriculum = try Self.catalog()
        let stored: [Entry] = try Self.storedBand(band)
        #expect(fresh.count == Manifest.perBand)
        let freshPart: Curriculum = Curriculum(id: catalog.id, seed: catalog.seed, entries: fresh, rejections: [:])
        let storedPart: Curriculum = Curriculum(id: catalog.id, seed: catalog.seed, entries: stored, rejections: [:])
        let freshBytes: Data = freshPart.encoded()
        let storedBytes: Data = storedPart.encoded()
        #expect(freshBytes == storedBytes, "band \(band) differs from a fresh compile")
        if freshBytes != storedBytes {
            print("PROBE curriculum-band-mismatch \(band) \(freshPart.digest)")
        }
    }

    /// Band 5, one case per generated slot 2 … 19 (research D5): `compileSlot` with the keys and "io-key"
    /// fingerprints of the band's authored levels and of the stored generated entries of earlier slots equals the
    /// stored entry of that slot.
    @Test(arguments: 2..<20) func bandFiveSlotEqualsFreshCompile(slot: Int) throws {
        let stored: [Entry] = try Self.storedBand(Self.lastBand)
        var earlier: [Entry] = []
        var target: Entry? = nil
        for entry in stored {
            if entry.authored || entry.slot < slot { earlier.append(entry) }
            if !entry.authored && entry.slot == slot { target = entry }
        }
        let expected: Entry = try #require(target, "band 5 has no stored slot \(slot)")
        #expect(earlier.count == slot, "slot \(slot) follows \(earlier.count) levels")
        let seen: Set<String> = try Self.seenKeys(earlier)
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let fresh: Entry = try Compiler.compileSlot(Manifest.standard, band: Self.lastBand, slot: slot, seen: seen)
        print("PROBE curriculum-slot-seconds \(Self.seconds(clock.now - started)) slot \(slot) "
              + "attempt \(fresh.attempt)")
        let names: [String] = try Self.differences(fresh, expected)
        #expect(names.isEmpty, "slot \(slot) differs in \(names)")
    }

    /// The stored rejection totals equal the per-band sum of the stored generated entries' accepted attempt indices
    /// (each slot's attempt index equals its own rejection count).
    @Test func rejectionTotalsEqualStoredAttempts() throws {
        let catalog: Curriculum = try Self.catalog()
        var stored: Int = 0
        for (_, count) in catalog.rejections { stored += count }
        var perBand: [Int] = []
        for band in 0..<Manifest.bandCount {
            var sum: Int = 0
            for entry in try Self.storedBand(band) where !entry.authored { sum += entry.attempt }
            perBand.append(sum)
        }
        var total: Int = 0
        for value in perBand { total += value }
        print("PROBE curriculum-band-rejections \(perBand)")
        #expect(stored == total, "rejections \(catalog.rejections) per band \(perBand)")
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
        #expect(text.contains("{\"attempt\":"))
        print("PROBE curriculum-bytes \(stored.count)")
        #expect(stored.count < 1_000_000)
        let decoded: Curriculum = try Curriculum.decode(stored)
        #expect(decoded == catalog)
        #expect(decoded.encoded() == data)
        #expect(decoded.digest == catalog.digest)
        #expect(catalog.entries.count == Manifest.bandCount * Manifest.perBand)
    }

    /// Compiling band 1 twice gives the same bytes (the shared static is one compile, this test runs a second).
    @Test func bandOneCompilesIdenticallyTwice() throws {
        let first: [Entry] = try Self.freshBand(0).get()
        let second: [Entry] = try Compiler.compileBand(Manifest.standard, band: 0)
        let standard: Manifest = Manifest.standard
        let firstBytes: Data = Curriculum(id: standard.id, seed: standard.seed, entries: first,
                                          rejections: [:]).encoded()
        let secondBytes: Data = Curriculum(id: standard.id, seed: standard.seed, entries: second,
                                           rejections: [:]).encoded()
        #expect(firstBytes == secondBytes)
    }

    /// US2 scenario 2 (band 1 only): the seed + 1 changes a generated band-1 level and none of band 1's authored
    /// levels.
    @Test func anotherSeedChangesOnlyGeneratedLevels() throws {
        let standard: Manifest = Manifest.standard
        let other: Manifest = try #require(Self.reseeded(standard.seed &+ 1))
        #expect(other.authored == standard.authored)
        let mine: [Entry] = try Self.storedBand(0)
        let theirs: [Entry] = try Compiler.compileBand(other, band: 0)
        try #require(theirs.count == Manifest.perBand)
        for position in 0..<Manifest.authoredPerBand {
            let id: String = Self.levelID(position)
            #expect(theirs[position].level == mine[position].level, "\(id)")
            #expect(theirs[position].target == mine[position].target, "\(id)")
            #expect(theirs[position].turns == mine[position].turns, "\(id)")
        }
        var mineGenerated: Set<String> = []
        var theirsGenerated: Set<String> = []
        for position in Manifest.authoredPerBand..<Manifest.perBand {
            mineGenerated.insert(try Self.keyFingerprint(Self.recipe(of: mine[position])))
            theirsGenerated.insert(try Self.keyFingerprint(Self.recipe(of: theirs[position])))
        }
        #expect(mineGenerated != theirsGenerated, "another seed generates the same band-1 levels")
    }

    /// Seeds 0 and UInt64.max are valid manifests, compile band 1 and round trip through the stored form.
    @Test func extremeSeedsAreAccepted() throws {
        let zero: Manifest = try #require(Self.reseeded(0))
        let largest: Manifest = try #require(Self.reseeded(UInt64.max))
        #expect(zero.seed == 0)
        #expect(largest.seed == UInt64.max)
        #expect(CurriculumText.seedHex(UInt64.max) == "ffffffffffffffff")
        #expect(CurriculumText.seedHex(0) == "0000000000000000")
        var manifests: [Manifest] = []
        manifests.append(zero)
        manifests.append(largest)
        for manifest in manifests {
            let entries: [Entry] = try Compiler.compileBand(manifest, band: 0)
            #expect(entries.count == Manifest.perBand, "seed \(manifest.seed)")
            let catalog: Curriculum = Curriculum(id: "seeds", seed: manifest.seed, entries: entries, rejections: [:])
            let decoded: Result<Curriculum, Failure> = Result { () throws(Failure) in
                try Curriculum.decode(catalog.encoded())
            }
            #expect((try? decoded.get()) == catalog, "seed \(manifest.seed)")
        }
    }

    // MARK: Teaching (SC-005, SC-006; T-R03G1503-015)

    @Test func authoredLevelsOpenEachBand() throws {
        let catalog: Curriculum = try Self.catalog()
        let authored: [OrchardRecipe] = Manifest.standard.authored
        for band in 0..<Manifest.bandCount {
            for position in 0..<Manifest.perBand {
                let entry: Entry = catalog.entries[Self.bandStart(band) + position]
                guard position < Manifest.authoredPerBand else {
                    #expect(entry.idea == nil && entry.note == nil, "\(entry.level.id)")
                    #expect(!entry.authored, "\(entry.level.id)")
                    continue
                }
                let recipeIndex: Int = band * Manifest.authoredPerBand + position
                let recipe: OrchardRecipe = authored[recipeIndex]
                #expect(entry.authored, "\(entry.level.id)")
                #expect(entry.idea != nil && entry.idea == recipe.idea, "\(entry.level.id)")
                #expect(entry.note != nil && entry.note == recipe.note, "\(entry.level.id)")
                let note: String = entry.note ?? ""
                #expect(!note.isEmpty && note.count <= Manifest.maxNoteLength, "\(entry.level.id)")
                #expect(entry.moveCount == Self.authoredMoves[recipeIndex], "\(entry.level.id)")
                #expect(entry.repairs == 0, "\(entry.level.id) repairs \(entry.repairs)")
                #expect(entry.attempt == 0, "\(entry.level.id)")
                // The catalog level is the recipe as written (0 repair rounds).
                let rebuilt: Level = try Compiler.level(from: recipe, id: entry.level.id, budget: entry.level.budget)
                #expect(rebuilt == entry.level, "\(entry.level.id)")
                #expect(entry.target == recipe.target, "\(entry.level.id)")
                #expect(entry.level.startSetting == recipe.start, "\(entry.level.id)")
                #expect(entry.level.budget == entry.moveCount + recipe.slack, "\(entry.level.id)")
                #expect(recipe.slack == Self.authoredSlack[recipeIndex], "\(entry.level.id)")
                // The contrast of the spec table: dial id, direction and judgement text.
                let contrast: OrchardContrast = try #require(entry.contrast, "\(entry.level.id)")
                #expect(Field.dialID(entry.level, control: contrast.move.control)
                            == Self.authoredContrastDials[recipeIndex], "\(entry.level.id)")
                #expect(contrast.move.direction == Self.authoredContrastDirections[recipeIndex],
                        "\(entry.level.id)")
                #expect(contrast.reason.canonicalText == Self.authoredContrasts[recipeIndex], "\(entry.level.id)")
            }
        }
    }

    @Test func noIdeaBeforeItsIntroduction() throws {
        let catalog: Curriculum = try Self.catalog()
        for index in 0..<Self.authoredIdeas.count {
            let catalogIndex: Int = Self.bandStart(index / Manifest.authoredPerBand) + index % Manifest.authoredPerBand
            #expect(catalog.entries[catalogIndex].idea == Self.authoredIdeas[index], "authored \(index)")
        }
        var counts: [OrchardIdea: Int] = [:]
        for entry in catalog.entries {
            let used: Set<OrchardIdea> = Compiler.ideas(entry.level, witness: Self.witness(entry))
            #expect(used.contains(.light), "\(entry.level.id)")
            for idea in used {
                counts[idea, default: 0] += 1
                let introduced: Int = Self.introductionBand[idea] ?? Int.max
                #expect(introduced <= entry.band, "\(entry.level.id) uses \(idea) before band \(introduced)")
                if !entry.authored {
                    #expect(Manifest.standard.shapes[entry.band].ideas.contains(idea), "\(entry.level.id) \(idea)")
                }
            }
            if let idea = entry.idea {
                #expect(used.contains(idea), "\(entry.level.id) does not use \(idea)")
            }
        }
        print("PROBE curriculum-idea-counts \(counts)")
    }

    @Test func movesRiseWithinAndAcrossBands() throws {
        let catalog: Curriculum = try Self.catalog()
        var medians: [Double] = []
        for band in 0..<Manifest.bandCount {
            var moves: [Int] = []
            for position in Manifest.authoredPerBand..<Manifest.perBand {
                moves.append(catalog.entries[Self.bandStart(band) + position].moveCount)
            }
            #expect(moves.count == 18, "band \(band)")
            for i in 1..<moves.count {
                #expect(moves[i - 1] <= moves[i], "band \(band) moves \(moves)")
            }
            let shape: OrchardBandShape = Manifest.standard.shapes[band]
            for value in moves { #expect(shape.moves.contains(value), "band \(band) moves \(value)") }
            medians.append(Self.median(moves))
        }
        print("PROBE curriculum-band-medians \(medians)")
        for band in 1..<medians.count {
            #expect(medians[band - 1] < medians[band], "medians \(medians)")
        }
    }

    // MARK: Refusals and exhaustion (SC-007; T-R03G1503-017)

    /// A copy of `recipe` whose pinned emitter `emitter` starts at another phase while the target keeps the old one:
    /// the judgement of the target reads the setting's own values for every emitter, so the target still solves and
    /// only the pin rule refuses it; nil when no start phase builds a level.
    static func pinBroken(_ recipe: OrchardRecipe, emitter: Int) -> OrchardRecipe? {
        for shift in 1..<phases {
            var startPhases: [Int] = recipe.start.phases
            startPhases[emitter] = (startPhases[emitter] + shift) % phases
            let start: OrchardSetting = OrchardSetting(powers: recipe.start.powers, phases: startPhases)
            let candidate: OrchardRecipe = rebuilt(recipe, start: start)
            let level: Level
            do throws(InterferenceOrchardError) {
                level = try Compiler.level(from: candidate, id: Manifest.keyID, budget: budgetCap)
            } catch {
                continue
            }
            if Field.physicalJudge(level, candidate.target) == .solved { return candidate }
        }
        return nil
    }

    @Test func manifestRefusalsCarryTheReasonCode() throws {
        let standard: Manifest = Manifest.standard
        let shapes: [OrchardBandShape] = standard.shapes
        let authored: [OrchardRecipe] = standard.authored
        var shapes4: [OrchardBandShape] = shapes
        shapes4.removeLast()
        var authored9: [OrchardRecipe] = authored
        authored9.removeLast()

        // Shape refusals, one per field and bound, in the check order.
        var shapeCases: [(Int, OrchardBandShape, String)] = []
        shapeCases.append((0, Self.reshaped(shapes[0], name: ""), "name"))
        shapeCases.append((0, Self.reshaped(shapes[0], name: String(repeating: "b", count: 33)), "name"))
        shapeCases.append((0, Self.reshaped(shapes[0], sides: 0...4), "sides"))
        shapeCases.append((4, Self.reshaped(shapes[4], sides: 6...9), "sides"))
        shapeCases.append((1, Self.reshaped(shapes[1], emitters: 0...2), "emitters"))
        shapeCases.append((4, Self.reshaped(shapes[4], emitters: 3...5), "emitters"))
        shapeCases.append((0, Self.reshaped(shapes[0], turnable: 0), "turnable"))
        // Turnable above the least emitter count (T-R03G1503-017).
        shapeCases.append((0, Self.reshaped(shapes[0], turnable: 2), "turnable"))
        shapeCases.append((2, Self.reshaped(shapes[2], turnable: 3), "turnable"))
        shapeCases.append((4, Self.reshaped(shapes[4], emitters: 4...4, turnable: 4), "turnable"))
        shapeCases.append((1, Self.reshaped(shapes[1], waveNumbers: 0...4), "waveNumbers"))
        shapeCases.append((4, Self.reshaped(shapes[4], waveNumbers: 1...7), "waveNumbers"))
        shapeCases.append((1, Self.reshaped(shapes[1], spots: 0), "spots"))
        shapeCases.append((4, Self.reshaped(shapes[4], spots: 13, mostSpots: 13), "spots"))
        shapeCases.append((3, Self.reshaped(shapes[3], mostSpots: 2), "mostSpots"))
        shapeCases.append((4, Self.reshaped(shapes[4], mostSpots: 13), "mostSpots"))
        shapeCases.append((1, Self.reshaped(shapes[1], powerShift: -1), "powerShift"))
        shapeCases.append((1, Self.reshaped(shapes[1], powerShift: 4), "powerShift"))
        shapeCases.append((3, Self.reshaped(shapes[3], moves: 0...3), "moves"))
        shapeCases.append((3, Self.reshaped(shapes[3], moves: 7...28), "moves"))
        shapeCases.append((4, Self.reshaped(shapes[4], slack: 11), "slack"))
        shapeCases.append((4, Self.reshaped(shapes[4], slack: -1), "slack"))
        shapeCases.append((0, Self.reshaped(shapes[0], attempts: 0), "attempts"))
        shapeCases.append((4, Self.reshaped(shapes[4], attempts: 10_001), "attempts"))

        // Recipe refusals on agent E's recipes; only rules the spec table states are assumed (authored 1 has one
        // emitter on a 2-wide grid; authored 4 pins emitter 1).
        var recipeCases: [(Int, OrchardRecipe, String)] = []
        // A turnable emitter at target power 0 (counterexample 1), refused before anything is built.
        let silentTarget: OrchardSetting = OrchardSetting(powers: [0], phases: authored[0].target.phases)
        recipeCases.append((0, Self.rebuilt(authored[0], target: silentTarget), "silent"))
        recipeCases.append((0, Self.rebuilt(authored[0], width: 9, target: silentTarget), "silent"))
        recipeCases.append((0, Self.rebuilt(authored[0], width: 9), "r3-g15.grid"))
        recipeCases.append((1, Self.rebuilt(authored[1], growth: [false]), "r3-g15.spots"))
        // A target that does not solve (the level's start never does), one with an emitter too many, one off the
        // ring.
        recipeCases.append((1, Self.rebuilt(authored[1], target: authored[1].start), "target"))
        var longerPowers: [Int] = authored[2].target.powers
        longerPowers.append(1)
        var longerPhases: [Int] = authored[2].target.phases
        longerPhases.append(0)
        recipeCases.append((2, Self.rebuilt(authored[2], target: OrchardSetting(powers: longerPowers,
                                                                               phases: longerPhases)), "target"))
        var offRing: [Int] = authored[2].target.phases
        offRing[0] += Self.phases
        recipeCases.append((2, Self.rebuilt(authored[2], target: OrchardSetting(
            powers: authored[2].target.powers, phases: offRing)), "target"))
        // A pinned emitter whose start differs from its target.
        let pin: Int = try #require(authored[3].pinned.first, "authored 4 has no pinned emitter")
        let unpinned: OrchardRecipe = try #require(Self.pinBroken(authored[3], emitter: pin))
        recipeCases.append((3, unpinned, "pinned"))
        // A start equal to the target solves, which the level itself refuses before the "start" check.
        recipeCases.append((5, Self.rebuilt(authored[5], start: authored[5].target), "r3-g15.startSolved"))
        recipeCases.append((6, Self.rebuilt(authored[6], slack: 11), "slack"))
        recipeCases.append((6, Self.rebuilt(authored[6], slack: -1), "slack"))
        let missingIdea: OrchardIdea? = nil
        recipeCases.append((7, Self.rebuilt(authored[7], idea: .some(missingIdea)), "idea"))
        let tooLong: String? = String(repeating: "n", count: 81)
        recipeCases.append((8, Self.rebuilt(authored[8], note: .some(tooLong)), "note"))
        let empty: String? = ""
        recipeCases.append((9, Self.rebuilt(authored[9], note: .some(empty)), "note"))
        let missingNote: String? = nil
        recipeCases.append((0, Self.rebuilt(authored[0], note: .some(missingNote)), "note"))

        var cases: [(Failure?, Failure)] = []
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: "Interference_Orchard"), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: ""), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: String(repeating: "o", count: 65)),
                      .manifest("id")))
        cases.append((Self.refusal(shapes: shapes4, authored: authored), .manifest("shapes")))
        cases.append((Self.refusal(shapes: shapes, authored: authored9), .manifest("authored")))
        for (band, shape, reason) in shapeCases {
            var list: [OrchardBandShape] = shapes
            list[band] = shape
            cases.append((Self.refusal(shapes: list, authored: authored), .shape(band: band, reason: reason)))
        }
        for (index, recipe, reason) in recipeCases {
            var list: [OrchardRecipe] = authored
            list[index] = recipe
            cases.append((Self.refusal(shapes: shapes, authored: list), .recipe(index: index, reason: reason)))
        }
        // The id is checked before the shapes, the shape count before the recipe count, the shapes before the
        // recipes, an earlier band before a later one, an earlier recipe before a later one.
        var both: [OrchardBandShape] = shapes
        both[4] = Self.reshaped(shapes[4], slack: 11)
        var bothRecipes: [OrchardRecipe] = authored
        bothRecipes[0] = Self.rebuilt(authored[0], slack: 11)
        bothRecipes[9] = Self.rebuilt(authored[9], width: 9)
        cases.append((Self.refusal(shapes: both, authored: bothRecipes, id: "Orchard"), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes4, authored: authored9), .manifest("shapes")))
        cases.append((Self.refusal(shapes: both, authored: bothRecipes), .shape(band: 4, reason: "slack")))
        both[1] = Self.reshaped(shapes[1], attempts: 10_001)
        cases.append((Self.refusal(shapes: both, authored: bothRecipes), .shape(band: 1, reason: "attempts")))
        cases.append((Self.refusal(shapes: shapes, authored: bothRecipes), .recipe(index: 0, reason: "slack")))
        // Within one shape the earlier field is named first (moves before slack before attempts).
        let many: OrchardBandShape = Self.reshaped(shapes[2], moves: 0...3, slack: 11, attempts: 10_001)
        var manyList: [OrchardBandShape] = shapes
        manyList[2] = many
        cases.append((Self.refusal(shapes: manyList, authored: authored), .shape(band: 2, reason: "moves")))
        // Within one recipe the level rules come first (a refused level before a bad slack and note).
        var worst: [OrchardRecipe] = authored
        worst[3] = Self.rebuilt(authored[3], width: 9, slack: 11, note: .some(tooLong))
        cases.append((Self.refusal(shapes: shapes, authored: worst), .recipe(index: 3, reason: "r3-g15.grid")))

        #expect(cases.count >= 6)
        for (found, expected) in cases {
            #expect(found == expected)
            #expect(found?.reasonCode == "r3-g15.curriculum")
        }
        #expect(Self.refusal(shapes: shapes, authored: authored) == nil)
        #expect(Self.refusal(shapes: shapes, authored: authored, id: String(repeating: "o", count: 64)) == nil)
    }

    @Test func oneAttemptBandIsExhausted() throws {
        let standard: Manifest = Manifest.standard
        var shapes: [OrchardBandShape] = standard.shapes
        // One turnable emitter lies at most 9 turns (3 power, 6 phase) from the target: no start is 20 … 27 away.
        shapes[0] = Self.reshaped(shapes[0], moves: 20...27, attempts: 1)
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: shapes,
                                              authored: standard.authored)
        let found: Failure? = Self.refusal { () throws(Failure) in
            _ = try Compiler.compileBand(manifest, band: 0)
        }
        #expect(found?.reasonCode == "r3-g15.curriculum")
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
        let whole: Failure? = Self.refusal { () throws(Failure) in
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
        var inputs: [(Data, Failure)] = []
        inputs.append((schemaTwo, .schema(2)))
        inputs.append((tampered, .digest))
        inputs.append((shortSeed, .resource))
        inputs.append((upperSeed, .resource))
        inputs.append((malformed, .resource))
        inputs.append((placeholder, .resource))
        for (data, expected) in inputs {
            let found: Failure? = Self.refusal { () throws(Failure) in
                _ = try Curriculum.decode(data)
            }
            #expect(found == expected)
            #expect(found?.reasonCode == "r3-g15.curriculum")
        }
        let accepted: Failure? = Self.refusal { () throws(Failure) in
            _ = try Curriculum.decode(empty.encoded())
        }
        #expect(accepted == nil)
    }

    /// The stored row text `["<dial id>",<direction>]` of `turn` on `level`.
    static func rowText(_ turn: DialTurn, level: Level) throws -> String {
        let dial: String = try #require(Field.dialID(level, control: turn.control))
        return "[\"\(dial)\",\(turn.direction)]"
    }

    /// The stored text `{"phases":[…],"powers":[…]}` of `setting`.
    static func settingText(_ setting: OrchardSetting) -> String {
        "{\"phases\":[" + CurriculumText.joined(setting.phases) + "],\"powers\":["
            + CurriculumText.joined(setting.powers) + "]}"
    }

    /// The decode refusal of `text`, or nil when it decodes.
    static func decodeRefusal(_ text: String) -> Failure? {
        refusal { () throws(Failure) in
            _ = try Curriculum.decode(Data(text.utf8))
        }
    }

    /// A stored entry whose level is noncanonical or out of range, whose turn or contrast row names no dial of a
    /// turnable emitter, has a direction other than ±1 or is malformed, whose move count, contrast text, idea,
    /// target, world, tier, slot, attempt or repairs is wrong, or whose witness does not verify is refused as
    /// `resource`; a tampered digest as `digest`. The entry is the first stored one (authored 1: one emitter, idea,
    /// note, contrast); a pinned dial is tried on authored 4 (emitter 1 pinned).
    @Test func malformedStoredEntriesAreRefused() throws {
        let entry: Entry = try Self.storedEntry(0)
        let level: Level = entry.level
        let single: Curriculum = Curriculum(id: Manifest.standard.id, seed: Manifest.standard.seed, entries: [entry],
                                            rejections: [:])
        let text: String = String(decoding: single.encoded(), as: UTF8.self)
        var bad: [String] = []

        // Turn rows: a direction of 2, 0 or −2, a dial of an emitter the level lacks, malformed ids, 1 or 3 values,
        // a number for the id.
        let turn: DialTurn = try #require(entry.turns.first)
        let row: String = "\"turns\":[" + (try Self.rowText(turn, level: level))
        #expect(text.contains(row))
        let dial: String = try #require(Field.dialID(level, control: turn.control))
        let directions: [Int] = [2, 0, -2]
        for direction in directions {
            bad.append(text.replacingOccurrences(of: row, with: "\"turns\":[[\"\(dial)\",\(direction)]"))
        }
        let ids: [String] = ["a9", "p9", "q0", "P0", "A0", "p", "a", "p00", "p-0", "p+0", "", " p0", "p0 "]
        for id in ids {
            bad.append(text.replacingOccurrences(of: row, with: "\"turns\":[[\"\(id)\",\(turn.direction)]"))
        }
        bad.append(text.replacingOccurrences(of: row, with: "\"turns\":[[\"\(dial)\"]"))
        bad.append(text.replacingOccurrences(of: row, with: "\"turns\":[[\"\(dial)\",\(turn.direction),1]"))
        bad.append(text.replacingOccurrences(of: row, with: "\"turns\":[[\(turn.control),\(turn.direction)]"))

        let count: String = "\"moveCount\":\(entry.moveCount),"
        #expect(text.contains(count))
        bad.append(text.replacingOccurrences(of: count, with: "\"moveCount\":\(entry.moveCount + 1),"))

        let idea: String = "\"idea\":\"" + (entry.idea?.rawValue ?? "") + "\""
        #expect(text.contains(idea))
        bad.append(text.replacingOccurrences(of: idea, with: "\"idea\":\"harvest\""))

        // Contrast: a reason text other than the judgement the level gives, and a turn row it does not allow.
        let contrast: OrchardContrast = try #require(entry.contrast)
        let reason: String = "\"reason\":\"" + contrast.reason.canonicalText + "\""
        #expect(text.contains(reason))
        bad.append(text.replacingOccurrences(of: reason, with: "\"reason\":\"solved\""))
        bad.append(text.replacingOccurrences(of: reason, with: "\"reason\":\"impossible\""))
        bad.append(text.replacingOccurrences(of: reason, with: "\"reason\":\"unripe:9::\""))
        bad.append(text.replacingOccurrences(of: reason, with: "\"reason\":\""
                                                + contrast.reason.canonicalText + " \""))
        let contrastRow: String = "\"turn\":" + (try Self.rowText(contrast.move, level: level))
        #expect(text.contains(contrastRow))
        let contrastDial: String = try #require(Field.dialID(level, control: contrast.move.control))
        bad.append(text.replacingOccurrences(of: contrastRow, with: "\"turn\":[\"\(contrastDial)\",2]"))
        bad.append(text.replacingOccurrences(of: contrastRow, with: "\"turn\":[\"a9\","
                                                + "\(contrast.move.direction)]"))
        bad.append(text.replacingOccurrences(of: contrastRow, with: "\"turn\":[\"\(contrastDial)\"]"))
        // A power turn past a stop is refused by the field at the target.
        if entry.target.powers[0] == InterferenceOrchardLevel.powerRange.upperBound {
            bad.append(text.replacingOccurrences(of: contrastRow, with: "\"turn\":[\"a0\",1]"))
        }
        if entry.target.powers[0] == InterferenceOrchardLevel.powerRange.lowerBound {
            bad.append(text.replacingOccurrences(of: contrastRow, with: "\"turn\":[\"a0\",-1]"))
        }

        // Target: the start (a setting that does not solve, so the witness does not verify), an emitter too many
        // and a phase outside 0 … 11.
        let target: String = "\"target\":" + Self.settingText(entry.target) + ","
        #expect(text.contains(target))
        bad.append(text.replacingOccurrences(of: target, with: "\"target\":"
                                                + Self.settingText(level.startSetting) + ","))
        var longer: OrchardSetting = entry.target
        longer.powers.append(1)
        longer.phases.append(0)
        bad.append(text.replacingOccurrences(of: target, with: "\"target\":" + Self.settingText(longer) + ","))
        var outside: OrchardSetting = entry.target
        outside.phases[0] += Self.phases
        bad.append(text.replacingOccurrences(of: target, with: "\"target\":" + Self.settingText(outside) + ","))

        // World and tier: the world is the entry's last key, the tier sits before `turns`.
        let world: String = "\"world\":\(entry.world)}"
        #expect(text.contains(world))
        bad.append(text.replacingOccurrences(of: world, with: "\"world\":\(entry.world + 1)}"))
        let tier: String = "\"tier\":\(entry.tier),"
        #expect(text.contains(tier))
        bad.append(text.replacingOccurrences(of: tier, with: "\"tier\":\(entry.tier + 1),"))

        // Slot, attempt and repairs out of range.
        let slot: String = "\"slot\":\(entry.slot),"
        #expect(text.contains(slot))
        bad.append(text.replacingOccurrences(of: slot, with: "\"slot\":\(Manifest.perBand),"))
        bad.append(text.replacingOccurrences(of: slot, with: "\"slot\":-1,"))
        let attempt: String = "{\"attempt\":\(entry.attempt),"
        #expect(text.contains(attempt))
        bad.append(text.replacingOccurrences(of: attempt, with: "{\"attempt\":-1,"))
        let repairs: String = "\"repairs\":\(entry.repairs),"
        #expect(text.contains(repairs))
        bad.append(text.replacingOccurrences(of: repairs, with: "\"repairs\":-1,"))

        // A level object with an unknown key re-encodes to bytes the level decoder calls noncanonical.
        let levelStart: String = "\"level\":{\"budget\":"
        #expect(text.contains(levelStart))
        bad.append(text.replacingOccurrences(of: levelStart, with: "\"level\":{\"aaa\":0,\"budget\":"))
        // A budget of 0 is refused by the level rules; a budget below the move count makes the play refuse a turn,
        // so the witness does not verify.
        let budget: String = "\"budget\":\(level.budget),"
        #expect(text.contains(budget))
        bad.append(text.replacingOccurrences(of: budget, with: "\"budget\":0,"))
        if entry.moveCount >= 2 {
            bad.append(text.replacingOccurrences(of: budget, with: "\"budget\":\(entry.moveCount - 1),"))
        }

        // A turn row on a pinned emitter's dial (authored 4 pins emitter 1).
        let pinnedEntry: Entry = try Self.storedEntry(Self.bandStart(1) + 1)
        let pinnedEmitter: Int = try #require(pinnedEntry.level.pinned.first, "\(pinnedEntry.level.id) pins nothing")
        let pinnedSingle: Curriculum = Curriculum(id: Manifest.standard.id, seed: Manifest.standard.seed,
                                                  entries: [pinnedEntry], rejections: [:])
        let pinnedText: String = String(decoding: pinnedSingle.encoded(), as: UTF8.self)
        let pinnedTurn: DialTurn = try #require(pinnedEntry.turns.first)
        let pinnedRow: String = "\"turns\":[" + (try Self.rowText(pinnedTurn, level: pinnedEntry.level))
        #expect(pinnedText.contains(pinnedRow))
        var pinnedBad: [String] = []
        for kind in ["a", "p"] {
            pinnedBad.append(pinnedText.replacingOccurrences(
                of: pinnedRow, with: "\"turns\":[[\"\(kind)\(pinnedEmitter)\",\(pinnedTurn.direction)]"))
        }
        #expect(Self.decodeRefusal(pinnedText) == nil)
        for corrupted in pinnedBad {
            #expect(corrupted != pinnedText)
            #expect(Self.decodeRefusal(corrupted) == .resource)
        }

        for corrupted in bad {
            #expect(corrupted != text)
            // The entry checks run before the digest check, so each corruption is refused as `resource`.
            let found: Failure? = Self.decodeRefusal(corrupted)
            #expect(found == .resource, "\(String(describing: found))")
            #expect(found?.reasonCode == "r3-g15.curriculum")
        }
        let zeros: String = String(repeating: "0", count: 64)
        let tampered: String = text.replacingOccurrences(of: single.digest, with: zeros)
        #expect(Self.decodeRefusal(tampered) == .digest)
        #expect(Self.decodeRefusal(text) == nil)
    }

    /// The stored-text helpers on the shared fixture r03-g15-fx-small (3 emitters, emitter 2 pinned): rows parse only
    /// as a turnable emitter's canonical dial id with direction ±1; a contrast reason must be the failing judgement
    /// the level gives.
    @Test func storedTextRoundTrips() throws {
        let level: Level = try OrchardFixtures.fxSmall()
        #expect(Curriculum.turn(id: "a0", direction: 1, level: level) == DialTurn(control: 0, direction: 1))
        #expect(Curriculum.turn(id: "p0", direction: -1, level: level) == DialTurn(control: 1, direction: -1))
        #expect(Curriculum.turn(id: "a1", direction: -1, level: level) == DialTurn(control: 2, direction: -1))
        #expect(Curriculum.turn(id: "p1", direction: 1, level: level) == DialTurn(control: 3, direction: 1))
        var refused: [(String, Int)] = []
        refused.append(("a2", 1))
        refused.append(("p2", -1))
        refused.append(("a3", 1))
        refused.append(("p3", 1))
        refused.append(("a00", 1))
        refused.append(("A0", 1))
        refused.append(("a", 1))
        refused.append(("a-0", 1))
        refused.append(("", 1))
        refused.append(("p0 ", 1))
        refused.append(("x0", 1))
        refused.append(("f0", 1))
        refused.append(("a0", 0))
        refused.append(("a0", 2))
        refused.append(("p1", -2))
        for (id, direction) in refused {
            #expect(Curriculum.turn(id: id, direction: direction, level: level) == nil, "\(id) \(direction)")
        }
        // Rows round trip through the stored form.
        let down: DialTurn = try #require(DialTurn(control: 3, direction: -1))
        let stored: Curriculum.StoredTurn = Curriculum.StoredTurn(down, level: level)
        let bytes: Data = try CanonicalJSON.data(stored)
        #expect(String(decoding: bytes, as: UTF8.self) == "[\"p1\",-1]\n")
        let back: Curriculum.StoredTurn = try JSONDecoder().decode(Curriculum.StoredTurn.self, from: bytes)
        #expect(back.value(level: level) == down)

        let target: OrchardSetting = OrchardFixtures.fxSolution
        #expect(Field.physicalJudge(level, target) == .solved)
        let turn: DialTurn = try #require(DialTurn(control: 1, direction: 1))
        let moved: OrchardSetting = try #require(Field.turned(level, target, turn))
        let judgement: OrchardJudgement = Field.physicalJudge(level, moved)
        #expect(judgement != .solved)
        let text: String = judgement.canonicalText
        let found: OrchardContrast? = Curriculum.contrast(turn: turn, reason: text, target: target, level: level)
        #expect(found == OrchardContrast(move: turn, reason: judgement))
        var reasons: [String] = ["", "solved", "impossible", "unripe", "unripe:9::", text + " ", " " + text]
        reasons.append(text.uppercased())
        for reason in reasons {
            #expect(Curriculum.contrast(turn: turn, reason: reason, target: target, level: level) == nil, "\(reason)")
        }
        // Turns the field refuses at the target: a pinned emitter's dials and a dial of no emitter.
        var refusedTurns: [DialTurn] = []
        refusedTurns.append(try #require(DialTurn(control: 4, direction: 1)))
        refusedTurns.append(try #require(DialTurn(control: 5, direction: -1)))
        refusedTurns.append(try #require(DialTurn(control: 6, direction: 1)))
        for refusedTurn in refusedTurns {
            #expect(Curriculum.contrast(turn: refusedTurn, reason: text, target: target, level: level) == nil,
                    "\(refusedTurn)")
        }
        // The changed solver entries of the fixture's solution: a0 1 → 2, p0 3 → 3 kept, a1 3 → 2, p1 4 → 6.
        #expect(Curriculum.changedEntries(level, target: target) == 3)
    }
}
