// SurfaceSonataCurriculumTests — feature R03-G14-03 T-R03G1403-011, 014, 018, 020, 022 (agent D)
// (FR-R03G1403-001 … 012; SC-R03G1403-001 … 008; spec clarifications 2, 5, 6 and clarify Q2 … Q5; research D3 … D6;
// contracts/curriculum.md). The catalog under test is the bundled resource (`SurfaceSonataCurriculum.load()`, decoded
// once per process; research D5): 100 entries, 20 per band in band order, ids ss-001 … ss-100, world index / 10 + 1
// and tier = world; every witness verifies with `SurfaceSonataReplay.verify` and its actions
// (`SurfaceSonataReplay.actions(for:in:)`: the turns, then their own commit) played through `SurfaceSonataPlay`
// leave it solved at the target with moveCount = turns.count ≤ budget = moveCount + slack ≤ 60; palettes and variety
// equal `LevelVarietyPlanner.planCurriculum` for the standard seed.
//
// Recompilation (research D5): bands 1 … 4 are compiled once per process (a shared static per band,
// `Compiler.compileBand`; `PROBE curriculum-compile-seconds <s> band <b>`, no time assertion) and each encodes byte
// for byte equal to the stored band. Band 5 is never compiled whole here (the probe test does that): one
// parameterized case per generated slot 2 … 19 runs `Compiler.compileSlot` with the seen set the filler would hold at
// that slot — the geometry keys and "ss-key" fingerprints of the band's 2 authored levels and of the stored generated
// entries of earlier slots — and requires the stored entry of that slot (field by field, see `differences`).
//
// Uniqueness: bands 1 … 4 one case each, band 5 one case per level: the solver re-finds the stored witness with
// exactly one solving setting and a certificate that `SurfaceSonataReplay.verifyCertificate` re-checks to 1, a
// contrast, moves in the band's range (authored: 1 … 27), and the exact screen finds no competitor; on bands 1 … 4 and
// the first 4 levels of band 5 a brute force over every setting of the turnable patches (48^turnable) with
// `SurfaceSonataMembrane.physicalJudge` finds exactly the target and `PuzzleValidator.certify` with
// `SurfaceSonataPuzzle` (uniqueness `.goal`) is valid with shortest == moveCount and one solved state; 0 duplicate
// fingerprints and geometry keys; a reflected, a patch-reordered and a both copy of a catalog level share its
// geometry key, solve only at their mapped target, pass the authored check on their own and are refused `duplicate`
// once the key is seen (SC-R03G1403-003).
//
// Teaching: the first 2 entries of each band are the authored recipes in order with idea and note, moves 2, 3, 4, 3,
// 6, 5, 8, 9, 10, 12, slack 4, 4, 4, 4, 3, 3, 3, 3, 2, 2, 0 repairs, slot = position and attempt 0; each authored
// recipe is unique as written (screen nil, solver count 1); no level uses an idea before its band; generated move
// counts never decrease within a band and the band medians of the 18 generated levels rise strictly.
//
// Resource: its digest equals a pinned constant ("RECORD" until the writing run and two host runs agree; the test
// prints `PROBE curriculum-digest <value>` and does not fail while the pin is "RECORD"); the file is the canonical
// encoding (sorted keys, final LF) of what it decodes to; the stored rejection totals equal the per-band sum of the
// stored generated entries' attempts (each slot's accepted attempt index equals its own rejection count,
// `CurriculumSlotFill.attempt`). Another seed changes a generated band-1 level and none of band 1's authored ones;
// seeds 0 and UInt64.max are accepted (band 1 only). Refusals carry "r3-g14.curriculum": manifest, shape and recipe
// refusals in the check order, a band with 1 attempt and an unreachable move range fails with `.exhausted` and no
// partial catalog, stored-form refusals (schema 2, tampered digest, noncanonical or refused level, bad turn or contrast
// row, bad reason text, a target that is not a setting, wrong world, tier, move count, slot, attempt or repairs).
// Explicit types, plain loops (no nested literals), typed throws through `Result`; no `catch let … as`; no wall-clock
// assertion.
//
// ASSUMPTIONS (agent C's compiler, beyond the contract): `Compiler.checkAuthored(_:index:band:seen:)` as in Spectrum
// Garden (`inout Set<String>`, `@discardableResult`, throws `.recipe(index:reason:)`; records the geometry key and the
// "ss-key" fingerprint); `Compiler.varietySpec` (internal); the seen set holds `geometryKey(recipe)` and the
// fingerprint of `level(from: recipe, id: "ss-key", budget: 60)`; `compileSlot` returns the slot's entry with the
// final budget (moves + slack); its index, id, world, tier, palette and variety are not compared.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SurfaceSonataCore

@Suite struct SurfaceSonataCurriculumTests {
    typealias Curriculum = SurfaceSonataCurriculum
    typealias Manifest = SonataCurriculumManifest
    typealias Compiler = SurfaceSonataCompiler
    typealias Level = SurfaceSonataLevel
    typealias Entry = SonataCurriculumEntry
    typealias Puzzle = SurfaceSonataPuzzle
    typealias Replay = SurfaceSonataReplay
    typealias Membrane = SurfaceSonataMembrane
    typealias Play = SurfaceSonataPlay

    /// The contrast judgement of each authored level in written order (spec clarify Q5; T-R03G1403-036).
    static let authoredContrasts: [String] = [
        "unsettled::0:", "unsettled::0,1:", "unsettled::0:", "unsettled::0,1:", "unsettled::0,1:",
        "unsettled::0,1,2:", "unsettled::0,1,2:", "unsettled:0:2,3:", "unsettled::0,1,2,3:2,3",
        "unsettled::0,1,2,3:2,3",
    ]
    /// The pinned catalog digest ("RECORD" until the writing run and two host runs agree).
    static let pinnedDigest: String = "d05ff991deb2755fad34597d01aeb3efead7a09fabb889579a9ed2b188601147"
    /// The 0-based band in which each idea is introduced (spec "Ideas").
    static let introductionBand: [SonataIdea: Int] = [
        .settle: 0, .wrap: 0, .stop: 1, .pinned: 1, .pair: 2, .chorus: 2, .wide: 3, .teeter: 3, .trio: 4, .clash: 4,
    ]
    /// The authored ideas in written order (spec "Ideas").
    static let authoredIdeas: [SonataIdea] = [
        .settle, .wrap, .stop, .pinned, .pair, .chorus, .wide, .teeter, .trio, .clash,
    ]
    /// The authored levels' fewest turns (spec clarify Q5).
    static let authoredMoves: [Int] = [2, 3, 4, 3, 6, 5, 8, 9, 10, 12]
    /// The authored levels' slack (budget − moves; spec clarify Q5).
    static let authoredSlack: [Int] = [4, 4, 4, 4, 3, 3, 3, 3, 2, 2]
    /// The standard seed: the archive's first-row seed `ee33507247b6` (clarification 6).
    static let standardSeed: UInt64 = 0x0000_ee33_5072_47b6
    /// The bands checked in full by the brute force: 0 … 3.
    static let bruteForceBands: Int = 4
    /// The levels of band 5 checked by the brute force: its first 4.
    static let bruteForceBandFive: Int = 4
    /// The last band, 4 (every idea is taught there).
    static let lastBand: Int = 4
    /// The largest level budget: 60.
    static let budgetCap: Int = 60
    /// The authored move range: 1 … 27.
    static let authoredMoveRange: ClosedRange<Int> = 1...27
    /// The values of one turnable patch: 48 (4 frequencies × 12 phases).
    static let patchValues: Int = SurfaceSonataMembrane.domainSize
    /// The membrane ring: 24 samples.
    static let samples: Int = SurfaceSonataLevel.samples
    /// The phase ring: 12.
    static let phases: Int = SurfaceSonataLevel.phaseCount

    // MARK: Shared work

    /// The stored catalog, decoded once per process.
    static let loaded: Result<Curriculum, SonataCurriculumError> = Result { () throws(SonataCurriculumError) in
        try Curriculum.load()
    }

    /// Band 0 of the standard manifest, compiled once per process.
    static let band0: Result<[Entry], SonataCurriculumError> = timedBand(0)
    /// Band 1 of the standard manifest, compiled once per process.
    static let band1: Result<[Entry], SonataCurriculumError> = timedBand(1)
    /// Band 2 of the standard manifest, compiled once per process.
    static let band2: Result<[Entry], SonataCurriculumError> = timedBand(2)
    /// Band 3 of the standard manifest, compiled once per process.
    static let band3: Result<[Entry], SonataCurriculumError> = timedBand(3)

    /// The shared compilation of `band` 0 … 3 (band 4 is recompiled per slot, never here).
    static func freshBand(_ band: Int) -> Result<[Entry], SonataCurriculumError> {
        switch band {
        case 0: band0
        case 1: band1
        case 2: band2
        default: band3
        }
    }

    /// Compiles `band` of the standard manifest (`compileBand`), printing
    /// `PROBE curriculum-compile-seconds <s> band <band>`.
    static func timedBand(_ band: Int) -> Result<[Entry], SonataCurriculumError> {
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let result: Result<[Entry], SonataCurriculumError> = Result { () throws(SonataCurriculumError) in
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
        let result: Result<Manifest, SonataCurriculumError> = Result { () throws(SonataCurriculumError) in
            try Manifest(id: standard.id, seed: seed, shapes: standard.shapes, authored: standard.authored)
        }
        switch result {
        case .success(let manifest): return manifest
        case .failure: return nil
        }
    }

    // MARK: Helpers

    /// The id of catalog index `index`: "ss-" and index + 1 in three digits.
    static func levelID(_ index: Int) -> String {
        CurriculumText.levelID(prefix: "ss", index: index)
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

    /// The witness stored in `entry`, as `SurfaceSonataReplay.verify` takes it (no certificate).
    static func witness(_ entry: Entry) -> SonataWitness {
        Curriculum.witness(entry)
    }

    /// The recipe of `entry`'s level and target: its amplitudes, pins, beads and cradles, its start, slack = budget −
    /// moves; no idea and no note.
    static func recipe(of entry: Entry) -> SonataRecipe {
        let level: Level = entry.level
        return SonataRecipe(amplitudes: level.amplitudes, pinned: level.pinned, target: entry.target,
                            beads: level.beads, cradleStarts: level.cradleStarts, cradleLengths: level.cradleLengths,
                            start: level.startSetting, slack: level.budget - entry.moveCount, idea: nil, note: nil)
    }

    /// The fingerprint of the "ss-key" level of `recipe` at budget 60 (the compiler's duplicate fingerprint).
    static func keyFingerprint(_ recipe: SonataRecipe) throws -> String {
        try Compiler.level(from: recipe, id: Manifest.keyID, budget: budgetCap).fingerprint
    }

    /// The seen-set members of `entries`: each one's geometry key and "ss-key" fingerprint.
    static func seenKeys(_ entries: [Entry]) throws -> Set<String> {
        var seen: Set<String> = []
        for entry in entries {
            let made: SonataRecipe = recipe(of: entry)
            seen.insert(Compiler.geometryKey(made))
            seen.insert(try keyFingerprint(made))
        }
        return seen
    }

    /// The names of the fields in which a freshly compiled slot entry differs from the stored one: the recipe (level
    /// geometry, start, target and slack), its "ss-key" fingerprint, the witness fields, repairs, slot, attempt and
    /// the authored fields. Index-dependent fields (index, id, world, tier, palette, variety) are not compared.
    static func differences(_ fresh: Entry, _ stored: Entry) throws -> [String] {
        var names: [String] = []
        let freshRecipe: SonataRecipe = recipe(of: fresh)
        let storedRecipe: SonataRecipe = recipe(of: stored)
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

    /// The solving count and certificate of `level` from its start, with the solved witness (nil unless `solved`;
    /// an undecided result is recorded as an issue).
    static func solved(_ level: Level) throws -> SonataWitness? {
        let result: SonataSolverResult = try SurfaceSonataSolver.solve(level, start: nil, budget: Compiler.workBudget)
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

    /// Every setting of the turnable patches (odometer order over the 48 values of each, pinned patches at their
    /// level values) that the public physical judgement solves, and the number of settings visited. Cost: one
    /// judgement per setting, 48^turnable.
    static func bruteForce(_ level: Level) -> (solutions: [SonataSetting], visited: Int) {
        let count: Int = level.turnablePatches.count
        var values: [Int] = Array(repeating: 0, count: count)
        var found: [SonataSetting] = []
        var visited: Int = 0
        var more: Bool = true
        while more {
            if let setting = Membrane.setting(level, values: values) {
                visited += 1
                if Membrane.physicalJudge(level, setting) == .solved { found.append(setting) }
            }
            more = false
            var digit: Int = count - 1
            while digit >= 0 {
                values[digit] += 1
                if values[digit] < patchValues {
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
    static func refusal(_ body: () throws(SonataCurriculumError) -> Void) -> SonataCurriculumError? {
        let result: Result<Void, SonataCurriculumError> = Result { () throws(SonataCurriculumError) in
            try body()
        }
        switch result {
        case .success: return nil
        case .failure(let error): return error
        }
    }

    /// The manifest of seed 1 with `shapes`, `authored` and `id`, or its refusal.
    static func refusal(shapes: [SonataBandShape], authored: [SonataRecipe],
                        id: String = "surface-sonata") -> SonataCurriculumError? {
        refusal { () throws(SonataCurriculumError) in
            _ = try Manifest(id: id, seed: 1, shapes: shapes, authored: authored)
        }
    }

    /// `shape` with other values (nil keeps the shape's own).
    static func reshaped(_ shape: SonataBandShape, name: String? = nil, patches: ClosedRange<Int>? = nil,
                         turnable: Int? = nil, beads: Int? = nil, mostBeads: Int? = nil,
                         cradleLengths: ClosedRange<Int>? = nil, frequencyShift: Int? = nil,
                         moves: ClosedRange<Int>? = nil, slack: Int? = nil, attempts: Int? = nil) -> SonataBandShape {
        SonataBandShape(name: name ?? shape.name, patches: patches ?? shape.patches,
                        turnable: turnable ?? shape.turnable, beads: beads ?? shape.beads,
                        mostBeads: mostBeads ?? shape.mostBeads, cradleLengths: cradleLengths ?? shape.cradleLengths,
                        frequencyShift: frequencyShift ?? shape.frequencyShift, moves: moves ?? shape.moves,
                        slack: slack ?? shape.slack, ideas: shape.ideas, attempts: attempts ?? shape.attempts)
    }

    /// `recipe` with other parts (nil keeps the recipe's own).
    static func rebuilt(_ recipe: SonataRecipe, amplitudes: [Int]? = nil, pinned: [Int]? = nil,
                        target: SonataSetting? = nil, cradleLengths: [Int]? = nil, start: SonataSetting? = nil,
                        slack: Int? = nil, idea: SonataIdea?? = nil, note: String?? = nil) -> SonataRecipe {
        SonataRecipe(amplitudes: amplitudes ?? recipe.amplitudes, pinned: pinned ?? recipe.pinned,
                     target: target ?? recipe.target, beads: recipe.beads, cradleStarts: recipe.cradleStarts,
                     cradleLengths: cradleLengths ?? recipe.cradleLengths, start: start ?? recipe.start,
                     slack: slack ?? recipe.slack, idea: idea ?? recipe.idea, note: note ?? recipe.note)
    }

    /// The median of `values` (non-empty).
    static func median(_ values: [Int]) -> Double {
        let sorted: [Int] = values.sorted()
        let middle: Int = sorted.count / 2
        if sorted.count % 2 == 1 { return Double(sorted[middle]) }
        return Double(sorted[middle - 1] + sorted[middle]) / 2
    }

    // MARK: Exact images (spec clarification "Exact symmetries", clarify Q3)

    /// `value` on a ring of `count`.
    static func wrapped(_ value: Int, _ count: Int) -> Int {
        (value % count + count) % count
    }

    /// The reflection x → −x: every phase p → (12 − p) mod 12 (target and start), every bead b → (24 − b) mod 24 and
    /// every cradle window [s, s + L − 1] → [−s − L + 1, −s] (start (25 − s − L) mod 24); beads re-sorted ascending
    /// with their cradles; slack kept; no idea, no note.
    static func reflected(_ recipe: SonataRecipe) -> SonataRecipe {
        var targetPhases: [Int] = []
        for phase in recipe.target.phases { targetPhases.append(wrapped(-phase, phases)) }
        var startPhases: [Int] = []
        for phase in recipe.start.phases { startPhases.append(wrapped(-phase, phases)) }
        var triples: [(bead: Int, start: Int, length: Int)] = []
        for index in 0..<recipe.beads.count {
            let length: Int = recipe.cradleLengths[index]
            triples.append((bead: wrapped(-recipe.beads[index], samples),
                            start: wrapped(1 - recipe.cradleStarts[index] - length, samples), length: length))
        }
        triples.sort { (a: (bead: Int, start: Int, length: Int), b: (bead: Int, start: Int, length: Int)) -> Bool in
            a.bead < b.bead
        }
        var beads: [Int] = []
        var starts: [Int] = []
        var lengths: [Int] = []
        for triple in triples {
            beads.append(triple.bead)
            starts.append(triple.start)
            lengths.append(triple.length)
        }
        return SonataRecipe(amplitudes: recipe.amplitudes, pinned: recipe.pinned,
                            target: SonataSetting(frequencies: recipe.target.frequencies, phases: targetPhases),
                            beads: beads, cradleStarts: starts, cradleLengths: lengths,
                            start: SonataSetting(frequencies: recipe.start.frequencies, phases: startPhases),
                            slack: recipe.slack, idea: nil, note: nil)
    }

    /// The patches in reverse order (amplitudes, target, start; pin k → count − 1 − k, sorted); beads kept; no idea,
    /// no note.
    static func reordered(_ recipe: SonataRecipe) -> SonataRecipe {
        let count: Int = recipe.amplitudes.count
        var pinned: [Int] = []
        for pin in recipe.pinned { pinned.append(count - 1 - pin) }
        pinned.sort()
        return SonataRecipe(amplitudes: Array(recipe.amplitudes.reversed()), pinned: pinned,
                            target: SonataSetting(frequencies: Array(recipe.target.frequencies.reversed()),
                                                  phases: Array(recipe.target.phases.reversed())),
                            beads: recipe.beads, cradleStarts: recipe.cradleStarts,
                            cradleLengths: recipe.cradleLengths,
                            start: SonataSetting(frequencies: Array(recipe.start.frequencies.reversed()),
                                                 phases: Array(recipe.start.phases.reversed())),
                            slack: recipe.slack, idea: nil, note: nil)
    }

    /// Whether `twin` passes the authored check with nothing seen and is refused `duplicate` once `key` is seen.
    static func expectRefusedTwin(_ twin: SonataRecipe, key: String, band: Int, label: String) {
        var fresh: Set<String> = []
        let accepted: SonataCurriculumError? = refusal { () throws(SonataCurriculumError) in
            _ = try Compiler.checkAuthored(twin, index: 0, band: band, seen: &fresh)
        }
        #expect(accepted == nil, "\(label): \(String(describing: accepted))")
        var seen: Set<String> = [key]
        let refused: SonataCurriculumError? = refusal { () throws(SonataCurriculumError) in
            _ = try Compiler.checkAuthored(twin, index: 0, band: band, seen: &seen)
        }
        #expect(refused == .recipe(index: 0, reason: "duplicate"), "\(label)")
        #expect(refused?.reasonCode == "r3-g14.curriculum", "\(label)")
    }

    // MARK: Standard manifest

    @Test func standardManifestShape() {
        let standard: Manifest = Manifest.standard
        #expect(standard.id == "surface-sonata")
        #expect(standard.seed == Self.standardSeed)
        #expect(CurriculumText.seedHex(standard.seed) == "0000ee33507247b6")
        #expect(Curriculum.schema == 1)
        #expect(Curriculum.resourceName == "SurfaceSonataCurriculum")
        #expect(Manifest.perBand == 20)
        #expect(Manifest.authoredPerBand == 2)
        #expect(Manifest.bandCount == 5)
        #expect(Manifest.maxNoteLength == 80)
        #expect(Manifest.maxIDLength == 64)
        #expect(standard.shapes.count == 5)
        #expect(standard.authored.count == 10)
        // The spec's band table.
        let names: [String] = ["single-voice", "held-note", "duet", "wide-chord", "full-sonata"]
        let patches: [ClosedRange<Int>] = [1...1, 2...2, 2...3, 3...3, 3...4]
        let turnable: [Int] = [1, 1, 2, 2, 3]
        let beads: [Int] = [1, 2, 2, 3, 3]
        let mostBeads: [Int] = [2, 2, 4, 4, 4]
        let cradles: [ClosedRange<Int>] = [1...1, 1...1, 1...1, 1...2, 1...1]
        let shifts: [Int] = [0, 3, 3, 3, 3]
        let moves: [ClosedRange<Int>] = [2...4, 3...6, 5...9, 7...12, 10...16]
        let slack: [Int] = [4, 4, 3, 3, 2]
        for band in 0..<standard.shapes.count {
            let shape: SonataBandShape = standard.shapes[band]
            #expect(shape.name == names[band], "band \(band)")
            #expect(shape.patches == patches[band], "band \(band)")
            #expect(shape.turnable == turnable[band], "band \(band)")
            #expect(shape.beads == beads[band], "band \(band)")
            #expect(shape.mostBeads == mostBeads[band], "band \(band)")
            #expect(shape.cradleLengths == cradles[band], "band \(band)")
            #expect(shape.frequencyShift == shifts[band], "band \(band)")
            #expect(shape.moves == moves[band], "band \(band)")
            #expect(shape.slack == slack[band], "band \(band)")
            #expect(shape.attempts == 2_000, "band \(band)")
            #expect(shape.moves.upperBound + shape.slack <= Self.budgetCap, "band \(band)")
            // A band's generated ideas are those introduced in it or earlier (spec table "Allowed").
            var expected: Set<SonataIdea> = []
            for (idea, introduced) in Self.introductionBand where introduced <= band { expected.insert(idea) }
            #expect(shape.ideas == expected, "band \(band)")
        }
        var ideas: [SonataIdea?] = []
        for recipe in standard.authored { ideas.append(recipe.idea) }
        let expectedIdeas: [SonataIdea?] = Self.authoredIdeas
        #expect(ideas == expectedIdeas)
        for index in 0..<standard.authored.count {
            let recipe: SonataRecipe = standard.authored[index]
            let note: String = recipe.note ?? ""
            #expect(!note.isEmpty && note.count <= Manifest.maxNoteLength, "\(note)")
            #expect(recipe.pinned == recipe.pinned.sorted(), "authored \(index) pins not sorted")
            #expect(recipe.beads == recipe.beads.sorted(), "authored \(index) beads not sorted")
            #expect(recipe.start != recipe.target, "authored \(index)")
            #expect(recipe.start.frequencies.count == recipe.amplitudes.count, "authored \(index)")
            #expect(recipe.target.phases.count == recipe.amplitudes.count, "authored \(index)")
            #expect(recipe.slack == Self.authoredSlack[index], "authored \(index)")
        }
    }

    // MARK: Authored recipes (clarify Q5; T-R03G1403-020)

    /// Each authored recipe is unique as written: the exact screen finds no competitor, the solver counts 1 solution
    /// at the target in the stated moves with a certificate re-checked to 1 and a contrast; the ideas it uses are
    /// its band's or earlier and include its own; authored 8's contrast teeters, authored 9's and 10's collide.
    @Test(arguments: 0..<10) func authoredRecipeIsUniqueAsWritten(index: Int) throws {
        let recipe: SonataRecipe = Manifest.standard.authored[index]
        let band: Int = index / Manifest.authoredPerBand
        #expect(recipe.idea == Self.authoredIdeas[index], "authored \(index)")
        let level: Level = try Compiler.level(from: recipe, id: Manifest.keyID, budget: Self.budgetCap)
        #expect(level.startSetting == recipe.start, "authored \(index)")
        #expect(Membrane.physicalJudge(level, recipe.target) == .solved, "authored \(index)")
        #expect(Compiler.screen(recipe) == nil, "authored \(index) has a competitor")
        let witness: SonataWitness = try #require(try Self.solved(level), "authored \(index)")
        #expect(witness.solutionCount == 1, "authored \(index) solutions \(witness.solutionCount)")
        #expect(witness.target == recipe.target, "authored \(index)")
        #expect(witness.moveCount == Self.authoredMoves[index], "authored \(index) moves \(witness.moveCount)")
        let certificate: ProductRefutation = try #require(witness.certificate, "authored \(index) no certificate")
        #expect(try Replay.verifyCertificate(level, certificate) == 1, "authored \(index)")
        let contrast: SonataContrast = try #require(witness.contrast, "authored \(index) has no contrast")
        print("PROBE curriculum-authored-contrast \(index) \(contrast.reason.canonicalText)")
        #expect(contrast.reason.canonicalText == Self.authoredContrasts[index], "authored \(index) contrast")
        if case .unsettled(let teetering, _, let colliding) = contrast.reason {
            if recipe.idea == .teeter { #expect(!teetering.isEmpty, "authored \(index)") }
            if recipe.idea == .trio || recipe.idea == .clash { #expect(!colliding.isEmpty, "authored \(index)") }
        } else {
            Issue.record("authored \(index) contrast \(contrast.reason.canonicalText)")
        }
        let used: Set<SonataIdea> = Compiler.ideas(level, witness: witness)
        #expect(used.contains(.settle), "authored \(index)")
        if let idea = recipe.idea { #expect(used.contains(idea), "authored \(index) does not use \(idea)") }
        for idea in used {
            let introduced: Int = Self.introductionBand[idea] ?? Int.max
            #expect(introduced <= band, "authored \(index) uses \(idea) before band \(introduced)")
        }
    }

    // MARK: Catalog (SC-001; T-R03G1403-011)

    @Test func catalogShapeAndIDs() throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.id == "surface-sonata")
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
            if entry.authored {
                #expect(entry.slot == position, "\(entry.level.id) slot \(entry.slot)")
                #expect(entry.attempt == 0, "\(entry.level.id)")
            } else {
                let attempts: Int = Manifest.standard.shapes[entry.band].attempts
                #expect((0..<attempts).contains(entry.attempt), "\(entry.level.id) attempt \(entry.attempt)")
            }
        }
        // Every generated slot 2 … 19 of a band appears exactly once.
        for band in 0..<Manifest.bandCount {
            var slots: [Int] = []
            for entry in try Self.storedBand(band) where !entry.authored { slots.append(entry.slot) }
            let expected: [Int] = Array(Manifest.authoredPerBand..<Manifest.perBand)
            #expect(slots.sorted() == expected, "band \(band) slots \(slots)")
        }
        #expect(Self.levelID(0) == "ss-001")
        #expect(Self.levelID(99) == "ss-100")
        var rejected: Int = 0
        for (_, count) in catalog.rejections { rejected += count }
        print("PROBE curriculum-rejections \(rejected) \(catalog.rejections)")
    }

    /// SC-R03G1403-001: every witness verifies; its actions (turns, then their own commit) replay through the public
    /// play to `solved` at the target with moveCount = turns.count ≤ budget ≤ 60; the contrast breaks the membrane
    /// with the stored judgement; moves lie in the band's range (authored: 1 … 27).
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
            let actions: [SurfaceSonataAction] = Replay.actions(for: Self.witness(entry), in: level)
            #expect(actions.count == entry.moveCount + 1, "\(id)")
            for action in actions {
                if case .failure(let rejection) = play.apply(action) {
                    Issue.record("\(id) refuses \(action): \(rejection)")
                }
            }
            #expect(play.outcome == .solved, "\(id)")
            #expect(play.setting == entry.target, "\(id)")
            #expect(play.moves == entry.moveCount, "\(id)")
            #expect(play.moves <= level.budget && level.budget <= Self.budgetCap, "\(id)")

            let contrast: SonataContrast = try #require(entry.contrast, "\(id) has no contrast")
            let moved: SonataSetting = try #require(Puzzle(level: level).apply(contrast.move, to: entry.target),
                                                    "\(id)")
            let judgement: SonataJudgement = Membrane.physicalJudge(level, moved)
            #expect(judgement != .solved, "\(id)")
            #expect(judgement == contrast.reason, "\(id)")
        }
    }

    // MARK: Variety (FR-011; T-R03G1403-011)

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

    // MARK: Uniqueness (SC-002; T-R03G1403-018)

    /// One stored level against the solver: solved with exactly one solution, the stored target, turns, work and
    /// contrast; the certificate re-checks to 1; the exact screen finds no competitor.
    static func checkUnique(_ entry: Entry) throws {
        let level: Level = entry.level
        let id: String = level.id
        let found: SonataWitness = try #require(try solved(level), "\(id)")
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

    /// The brute force over every setting of the turnable patches with the public physical judgement and
    /// `PuzzleValidator.certify` agree with count 1 on every level of bands 1 … 4 and on the first 4 levels of band 5
    /// (catalog indices 0 … 83).
    @Test(arguments: 0..<84) func bruteForceAndCertify(index: Int) throws {
        let entry: Entry = try Self.storedEntry(index)
        let level: Level = entry.level
        let inScope: Bool = entry.band < Self.bruteForceBands
            || index - Self.bandStart(entry.band) < Self.bruteForceBandFive
        #expect(inScope, "\(level.id)")

        let found: (solutions: [SonataSetting], visited: Int) = Self.bruteForce(level)
        let expected: [SonataSetting] = [entry.target]
        #expect(found.solutions == expected, "\(level.id): solving settings \(found.solutions)")
        #expect(found.visited == level.settingCount, "\(level.id)")

        // Every setting lies within 9 turns per turnable patch (3 frequency steps, 6 phase steps) of the start; the
        // validator never moves on from the solving setting, so a setting beyond it may need a detour of 2 turns.
        // A depth of 9 per patch plus 4 reaches the whole space.
        let puzzle: Puzzle = Puzzle(level: level)
        let turnable: Int = level.turnablePatches.count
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

    /// SC-R03G1403-003: a reflected, a patch-reordered and a both copy of the first generated level of band 3 share
    /// the level's geometry key, solve only at their mapped target, pass the authored check on their own and are
    /// refused `duplicate` once the key is known. Each copy is checked against the last band, where every idea is
    /// taught, so only the key decides.
    @Test func copiesShareTheKeyAndAreRefused() throws {
        let entry: Entry = try Self.storedEntry(Self.bandStart(2) + Manifest.authoredPerBand)
        let level: Level = entry.level
        let original: SonataRecipe = Self.recipe(of: entry)
        try #require(original.amplitudes.count >= 2, "\(level.id) has one patch")
        let rebuiltLevel: Level = try Compiler.level(from: original, id: level.id, budget: level.budget)
        #expect(rebuiltLevel == level, "the recipe of \(level.id) does not rebuild it")
        let key: String = Compiler.geometryKey(original)
        let fingerprint: String = try Self.keyFingerprint(original)

        var copies: [(String, SonataRecipe, Bool)] = []
        copies.append(("reflected", Self.reflected(original), false))
        copies.append(("reordered", Self.reordered(original), true))
        copies.append(("both", Self.reordered(Self.reflected(original)), false))

        for (name, twin, changesFingerprint) in copies {
            let label: String = "\(name) copy of \(level.id)"
            let built: Level = try Compiler.level(from: twin, id: level.id, budget: level.budget)
            let twinFingerprint: String = try Self.keyFingerprint(twin)
            if twinFingerprint == fingerprint { print("PROBE curriculum-twin-self-image \(label)") }
            if changesFingerprint { #expect(twinFingerprint != fingerprint, "\(label)") }
            #expect(Compiler.geometryKey(twin) == key, "\(label)")
            #expect(Membrane.physicalJudge(built, twin.target) == .solved, "\(label)")
            let found: (solutions: [SonataSetting], visited: Int) = Self.bruteForce(built)
            let expected: [SonataSetting] = [twin.target]
            #expect(found.solutions == expected, "\(label)")
            let witness: SonataWitness = try #require(try Self.solved(built), "\(label)")
            #expect(witness.moveCount == entry.moveCount, "\(label)")
            Self.expectRefusedTwin(twin, key: key, band: Self.lastBand, label: label)
        }
    }

    // MARK: Digest and resource (SC-004; T-R03G1403-014)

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
            for patch in 0..<entry.target.frequencies.count {
                parts.append("f\(patch)=\(entry.target.frequencies[patch]),p\(patch)=\(entry.target.phases[patch])")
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

    /// Band 5, one case per generated slot 2 … 19 (research D5): `compileSlot` with the keys and "ss-key" fingerprints
    /// of the band's authored levels and of the stored generated entries of earlier slots equals the stored entry of
    /// that slot.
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

    /// US2 scenario 2 (band 1 only): another seed changes a generated band-1 level and none of band 1's authored
    /// levels.
    @Test func anotherSeedChangesOnlyGeneratedLevels() throws {
        let standard: Manifest = Manifest.standard
        let other: Manifest = try #require(Self.reseeded(standard.seed ^ 1))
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
            let decoded: Result<Curriculum, SonataCurriculumError> = Result { () throws(SonataCurriculumError) in
                try Curriculum.decode(catalog.encoded())
            }
            #expect((try? decoded.get()) == catalog, "seed \(manifest.seed)")
        }
    }

    // MARK: Teaching (SC-005, SC-006; T-R03G1403-020)

    @Test func authoredLevelsOpenEachBand() throws {
        let catalog: Curriculum = try Self.catalog()
        let authored: [SonataRecipe] = Manifest.standard.authored
        for band in 0..<Manifest.bandCount {
            for position in 0..<Manifest.perBand {
                let entry: Entry = catalog.entries[Self.bandStart(band) + position]
                guard position < Manifest.authoredPerBand else {
                    #expect(entry.idea == nil && entry.note == nil, "\(entry.level.id)")
                    #expect(!entry.authored, "\(entry.level.id)")
                    continue
                }
                let recipeIndex: Int = band * Manifest.authoredPerBand + position
                let recipe: SonataRecipe = authored[recipeIndex]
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
            }
        }
    }

    @Test func noIdeaBeforeItsIntroduction() throws {
        let catalog: Curriculum = try Self.catalog()
        for index in 0..<Self.authoredIdeas.count {
            let catalogIndex: Int = Self.bandStart(index / Manifest.authoredPerBand) + index % Manifest.authoredPerBand
            #expect(catalog.entries[catalogIndex].idea == Self.authoredIdeas[index], "authored \(index)")
        }
        var counts: [SonataIdea: Int] = [:]
        for entry in catalog.entries {
            let used: Set<SonataIdea> = Compiler.ideas(entry.level, witness: Self.witness(entry))
            #expect(used.contains(.settle), "\(entry.level.id)")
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
            let shape: SonataBandShape = Manifest.standard.shapes[band]
            for value in moves { #expect(shape.moves.contains(value), "band \(band) moves \(value)") }
            medians.append(Self.median(moves))
        }
        print("PROBE curriculum-band-medians \(medians)")
        for band in 1..<medians.count {
            #expect(medians[band - 1] < medians[band], "medians \(medians)")
        }
    }

    // MARK: Refusals and exhaustion (SC-007; T-R03G1403-022)

    /// A copy of `recipe` whose pinned patch `patch` starts at another phase while the target keeps the old one: the
    /// membrane at the target is unchanged (the judgement reads the setting's own values for every patch), so the
    /// target still solves and only the pin rule refuses it; nil when no start phase builds a level.
    static func pinBroken(_ recipe: SonataRecipe, patch: Int) -> SonataRecipe? {
        for shift in 1..<phases {
            var startPhases: [Int] = recipe.start.phases
            startPhases[patch] = wrapped(startPhases[patch] + shift, phases)
            let start: SonataSetting = SonataSetting(frequencies: recipe.start.frequencies, phases: startPhases)
            let candidate: SonataRecipe = rebuilt(recipe, start: start)
            let level: Level
            do throws(SurfaceSonataError) {
                level = try Compiler.level(from: candidate, id: Manifest.keyID, budget: budgetCap)
            } catch {
                continue
            }
            if Membrane.physicalJudge(level, candidate.target) == .solved { return candidate }
        }
        return nil
    }

    /// Counterexample 1 as an authored recipe: amplitudes [2, 2], both turnable, target frequencies [1, 3] phases
    /// [2, 7], start frequencies [2, 3] phases [4, 7], beads [0, 3, 8, 12] with length-1 cradles at the target rests
    /// [0, 7, 8, 15]. The target solves (as does its swap), so only the twin rule refuses it.
    static let twinRecipe: SonataRecipe = SonataRecipe(
        amplitudes: [2, 2], pinned: [], target: SonataSetting(frequencies: [1, 3], phases: [2, 7]),
        beads: [0, 3, 8, 12], cradleStarts: [0, 7, 8, 15], cradleLengths: [1, 1, 1, 1],
        start: SonataSetting(frequencies: [2, 3], phases: [4, 7]), slack: 3, idea: .pair,
        note: "Two equal patches can trade places.")

    @Test func manifestRefusalsCarryTheReasonCode() throws {
        let standard: Manifest = Manifest.standard
        let shapes: [SonataBandShape] = standard.shapes
        let authored: [SonataRecipe] = standard.authored
        var shapes4: [SonataBandShape] = shapes
        shapes4.removeLast()
        var authored9: [SonataRecipe] = authored
        authored9.removeLast()

        // Shape refusals, one per field and bound, in the check order.
        var shapeCases: [(Int, SonataBandShape, String)] = []
        shapeCases.append((0, Self.reshaped(shapes[0], name: ""), "name"))
        shapeCases.append((0, Self.reshaped(shapes[0], name: String(repeating: "b", count: 33)), "name"))
        shapeCases.append((1, Self.reshaped(shapes[1], patches: 0...2), "patches"))
        shapeCases.append((4, Self.reshaped(shapes[4], patches: 3...5), "patches"))
        shapeCases.append((0, Self.reshaped(shapes[0], turnable: 0), "turnable"))
        shapeCases.append((4, Self.reshaped(shapes[4], patches: 4...4, turnable: 4), "turnable"))
        shapeCases.append((2, Self.reshaped(shapes[2], turnable: 3), "turnable"))
        shapeCases.append((1, Self.reshaped(shapes[1], beads: 0), "beads"))
        shapeCases.append((3, Self.reshaped(shapes[3], beads: 5, mostBeads: 5), "beads"))
        shapeCases.append((3, Self.reshaped(shapes[3], mostBeads: 2), "mostBeads"))
        shapeCases.append((3, Self.reshaped(shapes[3], mostBeads: 5), "mostBeads"))
        shapeCases.append((3, Self.reshaped(shapes[3], cradleLengths: 0...2), "cradleLengths"))
        shapeCases.append((3, Self.reshaped(shapes[3], cradleLengths: 1...7), "cradleLengths"))
        shapeCases.append((1, Self.reshaped(shapes[1], frequencyShift: -1), "frequencyShift"))
        shapeCases.append((1, Self.reshaped(shapes[1], frequencyShift: 4), "frequencyShift"))
        shapeCases.append((3, Self.reshaped(shapes[3], moves: 0...3), "moves"))
        shapeCases.append((3, Self.reshaped(shapes[3], moves: 7...28), "moves"))
        shapeCases.append((4, Self.reshaped(shapes[4], slack: 11), "slack"))
        shapeCases.append((4, Self.reshaped(shapes[4], slack: -1), "slack"))
        shapeCases.append((0, Self.reshaped(shapes[0], attempts: 0), "attempts"))
        shapeCases.append((4, Self.reshaped(shapes[4], attempts: 10_001), "attempts"))

        // Recipe refusals on agent E's recipes; only rules the recipes must follow are assumed (authored 4 pins
        // patch 1, as clarify Q5 states).
        var recipeCases: [(Int, SonataRecipe, String)] = []
        recipeCases.append((0, Self.rebuilt(authored[0], amplitudes: [5]), "r3-g14.amplitude"))
        var longCradles: [Int] = authored[1].cradleLengths
        longCradles[0] = 7
        recipeCases.append((1, Self.rebuilt(authored[1], cradleLengths: longCradles), "r3-g14.cradle"))
        recipeCases.append((1, Self.rebuilt(authored[1], pinned: [0]), "r3-g14.pinned"))
        // A target that does not solve (the level's start never does), one with a patch too many, one off the ring.
        recipeCases.append((1, Self.rebuilt(authored[1], target: authored[1].start), "target"))
        var longerFrequencies: [Int] = authored[2].target.frequencies
        longerFrequencies.append(1)
        var longerPhases: [Int] = authored[2].target.phases
        longerPhases.append(0)
        recipeCases.append((2, Self.rebuilt(authored[2], target: SonataSetting(frequencies: longerFrequencies,
                                                                               phases: longerPhases)), "target"))
        var offRing: [Int] = authored[2].target.phases
        offRing[0] += Self.phases
        recipeCases.append((2, Self.rebuilt(authored[2], target: SonataSetting(
            frequencies: authored[2].target.frequencies, phases: offRing)), "target"))
        // A pinned patch whose start differs from its target.
        let pin: Int = try #require(authored[3].pinned.first, "authored 4 has no pinned patch")
        let unpinned: SonataRecipe = try #require(Self.pinBroken(authored[3], patch: pin))
        recipeCases.append((3, unpinned, "pinned"))
        // Two turnable patches of equal amplitude (counterexample 1).
        recipeCases.append((4, Self.twinRecipe, "twin"))
        // A start equal to the target solves, which the level itself refuses before the "start" check.
        recipeCases.append((5, Self.rebuilt(authored[5], start: authored[5].target), "r3-g14.startSolved"))
        recipeCases.append((6, Self.rebuilt(authored[6], slack: 11), "slack"))
        recipeCases.append((6, Self.rebuilt(authored[6], slack: -1), "slack"))
        let missingIdea: SonataIdea? = nil
        recipeCases.append((7, Self.rebuilt(authored[7], idea: .some(missingIdea)), "idea"))
        let tooLong: String? = String(repeating: "n", count: 81)
        recipeCases.append((8, Self.rebuilt(authored[8], note: .some(tooLong)), "note"))
        let empty: String? = ""
        recipeCases.append((9, Self.rebuilt(authored[9], note: .some(empty)), "note"))
        let missingNote: String? = nil
        recipeCases.append((0, Self.rebuilt(authored[0], note: .some(missingNote)), "note"))

        var cases: [(SonataCurriculumError?, SonataCurriculumError)] = []
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: "Surface_Sonata"), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: ""), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: String(repeating: "s", count: 65)),
                      .manifest("id")))
        cases.append((Self.refusal(shapes: shapes4, authored: authored), .manifest("shapes")))
        cases.append((Self.refusal(shapes: shapes, authored: authored9), .manifest("authored")))
        for (band, shape, reason) in shapeCases {
            var list: [SonataBandShape] = shapes
            list[band] = shape
            cases.append((Self.refusal(shapes: list, authored: authored), .shape(band: band, reason: reason)))
        }
        for (index, recipe, reason) in recipeCases {
            var list: [SonataRecipe] = authored
            list[index] = recipe
            cases.append((Self.refusal(shapes: shapes, authored: list), .recipe(index: index, reason: reason)))
        }
        // The id is checked before the shapes, the shape count before the recipe count, the shapes before the
        // recipes, an earlier band before a later one, an earlier recipe before a later one.
        var both: [SonataBandShape] = shapes
        both[4] = Self.reshaped(shapes[4], slack: 11)
        var bothRecipes: [SonataRecipe] = authored
        bothRecipes[0] = Self.rebuilt(authored[0], slack: 11)
        bothRecipes[9] = Self.rebuilt(authored[9], amplitudes: [5, 5, 5])
        cases.append((Self.refusal(shapes: both, authored: bothRecipes, id: "Sonata"), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes4, authored: authored9), .manifest("shapes")))
        cases.append((Self.refusal(shapes: both, authored: bothRecipes), .shape(band: 4, reason: "slack")))
        both[1] = Self.reshaped(shapes[1], attempts: 10_001)
        cases.append((Self.refusal(shapes: both, authored: bothRecipes), .shape(band: 1, reason: "attempts")))
        cases.append((Self.refusal(shapes: shapes, authored: bothRecipes), .recipe(index: 0, reason: "slack")))
        // Within one shape the earlier field is named first (moves before slack before attempts).
        let many: SonataBandShape = Self.reshaped(shapes[2], moves: 0...3, slack: 11, attempts: 10_001)
        var manyList: [SonataBandShape] = shapes
        manyList[2] = many
        cases.append((Self.refusal(shapes: manyList, authored: authored), .shape(band: 2, reason: "moves")))
        // Within one recipe the level rules come first (a refused level before a bad slack and note).
        var worst: [SonataRecipe] = authored
        worst[3] = Self.rebuilt(authored[3], amplitudes: [5, 1], slack: 11, note: .some(tooLong))
        cases.append((Self.refusal(shapes: shapes, authored: worst), .recipe(index: 3, reason: "r3-g14.amplitude")))

        #expect(cases.count >= 6)
        for (found, expected) in cases {
            #expect(found == expected)
            #expect(found?.reasonCode == "r3-g14.curriculum")
        }
        #expect(Self.refusal(shapes: shapes, authored: authored) == nil)
        #expect(Self.refusal(shapes: shapes, authored: authored, id: String(repeating: "s", count: 64)) == nil)
    }

    @Test func oneAttemptBandIsExhausted() throws {
        let standard: Manifest = Manifest.standard
        var shapes: [SonataBandShape] = standard.shapes
        // One turnable patch lies at most 9 turns (3 frequency, 6 phase) from the target: no start is 20 … 27 away.
        shapes[0] = Self.reshaped(shapes[0], moves: 20...27, attempts: 1)
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: shapes,
                                              authored: standard.authored)
        let found: SonataCurriculumError? = Self.refusal { () throws(SonataCurriculumError) in
            _ = try Compiler.compileBand(manifest, band: 0)
        }
        #expect(found?.reasonCode == "r3-g14.curriculum")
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
        let whole: SonataCurriculumError? = Self.refusal { () throws(SonataCurriculumError) in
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
        var inputs: [(Data, SonataCurriculumError)] = []
        inputs.append((schemaTwo, .schema(2)))
        inputs.append((tampered, .digest))
        inputs.append((shortSeed, .resource))
        inputs.append((upperSeed, .resource))
        inputs.append((malformed, .resource))
        inputs.append((placeholder, .resource))
        for (data, expected) in inputs {
            let found: SonataCurriculumError? = Self.refusal { () throws(SonataCurriculumError) in
                _ = try Curriculum.decode(data)
            }
            #expect(found == expected)
            #expect(found?.reasonCode == "r3-g14.curriculum")
        }
        let accepted: SonataCurriculumError? = Self.refusal { () throws(SonataCurriculumError) in
            _ = try Curriculum.decode(empty.encoded())
        }
        #expect(accepted == nil)
    }

    /// The stored row text `["<dial id>",<direction>]` of `turn` on `level`.
    static func rowText(_ turn: DialTurn, level: Level) throws -> String {
        let dial: String = try #require(Membrane.dialID(level, control: turn.control))
        return "[\"\(dial)\",\(turn.direction)]"
    }

    /// The stored text `{"frequencies":[…],"phases":[…]}` of `setting`.
    static func settingText(_ setting: SonataSetting) -> String {
        "{\"frequencies\":[" + CurriculumText.joined(setting.frequencies) + "],\"phases\":["
            + CurriculumText.joined(setting.phases) + "]}"
    }

    /// The decode refusal of `text`, or nil when it decodes.
    static func decodeRefusal(_ text: String) -> SonataCurriculumError? {
        refusal { () throws(SonataCurriculumError) in
            _ = try Curriculum.decode(Data(text.utf8))
        }
    }

    /// A stored entry whose level is noncanonical or out of range, whose turn or contrast row names no dial of a
    /// turnable patch, has a direction other than ±1 or is malformed, whose move count, contrast text, idea, target,
    /// world, tier, slot, attempt or repairs is wrong, or whose witness does not verify is refused as `resource`; a
    /// tampered digest as `digest`. The entry is the first stored one (authored 1: one patch, idea, note, contrast);
    /// a pinned dial is tried on authored 4 (patch 1 pinned).
    @Test func malformedStoredEntriesAreRefused() throws {
        let entry: Entry = try Self.storedEntry(0)
        let level: Level = entry.level
        let single: Curriculum = Curriculum(id: Manifest.standard.id, seed: Manifest.standard.seed, entries: [entry],
                                            rejections: [:])
        let text: String = String(decoding: single.encoded(), as: UTF8.self)
        var bad: [String] = []

        // Turn rows: a direction of 2, 0 or −2, a dial of a patch the level lacks, malformed ids, 1 or 3 values, a
        // number for the id.
        let turn: DialTurn = try #require(entry.turns.first)
        let row: String = "\"turns\":[" + (try Self.rowText(turn, level: level))
        #expect(text.contains(row))
        let dial: String = try #require(Membrane.dialID(level, control: turn.control))
        let directions: [Int] = [2, 0, -2]
        for direction in directions {
            bad.append(text.replacingOccurrences(of: row, with: "\"turns\":[[\"\(dial)\",\(direction)]"))
        }
        let ids: [String] = ["f9", "p9", "q0", "P0", "p", "f", "p00", "p-0", "p+0", "", " p0", "p0 "]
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
        bad.append(text.replacingOccurrences(of: idea, with: "\"idea\":\"fugue\""))

        // Contrast: a reason text other than the judgement the level gives, and a turn row it does not allow.
        let contrast: SonataContrast = try #require(entry.contrast)
        let reason: String = "\"reason\":\"" + contrast.reason.canonicalText + "\""
        #expect(text.contains(reason))
        bad.append(text.replacingOccurrences(of: reason, with: "\"reason\":\"solved\""))
        bad.append(text.replacingOccurrences(of: reason, with: "\"reason\":\"impossible\""))
        bad.append(text.replacingOccurrences(of: reason, with: "\"reason\":\"unsettled:9::\""))
        bad.append(text.replacingOccurrences(of: reason, with: "\"reason\":\""
                                                + contrast.reason.canonicalText + " \""))
        let contrastRow: String = "\"turn\":" + (try Self.rowText(contrast.move, level: level))
        #expect(text.contains(contrastRow))
        let contrastDial: String = try #require(Membrane.dialID(level, control: contrast.move.control))
        bad.append(text.replacingOccurrences(of: contrastRow, with: "\"turn\":[\"\(contrastDial)\",2]"))
        bad.append(text.replacingOccurrences(of: contrastRow, with: "\"turn\":[\"f9\","
                                                + "\(contrast.move.direction)]"))
        bad.append(text.replacingOccurrences(of: contrastRow, with: "\"turn\":[\"\(contrastDial)\"]"))
        // A frequency turn past a stop is refused by the membrane at the target.
        if entry.target.frequencies[0] == SurfaceSonataLevel.frequencyRange.lowerBound {
            bad.append(text.replacingOccurrences(of: contrastRow, with: "\"turn\":[\"f0\",-1]"))
        }

        // Target: the start (a setting that does not solve, so the witness does not verify), a patch too many and a
        // phase outside 0 … 11.
        let target: String = "\"target\":" + Self.settingText(entry.target) + ","
        #expect(text.contains(target))
        bad.append(text.replacingOccurrences(of: target, with: "\"target\":"
                                                + Self.settingText(level.startSetting) + ","))
        var longer: SonataSetting = entry.target
        longer.frequencies.append(1)
        longer.phases.append(0)
        bad.append(text.replacingOccurrences(of: target, with: "\"target\":" + Self.settingText(longer) + ","))
        var outside: SonataSetting = entry.target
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
        let levelStart: String = "\"level\":{\"amplitudes\":["
        #expect(text.contains(levelStart))
        bad.append(text.replacingOccurrences(of: levelStart, with: "\"level\":{\"aaa\":0,\"amplitudes\":["))
        // A budget of 0 is refused by the level rules; a budget below the move count makes the play refuse a turn,
        // so the witness does not verify.
        let budget: String = "\"budget\":\(level.budget),"
        #expect(text.contains(budget))
        bad.append(text.replacingOccurrences(of: budget, with: "\"budget\":0,"))
        if entry.moveCount >= 2 {
            bad.append(text.replacingOccurrences(of: budget, with: "\"budget\":\(entry.moveCount - 1),"))
        }

        // A turn row on a pinned patch's dial (authored 4 pins patch 1).
        let pinnedEntry: Entry = try Self.storedEntry(Self.bandStart(1) + 1)
        let pinnedPatch: Int = try #require(pinnedEntry.level.pinned.first, "\(pinnedEntry.level.id) pins nothing")
        let pinnedSingle: Curriculum = Curriculum(id: Manifest.standard.id, seed: Manifest.standard.seed,
                                                  entries: [pinnedEntry], rejections: [:])
        let pinnedText: String = String(decoding: pinnedSingle.encoded(), as: UTF8.self)
        let pinnedTurn: DialTurn = try #require(pinnedEntry.turns.first)
        let pinnedRow: String = "\"turns\":[" + (try Self.rowText(pinnedTurn, level: pinnedEntry.level))
        #expect(pinnedText.contains(pinnedRow))
        var pinnedBad: [String] = []
        for kind in ["f", "p"] {
            pinnedBad.append(pinnedText.replacingOccurrences(
                of: pinnedRow, with: "\"turns\":[[\"\(kind)\(pinnedPatch)\",\(pinnedTurn.direction)]"))
        }
        #expect(Self.decodeRefusal(pinnedText) == nil)
        for corrupted in pinnedBad {
            #expect(corrupted != pinnedText)
            #expect(Self.decodeRefusal(corrupted) == .resource)
        }

        for corrupted in bad {
            #expect(corrupted != text)
            // The entry checks run before the digest check, so each corruption is refused as `resource`.
            let found: SonataCurriculumError? = Self.decodeRefusal(corrupted)
            #expect(found == .resource, "\(String(describing: found))")
            #expect(found?.reasonCode == "r3-g14.curriculum")
        }
        let zeros: String = String(repeating: "0", count: 64)
        let tampered: String = text.replacingOccurrences(of: single.digest, with: zeros)
        #expect(Self.decodeRefusal(tampered) == .digest)
        #expect(Self.decodeRefusal(text) == nil)
    }

    /// The stored-text helpers on the shared fixture r03-g14-fx-small (3 patches, patch 2 pinned): rows parse only as
    /// a turnable patch's canonical dial id with direction ±1; a contrast reason must be the failing judgement the
    /// level gives.
    @Test func storedTextRoundTrips() throws {
        let level: Level = try SonataFixtures.fxSmall()
        #expect(Curriculum.turn(id: "f0", direction: 1, level: level) == DialTurn(control: 0, direction: 1))
        #expect(Curriculum.turn(id: "p0", direction: -1, level: level) == DialTurn(control: 1, direction: -1))
        #expect(Curriculum.turn(id: "f1", direction: -1, level: level) == DialTurn(control: 2, direction: -1))
        #expect(Curriculum.turn(id: "p1", direction: 1, level: level) == DialTurn(control: 3, direction: 1))
        var refused: [(String, Int)] = []
        refused.append(("f2", 1))
        refused.append(("p2", -1))
        refused.append(("f3", 1))
        refused.append(("p3", 1))
        refused.append(("f00", 1))
        refused.append(("F0", 1))
        refused.append(("f", 1))
        refused.append(("f-0", 1))
        refused.append(("", 1))
        refused.append(("p0 ", 1))
        refused.append(("x0", 1))
        refused.append(("f0", 0))
        refused.append(("f0", 2))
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

        let target: SonataSetting = SonataFixtures.fxSolution
        #expect(Membrane.physicalJudge(level, target) == .solved)
        let turn: DialTurn = try #require(DialTurn(control: 1, direction: 1))
        let moved: SonataSetting = try #require(Membrane.turned(level, target, turn))
        let judgement: SonataJudgement = Membrane.physicalJudge(level, moved)
        #expect(judgement != .solved)
        let text: String = judgement.canonicalText
        let found: SonataContrast? = Curriculum.contrast(turn: turn, reason: text, target: target, level: level)
        #expect(found == SonataContrast(move: turn, reason: judgement))
        var reasons: [String] = ["", "solved", "impossible", "unsettled", "unsettled:9::", text + " ", " " + text]
        reasons.append(text.uppercased())
        for reason in reasons {
            #expect(Curriculum.contrast(turn: turn, reason: reason, target: target, level: level) == nil, "\(reason)")
        }
        // Turns the membrane refuses at the target: a pinned patch's dials, a frequency past 4 (patch 0 is at 4).
        var refusedTurns: [DialTurn] = []
        refusedTurns.append(try #require(DialTurn(control: 4, direction: 1)))
        refusedTurns.append(try #require(DialTurn(control: 5, direction: -1)))
        refusedTurns.append(try #require(DialTurn(control: 0, direction: 1)))
        for refusedTurn in refusedTurns {
            #expect(Curriculum.contrast(turn: refusedTurn, reason: text, target: target, level: level) == nil,
                    "\(refusedTurn)")
        }
        // The changed solver entries of the fixture's solution: f0 4 → 4 kept, p0 2 → 1, f1 1 → 3, p1 3 → 2.
        #expect(Curriculum.changedEntries(level, target: target) == 3)
    }
}
