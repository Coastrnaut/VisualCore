// TimeLockLabyrinthCurriculumTests — feature R03-G20-03 T-R03G2003-013, 016, 021, 023, 027 (agent D)
// (FR-R03G2003-001, 002, 003, 005, 006, 007, 008, 009, 010, 011, 012; SC-R03G2003-001 … 007; spec Q1 … Q12, §Band
// shapes, §Ideas, §Input schema, §Stored catalog refusals, §Model predictions; research D2, D5;
// contracts/curriculum.md).
// The catalog under test is the bundled resource (`TimeLockLabyrinthCurriculum.load()`, decoded once per process in
// ``TimeLockLabyrinthCurriculumTests/stored``): 100 entries, 20 per band in band order, ids tl-001 … tl-100, band
// index / 20, world index / 10 + 1 and tier = world, authored exactly at positions 0 and 1 of each band; every level
// decodes from its canonical bytes; every witness verifies with `TimeLockLabyrinthReplay.verify` and its actions (the
// toggles, then the commit) played through `TimeLockLabyrinthPlay` end `solved` at the target with moveCount = the
// Hamming distance from start to target ≤ budget = moveCount + slack ≤ 40; palettes and variety equal the planner's.
//
// Recompilation: bands 0 … 3 through `compileBand` (one shared compile per band and process, printing `PROBE
// curriculum-compile-seconds <s> band <b>`, never asserted) byte for byte equal to the stored band; band 4 by the five
// `ProofRange` slot ranges through `compileSlot` (the default of T-R03G2003-016; ``wholeBands`` and ``sliceRanges``
// are the two lines the lead switches if `resource-write` prints band 5 under 20 s), the seen set being the band's
// stored entries before each slot; one generated slot per band through `CurriculumBandFiller.fillOne`; band 0 twice;
// another seed changes a generated band-0 level and none of its authored ones.
//
// Proofs (one case per `ProofRange`, research D5): the R03-G20-02 solver gives `solved` with one solution, the stored
// target, moves and work, a certificate `verifyCertificate` re-checks to 1, a contrast equal to the target's first
// listed toggle; the compiler's timeline counter equals the solver (count, no competitor); the recipe's hidden timeline
// is the target. 100 distinct stored fingerprints, "tl-key" fingerprints and geometry keys; generated moves never fall
// within a band and the medians rise strictly.
//
// Pins: the catalog digest follows the RECORD rule (spec Q9, research D2) through ``checkDigestPin(_:pinned:model:)``,
// which prints `PROBE curriculum-digest <value>` and `PROBE curriculum-model-digest equal|differ` and never fails
// while the pin reads "RECORD" (`TimeLockLabyrinthCurriculumPinSetTests` fails then); every other fixed value is a
// model value of `out.txt` (prediction digest a2d5719905c2…) through `LabyrinthFixtures.checkPin`: the authored table
// (moves, budgets, witnesses, contrasts, work / certificate), authored 1's and 7's "tl-key" fingerprints (20-digit
// prefixes, the length `out.txt` prints) and tl-001's stored line. Generated model values (tl-003, tl-100, the model
// digest, medians, idea use, rejection totals) are printed beside the Swift values, never asserted.
//
// Refusals carry "r3-g20.curriculum": manifest, shape and recipe refusals in the check order of §Input schema; the
// exhausted band (agent F's `exhaustedManifest`, band 0 attempts 1) with its counts and no partial catalog;
// counterexample 2 as an authored recipe refused `ambiguous`; the 30 stored-form tampers of D1 … D17 with P1 … P6,
// each refusing its copy with the stated case, the copy differing from an untampered sibling only in the intended field
// (and the recomputed digest). Explicit types, plain loops (no nested literals), typed throws through `Result`; a plain
// catch only (none is needed); no wall-clock assertion.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import TimeLockLabyrinthCore

/// A band and a range of its positions 0 … 19 that one proof or recompile case checks; `testDescription` "band b
/// slots x…y". Shared with `TimeLockLabyrinthOracleTests` (agent G).
struct ProofRange: Sendable, CustomTestStringConvertible {
    /// The band index 0 … 4.
    let band: Int
    /// The positions within the band, inside 0 … 19.
    let slots: ClosedRange<Int>

    var testDescription: String { "band \(band) slots \(slots.lowerBound)…\(slots.upperBound)" }
}

@Suite struct TimeLockLabyrinthCurriculumTests {
    typealias Curriculum = TimeLockLabyrinthCurriculum
    typealias Manifest = LabyrinthCurriculumManifest
    typealias Compiler = TimeLockLabyrinthCompiler
    typealias Level = TimeLockLabyrinthLevel
    typealias Entry = LabyrinthCurriculumEntry
    typealias Recipe = LabyrinthRecipe
    typealias Shape = LabyrinthBandShape
    typealias Puzzle = TimeLockLabyrinthPuzzle
    typealias Replay = TimeLockLabyrinthReplay
    typealias Run = TimeLockLabyrinthRun
    typealias Play = TimeLockLabyrinthPlay
    typealias Failure = LabyrinthCurriculumError
    typealias F = LabyrinthFixtures
    typealias X = LabyrinthSolverFixtures
    typealias S = TimeLockLabyrinthSolverTests

    // MARK: Pins and constants

    /// The catalog digest pin (spec Q9): "RECORD" until `resource-write` and two agreeing exit-0 host runs; the lead
    /// replaces this one line (T-R03G2003-037).
    static let pinnedDigest: String = "1923e77fed8cc8b13b18881d0f712b0bb7f80a44ebbc16be9da8e65ce551d4f1"
    /// The model's catalog digest: a labelled comparison constant, never the pin. // MODEL: out.txt "catalog digest".
    static let modelDigest: String = "1923e77fed8cc8b13b18881d0f712b0bb7f80a44ebbc16be9da8e65ce551d4f1"
    /// The reason code of every curriculum refusal.
    static let reasonCode: String = "r3-g20.curriculum"
    /// The standard seed: the archive's first-row seed `ab1b4f9f3fee` (spec Q6).
    static let standardSeed: UInt64 = 0x0000_ab1b_4f9f_3fee
    /// The largest level budget: 40.
    static let budgetCap: Int = 40
    /// The authored move range: 1 … 12.
    static let authoredMoveRange: ClosedRange<Int> = 1...12
    /// The most repair rounds a stored entry may carry (the compiler's bound, read by the decoder too).
    static let maxRepairs: Int = 8
    /// The generated slot that `slotEqualsFillOne` recompiles in every band: the first after the CI probe's 2 … 5.
    static let fillOneSlot: Int = 6

    /// The authored ideas in written order (spec "Ideas").
    static let authoredIdeas: [LabyrinthIdea] = [
        .wait, .open, .lock, .vigil, .relay, .crossfire, .bend, .reach, .trio, .cycle,
    ]
    /// The authored levels' fewest toggles (spec "Authored recipes").
    static let authoredMoves: [Int] = [2, 2, 2, 2, 3, 3, 4, 4, 6, 6]
    /// The authored levels' budgets (spec "Authored recipes").
    static let authoredBudgets: [Int] = [6, 6, 6, 6, 6, 6, 7, 7, 8, 8]
    /// The authored levels' solver work (spec "Authored recipes").
    static let authoredWork: [Int] = [15, 7, 15, 15, 113, 13, 57, 61, 511, 25_855]
    /// The authored levels' certificate entries (spec "Authored recipes").
    static let authoredCertificates: [Int] = [8, 4, 8, 8, 57, 7, 29, 31, 256, 12_928]
    /// The contrast of each authored level as "g<k> s<slot> <judgement>" (spec "Authored recipes").
    static let authoredContrasts: [String] = [
        "g0 s0 caught:4:0", "g0 s0 caught:1:0", "g0 s0 stranded", "g0 s0 caught:5:0", "g0 s0 caught:8:0",
        "g0 s0 caught:3:0", "g1 s0 caught:14:0", "g1 s0 caught:6:0", "g0 s0 caught:14:2", "g0 s0 caught:9:1",
    ]
    /// The 0-based band in which each idea is introduced (spec "Ideas").
    static let introductionBand: [LabyrinthIdea: Int] = [
        .wait: 0, .open: 0, .lock: 1, .vigil: 1, .relay: 2, .crossfire: 2, .bend: 3, .reach: 3, .trio: 4, .cycle: 4,
    ]

    /// The 10 teaching notes verbatim (spec "Authored recipes", after F15).
    static func authoredNotes() -> [String] {
        var notes: [String] = []
        notes.append("A closed slot holds the traveler at the door for one tick of the loop.")
        notes.append("Close the slot it arrives in, open the next: it waits a tick, then walks on.")
        notes.append("A locked door keeps its pattern: time the free door around it.")
        notes.append("The traveler must stand on the exit for two ticks, untouched.")
        notes.append("Two free doors: the wait at the first decides the arrival at the second.")
        notes.append("Two sentinels guard the hall; each catches a different early departure.")
        notes.append("The route winds: each sentinel sweeps a door just past a turn.")
        notes.append("A long swing returns late: count its ticks before you open.")
        notes.append("Three sentinels sweep the maze; only one timing slips past all of them.")
        notes.append("A five-slot loop: each door repeats its pattern every five ticks.")
        return notes
    }

    /// The witness of each authored level as toggle texts "g<k> s<slot>" (spec "Authored recipes").
    static func authoredWitnesses() -> [String] {
        var result: [String] = []
        result.append("g0 s0, g0 s2")
        result.append("g0 s0, g0 s1")
        result.append("g0 s0, g0 s2")
        result.append("g0 s0, g0 s1")
        result.append("g0 s2, g1 s0, g1 s1")
        result.append("g0 s0, g0 s1, g1 s0")
        result.append("g1 s1, g1 s2, g2 s1, g2 s2")
        result.append("g1 s0, g1 s3, g2 s1, g2 s2")
        result.append("g0 s0, g0 s3, g1 s1, g1 s3, g2 s0, g2 s3")
        result.append("g0 s0, g0 s1, g0 s3, g1 s0, g1 s2, g2 s4")
        return result
    }

    /// Each authored recipe in the model's text (grid, loop, route, gates with L for a locked one, sentinels as
    /// (pivot,axis,A,offset,direction), hold, horizon, hidden, start). // MODEL: out.txt "## authored recipes".
    static func authoredRecipeTexts() -> [String] {
        var result: [String] = []
        result.append("4x4 loop 3 route 0,1,2,3 gates 3 sentinels (7,1,1,-1,+1) hold 1 horizon 6 hidden 010 start 111")
        result.append("5x4 loop 2 route 5,6,7,8,9 gates 1 sentinels (6,1,1,+1,-1) hold 1 horizon 6 hidden 01 start 10")
        result.append("8x4 loop 3 route 0,1,2,3,4,5,6,7 gates 2,6L sentinels (13,1,1,+1,-1) hold 0 horizon 9"
                      + " hidden 100|110 start 001|110")
        result.append("5x4 loop 3 route 10,11,12,13,14 gates 3,4L sentinels (9,1,1,+0,+1) hold 2 horizon 8"
                      + " hidden 010|111 start 100|111")
        result.append("8x5 loop 3 route 24,25,26,27,28,29,30,31 gates 3,5 sentinels (23,1,2,+1,+1) hold 1 horizon 12"
                      + " hidden 010|001 start 011|111")
        result.append("7x3 loop 2 route 7,8,9,10,11,12,13 gates 1,6 sentinels (10,1,1,-1,+1) (13,1,1,-1,+1) hold 0"
                      + " horizon 8 hidden 01|01 start 10|11")
        result.append("7x4 loop 3 route 12,13,6,5,4,3,2,9,10,17,16,23 gates 8L,9,11 sentinels (24,0,1,+1,-1)"
                      + " (18,0,1,+0,-1) hold 2 horizon 17 hidden 010|010|001 start 010|001|010")
        result.append("7x5 loop 4 route 25,24,17,16,23,22,29,30,31,32,33 gates 1L,2,7 sentinels (17,0,3,+1,-1)"
                      + " (33,0,1,+0,-1) hold 0 horizon 19 hidden 0001|0001|0001 start 0001|1000|0111")
        result.append("6x6 loop 4 route 18,12,6,7,13,14,20,21,22,23,17,11,10,9,15,16 gates 1,3,14 sentinels"
                      + " (21,1,2,-1,-1) (7,1,1,+0,-1) (22,1,2,+0,+1) hold 2 horizon 26 hidden 0001|1000|0010"
                      + " start 1000|1101|1011")
        result.append("8x5 loop 5 route 0,8,9,17,16,24,32,33,25,26,18 gates 5,6,8,10L sentinels (27,0,3,+0,-1)"
                      + " (35,0,3,+0,+1) (20,0,3,+0,+1) hold 3 horizon 26 hidden 00010|00010|00001|10111"
                      + " start 11000|10110|00000|10111")
        return result
    }

    /// The "tl-key" fingerprint prefixes (20 digits, as `out.txt` prints them) of the 10 authored recipes; 1 and 7 are
    /// pinned, the others printed. // MODEL: out.txt "tl-key fp".
    static func authoredKeyPrefixes() -> [String] {
        var result: [String] = []
        result.append("fc2401ab1773a2521e6a")
        result.append("1dacec772b0996ec5ec4")
        result.append("be8dc0e9e06975eea3d2")
        result.append("5b9be7550578cee9a675")
        result.append("116d024efd7267373fc5")
        result.append("ff8d165520f7c4193894")
        result.append("c480f32bbc53a67a297d")
        result.append("2dbfab6e55eb3ce8da5b")
        result.append("d85d0e07baa1db7737f1")
        result.append("b50b468f281d58f2952c")
        return result
    }

    /// The model's digest lines of the 10 authored entries (catalog index, line); printed beside the Swift lines.
    /// // MODEL: digest-lines.txt.
    static func authoredModelLines() -> [(Int, String)] {
        var model: [(Int, String)] = []
        model.append((0, "0422f38c7a902058e8b417180c3e021abfb98231d6c2393988ce69485bb0fced 2 010"))
        model.append((1, "2f808d6529bfc5cb8140a1da23adaefcfc0c27769430d530c90884492cf284c4 2 01"))
        model.append((20, "a22b71eae181b3e6d36f6a7ebf291631cd5d1b7d95ebea322a9e8269ad83d810 2 100|110"))
        model.append((21, "8a4313bb3b99f66e3fd194e2996402ebf69aa4b2704153eee9bb0e8b13e54a66 2 010|111"))
        model.append((40, "a706ba8634252420a48946e693f157ee48249406b7aa558fd23a9fc3d143baa5 3 010|001"))
        model.append((41, "fd547ba0eab24b702356d1632641d3e1dfe6ca1b33b009cab9c24676b15640cd 3 01|01"))
        model.append((60, "3e4b065eecbeabbf9deb11a2af710629ff5796cd67d21819e376cde72c45389e 4 010|010|001"))
        model.append((61, "55938da59740307580391c11763f892a737ce93a7527bc0074b3f03fe91201fb 4 0001|0001|0001"))
        model.append((80, "588c5af0911ac9f53418353dffcd02f6c2e0bfe178d4eb3f20f43dcb880ecde4 6 0001|1000|0010"))
        let cycle: String = "a1410841ede2569b6fa689f85221e1e154f92c33f479d1cac16b6801c9e4679e"
        model.append((81, cycle + " 6 00010|00010|00001|10111"))
        return model
    }

    /// The proof ranges: bands 0 … 3 whole, band 4 in four ranges of four positions and two of two (research D5).
    static let proofRanges: [ProofRange] = {
        var ranges: [ProofRange] = []
        for band in 0..<4 { ranges.append(ProofRange(band: band, slots: 0...19)) }
        for start in stride(from: 0, to: 16, by: 4) { ranges.append(ProofRange(band: 4, slots: start...(start + 3))) }
        // Slots 16 … 19 hold band 5's deepest levels (27,824 boards explored; 12.8 s serially but 32 … 39 s under the
        // parallel host, simulator and mirror runs), so they are proved in two ranges of two (reconcile, 2026-12-26).
        ranges.append(ProofRange(band: 4, slots: 16...17))
        ranges.append(ProofRange(band: 4, slots: 18...19))
        return ranges
    }()

    /// The bands recompiled whole through `compileBand` (T-R03G2003-016; add 4 only if `resource-write` prints band 5
    /// under 20 s, and then empty ``sliceRanges``).
    static let wholeBands: [Int] = [0, 1, 2, 3]
    /// The band-4 slot ranges recompiled through `compileSlot` (the default of T-R03G2003-016).
    static let sliceRanges: [ProofRange] = {
        var ranges: [ProofRange] = []
        for range in proofRanges where range.band == 4 { ranges.append(range) }
        return ranges
    }()

    // MARK: Agent F's fixtures (one adapter line each)

    /// The standard manifest with band 0's attempts 1 (agent F's `LabyrinthCompilerFixtures.exhaustedManifest`).
    static func exhaustedManifest() -> Manifest {
        LabyrinthCompilerFixtures.exhaustedManifest
    }

    /// Counterexample 2 as a recipe (agent F's `LabyrinthCompilerFixtures.cx2Recipe`).
    static func cx2Recipe() -> Recipe {
        LabyrinthCompilerFixtures.cx2Recipe
    }

    // MARK: The stored catalog and the shared compiles

    /// The stored catalog, decoded once per process (shared with `TimeLockLabyrinthOracleTests`).
    static let stored: Result<Curriculum, Failure> = Result { () throws(Failure) in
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

    /// The shared compilation of band index `band` 0 … 3 (band 4 is compiled here only if listed in ``wholeBands``).
    static func freshBand(_ band: Int) -> Result<[Entry], Failure> {
        switch band {
        case 0: band0
        case 1: band1
        case 2: band2
        case 3: band3
        default: timedBand(band)
        }
    }

    /// Compiles `band` of the standard manifest (`compileBand`), printing `PROBE curriculum-compile-seconds <s> band
    /// <band>` (measured, never asserted).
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
        try stored.get()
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

    // MARK: The RECORD helper (spec Q9; research D2)

    /// Prints `PROBE curriculum-digest <actual>` and `PROBE curriculum-model-digest equal|differ` (against `model`, a
    /// labelled constant, never a pin); compares `actual` with `pinned` only when `pinned` is not "RECORD" and never
    /// records an Issue on "RECORD" (unlike `LabyrinthFixtures.checkPin`). Returns whether it compared.
    @discardableResult
    static func checkDigestPin(_ actual: String, pinned: String, model: String) -> Bool {
        print("PROBE curriculum-digest \(actual)")
        print("PROBE curriculum-model-digest \(actual == model ? "equal" : "differ")")
        guard pinned != "RECORD" else { return false }
        #expect(actual == pinned, "curriculum digest \(actual) differs from the pin \(pinned)")
        return true
    }

    // MARK: Helpers

    /// The id of catalog index `index`: "tl-" and index + 1 in three digits.
    static func levelID(_ index: Int) -> String {
        CurriculumText.levelID(prefix: "tl", index: index)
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

    /// The "tl-key" level of `recipe` at budget 40 (the compiler's duplicate level).
    static func keyLevel(_ recipe: Recipe) throws -> Level {
        try Compiler.level(from: recipe, id: Manifest.keyID, budget: Manifest.keyBudget)
    }

    /// The fingerprint of the "tl-key" level of `recipe` at budget 40.
    static func keyFingerprint(_ recipe: Recipe) throws -> String {
        try keyLevel(recipe).fingerprint
    }

    /// The hidden patterns of `recipe` (its hidden timeline; derived, never stored), or nil.
    static func hidden(_ recipe: Recipe) -> LabyrinthPatterns? {
        Compiler.hiddenTimeline(recipe)?.patterns
    }

    /// The seen-set members of `entries`: each one's `Compiler.seenKeys(of:)`.
    static func seenKeys(_ entries: [Entry]) -> Set<String> {
        var seen: Set<String> = []
        for entry in entries {
            for key in Compiler.seenKeys(of: entry) { seen.insert(key) }
        }
        return seen
    }

    /// The stored entries of `band` that precede generated filler slot `slot`: the authored ones and the generated
    /// ones of a smaller slot (the filler's seen set at that slot).
    static func earlier(_ band: [Entry], slot: Int) -> [Entry] {
        var result: [Entry] = []
        for entry in band where entry.authored || entry.slot < slot { result.append(entry) }
        return result
    }

    /// The stored generated entry of `band` with filler slot `slot`, or nil.
    static func generated(_ band: [Entry], slot: Int) -> Entry? {
        for entry in band where !entry.authored && entry.slot == slot { return entry }
        return nil
    }

    /// The first `count` characters of `text`.
    static func prefix(_ text: String, _ count: Int) -> String {
        String(text.prefix(count))
    }

    /// A signed integer as the model writes it: "+0", "+1", "-1".
    static func signed(_ value: Int) -> String {
        value < 0 ? String(value) : "+" + String(value)
    }

    /// `recipe` in the model's text (``authoredRecipeTexts()``); the horizon is the "tl-key" level's.
    static func recipeText(_ recipe: Recipe) throws -> String {
        let level: Level = try keyLevel(recipe)
        var route: [String] = []
        for cell in recipe.route { route.append(String(cell)) }
        var gates: [String] = []
        for gate in 0..<recipe.gateIndices.count {
            gates.append(String(recipe.gateIndices[gate]) + (recipe.locked.contains(gate) ? "L" : ""))
        }
        var sentinels: [String] = []
        for k in 0..<recipe.sentinelPivots.count {
            var parts: [String] = []
            parts.append(String(recipe.sentinelPivots[k]))
            parts.append(String(recipe.sentinelAxes[k]))
            parts.append(String(recipe.sentinelAmplitudes[k]))
            parts.append(signed(recipe.sentinelOffsets[k]))
            parts.append(signed(recipe.sentinelDirections[k]))
            sentinels.append("(" + parts.joined(separator: ",") + ")")
        }
        var text: String = "\(recipe.columns)x\(recipe.rows) loop \(recipe.loop)"
        text += " route " + route.joined(separator: ",") + " gates " + gates.joined(separator: ",")
        text += " sentinels " + sentinels.joined(separator: " ") + " hold \(recipe.hold) horizon \(level.horizon)"
        text += " hidden " + (hidden(recipe)?.line ?? "-") + " start " + recipe.start.line
        return text
    }

    /// The names of the fields in which a freshly compiled entry differs from the stored one. Index-dependent fields
    /// (index, id, world, tier, palette, variety) are not compared.
    static func differences(_ fresh: Entry, _ stored: Entry) throws -> [String] {
        var names: [String] = []
        let freshRecipe: Recipe = Compiler.recipe(of: fresh)
        let storedRecipe: Recipe = Compiler.recipe(of: stored)
        if freshRecipe != storedRecipe { names.append("recipe") }
        if try keyFingerprint(freshRecipe) != keyFingerprint(storedRecipe) { names.append("fingerprint") }
        if fresh.level.budget != stored.level.budget { names.append("budget") }
        if fresh.target != stored.target { names.append("target") }
        if fresh.moves != stored.moves { names.append("moves") }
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

    /// The solved witness of `level` from its start (nil unless `solved`; any other result is recorded).
    static func solved(_ level: Level) throws -> LabyrinthWitness? {
        let result: LabyrinthSolverResult = try TimeLockLabyrinthSolver.solve(level, budget: Compiler.workBudget)
        switch result {
        case .solved(let found):
            return found
        case .trivial, .unsolvable, .undecided:
            Issue.record("\(level.id) does not solve from its start: \(S.kind(result))")
            return nil
        }
    }

    /// The number of (free gate, slot) entries in which `left` and `right` differ on `level` (the plain vectors of
    /// `TimeLockLabyrinthSolverTests.values`).
    static func hamming(_ level: Level, _ left: LabyrinthPatterns, _ right: LabyrinthPatterns) -> Int {
        let a: [Int] = S.values(level, left)
        let b: [Int] = S.values(level, right)
        var count: Int = 0
        for index in 0..<min(a.count, b.count) where a[index] != b[index] { count += 1 }
        return count + abs(a.count - b.count)
    }

    /// The median of `values` (non-empty).
    static func median(_ values: [Int]) -> Double {
        let sorted: [Int] = values.sorted()
        let middle: Int = sorted.count / 2
        if sorted.count % 2 == 1 { return Double(sorted[middle]) }
        return Double(sorted[middle - 1] + sorted[middle]) / 2
    }

    /// The role letters of `pattern`, for example "fl".
    static func letters(_ pattern: [LabyrinthRole]) -> String {
        var text: String = ""
        for role in pattern { text += role.rawValue }
        return text
    }

    /// The roles of `letters` ("f" free, anything else locked).
    static func roles(_ letters: String) -> [LabyrinthRole] {
        var result: [LabyrinthRole] = []
        for letter in letters { result.append(letter == "f" ? .free : .locked) }
        return result
    }

    /// The ideas introduced at or before `band`.
    static func taught(through band: Int) -> Set<LabyrinthIdea> {
        var ideas: Set<LabyrinthIdea> = []
        for (idea, introduced) in introductionBand where introduced <= band { ideas.insert(idea) }
        return ideas
    }

    /// The ideas of `set` sorted by raw value, as text.
    static func sortedText(_ set: Set<LabyrinthIdea>) -> String {
        var names: [String] = []
        for idea in set { names.append(idea.rawValue) }
        return names.sorted().joined(separator: ",")
    }

    // MARK: Standard manifest (T-R03G2003-013; spec §Band shapes)

    @Test func standardManifestShape() {
        let standard: Manifest = Manifest.standard
        #expect(standard.id == "time-lock-labyrinth")
        #expect(standard.seed == Self.standardSeed)
        #expect(Manifest.standardSeed == Self.standardSeed)
        #expect(CurriculumText.seedHex(standard.seed) == "0000ab1b4f9f3fee")
        #expect(Curriculum.schema == 1)
        #expect(Curriculum.resourceName == "TimeLockLabyrinthCurriculum")
        #expect(Curriculum.idPrefix == "tl")
        #expect(Manifest.perBand == 20)
        #expect(Manifest.authoredPerBand == 2)
        #expect(Manifest.bandCount == 5)
        #expect(Manifest.maxNoteLength == 80)
        #expect(Manifest.maxIDLength == 64)
        #expect(Manifest.keyID == "tl-key")
        #expect(Manifest.keyBudget == 40)
        #expect(Compiler.maxRepairs == Self.maxRepairs)
        #expect(Compiler.workBudget == TimeLockLabyrinthSolver.defaultBudget)
        #expect(Failure.resource.reasonCode == Self.reasonCode)
        #expect(standard.shapes.count == 5)
        #expect(standard.authored.count == 10)
        #expect(standard.shapes == Manifest.standardShapes)
        #expect(standard.authored == Manifest.standardAuthored)
        #expect(LabyrinthRole.free.rawValue == "f" && LabyrinthRole.locked.rawValue == "l")
        #expect(LabyrinthRole.locked.isLocked && !LabyrinthRole.free.isLocked)
        #expect(LabyrinthIdea.allCases.count == 10)
        // The spec's band table, field by field.
        let names: [String] = ["first-gate", "locked-door", "two-gates", "winding-hall", "full-labyrinth"]
        var patterns: [[String]] = []
        patterns.append(["f"])
        patterns.append(["fl", "lf"])
        patterns.append(["ff"])
        patterns.append(["ff", "fff", "ffl", "flf", "lff"])
        patterns.append(["fff", "fffl", "fflf", "flff", "lfff"])
        let loops: [[Int]] = [[2, 3], [3], [2, 3], [3, 4], [4, 5]]
        let columns: [ClosedRange<Int>] = [4...7, 5...8, 6...9, 5...7, 6...8]
        let rows: [ClosedRange<Int>] = [3...4, 3...5, 3...5, 4...6, 5...7]
        let bent: [Bool] = [false, false, false, true, true]
        let route: [ClosedRange<Int>?] = [nil, nil, nil, 8...14, 10...16]
        let sentinels: [ClosedRange<Int>] = [1...1, 1...1, 1...1, 1...2, 1...2]
        let mostSentinels: [Int] = [1, 1, 2, 2, 3]
        let amplitudes: [ClosedRange<Int>] = [1...2, 1...2, 1...2, 1...3, 1...3]
        let hold: [ClosedRange<Int>] = [0...1, 0...2, 0...2, 0...2, 1...3]
        let walk: [ClosedRange<Int>] = [1...2, 2...4, 3...5, 4...7, 6...9]
        let moves: [ClosedRange<Int>] = [1...2, 2...3, 3...4, 4...7, 6...9]
        let slack: [Int] = [4, 4, 3, 3, 2]
        let mostLocked: [Int] = [0, 1, 0, 1, 1]
        for band in 0..<standard.shapes.count {
            let shape: Shape = standard.shapes[band]
            let label: String = "band \(band)"
            #expect(shape.name == names[band], "\(label)")
            var written: [String] = []
            for pattern in shape.patterns { written.append(Self.letters(pattern)) }
            #expect(written == patterns[band], "\(label) patterns \(written)")
            #expect(shape.loops == loops[band], "\(label)")
            #expect(shape.columns == columns[band], "\(label)")
            #expect(shape.rows == rows[band], "\(label)")
            #expect(shape.bent == bent[band], "\(label)")
            #expect(shape.route == route[band], "\(label)")
            #expect(shape.sentinels == sentinels[band], "\(label)")
            #expect(shape.mostSentinels == mostSentinels[band], "\(label)")
            #expect(shape.amplitudes == amplitudes[band], "\(label)")
            #expect(shape.hold == hold[band], "\(label)")
            #expect(shape.walk == walk[band], "\(label)")
            #expect(shape.moves == moves[band], "\(label)")
            #expect(shape.slack == slack[band], "\(label)")
            #expect(shape.mostLocked == mostLocked[band], "\(label)")
            #expect(shape.attempts == 2_000, "\(label)")
            #expect(shape.moves.upperBound + shape.slack <= Self.budgetCap, "\(label)")
            #expect(shape.moves.upperBound <= shape.walk.upperBound, "\(label)")
            let expected: Set<LabyrinthIdea> = Self.taught(through: band)
            #expect(shape.ideas == expected, "\(label) ideas \(Self.sortedText(shape.ideas))")
            #expect(Manifest.standardIdeas[band] == expected, "\(label)")
        }
        let notes: [String] = Self.authoredNotes()
        for index in 0..<standard.authored.count {
            let recipe: Recipe = standard.authored[index]
            let label: String = "authored \(index + 1)"
            #expect(recipe.idea == Self.authoredIdeas[index], "\(label)")
            #expect(recipe.note == notes[index], "\(label)")
            let note: String = recipe.note ?? ""
            #expect(!note.isEmpty && note.count <= Manifest.maxNoteLength, "\(label): \(note)")
            #expect(recipe.slack == Self.authoredBudgets[index] - Self.authoredMoves[index], "\(label)")
            #expect(recipe.locked == recipe.locked.sorted(), "\(label)")
            #expect(recipe.gateIndices == recipe.gateIndices.sorted(), "\(label)")
            let count: Int = recipe.sentinelPivots.count
            #expect(recipe.sentinelAxes.count == count && recipe.sentinelAmplitudes.count == count, "\(label)")
            #expect(recipe.sentinelOffsets.count == count && recipe.sentinelDirections.count == count, "\(label)")
            #expect(Self.hidden(recipe) != nil && Self.hidden(recipe) != recipe.start, "\(label)")
        }
    }

    // MARK: Catalog (SC-R03G2003-001; FR-R03G2003-001, 011; T-R03G2003-013)

    @Test func catalogHoldsOneHundredLevelsInBandOrder() throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.id == "time-lock-labyrinth")
        #expect(catalog.seed == Manifest.standard.seed)
        #expect(catalog.entries.count == Manifest.bandCount * Manifest.perBand)
        for i in 0..<catalog.entries.count {
            let entry: Entry = catalog.entries[i]
            let level: Level = entry.level
            let id: String = Self.levelID(i)
            let position: Int = i % Manifest.perBand
            #expect(entry.index == i, "\(id)")
            #expect(entry.band == i / Manifest.perBand, "\(id)")
            #expect(entry.band == Curriculum.band(of: i), "\(id)")
            #expect(entry.world == i / 10 + 1, "\(id)")
            #expect(entry.world == Curriculum.world(of: i), "\(id)")
            #expect(entry.tier == entry.world, "\(id)")
            #expect(entry.authored == (position < Manifest.authoredPerBand), "\(id)")
            #expect(entry.authored == Curriculum.isAuthored(i), "\(id)")
            #expect(level.id == id)
            // Every level valid: its canonical bytes decode to itself.
            let decoded: Result<Level, TimeLockLabyrinthError> = Result { () throws(TimeLockLabyrinthError) in
                try Level.decode(level.canonicalData())
            }
            #expect((try? decoded.get()) == level, "\(id) does not decode from its canonical bytes")
            #expect(entry.moveCount == entry.moves.count, "\(id)")
            #expect(entry.moveCount >= 1 && entry.moveCount <= level.budget, "\(id)")
            #expect(level.budget == entry.moveCount + Self.slack(of: entry), "\(id) budget \(level.budget)")
            #expect(level.budget <= Self.budgetCap, "\(id)")
            #expect(entry.solutionCount == 1, "\(id)")
            #expect(!level.certifiedImpossible, "\(id)")
            #expect(level.horizon <= TimeLockLabyrinthLevel.maxHorizon, "\(id)")
            #expect((0...Self.maxRepairs).contains(entry.repairs), "\(id)")
            #expect(Puzzle(level: level).isBoard(entry.target), "\(id)")
            #expect(level.startPatterns != entry.target, "\(id)")
            // Moves equal the Hamming distance from start to target (fact 3).
            #expect(entry.moveCount == Self.hamming(level, level.startPatterns, entry.target), "\(id)")
            if entry.authored {
                #expect(entry.slot == position && entry.attempt == 0 && entry.repairs == 0, "\(id)")
                #expect(entry.idea != nil && entry.note != nil, "\(id)")
            } else {
                #expect(entry.idea == nil && entry.note == nil, "\(id)")
                try Self.expectInsideShape(entry)
            }
        }
        // Every generated slot 2 … 19 of a band appears exactly once.
        for band in 0..<Manifest.bandCount {
            var slots: [Int] = []
            for entry in try Self.storedBand(band) where !entry.authored { slots.append(entry.slot) }
            let expected: [Int] = Array(Manifest.authoredPerBand..<Manifest.perBand)
            #expect(slots.sorted() == expected, "band \(band) slots \(slots)")
        }
        #expect(Self.levelID(0) == "tl-001")
        #expect(Self.levelID(99) == "tl-100")
        // The stored rejection totals equal the sum of the generated entries' accepted attempt indices.
        var rejected: Int = 0
        var totals: [String] = []
        for (reason, count) in catalog.rejections {
            rejected += count
            totals.append("\(reason)=\(count)")
        }
        var attempts: Int = 0
        for entry in catalog.entries where !entry.authored { attempts += entry.attempt }
        #expect(rejected == attempts, "rejections \(rejected) attempts \(attempts)")
        // MODEL: out.txt "rejection totals" (printed, not asserted).
        print("PROBE curriculum-rejections \(totals.sorted().joined(separator: " ")) model ambiguous=1869"
              + " blocked=476 duplicate=1 invalidLevel=6 outOfBand=139")
    }

    /// A generated entry lies inside its band shape (lock and catcher repairs counted to the band's most).
    static func expectInsideShape(_ entry: Entry) throws {
        let level: Level = entry.level
        let id: String = level.id
        let shape: Shape = Manifest.standard.shapes[entry.band]
        #expect((0..<shape.attempts).contains(entry.attempt), "\(id) attempt \(entry.attempt)")
        #expect(shape.loops.contains(level.loop), "\(id) loop \(level.loop)")
        #expect(shape.columns.contains(level.columns) && shape.rows.contains(level.rows), "\(id) grid")
        #expect(shape.hold.contains(level.hold), "\(id) hold \(level.hold)")
        #expect(shape.moves.contains(entry.moveCount), "\(id) moves \(entry.moveCount)")
        #expect(entry.moveCount <= shape.walk.upperBound, "\(id)")
        if let length = shape.route {
            #expect(length.contains(level.route.count), "\(id) route \(level.route.count)")
        } else {
            let row: Int = level.route[0] / level.columns
            var straight: [Int] = []
            for column in 0..<level.columns { straight.append(row * level.columns + column) }
            #expect(level.route == straight, "\(id) route \(level.route)")
        }
        let count: Int = level.sentinelPivots.count
        #expect(count >= shape.sentinels.lowerBound && count <= shape.mostSentinels, "\(id) sentinels \(count)")
        for amplitude in level.sentinelAmplitudes {
            #expect(shape.amplitudes.contains(amplitude), "\(id) amplitude \(amplitude)")
        }
        #expect(level.locked.count <= shape.mostLocked, "\(id) locked \(level.locked)")
        var matches: Bool = false
        for pattern in shape.patterns where pattern.count == level.gateCount {
            var fits: Bool = true
            for k in 0..<pattern.count where pattern[k] == .locked && !level.locked.contains(k) { fits = false }
            if fits { matches = true }
        }
        #expect(matches, "\(id) gates \(level.gateCount) locked \(level.locked)")
    }

    /// SC-R03G2003-001: every witness verifies within its budget (moves in the band's range; authored 1 … 12).
    @Test func witnessesVerifyWithinTheirBudgets() throws {
        let catalog: Curriculum = try Self.catalog()
        for entry in catalog.entries {
            let level: Level = entry.level
            let id: String = level.id
            let witness: LabyrinthWitness = Curriculum.witness(entry)
            #expect(witness.target == entry.target && witness.moves == entry.moves, "\(id)")
            #expect(Replay.verify(level, witness: witness), "\(id)")
            #expect(witness.moveCount <= level.budget, "\(id)")
            if entry.authored {
                #expect(Self.authoredMoveRange.contains(entry.moveCount), "\(id)")
            } else {
                #expect(Manifest.standard.shapes[entry.band].moves.contains(entry.moveCount), "\(id)")
            }
            if case .escaped = Run.physicalJudge(level, entry.target) {} else {
                Issue.record("\(id): the target does not escape")
            }
        }
    }

    /// US1 AC2: the stored toggles played through the public play, then the commit, end `solved` at the target
    /// within the budget.
    @Test func witnessesPlayThroughCommit() throws {
        let catalog: Curriculum = try Self.catalog()
        for entry in catalog.entries {
            let level: Level = entry.level
            let id: String = level.id
            var play: Play = Play(level: level)
            let actions: [TimeLockLabyrinthAction] = Replay.actions(for: Curriculum.witness(entry), in: level)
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
            #expect(play.patterns == entry.target, "\(id)")
            #expect(play.edits == entry.moveCount, "\(id)")
            #expect(play.edits <= level.budget && level.budget <= Self.budgetCap, "\(id)")
        }
    }

    /// FR-R03G2003-011: each entry carries the planner's palette and variety and its archived world and tier.
    @Test func varietyWorldAndTier() throws {
        let catalog: Curriculum = try Self.catalog()
        let planned: [LevelVariety] = Compiler.varieties(Manifest.standard)
        #expect(planned.count == catalog.entries.count)
        for index in 0..<min(planned.count, catalog.entries.count) {
            let entry: Entry = catalog.entries[index]
            #expect(!entry.palette.isEmpty, "\(entry.level.id)")
            #expect(entry.palette == planned[index].paletteID, "\(entry.level.id)")
            #expect(entry.variety == planned[index].values, "\(entry.level.id)")
            #expect(entry.world == index / 10 + 1 && entry.tier == entry.world, "\(entry.level.id)")
        }
    }

    // MARK: Digest and resource (SC-R03G2003-004; FR-R03G2003-002, 010; T-R03G2003-016)

    /// The digest pin through the RECORD helper (spec Q9; never fails on "RECORD").
    @Test func digestIsPinned() throws {
        let catalog: Curriculum = try Self.catalog()
        let digest: String = catalog.digest
        #expect(digest.count == 64)
        Self.checkDigestPin(digest, pinned: Self.pinnedDigest, model: Self.modelDigest)
    }

    /// The digest of spec Q9: `CurriculumText.catalogDigest` over "time-lock-labyrinth" and the digest lines, and by
    /// hand; tl-001's hard model line; the authored, tl-003 and tl-100 lines printed beside the model.
    @Test func digestFollowsSpecQ9() throws {
        let catalog: Curriculum = try Self.catalog()
        var lines: [String] = []
        var text: String = "time-lock-labyrinth\n"
        for entry in catalog.entries {
            let line: String = Curriculum.digestLine(entry)
            #expect(line == entry.level.fingerprint + " " + String(entry.moveCount) + " " + entry.target.line)
            lines.append(line)
            text += line + "\n"
        }
        #expect(catalog.digest == CurriculumText.catalogDigest(id: "time-lock-labyrinth", lines: lines))
        #expect(catalog.digest == StableHash.sha256Hex(Array(text.utf8)))
        let first: String = Curriculum.digestLine(try Self.storedEntry(0))
        F.checkPin("tl-001 line start", Self.prefix(first, 20), "0422f38c7a902058e8b4")
        F.checkPin("tl-001 line end", String(first.suffix(6)), " 2 010")
        F.checkPin("tl-001 stored fingerprint", Self.prefix(try Self.storedEntry(0).level.fingerprint, 20),
                   "0422f38c7a902058e8b4")
        // MODEL (printed, not asserted).
        for (index, model) in Self.authoredModelLines() {
            let line: String = Curriculum.digestLine(try Self.storedEntry(index))
            print("PROBE curriculum-model \(Self.levelID(index)) \(line == model ? "equal" : "differ") \(line)")
        }
        let third: String = Curriculum.digestLine(try Self.storedEntry(2))
        let thirdModel: String = "526f169a8ec23734b1a8223aa3adc3b1f6aaa7812d299c523ebdaf74e25689b9 1 10"
        print("PROBE curriculum-model tl-003 \(third == thirdModel ? "equal" : "differ") \(third)")
        let last: String = Curriculum.digestLine(try Self.storedEntry(99))
        let lastModel: String = "d36aa1a6af8cd49f2f25c0caa27cf4a6f977a876edbe8473b9205a9e235b98f9 9"
            + " 00001|00001|00010|00011"
        print("PROBE curriculum-model tl-100 \(last == lastModel ? "equal" : "differ") \(last)")
    }

    /// The bundled resource is the canonical encoding of what it decodes to (canonical JSON plus one LF).
    @Test func resourceIsCanonicalAndRoundTrips() throws {
        let catalog: Curriculum = try Self.catalog()
        let data: Data = catalog.encoded()
        #expect(data.last == 0x0A)
        let bytes: Data = try Curriculum.resourceBytes()
        #expect(bytes == data, "the bundled resource is not the canonical encoding of its catalog")
        let text: String = String(decoding: bytes, as: UTF8.self)
        #expect(text.hasPrefix("{\"digest\":\""))
        #expect(text.hasSuffix("}\n"))
        #expect(!text.contains("\r"))
        #expect(text.contains("\"seed\":\"0000ab1b4f9f3fee\""))
        #expect(text.contains("\"schema\":1"))
        #expect(text.contains("\"target\":{\"gates\":[["))
        #expect(!text.contains("certificate"))
        print("PROBE curriculum-bytes \(bytes.count)")
        #expect(bytes.count < 1_000_000)
        let decoded: Curriculum = try Curriculum.decode(bytes)
        #expect(decoded == catalog)
        #expect(decoded.encoded() == data)
        #expect(decoded.digest == catalog.digest)
    }

    /// Bands 0 … 3 (``wholeBands``): the fresh compile (once per process) encodes byte for byte equal to the stored
    /// band.
    @Test(arguments: TimeLockLabyrinthCurriculumTests.wholeBands)
    func bandEqualsFreshCompile(band: Int) throws {
        let fresh: [Entry] = try Self.freshBand(band).get()
        let catalog: Curriculum = try Self.catalog()
        let stored: [Entry] = try Self.storedBand(band)
        #expect(fresh.count == Manifest.perBand)
        let freshPart: Curriculum = Curriculum(id: catalog.id, seed: catalog.seed, entries: fresh, rejections: [:])
        let storedPart: Curriculum = Curriculum(id: catalog.id, seed: catalog.seed, entries: stored, rejections: [:])
        let freshBytes: Data = freshPart.encoded()
        #expect(freshBytes == storedPart.encoded(), "band \(band) differs from a fresh compile")
        if freshBytes != storedPart.encoded() {
            print("PROBE curriculum-band-mismatch \(band) \(freshPart.digest)")
        }
    }

    /// Band 4 by slot ranges (``sliceRanges``): each generated filler slot of the range recompiled through
    /// `compileSlot` with the seen set of the band's stored entries before it, placed at the stored index, equals the
    /// stored entry; each authored position passes the compiler's authored check with the stored witness.
    @Test(arguments: TimeLockLabyrinthCurriculumTests.sliceRanges)
    func lastBandSlotsEqualFreshCompile(range: ProofRange) throws {
        let band: Int = range.band
        let stored: [Entry] = try Self.storedBand(band)
        var authoredSeen: Set<String> = []
        for slot in range.slots {
            if slot < Manifest.authoredPerBand {
                let index: Int = band * Manifest.authoredPerBand + slot
                let entry: Entry = stored[slot]
                let accepted: Result<Compiler.Accepted, Failure> = Result { () throws(Failure) in
                    try Compiler.checkAuthored(Manifest.standard.authored[index], index: index, band: band,
                                               seen: &authoredSeen)
                }
                let found: Compiler.Accepted = try accepted.get()
                #expect(found.repairs == 0, "\(entry.level.id)")
                #expect(found.witness.target == entry.target, "\(entry.level.id)")
                #expect(found.witness.moves == entry.moves, "\(entry.level.id)")
                #expect(found.witness.work == entry.work, "\(entry.level.id)")
                continue
            }
            let expected: Entry = try #require(Self.generated(stored, slot: slot), "band \(band) has no slot \(slot)")
            let before: [Entry] = Self.earlier(stored, slot: slot)
            #expect(before.count == slot, "slot \(slot) follows \(before.count) levels")
            let fresh: Entry = try Compiler.compileSlot(Manifest.standard, band: band, slot: slot,
                                                        seen: Self.seenKeys(before))
            let placed: Entry = try Compiler.placed(fresh, manifest: Manifest.standard, index: expected.index)
            #expect(placed.level == expected.level, "band \(band) slot \(slot) level")
            let names: [String] = try Self.differences(placed, expected)
            #expect(names.isEmpty, "band \(band) slot \(slot) differs in \(names)")
        }
    }

    /// One generated slot per band (``fillOneSlot``) through `CurriculumBandFiller.fillOne` with the compiler's
    /// candidate and the stored earlier slots as the seen set equals its stored entry (FR-R03G2003-010).
    @Test(arguments: 0..<5) func slotEqualsFillOne(band: Int) throws {
        let slot: Int = Self.fillOneSlot
        let stored: [Entry] = try Self.storedBand(band)
        let expected: Entry = try #require(Self.generated(stored, slot: slot), "band \(band) has no slot \(slot)")
        let seen: Set<String> = Self.seenKeys(Self.earlier(stored, slot: slot))
        let shape: Shape = Manifest.standard.shapes[band]
        let filled: CurriculumSlotFill<Compiler.Accepted> = try CurriculumBandFiller.fillOne(
            band: band, perBand: Manifest.perBand, position: slot, attempts: shape.attempts,
            seed: Manifest.standard.seed, seen: seen, as: Failure.self,
            candidate: { (random: inout SeededRandom, known: Set<String>) -> Result<
                CurriculumCandidate<Compiler.Accepted>, CurriculumRejection> in
                Compiler.candidate(shape, band: band, random: &random, seen: known)
            })
        let recipe: Recipe = Compiler.recipe(of: expected)
        let label: String = "band \(band) slot \(slot) (\(expected.level.id))"
        print("PROBE curriculum-fill-one band \(band) slot \(slot) attempt \(filled.attempt)")
        #expect(filled.attempt == expected.attempt, "\(label) attempt \(filled.attempt)")
        #expect(filled.candidate.order == expected.moveCount, "\(label)")
        #expect(filled.candidate.fingerprint == (try Self.keyFingerprint(recipe)), "\(label) fingerprint")
        #expect(filled.candidate.key == Compiler.geometryKey(recipe), "\(label) key")
        let value: Compiler.Accepted = filled.candidate.value
        #expect(value.witness.target == expected.target, "\(label)")
        #expect(value.witness.moves == expected.moves, "\(label)")
        #expect(value.witness.work == expected.work, "\(label)")
        #expect(value.witness.contrast == expected.contrast, "\(label)")
        #expect(value.repairs == expected.repairs, "\(label)")
        var rejected: Int = 0
        for (_, count) in filled.rejections { rejected += count }
        #expect(rejected == filled.attempt, "\(label) rejections \(filled.rejections)")
    }

    /// SC-R03G2003-004: compiling band index 0 twice gives the same bytes (the shared static is one compile).
    @Test func firstBandCompilesIdenticallyTwice() throws {
        let first: [Entry] = try Self.freshBand(0).get()
        let second: [Entry] = try Compiler.compileBand(Manifest.standard, band: 0)
        let standard: Manifest = Manifest.standard
        let firstBytes: Data = Curriculum(id: standard.id, seed: standard.seed, entries: first,
                                          rejections: [:]).encoded()
        let secondBytes: Data = Curriculum(id: standard.id, seed: standard.seed, entries: second,
                                           rejections: [:]).encoded()
        #expect(firstBytes == secondBytes)
    }

    /// US2 AC2: the seed + 1 keeps band 0's 2 authored levels and changes at least one of its 18 generated levels.
    @Test func otherSeedChangesFirstBand() throws {
        let standard: Manifest = Manifest.standard
        let other: Manifest = try #require(Self.reseeded(standard.seed &+ 1))
        #expect(other.authored == standard.authored)
        let mine: [Entry] = try Self.freshBand(0).get()
        let theirs: [Entry] = try Compiler.compileBand(other, band: 0)
        try #require(theirs.count == Manifest.perBand && mine.count == Manifest.perBand)
        for position in 0..<Manifest.authoredPerBand {
            let id: String = Self.levelID(position)
            #expect(theirs[position].level == mine[position].level, "\(id)")
            #expect(theirs[position].target == mine[position].target, "\(id)")
            #expect(theirs[position].moves == mine[position].moves, "\(id)")
        }
        var mineGenerated: Set<String> = []
        var theirsGenerated: Set<String> = []
        for position in Manifest.authoredPerBand..<Manifest.perBand {
            mineGenerated.insert(try Self.keyFingerprint(Compiler.recipe(of: mine[position])))
            theirsGenerated.insert(try Self.keyFingerprint(Compiler.recipe(of: theirs[position])))
        }
        #expect(mineGenerated != theirsGenerated, "another seed generates the same band-0 levels")
    }

    // MARK: Uniqueness and proofs (SC-R03G2003-002, 003, 006; FR-R03G2003-005, 006, 007; T-R03G2003-021)

    /// One `ProofRange`: each level `solved` with one solution, the stored target, moves and work, a certificate that
    /// `verifyCertificate` re-checks to 1, a contrast equal to the target's first listed toggle, moves in the band's
    /// range, `verify` true; the compiler's timeline counter equals the solver (count 1, no competitor); the recipe's
    /// hidden timeline is the target and the rows are the start-to-target differences.
    @Test(arguments: TimeLockLabyrinthCurriculumTests.proofRanges)
    func rangeIsUniqueAndProven(range: ProofRange) throws {
        let stored: [Entry] = try Self.storedBand(range.band)
        for position in range.slots {
            let entry: Entry = stored[position]
            let level: Level = entry.level
            let id: String = level.id
            let found: LabyrinthWitness = try #require(try Self.solved(level), "\(id)")
            #expect(found.solutionCount == 1, "\(id) solutions \(found.solutionCount)")
            #expect(found.target == entry.target, "\(id)")
            #expect(found.moves == entry.moves, "\(id)")
            #expect(found.moveCount == entry.moveCount, "\(id)")
            #expect(found.work == entry.work, "\(id) work \(found.work)")
            #expect(found.contrast == entry.contrast, "\(id)")
            #expect(!found.contradictsFlag, "\(id)")
            let certificate: ProductRefutation = try #require(found.certificate, "\(id) has no certificate")
            #expect(try Replay.verifyCertificate(level, certificate) == 1, "\(id)")
            #expect(Replay.verify(level, witness: found), "\(id)")
            if entry.authored {
                #expect(Self.authoredMoveRange.contains(entry.moveCount), "\(id)")
            } else {
                #expect(Manifest.standard.shapes[range.band].moves.contains(entry.moveCount), "\(id)")
            }
            // The contrast is the target's first listed toggle, judged by the run, and does not escape.
            let first: LabyrinthToggle? = Run.moves(level, entry.target).first
            #expect(entry.contrast.move == first, "\(id): contrast")
            let moved: LabyrinthPatterns = try #require(Run.applied(level, entry.target, entry.contrast.move), "\(id)")
            #expect(Run.physicalJudge(level, moved) == entry.contrast.reason, "\(id)")
            if case .escaped = entry.contrast.reason { Issue.record("\(id): the contrast escapes") }
            // The rows are the start-to-target differences in run order.
            #expect(entry.moves == Curriculum.differences(level, from: level.startPatterns, to: entry.target),
                    "\(id)")
            // The counter equals the solver (count; a unique level has no competitor).
            let goal: [Int] = S.values(level, entry.target)
            let counted: Compiler.TimelineCount = try #require(Compiler.timelines(level, goal: goal), "\(id)")
            #expect(counted.count == found.solutionCount, "\(id) counter \(counted.count)")
            #expect(counted.competitor == nil, "\(id) competitor \(String(describing: counted.competitor))")
            // The recipe's hidden timeline is the target (the hidden traveler escapes after every repair).
            let recipe: Recipe = Compiler.recipe(of: entry)
            #expect(Self.hidden(recipe) == entry.target, "\(id): hidden timeline")
            #expect(Compiler.goal(recipe) == goal, "\(id): goal")
            print("PROBE curriculum-proof \(id) work \(found.work) certificate \(certificate.entries.count)")
        }
    }

    /// FR-R03G2003-007, SC-R03G2003-003: 100 distinct stored fingerprints, "tl-key" fingerprints and geometry keys.
    @Test func keysAndFingerprintsAreDistinct() throws {
        let catalog: Curriculum = try Self.catalog()
        var fingerprints: Set<String> = []
        var keyFingerprints: Set<String> = []
        var keys: Set<String> = []
        for entry in catalog.entries {
            let made: Recipe = Compiler.recipe(of: entry)
            fingerprints.insert(entry.level.fingerprint)
            keyFingerprints.insert(try Self.keyFingerprint(made))
            keys.insert(Compiler.geometryKey(made))
            let seen: [String] = Compiler.seenKeys(of: entry)
            #expect(seen.contains(Compiler.geometryKey(made)), "\(entry.level.id)")
            #expect(seen.contains(try Self.keyFingerprint(made)), "\(entry.level.id)")
        }
        #expect(fingerprints.count == catalog.entries.count)
        #expect(keyFingerprints.count == catalog.entries.count)
        #expect(keys.count == catalog.entries.count)
    }

    /// SC-R03G2003-006: within each band the 18 generated move counts never decrease; the medians rise strictly.
    @Test func generatedMovesRise() throws {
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
            medians.append(Self.median(moves))
            print("PROBE curriculum-band-moves \(band) \(moves)")
        }
        // MODEL: out.txt "generated median" (printed).
        print("PROBE curriculum-band-medians \(medians) model [1.5, 2.0, 3.0, 4.0, 7.0]")
        for band in 1..<medians.count {
            #expect(medians[band - 1] < medians[band], "medians \(medians)")
        }
    }

    // MARK: Teaching (SC-R03G2003-005; FR-R03G2003-008; T-R03G2003-023)

    /// The authored recipes alone (no resource): each "tl-key" level solves from its start with one solution, the
    /// spec's witness, contrast, work and certificate size, and uses its own tag; the recipe is the model's; authored
    /// 1's and 7's "tl-key" fingerprints are the model's.
    @Test func authoredRecipesSolveAsTheSpecSays() throws {
        let authored: [Recipe] = Manifest.standard.authored
        let witnesses: [String] = Self.authoredWitnesses()
        let texts: [String] = Self.authoredRecipeTexts()
        let prefixes: [String] = Self.authoredKeyPrefixes()
        for index in 0..<authored.count {
            let recipe: Recipe = authored[index]
            let label: String = "authored \(index + 1)"
            F.checkPin("\(label) recipe", try Self.recipeText(recipe), texts[index])
            let level: Level = try Self.keyLevel(recipe)
            let target: LabyrinthPatterns = try #require(Self.hidden(recipe), "\(label)")
            if case .escaped = Run.physicalJudge(level, target) {} else {
                Issue.record("\(label): the hidden patterns do not escape")
            }
            let found: LabyrinthWitness = try #require(try Self.solved(level), "\(label)")
            #expect(found.solutionCount == 1, "\(label)")
            #expect(found.target == target, "\(label)")
            F.checkPin("\(label) moves", String(found.moveCount), String(Self.authoredMoves[index]))
            F.checkPin("\(label) witness", S.texts(found.moves).joined(separator: ", "), witnesses[index])
            F.checkPin("\(label) contrast", S.contrastText(found.contrast) ?? "-", Self.authoredContrasts[index])
            F.checkPin("\(label) work", String(found.work), String(Self.authoredWork[index]))
            let certificate: ProductRefutation = try #require(found.certificate, "\(label)")
            F.checkPin("\(label) certificate", String(certificate.entries.count),
                       String(Self.authoredCertificates[index]))
            #expect(try Replay.verifyCertificate(level, certificate) == 1, "\(label)")
            let used: Set<LabyrinthIdea> = Compiler.ideas(level, witness: found)
            if let tag = recipe.idea { #expect(used.contains(tag), "\(label) does not use \(tag)") }
            let band: Int = index / Manifest.authoredPerBand
            #expect(used.isSubset(of: Self.taught(through: band)), "\(label) uses \(Self.sortedText(used))")
            print("PROBE curriculum-model \(label) ideas \(Self.sortedText(used))")
            let fingerprint: String = level.fingerprint
            if index == 0 || index == 6 {
                F.checkPin("\(label) tl-key fingerprint", Self.prefix(fingerprint, 20), prefixes[index])
            } else {
                let same: String = Self.prefix(fingerprint, 20) == prefixes[index] ? "equal" : "differ"
                print("PROBE curriculum-model \(label) tl-key \(same) \(Self.prefix(fingerprint, 20))")
            }
        }
    }

    /// US4 AC1: the first 2 entries of each band are the authored recipes in order, with their idea tags, notes,
    /// moves, budgets, witnesses, contrasts and work; 0 repairs, attempt 0, slot = position; the catalog level is the
    /// recipe as written.
    @Test func authoredLevelsOpenEachBand() throws {
        let catalog: Curriculum = try Self.catalog()
        let authored: [Recipe] = Manifest.standard.authored
        let witnesses: [String] = Self.authoredWitnesses()
        let notes: [String] = Self.authoredNotes()
        for band in 0..<Manifest.bandCount {
            for position in 0..<Manifest.authoredPerBand {
                let entry: Entry = catalog.entries[Self.bandStart(band) + position]
                let id: String = entry.level.id
                let recipeIndex: Int = band * Manifest.authoredPerBand + position
                let recipe: Recipe = authored[recipeIndex]
                #expect(entry.authored, "\(id)")
                #expect(entry.idea == Self.authoredIdeas[recipeIndex] && entry.idea == recipe.idea, "\(id)")
                #expect(entry.note == notes[recipeIndex] && entry.note == recipe.note, "\(id)")
                #expect((entry.note ?? "").count <= Manifest.maxNoteLength, "\(id)")
                F.checkPin("\(id) moves", String(entry.moveCount), String(Self.authoredMoves[recipeIndex]))
                F.checkPin("\(id) budget", String(entry.level.budget), String(Self.authoredBudgets[recipeIndex]))
                F.checkPin("\(id) witness", S.texts(entry.moves).joined(separator: ", "), witnesses[recipeIndex])
                F.checkPin("\(id) contrast", S.contrastText(entry.contrast) ?? "-",
                           Self.authoredContrasts[recipeIndex])
                F.checkPin("\(id) work", String(entry.work), String(Self.authoredWork[recipeIndex]))
                #expect(entry.repairs == 0 && entry.attempt == 0 && entry.slot == position, "\(id)")
                let rebuilt: Level = try Compiler.level(from: recipe, id: id, budget: entry.level.budget)
                #expect(rebuilt == entry.level, "\(id)")
                #expect(entry.target == Self.hidden(recipe), "\(id)")
                #expect(entry.level.startPatterns == recipe.start, "\(id)")
                #expect(entry.level.budget == entry.moveCount + recipe.slack, "\(id)")
            }
        }
    }

    /// FR-R03G2003-008, SC-R03G2003-005: every entry's ideas were introduced at or before its band; a generated
    /// entry's lie in its band's allowed set; each authored entry uses its tag. Idea use printed beside the model.
    @Test func ideasAreTaughtBeforeUse() throws {
        let catalog: Curriculum = try Self.catalog()
        var counts: [LabyrinthIdea: Int] = [:]
        for idea in LabyrinthIdea.allCases {
            #expect(Compiler.introduction(of: idea) == Self.introductionBand[idea], "\(idea)")
        }
        for entry in catalog.entries {
            let used: Set<LabyrinthIdea> = Compiler.ideas(entry.level, witness: Curriculum.witness(entry))
            for idea in used { counts[idea, default: 0] += 1 }
            #expect(used.isSubset(of: Self.taught(through: entry.band)),
                    "\(entry.level.id) uses \(Self.sortedText(used)) in band \(entry.band)")
            #expect(Compiler.isTaught(used, band: entry.band), "\(entry.level.id)")
            if !entry.authored {
                #expect(used.isSubset(of: Manifest.standard.shapes[entry.band].ideas), "\(entry.level.id)")
            }
            if let tag = entry.idea { #expect(used.contains(tag), "\(entry.level.id) does not use \(tag)") }
        }
        var parts: [String] = []
        for idea in LabyrinthIdea.allCases { parts.append("\(idea.rawValue)=\(counts[idea] ?? 0)") }
        // MODEL: out.txt "idea use" (printed).
        print("PROBE curriculum-idea-counts \(parts.joined(separator: " ")) model wait=98 open=86 lock=50 vigil=45"
              + " relay=59 crossfire=56 bend=40 reach=10 trio=16 cycle=13")
    }

    // MARK: Manifest refusals (US5 AC1; SC-R03G2003-007; FR-R03G2003-012; T-R03G2003-027)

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
    static func refusal(shapes: [Shape], authored: [Recipe], id: String = "time-lock-labyrinth") -> Failure? {
        refusal { () throws(Failure) in
            _ = try Manifest(id: id, seed: 1, shapes: shapes, authored: authored)
        }
    }

    /// The refusal of the compiler's authored check of `recipe` as recipe `index` in `band` with `seen`, or nil.
    static func authoredRefusal(_ recipe: Recipe, index: Int, band: Int, seen: Set<String>) -> Failure? {
        var held: Set<String> = seen
        return refusal { () throws(Failure) in
            _ = try Compiler.checkAuthored(recipe, index: index, band: band, seen: &held)
        }
    }

    /// `shape` with other values (nil keeps the shape's own; `route` takes a double optional to set nil).
    static func reshaped(_ shape: Shape, name: String? = nil, patterns: [[LabyrinthRole]]? = nil,
                         loops: [Int]? = nil, columns: ClosedRange<Int>? = nil, rows: ClosedRange<Int>? = nil,
                         route: ClosedRange<Int>?? = nil, sentinels: ClosedRange<Int>? = nil,
                         mostSentinels: Int? = nil, amplitudes: ClosedRange<Int>? = nil,
                         hold: ClosedRange<Int>? = nil, walk: ClosedRange<Int>? = nil,
                         moves: ClosedRange<Int>? = nil, slack: Int? = nil, mostLocked: Int? = nil,
                         attempts: Int? = nil) -> Shape {
        Shape(name: name ?? shape.name, patterns: patterns ?? shape.patterns, loops: loops ?? shape.loops,
              columns: columns ?? shape.columns, rows: rows ?? shape.rows, bent: shape.bent,
              route: route ?? shape.route, sentinels: sentinels ?? shape.sentinels,
              mostSentinels: mostSentinels ?? shape.mostSentinels, amplitudes: amplitudes ?? shape.amplitudes,
              hold: hold ?? shape.hold, walk: walk ?? shape.walk, moves: moves ?? shape.moves,
              slack: slack ?? shape.slack, mostLocked: mostLocked ?? shape.mostLocked, ideas: shape.ideas,
              attempts: attempts ?? shape.attempts)
    }

    /// `recipe` with other parts (nil keeps the recipe's own).
    static func rebuilt(_ recipe: Recipe, sentinel: [Int]? = nil, hold: Int? = nil, start: LabyrinthPatterns? = nil,
                        slack: Int? = nil, idea: LabyrinthIdea?? = nil, note: String?? = nil) -> Recipe {
        var pivots: [Int] = recipe.sentinelPivots
        var axes: [Int] = recipe.sentinelAxes
        var amplitudes: [Int] = recipe.sentinelAmplitudes
        var offsets: [Int] = recipe.sentinelOffsets
        var directions: [Int] = recipe.sentinelDirections
        if let sentinel, sentinel.count == 5 {
            pivots = [sentinel[0]]
            axes = [sentinel[1]]
            amplitudes = [sentinel[2]]
            offsets = [sentinel[3]]
            directions = [sentinel[4]]
        }
        return Recipe(columns: recipe.columns, rows: recipe.rows, route: recipe.route, gateIndices: recipe.gateIndices,
                      loop: recipe.loop, locked: recipe.locked, sentinelPivots: pivots, sentinelAxes: axes,
                      sentinelAmplitudes: amplitudes, sentinelOffsets: offsets, sentinelDirections: directions,
                      hold: hold ?? recipe.hold, start: start ?? recipe.start, slack: slack ?? recipe.slack,
                      idea: idea ?? recipe.idea, note: note ?? recipe.note)
    }

    /// The shape refusals, one or two per field in the check order of §Input schema: (band, shape, reason). Each
    /// changes one field of a standard shape.
    static func shapeCases(_ shapes: [Shape]) -> [(Int, Shape, String)] {
        var cases: [(Int, Shape, String)] = []
        cases.append((0, reshaped(shapes[0], name: ""), "name"))
        cases.append((0, reshaped(shapes[0], name: String(repeating: "w", count: 33)), "name"))
        let noPattern: [[LabyrinthRole]] = []
        cases.append((0, reshaped(shapes[0], patterns: noPattern), "patterns"))
        cases.append((1, reshaped(shapes[1], patterns: [roles("l")]), "patterns"))
        cases.append((2, reshaped(shapes[2], patterns: [roles("")]), "patterns"))
        cases.append((4, reshaped(shapes[4], patterns: [roles("fffffff")]), "patterns"))
        let noLoop: [Int] = []
        cases.append((0, reshaped(shapes[0], loops: noLoop), "loops"))
        cases.append((1, reshaped(shapes[1], loops: [9]), "loops"))
        cases.append((0, reshaped(shapes[0], loops: [1, 2]), "loops"))
        cases.append((0, reshaped(shapes[0], columns: 1...7), "columns"))
        cases.append((2, reshaped(shapes[2], columns: 6...13), "columns"))
        cases.append((0, reshaped(shapes[0], rows: 1...4), "rows"))
        cases.append((3, reshaped(shapes[3], rows: 4...13), "rows"))
        let noRoute: ClosedRange<Int>? = nil
        cases.append((3, reshaped(shapes[3], route: .some(noRoute)), "route"))
        cases.append((3, reshaped(shapes[3], route: .some(1...14)), "route"))
        cases.append((4, reshaped(shapes[4], route: .some(10...33)), "route"))
        cases.append((0, reshaped(shapes[0], route: .some(2...4)), "route"))
        cases.append((0, reshaped(shapes[0], sentinels: 0...1), "sentinels"))
        cases.append((3, reshaped(shapes[3], sentinels: 1...4), "sentinels"))
        cases.append((2, reshaped(shapes[2], mostSentinels: 0), "mostSentinels"))
        cases.append((4, reshaped(shapes[4], mostSentinels: 4), "mostSentinels"))
        cases.append((0, reshaped(shapes[0], amplitudes: 0...2), "amplitudes"))
        cases.append((3, reshaped(shapes[3], amplitudes: 1...5), "amplitudes"))
        cases.append((1, reshaped(shapes[1], hold: -1...1), "hold"))
        cases.append((4, reshaped(shapes[4], hold: 1...7), "hold"))
        cases.append((0, reshaped(shapes[0], walk: 0...2), "walk"))
        cases.append((4, reshaped(shapes[4], walk: 6...41), "walk"))
        cases.append((3, reshaped(shapes[3], moves: 0...6), "moves"))
        cases.append((4, reshaped(shapes[4], walk: 6...20, moves: 6...13), "moves"))
        // Within 1 … 12, but above the walk's upper bound (moves 1 … 3 with walk 1 … 2).
        cases.append((0, reshaped(shapes[0], moves: 1...3), "moves"))
        cases.append((4, reshaped(shapes[4], slack: 11), "slack"))
        cases.append((4, reshaped(shapes[4], slack: -1), "slack"))
        cases.append((3, reshaped(shapes[3], mostLocked: -1), "mostLocked"))
        cases.append((3, reshaped(shapes[3], mostLocked: 6), "mostLocked"))
        cases.append((0, reshaped(shapes[0], attempts: 0), "attempts"))
        cases.append((4, reshaped(shapes[4], attempts: 10_001), "attempts"))
        return cases
    }

    /// A sentinel (pivot, axis, amplitude, offset, direction) for authored 1's geometry whose "tl-key" level builds
    /// (no tick-0 contact, a start that does not escape) but whose hidden traveler does not escape: the first in a
    /// fixed scan order (pivot, axis, amplitude 1 … 2, offset −A … A, direction +1 then −1), found from the
    /// rules.
    static func catchingSentinel(_ recipe: Recipe) throws -> [Int]? {
        let target: LabyrinthPatterns = try #require(hidden(recipe))
        for pivot in 0..<(recipe.columns * recipe.rows) {
            for axis in 0...1 {
                for amplitude in 1...2 {
                    for offset in -amplitude...amplitude {
                        for direction in [1, -1] {
                            let sentinel: [Int] = [pivot, axis, amplitude, offset, direction]
                            let made: Recipe = rebuilt(recipe, sentinel: sentinel)
                            let built: Result<Level, TimeLockLabyrinthError> = Result {
                                () throws(TimeLockLabyrinthError) in
                                try Compiler.level(from: made, id: Manifest.keyID, budget: Manifest.keyBudget)
                            }
                            guard case .success(let level) = built else { continue }
                            if case .escaped = Run.physicalJudge(level, target) { continue }
                            return sentinel
                        }
                    }
                }
            }
        }
        return nil
    }

    /// The recipe refusals in the check order of §Input schema: (index, recipe, reason).
    static func recipeCases(_ authored: [Recipe]) throws -> [(Int, Recipe, String)] {
        var cases: [(Int, Recipe, String)] = []
        // A start equal to the hidden patterns (authored 1 with start "010").
        let hiddenOne: LabyrinthPatterns = try #require(hidden(authored[0]))
        cases.append((0, rebuilt(authored[0], start: hiddenOne), "start"))
        // The level's own rules through the "tl-key" level: hold 7 (above the rules' 6).
        cases.append((0, rebuilt(authored[0], hold: 7), "r3-g20.hold"))
        // The target: a sentinel that catches the hidden traveler (found by a fixed scan of the rules).
        let catching: [Int] = try #require(try catchingSentinel(authored[0]), "no catching sentinel for authored 1")
        print("PROBE curriculum-target-case authored 1 sentinel \(catching)")
        cases.append((0, rebuilt(authored[0], sentinel: catching), "target"))
        cases.append((0, rebuilt(authored[0], slack: 11), "slack"))
        cases.append((4, rebuilt(authored[4], slack: -1), "slack"))
        let missingIdea: LabyrinthIdea? = nil
        cases.append((5, rebuilt(authored[5], idea: .some(missingIdea)), "idea"))
        let tooLong: String? = String(repeating: "n", count: 81)
        cases.append((6, rebuilt(authored[6], note: .some(tooLong)), "note"))
        let empty: String? = ""
        cases.append((7, rebuilt(authored[7], note: .some(empty)), "note"))
        let missingNote: String? = nil
        cases.append((8, rebuilt(authored[8], note: .some(missingNote)), "note"))
        // The idea is checked before the note.
        cases.append((9, rebuilt(authored[9], idea: .some(missingIdea), note: .some(missingNote)), "idea"))
        return cases
    }

    @Test func manifestRefusalsNameTheFirstBadValue() throws {
        let standard: Manifest = Manifest.standard
        let shapes: [Shape] = standard.shapes
        let authored: [Recipe] = standard.authored
        var shapes4: [Shape] = shapes
        shapes4.removeLast()
        var authored9: [Recipe] = authored
        authored9.removeLast()

        var cases: [(String, Failure?, Failure)] = []
        cases.append(("id with a space",
                      Self.refusal(shapes: shapes, authored: authored, id: "Time Lock"), .manifest("id")))
        cases.append(("empty id", Self.refusal(shapes: shapes, authored: authored, id: ""), .manifest("id")))
        cases.append(("65-character id",
                      Self.refusal(shapes: shapes, authored: authored, id: String(repeating: "t", count: 65)),
                      .manifest("id")))
        cases.append(("4 shapes", Self.refusal(shapes: shapes4, authored: authored), .manifest("shapes")))
        cases.append(("9 recipes", Self.refusal(shapes: shapes, authored: authored9), .manifest("authored")))
        for (band, shape, reason) in Self.shapeCases(shapes) {
            var list: [Shape] = shapes
            list[band] = shape
            cases.append(("band \(band) \(reason)", Self.refusal(shapes: list, authored: authored),
                          .shape(band: band, reason: reason)))
        }
        for (index, recipe, reason) in try Self.recipeCases(authored) {
            var list: [Recipe] = authored
            list[index] = recipe
            cases.append(("recipe \(index) \(reason)", Self.refusal(shapes: shapes, authored: list),
                          .recipe(index: index, reason: reason)))
        }
        // The id before the shapes, the shape count before the recipe count, the shapes before the recipes, an
        // earlier band before a later one, an earlier recipe before a later one.
        var both: [Shape] = shapes
        both[4] = Self.reshaped(shapes[4], slack: 11)
        var bothRecipes: [Recipe] = authored
        bothRecipes[0] = Self.rebuilt(authored[0], slack: 11)
        bothRecipes[9] = Self.rebuilt(authored[9], hold: 7)
        cases.append(("id first", Self.refusal(shapes: both, authored: bothRecipes, id: "Labyrinth"),
                      .manifest("id")))
        cases.append(("shapes first", Self.refusal(shapes: shapes4, authored: authored9), .manifest("shapes")))
        cases.append(("shape before recipe", Self.refusal(shapes: both, authored: bothRecipes),
                      .shape(band: 4, reason: "slack")))
        both[1] = Self.reshaped(shapes[1], attempts: 10_001)
        cases.append(("earlier band", Self.refusal(shapes: both, authored: bothRecipes),
                      .shape(band: 1, reason: "attempts")))
        cases.append(("earlier recipe", Self.refusal(shapes: shapes, authored: bothRecipes),
                      .recipe(index: 0, reason: "slack")))
        // Within one shape the earlier field is named first (moves before slack before attempts).
        let many: Shape = Self.reshaped(shapes[2], moves: 0...3, slack: 11, attempts: 10_001)
        var manyList: [Shape] = shapes
        manyList[2] = many
        cases.append(("moves before slack", Self.refusal(shapes: manyList, authored: authored),
                      .shape(band: 2, reason: "moves")))
        // Within one recipe the start comes first, then the level rules, then slack and note.
        let tooLong: String? = String(repeating: "n", count: 81)
        var worst: [Recipe] = authored
        worst[3] = Self.rebuilt(authored[3], hold: 7, slack: 11, note: .some(tooLong))
        cases.append(("level before slack", Self.refusal(shapes: shapes, authored: worst),
                      .recipe(index: 3, reason: "r3-g20.hold")))
        let hiddenFour: LabyrinthPatterns = try #require(Self.hidden(authored[3]))
        worst[3] = Self.rebuilt(authored[3], hold: 7, start: hiddenFour)
        cases.append(("start before level", Self.refusal(shapes: shapes, authored: worst),
                      .recipe(index: 3, reason: "start")))

        #expect(cases.count >= 50)
        for (label, found, expected) in cases {
            #expect(found == expected, "\(label): \(String(describing: found))")
            #expect(found?.reasonCode == Self.reasonCode, "\(label)")
        }
        #expect(Self.refusal(shapes: shapes, authored: authored) == nil)
        #expect(Self.refusal(shapes: shapes, authored: authored, id: String(repeating: "t", count: 64)) == nil)
    }

    // MARK: Compilation refusals (US5 AC2, AC3; FR-R03G2003-009)

    /// US5 AC2: band 0 with 1 attempt per level is exhausted at its first generated level (global index 2) with its
    /// counts by reason (attempt 0 of position 2 is the model's band-1 first draft, `ambiguous`); no partial catalog.
    @Test func exhaustedBandReportsCounts() throws {
        let manifest: Manifest = Self.exhaustedManifest()
        try #require(manifest.shapes.count == Manifest.bandCount)
        #expect(manifest.shapes[0].attempts == 1)
        var compiled: Curriculum? = nil
        let found: Failure? = Self.refusal { () throws(Failure) in
            compiled = try Compiler.compile(manifest)
        }
        #expect(compiled == nil, "a partial catalog was returned")
        #expect(found?.reasonCode == Self.reasonCode)
        // MODEL: out.txt "first drafts" band 1 verdict ambiguous.
        let expected: Failure = .exhausted(band: 0, level: Manifest.authoredPerBand, rejections: ["ambiguous": 1])
        #expect(found == expected, "\(String(describing: found))")
    }

    /// US5 AC3: counterexample 2 as authored recipe 1 (its idea and note kept or given; its start the all-closed
    /// `closedStart`, which never escapes, so the manifest checks pass whatever start the fixture carries) is refused
    /// `recipe(index: 0, reason: "ambiguous")` by the compiler's authored check, before its start is used.
    @Test func ambiguousAuthoredRecipeIsRefused() throws {
        let standard: Manifest = Manifest.standard
        let base: Recipe = Self.cx2Recipe()
        let note: String = base.note ?? "Counterexample 2: the early departure escapes too."
        let recipe: Recipe = Self.rebuilt(base, start: Compiler.closedStart(base), idea: .some(base.idea ?? .wait),
                                          note: .some(note))
        #expect(Self.hidden(recipe)?.line == "01", "counterexample 2's hidden patterns")
        var authored: [Recipe] = standard.authored
        authored[0] = recipe
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: standard.shapes,
                                              authored: authored)
        let found: Failure? = Self.refusal { () throws(Failure) in
            _ = try Compiler.compileBand(manifest, band: 0)
        }
        #expect(found == .recipe(index: 0, reason: "ambiguous"), "\(String(describing: found))")
        #expect(found?.reasonCode == Self.reasonCode)
        let direct: Failure? = Self.authoredRefusal(recipe, index: 0, band: 0, seen: [])
        #expect(direct == .recipe(index: 0, reason: "ambiguous"), "\(String(describing: direct))")
    }

    // MARK: Stored-form refusals D1 … D17, P1 … P6 (spec "Stored catalog refusals"; SC-R03G2003-007)

    /// The decode refusal of `data`, or nil when it decodes.
    static func decodeRefusal(_ data: Data) -> Failure? {
        refusal { () throws(Failure) in
            _ = try Curriculum.decode(data)
        }
    }

    /// The catalog `catalog` with entry `index` replaced by `entry`, encoded with its own (recomputed) digest.
    static func replaced(_ catalog: Curriculum, index: Int, by entry: Entry) -> Data {
        var entries: [Entry] = catalog.entries
        entries[index] = entry
        return Curriculum(id: catalog.id, seed: catalog.seed, entries: entries, rejections: catalog.rejections)
            .encoded()
    }

    /// `entry` with other fields (nil keeps the entry's own).
    static func modified(_ entry: Entry, band: Int? = nil, world: Int? = nil, slot: Int? = nil,
                         authored: Bool? = nil, level: Level? = nil, target: LabyrinthPatterns? = nil,
                         moves: [LabyrinthToggle]? = nil, moveCount: Int? = nil, solutionCount: Int? = nil,
                         repairs: Int? = nil, contrast: LabyrinthContrast? = nil,
                         note: String?? = nil) -> Entry {
        Entry(index: entry.index, band: band ?? entry.band, world: world ?? entry.world, tier: entry.tier,
              slot: slot ?? entry.slot, attempt: entry.attempt, authored: authored ?? entry.authored,
              level: level ?? entry.level, target: target ?? entry.target, moves: moves ?? entry.moves,
              moveCount: moveCount ?? entry.moveCount, solutionCount: solutionCount ?? entry.solutionCount,
              work: entry.work, repairs: repairs ?? entry.repairs, contrast: contrast ?? entry.contrast,
              idea: entry.idea, note: note ?? entry.note, palette: entry.palette, variety: entry.variety)
    }

    /// `level` rebuilt with another id, budget or flag (nil keeps its own).
    static func relevelled(_ level: Level, id: String? = nil, budget: Int? = nil,
                           flagged: Bool? = nil) throws -> Level {
        try Level(id: id ?? level.id, columns: level.columns, rows: level.rows, route: level.route,
                  gateIndices: level.gateIndices, gatePatterns: level.gatePatterns, loop: level.loop,
                  locked: level.locked, sentinelPivots: level.sentinelPivots, sentinelAxes: level.sentinelAxes,
                  sentinelAmplitudes: level.sentinelAmplitudes, sentinelOffsets: level.sentinelOffsets,
                  sentinelDirections: level.sentinelDirections, hold: level.hold, horizon: level.horizon,
                  budget: budget ?? level.budget, certifiedImpossible: flagged ?? level.certifiedImpossible)
    }

    /// The top-level JSON object of `data`.
    static func object(_ data: Data) throws -> [String: Any] {
        let parsed: Any = try JSONSerialization.jsonObject(with: data)
        return try #require(parsed as? [String: Any], "not a JSON object")
    }

    /// The canonical text of a parsed JSON value (wrapped in an array, sorted keys), for comparisons.
    static func canonicalText(_ value: Any) throws -> String {
        let data: Data = try JSONSerialization.data(withJSONObject: [value], options: [.sortedKeys])
        return String(decoding: data, as: UTF8.self)
    }

    /// What differs between two stored documents: the document keys other than `entries` (sorted), the indices of
    /// the entries that differ, and the keys that differ inside entry `index` (sorted; none when the counts differ).
    static func differingKeys(_ original: Data, _ tampered: Data,
                              index: Int) throws -> (document: [String], entries: [Int], fields: [String]) {
        let left: [String: Any] = try object(original)
        let right: [String: Any] = try object(tampered)
        var document: [String] = []
        var keys: Set<String> = Set(left.keys)
        for key in right.keys { keys.insert(key) }
        for key in keys where key != "entries" {
            let a: String = try canonicalText(left[key] ?? NSNull())
            let b: String = try canonicalText(right[key] ?? NSNull())
            if a != b { document.append(key) }
        }
        let leftEntries: [Any] = try #require(left["entries"] as? [Any])
        let rightEntries: [Any] = try #require(right["entries"] as? [Any])
        var entries: [Int] = []
        for position in 0..<max(leftEntries.count, rightEntries.count) {
            guard position < leftEntries.count, position < rightEntries.count else {
                entries.append(position)
                continue
            }
            if try canonicalText(leftEntries[position]) != canonicalText(rightEntries[position]) {
                entries.append(position)
            }
        }
        guard leftEntries.count == rightEntries.count, index >= 0, index < leftEntries.count else {
            return (document.sorted(), entries, [])
        }
        let leftEntry: [String: Any] = try #require(leftEntries[index] as? [String: Any])
        let rightEntry: [String: Any] = try #require(rightEntries[index] as? [String: Any])
        var fieldKeys: Set<String> = Set(leftEntry.keys)
        for key in rightEntry.keys { fieldKeys.insert(key) }
        var fields: [String] = []
        for key in fieldKeys {
            let a: String = try canonicalText(leftEntry[key] ?? NSNull())
            let b: String = try canonicalText(rightEntry[key] ?? NSNull())
            if a != b { fields.append(key) }
        }
        return (document.sorted(), entries, fields.sorted())
    }

    /// The parts of a stored entry the digest reads, decoded loosely (any JSON kind) so a tampered copy still yields
    /// a digest.
    struct LooseEntry: Decodable {
        let level: StoredJSONValue
        let moveCount: StoredJSONValue
        let target: StoredJSONValue
    }

    /// The parts of a stored document the digest reads.
    struct LooseDocument: Decodable {
        let id: String
        let entries: [LooseEntry]
    }

    /// The text of a loosely read JSON scalar: an integer or a string as written, anything else "?".
    static func scalarText(_ value: StoredJSONValue) -> String {
        switch value {
        case .int(let number): return String(number)
        case .string(let text): return text
        default: return "?"
        }
    }

    /// The patterns line of a loosely read target {"gates": [[…], …]} ("?" for any other shape).
    static func targetLine(_ value: StoredJSONValue) -> String {
        guard case .object(let fields) = value, case .some(.array(let gates)) = fields["gates"] else { return "?" }
        var parts: [String] = []
        for gate in gates {
            guard case .array(let slots) = gate else { return "?" }
            var text: String = ""
            for slot in slots {
                guard case .int(let number) = slot else { return "?" }
                text += String(number)
            }
            parts.append(text)
        }
        return parts.joined(separator: "|")
    }

    /// The digest of spec Q9 recomputed from the stored text alone: each line the SHA-256 of the level object's
    /// `CanonicalJSON` bytes, the move count and the target line. Equal to the catalog's digest for every stored
    /// catalog; for a tampered copy, its recomputed digest.
    static func textDigest(_ data: Data) throws -> String {
        let document: LooseDocument = try JSONDecoder().decode(LooseDocument.self, from: data)
        var lines: [String] = []
        for entry in document.entries {
            let fingerprint: String = StableHash.sha256Hex(Array(try CanonicalJSON.data(entry.level)))
            lines.append(fingerprint + " " + scalarText(entry.moveCount) + " " + targetLine(entry.target))
        }
        return CurriculumText.catalogDigest(id: document.id, lines: lines)
    }

    /// `data` (a stored document) with its digest replaced by ``textDigest(_:)`` of itself.
    static func redigested(_ data: Data) throws -> Data {
        let text: String = String(decoding: data, as: UTF8.self)
        let stored: String = try #require(try object(data)["digest"] as? String)
        let fresh: String = try textDigest(data)
        return Data(text.replacingOccurrences(of: "\"digest\":\"\(stored)\"", with: "\"digest\":\"\(fresh)\"").utf8)
    }

    /// The stored text of entry `index` of `catalog` (the exact bytes inside the full document).
    static func entryText(_ catalog: Curriculum, index: Int) throws -> String {
        let single: Curriculum = Curriculum(id: "x", seed: 1, entries: [catalog.entries[index]], rejections: [:])
        let singleText: String = String(decoding: single.encoded(), as: UTF8.self)
        let open: Range<String.Index> = try #require(singleText.range(of: "\"entries\":["))
        let close: Range<String.Index> = try #require(singleText.range(of: "],\"id\":\"x\"", options: .backwards))
        return String(singleText[open.upperBound..<close.lowerBound])
    }

    /// The stored document with `from` replaced by `to` inside the stored text of entry `index` only, its digest
    /// then recomputed from the text (``redigested(_:)``).
    static func textTampered(_ catalog: Curriculum, index: Int, from: String, to: String) throws -> Data {
        let full: String = String(decoding: catalog.encoded(), as: UTF8.self)
        let text: String = try entryText(catalog, index: index)
        try #require(text.contains(from), "entry \(index) has no \(from)")
        let changed: String = text.replacingOccurrences(of: from, with: to)
        try #require(changed != text)
        try #require(full.contains(text))
        return try redigested(Data(full.replacingOccurrences(of: text, with: changed).utf8))
    }

    /// The stored text of a move row, for example ["g0",2] (ids "g<k>", `TimeLockLabyrinthRun.gateID`).
    static func rowText(_ toggle: LabyrinthToggle) -> String {
        "[\"g\(toggle.gate)\",\(toggle.slot)]"
    }

    /// The stored text of a list of move rows, for example [["g0",0],["g0",2]].
    static func rowsText(_ toggles: [LabyrinthToggle]) -> String {
        var rows: [String] = []
        for toggle in toggles { rows.append(rowText(toggle)) }
        return "[" + rows.joined(separator: ",") + "]"
    }

    /// One tampered copy: its label, the refusal it names (D1 … D17, P1 … P6), the expected case, the copy, the
    /// untampered sibling (built by the same path without the edit), and what it changes: entry `index` and its
    /// field `field`, or the document key `field` (index nil); `recomputed` whether its digest is the recomputed one
    /// (all but D1's cut file and D17).
    struct Tamper {
        let label: String
        let check: String
        let expected: Failure
        let tampered: Data
        let sibling: Data
        let index: Int?
        let field: String?
        let recomputed: Bool
    }

    /// The number of tampered copies: the spec's 30.
    static let tamperCount: Int = 30

    /// The 30 tampered copies of the stored catalog (spec "Stored catalog refusals", T-R03G2003-027).
    static func tampers(_ catalog: Curriculum) throws -> [Tamper] {
        var result: [Tamper] = []
        let stored: Data = catalog.encoded()
        let text: String = String(decoding: stored, as: UTF8.self)
        let first: Entry = try #require(catalog.entries.first)
        let third: Entry = catalog.entries[2]
        // The spec's tl-001 (model): one free gate, loop 3, target "010", start "111", rows g0 s0, g0 s2, budget 6.
        try #require(first.level.gateCount == 1 && first.level.loop == 3, "tl-001 is one gate on loop 3")
        try #require(first.target.line == "010" && first.level.startPatterns.line == "111", "tl-001 is 111 → 010")
        let firstRows: [LabyrinthToggle] = [LabyrinthToggle(gate: 0, slot: 0), LabyrinthToggle(gate: 0, slot: 2)]
        try #require(first.moves == firstRows, "tl-001's rows are g0 s0, g0 s2")
        let firstSibling: Data = replaced(catalog, index: 0, by: modified(first))
        let thirdSibling: Data = replaced(catalog, index: 2, by: modified(third))

        // Document (decodeCatalog): D1, D2, D3, P6, D4.
        let half: Data = stored.prefix(stored.count / 2)
        result.append(Tamper(label: "file cut in half", check: "D1", expected: .resource, tampered: half,
                             sibling: stored, index: nil, field: nil, recomputed: false))
        try #require(text.contains("\"schema\":1"))
        let schemaTwo: Data = try redigested(Data(text.replacingOccurrences(of: "\"schema\":1",
                                                                            with: "\"schema\":2").utf8))
        result.append(Tamper(label: "schema 2", check: "D2", expected: .schema(2), tampered: schemaTwo,
                             sibling: stored, index: nil, field: "schema", recomputed: true))
        result.append(Tamper(label: "tl-001 moveCount as a string", check: "D3", expected: .resource,
                             tampered: try textTampered(catalog, index: 0, from: "\"moveCount\":2,",
                                                        to: "\"moveCount\":\"2\","),
                             sibling: stored, index: 0, field: "moveCount", recomputed: true))
        let contrastText: String = "\"contrast\":{\"move\":" + Self.rowText(first.contrast.move) + ",\"reason\":\""
            + first.contrast.reason.canonicalText + "\"},"
        result.append(Tamper(label: "tl-001 without contrast", check: "P6", expected: .resource,
                             tampered: try textTampered(catalog, index: 0, from: contrastText, to: ""),
                             sibling: stored, index: 0, field: "contrast", recomputed: true))
        let seed: String = "\"0000ab1b4f9f3fee\""
        try #require(text.contains(seed))
        let upperSeed: Data = try redigested(Data(text.replacingOccurrences(of: seed,
                                                                            with: "\"0000AB1B4F9F3FEE\"").utf8))
        result.append(Tamper(label: "seed in upper case", check: "D4", expected: .resource, tampered: upperSeed,
                             sibling: stored, index: nil, field: "seed", recomputed: true))

        // D5: columns 13 and an extra key (text edits of the level object), level id tl-002.
        try #require(first.level.columns == 4)
        result.append(Tamper(label: "tl-001 columns 13", check: "D5", expected: .resource,
                             tampered: try textTampered(catalog, index: 0, from: "\"columns\":4,",
                                                        to: "\"columns\":13,"),
                             sibling: stored, index: 0, field: "level", recomputed: true))
        result.append(Tamper(label: "tl-001 level extra key", check: "D5", expected: .resource,
                             tampered: try textTampered(catalog, index: 0, from: "\"level\":{",
                                                        to: "\"level\":{\"extra\":0,"),
                             sibling: stored, index: 0, field: "level", recomputed: true))
        let wrongID: Entry = modified(first, level: try relevelled(first.level, id: Self.levelID(1)))
        let rightID: Entry = modified(first, level: try relevelled(first.level, id: Self.levelID(0)))
        result.append(Tamper(label: "tl-001 level id tl-002", check: "D5", expected: .resource,
                             tampered: replaced(catalog, index: 0, by: wrongID),
                             sibling: replaced(catalog, index: 0, by: rightID), index: 0, field: "level",
                             recomputed: true))
        // D6: an unknown idea.
        try #require(first.idea == .wait)
        result.append(Tamper(label: "tl-001 idea swing", check: "D6", expected: .resource,
                             tampered: try textTampered(catalog, index: 0, from: "\"idea\":\"wait\"",
                                                        to: "\"idea\":\"swing\""),
                             sibling: stored, index: 0, field: "idea", recomputed: true))
        // D7: a row naming no gate (g1), a slot outside the loop (g0 s3); P1 a row of a locked gate.
        let movesText: String = "\"moves\":" + Self.rowsText(first.moves)
        let noGate: [LabyrinthToggle] = [LabyrinthToggle(gate: 1, slot: 0), first.moves[1]]
        result.append(Tamper(label: "tl-001 row g1", check: "D7", expected: .resource,
                             tampered: try textTampered(catalog, index: 0, from: movesText,
                                                        to: "\"moves\":" + Self.rowsText(noGate)),
                             sibling: stored, index: 0, field: "moves", recomputed: true))
        let slotThree: [LabyrinthToggle] = [first.moves[0], LabyrinthToggle(gate: 0, slot: 3)]
        result.append(Tamper(label: "tl-001 row g0 slot 3", check: "D7", expected: .resource,
                             tampered: try textTampered(catalog, index: 0, from: movesText,
                                                        to: "\"moves\":" + Self.rowsText(slotThree)),
                             sibling: stored, index: 0, field: "moves", recomputed: true))
        var lockedIndex: Int = -1
        for entry in catalog.entries where lockedIndex < 0 && !entry.level.locked.isEmpty && !entry.moves.isEmpty {
            lockedIndex = entry.index
        }
        let lockedEntry: Entry = try #require(lockedIndex >= 0 ? catalog.entries[lockedIndex] : nil)
        let lockedGate: Int = lockedEntry.level.locked[0]
        var lockedRows: [LabyrinthToggle] = lockedEntry.moves
        lockedRows[0] = LabyrinthToggle(gate: lockedGate, slot: lockedRows[0].slot)
        // MODEL: tl-021 (authored 3, g1 locked).
        print("PROBE curriculum-p1-entry \(lockedEntry.level.id) locked g\(lockedGate) model tl-021")
        result.append(Tamper(label: "P1 row of a locked gate", check: "P1", expected: .resource,
                             tampered: try textTampered(catalog, index: lockedIndex,
                                                        from: "\"moves\":" + Self.rowsText(lockedEntry.moves),
                                                        to: "\"moves\":" + Self.rowsText(lockedRows)),
                             sibling: stored, index: lockedIndex, field: "moves", recomputed: true))
        // D8: a move count other than the rows', a target of four slots; P2 a target that does not escape.
        result.append(Tamper(label: "tl-001 moveCount 3", check: "D8", expected: .resource,
                             tampered: replaced(catalog, index: 0, by: modified(first, moveCount: 3)),
                             sibling: firstSibling, index: 0, field: "moveCount", recomputed: true))
        let fourSlots: LabyrinthPatterns = LabyrinthPatterns(gates: [[0, 1, 0, 0]])
        result.append(Tamper(label: "tl-001 target of four slots", check: "D8", expected: .resource,
                             tampered: replaced(catalog, index: 0, by: modified(first, target: fourSlots)),
                             sibling: firstSibling, index: 0, field: "target", recomputed: true))
        let startTarget: LabyrinthPatterns = first.level.startPatterns
        try #require(Run.physicalJudge(first.level, startTarget).canonicalText == "caught:4:0", "tl-001's start")
        result.append(Tamper(label: "tl-001 target 111", check: "P2", expected: .resource,
                             tampered: replaced(catalog, index: 0, by: modified(first, target: startTarget)),
                             sibling: firstSibling, index: 0, field: "target", recomputed: true))
        // D9, P3: the two rows swapped.
        let swappedRows: [LabyrinthToggle] = Array(first.moves.reversed())
        result.append(Tamper(label: "tl-001 rows swapped", check: "P3", expected: .resource,
                             tampered: replaced(catalog, index: 0, by: modified(first, moves: swappedRows)),
                             sibling: firstSibling, index: 0, field: "moves", recomputed: true))
        // D10: another reason; P4 a contrast that is not the first listed toggle (g0 s1 with its true reason).
        let falseReason: LabyrinthContrast = LabyrinthContrast(move: first.contrast.move, reason: .escaped(tick: 5))
        result.append(Tamper(label: "tl-001 contrast reason escaped:5", check: "D10", expected: .resource,
                             tampered: replaced(catalog, index: 0, by: modified(first, contrast: falseReason)),
                             sibling: firstSibling, index: 0, field: "contrast", recomputed: true))
        let second: LabyrinthToggle = LabyrinthToggle(gate: 0, slot: 1)
        try #require(second != first.contrast.move)
        let secondState: LabyrinthPatterns = try #require(Run.applied(first.level, first.target, second))
        let secondContrast: LabyrinthContrast = LabyrinthContrast(
            move: second, reason: Run.physicalJudge(first.level, secondState))
        try #require(secondContrast.reason == .stranded, "g0 s1 from 010 reads \(secondContrast.reason)")
        result.append(Tamper(label: "tl-001 contrast g0 s1", check: "P4", expected: .resource,
                             tampered: replaced(catalog, index: 0, by: modified(first, contrast: secondContrast)),
                             sibling: firstSibling, index: 0, field: "contrast", recomputed: true))
        // D11: slot 20; P5 repairs 9 (the compiler's maxRepairs + 1); a solution count of 2.
        var counts: [(String, String, String, Entry)] = []
        counts.append(("tl-001 slot 20", "D11", "slot", modified(first, slot: Manifest.perBand)))
        counts.append(("tl-001 repairs 9", "P5", "repairs", modified(first, repairs: Compiler.maxRepairs + 1)))
        counts.append(("tl-001 solutionCount 2", "D11", "solutionCount", modified(first, solutionCount: 2)))
        for (label, check, field, entry) in counts {
            result.append(Tamper(label: label, check: check, expected: .resource,
                                 tampered: replaced(catalog, index: 0, by: entry),
                                 sibling: firstSibling, index: 0, field: field, recomputed: true))
        }
        // D12: budget 1 (the sibling is the same entry rebuilt with its own budget) and the flag.
        let tight: Level = try relevelled(first.level, budget: 1)
        let own: Level = try relevelled(first.level, budget: first.level.budget)
        result.append(Tamper(label: "tl-001 budget 1", check: "D12", expected: .resource,
                             tampered: replaced(catalog, index: 0, by: modified(first, level: tight)),
                             sibling: replaced(catalog, index: 0, by: modified(first, level: own)), index: 0,
                             field: "level", recomputed: true))
        let flagged: Level = try relevelled(first.level, flagged: true)
        let unflagged: Level = try relevelled(first.level, flagged: false)
        result.append(Tamper(label: "tl-001 flagged", check: "D12", expected: .resource,
                             tampered: replaced(catalog, index: 0, by: modified(first, level: flagged)),
                             sibling: replaced(catalog, index: 0, by: modified(first, level: unflagged)), index: 0,
                             field: "level", recomputed: true))
        // D13: world 2.
        result.append(Tamper(label: "tl-001 world 2", check: "D13", expected: .resource,
                             tampered: replaced(catalog, index: 0, by: modified(first, world: 2)),
                             sibling: firstSibling, index: 0, field: "world", recomputed: true))
        // D14: tl-100 removed (an internally consistent document with its own digest).
        let short: Curriculum = Curriculum(id: catalog.id, seed: catalog.seed,
                                           entries: Array(catalog.entries.dropLast()), rejections: catalog.rejections)
        result.append(Tamper(label: "tl-100 removed", check: "D14", expected: .resource, tampered: short.encoded(),
                             sibling: stored, index: 99, field: nil, recomputed: true))
        // D15: tl-001 and tl-002 exchanged (each keeps its own index), tl-001's band 1.
        var exchanged: [Entry] = catalog.entries
        exchanged.swapAt(0, 1)
        let outOfPlace: Curriculum = Curriculum(id: catalog.id, seed: catalog.seed, entries: exchanged,
                                                rejections: catalog.rejections)
        result.append(Tamper(label: "tl-001 and tl-002 exchanged", check: "D15", expected: .resource,
                             tampered: outOfPlace.encoded(), sibling: stored, index: nil, field: nil,
                             recomputed: true))
        result.append(Tamper(label: "tl-001 band 1", check: "D15", expected: .resource,
                             tampered: replaced(catalog, index: 0, by: modified(first, band: 1)),
                             sibling: firstSibling, index: 0, field: "band", recomputed: true))
        // D16: tl-003 marked authored, tl-001 without its note.
        result.append(Tamper(label: "tl-003 marked authored", check: "D16", expected: .resource,
                             tampered: replaced(catalog, index: 2, by: modified(third, authored: true)),
                             sibling: thirdSibling, index: 2, field: "authored", recomputed: true))
        let missingNote: String? = nil
        result.append(Tamper(label: "tl-001 without its note", check: "D16", expected: .resource,
                             tampered: replaced(catalog, index: 0, by: modified(first, note: .some(missingNote))),
                             sibling: firstSibling, index: 0, field: "note", recomputed: true))
        // D17: one hex digit of the stored digest changed, nothing recomputed.
        let digest: String = catalog.digest
        let flipped: String = (digest.first == "0" ? "1" : "0") + String(digest.dropFirst())
        let wrongDigest: Data = Data(text.replacingOccurrences(of: digest, with: flipped).utf8)
        result.append(Tamper(label: "digest digit changed", check: "D17", expected: .digest, tampered: wrongDigest,
                             sibling: stored, index: nil, field: "digest", recomputed: false))
        return result
    }

    /// The text digest equals the Swift digest on the stored catalog (so a recomputed copy's digest is the one the
    /// decoder would compute), and the bootstrap `{}` and empty bytes are refused `resource`.
    @Test func textDigestMatchesTheCatalog() throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(try Self.textDigest(catalog.encoded()) == catalog.digest)
        #expect(Self.decodeRefusal(Data("{}\n".utf8)) == .resource)
        #expect(Self.decodeRefusal(Data()) == .resource)
    }

    /// SC-R03G2003-007: every refusal D1 … D17 (P1 … P6 among them) refuses its tampered copy with the stated case;
    /// each per-entry copy differs from its untampered sibling, rebuilt by the same path without the edit, only in the
    /// intended field of the intended entry and in the recomputed digest; each document copy only in the intended key
    /// (and the digest); every sibling decodes; every copy but D1's cut file and D17 carries its recomputed digest.
    @Test func tamperedCopiesAreRefused() throws {
        let catalog: Curriculum = try Self.catalog()
        let stored: Data = catalog.encoded()
        let tampers: [Tamper] = try Self.tampers(catalog)
        #expect(tampers.count == Self.tamperCount)
        var labels: Set<String> = []
        var checks: Set<String> = []
        for tamper in tampers {
            #expect(labels.insert(tamper.label).inserted, "\(tamper.label) twice")
            checks.insert(tamper.check)
        }
        var expectedChecks: Set<String> = []
        for number in 1...17 { expectedChecks.insert("D\(number)") }
        for number in 1...6 { expectedChecks.insert("P\(number)") }
        // D9 is P3 (its only sub-check).
        expectedChecks.remove("D9")
        #expect(checks == expectedChecks, "checks \(checks.sorted())")
        for tamper in tampers {
            let label: String = "\(tamper.check) \(tamper.label)"
            #expect(tamper.tampered != stored, "\(label): no change")
            #expect(tamper.tampered != tamper.sibling, "\(label): the sibling is the copy")
            let found: Failure? = Self.decodeRefusal(tamper.tampered)
            #expect(found == tamper.expected, "\(label): \(String(describing: found))")
            #expect(found?.reasonCode == Self.reasonCode, "\(label)")
            let sibling: Failure? = Self.decodeRefusal(tamper.sibling)
            #expect(sibling == nil, "\(label): the untampered sibling is refused \(String(describing: sibling))")
            guard tamper.label != "file cut in half" else { continue }
            let copied: [String: Any] = try Self.object(tamper.tampered)
            let copiedDigest: String = try #require(copied["digest"] as? String, "\(label)")
            if tamper.recomputed {
                #expect(copiedDigest == (try Self.textDigest(tamper.tampered)), "\(label): digest not recomputed")
            } else {
                #expect(copiedDigest != (try Self.textDigest(tamper.tampered)), "\(label): digest recomputed")
            }
            let diff: (document: [String], entries: [Int], fields: [String]) = try Self.differingKeys(
                tamper.sibling, tamper.tampered, index: tamper.index ?? 0)
            var documentKeys: [String] = []
            for key in diff.document where key != "digest" { documentKeys.append(key) }
            if let index = tamper.index, let field = tamper.field {
                #expect(diff.entries == [index], "\(label): entries \(diff.entries) differ")
                #expect(diff.fields == [field], "\(label): fields \(diff.fields) differ")
                #expect(documentKeys.isEmpty, "\(label): document keys \(documentKeys) differ")
            } else if let field = tamper.field {
                #expect(diff.entries.isEmpty, "\(label): entries \(diff.entries) differ")
                if field == "digest" {
                    #expect(diff.document == ["digest"], "\(label): document keys \(diff.document)")
                } else {
                    #expect(documentKeys == [field], "\(label): document keys \(documentKeys) differ")
                }
            } else if let index = tamper.index {
                #expect(diff.entries == [index], "\(label): entries \(diff.entries) differ")
                #expect(documentKeys.isEmpty, "\(label): document keys \(documentKeys) differ")
            } else {
                #expect(diff.entries == [0, 1], "\(label): entries \(diff.entries) differ")
                #expect(documentKeys.isEmpty, "\(label): document keys \(documentKeys) differ")
            }
        }
    }
}
