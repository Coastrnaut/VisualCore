// PhaseGardenCurriculumTests — feature R03-G21-03 T-R03G2103-014, 017, 023, 025, 029 (agent F) (FR-R03G2103-001,
// 002, 003, 005, 006, 007, 008, 009, 010, 011, 012; SC-R03G2103-001 … 007; spec §Band shapes, §Ideas, §Authored
// levels, §Input schema, §Stored catalog refusals, §Model predictions; research D4, D5, D6, D9; data-model.md;
// contracts/curriculum.md; analyze A1, A2, A7, A10, A12, A17).
// The catalog under test is the bundled resource (`PhaseGardenCurriculum.load()`, decoded once per process in
// ``PhaseGardenCurriculumTests/stored``): 100 entries, 20 per band in band order, ids pg-001 … pg-100, band index / 20,
// world index / 10 + 1 and tier = world, authored exactly at positions 0 and 1 of each band (slot 0 and 1, attempt the
// recipe's search index), the 18 generated entries of a band carrying the generation slots 2 … 19 once each (analyze
// A1); n ≤ 3 everywhere and n = 3 in band indices 1 … 4; every level decodes from its canonical bytes and is not
// flagged; every witness verifies with moves = the Hamming distance from start to target ≤ budget = moves + slack;
// the palette and variety equal the planner's (scope "r03-g21"); generated moves never fall within a band and the
// medians rise strictly.
//
// Digest and resource (T-017): the digest follows the RECORD rule (research D9) through
// ``checkDigestPin(_:pinned:model:)``, which prints `PROBE curriculum-digest <value>` and `PROBE
// curriculum-model-digest equal|differ` and never records an Issue while the pin reads "RECORD"
// (`PhaseGardenCurriculumPinSetTests` fails then); the resource is the canonical encoding of what it decodes to;
// band 0 compiles twice to equal bytes; with the seed + 1 band 0's first authored recipe is refused "blocked" and its
// generation slot 2 accepts another level (analyze A2); the variety is outside the digest.
//
// Proofs (T-023): one case per ``ProofRange`` (bands 0 … 3 whole, band 4 in four ranges of 5; a slot is a band-order
// position, index mod 20): the R03-G21-02 solver gives `solved` with one solution within the work budget, the stored
// target, moves, work and contrast, a certificate re-checked to 1, `verify` true, and the compiler's counter finds one
// syncing loop at the level's horizon; each case prints `PROBE oracle-seconds band <b> slots <x>…<y> proof <t> oracle
// -` (analyze A10). Keys, "pg-key" fingerprints and stored fingerprints are distinct over the 100.
//
// Teaching (T-025): the authored entries carry the spec's tags and notes, position 0 lacks its band's second idea and
// position 1 uses it, and the model's authored values (out.txt §authored: moves, budgets, starts, targets, witnesses,
// contrasts, work and certificate sizes) are pinned through `checkPin`; the level texts and digest lines are printed
// beside the model's. Every entry's ideas are taught at or before its band; the idea use is printed beside the
// model's counts.
//
// Refusals (T-029, analyze A7, A12): manifest, shape and recipe refusals naming the first bad value with reason code
// "r3-g21.curriculum"; 30 tampered copies of the stored catalog, each built on a copy of its JSON tree
// (`StoredJSONValue`; the variety values, the one non-integer field, kept as numbers), re-encoded canonically with the
// digest recomputed from the tree (except the S13 tampers), each refused with its stated case in S-order.
//
// Generated expectations are read from the stored resource, never re-derived from the model; model generated values
// (digest, medians, idea use, digest lines) are printed, never asserted. Explicit types, plain loops (no nested
// literals), typed throws through `Result`; no wall-clock assertion (seconds are printed only).
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhaseGardenCore

/// A band and a range of its band-order positions 0 … 19 (index mod 20) that one proof or oracle case checks;
/// `testDescription` "band b slots x…y". Shared with `PhaseGardenOracleTests` (agent G).
struct ProofRange: Sendable, CustomTestStringConvertible {
    /// The band index 0 … 4.
    let band: Int
    /// The band-order positions within the band, inside 0 … 19.
    let slots: ClosedRange<Int>

    var testDescription: String { "band \(band) slots \(slots.lowerBound)…\(slots.upperBound)" }
}

@Suite struct PhaseGardenCurriculumTests {
    typealias Curriculum = PhaseGardenCurriculum
    typealias Manifest = PhaseGardenCurriculumManifest
    typealias Compiler = PhaseGardenCompiler
    typealias Level = PhaseGardenLevel
    typealias Entry = PhaseGardenCurriculumEntry
    typealias Recipe = PhaseGardenRecipe
    typealias Shape = PhaseGardenBandShape
    typealias Idea = PhaseGardenIdea
    typealias Replay = PhaseGardenReplay
    typealias Run = PhaseGardenRun
    typealias Failure = PhaseGardenCurriculumError

    // MARK: Pins and constants

    /// The catalog digest pin (research D9): "RECORD" until `resource-write` and two agreeing exit-0 host runs; the
    /// lead replaces this one line (T-R03G2103-040).
    static let pinnedDigest: String = "4bc248922103c802465cf96b2d4f0096fdbbe570bed1589a09e9cfbb78033bf9"
    /// The model's catalog digest: a labelled comparison constant, never the pin. // MODEL: out.txt "catalog digest".
    static let modelDigest: String = "4bc248922103c802465cf96b2d4f0096fdbbe570bed1589a09e9cfbb78033bf9"
    /// The reason code of every curriculum refusal.
    static let reasonCode: String = "r3-g21.curriculum"
    /// The standard seed: the archive's first manifest row seed d30d11b5683c.
    static let standardSeed: UInt64 = 0x0000_d30d_11b5_683c
    /// The catalog id.
    static let catalogID: String = "phase-garden"

    /// The proof ranges: bands 0 … 3 whole, band 4 in four ranges of 5 positions (research D6).
    static let proofRanges: [ProofRange] = {
        var ranges: [ProofRange] = []
        for band in 0..<4 { ranges.append(ProofRange(band: band, slots: 0...19)) }
        for start in stride(from: 0, to: 20, by: 5) { ranges.append(ProofRange(band: 4, slots: start...(start + 4))) }
        return ranges
    }()

    /// The authored ideas in recipe order (spec §Authored levels).
    static let authoredIdeas: [Idea] = [
        .gust, .lock, .trio, .stamina, .pollen, .cascade, .hold, .endurance, .octave, .swarm,
    ]
    /// The authored search indices k in recipe order (spec §Authored levels).
    static let authoredSearch: [Int] = [34, 4, 26, 0, 11, 41, 72, 634, 166, 921]
    /// The authored move counts (out.txt :139-148).
    static let authoredMoves: [Int] = [1, 1, 2, 2, 3, 3, 4, 4, 5, 5]
    /// The authored budgets (out.txt :139-148).
    static let authoredBudgets: [Int] = [5, 5, 6, 6, 6, 6, 7, 7, 7, 7]
    /// The authored solver work (out.txt :139-148).
    static let authoredWork: [Int] = [25, 10, 21, 85, 81, 337, 1_189, 341, 973, 1_361]
    /// The authored certificate sizes (out.txt :139-148).
    static let authoredCertificates: [Int] = [17, 7, 16, 64, 61, 253, 892, 256, 730, 1_021]
    /// The band index in which each idea is introduced (spec §Ideas).
    static let introductionBand: [Idea: Int] = [
        .gust: 0, .lock: 0, .trio: 1, .stamina: 1, .pollen: 2, .cascade: 2, .hold: 3, .endurance: 3, .octave: 4,
        .swarm: 4,
    ]

    /// The 10 teaching notes verbatim (spec §Authored levels).
    static func authoredNotes() -> [String] {
        var notes: [String] = []
        notes.append("Change one gust so both flowers bloom on the same tick.")
        notes.append("A locked slot cannot change: edit a free slot instead.")
        notes.append("Three flowers now: bring all three into bloom on one tick.")
        notes.append("A flower may bloom alone only as often as its stamina allows.")
        notes.append("Pollen: a blooming flower nudges its linked flower ahead.")
        notes.append("A nudge can tip a flower into bloom in the same tick.")
        notes.append("After the shared bloom, the garden must hold for 3 more ticks.")
        notes.append("One flower has stamina 2: it may bloom alone twice.")
        notes.append("The loop now has eight gust slots.")
        notes.append("Three pollen links: one bloom can nudge two flowers.")
        return notes
    }

    /// The authored start loops (out.txt :139-148).
    static func authoredStarts() -> [String] {
        var result: [String] = []
        result.append("022")
        result.append("121")
        result.append("0313")
        result.append("2032")
        result.append("10332")
        result.append("12313")
        result.append("2333021")
        result.append("1030203")
        result.append("12123321")
        result.append("12010112")
        return result
    }

    /// The authored target loops (out.txt :139-148).
    static func authoredTargets() -> [String] {
        var result: [String] = []
        result.append("222")
        result.append("122")
        result.append("0223")
        result.append("2312")
        result.append("30311")
        result.append("22212")
        result.append("2113111")
        result.append("1022231")
        result.append("32333333")
        result.append("33030313")
        return result
    }

    /// The authored witnesses as "s<slot>=<value>" edits (out.txt :139-148).
    static func authoredWitnesses() -> [String] {
        var result: [String] = []
        result.append("s0=2")
        result.append("s2=2")
        result.append("s1=2 s2=2")
        result.append("s1=3 s2=1")
        result.append("s0=3 s3=1 s4=1")
        result.append("s0=2 s2=2 s4=2")
        result.append("s1=1 s2=1 s4=1 s5=1")
        result.append("s2=2 s3=2 s5=3 s6=1")
        result.append("s0=3 s2=3 s3=3 s6=3 s7=3")
        result.append("s0=3 s1=3 s3=3 s5=3 s7=3")
        return result
    }

    /// The authored contrasts as "s<slot>=<value> <judgement>" (out.txt :139-148).
    static func authoredContrasts() -> [String] {
        var result: [String] = []
        result.append("s0=0 wilted:3:0")
        result.append("s1=0 wilted:3:0")
        result.append("s1=0 wilted:4:0")
        result.append("s0=0 wilted:5:0")
        result.append("s0=0 wilted:6:0")
        result.append("s0=0 wilted:7:0")
        result.append("s1=0 wilted:10:1")
        result.append("s2=0 wilted:12:0")
        result.append("s0=0 wilted:8:0")
        result.append("s0=0 wilted:11:0")
        return result
    }

    /// The model's level text of each authored level with its target judgement (out.txt :139-148); printed beside the
    /// Swift text, never asserted. // MODEL.
    static func authoredModelTexts() -> [String] {
        var result: [String] = []
        result.append("P 7,6 ph 4,0 st 0,0 links - L3 locked - hold 1 H4 synced:3")
        result.append("P 4,6 ph 0,1 st 0,0 links - L3 locked 0 hold 1 H4 synced:3")
        result.append("P 5,6,7 ph 1,0,2 st 0,0,0 links - L4 locked 0,3 hold 1 H5 synced:4")
        result.append("P 4,6,5 ph 2,4,4 st 1,1,1 links - L4 locked 3 hold 0 H5 synced:5")
        result.append("P 8,7,6 ph 0,1,3 st 0,0,1 links 0>1+2 L5 locked 1,2 hold 1 H7 synced:6")
        result.append("P 9,9,9 ph 0,5,2 st 0,1,0 links 2>0+2 L5 locked 3 hold 1 H8 synced:7")
        result.append("P 12,12,8 ph 8,0,5 st 1,0,1 links 0>2+2 L7 locked 0,3 hold 3 H13 synced:10")
        result.append("P 8,9,8 ph 1,7,3 st 1,2,1 links 2>1+1 L7 locked 0,1,4 hold 2 H14 synced:12")
        result.append("P 8,10,12 ph 0,1,9 st 0,0,1 links 0>1+2 1>0+2 L8 locked 1,4 hold 3 H11 synced:8")
        result.append("P 8,9,12 ph 1,5,4 st 1,1,1 links 0>1+2 1>0+2 1>2+1 L8 locked 2,4,6 hold 2 H13 synced:11")
        return result
    }

    /// The model's digest lines (catalog index, line) of the authored entries and of pg-003 and pg-100; printed beside
    /// the Swift lines, never asserted. // MODEL: out.txt §entries.
    static func modelLines() -> [(Int, String)] {
        var lines: [(Int, String)] = []
        lines.append((0, "ce378829414245652a33177e8071b4ff2c214befebaf5cb8dee3eadfb73ba082 1 222"))
        lines.append((1, "68aba07679fd3fd561e8a0cc2327d5ec2ba12e473f2bce2e09f175dadbf43e4d 1 122"))
        lines.append((2, "93a5c75caf5e417a0b4a2d4a5feecd50bfb6480387420a08119afec3adde3410 1 202"))
        lines.append((20, "2c6962b773c8b76abe395a267210716a6cf2ebdf7c0fd575c2cb6e905e2525eb 2 0223"))
        lines.append((21, "28812bd046ebad5f0568c3f43350340b33c9e13d8e189f3b595a7c885f0e3a5f 2 2312"))
        lines.append((40, "b8b0377185ff005f3b51662871426ba8d07056e9b627c2a3430243cd61d719bb 3 30311"))
        lines.append((41, "98d8b0777590c7f022464c16e53159e71e8d32ffad575ab15b9bba4c27f0bd40 3 22212"))
        lines.append((60, "b8e611e5ac97d05461c81aa87932a84c40618b0ad2b0eb1c240e458ff615fa4d 4 2113111"))
        lines.append((61, "8502dcac61d9714637a17f377da5db488bfd1587e21699f6e2c247325b3e864e 4 1022231"))
        lines.append((80, "09b1c0f2fd332ef958b12ea23d3525bf636a9be4bbf6f0e462c161ed81b9ffcd 5 32333333"))
        lines.append((81, "8426dcc39ee10bc56e011e0cfb98f1b5e3facb6da721bb868ed65b969a8341a2 5 33030313"))
        lines.append((99, "bb497946cb15acab5df6f6cd4bf9333604e2ed1aad634768e4f94484be447919 6 11111121"))
        return lines
    }

    // MARK: The stored catalog

    /// The stored catalog, decoded once per process (shared with `PhaseGardenOracleTests` and the recompile suite).
    static let stored: Result<PhaseGardenCurriculum, PhaseGardenCurriculumError> = Result {
        () throws(PhaseGardenCurriculumError) in
        try PhaseGardenCurriculum.load()
    }

    /// The stored catalog, or its load error.
    static func catalog() throws -> Curriculum {
        try stored.get()
    }

    /// The stored entries of `band` in catalog (band) order.
    static func storedBand(_ band: Int) throws -> [Entry] {
        let entries: [Entry] = try catalog().entries
        let lower: Int = bandStart(band)
        try #require(entries.count >= lower + Manifest.perBand, "the catalog has \(entries.count) entries")
        var result: [Entry] = []
        for index in lower..<(lower + Manifest.perBand) { result.append(entries[index]) }
        return result
    }

    /// The stored generated entry of `band` (its entries) whose generation slot is `slot`, or nil.
    static func generated(_ band: [Entry], slot: Int) -> Entry? {
        for entry in band where !entry.authored && entry.slot == slot { return entry }
        return nil
    }

    // MARK: The RECORD helper (research D9)

    /// Prints `PROBE curriculum-digest <actual>` and `PROBE curriculum-model-digest equal|differ` (against `model`, a
    /// labelled constant, never a pin); compares `actual` with `pinned` only when `pinned` is not "RECORD" and never
    /// records an Issue on "RECORD" (unlike `checkPin`). Returns whether it compared.
    @discardableResult
    static func checkDigestPin(_ actual: String, pinned: String, model: String) -> Bool {
        print("PROBE curriculum-digest \(actual)")
        print("PROBE curriculum-model-digest \(actual == model ? "equal" : "differ")")
        guard pinned != "RECORD" else { return false }
        #expect(actual == pinned, "curriculum digest \(actual) differs from the pin \(pinned)")
        return true
    }

    // MARK: Helpers

    /// The id of catalog index `index`: "pg-" and index + 1 in three digits.
    static func levelID(_ index: Int) -> String {
        CurriculumText.levelID(prefix: "pg", index: index)
    }

    /// The first catalog index of `band`.
    static func bandStart(_ band: Int) -> Int {
        band * Manifest.perBand
    }

    /// The number of slots in which `left` and `right` differ (plus the length difference).
    static func hamming(_ left: [Int], _ right: [Int]) -> Int {
        var count: Int = 0
        for index in 0..<min(left.count, right.count) where left[index] != right[index] { count += 1 }
        return count + abs(left.count - right.count)
    }

    /// Edits as the model writes them: "s<slot>=<value>" joined by spaces.
    static func editsText(_ edits: [GustEdit]) -> String {
        var parts: [String] = []
        for edit in edits { parts.append("s\(edit.slot)=\(edit.value)") }
        return parts.joined(separator: " ")
    }

    /// A contrast as the model writes it: "s<slot>=<value> <judgement>".
    static func contrastText(_ contrast: BloomContrast) -> String {
        "s\(contrast.move.slot)=\(contrast.move.value) \(contrast.reason.canonicalText)"
    }

    /// Integers joined by ",", or "-" when empty.
    static func listText(_ values: [Int]) -> String {
        if values.isEmpty { return "-" }
        var parts: [String] = []
        for value in values { parts.append(String(value)) }
        return parts.joined(separator: ",")
    }

    /// The model's level text: "P <periods> ph <phases> st <stamina> links <from>><to>+<nudge>… L<loop> locked
    /// <slots> hold <h> H<horizon>".
    static func levelText(_ level: Level) -> String {
        var links: [String] = []
        for link in 0..<level.linkCount {
            links.append("\(level.linkFrom[link])>\(level.linkTo[link])+\(level.linkNudge[link])")
        }
        var text: String = "P " + listText(level.periods) + " ph " + listText(level.phases)
        text += " st " + listText(level.stamina)
        text += " links " + (links.isEmpty ? "-" : links.joined(separator: " "))
        text += " L\(level.loop) locked " + listText(level.locked) + " hold \(level.hold) H\(level.horizon)"
        return text
    }

    /// The ideas introduced at or before `band`.
    static func taught(through band: Int) -> Set<Idea> {
        var ideas: Set<Idea> = []
        for (idea, introduced) in introductionBand where introduced <= band { ideas.insert(idea) }
        return ideas
    }

    /// The ideas of `set` sorted by raw value, as text.
    static func sortedText(_ set: Set<Idea>) -> String {
        var names: [String] = []
        for idea in set { names.append(idea.rawValue) }
        return names.sorted().joined(separator: ",")
    }

    /// The median of `values` (non-empty).
    static func median(_ values: [Int]) -> Double {
        let sorted: [Int] = values.sorted()
        let middle: Int = sorted.count / 2
        if sorted.count % 2 == 1 { return Double(sorted[middle]) }
        return Double(sorted[middle - 1] + sorted[middle]) / 2
    }

    /// A duration in seconds with three decimals.
    static func seconds(_ duration: Duration) -> String {
        let value: Double = Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
        return String(format: "%.3f", value)
    }

    /// The fingerprint of `level` rebuilt with id "pg-key" and budget 40 (the duplicate fingerprint), or nil.
    static func keyFingerprint(_ level: Level) -> String? {
        Compiler.rebuilt(level, id: Manifest.keyID, budget: Manifest.keyBudget)?.fingerprint
    }

    /// The seen-set members of `entries`: each one's `Compiler.seenKeys(of:)`.
    static func seenKeys(_ entries: [Entry]) -> Set<String> {
        var seen: Set<String> = []
        for entry in entries {
            for key in Compiler.seenKeys(of: entry) { seen.insert(key) }
        }
        return seen
    }

    /// The level-free rules of `level` for the compiler's counter.
    static func sketch(_ level: Level) -> Compiler.GardenSketch {
        Compiler.GardenSketch(periods: level.periods, phases: level.phases, stamina: level.stamina,
                              linkFrom: level.linkFrom, linkTo: level.linkTo, linkNudge: level.linkNudge,
                              loop: level.loop, hold: level.hold)
    }

    /// The compiler counter's tie count at the level's horizon: the loops of the free slots (locked slots as stored)
    /// that the fast judge calls synced.
    static func counterTies(_ level: Level) -> Int {
        let rules: Compiler.GardenSketch = sketch(level)
        var count: Int = 0
        for values in IndependentGarden.allLoops(level) {
            if case .synced = Compiler.judge(rules, values: values, horizon: level.horizon) { count += 1 }
        }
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

    // MARK: Standard manifest (T-R03G2103-014; spec §Band shapes, §Authored levels)

    @Test func standardManifestMatchesTheSpec() {
        let standard: Manifest = Manifest.standard
        #expect(standard.id == Self.catalogID)
        #expect(standard.seed == Self.standardSeed)
        #expect(Manifest.standardSeed == Self.standardSeed)
        #expect(CurriculumText.seedHex(standard.seed) == "0000d30d11b5683c")
        #expect(Curriculum.schema == 1)
        #expect(Curriculum.resourceName == "PhaseGardenCurriculum")
        #expect(Curriculum.idPrefix == "pg")
        #expect(Manifest.perBand == 20)
        #expect(Manifest.authoredPerBand == 2)
        #expect(Manifest.bandCount == 5)
        #expect(Manifest.maxNoteLength == 80)
        #expect(Manifest.maxIDLength == 64)
        #expect(Manifest.maxNameLength == 32)
        #expect(Manifest.attemptBounds == 1...10_000)
        #expect(Manifest.keyID == "pg-key")
        #expect(Manifest.keyBudget == 40 && Manifest.keyBudget == Level.maxBudget)
        #expect(Compiler.maxRepairs == 8)
        #expect(Compiler.workBudget == PhaseGardenSolver.defaultBudget)
        #expect(Failure.resource.reasonCode == Self.reasonCode)
        #expect(standard.shapes.count == 5)
        #expect(standard.authored.count == 10)
        #expect(standard.shapes == Manifest.standardShapes)
        #expect(standard.authored == Manifest.standardAuthored)
        var raw: [String] = []
        for idea in Idea.allCases { raw.append(idea.rawValue) }
        #expect(raw.joined(separator: ",") == "gust,lock,trio,stamina,pollen,cascade,hold,endurance,octave,swarm")
        // The spec's band table, field by field.
        let names: [String] = ["first-bloom", "three-flowers", "pollen-links", "long-hold", "full-loop"]
        let flowers: [Int] = [2, 3, 3, 3, 3]
        let loops: [Int] = [3, 4, 5, 7, 8]
        let periods: [ClosedRange<Int>] = [3...7, 4...7, 6...10, 8...12, 8...12]
        let stamina: [Int] = [0, 1, 1, 2, 2]
        let links: [ClosedRange<Int>] = [0...0, 0...0, 1...2, 1...2, 1...3]
        let hold: [ClosedRange<Int>] = [0...1, 0...1, 0...1, 0...3, 1...3]
        let sync: [ClosedRange<Int>] = [3...6, 4...9, 6...14, 8...20, 8...24]
        let cap: [Int] = [24, 30, 30, 36, 40]
        let prelocked: [ClosedRange<Int>] = [0...0, 0...0, 0...0, 1...1, 2...2]
        let mostLocked: [Int] = [1, 2, 2, 3, 3]
        let walk: [ClosedRange<Int>] = [1...2, 2...3, 3...4, 4...5, 5...6]
        let moves: [ClosedRange<Int>] = [1...2, 2...3, 3...4, 4...5, 5...6]
        let slack: [Int] = [4, 4, 3, 3, 2]
        let attempts: [Int] = [2_000, 2_000, 4_000, 6_000, 10_000]
        for band in 0..<min(standard.shapes.count, names.count) {
            let shape: Shape = standard.shapes[band]
            let label: String = "band \(band)"
            #expect(shape.name == names[band], "\(label)")
            #expect(shape.flowers == flowers[band], "\(label)")
            #expect(shape.loop == loops[band], "\(label)")
            #expect(shape.periods == periods[band], "\(label)")
            #expect(shape.mostStamina == stamina[band], "\(label)")
            #expect(shape.links == links[band], "\(label)")
            #expect(shape.hold == hold[band], "\(label)")
            #expect(shape.sync == sync[band], "\(label)")
            #expect(shape.cap == cap[band], "\(label)")
            #expect(shape.prelocked == prelocked[band], "\(label)")
            #expect(shape.mostLocked == mostLocked[band], "\(label)")
            #expect(shape.walk == walk[band], "\(label)")
            #expect(shape.moves == moves[band], "\(label)")
            #expect(shape.slack == slack[band], "\(label)")
            #expect(shape.attempts == attempts[band], "\(label)")
            #expect(Manifest.attemptBounds.contains(shape.attempts), "\(label)")
            #expect(shape.ideas == Self.taught(through: band), "\(label) ideas \(Self.sortedText(shape.ideas))")
            #expect(shape.moves.upperBound + shape.slack <= Manifest.keyBudget, "\(label)")
            #expect(Manifest.shapeProblem(shape) == nil, "\(label)")
        }
        for index in 0..<standard.authored.count {
            let recipe: Recipe = standard.authored[index]
            let label: String = "authored \(index)"
            #expect(recipe.band == index / Manifest.authoredPerBand, "\(label)")
            #expect(recipe.position == index % Manifest.authoredPerBand, "\(label)")
            #expect(recipe.idea == Self.authoredIdeas[index], "\(label)")
            #expect(recipe.search == Self.authoredSearch[index], "\(label)")
            #expect(Manifest.recipeProblem(recipe) == nil, "\(label)")
        }
    }

    // MARK: Catalog (SC-R03G2103-001; FR-R03G2103-001, 003, 011; T-R03G2103-014)

    @Test func catalogHoldsOneHundredGardensInBandOrder() throws {
        let catalog: Curriculum = try Self.catalog()
        let standard: Manifest = Manifest.standard
        #expect(catalog.id == Self.catalogID)
        #expect(catalog.seed == standard.seed)
        #expect(catalog.entries.count == Manifest.bandCount * Manifest.perBand)
        for i in 0..<catalog.entries.count {
            let entry: Entry = catalog.entries[i]
            let id: String = Self.levelID(i)
            let position: Int = i % Manifest.perBand
            #expect(entry.index == i, "\(id)")
            #expect(entry.level.id == id)
            #expect(entry.band == i / Manifest.perBand && entry.band == Curriculum.band(of: i), "\(id)")
            #expect(entry.world == i / 10 + 1 && entry.world == Curriculum.world(of: i), "\(id)")
            #expect(entry.tier == entry.world, "\(id)")
            #expect(entry.authored == (position < Manifest.authoredPerBand), "\(id)")
            #expect(entry.authored == Curriculum.isAuthored(i), "\(id)")
            #expect(entry.solutionCount == 1, "\(id)")
            #expect((0...Compiler.maxRepairs).contains(entry.repairs), "\(id) repairs \(entry.repairs)")
            if entry.authored {
                let recipe: Recipe = standard.authored[entry.band * Manifest.authoredPerBand + position]
                #expect(entry.slot == position, "\(id) slot \(entry.slot)")
                #expect(entry.attempt == recipe.search, "\(id) attempt \(entry.attempt)")
                #expect(entry.idea != nil && entry.note != nil, "\(id)")
            } else {
                let shape: Shape = standard.shapes[entry.band]
                #expect((0..<shape.attempts).contains(entry.attempt), "\(id) attempt \(entry.attempt)")
                #expect(entry.idea == nil && entry.note == nil, "\(id)")
            }
        }
        // The 18 generated entries of each band carry the generation slots 2 … 19 once each (analyze A1).
        for band in 0..<Manifest.bandCount {
            var slots: [Int] = []
            for entry in try Self.storedBand(band) where !entry.authored { slots.append(entry.slot) }
            let expected: [Int] = Array(Manifest.authoredPerBand..<Manifest.perBand)
            #expect(slots.sorted() == expected, "band \(band) slots \(slots)")
        }
        #expect(Self.levelID(0) == "pg-001")
        #expect(Self.levelID(99) == "pg-100")
        // The stored rejection totals equal the generated entries' accepted attempt indices summed.
        var rejected: Int = 0
        for (_, count) in catalog.rejections { rejected += count }
        var attempts: Int = 0
        for entry in catalog.entries where !entry.authored { attempts += entry.attempt }
        #expect(rejected == attempts, "rejections \(rejected) attempts \(attempts)")
    }

    /// Every level lies inside its band shape: n flowers (≤ 3; 3 in band indices 1 … 4), the band's loop, periods,
    /// stamina, link count, hold, locks and moves; budget = moves + slack; the generated repairs are the locks added
    /// to the pre-locked ones.
    @Test func levelsFitTheirBandShapes() throws {
        let catalog: Curriculum = try Self.catalog()
        for entry in catalog.entries {
            let level: Level = entry.level
            let id: String = level.id
            let shape: Shape = Manifest.standard.shapes[entry.band]
            #expect(level.flowerCount <= 3, "\(id) flowers \(level.flowerCount)")
            if entry.band >= 1 { #expect(level.flowerCount == 3, "\(id) flowers \(level.flowerCount)") }
            #expect(level.flowerCount == shape.flowers, "\(id)")
            #expect(level.loop == shape.loop, "\(id) loop \(level.loop)")
            for period in level.periods { #expect(shape.periods.contains(period), "\(id) period \(period)") }
            for value in level.stamina { #expect(value <= shape.mostStamina, "\(id) stamina \(value)") }
            #expect(shape.links.contains(level.linkCount), "\(id) links \(level.linkCount)")
            #expect(shape.hold.contains(level.hold), "\(id) hold \(level.hold)")
            let locks: Int = level.locked.count
            #expect(locks >= shape.prelocked.lowerBound && locks <= shape.mostLocked, "\(id) locked \(level.locked)")
            #expect(shape.moves.contains(entry.moveCount), "\(id) moves \(entry.moveCount)")
            #expect(level.budget == entry.moveCount + shape.slack, "\(id) budget \(level.budget)")
            if !entry.authored && shape.prelocked.lowerBound == shape.prelocked.upperBound {
                #expect(locks == shape.prelocked.lowerBound + entry.repairs, "\(id) repairs \(entry.repairs)")
            }
        }
    }

    /// SC-R03G2103-001: every level is valid (its canonical bytes decode to itself) and not flagged; every witness
    /// verifies; moves = the Hamming distance from start to target ≤ budget; the edits are exactly the differing slots.
    @Test func witnessesVerifyWithinTheirBudgets() throws {
        let catalog: Curriculum = try Self.catalog()
        for entry in catalog.entries {
            let level: Level = entry.level
            let id: String = level.id
            let decoded: Result<Level, PhaseGardenError> = Result { () throws(PhaseGardenError) in
                try Level.decode(level.canonicalData())
            }
            #expect((try? decoded.get()) == level, "\(id) does not decode from its canonical bytes")
            #expect(!level.certifiedImpossible, "\(id) is flagged")
            #expect(PhaseGardenPuzzle(level: level).isBoard(entry.target), "\(id)")
            if case .synced = Run.physicalJudge(level, entry.target) {} else {
                Issue.record("\(id): the target does not sync")
            }
            let witness: BloomWitness = Curriculum.witness(entry)
            #expect(witness.target == entry.target && witness.moves == entry.moves, "\(id)")
            #expect(Replay.verify(level, witness: witness), "\(id) witness does not verify")
            #expect(entry.moveCount == entry.moves.count, "\(id)")
            #expect(entry.moveCount >= 1 && entry.moveCount <= level.budget, "\(id)")
            let distance: Int = Self.hamming(level.gusts, entry.target.values)
            #expect(entry.moveCount == distance, "\(id) moves \(entry.moveCount) distance \(distance)")
            var slots: [Int] = []
            for edit in entry.moves {
                slots.append(edit.slot)
                #expect(!level.locked.contains(edit.slot), "\(id) edits locked slot \(edit.slot)")
                if edit.slot >= 0 && edit.slot < entry.target.values.count {
                    #expect(edit.value == entry.target.values[edit.slot], "\(id) edit s\(edit.slot)")
                }
            }
            var differing: [Int] = []
            for slot in 0..<min(level.gusts.count, entry.target.values.count)
            where level.gusts[slot] != entry.target.values[slot] {
                differing.append(slot)
            }
            #expect(slots == differing, "\(id) edits \(slots) differing \(differing)")
        }
    }

    /// FR-R03G2103-011: each entry carries the planner's palette and variety (scope "r03-g21") and its world and tier.
    @Test func varietyWorldAndTier() throws {
        let spec: VarietySpec = Compiler.varietySpec
        #expect(spec.scope == "r03-g21")
        #expect(spec.palettes == ["dawn", "meadow", "lilac", "amber", "nightbloom"])
        var ranges: [String] = []
        for range in spec.ranges { ranges.append("\(range.name) \(range.lower) \(range.upper)") }
        #expect(ranges == ["petalGlow 0.8 1.2", "ghostTrail 0.85 1.15", "swayPace 0.9 1.1"], "\(ranges)")
        let catalog: Curriculum = try Self.catalog()
        let planned: [LevelVariety] = Compiler.varieties(Manifest.standard)
        #expect(planned.count == catalog.entries.count)
        for index in 0..<min(planned.count, catalog.entries.count) {
            let entry: Entry = catalog.entries[index]
            #expect(spec.palettes.contains(entry.palette), "\(entry.level.id)")
            #expect(entry.palette == planned[index].paletteID, "\(entry.level.id)")
            #expect(entry.variety == planned[index].values, "\(entry.level.id)")
            #expect(entry.world == index / 10 + 1 && entry.tier == entry.world, "\(entry.level.id)")
        }
    }

    /// SC-R03G2103-006, US1 AC2: within each band the 18 generated move counts never decrease (ties in ascending
    /// "pg-key" fingerprint, the filler's order); the medians rise strictly. Printed beside the model's 1 … 5.
    @Test func generatedMovesRise() throws {
        var medians: [Double] = []
        for band in 0..<Manifest.bandCount {
            let stored: [Entry] = try Self.storedBand(band)
            var moves: [Int] = []
            var keys: [String] = []
            for position in Manifest.authoredPerBand..<Manifest.perBand {
                moves.append(stored[position].moveCount)
                keys.append(Self.keyFingerprint(stored[position].level) ?? "")
            }
            #expect(moves.count == 18, "band \(band)")
            for i in 1..<moves.count {
                #expect(moves[i - 1] <= moves[i], "band \(band) moves \(moves)")
                if moves[i - 1] == moves[i] {
                    #expect(keys[i - 1] < keys[i], "band \(band) positions \(i + 1), \(i + 2) out of key order")
                }
            }
            medians.append(Self.median(moves))
            print("PROBE curriculum-band-moves \(band) \(moves)")
        }
        // MODEL: out.txt :131-135 "median" (printed).
        print("PROBE curriculum-band-medians \(medians) model [1.0, 2.0, 3.0, 4.0, 5.0]")
        for band in 1..<medians.count {
            #expect(medians[band - 1] < medians[band], "medians \(medians)")
        }
    }

    // MARK: Digest and resource (SC-R03G2103-004; FR-R03G2103-002, 010; T-R03G2103-017)

    /// The digest pin through the RECORD helper (research D9; never fails on "RECORD").
    @Test func digestIsPinned() throws {
        let catalog: Curriculum = try Self.catalog()
        let digest: String = catalog.digest
        #expect(digest.count == 64)
        Self.checkDigestPin(digest, pinned: Self.pinnedDigest, model: Self.modelDigest)
    }

    /// The digest is `CurriculumText.catalogDigest` over "phase-garden" and one "<fingerprint> <moveCount> <target
    /// line>" line per entry, and the same by hand; the model's lines are printed beside the Swift ones.
    @Test func digestFollowsTheSpec() throws {
        let catalog: Curriculum = try Self.catalog()
        var lines: [String] = []
        var text: String = Self.catalogID + "\n"
        for entry in catalog.entries {
            let line: String = Curriculum.digestLine(entry)
            #expect(line == entry.level.fingerprint + " " + String(entry.moveCount) + " " + entry.target.line)
            lines.append(line)
            text += line + "\n"
        }
        #expect(catalog.digest == CurriculumText.catalogDigest(id: Self.catalogID, lines: lines))
        #expect(catalog.digest == StableHash.sha256Hex(Array(text.utf8)))
        // MODEL (printed, not asserted).
        for (index, model) in Self.modelLines() where index < catalog.entries.count {
            let line: String = Curriculum.digestLine(catalog.entries[index])
            print("PROBE curriculum-model \(Self.levelID(index)) \(line == model ? "equal" : "differ") \(line)")
        }
    }

    /// US2 AC2: the bundled resource is the canonical encoding of what it decodes to (canonical JSON plus one LF).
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
        #expect(text.contains("\"seed\":\"0000d30d11b5683c\""))
        #expect(text.contains("\"schema\":1"))
        #expect(text.contains("\"id\":\"phase-garden\""))
        #expect(!text.contains("certificate"))
        print("PROBE resource-bytes \(bytes.count)")
        #expect(bytes.count < 1_000_000)
        let decoded: Curriculum = try Curriculum.decode(bytes)
        #expect(decoded == catalog)
        #expect(decoded.encoded() == data)
        #expect(decoded.digest == catalog.digest)
    }

    /// The variety record is outside the digest: another variety on one entry leaves the digest equal.
    @Test func varietyIsOutsideTheDigest() throws {
        let catalog: Curriculum = try Self.catalog()
        var entries: [Entry] = catalog.entries
        try #require(!entries.isEmpty)
        let first: Entry = entries[0]
        var variety: [String: Double] = first.variety
        variety["petalGlow"] = (variety["petalGlow"] ?? 1.0) == 1.0 ? 0.9 : 1.0
        let other: String = first.palette == "dawn" ? "meadow" : "dawn"
        entries[0] = Entry(index: first.index, band: first.band, world: first.world, tier: first.tier, slot: first.slot,
                           attempt: first.attempt, authored: first.authored, level: first.level, target: first.target,
                           moves: first.moves, moveCount: first.moveCount, solutionCount: first.solutionCount,
                           work: first.work, repairs: first.repairs, contrast: first.contrast, idea: first.idea,
                           note: first.note, palette: other, variety: variety)
        let changed: Curriculum = Curriculum(id: catalog.id, seed: catalog.seed, entries: entries,
                                             rejections: catalog.rejections)
        #expect(changed != catalog)
        #expect(changed.encoded() != catalog.encoded())
        #expect(changed.digest == catalog.digest)
    }

    /// SC-R03G2103-004, US2 AC1: compiling band index 0 twice gives equal entries and equal bytes.
    @Test func firstBandCompilesIdenticallyTwice() throws {
        let standard: Manifest = Manifest.standard
        let first: [Entry] = try Compiler.compileBand(standard, band: 0)
        let second: [Entry] = try Compiler.compileBand(standard, band: 0)
        #expect(first.count == Manifest.perBand)
        #expect(first == second)
        let firstBytes: Data = Curriculum(id: standard.id, seed: standard.seed, entries: first,
                                          rejections: [:]).encoded()
        let secondBytes: Data = Curriculum(id: standard.id, seed: standard.seed, entries: second,
                                           rejections: [:]).encoded()
        #expect(firstBytes == secondBytes)
    }

    /// US2 AC2 (analyze A2): the authored levels derive from the manifest seed, so with the seed + 1 band 0's first
    /// recipe is refused "blocked" (model: recipes 0 and 1 both blocked); generation slot 2 with the stored pg-001 and
    /// pg-002 as the seen set accepts a level whose seen keys differ from the stored slot-2 entry's (model: attempt 8
    /// against the standard attempt 5).
    @Test func otherSeedChangesFirstBand() throws {
        let standard: Manifest = Manifest.standard
        let other: Manifest = try #require(Self.reseeded(standard.seed &+ 1))
        #expect(other.authored == standard.authored && other.shapes == standard.shapes)
        let whole: Failure? = Self.refusal { () throws(Failure) in
            _ = try Compiler.compileBand(other, band: 0)
        }
        #expect(whole == .recipe(index: 0, reason: "blocked"), "\(String(describing: whole))")
        let stored: [Entry] = try Self.storedBand(0)
        let seen: Set<String> = Self.seenKeys([stored[0], stored[1]])
        let expected: Entry = try #require(Self.generated(stored, slot: 2), "band 0 has no generation slot 2")
        let fresh: Entry = try Compiler.compileSlot(other, band: 0, slot: 2, seen: seen)
        #expect(fresh.slot == 2 && !fresh.authored)
        #expect(Compiler.seenKeys(of: fresh) != Compiler.seenKeys(of: expected), "another seed gives the same level")
        #expect(Replay.verify(fresh.level, witness: Curriculum.witness(fresh)))
        print("PROBE curriculum-other-seed band 0 slot 2 attempt \(fresh.attempt) standard \(expected.attempt)"
              + " model 8 against 5")
    }

    // MARK: Uniqueness and proofs (SC-R03G2103-001, 002, 003; FR-R03G2103-005, 006, 007; T-R03G2103-023)

    /// One `ProofRange`: each level `solved` with one solution within the work budget, the stored target, moves, work
    /// and contrast, moves in the band's range, a certificate that `verifyCertificate` re-checks to 1, `verify` true
    /// for the solver's and the stored witness; the compiler's counter at the level's horizon finds the solver's one
    /// syncing loop. Prints `PROBE oracle-seconds band <b> slots <x>…<y> proof <t> oracle -`.
    @Test(arguments: PhaseGardenCurriculumTests.proofRanges)
    func rangeIsUniqueAndProven(range: ProofRange) throws {
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let stored: [Entry] = try Self.storedBand(range.band)
        let shape: Shape = Manifest.standard.shapes[range.band]
        for position in range.slots {
            let entry: Entry = stored[position]
            let level: Level = entry.level
            let id: String = level.id
            let result: BloomSolverResult = try PhaseGardenSolver.solve(level, budget: Compiler.workBudget)
            guard case .solved(let found) = result else {
                Issue.record("\(id) does not solve from its start: \(result)")
                continue
            }
            #expect(found.solutionCount == 1, "\(id) solutions \(found.solutionCount)")
            #expect(found.work <= Compiler.workBudget, "\(id) work \(found.work)")
            #expect(found.work == entry.work, "\(id) work \(found.work) stored \(entry.work)")
            #expect(found.target == entry.target, "\(id)")
            #expect(found.moves == entry.moves, "\(id)")
            #expect(found.moveCount == entry.moveCount, "\(id)")
            #expect(shape.moves.contains(entry.moveCount), "\(id) moves \(entry.moveCount)")
            #expect(found.contrast == entry.contrast, "\(id) contrast")
            #expect(!found.contradictsFlag, "\(id)")
            let certificate: ProductRefutation = try #require(found.certificate, "\(id) has no certificate")
            #expect(try Replay.verifyCertificate(level, certificate) == 1, "\(id)")
            #expect(Replay.verify(level, witness: found), "\(id)")
            #expect(Replay.verify(level, witness: Curriculum.witness(entry)), "\(id)")
            let ties: Int = Self.counterTies(level)
            #expect(ties == found.solutionCount, "\(id) counter ties \(ties)")
        }
        let elapsed: String = Self.seconds(clock.now - started)
        print("PROBE oracle-seconds band \(range.band) slots \(range.slots.lowerBound)…\(range.slots.upperBound)"
              + " proof \(elapsed) oracle -")
    }

    /// FR-R03G2103-007, SC-R03G2103-003: 100 distinct geometry keys, "pg-key" fingerprints and stored fingerprints;
    /// each entry's seen keys hold its key and its "pg-key" fingerprint.
    @Test func keysAndFingerprintsAreDistinct() throws {
        let catalog: Curriculum = try Self.catalog()
        var fingerprints: Set<String> = []
        var keyFingerprints: Set<String> = []
        var keys: Set<String> = []
        for entry in catalog.entries {
            let id: String = entry.level.id
            let key: String = Compiler.geometryKey(entry.level)
            let keyPrint: String = try #require(Self.keyFingerprint(entry.level), "\(id) does not rebuild as pg-key")
            #expect(key.count == 64, "\(id)")
            fingerprints.insert(entry.level.fingerprint)
            keyFingerprints.insert(keyPrint)
            keys.insert(key)
            let seen: [String] = Compiler.seenKeys(of: entry)
            #expect(seen.contains(key), "\(id)")
            #expect(seen.contains(keyPrint), "\(id)")
        }
        #expect(fingerprints.count == catalog.entries.count)
        #expect(keyFingerprints.count == catalog.entries.count)
        #expect(keys.count == catalog.entries.count)
    }

    // MARK: Teaching (SC-R03G2103-005; FR-R03G2103-008; T-R03G2103-025)

    /// US4 AC1: the first 2 entries of each band are the authored recipes in order with their tags and the spec's
    /// notes (≤ 80 characters); position 0 uses its band's first idea and not its second, position 1 the second; the
    /// model's authored values are pinned (out.txt :139-148).
    @Test func authoredLevelsOpenEachBand() throws {
        let catalog: Curriculum = try Self.catalog()
        let authored: [Recipe] = Manifest.standard.authored
        let notes: [String] = Self.authoredNotes()
        let starts: [String] = Self.authoredStarts()
        let targets: [String] = Self.authoredTargets()
        let witnesses: [String] = Self.authoredWitnesses()
        let contrasts: [String] = Self.authoredContrasts()
        let texts: [String] = Self.authoredModelTexts()
        try #require(authored.count == 10 && catalog.entries.count == 100)
        for band in 0..<Manifest.bandCount {
            for position in 0..<Manifest.authoredPerBand {
                let entry: Entry = catalog.entries[Self.bandStart(band) + position]
                let level: Level = entry.level
                let id: String = level.id
                let i: Int = band * Manifest.authoredPerBand + position
                let recipe: Recipe = authored[i]
                #expect(entry.authored, "\(id)")
                #expect(recipe.idea == Self.authoredIdeas[i] && entry.idea == recipe.idea, "\(id)")
                #expect(recipe.note == notes[i] && entry.note == recipe.note, "\(id) note \(entry.note ?? "-")")
                #expect(!recipe.note.isEmpty && recipe.note.count <= Manifest.maxNoteLength, "\(id)")
                #expect(entry.slot == position && entry.attempt == recipe.search, "\(id)")
                // The ideas: position 0 lacks the band's second idea, position 1 uses it.
                let used: Set<Idea> = Compiler.ideas(level, witness: Curriculum.witness(entry))
                let firstIdea: Idea = Self.authoredIdeas[band * Manifest.authoredPerBand]
                let secondIdea: Idea = Self.authoredIdeas[band * Manifest.authoredPerBand + 1]
                #expect(used.contains(recipe.idea), "\(id) does not use \(recipe.idea)")
                if position == 0 {
                    #expect(used.contains(firstIdea), "\(id) does not use \(firstIdea)")
                    #expect(!used.contains(secondIdea), "\(id) uses \(secondIdea) early")
                } else {
                    #expect(used.contains(secondIdea), "\(id) does not use \(secondIdea)")
                }
                // The model's authored values (hard pins).
                checkPin("\(id) moves", String(entry.moveCount), String(Self.authoredMoves[i]))
                checkPin("\(id) budget", String(level.budget), String(Self.authoredBudgets[i]))
                checkPin("\(id) start", level.startGusts.line, starts[i])
                checkPin("\(id) target", entry.target.line, targets[i])
                checkPin("\(id) witness", Self.editsText(entry.moves), witnesses[i])
                checkPin("\(id) contrast", Self.contrastText(entry.contrast), contrasts[i])
                checkPin("\(id) work", String(entry.work), String(Self.authoredWork[i]))
                let result: BloomSolverResult = try PhaseGardenSolver.solve(level, budget: Compiler.workBudget)
                if case .solved(let found) = result, let certificate = found.certificate {
                    checkPin("\(id) certificate", String(certificate.entries.count),
                             String(Self.authoredCertificates[i]))
                } else {
                    Issue.record("\(id) has no solved certificate: \(result)")
                }
                // MODEL: the level text and the target judgement (printed, not asserted).
                let swiftText: String = Self.levelText(level) + " "
                    + Run.physicalJudge(level, entry.target).canonicalText
                print("PROBE curriculum-model \(id) level \(swiftText == texts[i] ? "equal" : "differ") \(swiftText)")
            }
        }
    }

    /// FR-R03G2103-008, SC-R03G2103-005: every entry's ideas were introduced at or before its band; a generated
    /// entry's lie in its band's allowed set; each authored entry uses its tag. Idea use printed beside the model's.
    @Test func ideasAreTaughtBeforeUse() throws {
        let catalog: Curriculum = try Self.catalog()
        for idea in Idea.allCases {
            #expect(Compiler.introduction(of: idea) == Self.introductionBand[idea], "\(idea)")
        }
        var counts: [Idea: Int] = [:]
        for entry in catalog.entries {
            let id: String = entry.level.id
            let used: Set<Idea> = Compiler.ideas(entry.level, witness: Curriculum.witness(entry))
            for idea in used { counts[idea, default: 0] += 1 }
            #expect(used.isSubset(of: Self.taught(through: entry.band)),
                    "\(id) uses \(Self.sortedText(used)) in band \(entry.band)")
            #expect(Compiler.isTaught(used, band: entry.band), "\(id)")
            if !entry.authored {
                #expect(used.isSubset(of: Manifest.standard.shapes[entry.band].ideas), "\(id)")
            }
            if let tag = entry.idea { #expect(used.contains(tag), "\(id) does not use \(tag)") }
        }
        var parts: [String] = []
        for idea in Idea.allCases { parts.append("\(idea.rawValue)=\(counts[idea] ?? 0)") }
        // MODEL: out.txt :136 "idea use" (printed).
        print("PROBE curriculum-idea-counts \(parts.joined(separator: " ")) model gust=98 lock=96 trio=80 stamina=65"
              + " pollen=60 cascade=52 hold=28 endurance=3 octave=20 swarm=5")
    }

    // MARK: Manifest refusals (US5 AC1; SC-R03G2103-007; FR-R03G2103-009, 012; T-R03G2103-029, analyze A12)

    /// The manifest of seed 1 with `shapes`, `authored` and `id`, or its refusal.
    static func refusal(shapes: [Shape], authored: [Recipe], id: String = "phase-garden") -> Failure? {
        refusal { () throws(Failure) in
            _ = try Manifest(id: id, seed: 1, shapes: shapes, authored: authored)
        }
    }

    /// `shape` with other values (nil keeps the shape's own).
    static func reshaped(_ shape: Shape, name: String? = nil, flowers: Int? = nil, loop: Int? = nil,
                         periods: ClosedRange<Int>? = nil, mostStamina: Int? = nil, links: ClosedRange<Int>? = nil,
                         hold: ClosedRange<Int>? = nil, sync: ClosedRange<Int>? = nil, cap: Int? = nil,
                         prelocked: ClosedRange<Int>? = nil, mostLocked: Int? = nil, walk: ClosedRange<Int>? = nil,
                         moves: ClosedRange<Int>? = nil, slack: Int? = nil, attempts: Int? = nil,
                         ideas: Set<Idea>? = nil) -> Shape {
        let newName: String = name ?? shape.name
        let newFlowers: Int = flowers ?? shape.flowers
        let newLoop: Int = loop ?? shape.loop
        let newPeriods: ClosedRange<Int> = periods ?? shape.periods
        let newStamina: Int = mostStamina ?? shape.mostStamina
        let newLinks: ClosedRange<Int> = links ?? shape.links
        let newHold: ClosedRange<Int> = hold ?? shape.hold
        let newSync: ClosedRange<Int> = sync ?? shape.sync
        let newCap: Int = cap ?? shape.cap
        let newPrelocked: ClosedRange<Int> = prelocked ?? shape.prelocked
        let newMostLocked: Int = mostLocked ?? shape.mostLocked
        let newWalk: ClosedRange<Int> = walk ?? shape.walk
        let newMoves: ClosedRange<Int> = moves ?? shape.moves
        let newSlack: Int = slack ?? shape.slack
        let newAttempts: Int = attempts ?? shape.attempts
        let newIdeas: Set<Idea> = ideas ?? shape.ideas
        return Shape(name: newName, flowers: newFlowers, loop: newLoop, periods: newPeriods, mostStamina: newStamina,
                     links: newLinks, hold: newHold, sync: newSync, cap: newCap, prelocked: newPrelocked,
                     mostLocked: newMostLocked, walk: newWalk, moves: newMoves, slack: newSlack,
                     attempts: newAttempts, ideas: newIdeas)
    }

    /// `recipe` with other values (nil keeps the recipe's own).
    static func rewritten(_ recipe: Recipe, band: Int? = nil, position: Int? = nil, note: String? = nil,
                          search: Int? = nil) -> Recipe {
        Recipe(band: band ?? recipe.band, position: position ?? recipe.position, idea: recipe.idea,
               note: note ?? recipe.note, search: search ?? recipe.search)
    }

    /// The shape refusals in the check order of contract §Manifest checks: (band, shape, reason, the field name).
    /// Each changes one field of a standard shape.
    static func shapeCases(_ shapes: [Shape]) -> [(Int, Shape, String)] {
        var cases: [(Int, Shape, String)] = []
        cases.append((0, reshaped(shapes[0], name: ""), "name"))
        cases.append((0, reshaped(shapes[0], name: String(repeating: "g", count: 33)), "name"))
        cases.append((1, reshaped(shapes[1], flowers: 4), "flowers"))
        cases.append((2, reshaped(shapes[2], loop: 9), "loop"))
        cases.append((0, reshaped(shapes[0], periods: 2...7), "periods"))
        cases.append((0, reshaped(shapes[0], mostStamina: 7), "mostStamina"))
        cases.append((0, reshaped(shapes[0], links: 0...13), "links"))
        cases.append((0, reshaped(shapes[0], hold: 0...7), "hold"))
        // Sync below the loop (band 0's loop is 3).
        cases.append((0, reshaped(shapes[0], sync: 2...6), "sync"))
        cases.append((0, reshaped(shapes[0], cap: 0), "cap"))
        // Pre-locks equal to the loop (band 3's loop is 7).
        cases.append((3, reshaped(shapes[3], prelocked: 7...7), "prelocked"))
        // Most locks below the pre-locks (band 4 pre-locks 2).
        cases.append((4, reshaped(shapes[4], mostLocked: 1), "mostLocked"))
        cases.append((0, reshaped(shapes[0], walk: 0...2), "walk"))
        cases.append((0, reshaped(shapes[0], moves: 0...2), "moves"))
        cases.append((4, reshaped(shapes[4], slack: 11), "slack"))
        cases.append((0, reshaped(shapes[0], attempts: 0), "attempts"))
        cases.append((4, reshaped(shapes[4], attempts: 10_001), "attempts"))
        let none: Set<Idea> = []
        cases.append((2, reshaped(shapes[2], ideas: none), "ideas"))
        return cases
    }

    /// The recipe refusals: (index, recipes, reason), each list changing the standard recipes as stated.
    static func recipeCases(_ authored: [Recipe]) -> [(Int, [Recipe], String)] {
        var cases: [(Int, [Recipe], String)] = []
        var list: [Recipe] = authored
        list[0] = rewritten(authored[0], band: 5)
        cases.append((0, list, "band"))
        list = authored
        list[1] = rewritten(authored[1], position: 2)
        cases.append((1, list, "position"))
        // Positions out of band order: band 1's two recipes exchanged (each valid at its own place).
        list = authored
        list[2] = authored[3]
        list[3] = authored[2]
        cases.append((2, list, "position"))
        // A recipe of band 1 at index 0 (band out of order).
        list = authored
        list[0] = authored[2]
        cases.append((0, list, "band"))
        list = authored
        list[4] = rewritten(authored[4], note: "")
        cases.append((4, list, "note"))
        list = authored
        list[5] = rewritten(authored[5], note: String(repeating: "n", count: 81))
        cases.append((5, list, "note"))
        list = authored
        list[6] = rewritten(authored[6], search: -1)
        cases.append((6, list, "search"))
        list = authored
        list[7] = rewritten(authored[7], search: 10_000)
        cases.append((7, list, "search"))
        return cases
    }

    @Test func manifestRefusalsNameTheFirstBadValue() {
        let standard: Manifest = Manifest.standard
        let shapes: [Shape] = standard.shapes
        let authored: [Recipe] = standard.authored
        var shapes4: [Shape] = shapes
        shapes4.removeLast()
        var authored9: [Recipe] = authored
        authored9.removeLast()

        var cases: [(String, Failure?, Failure)] = []
        cases.append(("id with a space",
                      Self.refusal(shapes: shapes, authored: authored, id: "Phase Garden"), .manifest("id")))
        cases.append(("empty id", Self.refusal(shapes: shapes, authored: authored, id: ""), .manifest("id")))
        cases.append(("65-character id",
                      Self.refusal(shapes: shapes, authored: authored, id: String(repeating: "p", count: 65)),
                      .manifest("id")))
        cases.append(("4 shapes", Self.refusal(shapes: shapes4, authored: authored), .manifest("shapes")))
        cases.append(("9 recipes", Self.refusal(shapes: shapes, authored: authored9), .manifest("authored")))
        for (band, shape, reason) in Self.shapeCases(shapes) {
            var list: [Shape] = shapes
            list[band] = shape
            cases.append(("band \(band) \(reason)", Self.refusal(shapes: list, authored: authored),
                          .shape(band: band, reason: reason)))
        }
        for (index, list, reason) in Self.recipeCases(authored) {
            cases.append(("recipe \(index) \(reason)", Self.refusal(shapes: shapes, authored: list),
                          .recipe(index: index, reason: reason)))
        }
        // The first bad value is named: the id before the shapes, the shape count before the recipe count, the shapes
        // before the recipes, an earlier band before a later one, an earlier field before a later one, an earlier
        // recipe before a later one.
        var both: [Shape] = shapes
        both[4] = Self.reshaped(shapes[4], slack: 11)
        var bothRecipes: [Recipe] = authored
        bothRecipes[1] = Self.rewritten(authored[1], note: "")
        bothRecipes[8] = Self.rewritten(authored[8], search: 10_000)
        cases.append(("id first", Self.refusal(shapes: both, authored: bothRecipes, id: "Garden"), .manifest("id")))
        cases.append(("shapes first", Self.refusal(shapes: shapes4, authored: authored9), .manifest("shapes")))
        cases.append(("shape before recipe", Self.refusal(shapes: both, authored: bothRecipes),
                      .shape(band: 4, reason: "slack")))
        both[1] = Self.reshaped(shapes[1], attempts: 10_001)
        cases.append(("earlier band", Self.refusal(shapes: both, authored: bothRecipes),
                      .shape(band: 1, reason: "attempts")))
        cases.append(("earlier recipe", Self.refusal(shapes: shapes, authored: bothRecipes),
                      .recipe(index: 1, reason: "note")))
        var many: [Shape] = shapes
        many[2] = Self.reshaped(shapes[2], loop: 9, slack: 11, attempts: 0)
        cases.append(("loop before slack", Self.refusal(shapes: many, authored: authored),
                      .shape(band: 2, reason: "loop")))

        #expect(cases.count >= 6)
        for (label, found, expected) in cases {
            #expect(found == expected, "\(label): \(String(describing: found))")
            #expect(found?.reasonCode == Self.reasonCode, "\(label)")
        }
        #expect(Self.refusal(shapes: shapes, authored: authored) == nil)
        #expect(Self.refusal(shapes: shapes, authored: authored, id: String(repeating: "p", count: 64)) == nil)
    }

    // MARK: Stored-form refusals S1 … S13 (spec §Stored catalog refusals; data-model.md; analyze A7)

    /// A coding key of any name.
    struct AnyKey: CodingKey {
        let stringValue: String
        var intValue: Int? { nil }

        init(_ name: String) {
            stringValue = name
        }

        init?(stringValue: String) {
            self.stringValue = stringValue
        }

        init?(intValue: Int) {
            return nil
        }
    }

    /// One stored entry as a JSON tree: every field a `StoredJSONValue` except the variety record, the one field with
    /// fractional numbers, kept as numbers so the copy re-encodes byte for byte.
    struct TreeEntry: Codable, Equatable {
        var fields: [String: StoredJSONValue]
        var variety: [String: Double]?

        init(from decoder: any Decoder) throws {
            let container: KeyedDecodingContainer<AnyKey> = try decoder.container(keyedBy: AnyKey.self)
            var fields: [String: StoredJSONValue] = [:]
            var variety: [String: Double]? = nil
            for key in container.allKeys {
                if key.stringValue == "variety" {
                    variety = try container.decode([String: Double].self, forKey: key)
                } else {
                    fields[key.stringValue] = try container.decode(StoredJSONValue.self, forKey: key)
                }
            }
            self.fields = fields
            self.variety = variety
        }

        func encode(to encoder: any Encoder) throws {
            var container: KeyedEncodingContainer<AnyKey> = encoder.container(keyedBy: AnyKey.self)
            for (name, value) in fields { try container.encode(value, forKey: AnyKey(name)) }
            if let variety { try container.encode(variety, forKey: AnyKey("variety")) }
        }
    }

    /// The stored document as a JSON tree: its fields and its entries.
    struct TreeDocument: Codable, Equatable {
        var fields: [String: StoredJSONValue]
        var entries: [TreeEntry]

        init(from decoder: any Decoder) throws {
            let container: KeyedDecodingContainer<AnyKey> = try decoder.container(keyedBy: AnyKey.self)
            var fields: [String: StoredJSONValue] = [:]
            var entries: [TreeEntry] = []
            for key in container.allKeys {
                if key.stringValue == "entries" {
                    entries = try container.decode([TreeEntry].self, forKey: key)
                } else {
                    fields[key.stringValue] = try container.decode(StoredJSONValue.self, forKey: key)
                }
            }
            self.fields = fields
            self.entries = entries
        }

        func encode(to encoder: any Encoder) throws {
            var container: KeyedEncodingContainer<AnyKey> = encoder.container(keyedBy: AnyKey.self)
            for (name, value) in fields { try container.encode(value, forKey: AnyKey(name)) }
            try container.encode(entries, forKey: AnyKey("entries"))
        }
    }

    /// The decode refusal of `data`, or nil when it decodes.
    static func decodeRefusal(_ data: Data) -> Failure? {
        refusal { () throws(Failure) in
            _ = try Curriculum.decode(data)
        }
    }

    /// The tree of stored bytes.
    static func tree(_ data: Data) throws -> TreeDocument {
        try JSONDecoder().decode(TreeDocument.self, from: data)
    }

    /// The canonical bytes of a tree (`CanonicalJSON.data`: sorted keys, then one LF).
    static func bytes(_ document: TreeDocument) throws -> Data {
        try CanonicalJSON.data(document)
    }

    /// The object of a tree value, or nil.
    static func object(_ value: StoredJSONValue?) -> [String: StoredJSONValue]? {
        if case .object(let fields) = value { return fields }
        return nil
    }

    /// The array of a tree value, or nil.
    static func array(_ value: StoredJSONValue?) -> [StoredJSONValue]? {
        if case .array(let items) = value { return items }
        return nil
    }

    /// The integer of a tree value, or nil.
    static func integer(_ value: StoredJSONValue?) -> Int? {
        if case .int(let number) = value { return number }
        return nil
    }

    /// The string of a tree value, or nil.
    static func string(_ value: StoredJSONValue?) -> String? {
        if case .string(let text) = value { return text }
        return nil
    }

    /// The integers of a tree array, or nil when any item is not an integer.
    static func integers(_ value: StoredJSONValue?) -> [Int]? {
        guard let items = array(value) else { return nil }
        var result: [Int] = []
        for item in items {
            guard let number = integer(item) else { return nil }
            result.append(number)
        }
        return result
    }

    /// The tree array of `values`.
    static func tree(_ values: [Int]) -> StoredJSONValue {
        var items: [StoredJSONValue] = []
        for value in values { items.append(.int(value)) }
        return .array(items)
    }

    /// The loop values of a stored target: a digit line, an integer array or an object {"values": […]}; nil else.
    static func loopValues(_ value: StoredJSONValue?) -> [Int]? {
        if let line = string(value) {
            var result: [Int] = []
            for character in line {
                guard let digit = character.wholeNumberValue else { return nil }
                result.append(digit)
            }
            return result
        }
        if let values = integers(value) { return values }
        if let fields = object(value) { return integers(fields["values"]) }
        return nil
    }

    /// `values` stored in the same form as `like` (a digit line, an integer array or an object {"values": […]}).
    static func loopValue(_ values: [Int], like: StoredJSONValue?) -> StoredJSONValue {
        if string(like) != nil {
            var line: String = ""
            for value in values { line += String(value) }
            return .string(line)
        }
        if var fields = object(like) {
            fields["values"] = tree(values)
            return .object(fields)
        }
        return tree(values)
    }

    /// The slot number of a stored edit slot: an integer or "s<k>"; nil else.
    static func slotNumber(_ value: StoredJSONValue?) -> Int? {
        if let number = integer(value) { return number }
        if let text = string(value), text.hasPrefix("s") { return Int(text.dropFirst()) }
        return nil
    }

    /// Slot `slot` stored in the same form as `like` ("s<k>" or an integer).
    static func slotValue(_ slot: Int, like: StoredJSONValue?) -> StoredJSONValue {
        string(like) != nil ? .string("s\(slot)") : .int(slot)
    }

    /// The digest recomputed from a tree alone: per entry the SHA-256 of the level object's canonical bytes, the move
    /// count and the target line, under the document's id (equal to the catalog digest for the stored tree).
    static func treeDigest(_ document: TreeDocument) throws -> String {
        let id: String = string(document.fields["id"]) ?? ""
        var lines: [String] = []
        for entry in document.entries {
            let level: StoredJSONValue = entry.fields["level"] ?? .null
            let fingerprint: String = StableHash.sha256Hex(Array(try CanonicalJSON.data(level)))
            var moveCount: String = "?"
            if let count = integer(entry.fields["moveCount"]) { moveCount = String(count) }
            var line: String = ""
            for value in loopValues(entry.fields["target"]) ?? [] { line += String(value) }
            lines.append(fingerprint + " " + moveCount + " " + line)
        }
        return CurriculumText.catalogDigest(id: id, lines: lines)
    }

    /// The level object of entry `index`.
    static func levelObject(_ document: TreeDocument, _ index: Int) throws -> [String: StoredJSONValue] {
        try #require(index >= 0 && index < document.entries.count, "no entry \(index)")
        return try #require(object(document.entries[index].fields["level"]), "entry \(index) has no level object")
    }

    /// The integer list `key` of entry `index`'s level.
    static func levelIntegers(_ document: TreeDocument, _ index: Int, _ key: String) throws -> [Int] {
        let level: [String: StoredJSONValue] = try levelObject(document, index)
        return try #require(integers(level[key]), "entry \(index) level has no \(key) list")
    }

    /// Sets field `key` of entry `index`'s level object to `value`.
    static func setLevel(_ document: inout TreeDocument, _ index: Int, _ key: String,
                         _ value: StoredJSONValue) throws {
        var level: [String: StoredJSONValue] = try levelObject(document, index)
        level[key] = value
        document.entries[index].fields["level"] = .object(level)
    }

    /// Sets the slot and/or value of edit `move` of entry `index`'s witness.
    static func setMove(_ document: inout TreeDocument, _ index: Int, move: Int, slot: Int? = nil,
                        value: Int? = nil) throws {
        var moves: [StoredJSONValue] = try #require(array(document.entries[index].fields["moves"]))
        try #require(move >= 0 && move < moves.count, "entry \(index) has no edit \(move)")
        var edit: [String: StoredJSONValue] = try #require(object(moves[move]), "entry \(index) edit \(move)")
        if let slot { edit["slot"] = slotValue(slot, like: edit["slot"]) }
        if let value { edit["value"] = .int(value) }
        moves[move] = .object(edit)
        document.entries[index].fields["moves"] = .array(moves)
    }

    /// The target values of entry `index`.
    static func targetValues(_ document: TreeDocument, _ index: Int) throws -> [Int] {
        try #require(loopValues(document.entries[index].fields["target"]), "entry \(index) has no target loop")
    }

    /// A value for edit `move` of entry `index` that is a legal change (neither the start's nor the target's value of
    /// its slot, within 0 … n), so the witness replays but misses the target.
    static func missValue(_ document: TreeDocument, _ index: Int, move: Int) throws -> Int {
        let moves: [StoredJSONValue] = try #require(array(document.entries[index].fields["moves"]))
        try #require(move < moves.count)
        let slot: Int = try #require(slotNumber(object(moves[move])?["slot"]), "entry \(index) edit \(move) slot")
        let start: [Int] = try levelIntegers(document, index, "gusts")
        let target: [Int] = try targetValues(document, index)
        let flowers: Int = try levelIntegers(document, index, "periods").count
        try #require(slot >= 0 && slot < start.count && slot < target.count)
        for value in 0...flowers where value != start[slot] && value != target[slot] { return value }
        try #require(Bool(false), "entry \(index) slot \(slot) has no third value")
        return 0
    }

    /// One tampered copy: its label, the refusal step it targets ("bytes", "S1" … "S13"), the expected case, its bytes
    /// and whether its digest was recomputed from its own tree.
    struct Tamper {
        let label: String
        let check: String
        let expected: Failure
        let data: Data
        let recomputed: Bool
    }

    /// `document` as a tamper: re-encoded canonically, its digest first recomputed from the tree when `recompute`.
    static func tamper(_ label: String, _ check: String, _ expected: Failure, _ document: TreeDocument,
                       recompute: Bool = true) throws -> Tamper {
        var copy: TreeDocument = document
        if recompute { copy.fields["digest"] = .string(try treeDigest(copy)) }
        return Tamper(label: label, check: check, expected: expected, data: try bytes(copy), recomputed: recompute)
    }

    /// The number of tampered copies (spec §Stored catalog refusals).
    static let tamperCount: Int = 30

    /// The 30 tampered copies of the stored catalog in S-order (T-R03G2103-029, analyze A7).
    static func tampers(_ stored: Data) throws -> [Tamper] {
        let base: TreeDocument = try tree(stored)
        try #require(base.entries.count == 100, "the stored tree has \(base.entries.count) entries")
        var result: [Tamper] = []
        // Bytes that are not a catalog document.
        result.append(Tamper(label: "file cut in half", check: "bytes", expected: .resource,
                             data: stored.prefix(stored.count / 2), recomputed: false))
        // S1: schema.
        var doc: TreeDocument = base
        doc.fields["schema"] = .int(2)
        result.append(try tamper("schema 2", "S1", .schema(2), doc))
        doc = base
        doc.fields["schema"] = .int(0)
        result.append(try tamper("schema 0", "S1", .schema(0), doc))
        // S2: catalog id.
        doc = base
        doc.fields["id"] = .string("phase-gardens")
        result.append(try tamper("id phase-gardens", "S2", .resource, doc))
        doc = base
        doc.fields["id"] = .string("")
        result.append(try tamper("empty id", "S2", .resource, doc))
        // S3: entry count.
        doc = base
        doc.entries.removeLast()
        result.append(try tamper("entry 100 removed", "S3", .resource, doc))
        doc = base
        doc.entries.append(base.entries[99])
        result.append(try tamper("pg-100 appended again", "S3", .resource, doc))
        // S4: per-band counts.
        doc = base
        doc.entries[20].fields["band"] = .int(0)
        result.append(try tamper("pg-021 moved to band 0", "S4", .resource, doc))
        doc = base
        doc.entries[40].fields["band"] = .int(4)
        result.append(try tamper("pg-041 band 4", "S4", .resource, doc))
        // S5: ids (the level's id).
        doc = base
        try setLevel(&doc, 0, "id", .string("pg-1"))
        result.append(try tamper("pg-001 id pg-1", "S5", .resource, doc))
        doc = base
        let third: StoredJSONValue = try levelObject(base, 2)["id"] ?? .null
        let fourth: StoredJSONValue = try levelObject(base, 3)["id"] ?? .null
        try setLevel(&doc, 2, "id", fourth)
        try setLevel(&doc, 3, "id", third)
        result.append(try tamper("pg-003 and pg-004 ids exchanged", "S5", .resource, doc))
        doc = base
        try setLevel(&doc, 99, "id", .string("pg-101"))
        result.append(try tamper("pg-100 id pg-101", "S5", .resource, doc))
        // S6: levels that do not decode.
        doc = base
        var periods: [Int] = try levelIntegers(base, 0, "periods")
        periods[0] = 13
        try setLevel(&doc, 0, "periods", tree(periods))
        result.append(try tamper("pg-001 period 13", "S6", .resource, doc))
        doc = base
        let loop: Int = try #require(integer(try levelObject(base, 1)["loop"]))
        try setLevel(&doc, 1, "locked", tree(Array(0..<loop)))
        result.append(try tamper("pg-002 every slot locked", "S6", .resource, doc))
        doc = base
        try setLevel(&doc, 20, "gusts", tree(try targetValues(base, 20)))
        result.append(try tamper("pg-021 start already synced", "S6", .resource, doc))
        doc = base
        var nudges: [Int] = try levelIntegers(base, 40, "linkNudge")
        try #require(!nudges.isEmpty, "pg-041 has no link")
        nudges[0] = 4
        try setLevel(&doc, 40, "linkNudge", tree(nudges))
        result.append(try tamper("pg-041 link nudge 4", "S6", .resource, doc))
        doc = base
        try setLevel(&doc, 60, "hold", .int(7))
        result.append(try tamper("pg-061 hold 7", "S6", .resource, doc))
        // S7: flagged levels.
        doc = base
        try setLevel(&doc, 49, "certifiedImpossible", .bool(true))
        result.append(try tamper("pg-050 flagged", "S7", .resource, doc))
        doc = base
        try setLevel(&doc, 0, "certifiedImpossible", .bool(true))
        result.append(try tamper("pg-001 flagged", "S7", .resource, doc))
        // S8: targets that are not loops of the level.
        doc = base
        var short: [Int] = try targetValues(base, 0)
        short.removeLast()
        doc.entries[0].fields["target"] = loopValue(short, like: base.entries[0].fields["target"])
        result.append(try tamper("pg-001 target of the wrong length", "S8", .resource, doc))
        doc = base
        let flowers: Int = try levelIntegers(base, 0, "periods").count
        var high: [Int] = try targetValues(base, 0)
        high[0] = flowers + 1
        doc.entries[0].fields["target"] = loopValue(high, like: base.entries[0].fields["target"])
        result.append(try tamper("pg-001 target value n + 1", "S8", .resource, doc))
        // S9: witnesses that do not reach the target.
        doc = base
        let locked: [Int] = try levelIntegers(base, 1, "locked")
        try #require(!locked.isEmpty, "pg-002 has no locked slot")
        try setMove(&doc, 1, move: 0, slot: locked[0])
        result.append(try tamper("pg-002 edit on locked slot", "S9", .resource, doc))
        doc = base
        try setMove(&doc, 20, move: 0, value: try missValue(base, 20, move: 0))
        result.append(try tamper("pg-021 witness misses the target", "S9", .resource, doc))
        doc = base
        let fortyFlowers: Int = try levelIntegers(base, 40, "periods").count
        try setMove(&doc, 40, move: 0, value: fortyFlowers + 1)
        result.append(try tamper("pg-041 edit value n + 1", "S9", .resource, doc))
        // S10: move counts that differ from the witness.
        doc = base
        let twentyMoves: Int = try #require(integer(base.entries[20].fields["moveCount"]))
        doc.entries[20].fields["moveCount"] = .int(twentyMoves + 1)
        result.append(try tamper("pg-021 moveCount + 1", "S10", .resource, doc))
        doc = base
        doc.entries[0].fields["moveCount"] = .int(0)
        result.append(try tamper("pg-001 moveCount 0", "S10", .resource, doc))
        // S11: a budget below the moves (pg-021 has 2 moves; budget 0 on pg-001 would be refused at S6).
        doc = base
        try #require(twentyMoves >= 2, "pg-021 has \(twentyMoves) moves")
        try setLevel(&doc, 20, "budget", .int(1))
        result.append(try tamper("pg-021 budget 1", "S11", .resource, doc))
        // S12: entry 3's level, target, moves and moveCount copied into entry 4 of band 0 (its id kept).
        doc = base
        var copied: [String: StoredJSONValue] = try levelObject(base, 2)
        copied["id"] = try levelObject(base, 3)["id"]
        doc.entries[3].fields["level"] = .object(copied)
        doc.entries[3].fields["target"] = base.entries[2].fields["target"]
        doc.entries[3].fields["moves"] = base.entries[2].fields["moves"]
        doc.entries[3].fields["moveCount"] = base.entries[2].fields["moveCount"]
        result.append(try tamper("pg-003 copied into pg-004", "S12", .resource, doc))
        // S13: digests that differ from the entries' digest (not recomputed).
        let digest: String = try #require(string(base.fields["digest"]))
        let changed: String = (digest.hasPrefix("0") ? "1" : "0") + String(digest.dropFirst())
        doc = base
        doc.fields["digest"] = .string(changed)
        result.append(try tamper("one digest digit changed", "S13", .digest, doc, recompute: false))
        doc = base
        doc.fields["digest"] = .string(String(repeating: "0", count: 64))
        result.append(try tamper("digest of 64 zeros", "S13", .digest, doc, recompute: false))
        return result
    }

    /// The tree of the stored catalog re-encodes byte for byte and its tree digest is the catalog's digest, so each
    /// tamper differs from the stored bytes only by its edit and its recomputed digest.
    @Test func storedTreeReencodesExactly() throws {
        let catalog: Curriculum = try Self.catalog()
        let stored: Data = try Curriculum.resourceBytes()
        let document: TreeDocument = try Self.tree(stored)
        #expect(try Self.bytes(document) == stored, "the tree copy does not re-encode the stored bytes")
        #expect(try Self.treeDigest(document) == catalog.digest)
        #expect(Self.string(document.fields["digest"]) == catalog.digest)
        #expect(document.entries.count == catalog.entries.count)
    }

    /// SC-R03G2103-007: the 30 tampered copies, each refused with its stated case in S-order (a tamper that breaks
    /// two steps gives the earlier); each recomputed copy carries its own tree digest, each S13 copy does not.
    @Test func tamperedCatalogsAreRefusedInOrder() throws {
        let stored: Data = try Curriculum.resourceBytes()
        let list: [Tamper] = try Self.tampers(stored)
        #expect(list.count == Self.tamperCount)
        var steps: Set<String> = []
        for tampered in list {
            let label: String = "\(tampered.check) \(tampered.label)"
            steps.insert(tampered.check)
            #expect(tampered.data != stored, "\(label) changes nothing")
            let found: Failure? = Self.decodeRefusal(tampered.data)
            #expect(found == tampered.expected, "\(label): \(String(describing: found))")
            #expect(found?.reasonCode == Self.reasonCode, "\(label)")
            if tampered.check != "bytes" {
                let document: TreeDocument = try Self.tree(tampered.data)
                let recomputed: String = try Self.treeDigest(document)
                let own: Bool = Self.string(document.fields["digest"]) == recomputed
                #expect(own == tampered.recomputed, "\(label) digest recomputed \(own)")
            }
        }
        var expectedSteps: Set<String> = ["bytes"]
        for step in 1...13 { expectedSteps.insert("S\(step)") }
        #expect(steps == expectedSteps, "steps \(steps.sorted())")
        // The earlier step wins: a wrong id with a wrong digest is S2, a schema 2 with a wrong digest is S1.
        var both: TreeDocument = try Self.tree(stored)
        both.fields["id"] = .string("phase-gardens")
        both.fields["digest"] = .string(String(repeating: "0", count: 64))
        #expect(Self.decodeRefusal(try Self.bytes(both)) == .resource)
        both = try Self.tree(stored)
        both.fields["schema"] = .int(2)
        both.fields["digest"] = .string(String(repeating: "0", count: 64))
        #expect(Self.decodeRefusal(try Self.bytes(both)) == .schema(2))
        // The untampered stored bytes decode.
        #expect(Self.decodeRefusal(stored) == nil)
    }
}
