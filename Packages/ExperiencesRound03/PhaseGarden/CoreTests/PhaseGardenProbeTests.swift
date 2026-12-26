// PhaseGardenProbeTests — feature R03-G21-03 T-R03G2103-016 (agent H draft; the lead owns it from T-033 on)
// (FR-R03G2103-003, FR-R03G2103-009, FR-R03G2103-010; SC-R03G2103-002, SC-R03G2103-007; plan §Probe lines; research
// D8; analyze A6, A9), modelled on Time-Lock Labyrinth's probe and `writeCurriculum` (R03-G20-03).
//
// `probe(band:)` has two modes, chosen by the environment once per process; neither reads the stored catalog:
//
// - **CI mode** (default; every `probe` and `host-core*` run): one case per band index 0 … 4, attempts 0 … 99. Attempt
//   k of band index b draws from `SeededRandom(seed: derive(0x2103 ^ (b + 1), index: k))` (the model's `probe.py`;
//   prose band b + 1) through the compiler's own `candidate` with an empty seen set; counts only. The mode asserts
//   that the attempts equal accepted plus rejections, that every reason is one of the contract's named reasons, that
//   no guard reason of T-031 appears and that `duplicate` never appears (the seen set is empty), plus the invariants
//   of every accepted level (moves in the shape's range and equal to the Hamming distance from start to target, one
//   solution, locks within the shape, repair rounds within `maxRepairs`). Acceptances are printed, never asserted:
//   band index 4 accepts about 0.5 % (model 5 of 1,000; analyze A9).
// - **Full mode** (`VC_PROBE_FULL=1`; the `probe-full` grounding of T-034): 1,000 attempts per band, the same seeds;
//   band indices 3 and 4 in two attempt ranges of 500 (the lead sums the range lines). Same assertions; a whole-band
//   case must accept at least once. The counts are printed beside the model's grounding row (out.txt :10-14;
//   accepted 248, 437, 123, 43, 5), never asserted.
//
// Every case prints one line (seconds printed, never asserted; `probeListsEveryPromisedField` checks the builder):
//
//   PROBE band <b> mode ci|full part <x>…<y> attempts <a> accepted <n> rejections <reason>=<count>…
//   moves <m>=<count>… rounds <r>=<count>… locks <l>=<count>… runs <counter runs> work-sum <s> work-max <w>
//   seconds <t>
//
// Counter runs are read without a counter in production code: each attempt's draft is re-drawn from the same seed
// (`draft` is the first stage of `candidate`) and, when the draft loop syncs no earlier than the loop length (the
// model's `settle` guard), `earliest(_:horizon:)` is run once more at the draft's sync tick + hold and its `runs` read
// (the model's `COUNTER['runs']`). The re-count is not part of the printed seconds, which time `candidate` alone.
//
// `unfillableBandIsExhausted` (US5 AC2; analyze A6): the standard manifest with band index 0's attempts 1; the authored
// recipes need no attempt, and slot 2's attempt 0 is the model's first draft of band 1, `blocked` (out.txt :150), so
// `compile` throws `exhausted(band: 0, level: 2, rejections: ["blocked": 1])` and returns no catalog.
//
// `writeCurriculum` returns at once unless `VC_WRITE_CURRICULUM=1`. With it (the `resource-write` check, T-036; the
// one case exempt from the 30 s rule, bounded by the run's `timeout 540`) it compiles the standard manifest once
// through `compile(_:onBand:)`, then prints `PROBE compile band <b> seconds <t> attempts <a> runs <r> rejections …`
// per band beside the model's row, `PROBE curriculum-digest <hex>`, `PROBE curriculum-model-digest equal|differ`
// against the model's labelled constant (never a pin), one `PROBE curriculum-line <index> <line>` per entry (0-based,
// catalog order), pg-001's, pg-003's and pg-100's lines beside the model's, the rejection totals beside the model's,
// `PROBE resource-bytes <n>`, and writes the canonical bytes to `Core/Resources/PhaseGardenCurriculum.json` (found from
// `#filePath`, never printed). This is the only way the stored resource is made.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhaseGardenCore

/// One probe case: a band index and the attempt range it covers.
struct GardenProbeCase: Sendable, CustomTestStringConvertible {
    /// Band index 0 … 4 (prose band + 1).
    let band: Int
    /// The first attempt index.
    let first: Int
    /// The last attempt index, inclusive.
    let last: Int
    /// Whether the case covers the band's whole attempt range of the mode.
    let isWhole: Bool

    var testDescription: String { "band \(band) attempts \(first)…\(last)" }
}

@Suite struct PhaseGardenProbeTests {
    typealias Compiler = PhaseGardenCompiler
    typealias Manifest = PhaseGardenCurriculumManifest
    typealias Shape = PhaseGardenBandShape
    typealias Entry = PhaseGardenCurriculumEntry

    /// True under `VC_PROBE_FULL=1`: the 1,000-attempt grounding instead of the 100-attempt CI probe.
    static let isFull: Bool = ProcessInfo.processInfo.environment["VC_PROBE_FULL"] == "1"

    /// True under `VC_WRITE_CURRICULUM=1`: `writeCurriculum` compiles and writes the resource.
    static let isWrite: Bool = ProcessInfo.processInfo.environment["VC_WRITE_CURRICULUM"] == "1"

    /// The attempts per band of the CI mode (research D8).
    static let ciAttempts: Int = 100

    /// The attempts per band of the full mode (research D8).
    static let fullAttempts: Int = 1_000

    /// The attempt range length of a split full-mode band (research D8: two ranges of 500).
    static let splitLength: Int = 500

    /// The band indices whose full-mode case runs in ranges of ``splitLength`` (prose bands 4 and 5). Membership only.
    static let splitBands: Set<Int> = [3, 4]

    /// Every rejection reason the contract names (contract `curriculum.md`, "Rejection reasons").
    static let namedReasons: Set<String> = ["blocked", "ambiguous", "walk", "invalidLevel", "outOfBand", "trivial",
                                            "unsolvable", "undecided", "uncertified", "targetFails", "overBudget",
                                            "noContrast", "unverified", "untaught", "duplicate"]

    /// The guard reasons of T-031, asserted absent: each is excluded by the construction's own argument.
    static let guardReasons: Set<String> = ["walk", "trivial", "unsolvable", "undecided", "uncertified",
                                            "overBudget", "noContrast"]

    /// The fields every `PROBE band` line carries, in order (plan §Probe lines).
    static let promisedFields: [String] = ["PROBE band ", " mode ", " part ", " attempts ", " accepted ",
                                           " rejections ", " moves ", " rounds ", " locks ", " runs ",
                                           " work-sum ", " work-max ", " seconds "]

    /// The fields every `PROBE compile` line carries, in order (plan §Probe lines, the write path).
    static let promisedCompileFields: [String] = ["PROBE compile band ", " seconds ", " attempts ", " runs ",
                                                  " rejections "]

    /// The model's catalog digest (out.txt :164; a labelled model constant, never a pin).
    static let modelDigest: String = "4bc248922103c802465cf96b2d4f0096fdbbe570bed1589a09e9cfbb78033bf9"

    /// The model's digest lines of pg-001, pg-003 (the first generated level) and pg-100 (out.txt :28, :30, :127).
    static let modelLines: [(index: Int, line: String)] = [
        (index: 0, line: "ce378829414245652a33177e8071b4ff2c214befebaf5cb8dee3eadfb73ba082 1 222"),
        (index: 2, line: "93a5c75caf5e417a0b4a2d4a5feecd50bfb6480387420a08119afec3adde3410 1 202"),
        (index: 99, line: "bb497946cb15acab5df6f6cd4bf9333604e2ed1aad634768e4f94484be447919 6 11111121"),
    ]

    /// The model's catalog compilation per band (out.txt :16-20; attempts, counter runs with the model's authored
    /// search included, rejections by reason sorted).
    static let modelCompile: [String] = [
        "attempts 58 runs 1819 rejections ambiguous=20 blocked=19 duplicate=1",
        "attempts 42 runs 15857 rejections ambiguous=13 blocked=6 outOfBand=5",
        "attempts 116 runs 117681 rejections ambiguous=32 blocked=45 outOfBand=21",
        "attempts 363 runs 2530641 rejections ambiguous=128 blocked=163 outOfBand=54",
        "attempts 5341 runs 10397987 rejections ambiguous=1569 blocked=3580 outOfBand=174",
    ]

    /// The model's catalog rejection totals (out.txt :21), reasons sorted.
    static let modelRejections: String = "ambiguous=1762 blocked=3813 duplicate=1 outOfBand=254"

    /// The model's 1,000-attempt grounding row per band index (out.txt :10-14), reasons sorted.
    static let modelFull: [String] = [
        "accepted 248 rejections ambiguous=465 blocked=287 moves 1=158 2=90 rounds 0=11 1=237 runs 20083",
        "accepted 437 rejections ambiguous=246 blocked=125 invalidLevel=23 outOfBand=169 moves 2=406 3=31"
            + " rounds 0=18 1=135 2=284 runs 232997",
        "accepted 123 rejections ambiguous=299 blocked=394 invalidLevel=6 outOfBand=178 moves 3=117 4=6"
            + " rounds 0=4 1=39 2=80 runs 649551",
        "accepted 43 rejections ambiguous=354 blocked=479 invalidLevel=2 outOfBand=122 moves 4=40 5=3"
            + " rounds 0=5 1=15 2=23 runs 2253025",
        "accepted 5 rejections ambiguous=279 blocked=686 outOfBand=30 moves 5=5 rounds 0=2 1=3 runs 1573138",
    ]

    /// The cases of the mode in force.
    static let cases: [GardenProbeCase] = isFull ? fullCases() : ciCases()

    /// CI mode: one case of ``ciAttempts`` attempts per band index.
    static func ciCases() -> [GardenProbeCase] {
        var list: [GardenProbeCase] = []
        for band in 0..<Manifest.bandCount {
            list.append(GardenProbeCase(band: band, first: 0, last: ciAttempts - 1, isWhole: true))
        }
        return list
    }

    /// Full mode: one case of ``fullAttempts`` attempts per band, a band of ``splitBands`` in ranges of
    /// ``splitLength``.
    static func fullCases() -> [GardenProbeCase] {
        var list: [GardenProbeCase] = []
        for band in 0..<Manifest.bandCount {
            if splitBands.contains(band) {
                var first: Int = 0
                while first < fullAttempts {
                    let last: Int = min(first + splitLength, fullAttempts) - 1
                    list.append(GardenProbeCase(band: band, first: first, last: last, isWhole: false))
                    first += splitLength
                }
            } else {
                list.append(GardenProbeCase(band: band, first: 0, last: fullAttempts - 1, isWhole: true))
            }
        }
        return list
    }

    /// The probe seed of attempt `attempt` of band index `band`: `derive(0x2103 ^ (band + 1), index: attempt)`.
    static func probeSeed(band: Int, attempt: Int) -> UInt64 {
        SeedDerivation.derive(Compiler.probeSeedBase ^ UInt64(band + 1), index: UInt64(attempt))
    }

    /// The output path of the write switch: `Core/Resources/<resourceName>.json` beside this test directory.
    static func resourcePath() -> String {
        let tests: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let resource: URL = tests.deletingLastPathComponent().appendingPathComponent("Core")
            .appendingPathComponent("Resources")
            .appendingPathComponent(PhaseGardenCurriculum.resourceName + ".json")
        return resource.path
    }

    // MARK: Figures

    /// The counters of one probe case.
    struct Tally {
        /// Candidate attempts made.
        var attempts: Int = 0
        /// Rejections by reason.
        var rejections: [String: Int] = [:]
        /// Move counts of the accepted levels.
        var moves: [Int] = []
        /// Repair rounds of the accepted levels.
        var rounds: [Int] = []
        /// Locked slots of the accepted levels.
        var locks: [Int] = []
        /// Counter runs of every attempt (re-counted; see the header).
        var runs: Int = 0
        /// Solver work of the accepted levels.
        var works: [Int] = []
        /// Time spent in `candidate`.
        var time: Duration = .zero
    }

    /// Seconds of `duration` with two decimals. Exact to the format; cost O(1).
    static func seconds(_ duration: Duration) -> String {
        let value: Double = Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
        return String(format: "%.2f", value)
    }

    /// "<key>=<count>" pairs, keys sorted, space separated; "none" when empty.
    static func pairs(_ counts: [String: Int]) -> String {
        var parts: [String] = []
        for key in counts.keys.sorted() { parts.append("\(key)=\(counts[key] ?? 0)") }
        return parts.isEmpty ? "none" : parts.joined(separator: " ")
    }

    /// "<value>=<count>" pairs of a list, values ascending; "none" when empty.
    static func pairs(_ values: [Int]) -> String {
        var counts: [Int: Int] = [:]
        for item in values { counts[item, default: 0] += 1 }
        var parts: [String] = []
        for key in counts.keys.sorted() { parts.append("\(key)=\(counts[key] ?? 0)") }
        return parts.isEmpty ? "none" : parts.joined(separator: " ")
    }

    /// The sum of the counts.
    static func total(_ counts: [String: Int]) -> Int {
        var sum: Int = 0
        for count in counts.values { sum += count }
        return sum
    }

    /// The `PROBE band` line of one case (every promised field; ``promisedFields``).
    static func line(_ probe: GardenProbeCase, mode: String, tally: Tally) -> String {
        var sum: Int = 0
        for work in tally.works { sum += work }
        return "PROBE band \(probe.band) mode \(mode) part \(probe.first)…\(probe.last) attempts \(tally.attempts)"
            + " accepted \(tally.moves.count) rejections \(pairs(tally.rejections)) moves \(pairs(tally.moves))"
            + " rounds \(pairs(tally.rounds)) locks \(pairs(tally.locks)) runs \(tally.runs)"
            + " work-sum \(sum) work-max \(tally.works.max() ?? 0) seconds \(seconds(tally.time))"
    }

    /// The `PROBE compile` line of one band of the write path (every promised field; ``promisedCompileFields``).
    static func compileLine(band: Int, time: Duration, attempts: Int, runs: Int, rejections: [String: Int]) -> String {
        "PROBE compile band \(band) seconds \(seconds(time)) attempts \(attempts) runs \(runs)"
            + " rejections \(pairs(rejections))"
    }

    /// The counter runs of the attempt drawing from `seed`: the draft re-drawn and, when its loop syncs no earlier
    /// than the loop length, one `earliest` at the draft's sync tick + hold (the model's `settle`). A draft refused
    /// `blocked` or a draft loop syncing early makes no counter run. Deterministic; cost one draft and one counter.
    static func counterRuns(_ shape: Shape, seed: UInt64) -> Int {
        var random: SeededRandom = SeededRandom(seed: seed)
        switch Compiler.draft(shape, random: &random) {
        case .failure:
            return 0
        case .success(let drafted):
            if drafted.syncTick < drafted.sketch.loop { return 0 }
            let found: Compiler.EarliestSync? = Compiler.earliest(drafted,
                                                                   horizon: drafted.syncTick + drafted.sketch.hold)
            return found?.runs ?? 0
        }
    }

    /// The number of slots where `start` and `target` differ.
    static func hamming(_ start: [Int], _ target: [Int]) -> Int {
        var distance: Int = 0
        for slot in 0..<min(start.count, target.count) where start[slot] != target[slot] { distance += 1 }
        return distance + abs(start.count - target.count)
    }

    // MARK: The probe

    /// Attempts `probe.first … probe.last` of the band through `candidate`, no seen set, counts and invariants.
    static func probeAttempts(_ probe: GardenProbeCase, tally: inout Tally) {
        let shape: Shape = Manifest.standard.shapes[probe.band]
        for attempt in probe.first...probe.last {
            let seed: UInt64 = probeSeed(band: probe.band, attempt: attempt)
            var random: SeededRandom = SeededRandom(seed: seed)
            let start: ContinuousClock.Instant = ContinuousClock.now
            let result: Result<CurriculumCandidate<Compiler.Accepted>, CurriculumRejection> =
                Compiler.candidate(shape, band: probe.band, random: &random, seen: [])
            tally.time += ContinuousClock.now - start
            tally.attempts += 1
            tally.runs += counterRuns(shape, seed: seed)
            switch result {
            case .failure(let rejection):
                let reason: String = rejection.reason
                tally.rejections[reason, default: 0] += 1
                #expect(namedReasons.contains(reason),
                        "band \(probe.band) attempt \(attempt): reason \(reason) is not a named reason")
                #expect(!guardReasons.contains(reason),
                        "band \(probe.band) attempt \(attempt): guard reason \(reason) appeared")
                #expect(reason != "duplicate", "band \(probe.band) attempt \(attempt): duplicate with no seen set")
            case .success(let found):
                let accepted: Compiler.Accepted = found.value
                let moves: Int = accepted.witness.moves.count
                let label: String = "band \(probe.band) attempt \(attempt)"
                tally.moves.append(moves)
                tally.rounds.append(accepted.repairs)
                tally.locks.append(accepted.level.locked.count)
                tally.works.append(accepted.witness.work)
                #expect(shape.moves.contains(moves), "\(label): moves \(moves) outside \(shape.moves)")
                #expect(moves == hamming(accepted.level.gusts, accepted.witness.target.values),
                        "\(label): moves \(moves) differ from the start's distance to the target")
                #expect(accepted.witness.solutionCount == 1, "\(label): not unique")
                #expect(accepted.level.locked.count <= shape.mostLocked, "\(label): too many locks")
                #expect(accepted.repairs <= Compiler.maxRepairs, "\(label): repair rounds above the bound")
            }
        }
    }

    // MARK: Tests

    @Test(arguments: PhaseGardenProbeTests.cases)
    func probe(band probe: GardenProbeCase) {
        var tally: Tally = Tally()
        Self.probeAttempts(probe, tally: &tally)
        print(Self.line(probe, mode: Self.isFull ? "full" : "ci", tally: tally))
        if Self.isFull && probe.first == 0 {
            print("PROBE band \(probe.band) model \(Self.modelFull[probe.band])")
        }
        let expected: Int = probe.last - probe.first + 1
        #expect(tally.attempts == expected, "band \(probe.band): \(tally.attempts) attempts of \(expected)")
        #expect(tally.attempts == tally.moves.count + Self.total(tally.rejections),
                "band \(probe.band): attempts differ from accepted plus rejections")
        if Self.isFull && probe.isWhole {
            #expect(!tally.moves.isEmpty, "band \(probe.band): no candidate accepted in \(tally.attempts) attempts")
        }
    }

    @Test func probeListsEveryPromisedField() {
        let probe: GardenProbeCase = GardenProbeCase(band: 0, first: 0, last: 99, isWhole: true)
        var lines: [(label: String, text: String, fields: [String])] = []
        for mode in ["ci", "full"] {
            lines.append((label: "mode \(mode)", text: Self.line(probe, mode: mode, tally: Tally()),
                          fields: Self.promisedFields))
        }
        let compile: String = Self.compileLine(band: 0, time: .zero, attempts: 0, runs: 0, rejections: [:])
        lines.append((label: "compile", text: compile, fields: Self.promisedCompileFields))
        for item in lines {
            var from: String.Index = item.text.startIndex
            for field in item.fields {
                let found: Range<String.Index>? = item.text.range(of: field, range: from..<item.text.endIndex)
                #expect(found != nil, "\(item.label): field \"\(field)\" missing or out of order in \(item.text)")
                if let found { from = found.upperBound }
            }
        }
    }

    @Test func unfillableBandIsExhausted() {
        let standard: Manifest = Manifest.standard
        var shapes: [Shape] = standard.shapes
        let first: Shape = shapes[0]
        #expect(first.attempts > 1, "the standard band index 0 already has a single attempt")
        shapes[0] = Shape(name: first.name, flowers: first.flowers, loop: first.loop, periods: first.periods,
                          mostStamina: first.mostStamina, links: first.links, hold: first.hold, sync: first.sync,
                          cap: first.cap, prelocked: first.prelocked, mostLocked: first.mostLocked, walk: first.walk,
                          moves: first.moves, slack: first.slack, attempts: 1, ideas: first.ideas)
        let made: Result<Manifest, PhaseGardenCurriculumError> = Result { () throws(PhaseGardenCurriculumError) in
            try Manifest(id: standard.id, seed: standard.seed, shapes: shapes, authored: standard.authored)
        }
        guard case .success(let manifest) = made else {
            Issue.record("the one-attempt manifest is refused: \(made)")
            return
        }
        #expect(manifest.shapes[0].attempts == 1)
        for band in 1..<Manifest.bandCount { #expect(manifest.shapes[band] == standard.shapes[band]) }
        #expect(manifest.authored == standard.authored)
        let expected: PhaseGardenCurriculumError = .exhausted(band: 0, level: 2, rejections: ["blocked": 1])
        let compiled: Result<PhaseGardenCurriculum, PhaseGardenCurriculumError> = Result {
            () throws(PhaseGardenCurriculumError) in
            try Compiler.compile(manifest)
        }
        switch compiled {
        case .success(let catalog):
            Issue.record("an unfillable band returned a catalog of \(catalog.entries.count) entries")
        case .failure(let error):
            #expect(error == expected, "unfillable band refused with \(error)")
        }
    }

    @Test func writeCurriculum() throws {
        guard Self.isWrite else { return }
        let manifest: Manifest = Manifest.standard
        let generated: Int = Manifest.perBand - Manifest.authoredPerBand
        let start: ContinuousClock.Instant = ContinuousClock.now
        var bandStart: ContinuousClock.Instant = start
        var bandTimes: [Duration] = []
        var bandRejections: [[String: Int]] = []
        let fresh: PhaseGardenCurriculum = try Compiler.compile(
            manifest,
            onBand: { (band: Int, rejections: [String: Int]) -> Void in
                let now: ContinuousClock.Instant = ContinuousClock.now
                bandTimes.append(now - bandStart)
                bandRejections.append(rejections)
                bandStart = now
            })
        print("PROBE compile seconds \(Self.seconds(ContinuousClock.now - start)) entries \(fresh.entries.count)")
        for band in 0..<min(bandTimes.count, Manifest.bandCount) {
            let shape: Shape = manifest.shapes[band]
            var runs: Int = 0
            for entry in fresh.entries where entry.band == band {
                if entry.authored {
                    let ordinal: Int = Manifest.authoredPerBand * band + entry.slot
                    let recipeSeed: UInt64 = SeedDerivation.derive(manifest.seed,
                                                                   index: Compiler.authoredSeedBase + UInt64(ordinal))
                    let seed: UInt64 = SeedDerivation.derive(recipeSeed, index: UInt64(entry.attempt))
                    runs += Self.counterRuns(shape, seed: seed)
                } else {
                    let index: Int = band * Manifest.perBand + entry.slot
                    let levelSeed: UInt64 = SeedDerivation.derive(manifest.seed, index: UInt64(index))
                    for attempt in 0...entry.attempt {
                        runs += Self.counterRuns(shape,
                                                 seed: SeedDerivation.derive(levelSeed, index: UInt64(attempt)))
                    }
                }
            }
            let rejections: [String: Int] = bandRejections[band]
            let model: String = band < Self.modelCompile.count ? Self.modelCompile[band] : "none"
            print(Self.compileLine(band: band, time: bandTimes[band], attempts: generated + Self.total(rejections),
                                   runs: runs, rejections: rejections) + " model [\(model)]")
        }
        let digest: String = fresh.digest
        print("PROBE curriculum-digest \(digest)")
        print("PROBE curriculum-model-digest \(digest == Self.modelDigest ? "equal" : "differ")"
              + " model \(Self.modelDigest)")
        var lines: [String] = []
        for index in 0..<fresh.entries.count {
            let line: String = PhaseGardenCurriculum.digestLine(fresh.entries[index])
            lines.append(line)
            print("PROBE curriculum-line \(index) \(line)")
        }
        for model in Self.modelLines where model.index < lines.count {
            let name: String = CurriculumText.levelID(prefix: PhaseGardenCurriculum.idPrefix, index: model.index)
            print("PROBE curriculum-model \(name) \(lines[model.index] == model.line ? "equal" : "differ")"
                  + " model \(model.line)")
        }
        print("PROBE curriculum-rejections \(Self.pairs(fresh.rejections)) model \(Self.modelRejections)")
        let data: Data = fresh.encoded()
        print("PROBE resource-bytes \(data.count)")
        try data.write(to: URL(fileURLWithPath: Self.resourcePath()))
        #expect(fresh.entries.count == Manifest.bandCount * Manifest.perBand)
    }
}
