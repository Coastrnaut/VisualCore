// ColorVaultsCurriculumTests — feature R03-G16-03 T-R03G1603-006, 009, 013, 014, 018 (agent B)
// (FR-R03G1603-001 … 012; SC-R03G1603-001 … 007; spec clarifications and clarify Q2 … Q5; research D5, D6;
// contracts/curriculum.md). The catalog under test is the bundled resource (`ColorVaultsCurriculum.load()`, decoded
// once per process): 100 entries, 20 per band in band order, ids cv-001 … cv-100, world index / 10 + 1 and tier =
// world; every witness verifies with `ColorVaultsReplay.verify` and its actions (`ColorVaultsReplay.actions(for:in:)`:
// the turns `.turn(gate:direction:tick:)`, then `.commit(tick:)`) played through `ColorVaultsPlay.apply(_:)` leave it
// solved at the target with moveCount = turns.count ≤ budget = moveCount + slack ≤ 60; palettes and variety equal the
// compiler's `LevelVarietyPlanner` plan for the standard seed.
//
// Recompilation (research D6): every band is compiled once per process (a shared static per band,
// `Compiler.compileBand`; `PROBE curriculum-compile-seconds <s> band <b>`, no time assertion), one parameterized case
// per band, and each encodes byte for byte equal to the stored band. One fixed generated slot per band (2, 7, 11, 15,
// 19) also runs `Compiler.compileSlot` with the seen set the filler would hold at that slot — the geometry keys and
// "cv-key" fingerprints (`Compiler.seenKeys(of:)`) of the band's 2 authored levels and of the stored generated entries
// of earlier slots — and requires the stored entry of that slot field by field (see `differences`).
//
// Uniqueness (one case per band): the solver re-finds the stored witness with exactly one solving setting and a
// certificate that `ColorVaultsReplay.verifyCertificate` re-checks to 1, a contrast, moves in the band's range
// (authored: 1 … 24); the screen and the twin test find nothing and `Compiler.shown` equals the field; the brute force
// `VaultSolverFixtures.brute` (the independent plain judgement `VaultFixtures.plainJudge` over at most 1,728 settings)
// finds exactly the stored target, which `physicalJudge` solves, and `PuzzleValidator.certify` (uniqueness `.goal`,
// `FairnessBudget(maxLength: 24)`) is valid with one solved state and shortest = moveCount; 100 distinct "cv-key"
// fingerprints, level fingerprints and geometry keys. Authored 6 and its hue-rotated, hue-reflected, relabelled and
// all-three copies (the recipes of the lead's model, `cx.json`) share one geometry key, have five "cv-key"
// fingerprints, 1 solution and 8 moves each; with a seen set holding authored 6's keys `Compiler.checkAuthored` refuses
// the hue-rotated and hue-reflected copies `duplicate` and the relabelled and all-three copies `untaught` (the idea
// gate comes first, amendment I1), their geometry key held (SC-R03G1603-003).
//
// Teaching: the first 2 entries of each band are the authored recipes in order with idea and note, moves 3, 4, 5, 5,
// 9, 8, 11, 8, 12, 14, budgets 7, 8, 9, 9, 12, 11, 14, 11, 14, 16, work 13 ×4, 25 ×4, 37 ×2, certificates 12 ×4,
// 23 ×4, 34 ×2, 0 repairs, slot = position, attempt 0 and the contrasts of the spec's "Authored recipes" table; no
// level uses an idea before its band; generated move counts never decrease within a band and the medians of the 18
// generated levels rise strictly.
//
// Resource: its digest equals a pinned constant ("RECORD" until the writing run and two host runs agree; the test
// prints `PROBE curriculum-digest <value>` and does not fail while the pin is "RECORD", never through
// `VaultFixtures.checkPin`); the 10 authored digest lines equal the model's; the file is the canonical encoding of what
// it decodes to; compiling band index 0 twice gives equal bytes; the seed + 1 changes a generated band-0 level and none
// of its authored ones; seeds 0 and UInt64.max compile band index 0. Refusals carry "r3-g16.curriculum": manifest,
// shape and recipe refusals in the check order, a band with 1 attempt and an unreachable move range fails with
// `.exhausted` and no partial catalog, the cx-still recipe as an authored level is refused `twin`, and the stored-form
// refusals of clarify Q4 (schema 2, a changed digest, a noncanonical seed, an unknown idea, rows naming a pinned gate
// or direction 2, 99 entries, an entry out of position, a band other than index / 20, the `deep` level stored at
// budget 8, a flagged level, and every per-entry check). Explicit types, plain loops (no nested literals), typed
// throws through `Result`; no `catch let … as`; no wall-clock assertion.
//
// ASSUMPTIONS (agent A's compiler, beyond the contract's public declarations; modelled on Interference Orchard):
// `Compiler.recipe(of:) -> VaultRecipe`; `Compiler.seenKeys(of:)` returns a sequence of String (key, then "cv-key"
// fingerprint); `Compiler.checkAuthored(_:index:band:seen:)` with `seen: inout Set<String>`, throwing
// `VaultCurriculumError`; `Compiler.varieties(_:) -> [LevelVariety]`; `compileSlot` returns the slot's entry with the
// final budget (moves + slack); its index, id, world, tier, palette and variety are not compared; `compileBand` checks
// the band's authored recipes first, in written order, with `recipe(index:reason:)` naming the index in `authored`.
// Numbers marked `// MODEL:` come from the lead's model scripts (lead-scripts/g1603 `authored.json`, `cx.json`,
// `catalog.json`) and are not yet confirmed by a Swift run.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import ColorVaultsCore

@Suite struct ColorVaultsCurriculumTests {
    typealias Curriculum = ColorVaultsCurriculum
    typealias Manifest = VaultCurriculumManifest
    typealias Compiler = ColorVaultsCompiler
    typealias Level = ColorVaultsLevel
    typealias Entry = VaultCurriculumEntry
    typealias Puzzle = ColorVaultsPuzzle
    typealias Replay = ColorVaultsReplay
    typealias Field = ColorVaultsField
    typealias Play = ColorVaultsPlay
    typealias Failure = VaultCurriculumError
    typealias X = VaultSolverFixtures

    /// The pinned catalog digest ("RECORD" until the `resource-write` run and two agreeing host runs; clarify Q5).
    static let pinnedDigest: String = "933083ea729d12b33b6a0353efe9b30479f7d4c5d5dffe13f7ce35da78a03498"
    /// The authored ideas in written order (spec "Ideas").
    static let authoredIdeas: [VaultIdea] = [.hue, .wrap, .nest, .pinned, .pair, .shade, .clash, .leak, .trio, .crowd]
    /// The authored levels' fewest turns (spec "Authored recipes").
    static let authoredMoves: [Int] = [3, 4, 5, 5, 9, 8, 11, 8, 12, 14]
    /// The authored levels' budgets (spec "Authored recipes").
    static let authoredBudgets: [Int] = [7, 8, 9, 9, 12, 11, 14, 11, 14, 16]
    /// The authored levels' slack (budget − moves; T-R03G1603-015).
    static let authoredSlack: [Int] = [4, 4, 4, 4, 3, 3, 3, 3, 2, 2]
    /// The authored levels' solver work (spec "Model predictions").
    static let authoredWork: [Int] = [13, 13, 13, 13, 25, 25, 25, 25, 37, 37]
    /// The authored levels' certificate entries (spec "Model predictions").
    static let authoredCertificates: [Int] = [12, 12, 12, 12, 23, 23, 23, 23, 34, 34]
    /// The contrast judgement of each authored level in written order (spec "Authored recipes").
    static let authoredContrasts: [String] = [
        "unmatched:1::", "unmatched:1::", "unmatched:1,3::", "unmatched:1::", "unmatched:1,3::", "unmatched:1::",
        "unmatched:1,4::1-2", "unmatched:4:5:", "unmatched:4,6::", "unmatched:5::",
    ]
    /// The contrast gate of every authored level: g1 (spec "Authored recipes").
    static let authoredContrastGate: String = "g1"
    /// The contrast direction of every authored level: +1 (spec "Authored recipes").
    static let authoredContrastDirection: Int = 1
    /// The 0-based band in which each idea is introduced (spec "Ideas").
    static let introductionBand: [VaultIdea: Int] = [
        .hue: 0, .wrap: 0, .nest: 1, .pinned: 1, .pair: 2, .shade: 2, .clash: 3, .leak: 3, .trio: 4, .crowd: 4,
    ]
    /// The standard seed: the archive's first-row seed `cbccb57a181b` (spec clarification 6).
    static let standardSeed: UInt64 = 0x0000_cbcc_b57a_181b
    /// The generated slot recompiled through `compileSlot` in each band (T-R03G1603-009).
    static let checkedSlots: [Int] = [2, 7, 11, 15, 19]
    /// The largest level budget: 60.
    static let budgetCap: Int = 60
    /// The authored move range: 1 … 24.
    static let authoredMoveRange: ClosedRange<Int> = 1...24
    /// The hue ring: 12.
    static let ring: Int = 12
    /// The dark value of `Compiler.shown`: 12.
    static let darkShown: Int = ColorVaultsLevel.darkTarget

    // MARK: Shared work

    /// The stored catalog, decoded once per process.
    static let loaded: Result<Curriculum, Failure> = Result { () throws(Failure) in
        try Curriculum.load()
    }

    /// Band index 0 of the standard manifest, compiled once per process.
    static let band0: Result<[Entry], Failure> = timedBand(0)
    /// Band index 1 of the standard manifest, compiled once per process.
    static let band1: Result<[Entry], Failure> = timedBand(1)
    /// Band index 2 of the standard manifest, compiled once per process.
    static let band2: Result<[Entry], Failure> = timedBand(2)
    /// Band index 3 of the standard manifest, compiled once per process.
    static let band3: Result<[Entry], Failure> = timedBand(3)
    /// Band index 4 of the standard manifest, compiled once per process.
    static let band4: Result<[Entry], Failure> = timedBand(4)

    /// The shared compilation of band index `band` 0 … 4.
    static func freshBand(_ band: Int) -> Result<[Entry], Failure> {
        switch band {
        case 0: band0
        case 1: band1
        case 2: band2
        case 3: band3
        default: band4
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

    /// The id of catalog index `index`: "cv-" and index + 1 in three digits.
    static func levelID(_ index: Int) -> String {
        CurriculumText.levelID(prefix: "cv", index: index)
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

    /// The fingerprint of the "cv-key" level of `recipe` at budget 60 (the compiler's duplicate fingerprint).
    static func keyFingerprint(_ recipe: VaultRecipe) throws -> String {
        try Compiler.level(from: recipe, id: Manifest.keyID, budget: budgetCap).fingerprint
    }

    /// The seen-set members of `entries`: each one's `Compiler.seenKeys(of:)`.
    static func seenKeys(_ entries: [Entry]) -> Set<String> {
        var seen: Set<String> = []
        for entry in entries {
            for key in Compiler.seenKeys(of: entry) { seen.insert(key) }
        }
        return seen
    }

    /// The names of the fields in which a freshly compiled slot entry differs from the stored one: the recipe (level
    /// geometry, start, target, chamber targets and slack), its "cv-key" fingerprint, the witness fields, repairs,
    /// slot, attempt and the authored fields. Index-dependent fields (index, id, world, tier, palette, variety) are
    /// not compared.
    static func differences(_ fresh: Entry, _ stored: Entry) throws -> [String] {
        var names: [String] = []
        let freshRecipe: VaultRecipe = Compiler.recipe(of: fresh)
        let storedRecipe: VaultRecipe = Compiler.recipe(of: stored)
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
    static func solved(_ level: Level) throws -> VaultWitness? {
        let result: VaultSolverResult = try ColorVaultsSolver.solve(level, start: nil, budget: Compiler.workBudget)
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

    /// What the field shows of every chamber of `level` at `setting`: the hue's raw value where lit, 12 where dark.
    static func fieldShown(_ level: Level, _ setting: VaultSetting) -> [Int] {
        let hues: [HueStep] = Field.hues(level, setting)
        let light: [Bool] = Field.lit(level, setting)
        var result: [Int] = []
        for chamber in 0..<hues.count { result.append(light[chamber] ? hues[chamber].rawValue : darkShown) }
        return result
    }

    /// The number of chambers of `level` that carry a target.
    static func targetCount(_ level: Level) -> Int {
        var count: Int = 0
        for value in level.targets where value != Level.noTarget { count += 1 }
        return count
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
    static func refusal(shapes: [VaultBandShape], authored: [VaultRecipe], id: String = "color-vaults") -> Failure? {
        refusal { () throws(Failure) in
            _ = try Manifest(id: id, seed: 1, shapes: shapes, authored: authored)
        }
    }

    /// `shape` with other values (nil keeps the shape's own).
    static func reshaped(_ shape: VaultBandShape, name: String? = nil, chambers: ClosedRange<Int>? = nil,
                         turnable: Int? = nil, widths: ClosedRange<Int>? = nil, targets: Int? = nil,
                         mostTargets: Int? = nil, moves: ClosedRange<Int>? = nil, slack: Int? = nil,
                         attempts: Int? = nil) -> VaultBandShape {
        VaultBandShape(name: name ?? shape.name, chambers: chambers ?? shape.chambers,
                       turnable: turnable ?? shape.turnable, widths: widths ?? shape.widths,
                       targets: targets ?? shape.targets, mostTargets: mostTargets ?? shape.mostTargets,
                       dark: shape.dark, moves: moves ?? shape.moves, slack: slack ?? shape.slack, ideas: shape.ideas,
                       attempts: attempts ?? shape.attempts)
    }

    /// `recipe` with other parts (nil keeps the recipe's own).
    static func rebuilt(_ recipe: VaultRecipe, parents: [Int]? = nil, source: Int? = nil,
                        filterStarts: [Int]? = nil, filterWidths: [Int]? = nil, pinned: [Int]? = nil,
                        target: VaultSetting? = nil, targets: [Int]? = nil, start: VaultSetting? = nil,
                        slack: Int? = nil, idea: VaultIdea?? = nil, note: String?? = nil) -> VaultRecipe {
        VaultRecipe(parents: parents ?? recipe.parents, source: source ?? recipe.source,
                    filterStarts: filterStarts ?? recipe.filterStarts,
                    filterWidths: filterWidths ?? recipe.filterWidths, pinned: pinned ?? recipe.pinned,
                    target: target ?? recipe.target, targets: targets ?? recipe.targets,
                    start: start ?? recipe.start, slack: slack ?? recipe.slack, idea: idea ?? recipe.idea,
                    note: note ?? recipe.note)
    }

    /// The median of `values` (non-empty).
    static func median(_ values: [Int]) -> Double {
        let sorted: [Int] = values.sorted()
        let middle: Int = sorted.count / 2
        if sorted.count % 2 == 1 { return Double(sorted[middle]) }
        return Double(sorted[middle - 1] + sorted[middle]) / 2
    }

    // MARK: Exact images (spec clarification "Exact symmetries", clarify Q3)

    /// `value` on the 12-step ring, 0 … 11.
    static func wrapped(_ value: Int) -> Int {
        ((value % ring) + ring) % ring
    }

    /// A hue rotation by `steps`: the source, every filter start of a width above 0 and every hue target moved by
    /// `steps`; shifts, widths, pins, dark targets and the tree kept.
    static func rotated(_ recipe: VaultRecipe, by steps: Int) -> VaultRecipe {
        var starts: [Int] = []
        for chamber in 0..<recipe.filterStarts.count {
            starts.append(recipe.filterWidths[chamber] > 0 ? wrapped(recipe.filterStarts[chamber] + steps) : 0)
        }
        var targets: [Int] = []
        for value in recipe.targets {
            let isHue: Bool = value != Level.noTarget && value != Level.darkTarget
            targets.append(isHue ? wrapped(value + steps) : value)
        }
        return rebuilt(recipe, source: wrapped(recipe.source + steps), filterStarts: starts, targets: targets)
    }

    /// The hue reflection: source −s, every shift −δ (target and start), a filter start a of width w → −a − w + 1
    /// (width 0 keeps start 0), a hue target t → −t; dark and none kept.
    static func reflected(_ recipe: VaultRecipe) -> VaultRecipe {
        var starts: [Int] = []
        for chamber in 0..<recipe.filterStarts.count {
            let width: Int = recipe.filterWidths[chamber]
            starts.append(width > 0 ? wrapped(-recipe.filterStarts[chamber] - width + 1) : 0)
        }
        var targets: [Int] = []
        for value in recipe.targets {
            let isHue: Bool = value != Level.noTarget && value != Level.darkTarget
            targets.append(isHue ? wrapped(-value) : value)
        }
        var target: [Int] = []
        for shift in recipe.target.shifts { target.append(wrapped(-shift)) }
        var start: [Int] = []
        for shift in recipe.start.shifts { start.append(wrapped(-shift)) }
        return rebuilt(recipe, source: wrapped(-recipe.source), filterStarts: starts,
                       target: VaultSetting(shifts: target), targets: targets, start: VaultSetting(shifts: start))
    }

    /// The chambers relabelled: new chamber n is old chamber `order[n]` (`order[0]` = 0; every parent stays an earlier
    /// chamber); parents, filters, targets, shifts and pins follow the chambers.
    static func relabelled(_ recipe: VaultRecipe, order: [Int]) -> VaultRecipe {
        var newIndex: [Int] = Array(repeating: 0, count: order.count)
        for position in 0..<order.count { newIndex[order[position]] = position }
        var parents: [Int] = [-1]
        var starts: [Int] = []
        var widths: [Int] = []
        var targets: [Int] = []
        var target: [Int] = []
        var start: [Int] = []
        for position in 0..<order.count {
            let old: Int = order[position]
            if position > 0 { parents.append(newIndex[recipe.parents[old]]) }
            starts.append(recipe.filterStarts[old])
            widths.append(recipe.filterWidths[old])
            targets.append(recipe.targets[old])
            target.append(recipe.target.shifts[old])
            start.append(recipe.start.shifts[old])
        }
        var pinned: [Int] = []
        for gate in recipe.pinned { pinned.append(newIndex[gate]) }
        pinned.sort()
        return rebuilt(recipe, parents: parents, filterStarts: starts, filterWidths: widths, pinned: pinned,
                       target: VaultSetting(shifts: target), targets: targets, start: VaultSetting(shifts: start))
    }

    // MARK: Standard manifest

    @Test func standardManifestShape() {
        let standard: Manifest = Manifest.standard
        #expect(standard.id == "color-vaults")
        #expect(standard.seed == Self.standardSeed)
        #expect(Manifest.standardSeed == Self.standardSeed)
        #expect(CurriculumText.seedHex(standard.seed) == "0000cbccb57a181b")
        #expect(Curriculum.schema == 1)
        #expect(Curriculum.resourceName == "ColorVaultsCurriculum")
        #expect(Manifest.perBand == 20)
        #expect(Manifest.authoredPerBand == 2)
        #expect(Manifest.bandCount == 5)
        #expect(Manifest.maxNoteLength == 80)
        #expect(Manifest.maxIDLength == 64)
        #expect(Manifest.keyID == "cv-key")
        #expect(Manifest.keyBudget == 60)
        #expect(standard.shapes.count == 5)
        #expect(standard.authored.count == 10)
        // The spec's band table.
        let names: [String] = ["first-light", "nested-glass", "twin-gates", "clash-vaults", "grand-vault"]
        let chambers: [ClosedRange<Int>] = [2...2, 3...5, 4...7, 5...9, 7...12]
        let turnable: [Int] = [1, 1, 2, 2, 3]
        let widths: [ClosedRange<Int>] = [0...3, 0...3, 0...4, 0...5, 0...6]
        let targets: [Int] = [1, 2, 2, 3, 4]
        let mostTargets: [Int] = [1, 4, 5, 6, 8]
        let dark: [Bool] = [false, false, true, true, true]
        let moves: [ClosedRange<Int>] = [2...5, 3...6, 5...9, 7...12, 10...16]
        let slack: [Int] = [4, 4, 3, 3, 2]
        for band in 0..<standard.shapes.count {
            let shape: VaultBandShape = standard.shapes[band]
            #expect(shape.name == names[band], "band \(band)")
            #expect(shape.chambers == chambers[band], "band \(band)")
            #expect(shape.turnable == turnable[band], "band \(band)")
            #expect(shape.widths == widths[band], "band \(band)")
            #expect(shape.targets == targets[band], "band \(band)")
            #expect(shape.mostTargets == mostTargets[band], "band \(band)")
            #expect(shape.dark == dark[band], "band \(band)")
            #expect(shape.moves == moves[band], "band \(band)")
            #expect(shape.slack == slack[band], "band \(band)")
            #expect(shape.attempts == 2_000, "band \(band)")
            #expect(shape.moves.upperBound + shape.slack <= Self.budgetCap, "band \(band)")
            // A band's generated ideas are those introduced in it or earlier (spec table "Allowed").
            var expected: Set<VaultIdea> = []
            for (idea, introduced) in Self.introductionBand where introduced <= band { expected.insert(idea) }
            #expect(shape.ideas == expected, "band \(band)")
            #expect(Manifest.standardIdeas[band] == expected, "band \(band)")
        }
        var ideas: [VaultIdea?] = []
        for recipe in standard.authored { ideas.append(recipe.idea) }
        let expectedIdeas: [VaultIdea?] = Self.authoredIdeas
        #expect(ideas == expectedIdeas)
        for index in 0..<standard.authored.count {
            let recipe: VaultRecipe = standard.authored[index]
            let note: String = recipe.note ?? ""
            #expect(!note.isEmpty && note.count <= Manifest.maxNoteLength, "\(note)")
            #expect(recipe.pinned == recipe.pinned.sorted(), "authored \(index) pins not sorted")
            #expect(recipe.start != recipe.target, "authored \(index)")
            #expect(recipe.parents.first == -1, "authored \(index)")
            #expect(recipe.target.shifts.count == recipe.parents.count, "authored \(index)")
            #expect(recipe.start.shifts.count == recipe.parents.count, "authored \(index)")
            #expect(recipe.target.shifts.first == 0, "authored \(index)")
            #expect(recipe.slack == Self.authoredSlack[index], "authored \(index)")
            #expect(recipe.slack == Self.authoredBudgets[index] - Self.authoredMoves[index], "authored \(index)")
            for gate in recipe.pinned {
                #expect(recipe.start.shifts[gate] == recipe.target.shifts[gate], "authored \(index) gate \(gate)")
            }
        }
    }

    // MARK: Catalog (SC-001; T-R03G1603-006)

    @Test func catalogShapeAndIDs() throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.id == "color-vaults")
        #expect(catalog.seed == Manifest.standard.seed)
        #expect(catalog.entries.count == Manifest.bandCount * Manifest.perBand)
        for i in 0..<catalog.entries.count {
            let entry: Entry = catalog.entries[i]
            let level: Level = entry.level
            let position: Int = i % Manifest.perBand
            #expect(entry.index == i)
            #expect(entry.band == i / Manifest.perBand)
            #expect(entry.world == i / 10 + 1, "\(level.id)")
            #expect(entry.tier == entry.world, "\(level.id)")
            #expect(entry.authored == (position < Manifest.authoredPerBand), "\(level.id)")
            #expect(level.id == Self.levelID(i))
            #expect(entry.moveCount == entry.turns.count, "\(level.id)")
            #expect(entry.moveCount >= 1, "\(level.id)")
            #expect(entry.moveCount <= level.budget, "\(level.id)")
            #expect(level.budget == entry.moveCount + Self.slack(of: entry), "\(level.id)")
            #expect(level.budget <= Self.budgetCap, "\(level.id)")
            #expect(entry.solutionCount == 1, "\(level.id)")
            #expect(!level.certifiedImpossible, "\(level.id)")
            #expect(level.startSetting != entry.target, "\(level.id)")
            #expect(entry.contrast != nil, "\(level.id)")
            #expect((0...Compiler.maxRepairs).contains(entry.repairs), "\(level.id)")
            #expect(Puzzle(level: level).isBoard(entry.target), "\(level.id)")
            if entry.authored {
                #expect(entry.slot == position, "\(level.id) slot \(entry.slot)")
                #expect(entry.attempt == 0, "\(level.id)")
                #expect(entry.repairs == 0, "\(level.id)")
            } else {
                let shape: VaultBandShape = Manifest.standard.shapes[entry.band]
                #expect((0..<shape.attempts).contains(entry.attempt), "\(level.id) attempt \(entry.attempt)")
                #expect(shape.chambers.contains(level.chamberCount), "\(level.id)")
                #expect(level.turnableGates.count == shape.turnable, "\(level.id)")
                for gate in 1..<level.chamberCount {
                    #expect(shape.widths.contains(level.filterWidths[gate]), "\(level.id) gate \(gate)")
                }
                let count: Int = Self.targetCount(level)
                #expect(count >= shape.targets && count <= shape.mostTargets, "\(level.id) targets \(count)")
                if !shape.dark { #expect(!level.targets.contains(Level.darkTarget), "\(level.id)") }
                // `turnsMismatch` cannot fire: for a level with one solution the witness length is the ring distance
                // n′ the start was drawn at (T-R03G1603-036).
                let recipe: VaultRecipe = Compiler.recipe(of: entry)
                if let goal = Compiler.goal(recipe), let start = Compiler.indices(recipe, recipe.start),
                   goal.count == start.count {
                    var distance: Int = 0
                    for gate in 0..<goal.count {
                        distance += RingTurns.distance(from: start[gate], to: goal[gate], count: 12)
                    }
                    #expect(entry.moveCount == distance, "\(level.id) moves \(entry.moveCount) distance \(distance)")
                } else {
                    Issue.record("\(level.id): no turnable goal or start")
                }
            }
        }
        // Every generated slot 2 … 19 of a band appears exactly once.
        for band in 0..<Manifest.bandCount {
            var slots: [Int] = []
            for entry in try Self.storedBand(band) where !entry.authored { slots.append(entry.slot) }
            let expected: [Int] = Array(Manifest.authoredPerBand..<Manifest.perBand)
            #expect(slots.sorted() == expected, "band \(band) slots \(slots)")
        }
        #expect(Self.levelID(0) == "cv-001")
        #expect(Self.levelID(99) == "cv-100")
        var rejected: Int = 0
        for (_, count) in catalog.rejections { rejected += count }
        print("PROBE curriculum-rejections \(rejected) \(catalog.rejections)")
    }

    /// SC-R03G1603-001: every witness verifies; its actions (turns, then a commit) replay through the public play to
    /// `solved` at the target with moveCount = turns.count ≤ budget ≤ 60; the contrast unsolves the vault with the
    /// stored judgement; moves lie in the band's range (authored: 1 … 24).
    @Test func witnessesVerifyAndReplay() throws {
        let catalog: Curriculum = try Self.catalog()
        for entry in catalog.entries {
            let level: Level = entry.level
            let id: String = level.id
            let witness: VaultWitness = Curriculum.witness(entry)
            #expect(Replay.verify(level, witness: witness), "\(id)")
            if entry.authored {
                #expect(Self.authoredMoveRange.contains(entry.moveCount), "\(id)")
            } else {
                #expect(Manifest.standard.shapes[entry.band].moves.contains(entry.moveCount), "\(id)")
            }
            var play: Play = Play(level: level)
            let actions: [ColorVaultsAction] = Replay.actions(for: witness, in: level)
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

            let contrast: VaultContrast = try #require(entry.contrast, "\(id) has no contrast")
            let moved: VaultSetting = try #require(Puzzle(level: level).apply(contrast.move, to: entry.target),
                                                   "\(id)")
            let judgement: VaultJudgement = Field.physicalJudge(level, moved)
            #expect(judgement != .solved, "\(id)")
            #expect(judgement == contrast.reason, "\(id)")
        }
    }

    // MARK: Variety (FR-011; T-R03G1603-006)

    @Test func varietyFromThePlanner() throws {
        let catalog: Curriculum = try Self.catalog()
        let planned: [LevelVariety] = Compiler.varieties(Manifest.standard)
        #expect(planned.count == catalog.entries.count)
        for index in 0..<min(planned.count, catalog.entries.count) {
            let entry: Entry = catalog.entries[index]
            #expect(!entry.palette.isEmpty, "\(entry.level.id)")
            #expect(entry.palette == planned[index].paletteID, "\(entry.level.id)")
            #expect(entry.variety == planned[index].values, "\(entry.level.id)")
        }
    }

    // MARK: Uniqueness (SC-002; T-R03G1603-013)

    /// Band `band` against the solver: each level solved with exactly one solution, the stored target, turns, work
    /// and contrast; the certificate re-checks to 1; the screen and the twin test find nothing; `Compiler.shown`
    /// equals the field at the start and at the target.
    @Test(arguments: 0..<5) func bandIsUniqueAndProven(band: Int) throws {
        for entry in try Self.storedBand(band) {
            let level: Level = entry.level
            let id: String = level.id
            let found: VaultWitness = try #require(try Self.solved(level), "\(id)")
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
            if entry.authored {
                #expect(Self.authoredMoveRange.contains(entry.moveCount), "\(id)")
            } else {
                #expect(Manifest.standard.shapes[band].moves.contains(entry.moveCount), "\(id)")
            }
            let made: VaultRecipe = Compiler.recipe(of: entry)
            #expect(Compiler.screen(made) == nil, "\(id): the screen finds a competitor")
            #expect(Compiler.twin(made) == nil, "\(id): the target has a twin")
            #expect(Compiler.shown(made, entry.target) == Self.fieldShown(level, entry.target), "\(id) target")
            #expect(Compiler.shown(made, level.startSetting) == Self.fieldShown(level, level.startSetting),
                    "\(id) start")
            print("PROBE curriculum-proof \(id) work \(found.work) certificate \(certificate.entries.count)")
        }
    }

    /// The brute force (`VaultSolverFixtures.brute`, the independent plain judgement over every setting of the
    /// turnable gates) finds exactly the stored target, which `physicalJudge` solves, at the stored move count; and
    /// `PuzzleValidator.certify` (uniqueness `.goal`, `FairnessBudget(maxLength: 24)`) is valid with one solved state
    /// and shortest = moveCount over the whole space (24 turns reach every setting: at most 6 per gate, 3 gates, plus
    /// a detour of 2 around the solving setting).
    @Test(arguments: 0..<5) func bruteForceAndCertifyAgree(band: Int) throws {
        for entry in try Self.storedBand(band) {
            let level: Level = entry.level
            let id: String = level.id
            let brute: VaultBrute = X.brute(level)
            let expected: [[Int]] = [X.values(level, entry.target)]
            #expect(brute.solutions == expected, "\(id): solving settings \(brute.solutions)")
            #expect(brute.best == X.values(level, entry.target), "\(id)")
            #expect(brute.minCost == entry.moveCount, "\(id)")
            #expect(Field.physicalJudge(level, entry.target) == .solved, "\(id)")

            let puzzle: Puzzle = Puzzle(level: level)
            let budget: FairnessBudget = try FairnessBudget(maxLength: 24)
            let puzzleLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(
                rulesID: puzzle.rulesID, start: puzzle.start, solution: entry.turns, uniqueness: .goal,
                budget: budget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(puzzleLevel, rules: puzzle)
            #expect(certificate.verdict == .valid, "\(id)")
            #expect(certificate.shortest == entry.moveCount, "\(id)")
            #expect(certificate.solvedStates == 1, "\(id)")
            #expect(certificate.explored == level.settingCount, "\(id)")
        }
    }

    @Test func noDuplicateFingerprintsOrGeometry() throws {
        let catalog: Curriculum = try Self.catalog()
        var fingerprints: Set<String> = []
        var keyFingerprints: Set<String> = []
        var keys: Set<String> = []
        for entry in catalog.entries {
            let made: VaultRecipe = Compiler.recipe(of: entry)
            fingerprints.insert(entry.level.fingerprint)
            keyFingerprints.insert(try Self.keyFingerprint(made))
            keys.insert(Compiler.geometryKey(made))
        }
        #expect(fingerprints.count == catalog.entries.count)
        #expect(keyFingerprints.count == catalog.entries.count)
        #expect(keys.count == catalog.entries.count)
    }

    /// One copy of authored 6 as the lead's model wrote it (`cx.json`): its source, filter starts, pinned gates,
    /// target, start, chamber targets, "cv-key" fingerprint and witness runs.
    struct ModelCopy {
        let name: String
        let recipe: VaultRecipe
        let source: Int
        let filterStarts: [Int]
        let pinned: [Int]
        let target: [Int]
        let start: [Int]
        let targets: [Int]
        let fingerprint: String
        let runs: [String]
    }

    /// The four copies of authored 6 (hue rotation by 3, hue reflection, sibling relabelling 0, 3, 1, 2 and all
    /// three) with the model's values. // MODEL: cx.json "dup.*".
    static func authoredSixCopies() -> [ModelCopy] {
        let base: VaultRecipe = Manifest.standard.authored[5]
        let order: [Int] = [0, 3, 1, 2]
        var copies: [ModelCopy] = []
        copies.append(ModelCopy(
            name: "rotated", recipe: rotated(base, by: 3), source: 8, filterStarts: [0, 1, 2, 3], pinned: [2],
            target: [0, 4, 8, 7], start: [0, 2, 8, 1], targets: [-1, 0, -1, 12],
            fingerprint: "cfecb0401caa0f32eab9460b754822cd995758e91c13b1f2b28d34c367cc0717",
            runs: ["g1+1 x2", "g3+1 x6"]))
        copies.append(ModelCopy(
            name: "reflected", recipe: reflected(base), source: 7, filterStarts: [0, 0, 11, 0], pinned: [2],
            target: [0, 8, 4, 5], start: [0, 10, 4, 11], targets: [-1, 3, -1, 12],
            fingerprint: "ef838f23f4678d0923e783ab674dba39b27a9ba969438397599b4ba050f72b43",
            runs: ["g1-1 x2", "g3+1 x6"]))
        copies.append(ModelCopy(
            name: "relabelled", recipe: relabelled(base, order: order), source: 5, filterStarts: [0, 0, 10, 11],
            pinned: [3], target: [0, 7, 4, 8], start: [0, 1, 2, 8], targets: [-1, 12, 9, -1],
            fingerprint: "b20ceff7f9e04429f06bec956793bb694ba7405c6477dfc5d189e46bc997e602",
            runs: ["g1+1 x6", "g2+1 x2"]))
        copies.append(ModelCopy(
            name: "all three", recipe: relabelled(reflected(rotated(base, by: 3)), order: order), source: 4,
            filterStarts: [0, 9, 9, 8], pinned: [3], target: [0, 5, 8, 4], start: [0, 11, 10, 4],
            targets: [-1, 12, 0, -1],
            fingerprint: "dd74e6b1a32050ddb0c737a54e7998cf39b6d0d65efa6ff724610ecc08575b0b",
            runs: ["g1+1 x6", "g2-1 x2"]))
        return copies
    }

    /// SC-R03G1603-003: authored 6 and its hue-rotated, hue-reflected, relabelled and all-three copies have one
    /// geometry key, five "cv-key" fingerprints, 1 solution and 8 moves each; the hue-rotated and hue-reflected copies
    /// are refused `duplicate` by `Compiler.checkAuthored` with a seen set holding authored 6's keys
    /// (`Compiler.seenKeys(of:)` of cv-042) and accepted with an empty one (so the seen check alone refuses them); the
    /// relabelled and all-three copies teach another idea set and stop at the earlier idea gate (`untaught`).
    @Test func authoredSixCopiesShareTheKeyAndAreRefused() throws {
        let base: VaultRecipe = Manifest.standard.authored[5]
        let key: String = Compiler.geometryKey(base)
        let baseFingerprint: String = try Self.keyFingerprint(base)
        // MODEL: cx.json "dup.base".fp (authored.json "shade" fingerprint).
        #expect(baseFingerprint == "118fc7fc195ff4cb39d68b7413371afa62b1594d720182886db029e9938a1d85")
        let stored: Entry = try Self.storedEntry(Self.bandStart(2) + 1)
        #expect(stored.idea == .shade)
        let held: Set<String> = Self.seenKeys([stored])
        let expectedHeld: Set<String> = [key, baseFingerprint]
        #expect(held == expectedHeld, "seenKeys(of:) of authored 6")

        var fingerprints: Set<String> = [baseFingerprint]
        for copy in Self.authoredSixCopies() {
            let label: String = "\(copy.name) copy of authored 6"
            let made: VaultRecipe = copy.recipe
            // The transform reproduces the model's copy.
            #expect(made.source == copy.source, "\(label)")
            #expect(made.filterStarts == copy.filterStarts, "\(label)")
            #expect(made.pinned == copy.pinned, "\(label)")
            #expect(made.target.shifts == copy.target, "\(label)")
            #expect(made.start.shifts == copy.start, "\(label)")
            #expect(made.targets == copy.targets, "\(label)")
            #expect(made.parents == base.parents, "\(label)")

            #expect(Compiler.geometryKey(made) == key, "\(label)")
            let fingerprint: String = try Self.keyFingerprint(made)
            #expect(fingerprint == copy.fingerprint, "\(label)")
            #expect(fingerprint != baseFingerprint, "\(label)")
            fingerprints.insert(fingerprint)

            let level: Level = try Compiler.level(from: made, id: Manifest.keyID, budget: Self.budgetCap)
            #expect(Field.physicalJudge(level, made.target) == .solved, "\(label)")
            let witness: VaultWitness = try #require(try Self.solved(level), "\(label)")
            #expect(witness.solutionCount == 1, "\(label)")
            #expect(witness.moveCount == 8, "\(label)")
            #expect(witness.target == made.target, "\(label)")
            #expect(X.runs(witness.moves) == copy.runs, "\(label)")

            // The idea gate runs before the duplicate check (contract order: … `untaught`, `duplicate`). The two
            // relabelled copies move the eight turns onto other gates, so their idea set does not teach band 2 and
            // the gate refuses them `untaught` whatever the seen set holds (first host run, 2026-12-25); the
            // geometry key above is what makes them duplicates.
            let taught: Bool = Compiler.isTaught(Compiler.ideas(level, witness: witness), band: 2)
            let relabelled: Bool = copy.name == "relabelled" || copy.name == "all three"
            #expect(taught == !relabelled, "\(label)")
            var seen: Set<String> = held
            let refused: Failure? = Self.refusal { () throws(Failure) in
                _ = try Compiler.checkAuthored(made, index: 5, band: 2, seen: &seen)
            }
            let expected: String = taught ? "duplicate" : "untaught"
            #expect(refused == .recipe(index: 5, reason: expected), "\(label): \(String(describing: refused))")
            #expect(refused?.reasonCode == "r3-g16.curriculum", "\(label)")
            var empty: Set<String> = []
            let accepted: Failure? = Self.refusal { () throws(Failure) in
                _ = try Compiler.checkAuthored(made, index: 5, band: 2, seen: &empty)
            }
            if taught {
                #expect(accepted == nil, "\(label): \(String(describing: accepted))")
            } else {
                #expect(accepted == .recipe(index: 5, reason: "untaught"), "\(label)")
            }
            #expect(held.contains(Compiler.geometryKey(made)), "\(label)")
        }
        #expect(fingerprints.count == 5)
    }

    // MARK: Digest and resource (SC-004; T-R03G1603-009)

    @Test func digestIsPinned() throws {
        let catalog: Curriculum = try Self.catalog()
        let digest: String = catalog.digest
        print("PROBE curriculum-digest \(digest)")
        #expect(digest.count == 64)
        if Self.pinnedDigest != "RECORD" {
            #expect(digest == Self.pinnedDigest)
        }
    }

    /// The digest of clarify Q5 rebuilt by hand, and the 10 authored digest lines of the model (they hold no draw).
    @Test func digestFollowsClarifyFive() throws {
        let catalog: Curriculum = try Self.catalog()
        var text: String = catalog.id + "\n"
        for entry in catalog.entries {
            var parts: [String] = []
            for gate in 1..<entry.target.shifts.count { parts.append(String(entry.target.shifts[gate])) }
            text += "\(entry.level.fingerprint) \(entry.moveCount) " + parts.joined(separator: ",") + "\n"
        }
        #expect(catalog.digest == StableHash.sha256Hex(Array(text.utf8)))
        let first: Entry = try Self.storedEntry(0)
        let firstLine: String = Curriculum.digestLine(first)
        #expect(firstLine == first.level.fingerprint + " " + String(first.moveCount) + " " + first.target.line)
        #expect(firstLine.split(separator: " ").count == 3)
        // Spec clarify Q5.
        #expect(firstLine.hasPrefix("fe5eb271c82c0a18254a"), "\(firstLine)")
        #expect(firstLine.hasSuffix(" 3 3"), "\(firstLine)")
        let crowd: Entry = try Self.storedEntry(81)
        #expect(Curriculum.digestLine(crowd).hasSuffix(" 14 10,7,3,5,7,2,11,11,6,6"))
        // MODEL: catalog.json "line" of the 10 authored entries.
        var model: [(Int, String)] = []
        model.append((0, "fe5eb271c82c0a18254a36c28b84269e72bc87954747badec2cb55e617028366 3 3"))
        model.append((1, "c2cde2e3116360641547ebf213d8b1443155ead51ff42d97d31f5072f41689f9 4 3"))
        model.append((20, "07c3fb5b37ee9920c87fc93b83c9b4756c438973ab9adea01df40e2c959b16fb 5 4,6,7,2"))
        model.append((21, "cb3d594082884b192d82a3f4c967440f1b33b7c581a1101c1cf17a032f4ffa13 5 1,11"))
        model.append((40, "605ae08119e7326efc70c06aceae356183eb7fac6f14617708e2b9f40f68a82e 9 10,1,9,11"))
        model.append((41, "26c985310b3ae62380591c8385236527e64ca462bbb052bad6258d7cdc3f79a7 8 4,8,7"))
        model.append((60, "c5876705e4179a2caa3d24b742c9f4b556fc995c5ac17a264df9cfb53c453b3e 11 10,11,9,3"))
        model.append((61, "cd3f39536e3fd598d3b41e9094e0e551615395a4f5463f879c016783784bae5c 8 5,1,6,11,10"))
        model.append((80, "1dfbcccbafe6eead93b2a30284d29a4abcf6ae5babbb2534454ccbb62bf7e3f2 12 4,9,9,11,11,4,10,8"))
        model.append((81, "b0735dcda2d2d392fc9b32bf5a08d42317d29dbcaaf921dbcee7478be09ad45f 14 10,7,3,5,7,2,11,11,6,6"))
        for (index, line) in model {
            #expect(Curriculum.digestLine(try Self.storedEntry(index)) == line, "\(Self.levelID(index))")
        }
    }

    /// Every band, one case each: the fresh compile (once per process) encodes byte for byte equal to the stored
    /// band.
    @Test(arguments: 0..<5) func bandEqualsFreshCompile(band: Int) throws {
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

    /// One fixed generated slot per band (research D6): `compileSlot` with the keys and "cv-key" fingerprints of the
    /// band's authored levels and of the stored generated entries of earlier slots equals the stored entry of that
    /// slot.
    @Test(arguments: 0..<5) func oneSlotPerBandEqualsFreshCompile(band: Int) throws {
        let slot: Int = Self.checkedSlots[band]
        let stored: [Entry] = try Self.storedBand(band)
        var earlier: [Entry] = []
        var target: Entry? = nil
        for entry in stored {
            if entry.authored || entry.slot < slot { earlier.append(entry) }
            if !entry.authored && entry.slot == slot { target = entry }
        }
        let expected: Entry = try #require(target, "band \(band) has no stored slot \(slot)")
        #expect(earlier.count == slot, "slot \(slot) follows \(earlier.count) levels")
        let seen: Set<String> = Self.seenKeys(earlier)
        let fresh: Entry = try Compiler.compileSlot(Manifest.standard, band: band, slot: slot, seen: seen)
        print("PROBE curriculum-slot band \(band) slot \(slot) attempt \(fresh.attempt)")
        let names: [String] = try Self.differences(fresh, expected)
        #expect(names.isEmpty, "band \(band) slot \(slot) differs in \(names)")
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
        #expect(text.contains("\"seed\":\"0000cbccb57a181b\""))
        print("PROBE curriculum-bytes \(stored.count)")
        #expect(stored.count < 1_000_000)
        let decoded: Curriculum = try Curriculum.decode(stored)
        #expect(decoded == catalog)
        #expect(decoded.encoded() == data)
        #expect(decoded.digest == catalog.digest)
    }

    /// Compiling band index 0 twice gives the same bytes (the shared static is one compile, this test runs a second).
    @Test func bandZeroCompilesIdenticallyTwice() throws {
        let first: [Entry] = try Self.freshBand(0).get()
        let second: [Entry] = try Compiler.compileBand(Manifest.standard, band: 0)
        let standard: Manifest = Manifest.standard
        let firstBytes: Data = Curriculum(id: standard.id, seed: standard.seed, entries: first,
                                          rejections: [:]).encoded()
        let secondBytes: Data = Curriculum(id: standard.id, seed: standard.seed, entries: second,
                                           rejections: [:]).encoded()
        #expect(firstBytes == secondBytes)
    }

    /// US2 scenario 2 (band index 0 only): the seed + 1 changes at least one of the 18 generated levels and keeps the
    /// 2 authored levels (SC-R03G1603-004).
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
            mineGenerated.insert(try Self.keyFingerprint(Compiler.recipe(of: mine[position])))
            theirsGenerated.insert(try Self.keyFingerprint(Compiler.recipe(of: theirs[position])))
        }
        #expect(mineGenerated != theirsGenerated, "another seed generates the same band-0 levels")
    }

    /// Seeds 0 and UInt64.max are valid manifests and compile band index 0 (20 levels, the same authored ones).
    @Test func extremeSeedsCompileBandZero() throws {
        let zero: Manifest = try #require(Self.reseeded(0))
        let largest: Manifest = try #require(Self.reseeded(UInt64.max))
        #expect(zero.seed == 0)
        #expect(largest.seed == UInt64.max)
        #expect(CurriculumText.seedHex(UInt64.max) == "ffffffffffffffff")
        #expect(CurriculumText.seedHex(0) == "0000000000000000")
        let mine: [Entry] = try Self.storedBand(0)
        var manifests: [Manifest] = []
        manifests.append(zero)
        manifests.append(largest)
        for manifest in manifests {
            let entries: [Entry] = try Compiler.compileBand(manifest, band: 0)
            #expect(entries.count == Manifest.perBand, "seed \(manifest.seed)")
            for position in 0..<min(entries.count, Manifest.perBand) {
                #expect(entries[position].index == position, "seed \(manifest.seed)")
                #expect(entries[position].level.id == Self.levelID(position), "seed \(manifest.seed)")
                #expect(Replay.verify(entries[position].level, witness: Curriculum.witness(entries[position])))
            }
            for position in 0..<min(entries.count, Manifest.authoredPerBand) {
                #expect(entries[position].level == mine[position].level, "seed \(manifest.seed)")
            }
        }
    }

    // MARK: Teaching (SC-005, SC-006; T-R03G1603-014)

    @Test func authoredLevelsOpenEachBand() throws {
        let catalog: Curriculum = try Self.catalog()
        let authored: [VaultRecipe] = Manifest.standard.authored
        // MODEL: authored.json "fingerprint" ("cv-key" level at budget 60) of the 10 authored recipes.
        var modelKeys: [String] = []
        modelKeys.append("9f20de46fafc4ec0c211991a536c115f635bd7c110592d3e502ca08450ae2a08")
        modelKeys.append("12db44a8e58b954d7a22eb16e1dda1d8ebd7f3bb9be16696588dff8e53e6989f")
        modelKeys.append("be29dc90ae034988dbf6d28708bfe033aeb92147d78d9413a054a96378f4a032")
        modelKeys.append("71e4acba9751db5368197a38859dd08183a9fc76fd56f4d226df758ffff38411")
        modelKeys.append("d269e493e3448872927027db9f2f25606cf362d9baae30e232c9090df3ff68b3")
        modelKeys.append("118fc7fc195ff4cb39d68b7413371afa62b1594d720182886db029e9938a1d85")
        modelKeys.append("7aaa259dea998a2016fadb94fcbc95f67a7414a53814b047f68523538442af37")
        modelKeys.append("8afc0b80af127c470c7dbf3c763510c549fe3d75f8b8dcd34dd7d93dc3022ac4")
        modelKeys.append("b3a90bcdd33a2f37ae2e6cc6ec126db57fbce0958ab9c8595e4d4e460deb269f")
        modelKeys.append("e8e415dd42731074d186ce5d5c9e329254b78925a0ecd0d1930bc6234eaaa819")
        // MODEL: authored.json "turns" in run form (spec: gate by gate in chamber order).
        var modelRuns: [[String]] = []
        modelRuns.append(["g1+1 x3"])
        modelRuns.append(["g1+1 x4"])
        modelRuns.append(["g1-1 x5"])
        modelRuns.append(["g1-1 x5"])
        modelRuns.append(["g1-1 x5", "g3-1 x4"])
        modelRuns.append(["g1+1 x2", "g3+1 x6"])
        modelRuns.append(["g1+1 x6", "g4+1 x5"])
        modelRuns.append(["g1+1 x2", "g2+1 x6"])
        modelRuns.append(["g1+1 x6", "g6+1", "g7+1 x5"])
        modelRuns.append(["g1+1 x4", "g7+1 x6", "g8-1 x4"])
        for band in 0..<Manifest.bandCount {
            for position in 0..<Manifest.perBand {
                let entry: Entry = catalog.entries[Self.bandStart(band) + position]
                let id: String = entry.level.id
                guard position < Manifest.authoredPerBand else {
                    #expect(entry.idea == nil && entry.note == nil, "\(id)")
                    #expect(!entry.authored, "\(id)")
                    continue
                }
                let recipeIndex: Int = band * Manifest.authoredPerBand + position
                let recipe: VaultRecipe = authored[recipeIndex]
                #expect(entry.authored, "\(id)")
                #expect(entry.idea != nil && entry.idea == recipe.idea, "\(id)")
                #expect(entry.idea == Self.authoredIdeas[recipeIndex], "\(id)")
                #expect(entry.note != nil && entry.note == recipe.note, "\(id)")
                let note: String = entry.note ?? ""
                #expect(!note.isEmpty && note.count <= Manifest.maxNoteLength, "\(id)")
                #expect(entry.moveCount == Self.authoredMoves[recipeIndex], "\(id) moves \(entry.moveCount)")
                #expect(entry.level.budget == Self.authoredBudgets[recipeIndex], "\(id) budget")
                #expect(entry.work == Self.authoredWork[recipeIndex], "\(id) work \(entry.work)")
                #expect(entry.repairs == 0, "\(id) repairs \(entry.repairs)")
                #expect(entry.attempt == 0, "\(id)")
                #expect(entry.slot == position, "\(id)")
                #expect(X.runs(entry.turns) == modelRuns[recipeIndex], "\(id) turns \(X.runs(entry.turns))")
                // The catalog level is the recipe as written (0 repair rounds).
                let rebuiltLevel: Level = try Compiler.level(from: recipe, id: id, budget: entry.level.budget)
                #expect(rebuiltLevel == entry.level, "\(id)")
                #expect(entry.target == recipe.target, "\(id)")
                #expect(entry.level.startSetting == recipe.start, "\(id)")
                #expect(entry.level.budget == entry.moveCount + recipe.slack, "\(id)")
                #expect(try Self.keyFingerprint(recipe) == modelKeys[recipeIndex], "\(id) cv-key fingerprint")
                // The contrast of the spec table: gate id, direction and judgement text.
                let contrast: VaultContrast = try #require(entry.contrast, "\(id)")
                #expect(Field.gateID(entry.level, control: contrast.move.control) == Self.authoredContrastGate,
                        "\(id)")
                #expect(contrast.move.direction == Self.authoredContrastDirection, "\(id)")
                #expect(contrast.reason.canonicalText == Self.authoredContrasts[recipeIndex], "\(id)")
                // The certificate size of the spec (the stored form keeps none, so the solver recomputes it).
                let found: VaultWitness = try #require(try Self.solved(entry.level), "\(id)")
                let certificate: ProductRefutation = try #require(found.certificate, "\(id)")
                #expect(certificate.entries.count == Self.authoredCertificates[recipeIndex], "\(id) certificate")
                #expect(found.work == Self.authoredWork[recipeIndex], "\(id)")
            }
        }
    }

    @Test func noIdeaBeforeItsIntroduction() throws {
        let catalog: Curriculum = try Self.catalog()
        // MODEL: authored.json "ideas" of each authored level.
        var modelIdeas: [Set<VaultIdea>] = []
        modelIdeas.append([.hue])
        modelIdeas.append([.hue, .wrap])
        modelIdeas.append([.hue, .nest, .pinned])
        modelIdeas.append([.hue, .pinned])
        modelIdeas.append([.hue, .wrap, .nest, .pinned, .pair])
        modelIdeas.append([.hue, .pinned, .pair, .shade])
        modelIdeas.append([.hue, .wrap, .nest, .pinned, .pair, .clash])
        modelIdeas.append([.hue, .wrap, .nest, .pinned, .pair, .shade, .leak])
        modelIdeas.append([.hue, .wrap, .nest, .pinned, .pair, .shade, .trio])
        modelIdeas.append([.hue, .wrap, .nest, .pinned, .pair, .shade, .trio, .crowd])
        for index in 0..<Self.authoredIdeas.count {
            let catalogIndex: Int = Self.bandStart(index / Manifest.authoredPerBand) + index % Manifest.authoredPerBand
            let entry: Entry = catalog.entries[catalogIndex]
            #expect(entry.idea == Self.authoredIdeas[index], "authored \(index)")
            let used: Set<VaultIdea> = Compiler.ideas(entry.level, witness: Curriculum.witness(entry))
            #expect(used == modelIdeas[index], "authored \(index) uses \(used)")
        }
        var counts: [VaultIdea: Int] = [:]
        for entry in catalog.entries {
            let used: Set<VaultIdea> = Compiler.ideas(entry.level, witness: Curriculum.witness(entry))
            #expect(used.contains(.hue), "\(entry.level.id)")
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
            let shape: VaultBandShape = Manifest.standard.shapes[band]
            for value in moves { #expect(shape.moves.contains(value), "band \(band) moves \(value)") }
            medians.append(Self.median(moves))
        }
        print("PROBE curriculum-band-medians \(medians)")
        for band in 1..<medians.count {
            #expect(medians[band - 1] < medians[band], "medians \(medians)")
        }
    }

    // MARK: Refusals and exhaustion (SC-007; T-R03G1603-018)

    /// A copy of `recipe` whose pinned gate `gate` starts at another shift while the target keeps the old one: the
    /// target still solves (the judgement reads the setting's own shifts), so only the pin rule refuses it; nil when
    /// no start shift builds a level.
    static func pinBroken(_ recipe: VaultRecipe, gate: Int) -> VaultRecipe? {
        for step in 1..<ring {
            var shifts: [Int] = recipe.start.shifts
            shifts[gate] = wrapped(shifts[gate] + step)
            let candidate: VaultRecipe = rebuilt(recipe, start: VaultSetting(shifts: shifts))
            let level: Level
            do throws(ColorVaultsError) {
                level = try Compiler.level(from: candidate, id: Manifest.keyID, budget: budgetCap)
            } catch {
                continue
            }
            if Field.physicalJudge(level, candidate.target) == .solved { return candidate }
        }
        return nil
    }

    /// The shape refusals, one per field and bound, in the check order: (band, shape, reason).
    static func shapeCases(_ shapes: [VaultBandShape]) -> [(Int, VaultBandShape, String)] {
        var cases: [(Int, VaultBandShape, String)] = []
        cases.append((0, reshaped(shapes[0], name: ""), "name"))
        cases.append((0, reshaped(shapes[0], name: String(repeating: "b", count: 33)), "name"))
        cases.append((0, reshaped(shapes[0], chambers: 1...2), "chambers"))
        cases.append((4, reshaped(shapes[4], chambers: 7...13), "chambers"))
        cases.append((0, reshaped(shapes[0], turnable: 0), "turnable"))
        // Turnable above the least chamber count − 1 (band index 0: 2 chambers; band index 2: 4 … 7 chambers).
        cases.append((0, reshaped(shapes[0], turnable: 2), "turnable"))
        cases.append((2, reshaped(shapes[2], turnable: 4), "turnable"))
        cases.append((4, reshaped(shapes[4], turnable: 5), "turnable"))
        cases.append((1, reshaped(shapes[1], widths: -1...3), "widths"))
        cases.append((4, reshaped(shapes[4], widths: 0...7), "widths"))
        cases.append((1, reshaped(shapes[1], targets: 0), "targets"))
        cases.append((4, reshaped(shapes[4], targets: 12, mostTargets: 12), "targets"))
        cases.append((3, reshaped(shapes[3], mostTargets: 2), "mostTargets"))
        cases.append((4, reshaped(shapes[4], mostTargets: 12), "mostTargets"))
        cases.append((3, reshaped(shapes[3], moves: 0...3), "moves"))
        cases.append((3, reshaped(shapes[3], moves: 7...25), "moves"))
        cases.append((4, reshaped(shapes[4], slack: 11), "slack"))
        cases.append((4, reshaped(shapes[4], slack: -1), "slack"))
        cases.append((0, reshaped(shapes[0], attempts: 0), "attempts"))
        cases.append((4, reshaped(shapes[4], attempts: 10_001), "attempts"))
        return cases
    }

    /// The recipe refusals on the authored recipes, in the check order: (index, recipe, reason).
    static func recipeCases(_ authored: [VaultRecipe]) throws -> [(Int, VaultRecipe, String)] {
        var cases: [(Int, VaultRecipe, String)] = []
        // The level's own rules, through the "cv-key" level.
        cases.append((0, rebuilt(authored[0], parents: [0, 0]), "r3-g16.nesting"))
        cases.append((1, rebuilt(authored[1], source: 12), "r3-g16.source"))
        // A start equal to the target solves, which the level itself refuses before the "start" check (A1).
        cases.append((0, rebuilt(authored[0], start: authored[0].target), "r3-g16.startSolved"))
        cases.append((5, rebuilt(authored[5], start: authored[5].target), "r3-g16.startSolved"))
        // A target that does not solve (the level's start never does), one shift too many, entry 0 not 0, a shift
        // off the ring (A2: length, range and entry 0, not `isBoard`).
        cases.append((1, rebuilt(authored[1], target: authored[1].start), "target"))
        var longer: [Int] = authored[2].target.shifts
        longer.append(0)
        cases.append((2, rebuilt(authored[2], target: VaultSetting(shifts: longer)), "target"))
        var outer: [Int] = authored[2].target.shifts
        outer[0] = 1
        cases.append((2, rebuilt(authored[2], target: VaultSetting(shifts: outer)), "target"))
        var offRing: [Int] = authored[2].target.shifts
        offRing[1] = Self.ring
        cases.append((2, rebuilt(authored[2], target: VaultSetting(shifts: offRing)), "target"))
        var shorter: [Int] = authored[2].target.shifts
        shorter.removeLast()
        cases.append((2, rebuilt(authored[2], target: VaultSetting(shifts: shorter)), "target"))
        // A pinned gate whose start differs from its target (authored 4 pins gate 2).
        let pin: Int = try #require(authored[3].pinned.first, "authored 4 has no pinned gate")
        let unpinned: VaultRecipe = try #require(pinBroken(authored[3], gate: pin))
        cases.append((3, unpinned, "pinned"))
        cases.append((4, rebuilt(authored[4], slack: 11), "slack"))
        cases.append((4, rebuilt(authored[4], slack: -1), "slack"))
        let missingIdea: VaultIdea? = nil
        cases.append((5, rebuilt(authored[5], idea: .some(missingIdea)), "idea"))
        let tooLong: String? = String(repeating: "n", count: 81)
        cases.append((6, rebuilt(authored[6], note: .some(tooLong)), "note"))
        let empty: String? = ""
        cases.append((7, rebuilt(authored[7], note: .some(empty)), "note"))
        let missingNote: String? = nil
        cases.append((8, rebuilt(authored[8], note: .some(missingNote)), "note"))
        // The idea is checked before the note (A9).
        cases.append((9, rebuilt(authored[9], idea: .some(missingIdea), note: .some(missingNote)), "idea"))
        return cases
    }

    @Test func manifestRefusalsCarryTheReasonCode() throws {
        let standard: Manifest = Manifest.standard
        let shapes: [VaultBandShape] = standard.shapes
        let authored: [VaultRecipe] = standard.authored
        var shapes4: [VaultBandShape] = shapes
        shapes4.removeLast()
        var authored9: [VaultRecipe] = authored
        authored9.removeLast()

        var cases: [(Failure?, Failure)] = []
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: "Color_Vaults"), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: ""), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: String(repeating: "v", count: 65)),
                      .manifest("id")))
        cases.append((Self.refusal(shapes: shapes4, authored: authored), .manifest("shapes")))
        cases.append((Self.refusal(shapes: shapes, authored: authored9), .manifest("authored")))
        for (band, shape, reason) in Self.shapeCases(shapes) {
            var list: [VaultBandShape] = shapes
            list[band] = shape
            cases.append((Self.refusal(shapes: list, authored: authored), .shape(band: band, reason: reason)))
        }
        for (index, recipe, reason) in try Self.recipeCases(authored) {
            var list: [VaultRecipe] = authored
            list[index] = recipe
            cases.append((Self.refusal(shapes: shapes, authored: list), .recipe(index: index, reason: reason)))
        }
        // The id is checked before the shapes, the shape count before the recipe count, the shapes before the
        // recipes, an earlier band before a later one, an earlier recipe before a later one.
        var both: [VaultBandShape] = shapes
        both[4] = Self.reshaped(shapes[4], slack: 11)
        var bothRecipes: [VaultRecipe] = authored
        bothRecipes[0] = Self.rebuilt(authored[0], slack: 11)
        bothRecipes[9] = Self.rebuilt(authored[9], source: 12)
        cases.append((Self.refusal(shapes: both, authored: bothRecipes, id: "Vaults"), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes4, authored: authored9), .manifest("shapes")))
        cases.append((Self.refusal(shapes: both, authored: bothRecipes), .shape(band: 4, reason: "slack")))
        both[1] = Self.reshaped(shapes[1], attempts: 10_001)
        cases.append((Self.refusal(shapes: both, authored: bothRecipes), .shape(band: 1, reason: "attempts")))
        cases.append((Self.refusal(shapes: shapes, authored: bothRecipes), .recipe(index: 0, reason: "slack")))
        // Within one shape the earlier field is named first (moves before slack before attempts).
        let many: VaultBandShape = Self.reshaped(shapes[2], moves: 0...3, slack: 11, attempts: 10_001)
        var manyList: [VaultBandShape] = shapes
        manyList[2] = many
        cases.append((Self.refusal(shapes: manyList, authored: authored), .shape(band: 2, reason: "moves")))
        // Within one recipe the level rules come first (a refused level before a bad slack and note).
        let tooLong: String? = String(repeating: "n", count: 81)
        var worst: [VaultRecipe] = authored
        worst[3] = Self.rebuilt(authored[3], source: 12, slack: 11, note: .some(tooLong))
        cases.append((Self.refusal(shapes: shapes, authored: worst), .recipe(index: 3, reason: "r3-g16.source")))

        #expect(cases.count >= 6)
        for (found, expected) in cases {
            #expect(found == expected)
            #expect(found?.reasonCode == "r3-g16.curriculum")
        }
        #expect(Self.refusal(shapes: shapes, authored: authored) == nil)
        #expect(Self.refusal(shapes: shapes, authored: authored, id: String(repeating: "v", count: 64)) == nil)
    }

    @Test func oneAttemptBandIsExhausted() throws {
        let standard: Manifest = Manifest.standard
        var shapes: [VaultBandShape] = standard.shapes
        // One turnable gate lies at most 6 turns from the target: no start is 20 … 24 turns away.
        shapes[0] = Self.reshaped(shapes[0], moves: 20...24, attempts: 1)
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: shapes,
                                              authored: standard.authored)
        let found: Failure? = Self.refusal { () throws(Failure) in
            _ = try Compiler.compileBand(manifest, band: 0)
        }
        #expect(found?.reasonCode == "r3-g16.curriculum")
        guard case .some(.exhausted(let band, let level, let rejections)) = found else {
            Issue.record("expected exhaustion, found \(String(describing: found))")
            return
        }
        #expect(band == 0)
        #expect(level == Manifest.authoredPerBand)
        var total: Int = 0
        for (_, count) in rejections { total += count }
        #expect(total == 1, "rejections \(rejections)")
        #expect(rejections == ["noCandidate": 1], "no start lies 20 … 24 turns away (T-R03G1603-035)")
        print("PROBE curriculum-exhausted \(rejections)")
        // No partial catalog: the whole compilation refuses with the same error (band index 0 is compiled first).
        let whole: Failure? = Self.refusal { () throws(Failure) in
            _ = try Compiler.compile(manifest)
        }
        #expect(whole == found)
    }

    /// Counterexample 1 as an authored recipe: r03-g16-cx-still with hidden target shift 3 (and its width-2 variant
    /// with hidden target 1) passes the manifest checks and is refused `twin` by the compiler's authored check.
    @Test func twinAuthoredRecipeIsRefused() throws {
        let standard: Manifest = Manifest.standard
        let still: Level = try X.cxStill()
        let widths: [Int] = [6, 2]
        let hidden: [Int] = [3, 1]
        for variant in 0..<widths.count {
            let recipe: VaultRecipe = VaultRecipe(
                parents: still.parents, source: still.source, filterStarts: still.filterStarts,
                filterWidths: [0, widths[variant]], pinned: still.pinned,
                target: VaultSetting(shifts: [0, hidden[variant]]), targets: still.targets,
                start: still.startSetting, slack: 3, idea: .hue, note: "A dark mark behind a wide filter.")
            #expect(Compiler.twin(recipe) == VaultSetting(shifts: [0, 0]), "width \(widths[variant])")
            var authored: [VaultRecipe] = standard.authored
            authored[0] = recipe
            let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: standard.shapes,
                                                  authored: authored)
            let found: Failure? = Self.refusal { () throws(Failure) in
                _ = try Compiler.compileBand(manifest, band: 0)
            }
            #expect(found == .recipe(index: 0, reason: "twin"), "width \(widths[variant])")
            #expect(found?.reasonCode == "r3-g16.curriculum")
        }
    }

    // MARK: Stored-form refusals (clarify Q4; T-R03G1603-018)

    /// The decode refusal of `data`, or nil when it decodes.
    static func decodeRefusal(_ data: Data) -> Failure? {
        refusal { () throws(Failure) in
            _ = try Curriculum.decode(data)
        }
    }

    /// The decode refusal of `text`, or nil when it decodes.
    static func decodeRefusal(_ text: String) -> Failure? {
        decodeRefusal(Data(text.utf8))
    }

    /// The stored JSON text of `entry` exactly as it appears inside a document's `entries` array.
    static func storedText(_ entry: Entry) throws -> String {
        let single: Curriculum = Curriculum(id: "x", seed: 1, entries: [entry], rejections: [:])
        let text: String = String(decoding: single.encoded(), as: UTF8.self)
        let open: Range<String.Index> = try #require(text.range(of: "\"entries\":["))
        let close: Range<String.Index> = try #require(text.range(of: "],\"id\":\"x\"", options: .backwards))
        return String(text[open.upperBound..<close.lowerBound])
    }

    /// The full catalog text `full` with `from` replaced by `to` inside the stored entry `entry` only.
    static func corrupted(_ full: String, entry: String, from: String, to: String) throws -> String {
        try #require(entry.contains(from), "the entry has no \(from)")
        let changed: String = entry.replacingOccurrences(of: from, with: to)
        try #require(changed != entry)
        try #require(full.contains(entry))
        return full.replacingOccurrences(of: entry, with: changed)
    }

    /// The document refusals on the full stored catalog: schema 2, a changed digest, noncanonical seeds, unreadable
    /// bytes, the bootstrap `{}`, 99 entries, two entries out of position, a changed index and a band other than
    /// index / 20.
    @Test func documentRefusalsCarryTheReasonCode() throws {
        let catalog: Curriculum = try Self.catalog()
        let text: String = String(decoding: catalog.encoded(), as: UTF8.self)
        #expect(Self.decodeRefusal(text) == nil)
        var inputs: [(String, Data, Failure)] = []
        let schemaTwo: String = text.replacingOccurrences(of: "\"schema\":1", with: "\"schema\":2")
        inputs.append(("schema 2", Data(schemaTwo.utf8), .schema(2)))
        let zeros: String = String(repeating: "0", count: 64)
        inputs.append(("digest", Data(text.replacingOccurrences(of: catalog.digest, with: zeros).utf8), .digest))
        let seed: String = "\"0000cbccb57a181b\""
        try #require(text.contains(seed))
        inputs.append(("short seed", Data(text.replacingOccurrences(of: seed, with: "\"cbccb57a181b\"").utf8),
                       .resource))
        inputs.append(("upper seed", Data(text.replacingOccurrences(of: seed, with: "\"0000CBCCB57A181B\"").utf8),
                       .resource))
        inputs.append(("unreadable", Data("{\"schema\":1,\"entries\":[".utf8), .resource))
        inputs.append(("bootstrap", Data("{}\n".utf8), .resource))
        // 99 entries (an internally consistent document with its own digest).
        let short: Curriculum = Curriculum(id: catalog.id, seed: catalog.seed,
                                           entries: Array(catalog.entries.dropLast()), rejections: catalog.rejections)
        inputs.append(("99 entries", short.encoded(), .resource))
        // Entries 2 and 3 swapped (each keeps its own index).
        var swapped: [Entry] = catalog.entries
        swapped.swapAt(2, 3)
        let outOfPlace: Curriculum = Curriculum(id: catalog.id, seed: catalog.seed, entries: swapped,
                                                rejections: catalog.rejections)
        inputs.append(("out of position", outOfPlace.encoded(), .resource))
        // An index or a band changed in one entry (neither enters the digest).
        let third: Entry = try Self.storedEntry(2)
        let thirdText: String = try Self.storedText(third)
        let index: String = try Self.corrupted(text, entry: thirdText, from: "\"index\":2,", to: "\"index\":3,")
        inputs.append(("index", Data(index.utf8), .resource))
        let band: String = try Self.corrupted(text, entry: thirdText, from: "\"band\":0,", to: "\"band\":1,")
        inputs.append(("band", Data(band.utf8), .resource))
        let later: Entry = try Self.storedEntry(Self.bandStart(1) + 3)
        let laterBand: String = try Self.corrupted(text, entry: try Self.storedText(later), from: "\"band\":1,",
                                                   to: "\"band\":0,")
        inputs.append(("band of cv-024", Data(laterBand.utf8), .resource))
        for (label, data, expected) in inputs {
            let found: Failure? = Self.decodeRefusal(data)
            #expect(found == expected, "\(label): \(String(describing: found))")
            #expect(found?.reasonCode == "r3-g16.curriculum", "\(label)")
        }
    }

    /// Every per-entry check refuses its corruption as `resource`, on the full catalog (only the corrupted entry
    /// changes): rows with a direction other than ±1, a gate the level lacks, malformed ids or rows, a turn row or a
    /// contrast row naming a pinned gate, a wrong move count, an unknown idea, a contrast reason other than the
    /// judgement the level gives, a target that is not a board or does not solve, world, tier, slot, attempt and
    /// repairs out of range, a noncanonical level and budgets the level or the witness refuses. The entry is cv-001
    /// (authored 1: 2 chambers, g1 +1 three times, contrast g1+1); the pinned rows use cv-022 (authored 4, gate 2
    /// pinned).
    @Test func malformedStoredEntriesAreRefused() throws {
        let catalog: Curriculum = try Self.catalog()
        let text: String = String(decoding: catalog.encoded(), as: UTF8.self)
        let entry: Entry = try Self.storedEntry(0)
        let level: Level = entry.level
        let stored: String = try Self.storedText(entry)
        var bad: [(String, String)] = []

        let turn: DialTurn = try #require(entry.turns.first)
        let gate: String = try #require(Field.gateID(level, control: turn.control))
        let row: String = "\"turns\":[[\"\(gate)\",\(turn.direction)]"
        let directions: [Int] = [2, 0, -2]
        for direction in directions {
            bad.append((row, "\"turns\":[[\"\(gate)\",\(direction)]"))
        }
        let ids: [String] = ["g2", "g0", "G1", "g01", "g", "", "g1 ", " g1", "g-1", "g+1", "h1"]
        for id in ids {
            bad.append((row, "\"turns\":[[\"\(id)\",\(turn.direction)]"))
        }
        bad.append((row, "\"turns\":[[\"\(gate)\"]"))
        bad.append((row, "\"turns\":[[\"\(gate)\",\(turn.direction),1]"))
        bad.append((row, "\"turns\":[[\(turn.control),\(turn.direction)]"))

        bad.append(("\"moveCount\":\(entry.moveCount),", "\"moveCount\":\(entry.moveCount + 1),"))
        let idea: String = "\"idea\":\"" + (entry.idea?.rawValue ?? "") + "\""
        bad.append((idea, "\"idea\":\"glow\""))

        let contrast: VaultContrast = try #require(entry.contrast)
        let reason: String = "\"reason\":\"" + contrast.reason.canonicalText + "\""
        bad.append((reason, "\"reason\":\"solved\""))
        bad.append((reason, "\"reason\":\"impossible\""))
        bad.append((reason, "\"reason\":\"unmatched:9::\""))
        bad.append((reason, "\"reason\":\"" + contrast.reason.canonicalText + " \""))
        let contrastGate: String = try #require(Field.gateID(level, control: contrast.move.control))
        let contrastRow: String = "\"turn\":[\"\(contrastGate)\",\(contrast.move.direction)]"
        bad.append((contrastRow, "\"turn\":[\"\(contrastGate)\",2]"))
        bad.append((contrastRow, "\"turn\":[\"g5\",\(contrast.move.direction)]"))
        bad.append((contrastRow, "\"turn\":[\"\(contrastGate)\"]"))

        // Target: the start (does not solve, so the witness does not verify), a shift too many, a nonzero outer
        // vault and a shift off the ring.
        let target: String = "\"target\":{\"shifts\":[" + CurriculumText.joined(entry.target.shifts) + "]}"
        let start: String = "\"target\":{\"shifts\":[" + CurriculumText.joined(level.shifts) + "]}"
        bad.append((target, start))
        var longer: [Int] = entry.target.shifts
        longer.append(0)
        bad.append((target, "\"target\":{\"shifts\":[" + CurriculumText.joined(longer) + "]}"))
        var outer: [Int] = entry.target.shifts
        outer[0] = 1
        bad.append((target, "\"target\":{\"shifts\":[" + CurriculumText.joined(outer) + "]}"))
        var offRing: [Int] = entry.target.shifts
        offRing[1] += Self.ring
        bad.append((target, "\"target\":{\"shifts\":[" + CurriculumText.joined(offRing) + "]}"))

        bad.append(("\"world\":\(entry.world)}", "\"world\":\(entry.world + 1)}"))
        bad.append(("\"tier\":\(entry.tier),", "\"tier\":\(entry.tier + 1),"))
        bad.append(("\"slot\":\(entry.slot),", "\"slot\":\(Manifest.perBand),"))
        bad.append(("\"slot\":\(entry.slot),", "\"slot\":-1,"))
        bad.append(("{\"attempt\":\(entry.attempt),", "{\"attempt\":-1,"))
        bad.append(("\"repairs\":\(entry.repairs),", "\"repairs\":-1,"))

        // A level object with an unknown key re-encodes to bytes the level decoder calls noncanonical; a budget of 0
        // is refused by the level rules; a budget below the move count makes the play refuse a turn.
        bad.append(("\"level\":{\"budget\":", "\"level\":{\"aaa\":0,\"budget\":"))
        let budget: String = "\"budget\":\(level.budget),"
        bad.append((budget, "\"budget\":0,"))
        bad.append((budget, "\"budget\":\(entry.moveCount - 1),"))

        var corruptions: [String] = []
        for (from, to) in bad { corruptions.append(try Self.corrupted(text, entry: stored, from: from, to: to)) }

        // A turn row and a contrast row on a pinned gate (authored 4 pins gate 2).
        let pinnedEntry: Entry = try Self.storedEntry(Self.bandStart(1) + 1)
        let pinnedGate: Int = try #require(pinnedEntry.level.pinned.first, "\(pinnedEntry.level.id) pins nothing")
        let pinnedStored: String = try Self.storedText(pinnedEntry)
        let pinnedTurn: DialTurn = try #require(pinnedEntry.turns.first)
        let pinnedID: String = try #require(Field.gateID(pinnedEntry.level, control: pinnedTurn.control))
        corruptions.append(try Self.corrupted(
            text, entry: pinnedStored, from: "\"turns\":[[\"\(pinnedID)\",\(pinnedTurn.direction)]",
            to: "\"turns\":[[\"g\(pinnedGate)\",\(pinnedTurn.direction)]"))
        let pinnedContrast: VaultContrast = try #require(pinnedEntry.contrast)
        let pinnedContrastID: String = try #require(Field.gateID(pinnedEntry.level,
                                                                 control: pinnedContrast.move.control))
        corruptions.append(try Self.corrupted(
            text, entry: pinnedStored, from: "\"turn\":[\"\(pinnedContrastID)\",\(pinnedContrast.move.direction)]",
            to: "\"turn\":[\"g\(pinnedGate)\",\(pinnedContrast.move.direction)]"))

        for corruption in corruptions {
            #expect(corruption != text)
            // The entry checks run before the digest check, so each corruption is refused as `resource`.
            let found: Failure? = Self.decodeRefusal(corruption)
            #expect(found == .resource, "\(String(describing: found))")
            #expect(found?.reasonCode == "r3-g16.curriculum")
        }
        #expect(Self.decodeRefusal(text) == nil)
    }

    /// `catalog` with its first entry carrying `level` and the solver's witness of it (idea, note, palette and
    /// variety of cv-001 kept), encoded with its own digest.
    static func withFirstLevel(_ catalog: Curriculum, level: Level) throws -> Data {
        let first: Entry = try #require(catalog.entries.first)
        let witness: VaultWitness = try #require(try solved(level), "\(level.id)")
        let replaced: Entry = Entry(
            index: 0, band: 0, world: 1, tier: 1, slot: 0, attempt: 0, authored: true, level: level,
            target: witness.target, turns: witness.moves, moveCount: witness.moveCount,
            solutionCount: witness.solutionCount, work: witness.work, repairs: 0, contrast: witness.contrast,
            idea: first.idea, note: first.note, palette: first.palette, variety: first.variety)
        var entries: [Entry] = catalog.entries
        entries[0] = replaced
        return Curriculum(id: catalog.id, seed: catalog.seed, entries: entries, rejections: catalog.rejections)
            .encoded()
    }

    /// `level` with another budget and flag (same id, nest, shifts, filters, pins and targets).
    static func copied(_ level: Level, budget: Int, flagged: Bool) throws -> Level {
        try Level(id: level.id, parents: level.parents, source: level.source, shifts: level.shifts,
                  filterStarts: level.filterStarts, filterWidths: level.filterWidths, pinned: level.pinned,
                  targets: level.targets, budget: budget, certifiedImpossible: flagged)
    }

    /// Counterexamples 2 and 3 as stored entries: `r03-g16-deep` at its budget 8 (its 9-turn witness does not
    /// replay) and `r03-g16-cx-flag` (its commit ends `impossible`) are refused `resource`; the same levels at budget
    /// 12 and without the flag decode.
    @Test func deepAndFlaggedLevelsAreRefused() throws {
        let catalog: Curriculum = try Self.catalog()
        let deep: Level = try VaultFixtures.deep()
        #expect(deep.budget == 8)
        let flag: Level = try X.cxFlag()
        #expect(flag.certifiedImpossible)
        var refused: [(String, Data)] = []
        refused.append(("deep at budget 8", try Self.withFirstLevel(catalog, level: deep)))
        refused.append(("cx-flag", try Self.withFirstLevel(catalog, level: flag)))
        for (label, data) in refused {
            let found: Failure? = Self.decodeRefusal(data)
            #expect(found == .resource, "\(label): \(String(describing: found))")
            #expect(found?.reasonCode == "r3-g16.curriculum", "\(label)")
        }
        let deepTwelve: Level = try Self.copied(deep, budget: 12, flagged: false)
        let unflagged: Level = try Self.copied(flag, budget: flag.budget, flagged: false)
        var accepted: [(String, Data)] = []
        accepted.append(("deep at budget 12", try Self.withFirstLevel(catalog, level: deepTwelve)))
        accepted.append(("cx-flag without the flag", try Self.withFirstLevel(catalog, level: unflagged)))
        for (label, data) in accepted {
            let found: Failure? = Self.decodeRefusal(data)
            #expect(found == nil, "\(label): \(String(describing: found))")
        }
    }

    /// The stored-text helpers on the fixture r03-g16-fx-small (7 chambers, gates 1, 5 and 6 pinned): rows parse only
    /// as a turnable gate's canonical id with direction ±1; a contrast reason must be the failing judgement the level
    /// gives.
    @Test func storedTextRoundTrips() throws {
        let level: Level = try VaultFixtures.fxSmall()
        #expect(Curriculum.turn(id: "g2", direction: 1, level: level) == DialTurn(control: 2, direction: 1))
        #expect(Curriculum.turn(id: "g3", direction: -1, level: level) == DialTurn(control: 3, direction: -1))
        #expect(Curriculum.turn(id: "g4", direction: 1, level: level) == DialTurn(control: 4, direction: 1))
        var refused: [(String, Int)] = []
        refused.append(("g1", 1))
        refused.append(("g5", -1))
        refused.append(("g6", 1))
        refused.append(("g7", 1))
        refused.append(("g0", 1))
        refused.append(("g02", 1))
        refused.append(("G2", 1))
        refused.append(("g", 1))
        refused.append(("g-2", 1))
        refused.append(("", 1))
        refused.append(("g2 ", 1))
        refused.append(("x2", 1))
        refused.append(("g2", 0))
        refused.append(("g2", 2))
        refused.append(("g3", -2))
        for (id, direction) in refused {
            #expect(Curriculum.turn(id: id, direction: direction, level: level) == nil, "\(id) \(direction)")
        }
        // Rows round trip through the stored form.
        let down: DialTurn = try #require(DialTurn(control: 3, direction: -1))
        let stored: Curriculum.StoredTurn = Curriculum.StoredTurn(down, level: level)
        let bytes: Data = try CanonicalJSON.data(stored)
        #expect(String(decoding: bytes, as: UTF8.self) == "[\"g3\",-1]\n")
        let back: Curriculum.StoredTurn = try JSONDecoder().decode(Curriculum.StoredTurn.self, from: bytes)
        #expect(back.value(level: level) == down)

        let target: VaultSetting = VaultFixtures.fxSolution
        #expect(Field.physicalJudge(level, target) == .solved)
        let turn: DialTurn = try #require(DialTurn(control: 2, direction: 1))
        let moved: VaultSetting = try #require(Field.turned(level, target, turn))
        let judgement: VaultJudgement = Field.physicalJudge(level, moved)
        #expect(judgement != .solved)
        let text: String = judgement.canonicalText
        let found: VaultContrast? = Curriculum.contrast(turn: turn, reason: text, target: target, level: level)
        #expect(found == VaultContrast(move: turn, reason: judgement))
        var reasons: [String] = ["", "solved", "impossible", "unmatched", "unmatched:9::", text + " ", " " + text]
        reasons.append(text.uppercased())
        for reason in reasons {
            #expect(Curriculum.contrast(turn: turn, reason: reason, target: target, level: level) == nil, "\(reason)")
        }
        // Turns the field refuses at the target: a pinned gate, the outer vault and a gate of no chamber.
        var refusedTurns: [DialTurn] = []
        refusedTurns.append(try #require(DialTurn(control: 1, direction: 1)))
        refusedTurns.append(try #require(DialTurn(control: 0, direction: -1)))
        refusedTurns.append(try #require(DialTurn(control: 7, direction: 1)))
        for refusedTurn in refusedTurns {
            #expect(Curriculum.contrast(turn: refusedTurn, reason: text, target: target, level: level) == nil,
                    "\(refusedTurn)")
        }
        // The changed turnable gates of the fixture's solution: gates 2, 3, 4 from 5, 11, 8 to 3, 8, 8.
        #expect(Curriculum.changedEntries(level, target: target) == 2)
    }
}
