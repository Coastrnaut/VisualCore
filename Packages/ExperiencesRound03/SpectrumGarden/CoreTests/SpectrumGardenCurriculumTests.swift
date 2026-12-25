// SpectrumGardenCurriculumTests — feature R03-G13-03 T-R03G1303-011, 014, 018, 020, 022 (agent D)
// (FR-R03G1303-001 … 012; SC-R03G1303-001 … 007; spec clarifications 2 … 6 and clarify Q4, Q5; research D2 … D6;
// contracts/curriculum.md; analyze amendment I1). Each band of the standard manifest is compiled once per process (a
// shared static per band, `Compiler.compileDetailed`; `PROBE curriculum-compile-seconds <s> band <b>`, no time
// assertion; band 5 never twice) and the fresh catalog is checked: 100 entries, 20 per band in band order, ids
// sg-001 … sg-100, world index / 10 + 1 and tier = world; per level the solver re-finds the stored witness with exactly
// one solving setting and a certificate that `SpectrumGardenReplay.verifyCertificate` re-checks to 1, the witness
// verifies with `SpectrumGardenReplay.verify`, its actions (`SpectrumGardenReplay.actions(for:in:)`: the turns, then
// their own commit) played through `SpectrumGardenPlay` leave it solved at the target with moveCount = turns.count ≤
// budget = moveCount + slack ≤ 60, and the contrast breaks the garden with the stored judgement; on bands 1 … 4 and the
// first 4 levels of band 5 a brute force over every setting of the turnable lamps (12^turnable) with
// `SpectrumGardenLight.physicalJudge` finds exactly the target and `PuzzleValidator.certify` with
// `SpectrumGardenPuzzle` (uniqueness `.goal`) is valid with shortest == moveCount and one solved state; 0 duplicate
// fingerprints and geometry keys; a quarter-turned, a mirrored, a lamp-gauged, a flower-gauged and a negated copy of a
// catalog level share its geometry key, solve only at their mapped target, pass the authored check on their own and
// are refused `duplicate` once the key is seen (SC-R03G1303-003). The 10 authored recipes are built by 0 repair rounds,
// except authored level 9 (`aimed`, catalog index 80) by exactly 1; the first 2 entries of each band are the authored
// recipes in order with idea and note; no level uses an idea before its band; generated move counts never decrease
// within a band and the band medians of the 18 generated levels rise strictly; palettes and variety values equal
// `LevelVarietyPlanner.planCurriculum` of the compiler's variety specification for the standard seed.
//
// The stored resource (`SpectrumGardenCurriculum.load()`, decoded once per process): its digest equals a pinned
// constant ("RECORD" until the writing run and two host runs agree; the test prints `PROBE curriculum-digest <value>`
// and does not fail while the pin is "RECORD"); each stored band encodes byte for byte equal to the fresh band; the
// stored rejection totals equal the sum of the fresh bands'; the file is the canonical encoding (sorted keys, final
// LF) of what it decodes to. With `VC_WRITE_CURRICULUM` set the full catalog is compiled (`Compiler.compile`, the only
// compilation in that run) and written instead, and every test that needs a fresh band returns at once: the value
// "1" writes the module resource `Core/Resources/SpectrumGardenCurriculum.json` found from this file's `#filePath`,
// any other value is taken as the output path. Another seed changes band 1's first drawn recipe and none of its
// authored levels; seeds 0 and UInt64.max are accepted. Refusals carry "r3-g13.curriculum": manifest, shape and recipe
// refusals in the check order, a band with 1 attempt and an unreachable move range fails with `.exhausted` and no
// partial catalog, stored-form refusals (schema 2, tampered digest, noncanonical or refused level, bad turn or contrast
// row, bad reason text, a target that is not a setting, a witness that does not verify, wrong world, tier or move
// count). Explicit types, plain loops (no nested literals), typed throws through `Result`; no `catch let … as`; no
// wall-clock assertion.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SpectrumGardenCore

@Suite struct SpectrumGardenCurriculumTests {
    typealias Curriculum = SpectrumGardenCurriculum
    typealias Manifest = GardenCurriculumManifest
    typealias Compiler = SpectrumGardenCompiler
    typealias Level = SpectrumGardenLevel
    typealias Entry = GardenCurriculumEntry
    typealias Puzzle = SpectrumGardenPuzzle
    typealias Replay = SpectrumGardenReplay
    typealias Light = SpectrumGardenLight
    typealias Play = SpectrumGardenPlay

    /// The pinned catalog digest ("RECORD" until the writing run and two host runs agree, T-R03G1303-027).
    static let pinnedDigest: String = "5c39fd43567beb60ab77f7eb05e56ae1ee9fccff1dcd888b1d0daa60851aa614"
    /// The 0-based band in which each idea is introduced (spec "Ideas").
    static let introductionBand: [GardenIdea: Int] = [
        .bloom: 0, .wrap: 0, .shared: 1, .stray: 1, .pane: 2, .pinned: 2, .triple: 3, .hub: 3, .aimed: 4, .crowd: 4,
    ]
    /// The authored ideas in written order (spec "Ideas").
    static let authoredIdeas: [GardenIdea] = [
        .bloom, .wrap, .shared, .stray, .pane, .pinned, .triple, .hub, .aimed, .crowd,
    ]
    /// The authored recipe built by one repair round: authored level 9 (`aimed`), 0-based recipe index 8.
    static let aimedRecipe: Int = 8
    /// The standard seed: the archive's first-row seed `0d20d4eac3c6` (clarification 6).
    static let standardSeed: UInt64 = 0x0000_0d20_d4ea_c3c6
    /// The bands checked in full by the brute force: 0 … 3.
    static let bruteForceBands: Int = 4
    /// The levels of band 5 checked by the brute force: its first 4 (checklist CHK014).
    static let bruteForceBandFive: Int = 4
    /// The largest level budget: 60.
    static let budgetCap: Int = 60
    /// The most repair rounds of the shared repair loop: 8.
    static let maxRepairs: Int = 8
    /// The hue ring: 12.
    static let ring: Int = SpectrumGardenLight.domainSize
    /// The output path of the test-only write switch, or nil ("1" names the module resource).
    static let writePath: String? = {
        guard let value = ProcessInfo.processInfo.environment["VC_WRITE_CURRICULUM"], !value.isEmpty else {
            return nil
        }
        if value != "1" { return value }
        let tests: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let resource: URL = tests.deletingLastPathComponent().appendingPathComponent("Core")
            .appendingPathComponent("Resources").appendingPathComponent(Curriculum.resourceName + ".json")
        return resource.path
    }()

    // MARK: Shared work

    /// The stored catalog, decoded once per process.
    static let loaded: Result<Curriculum, GardenCurriculumError> = Result { () throws(GardenCurriculumError) in
        try Curriculum.load()
    }

    /// A band's fresh entries and rejection counts.
    typealias BandPart = (entries: [Entry], rejections: [String: Int])

    /// Band 0 of the standard manifest, compiled once per process.
    static let band0: Result<BandPart, GardenCurriculumError> = timedBand(0)
    /// Band 1 of the standard manifest, compiled once per process.
    static let band1: Result<BandPart, GardenCurriculumError> = timedBand(1)
    /// Band 2 of the standard manifest, compiled once per process.
    static let band2: Result<BandPart, GardenCurriculumError> = timedBand(2)
    /// Band 3 of the standard manifest, compiled once per process.
    static let band3: Result<BandPart, GardenCurriculumError> = timedBand(3)
    /// Band 4 of the standard manifest, compiled once per process.
    static let band4: Result<BandPart, GardenCurriculumError> = timedBand(4)

    /// The shared compilation of `band` (entries and rejection counts).
    static func freshPart(_ band: Int) -> Result<BandPart, GardenCurriculumError> {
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
    static func timedBand(_ band: Int) -> Result<BandPart, GardenCurriculumError> {
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let result: Result<BandPart, GardenCurriculumError> = Result { () throws(GardenCurriculumError) in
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
        let result: Result<Manifest, GardenCurriculumError> = Result { () throws(GardenCurriculumError) in
            try Manifest(id: standard.id, seed: seed, shapes: standard.shapes, authored: standard.authored)
        }
        switch result {
        case .success(let manifest): return manifest
        case .failure: return nil
        }
    }

    // MARK: Helpers

    /// The id of catalog index `index`: "sg-" and index + 1 in three digits.
    static func levelID(_ index: Int) -> String {
        CurriculumText.levelID(prefix: "sg", index: index)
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

    /// The witness stored in `entry`, as `SpectrumGardenReplay.verify` takes it (no certificate).
    static func witness(_ entry: Entry) -> GardenWitness {
        Curriculum.witness(entry)
    }

    /// `value` on the ring of 12.
    static func wrapped(_ value: Int) -> Int {
        (value % ring + ring) % ring
    }

    /// The recipe of `entry`'s level and target with its slack, no idea and no note.
    static func recipe(of entry: Entry) -> GardenRecipe {
        let level: Level = entry.level
        var unmarked: [Int] = []
        for index in 0..<level.flowers.count where !level.pattern.contains(level.flowers[index]) {
            unmarked.append(level.blooms[index])
        }
        return GardenRecipe(rows: level.rows, columns: level.columns, lamps: level.lamps, flowers: level.flowers,
                            pinned: level.pinned, panes: level.panes, target: entry.target, unmarkedBlooms: unmarked,
                            pattern: level.pattern, start: level.startSetting, slack: slack(of: entry), idea: nil,
                            note: nil)
    }

    /// The hues of `setting` at the turnable lamps of `level`, in `turnableLamps` order (the solver's values).
    static func turnableValues(_ level: Level, _ setting: GardenSetting) -> [Int] {
        var values: [Int] = []
        for lamp in level.turnableLamps {
            if let position = level.lamps.firstIndex(of: lamp), position < setting.hues.count {
                values.append(setting.hues[position])
            }
        }
        return values
    }

    /// The solving count and certificate of `level` from its start (a `solved` or `trivial` witness; 0 and no
    /// certificate for `unsolvable`; an undecided result is recorded as an issue and gives -1).
    static func solveCount(_ level: Level) throws -> (count: Int, certificate: ProductRefutation?) {
        let result: GardenSolverResult = try SpectrumGardenSolver.solve(level, start: nil,
                                                                        budget: Compiler.workBudget)
        switch result {
        case .solved(let found), .trivial(let found):
            return (count: found.solutionCount, certificate: found.certificate)
        case .unsolvable(_, let certificate):
            return (count: 0, certificate: certificate)
        case .undecided(let work):
            Issue.record("\(level.id) undecided after \(work) nodes")
            return (count: -1, certificate: nil)
        }
    }

    /// The flowers whose bloom differs between `before` and `after` (same flowers), in flower order.
    static func changedBlooms(_ before: GardenRecipe, _ after: GardenRecipe) -> [Int] {
        let old: [Int] = before.blooms()
        let new: [Int] = after.blooms()
        var changed: [Int] = []
        for index in 0..<min(before.flowers.count, min(old.count, new.count)) where old[index] != new[index] {
            changed.append(before.flowers[index])
        }
        return changed
    }

    /// `recipe` after the shared repair loop as the compiler runs it on authored recipes (clarify Q5): while the
    /// "sg-key" level has more than one solving setting, aim the first unaimed unmarked flower at the first
    /// certificate solution other than the target (`CurriculumDraw.competitor`, `Compiler.repair`); at most 8 rounds.
    /// Returns the final recipe and the number of rounds made.
    static func repairedRecipe(_ recipe: GardenRecipe) throws -> (recipe: GardenRecipe, rounds: Int) {
        var current: GardenRecipe = recipe
        var aimed: Set<Int> = []
        for round in 0...maxRepairs {
            let level: Level = try Compiler.level(from: current, id: Manifest.keyID, budget: budgetCap)
            let solved: (count: Int, certificate: ProductRefutation?) = try solveCount(level)
            if solved.count == 1 { return (recipe: current, rounds: round) }
            try #require(round < maxRepairs, "still \(solved.count) solutions after \(round) rounds")
            let certificate: ProductRefutation = try #require(solved.certificate, "no certificate")
            let goal: [Int] = turnableValues(level, current.target)
            let values: [Int] = try #require(CurriculumDraw.competitor(goal: goal, solutions: certificate.solutions))
            let competitor: GardenSetting = try #require(Light.setting(level, values: values))
            let next: GardenRecipe = try #require(Compiler.repair(current, competitor: competitor, aimed: aimed),
                                                  "no flower left to aim")
            for flower in changedBlooms(current, next) { aimed.insert(flower) }
            current = next
        }
        return (recipe: current, rounds: maxRepairs + 1)
    }

    /// Every setting of the turnable lamps (odometer order, pinned lamps at their level hue) that the public physical
    /// judgement solves, and the number of settings visited. Cost: one judgement per setting, 12^turnable.
    static func bruteForce(_ level: Level) -> (solutions: [GardenSetting], visited: Int) {
        let count: Int = level.turnableLamps.count
        var values: [Int] = Array(repeating: 0, count: count)
        var found: [GardenSetting] = []
        var visited: Int = 0
        var more: Bool = true
        while more {
            if let setting = Light.setting(level, values: values) {
                visited += 1
                if Light.physicalJudge(level, setting) == .solved { found.append(setting) }
            }
            more = false
            var digit: Int = count - 1
            while digit >= 0 {
                values[digit] += 1
                if values[digit] < ring {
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
    static func refusal(_ body: () throws(GardenCurriculumError) -> Void) -> GardenCurriculumError? {
        let result: Result<Void, GardenCurriculumError> = Result { () throws(GardenCurriculumError) in
            try body()
        }
        switch result {
        case .success: return nil
        case .failure(let error): return error
        }
    }

    /// The manifest of seed 1 with `shapes`, `authored` and `id`, or its refusal.
    static func refusal(shapes: [GardenBandShape], authored: [GardenRecipe],
                        id: String = "spectrum-garden") -> GardenCurriculumError? {
        refusal { () throws(GardenCurriculumError) in
            _ = try Manifest(id: id, seed: 1, shapes: shapes, authored: authored)
        }
    }

    /// `shape` with other values (nil keeps the shape's own).
    static func reshaped(_ shape: GardenBandShape, name: String? = nil, sizes: [GardenBoardSize]? = nil,
                         turnable: ClosedRange<Int>? = nil, pinned: ClosedRange<Int>? = nil,
                         flowers: ClosedRange<Int>? = nil, marked: ClosedRange<Int>? = nil,
                         moves: ClosedRange<Int>? = nil, slack: Int? = nil, ideas: Set<GardenIdea>? = nil,
                         attempts: Int? = nil) -> GardenBandShape {
        GardenBandShape(name: name ?? shape.name, sizes: sizes ?? shape.sizes, turnable: turnable ?? shape.turnable,
                        pinned: pinned ?? shape.pinned, flowers: flowers ?? shape.flowers,
                        marked: marked ?? shape.marked, drawsTransfers: shape.drawsTransfers,
                        moves: moves ?? shape.moves, slack: slack ?? shape.slack, ideas: ideas ?? shape.ideas,
                        attempts: attempts ?? shape.attempts)
    }

    /// `recipe` with other parts (nil keeps the recipe's own).
    static func rebuilt(_ recipe: GardenRecipe, rows: Int? = nil, lamps: [Int]? = nil, pinned: [Int]? = nil,
                        panes: [Int]? = nil, target: GardenSetting? = nil, unmarkedBlooms: [Int]? = nil,
                        start: GardenSetting? = nil, slack: Int? = nil, idea: GardenIdea?? = nil,
                        note: String?? = nil) -> GardenRecipe {
        GardenRecipe(rows: rows ?? recipe.rows, columns: recipe.columns, lamps: lamps ?? recipe.lamps,
                     flowers: recipe.flowers, pinned: pinned ?? recipe.pinned, panes: panes ?? recipe.panes,
                     target: target ?? recipe.target, unmarkedBlooms: unmarkedBlooms ?? recipe.unmarkedBlooms,
                     pattern: recipe.pattern, start: start ?? recipe.start, slack: slack ?? recipe.slack,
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
    static func firstDrawn(_ shape: GardenBandShape, seed: UInt64, index: Int) -> GardenRecipe? {
        let levelSeed: UInt64 = SeedDerivation.derive(seed, index: UInt64(index))
        for attempt in 0..<max(0, shape.attempts) {
            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(levelSeed, index: UInt64(attempt)))
            if case .success(let recipe) = Compiler.generate(shape, random: &random) { return recipe }
        }
        return nil
    }

    // MARK: Exact images (spec clarification "Exact symmetries", research D4)

    /// The panes of `recipe` in `CellGrid.pairs` order.
    static func pairs(of recipe: GardenRecipe) throws -> [CellPair] {
        let grid: CellGrid = try #require(CellGrid(rows: recipe.rows, columns: recipe.columns))
        return grid.pairs(between: Set(recipe.lamps), and: Set(recipe.flowers))
    }

    /// The key "<smaller bed>-<larger bed>" of a pane.
    static func paneKey(_ a: Int, _ b: Int) -> String {
        "\(min(a, b))-\(max(a, b))"
    }

    /// The image of `recipe` under a board map of its own grid (not a transposing one): beds mapped through
    /// `CellGrid.image(of:under:)` and sorted, lamp hues re-listed in the mapped lamp order, transfers moved with their
    /// pane, unmarked blooms re-listed in the mapped flower order; slack kept; no idea, no note.
    static func image(of recipe: GardenRecipe, under symmetry: GridSymmetry) throws -> GardenRecipe {
        let grid: CellGrid = try #require(CellGrid(rows: recipe.rows, columns: recipe.columns))
        var targetAt: [Int: Int] = [:]
        var startAt: [Int: Int] = [:]
        for index in 0..<recipe.lamps.count {
            let moved: Int = try #require(grid.image(of: recipe.lamps[index], under: symmetry))
            targetAt[moved] = recipe.target.hues[index]
            startAt[moved] = recipe.start.hues[index]
        }
        var bloomAt: [Int: Int] = [:]
        var marked: [Int] = []
        var cursor: Int = 0
        for flower in recipe.flowers {
            let moved: Int = try #require(grid.image(of: flower, under: symmetry))
            if recipe.pattern.contains(flower) {
                marked.append(moved)
            } else {
                bloomAt[moved] = recipe.unmarkedBlooms[cursor]
                cursor += 1
            }
        }
        var flowers: [Int] = []
        for flower in recipe.flowers { flowers.append(try #require(grid.image(of: flower, under: symmetry))) }
        flowers.sort()
        marked.sort()
        var pinned: [Int] = []
        for pin in recipe.pinned { pinned.append(try #require(grid.image(of: pin, under: symmetry))) }
        pinned.sort()
        let lamps: [Int] = targetAt.keys.sorted()
        var target: [Int] = []
        var start: [Int] = []
        for lamp in lamps {
            target.append(targetAt[lamp] ?? -1)
            start.append(startAt[lamp] ?? -1)
        }
        var unmarked: [Int] = []
        for flower in flowers where !marked.contains(flower) { unmarked.append(bloomAt[flower] ?? -1) }
        let old: [CellPair] = try pairs(of: recipe)
        var transferAt: [String: Int] = [:]
        for index in 0..<old.count {
            let a: Int = try #require(grid.image(of: old[index].first, under: symmetry))
            let b: Int = try #require(grid.image(of: old[index].second, under: symmetry))
            transferAt[paneKey(a, b)] = recipe.panes[index]
        }
        let new: [CellPair] = grid.pairs(between: Set(lamps), and: Set(flowers))
        var panes: [Int] = []
        for pair in new { panes.append(transferAt[paneKey(pair.first, pair.second)] ?? -1) }
        return GardenRecipe(rows: recipe.rows, columns: recipe.columns, lamps: lamps, flowers: flowers,
                            pinned: pinned, panes: panes, target: GardenSetting(hues: target),
                            unmarkedBlooms: unmarked, pattern: marked, start: GardenSetting(hues: start),
                            slack: recipe.slack, idea: nil, note: nil)
    }

    /// A lamp gauge: the first turnable lamp's target and start hues + `shift`, each of its panes − `shift`.
    static func lampGauged(_ recipe: GardenRecipe, shift: Int) throws -> GardenRecipe {
        var chosen: Int? = nil
        for index in 0..<recipe.lamps.count where chosen == nil && !recipe.pinned.contains(recipe.lamps[index]) {
            chosen = index
        }
        let lampIndex: Int = try #require(chosen, "no turnable lamp")
        let lamp: Int = recipe.lamps[lampIndex]
        var target: [Int] = recipe.target.hues
        var start: [Int] = recipe.start.hues
        target[lampIndex] = wrapped(target[lampIndex] + shift)
        start[lampIndex] = wrapped(start[lampIndex] + shift)
        let all: [CellPair] = try pairs(of: recipe)
        var panes: [Int] = recipe.panes
        for index in 0..<all.count where all[index].first == lamp || all[index].second == lamp {
            panes[index] = wrapped(panes[index] - shift)
        }
        return rebuilt(recipe, panes: panes, target: GardenSetting(hues: target), start: GardenSetting(hues: start),
                       idea: .some(nil), note: .some(nil))
    }

    /// A one-pane flower gauge: the first flower's first pane + `shift` and its bloom + `shift` (a marked flower's
    /// bloom follows the target mix by itself; an unmarked one is shifted in `unmarkedBlooms`).
    static func flowerGauged(_ recipe: GardenRecipe, shift: Int) throws -> GardenRecipe {
        let flower: Int = try #require(recipe.flowers.first)
        let all: [CellPair] = try pairs(of: recipe)
        var paneIndex: Int? = nil
        for index in 0..<all.count where paneIndex == nil && (all[index].first == flower
                                                              || all[index].second == flower) {
            paneIndex = index
        }
        let chosen: Int = try #require(paneIndex, "flower \(flower) has no pane")
        var panes: [Int] = recipe.panes
        panes[chosen] = wrapped(panes[chosen] + shift)
        var blooms: [Int] = recipe.unmarkedBlooms
        if !recipe.pattern.contains(flower) {
            blooms[0] = wrapped(blooms[0] + shift)
        }
        return rebuilt(recipe, panes: panes, unmarkedBlooms: blooms, idea: .some(nil), note: .some(nil))
    }

    /// Global negation: every lamp hue, transfer and bloom h → −h on the ring.
    static func negated(_ recipe: GardenRecipe) -> GardenRecipe {
        var target: [Int] = []
        for hue in recipe.target.hues { target.append(wrapped(-hue)) }
        var start: [Int] = []
        for hue in recipe.start.hues { start.append(wrapped(-hue)) }
        var panes: [Int] = []
        for transfer in recipe.panes { panes.append(wrapped(-transfer)) }
        var blooms: [Int] = []
        for bloom in recipe.unmarkedBlooms { blooms.append(wrapped(-bloom)) }
        return rebuilt(recipe, panes: panes, target: GardenSetting(hues: target), unmarkedBlooms: blooms,
                       start: GardenSetting(hues: start), idea: .some(nil), note: .some(nil))
    }

    /// Whether `twin` passes the authored check with nothing seen and is refused `duplicate` once `key` is seen.
    static func expectRefusedTwin(_ twin: GardenRecipe, key: String, band: Int, label: String) {
        var fresh: Set<String> = []
        let accepted: GardenCurriculumError? = refusal { () throws(GardenCurriculumError) in
            _ = try Compiler.checkAuthored(twin, index: 0, band: band, seen: &fresh)
        }
        #expect(accepted == nil, "\(label): \(String(describing: accepted))")
        var seen: Set<String> = [key]
        let refused: GardenCurriculumError? = refusal { () throws(GardenCurriculumError) in
            _ = try Compiler.checkAuthored(twin, index: 0, band: band, seen: &seen)
        }
        #expect(refused == .recipe(index: 0, reason: "duplicate"), "\(label)")
        #expect(refused?.reasonCode == "r3-g13.curriculum", "\(label)")
    }

    // MARK: Standard manifest

    @Test func standardManifestShape() {
        let standard: Manifest = Manifest.standard
        #expect(standard.id == "spectrum-garden")
        #expect(standard.seed == Self.standardSeed)
        #expect(CurriculumText.seedHex(standard.seed) == "00000d20d4eac3c6")
        #expect(Curriculum.schema == 1)
        #expect(Curriculum.resourceName == "SpectrumGardenCurriculum")
        #expect(Manifest.perBand == 20)
        #expect(Manifest.authoredPerBand == 2)
        #expect(Manifest.bandCount == 5)
        #expect(Manifest.maxNoteLength == 80)
        #expect(Manifest.maxIDLength == 64)
        #expect(standard.shapes.count == 5)
        #expect(standard.authored.count == 10)
        // The spec's band table.
        let names: [String] = ["first-light", "shared-light", "glass-and-pins", "crowded-beds", "full-garden"]
        var sizes: [[GardenBoardSize]] = []
        sizes.append([GardenBoardSize(rows: 3, columns: 3)])
        sizes.append([GardenBoardSize(rows: 3, columns: 4)])
        sizes.append([GardenBoardSize(rows: 4, columns: 4)])
        sizes.append([GardenBoardSize(rows: 4, columns: 5), GardenBoardSize(rows: 5, columns: 5)])
        var largest: [GardenBoardSize] = []
        largest.append(GardenBoardSize(rows: 5, columns: 5))
        largest.append(GardenBoardSize(rows: 5, columns: 6))
        largest.append(GardenBoardSize(rows: 6, columns: 6))
        sizes.append(largest)
        let turnable: [ClosedRange<Int>] = [1...2, 2...3, 3...3, 4...4, 5...5]
        let pinned: [ClosedRange<Int>] = [0...0, 0...0, 1...2, 1...3, 2...4]
        let flowers: [ClosedRange<Int>] = [2...2, 3...4, 4...5, 5...6, 6...8]
        let marked: [ClosedRange<Int>] = [2...2, 2...3, 3...3, 4...4, 5...5]
        let transfers: [Bool] = [false, false, true, true, true]
        let moves: [ClosedRange<Int>] = [2...4, 4...8, 7...11, 10...15, 13...20]
        let slack: [Int] = [4, 4, 3, 3, 2]
        for band in 0..<standard.shapes.count {
            let shape: GardenBandShape = standard.shapes[band]
            #expect(shape.name == names[band], "band \(band)")
            #expect(shape.sizes == sizes[band], "band \(band)")
            #expect(shape.turnable == turnable[band], "band \(band)")
            #expect(shape.pinned == pinned[band], "band \(band)")
            #expect(shape.flowers == flowers[band], "band \(band)")
            #expect(shape.marked == marked[band], "band \(band)")
            #expect(shape.drawsTransfers == transfers[band], "band \(band)")
            #expect(shape.moves == moves[band], "band \(band)")
            #expect(shape.slack == slack[band], "band \(band)")
            #expect(shape.attempts == 2_000, "band \(band)")
            #expect(shape.moves.upperBound + shape.slack <= Self.budgetCap, "band \(band)")
            // A band's generated ideas are those introduced in it or earlier, except `aimed` (spec table "Allowed").
            var expected: Set<GardenIdea> = []
            for (idea, introduced) in Self.introductionBand where introduced <= band && idea != .aimed {
                expected.insert(idea)
            }
            #expect(shape.ideas == expected, "band \(band)")
        }
        var ideas: [GardenIdea?] = []
        for recipe in standard.authored { ideas.append(recipe.idea) }
        let expectedIdeas: [GardenIdea?] = Self.authoredIdeas
        #expect(ideas == expectedIdeas)
        for index in 0..<standard.authored.count {
            let recipe: GardenRecipe = standard.authored[index]
            let note: String = recipe.note ?? ""
            #expect(!note.isEmpty && note.count <= Manifest.maxNoteLength, "\(note)")
            #expect(recipe.lamps == recipe.lamps.sorted(), "authored \(index) lamps not sorted")
            #expect(recipe.flowers == recipe.flowers.sorted(), "authored \(index) flowers not sorted")
            #expect(recipe.pinned == recipe.pinned.sorted(), "authored \(index) pins not sorted")
            #expect(recipe.pattern == recipe.pattern.sorted(), "authored \(index) pattern not sorted")
            #expect(recipe.start != recipe.target, "authored \(index)")
            #expect(recipe.start.hues.count == recipe.lamps.count, "authored \(index)")
            #expect(recipe.target.hues.count == recipe.lamps.count, "authored \(index)")
            #expect((0...10).contains(recipe.slack), "authored \(index)")
        }
    }

    // MARK: Authored recipes and their repair rounds (clarify Q5; T-R03G1303-020)

    /// Each authored recipe needs 0 repair rounds, except authored level 9 (`aimed`), which needs exactly 1: its
    /// pre-repair level has more than one solving setting, one aimed flower changes, and the repaired level is unique.
    @Test(arguments: 0..<10) func authoredRepairRounds(index: Int) throws {
        let recipe: GardenRecipe = Manifest.standard.authored[index]
        #expect(recipe.idea == Self.authoredIdeas[index], "authored \(index)")
        let before: Level = try Compiler.level(from: recipe, id: Manifest.keyID, budget: Self.budgetCap)
        #expect(before.startSetting == recipe.start, "authored \(index)")
        #expect(before.blooms == recipe.blooms(), "authored \(index)")
        let solved: (count: Int, certificate: ProductRefutation?) = try Self.solveCount(before)
        let repaired: (recipe: GardenRecipe, rounds: Int) = try Self.repairedRecipe(recipe)
        print("PROBE curriculum-authored-repair \(index) solutions \(solved.count) rounds \(repaired.rounds)")
        if index == Self.aimedRecipe {
            #expect(solved.count > 1, "authored \(index) is already unique")
            #expect(repaired.rounds == 1, "authored \(index) rounds \(repaired.rounds)")
            #expect(Self.changedBlooms(recipe, repaired.recipe).count == 1, "authored \(index)")
            #expect(repaired.recipe.target == recipe.target, "authored \(index)")
            #expect(repaired.recipe.start == recipe.start, "authored \(index)")
        } else {
            #expect(solved.count == 1, "authored \(index) solutions \(solved.count)")
            #expect(repaired.rounds == 0, "authored \(index) rounds \(repaired.rounds)")
            #expect(repaired.recipe == recipe, "authored \(index)")
        }
    }

    // MARK: Catalog (SC-001; T-R03G1303-011)

    @Test func catalogShapeAndIDs() throws {
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.freshCatalog()
        #expect(catalog.id == "spectrum-garden")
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
            #expect(entry.moveCount == entry.turns.count, "\(entry.level.id)")
            #expect(entry.moveCount >= 1, "\(entry.level.id)")
            #expect(entry.moveCount <= entry.level.budget, "\(entry.level.id)")
            #expect(entry.level.budget <= Self.budgetCap, "\(entry.level.id)")
            #expect(entry.solutionCount == 1, "\(entry.level.id)")
            #expect(!entry.level.certifiedImpossible, "\(entry.level.id)")
            #expect(entry.level.startSetting != entry.target, "\(entry.level.id)")
        }
        #expect(Self.levelID(0) == "sg-001")
        #expect(Self.levelID(99) == "sg-100")
        var rejected: Int = 0
        for (_, count) in catalog.rejections { rejected += count }
        print("PROBE curriculum-rejections \(rejected) \(catalog.rejections)")
    }

    /// SC-R03G1303-001, 002: the solver re-finds the stored witness with one solution and a certificate re-checked to
    /// 1; the witness verifies and its actions (turns, then their own commit) replay through the public play; the
    /// contrast breaks the garden with the stored judgement.
    @Test(arguments: 0..<100) func uniqueCertifiedAnswerAndWitness(index: Int) throws {
        guard Self.compilesBands else { return }
        let entry: Entry = try Self.freshEntry(index)
        let level: Level = entry.level
        let id: String = level.id
        #expect(entry.index == index, "\(id)")

        let result: GardenSolverResult = try SpectrumGardenSolver.solve(level, start: nil,
                                                                        budget: Compiler.workBudget)
        guard case .solved(let solved) = result else {
            Issue.record("\(id) does not solve: \(result)")
            return
        }
        #expect(solved.solutionCount == 1, "\(id)")
        #expect(solved.target == entry.target, "\(id)")
        #expect(solved.moves == entry.turns, "\(id)")
        #expect(solved.work == entry.work, "\(id)")
        #expect(solved.contrast == entry.contrast, "\(id)")
        #expect(!solved.contradictsFlag, "\(id)")
        #expect(solved.changedVariables == Curriculum.changedLamps(level, target: entry.target), "\(id)")
        let certificate: ProductRefutation = try #require(solved.certificate, "\(id) has no certificate")
        #expect(try Replay.verifyCertificate(level, certificate) == 1, "\(id)")

        #expect(Replay.verify(level, witness: Self.witness(entry)), "\(id)")
        let slack: Int = Self.slack(of: entry)
        #expect(level.budget == entry.moveCount + slack, "\(id)")
        #expect(level.budget <= Self.budgetCap, "\(id)")
        if entry.authored {
            #expect((1...56).contains(entry.moveCount), "\(id)")
        } else {
            #expect(Manifest.standard.shapes[entry.band].moves.contains(entry.moveCount), "\(id)")
        }

        // The witness actions (turns, then their own commit) played as listed on the public play.
        var play: Play = Play(level: level)
        let actions: [SpectrumGardenAction] = Replay.actions(for: Self.witness(entry), in: level)
        #expect(actions.count == entry.moveCount + 1, "\(id)")
        for action in actions {
            if case .failure(let rejection) = play.apply(action) {
                Issue.record("\(id) refuses \(action): \(rejection)")
            }
        }
        #expect(play.outcome == .solved, "\(id)")
        #expect(play.setting == entry.target, "\(id)")
        #expect(play.moves == entry.moveCount, "\(id)")

        let contrast: GardenContrast = try #require(entry.contrast, "\(id) has no contrast")
        let moved: GardenSetting = try #require(Puzzle(level: level).apply(contrast.move, to: entry.target), "\(id)")
        let judgement: GardenJudgement = Light.physicalJudge(level, moved)
        #expect(judgement != .solved, "\(id)")
        #expect(judgement == contrast.reason, "\(id)")
    }

    // MARK: Uniqueness (SC-002, SC-003; T-R03G1303-018)

    /// The brute force over every setting of the turnable lamps with the public physical judgement and
    /// `PuzzleValidator.certify` agree with count 1 on every level of bands 1 … 4 and on the first 4 levels of band 5
    /// (catalog indices 0 … 83; at most 248,832 settings each).
    @Test(arguments: 0..<84) func bruteForceAndCertify(index: Int) throws {
        guard Self.compilesBands else { return }
        let entry: Entry = try Self.freshEntry(index)
        let level: Level = entry.level
        let inScope: Bool = entry.band < Self.bruteForceBands
            || index - Self.bandStart(entry.band) < Self.bruteForceBandFive
        #expect(inScope, "\(level.id)")

        let found: (solutions: [GardenSetting], visited: Int) = Self.bruteForce(level)
        let expected: [GardenSetting] = [entry.target]
        #expect(found.solutions == expected, "\(level.id): solving settings \(found.solutions)")
        #expect(found.visited == level.settingCount, "\(level.id)")

        // Every setting lies within 6 turns per turnable lamp, but the search never moves on from the solving
        // setting, so a setting beyond it may need a detour: at most 5 more turns with one lamp (the long way round
        // the ring) and 2 more with several. A depth of 6 per lamp plus 6 reaches the whole space.
        let puzzle: Puzzle = Puzzle(level: level)
        let depth: Int = max(entry.moveCount, 6 * level.turnableLamps.count + 6)
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: depth,
                                                        maxBranching: 2 * level.turnableLamps.count,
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
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.freshCatalog()
        var fingerprints: Set<String> = []
        var keys: Set<String> = []
        var largest: Int = 0
        for entry in catalog.entries {
            fingerprints.insert(entry.level.fingerprint)
            keys.insert(Compiler.geometryKey(entry.level, target: entry.target))
            largest = max(largest, entry.level.settingCount)
        }
        #expect(fingerprints.count == catalog.entries.count)
        #expect(keys.count == catalog.entries.count)
        print("PROBE curriculum-largest-space \(largest)")
    }

    /// SC-R03G1303-003: a quarter-turned, a mirrored, a lamp-gauged, a flower-gauged and a negated copy of the first
    /// generated level of band 3 (4 × 4, so the quarter turn maps the board onto itself) share the level's geometry
    /// key, solve only at their mapped target, pass the authored check on their own and are refused `duplicate` by the
    /// seen check once the key is known. Each copy is checked against the last band, where every idea is taught, so
    /// only the key decides.
    @Test func copiesShareTheKeyAndAreRefused() throws {
        guard Self.compilesBands else { return }
        let entry: Entry = try Self.freshEntry(Self.bandStart(2) + Manifest.authoredPerBand)
        let level: Level = entry.level
        try #require(level.rows == level.columns, "\(level.id) is not square")
        let lastBand: Int = Manifest.bandCount - 1
        let key: String = Compiler.geometryKey(level, target: entry.target)
        let original: GardenRecipe = Self.recipe(of: entry)
        let rebuiltLevel: Level = try Compiler.level(from: original, id: level.id, budget: level.budget)
        #expect(rebuiltLevel == level, "the recipe of \(level.id) does not rebuild it")

        var copies: [(String, GardenRecipe, Bool)] = []
        copies.append(("quarter-turned", try Self.image(of: original, under: .quarterTurn), false))
        copies.append(("mirrored", try Self.image(of: original, under: .mirrorRows), false))
        copies.append(("lamp-gauged", try Self.lampGauged(original, shift: 5), true))
        copies.append(("flower-gauged", try Self.flowerGauged(original, shift: 4), true))
        copies.append(("negated", Self.negated(original), false))

        for (name, twin, changesStart) in copies {
            let label: String = "\(name) copy of \(level.id)"
            let built: Level = try Compiler.level(from: twin, id: level.id, budget: level.budget)
            if built.fingerprint == level.fingerprint { print("PROBE curriculum-twin-self-image \(label)") }
            if changesStart { #expect(built.fingerprint != level.fingerprint, "\(label)") }
            #expect(Compiler.geometryKey(built, target: twin.target) == key, "\(label)")
            #expect(Light.physicalJudge(built, twin.target) == .solved, "\(label)")
            let found: (solutions: [GardenSetting], visited: Int) = Self.bruteForce(built)
            let expected: [GardenSetting] = [twin.target]
            #expect(found.solutions == expected, "\(label)")
            Self.expectRefusedTwin(twin, key: key, band: lastBand, label: label)
        }
    }

    // MARK: Variety (FR-011; T-R03G1303-011)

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

    // MARK: Digest and resource (SC-004; T-R03G1303-014)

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
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.freshCatalog()
        var text: String = catalog.id + "\n"
        for entry in catalog.entries {
            var hues: [String] = []
            for value in entry.target.hues { hues.append(String(value)) }
            text += "\(entry.level.fingerprint) \(entry.moveCount) " + hues.joined(separator: ",") + "\n"
        }
        #expect(catalog.digest == StableHash.sha256Hex(Array(text.utf8)))
        let entry: Entry = try #require(catalog.entries.first)
        let line: String = Curriculum.digestLine(entry)
        #expect(line == entry.level.fingerprint + " " + String(entry.moveCount) + " " + entry.target.line)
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
        #expect(!text.contains("\r"))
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
        let shape: GardenBandShape = standard.shapes[band]
        let first: GardenRecipe? = Self.firstDrawn(shape, seed: standard.seed, index: index)
        let second: GardenRecipe? = Self.firstDrawn(shape, seed: other.seed, index: index)
        #expect(first != nil && second != nil, "band \(band)")
        #expect(first != second, "band \(band): another seed draws the same first recipe")
        for position in 0..<Manifest.authoredPerBand {
            let catalogIndex: Int = Self.bandStart(band) + position
            let mine: GardenRecipe = standard.authored[band * Manifest.authoredPerBand + position]
            let theirs: GardenRecipe = other.authored[band * Manifest.authoredPerBand + position]
            let id: String = Self.levelID(catalogIndex)
            let built: Level = try Compiler.level(from: mine, id: id, budget: Self.budgetCap)
            let rebuilt: Level = try Compiler.level(from: theirs, id: id, budget: Self.budgetCap)
            #expect(rebuilt == built, "\(id)")
        }
    }

    // MARK: Teaching (SC-005, SC-006; T-R03G1303-020)

    @Test func authoredLevelsOpenEachBand() throws {
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.freshCatalog()
        let authored: [GardenRecipe] = Manifest.standard.authored
        for band in 0..<Manifest.bandCount {
            for position in 0..<Manifest.perBand {
                let entry: Entry = catalog.entries[Self.bandStart(band) + position]
                guard position < Manifest.authoredPerBand else {
                    #expect(entry.idea == nil && entry.note == nil, "\(entry.level.id)")
                    #expect(!entry.authored, "\(entry.level.id)")
                    continue
                }
                let recipeIndex: Int = band * Manifest.authoredPerBand + position
                let recipe: GardenRecipe = authored[recipeIndex]
                #expect(entry.authored, "\(entry.level.id)")
                #expect(entry.idea != nil && entry.idea == recipe.idea, "\(entry.level.id)")
                #expect(entry.note != nil && entry.note == recipe.note, "\(entry.level.id)")
                let note: String = entry.note ?? ""
                #expect(!note.isEmpty && note.count <= Manifest.maxNoteLength, "\(entry.level.id)")
                // The catalog level is the recipe after its repair rounds (1 for `aimed`, 0 otherwise).
                let built: GardenRecipe = try Self.repairedRecipe(recipe).recipe
                let rebuilt: Level = try Compiler.level(from: built, id: entry.level.id, budget: entry.level.budget)
                #expect(rebuilt == entry.level, "\(entry.level.id)")
                #expect((recipeIndex == Self.aimedRecipe) == (built != recipe), "\(entry.level.id)")
                #expect(entry.target == recipe.target, "\(entry.level.id)")
                #expect(entry.level.startSetting == recipe.start, "\(entry.level.id)")
                #expect(entry.level.budget == entry.moveCount + recipe.slack, "\(entry.level.id)")
            }
        }
    }

    @Test func noIdeaBeforeItsIntroduction() throws {
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.freshCatalog()
        for index in 0..<Self.authoredIdeas.count {
            let catalogIndex: Int = Self.bandStart(index / Manifest.authoredPerBand) + index % Manifest.authoredPerBand
            #expect(catalog.entries[catalogIndex].idea == Self.authoredIdeas[index], "authored \(index)")
        }
        let aimedIndex: Int = Self.bandStart(Self.aimedRecipe / Manifest.authoredPerBand)
            + Self.aimedRecipe % Manifest.authoredPerBand
        var counts: [GardenIdea: Int] = [:]
        for entry in catalog.entries {
            let repaired: Bool = entry.index == aimedIndex
            let used: Set<GardenIdea> = Compiler.ideas(entry.level, witness: Self.witness(entry), repaired: repaired)
            #expect(used.contains(.bloom), "\(entry.level.id)")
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
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.freshCatalog()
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
            let shape: GardenBandShape = Manifest.standard.shapes[band]
            for value in moves { #expect(shape.moves.contains(value), "band \(band) moves \(value)") }
            medians.append(Self.median(moves))
        }
        print("PROBE curriculum-band-medians \(medians)")
        for band in 1..<medians.count {
            #expect(medians[band - 1] < medians[band], "medians \(medians)")
        }
    }

    // MARK: Refusals and exhaustion (SC-007; T-R03G1303-022)

    /// A copy of `recipe` whose pinned lamp at `pinIndex` (an index into `recipe.lamps`) has another target hue while
    /// the level still builds and the new target still solves, so that only the pin rule refuses it; nil when no hue
    /// qualifies.
    static func pinBroken(_ recipe: GardenRecipe, lampIndex: Int) -> GardenRecipe? {
        for shift in 1..<ring {
            var hues: [Int] = recipe.target.hues
            hues[lampIndex] = wrapped(hues[lampIndex] + shift)
            let candidate: GardenRecipe = rebuilt(recipe, target: GardenSetting(hues: hues))
            let level: Level
            do throws(SpectrumGardenError) {
                level = try Compiler.level(from: candidate, id: Manifest.keyID, budget: budgetCap)
            } catch {
                continue
            }
            if Light.physicalJudge(level, candidate.target) == .solved { return candidate }
        }
        return nil
    }

    @Test func manifestRefusalsCarryTheReasonCode() throws {
        let standard: Manifest = Manifest.standard
        let shapes: [GardenBandShape] = standard.shapes
        let authored: [GardenRecipe] = standard.authored
        var shapes4: [GardenBandShape] = shapes
        shapes4.removeLast()
        var authored9: [GardenRecipe] = authored
        authored9.removeLast()

        // Shape refusals, one per field and bound, in the check order.
        var shapeCases: [(Int, GardenBandShape, String)] = []
        shapeCases.append((0, Self.reshaped(shapes[0], name: ""), "name"))
        shapeCases.append((0, Self.reshaped(shapes[0], name: String(repeating: "b", count: 33)), "name"))
        shapeCases.append((0, Self.reshaped(shapes[0], sizes: []), "sizes"))
        var fiveSizes: [GardenBoardSize] = []
        for side in 2...6 { fiveSizes.append(GardenBoardSize(rows: side, columns: side)) }
        shapeCases.append((0, Self.reshaped(shapes[0], sizes: fiveSizes), "sizes"))
        shapeCases.append((1, Self.reshaped(shapes[1], sizes: [GardenBoardSize(rows: 7, columns: 3)]), "sizes"))
        shapeCases.append((1, Self.reshaped(shapes[1], sizes: [GardenBoardSize(rows: 3, columns: 1)]), "sizes"))
        shapeCases.append((1, Self.reshaped(shapes[1], turnable: 0...2), "turnable"))
        shapeCases.append((4, Self.reshaped(shapes[4], turnable: 4...6), "turnable"))
        shapeCases.append((2, Self.reshaped(shapes[2], pinned: -1...2), "pinned"))
        shapeCases.append((2, Self.reshaped(shapes[2], pinned: 1...31), "pinned"))
        shapeCases.append((2, Self.reshaped(shapes[2], flowers: 0...5), "flowers"))
        shapeCases.append((2, Self.reshaped(shapes[2], flowers: 4...31), "flowers"))
        shapeCases.append((3, Self.reshaped(shapes[3], marked: 0...4), "marked"))
        shapeCases.append((3, Self.reshaped(shapes[3], marked: 4...31), "marked"))
        shapeCases.append((3, Self.reshaped(shapes[3], moves: 0...3), "moves"))
        shapeCases.append((3, Self.reshaped(shapes[3], moves: 10...57), "moves"))
        shapeCases.append((4, Self.reshaped(shapes[4], slack: 11), "slack"))
        shapeCases.append((4, Self.reshaped(shapes[4], slack: -1), "slack"))
        shapeCases.append((0, Self.reshaped(shapes[0], attempts: 0), "attempts"))
        shapeCases.append((4, Self.reshaped(shapes[4], attempts: 10_001), "attempts"))

        // Recipe refusals on agent E's recipes; only rules the recipes must follow are assumed (authored 0 is a 3 × 3
        // garden whose bed 8 is soil away from every flower; authored 3 has an unmarked flower; authored 4 a pin).
        var recipeCases: [(Int, GardenRecipe, String)] = []
        recipeCases.append((0, Self.rebuilt(authored[0], rows: 7), "r3-g13.size"))
        // An extra lamp at bed 8 (3 × 3) with no flower neighbour: the level refuses it as isolated.
        var isolatedLamps: [Int] = authored[0].lamps
        isolatedLamps.append(8)
        var isolatedTarget: [Int] = authored[0].target.hues
        isolatedTarget.append(0)
        var isolatedStart: [Int] = authored[0].start.hues
        isolatedStart.append(0)
        recipeCases.append((0, Self.rebuilt(authored[0], lamps: isolatedLamps,
                                            target: GardenSetting(hues: isolatedTarget),
                                            start: GardenSetting(hues: isolatedStart)), "r3-g13.isolated"))
        var shortPanes: [Int] = authored[1].panes
        shortPanes.removeLast()
        recipeCases.append((1, Self.rebuilt(authored[1], panes: shortPanes), "r3-g13.pane"))
        // A target of one hue too many, and one outside 0 … 11 (both build: the blooms read only the lamps' hues).
        var longer: [Int] = authored[2].target.hues
        longer.append(0)
        recipeCases.append((2, Self.rebuilt(authored[2], target: GardenSetting(hues: longer)), "target"))
        // An unmarked bloom equal to its target mix: the flower strays at the target, so the target fails first.
        let strayLevel: Level = try Compiler.level(from: authored[3], id: Manifest.keyID, budget: Self.budgetCap)
        var firstUnmarked: Int? = nil
        for flower in strayLevel.flowers where firstUnmarked == nil && !strayLevel.pattern.contains(flower) {
            firstUnmarked = flower
        }
        let strayFlower: Int = try #require(firstUnmarked, "authored 3 has no unmarked flower")
        let strayMix: Int = try #require(Light.mix(strayLevel, authored[3].target, flower: strayFlower))
        var strayBlooms: [Int] = authored[3].unmarkedBlooms
        strayBlooms[0] = strayMix
        recipeCases.append((3, Self.rebuilt(authored[3], unmarkedBlooms: strayBlooms), "target"))
        // A pinned lamp whose target hue differs from its start hue.
        let pinLamp: Int = try #require(authored[4].pinned.first, "authored 4 has no pinned lamp")
        let pinIndex: Int = try #require(authored[4].lamps.firstIndex(of: pinLamp))
        let unpinned: GardenRecipe = try #require(Self.pinBroken(authored[4], lampIndex: pinIndex))
        recipeCases.append((4, unpinned, "pinned"))
        // A start equal to the target solves, which the level itself refuses before the "start" check.
        recipeCases.append((5, Self.rebuilt(authored[5], start: authored[5].target), "r3-g13.startSolved"))
        recipeCases.append((6, Self.rebuilt(authored[6], slack: 11), "slack"))
        recipeCases.append((6, Self.rebuilt(authored[6], slack: -1), "slack"))
        let missingIdea: GardenIdea? = nil
        recipeCases.append((7, Self.rebuilt(authored[7], idea: .some(missingIdea)), "idea"))
        let tooLong: String? = String(repeating: "n", count: 81)
        recipeCases.append((8, Self.rebuilt(authored[8], note: .some(tooLong)), "note"))
        let empty: String? = ""
        recipeCases.append((9, Self.rebuilt(authored[9], note: .some(empty)), "note"))
        let missingNote: String? = nil
        recipeCases.append((0, Self.rebuilt(authored[0], note: .some(missingNote)), "note"))

        var cases: [(GardenCurriculumError?, GardenCurriculumError)] = []
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: "Spectrum_Garden"), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: ""), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: String(repeating: "g", count: 65)),
                      .manifest("id")))
        cases.append((Self.refusal(shapes: shapes4, authored: authored), .manifest("shapes")))
        cases.append((Self.refusal(shapes: shapes, authored: authored9), .manifest("authored")))
        for (band, shape, reason) in shapeCases {
            var list: [GardenBandShape] = shapes
            list[band] = shape
            cases.append((Self.refusal(shapes: list, authored: authored), .shape(band: band, reason: reason)))
        }
        for (index, recipe, reason) in recipeCases {
            var list: [GardenRecipe] = authored
            list[index] = recipe
            cases.append((Self.refusal(shapes: shapes, authored: list), .recipe(index: index, reason: reason)))
        }
        // The id is checked before the shapes, the shape count before the recipe count, the shapes before the
        // recipes, an earlier band before a later one, an earlier recipe before a later one.
        var both: [GardenBandShape] = shapes
        both[4] = Self.reshaped(shapes[4], slack: 11)
        var bothRecipes: [GardenRecipe] = authored
        bothRecipes[0] = Self.rebuilt(authored[0], slack: 11)
        bothRecipes[9] = Self.rebuilt(authored[9], rows: 7)
        cases.append((Self.refusal(shapes: both, authored: bothRecipes, id: "Garden"), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes4, authored: authored9), .manifest("shapes")))
        cases.append((Self.refusal(shapes: both, authored: bothRecipes), .shape(band: 4, reason: "slack")))
        both[1] = Self.reshaped(shapes[1], attempts: 10_001)
        cases.append((Self.refusal(shapes: both, authored: bothRecipes), .shape(band: 1, reason: "attempts")))
        cases.append((Self.refusal(shapes: shapes, authored: bothRecipes), .recipe(index: 0, reason: "slack")))
        // Within one shape the earlier field is named first (moves before slack before attempts).
        let many: GardenBandShape = Self.reshaped(shapes[2], moves: 0...3, slack: 11, attempts: 10_001)
        var manyList: [GardenBandShape] = shapes
        manyList[2] = many
        cases.append((Self.refusal(shapes: manyList, authored: authored), .shape(band: 2, reason: "moves")))
        // Within one recipe the level rules come first (a refused level before a bad slack and note).
        var worst: [GardenRecipe] = authored
        worst[3] = Self.rebuilt(authored[3], rows: 7, slack: 11, note: .some(tooLong))
        cases.append((Self.refusal(shapes: shapes, authored: worst), .recipe(index: 3, reason: "r3-g13.size")))

        #expect(cases.count >= 6)
        for (found, expected) in cases {
            #expect(found == expected)
            #expect(found?.reasonCode == "r3-g13.curriculum")
        }
        #expect(Self.refusal(shapes: shapes, authored: authored) == nil)
        #expect(Self.refusal(shapes: shapes, authored: authored, id: String(repeating: "g", count: 64)) == nil)
    }

    @Test func oneAttemptBandIsExhausted() throws {
        let standard: Manifest = Manifest.standard
        var shapes: [GardenBandShape] = standard.shapes
        // At most 2 turnable lamps at most 6 turns from the target each: no start lies 40 … 50 turns away.
        shapes[0] = Self.reshaped(shapes[0], moves: 40...50, attempts: 1)
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: shapes,
                                              authored: standard.authored)
        let found: GardenCurriculumError? = Self.refusal { () throws(GardenCurriculumError) in
            _ = try Compiler.compileBand(manifest, band: 0)
        }
        #expect(found?.reasonCode == "r3-g13.curriculum")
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
        let whole: GardenCurriculumError? = Self.refusal { () throws(GardenCurriculumError) in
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
        var inputs: [(Data, GardenCurriculumError)] = []
        inputs.append((schemaTwo, .schema(2)))
        inputs.append((tampered, .digest))
        inputs.append((shortSeed, .resource))
        inputs.append((upperSeed, .resource))
        inputs.append((malformed, .resource))
        inputs.append((placeholder, .resource))
        for (data, expected) in inputs {
            let found: GardenCurriculumError? = Self.refusal { () throws(GardenCurriculumError) in
                _ = try Curriculum.decode(data)
            }
            #expect(found == expected)
            #expect(found?.reasonCode == "r3-g13.curriculum")
        }
        let accepted: GardenCurriculumError? = Self.refusal { () throws(GardenCurriculumError) in
            _ = try Curriculum.decode(empty.encoded())
        }
        #expect(accepted == nil)
    }

    /// The stored row text `["<lamp id>",<direction>]` of `turn` on `level`.
    static func rowText(_ turn: DialTurn, level: Level) throws -> String {
        let lamp: String = try #require(Light.bedID(level, bed: turn.control))
        return "[\"\(lamp)\",\(turn.direction)]"
    }

    /// A stored entry whose level is noncanonical or out of range, whose turn or contrast row names no turnable lamp
    /// of the level, has a direction other than ±1 or is malformed, whose move count, contrast text, idea, target,
    /// world or tier is wrong, or whose witness does not verify is refused as `resource`; a tampered digest as
    /// `digest`. The entry is the first of the fresh band 0 (an authored level with idea, note and contrast).
    @Test func malformedStoredEntriesAreRefused() throws {
        guard Self.compilesBands else { return }
        let entry: Entry = try Self.freshEntry(0)
        let level: Level = entry.level
        let single: Curriculum = Curriculum(id: Manifest.standard.id, seed: Manifest.standard.seed, entries: [entry],
                                            rejections: [:])
        let text: String = String(decoding: single.encoded(), as: UTF8.self)
        var bad: [String] = []

        // Turn rows: a direction of 2, 0 or −2, a flower, soil or off-garden id, a noncanonical id, 1 or 3 values, a
        // number for the id.
        let turn: DialTurn = try #require(entry.turns.first)
        let row: String = "\"turns\":[" + (try Self.rowText(turn, level: level))
        #expect(text.contains(row))
        let lamp: String = try #require(Light.bedID(level, bed: turn.control))
        let firstFlower: Int = try #require(level.flowers.first)
        let flower: String = try #require(Light.bedID(level, bed: firstFlower))
        let directions: [Int] = [2, 0, -2]
        for direction in directions {
            bad.append(text.replacingOccurrences(of: row, with: "\"turns\":[[\"\(lamp)\",\(direction)]"))
        }
        bad.append(text.replacingOccurrences(of: row, with: "\"turns\":[[\"\(flower)\",\(turn.direction)]"))
        bad.append(text.replacingOccurrences(of: row, with: "\"turns\":[[\"r9c9\",\(turn.direction)]"))
        bad.append(text.replacingOccurrences(of: row, with: "\"turns\":[[\"r0\(lamp.dropFirst())\","
                                                + "\(turn.direction)]"))
        bad.append(text.replacingOccurrences(of: row, with: "\"turns\":[[\"\(lamp)\"]"))
        bad.append(text.replacingOccurrences(of: row, with: "\"turns\":[[\"\(lamp)\",\(turn.direction),1]"))
        bad.append(text.replacingOccurrences(of: row, with: "\"turns\":[[\(turn.control),\(turn.direction)]"))
        var soil: Int? = nil
        for bed in 0..<(level.rows * level.columns) where soil == nil && !level.lamps.contains(bed)
            && !level.flowers.contains(bed) {
            soil = bed
        }
        if let soil, let soilID = Light.bedID(level, bed: soil) {
            bad.append(text.replacingOccurrences(of: row, with: "\"turns\":[[\"\(soilID)\",\(turn.direction)]"))
        }

        let count: String = "\"moveCount\":\(entry.moveCount),"
        #expect(text.contains(count))
        bad.append(text.replacingOccurrences(of: count, with: "\"moveCount\":\(entry.moveCount + 1),"))

        let idea: String = "\"idea\":\"" + (entry.idea?.rawValue ?? "") + "\""
        #expect(text.contains(idea))
        bad.append(text.replacingOccurrences(of: idea, with: "\"idea\":\"spirals\""))

        // Contrast: a reason text other than the judgement the level gives, and a turn row it does not allow.
        let contrast: GardenContrast = try #require(entry.contrast)
        let reason: String = "\"reason\":\"" + contrast.reason.canonicalText + "\""
        #expect(text.contains(reason))
        bad.append(text.replacingOccurrences(of: reason, with: "\"reason\":\"solved\""))
        bad.append(text.replacingOccurrences(of: reason, with: "\"reason\":\"impossible\""))
        bad.append(text.replacingOccurrences(of: reason, with: "\"reason\":\"mismatched:99:\""))
        bad.append(text.replacingOccurrences(of: reason, with: "\"reason\":\""
                                                + contrast.reason.canonicalText + " \""))
        let contrastRow: String = "\"turn\":" + (try Self.rowText(contrast.move, level: level))
        #expect(text.contains(contrastRow))
        let contrastLamp: String = try #require(Light.bedID(level, bed: contrast.move.control))
        bad.append(text.replacingOccurrences(of: contrastRow, with: "\"turn\":[\"\(contrastLamp)\",2]"))
        bad.append(text.replacingOccurrences(of: contrastRow, with: "\"turn\":[\"\(flower)\","
                                                + "\(contrast.move.direction)]"))
        bad.append(text.replacingOccurrences(of: contrastRow, with: "\"turn\":[\"\(contrastLamp)\"]"))

        // Target: the start (a setting that does not solve, so the witness does not verify), a hue too many and a
        // hue outside 0 … 11.
        let target: String = "\"target\":[" + CurriculumText.joined(entry.target.hues) + "],"
        #expect(text.contains(target))
        bad.append(text.replacingOccurrences(of: target, with: "\"target\":["
                                                + CurriculumText.joined(level.lampHues) + "],"))
        bad.append(text.replacingOccurrences(of: target, with: "\"target\":["
                                                + CurriculumText.joined(entry.target.hues) + ",0],"))
        var outside: [Int] = entry.target.hues
        outside[0] += Self.ring
        bad.append(text.replacingOccurrences(of: target, with: "\"target\":["
                                                + CurriculumText.joined(outside) + "],"))

        // World and tier: the world is the entry's last key, the tier sits before `turns`.
        let world: String = "\"world\":\(entry.world)}"
        #expect(text.contains(world))
        bad.append(text.replacingOccurrences(of: world, with: "\"world\":\(entry.world + 1)}"))
        let tier: String = "\"tier\":\(entry.tier),"
        #expect(text.contains(tier))
        bad.append(text.replacingOccurrences(of: tier, with: "\"tier\":\(entry.tier + 1),"))

        // A level object with an unknown key re-encodes to bytes the level decoder calls noncanonical.
        let levelStart: String = "\"level\":{\"blooms\":["
        #expect(text.contains(levelStart))
        bad.append(text.replacingOccurrences(of: levelStart, with: "\"level\":{\"aaa\":0,\"blooms\":["))
        // A budget of 0 is refused by the level rules; a budget below the move count makes the play refuse a turn,
        // so the witness does not verify.
        let budget: String = "\"budget\":\(level.budget),"
        #expect(text.contains(budget))
        bad.append(text.replacingOccurrences(of: budget, with: "\"budget\":0,"))
        if entry.moveCount >= 2 {
            bad.append(text.replacingOccurrences(of: budget, with: "\"budget\":\(entry.moveCount - 1),"))
        }

        for corrupted in bad {
            #expect(corrupted != text)
            // The entry checks run before the digest check, so each corruption is refused as `resource`.
            let found: GardenCurriculumError? = Self.refusal { () throws(GardenCurriculumError) in
                _ = try Curriculum.decode(Data(corrupted.utf8))
            }
            #expect(found == .resource, "\(String(describing: found))")
            #expect(found?.reasonCode == "r3-g13.curriculum")
        }
        let zeros: String = String(repeating: "0", count: 64)
        let tampered: String = text.replacingOccurrences(of: single.digest, with: zeros)
        let digestRefusal: GardenCurriculumError? = Self.refusal { () throws(GardenCurriculumError) in
            _ = try Curriculum.decode(Data(tampered.utf8))
        }
        #expect(digestRefusal == .digest)
        let intact: GardenCurriculumError? = Self.refusal { () throws(GardenCurriculumError) in
            _ = try Curriculum.decode(Data(text.utf8))
        }
        #expect(intact == nil)
    }

    /// The stored-text helpers on the shared fixture r03-g13-fx-small (lamps r0c0, r0c2, r1c1, r2c0, r2c2; r1c1 and
    /// r2c2 pinned): rows parse only as a turnable lamp's canonical id with direction ±1; a contrast reason must be the
    /// failing judgement the level gives.
    @Test func storedTextRoundTrips() throws {
        let level: Level = try GardenFixtures.fxSmall()
        #expect(Curriculum.turn(id: "r0c0", direction: 1, level: level) == DialTurn(control: 0, direction: 1))
        #expect(Curriculum.turn(id: "r0c2", direction: -1, level: level) == DialTurn(control: 2, direction: -1))
        #expect(Curriculum.turn(id: "r2c0", direction: 1, level: level) == DialTurn(control: 6, direction: 1))
        var refused: [(String, Int)] = []
        refused.append(("r1c1", 1))
        refused.append(("r2c2", -1))
        refused.append(("r0c1", 1))
        refused.append(("r3c0", 1))
        refused.append(("r00c0", 1))
        refused.append(("R0c0", 1))
        refused.append(("r0c", 1))
        refused.append(("r-0c0", 1))
        refused.append(("", 1))
        refused.append(("r0c0 ", 1))
        refused.append(("r0c0", 0))
        refused.append(("r0c0", 2))
        refused.append(("r0c0", -2))
        for (id, direction) in refused {
            #expect(Curriculum.turn(id: id, direction: direction, level: level) == nil, "\(id) \(direction)")
        }
        // Rows round trip through the stored form.
        let up: DialTurn = try #require(DialTurn(control: 2, direction: -1))
        let stored: Curriculum.StoredTurn = Curriculum.StoredTurn(up, level: level)
        let bytes: Data = try CanonicalJSON.data(stored)
        #expect(String(decoding: bytes, as: UTF8.self) == "[\"r0c2\",-1]\n")
        let back: Curriculum.StoredTurn = try JSONDecoder().decode(Curriculum.StoredTurn.self, from: bytes)
        #expect(back.value(level: level) == up)

        let target: GardenSetting = GardenFixtures.fxSolution
        #expect(Light.physicalJudge(level, target) == .solved)
        let turn: DialTurn = try #require(DialTurn(control: 0, direction: 1))
        let moved: GardenSetting = try #require(Light.turned(level, target, turn))
        let judgement: GardenJudgement = Light.physicalJudge(level, moved)
        #expect(judgement != .solved)
        let text: String = judgement.canonicalText
        let found: GardenContrast? = Curriculum.contrast(turn: turn, reason: text, target: target, level: level)
        #expect(found == GardenContrast(move: turn, reason: judgement))
        var reasons: [String] = ["", "solved", "impossible", "mismatched", "mismatched:99:", text + " ", " " + text]
        reasons.append(text.uppercased())
        for reason in reasons {
            #expect(Curriculum.contrast(turn: turn, reason: reason, target: target, level: level) == nil, "\(reason)")
        }
        // A turn the light refuses at the target (a pinned lamp, a flower).
        let pinnedTurn: DialTurn = try #require(DialTurn(control: 4, direction: 1))
        #expect(Curriculum.contrast(turn: pinnedTurn, reason: text, target: target, level: level) == nil)
        let flowerTurn: DialTurn = try #require(DialTurn(control: 1, direction: 1))
        #expect(Curriculum.contrast(turn: flowerTurn, reason: text, target: target, level: level) == nil)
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
            let decoded: Result<Curriculum, GardenCurriculumError> = Result { () throws(GardenCurriculumError) in
                try Curriculum.decode(catalog.encoded())
            }
            #expect((try? decoded.get()) == catalog)
        }
    }

    /// `GardenRecipe.blooms()`: marked flowers take the target mix (lamp hue + transfer summed on the ring), unmarked
    /// ones their stored bloom in order; a wrong unmarked count changes the list length.
    @Test func recipeBloomsFollowTheTarget() throws {
        // 3 × 3, lamps 0 and 4, flowers 1, 3 (both lit by both lamps) and 5 (lit by lamp 4); pattern 1 and 5. Panes
        // in pair order 0–1, 0–3, 1–4, 3–4, 4–5 with transfers 1 … 5. At target 7, 9 the mixes are 8, 10 and 2.
        let recipe: GardenRecipe = GardenRecipe(
            rows: 3, columns: 3, lamps: [0, 4], flowers: [1, 3, 5], pinned: [], panes: [1, 2, 3, 4, 5],
            target: GardenSetting(hues: [7, 9]), unmarkedBlooms: [6], pattern: [1, 5],
            start: GardenSetting(hues: [0, 0]), slack: 2, idea: nil, note: nil)
        let pairs: [CellPair] = try Self.pairs(of: recipe)
        var expectedPairs: [CellPair] = []
        expectedPairs.append(CellPair(first: 0, second: 1))
        expectedPairs.append(CellPair(first: 0, second: 3))
        expectedPairs.append(CellPair(first: 1, second: 4))
        expectedPairs.append(CellPair(first: 3, second: 4))
        expectedPairs.append(CellPair(first: 4, second: 5))
        #expect(pairs == expectedPairs)
        let expected: [Int] = [8, 6, 2]
        #expect(recipe.blooms() == expected)
        let level: Level = try Compiler.level(from: recipe, id: "sg-blooms", budget: 10)
        #expect(level.blooms == expected)
        #expect(Light.physicalJudge(level, recipe.target) == .solved)
        #expect(Light.mix(level, recipe.target, flower: 3) == 10)
        let fewer: GardenRecipe = Self.rebuilt(recipe, unmarkedBlooms: [])
        #expect(fewer.blooms() == [8, 2])
        let more: GardenRecipe = Self.rebuilt(recipe, unmarkedBlooms: [6, 7])
        #expect(more.blooms() == [8, 6, 2, 7])
        // The target is not read when the level is built: another target gives other marked blooms only.
        let other: GardenRecipe = Self.rebuilt(recipe, target: GardenSetting(hues: [0, 0]))
        #expect(other.blooms() == [4, 6, 5])
    }
}
