// TimeLockLabyrinthProbeTests — feature R03-G20-03 T-R03G2003-015 (agent H draft; the lead owns it from T-031 on)
// (FR-R03G2003-002, FR-R03G2003-003, FR-R03G2003-009, FR-R03G2003-010; SC-R03G2003-002; plan §Probe lines; research
// D8, §Tuning; analyze A7), modelled on Pendulum Timeglass's probe and `writeCurriculum` (R03-G19-03).
//
// `probeBand(probe:)` has two modes, chosen by the environment once per process:
//
// - **CI mode** (default; every `probe` and `host-core*` run): bands 0 … 3 one case each, band 4 in two cases of 2
//   slots. Each case compiles its band's generated positions 2 … 5 one at a time through
//   `TimeLockLabyrinthCompiler.compileSlot` with the seen set of the band's stored slots before it (the authored
//   entries and the generated entries of earlier positions, `seenKeys(of:)`; never the band's whole stored set, which
//   holds the slot's own key), moves the result to its stored index with `placed(_:manifest:index:)` and requires it
//   to equal the stored entry (`TimeLockLabyrinthCurriculumTests.stored`, decoded once per process). This is the only
//   assertion of the mode. Rejections by reason are not visible through `compileSlot`; the line prints their total
//   (`rejections total=<n>`, the sum of the accepted attempt indices: each slot's attempt index is its own rejection
//   count). The certificate maximum comes from one solve of each compiled level.
// - **Full mode** (`VC_PROBE_FULL=1`; the `probe-full` grounding of T-033): 1,000 attempts per band, attempt k of band
//   index b from `SeededRandom(seed: derive(0x2003 ^ b, index: k))`, through the compiler's own `candidate` with an
//   empty seen set (so `duplicate` is never met); counts only, and the stored catalog is never read (analyze A7: this
//   mode runs before the resource exists). A band listed in `splitBands` runs in attempt ranges of 250 (same seeds;
//   the lead sums the range lines). The mode asserts only that every reason met is one of the construction's own
//   (`ambiguous`, `blocked`, `outOfBand`, `invalidLevel`) and that a whole-band case accepts at least once; the counts
//   are printed beside the model's grounding row (spec "Grounding"; accepted 143, 38, 93, 36 and 18), never asserted.
//
// Every case prints one line (seconds printed, never asserted; `probeListsEveryPromisedField` checks the builder):
//
//   PROBE band <b> mode ci|full part <x>…<y> attempts <a> accepted <n> rejections <reason>=<count>…
//   moves <m>=<count>… rounds <r>=<count>… kinds catcher=<c> lock=<l> work-sum <s> work-max <w> cert-max <e>
//   seconds <t>
//
// `part` names the case's slot positions (CI) or attempt range (full). The repair kinds are read without a counter in
// production code: the accepted attempt's draft is re-drawn from the same seed (`draft` is the first stage of
// `candidate`), and the accepted recipe's extra sentinels are catcher rounds and its extra locked gates lock rounds.
//
// `writeCurriculum` returns at once unless `VC_WRITE_CURRICULUM=1`. With it (the `resource-write` check, T-035; the
// one case exempt from the 30 s rule, bounded by the run's `timeout 540`) it compiles the standard manifest once
// through `compile(_:onBand:)`, printing `PROBE compile band <b> seconds <t> attempts <a> rejections …` per band; then
// `PROBE curriculum-digest <hex>`, `PROBE curriculum-model-digest equal|differ` against the model's labelled constant
// (never a pin), one `PROBE curriculum-line <index> <line>` per entry (0-based, catalog order), tl-001's, tl-003's and
// tl-100's lines beside the model's, the rejection totals beside the model's, `PROBE resource-bytes <n>`, and writes
// the canonical bytes to `Core/Resources/TimeLockLabyrinthCurriculum.json` (found from `#filePath`). This is the only
// way the stored resource is made.

import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import TimeLockLabyrinthCore

/// One probe case: a band and the slot positions (CI mode) or the attempt range (full mode) it covers.
struct ProbeCase: Sendable, CustomTestStringConvertible {
    /// Band index 0 … 4.
    let band: Int
    /// The first slot position (CI) or attempt index (full).
    let first: Int
    /// The last slot position (CI) or attempt index (full), inclusive.
    let last: Int
    /// Whether the case covers the band's whole full-mode attempt range.
    let isWhole: Bool

    var testDescription: String {
        let unit: String = TimeLockLabyrinthProbeTests.isFull ? "attempts" : "slots"
        return "band \(band) \(unit) \(first)…\(last)"
    }
}

@Suite struct TimeLockLabyrinthProbeTests {
    typealias Compiler = TimeLockLabyrinthCompiler
    typealias Manifest = LabyrinthCurriculumManifest
    typealias Entry = LabyrinthCurriculumEntry

    /// True under `VC_PROBE_FULL=1`: the 1,000-attempt grounding instead of the CI slot comparison.
    static let isFull: Bool = ProcessInfo.processInfo.environment["VC_PROBE_FULL"] == "1"

    /// True under `VC_WRITE_CURRICULUM=1`: `writeCurriculum` compiles and writes the resource.
    static let isWrite: Bool = ProcessInfo.processInfo.environment["VC_WRITE_CURRICULUM"] == "1"

    /// The attempts per band of the full mode.
    static let fullAttempts: Int = 1_000

    /// The attempt range length of a split full-mode band.
    static let splitLength: Int = 250

    /// The bands whose full-mode case runs in attempt ranges of ``splitLength`` (model band 5: 4.76 s of the 5,000
    /// attempts' 6.6 s; the Swift factor is measured at `probe-full`). Membership only.
    static let splitBands: Set<Int> = [4]

    /// The generated slot positions the CI mode compiles per band.
    static let ciPositions: ClosedRange<Int> = 2...5

    /// The base of the probe seeds: attempt k of band index b draws from `derive(0x2003 ^ b, index: k)`.
    static let probeSeedBase: UInt64 = 0x2003

    /// The reasons the construction itself produces (spec "Grounding"); any other reason is a guard or a fault.
    static let constructionReasons: Set<String> = ["ambiguous", "blocked", "outOfBand", "invalidLevel"]

    /// The fields every `PROBE band` line carries, in order (plan §Probe lines).
    static let promisedFields: [String] = ["PROBE band ", " mode ", " part ", " attempts ", " accepted ",
                                           " rejections ", " moves ", " rounds ", " kinds ", "catcher=", " lock=",
                                           " work-sum ", " work-max ", " cert-max ", " seconds "]

    /// The model's catalog digest (spec Q9; a labelled model constant, never a pin).
    static let modelDigest: String = "1923e77fed8cc8b13b18881d0f712b0bb7f80a44ebbc16be9da8e65ce551d4f1"

    /// The model's digest lines of tl-001, tl-003 (the first generated level) and tl-100 (`digest-lines.txt`).
    static let modelLines: [(index: Int, line: String)] = [
        (index: 0, line: "0422f38c7a902058e8b417180c3e021abfb98231d6c2393988ce69485bb0fced 2 010"),
        (index: 2, line: "526f169a8ec23734b1a8223aa3adc3b1f6aaa7812d299c523ebdaf74e25689b9 1 10"),
        (index: 99, line: "d36aa1a6af8cd49f2f25c0caa27cf4a6f977a876edbe8473b9205a9e235b98f9 9 00001|00001|00010|00011"),
    ]

    /// The model's full compilation per band (`catalog.py`; attempts, rejections by reason sorted, seconds).
    static let modelCompile: [String] = [
        "attempts 111 rejections ambiguous=92 duplicate=1 seconds 0.02",
        "attempts 488 rejections ambiguous=413 blocked=47 invalidLevel=2 outOfBand=8 seconds 0.13",
        "attempts 163 rejections ambiguous=136 outOfBand=9 seconds 0.13",
        "attempts 599 rejections ambiguous=384 blocked=136 invalidLevel=3 outOfBand=58 seconds 0.60",
        "attempts 1220 rejections ambiguous=844 blocked=293 invalidLevel=1 outOfBand=64 seconds 7.19",
    ]

    /// The model's catalog rejection totals (spec "Grounding"), reasons sorted.
    static let modelRejections: String = "ambiguous=1869 blocked=476 duplicate=1 invalidLevel=6 outOfBand=139"

    /// The model's 1,000-attempt grounding row per band (spec "Grounding", `out.txt`), reasons sorted.
    static let modelFull: [String] = [
        "accepted 143 rejections ambiguous=857 moves 1=65 2=78 rounds 0=143 seconds 0.16",
        "accepted 38 rejections ambiguous=823 blocked=122 invalidLevel=9 outOfBand=8 moves 2=29 3=9 rounds 0=38"
            + " seconds 0.19",
        "accepted 93 rejections ambiguous=816 invalidLevel=7 outOfBand=84 moves 3=80 4=13 rounds 0=5 1=88"
            + " seconds 0.61",
        "accepted 36 rejections ambiguous=661 blocked=202 invalidLevel=5 outOfBand=96 moves 4=26 5=6 6=4"
            + " rounds 0=12 1=20 2=4 seconds 0.92",
        "accepted 18 rejections ambiguous=715 blocked=214 invalidLevel=1 outOfBand=52 moves 6=10 7=7 8=1"
            + " rounds 0=1 1=8 2=8 3=1 seconds 4.76",
    ]

    /// The cases of the mode in force.
    static let cases: [ProbeCase] = isFull ? fullCases() : ciCases()

    /// CI mode: bands 0 … 3 with positions 2 … 5, band 4 in two cases of 2 positions.
    static func ciCases() -> [ProbeCase] {
        var list: [ProbeCase] = []
        for band in 0..<Manifest.bandCount {
            if band == Manifest.bandCount - 1 {
                list.append(ProbeCase(band: band, first: 2, last: 3, isWhole: false))
                list.append(ProbeCase(band: band, first: 4, last: 5, isWhole: false))
            } else {
                list.append(ProbeCase(band: band, first: ciPositions.lowerBound, last: ciPositions.upperBound,
                                      isWhole: true))
            }
        }
        return list
    }

    /// Full mode: one case of 1,000 attempts per band, a band of ``splitBands`` in ranges of ``splitLength``.
    static func fullCases() -> [ProbeCase] {
        var list: [ProbeCase] = []
        for band in 0..<Manifest.bandCount {
            if splitBands.contains(band) {
                var first: Int = 0
                while first < fullAttempts {
                    let last: Int = min(first + splitLength, fullAttempts) - 1
                    list.append(ProbeCase(band: band, first: first, last: last, isWhole: false))
                    first += splitLength
                }
            } else {
                list.append(ProbeCase(band: band, first: 0, last: fullAttempts - 1, isWhole: true))
            }
        }
        return list
    }

    /// The output path of the write switch: `Core/Resources/<resourceName>.json` beside this test directory.
    static func resourcePath() -> String {
        let tests: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let resource: URL = tests.deletingLastPathComponent().appendingPathComponent("Core")
            .appendingPathComponent("Resources")
            .appendingPathComponent(TimeLockLabyrinthCurriculum.resourceName + ".json")
        return resource.path
    }

    /// The stored catalog, decoded once per process by the curriculum tests (frozen name `stored`).
    static func storedCatalog() throws -> TimeLockLabyrinthCurriculum {
        try TimeLockLabyrinthCurriculumTests.stored.get()
    }

    // MARK: Figures

    /// The counters of one probe case.
    struct Tally {
        /// Candidate attempts made (CI: the accepted attempt indices + 1, summed).
        var attempts: Int = 0
        /// Rejections by reason (full mode).
        var rejections: [String: Int] = [:]
        /// The rejection total (CI mode: the accepted attempt indices, summed).
        var rejectedTotal: Int = 0
        /// Move counts of the accepted levels.
        var moves: [Int] = []
        /// Repair rounds of the accepted levels.
        var rounds: [Int] = []
        /// Catcher rounds over the accepted levels.
        var catchers: Int = 0
        /// Lock rounds over the accepted levels.
        var locks: Int = 0
        /// Solver work of the accepted levels.
        var works: [Int] = []
        /// The largest certificate (entries) of an accepted level.
        var certificateMax: Int = 0
        /// Time spent compiling (CI: `compileSlot`; full: `candidate`).
        var time: Duration = .zero
    }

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

    /// The `PROBE band` line of one case (every promised field; ``promisedFields``).
    static func line(_ probe: ProbeCase, mode: String, tally: Tally) -> String {
        let rejected: String = mode == "ci" ? "total=\(tally.rejectedTotal)" : pairs(tally.rejections)
        var sum: Int = 0
        for work in tally.works { sum += work }
        return "PROBE band \(probe.band) mode \(mode) part \(probe.first)…\(probe.last) attempts \(tally.attempts)"
            + " accepted \(tally.moves.count) rejections \(rejected) moves \(pairs(tally.moves))"
            + " rounds \(pairs(tally.rounds)) kinds catcher=\(tally.catchers) lock=\(tally.locks)"
            + " work-sum \(sum) work-max \(tally.works.max() ?? 0) cert-max \(tally.certificateMax)"
            + " seconds \(seconds(tally.time))"
    }

    /// Adds the repair kinds of an accepted `recipe` whose attempt drew from `seed`: its draft is re-drawn (the
    /// first stage of `candidate`), extra sentinels are catcher rounds, extra locked gates lock rounds.
    static func countKinds(_ recipe: LabyrinthRecipe, shape: LabyrinthBandShape, seed: UInt64, tally: inout Tally) {
        var random: SeededRandom = SeededRandom(seed: seed)
        switch Compiler.draft(shape, random: &random) {
        case .success(let drafted):
            tally.catchers += recipe.sentinelPivots.count - drafted.sentinelPivots.count
            tally.locks += recipe.locked.count - drafted.locked.count
        case .failure(let rejection):
            Issue.record("the accepted attempt's draft is refused: \(rejection.reason)")
        }
    }

    // MARK: Modes

    /// CI mode: positions `probe.first … probe.last` of the band through `compileSlot`, each equal to its stored entry.
    static func probeSlots(_ probe: ProbeCase, tally: inout Tally) throws {
        let manifest: Manifest = Manifest.standard
        let shape: LabyrinthBandShape = manifest.shapes[probe.band]
        let catalog: TimeLockLabyrinthCurriculum = try storedCatalog()
        var band: [Entry] = []
        for entry in catalog.entries where entry.band == probe.band { band.append(entry) }
        for position in probe.first...probe.last {
            var target: Entry? = nil
            var seen: Set<String> = []
            var earlier: Int = 0
            for entry in band {
                if entry.authored || entry.slot < position {
                    earlier += 1
                    for key in Compiler.seenKeys(of: entry) { seen.insert(key) }
                }
                if !entry.authored && entry.slot == position { target = entry }
            }
            let expected: Entry = try #require(target, "band \(probe.band) has no stored slot \(position)")
            #expect(earlier == position, "band \(probe.band) slot \(position) follows \(earlier) levels")
            let start: ContinuousClock.Instant = ContinuousClock.now
            let fresh: Entry = try Compiler.compileSlot(manifest, band: probe.band, slot: position, seen: seen)
            tally.time += ContinuousClock.now - start
            let placed: Entry = try Compiler.placed(fresh, manifest: manifest, index: expected.index)
            #expect(placed == expected, "band \(probe.band) slot \(position) differs from its stored entry")
            if placed != expected {
                print("PROBE band \(probe.band) slot \(position) mismatch fresh \(placed.level.fingerprint)"
                      + " stored \(expected.level.fingerprint)")
            }
            tally.attempts += fresh.attempt + 1
            tally.rejectedTotal += fresh.attempt
            tally.moves.append(fresh.moveCount)
            tally.rounds.append(fresh.repairs)
            tally.works.append(fresh.work)
            let index: Int = probe.band * Manifest.perBand + position
            let levelSeed: UInt64 = SeedDerivation.derive(manifest.seed, index: UInt64(index))
            countKinds(Compiler.recipe(of: fresh), shape: shape,
                       seed: SeedDerivation.derive(levelSeed, index: UInt64(fresh.attempt)), tally: &tally)
            do {
                if case .solved(let witness) = try TimeLockLabyrinthSolver.solve(fresh.level) {
                    tally.certificateMax = max(tally.certificateMax, witness.certificate?.entries.count ?? 0)
                    if witness.work != fresh.work {
                        print("PROBE band \(probe.band) slot \(position) work solve \(witness.work)"
                              + " entry \(fresh.work)")
                    }
                }
            } catch {
                print("PROBE band \(probe.band) slot \(position) solve error \(error)")
            }
        }
    }

    /// Full mode: attempts `probe.first … probe.last` of the band through `candidate`, no seen set, counts only.
    static func probeAttempts(_ probe: ProbeCase, tally: inout Tally) {
        let shape: LabyrinthBandShape = Manifest.standard.shapes[probe.band]
        for attempt in probe.first...probe.last {
            let seed: UInt64 = SeedDerivation.derive(probeSeedBase ^ UInt64(probe.band), index: UInt64(attempt))
            var random: SeededRandom = SeededRandom(seed: seed)
            let start: ContinuousClock.Instant = ContinuousClock.now
            let result: Result<CurriculumCandidate<Compiler.Accepted>, CurriculumRejection> =
                Compiler.candidate(shape, band: probe.band, random: &random, seen: [])
            tally.time += ContinuousClock.now - start
            tally.attempts += 1
            switch result {
            case .failure(let rejection):
                tally.rejections[rejection.reason, default: 0] += 1
                #expect(constructionReasons.contains(rejection.reason),
                        "band \(probe.band) attempt \(attempt): reason \(rejection.reason) is a guard")
            case .success(let found):
                let accepted: Compiler.Accepted = found.value
                tally.moves.append(accepted.witness.moves.count)
                tally.rounds.append(accepted.repairs)
                tally.works.append(accepted.witness.work)
                tally.certificateMax = max(tally.certificateMax, accepted.witness.certificate?.entries.count ?? 0)
                countKinds(accepted.recipe, shape: shape, seed: seed, tally: &tally)
            }
        }
    }

    // MARK: Tests

    @Test(arguments: TimeLockLabyrinthProbeTests.cases)
    func probeBand(probe: ProbeCase) throws {
        var tally: Tally = Tally()
        if Self.isFull {
            Self.probeAttempts(probe, tally: &tally)
        } else {
            try Self.probeSlots(probe, tally: &tally)
        }
        print(Self.line(probe, mode: Self.isFull ? "full" : "ci", tally: tally))
        if Self.isFull && (probe.isWhole || probe.first == 0) {
            print("PROBE band \(probe.band) model \(Self.modelFull[probe.band])")
        }
        if Self.isFull && probe.isWhole {
            #expect(!tally.moves.isEmpty, "band \(probe.band): no candidate accepted in \(tally.attempts) attempts")
        }
    }

    @Test func probeListsEveryPromisedField() {
        let probe: ProbeCase = ProbeCase(band: 0, first: 2, last: 5, isWhole: true)
        for mode in ["ci", "full"] {
            let text: String = Self.line(probe, mode: mode, tally: Tally())
            var from: String.Index = text.startIndex
            for field in Self.promisedFields {
                let found: Range<String.Index>? = text.range(of: field, range: from..<text.endIndex)
                #expect(found != nil, "mode \(mode): field \"\(field)\" missing or out of order in \(text)")
                if let found { from = found.upperBound }
            }
        }
    }

    @Test func writeCurriculum() throws {
        guard Self.isWrite else { return }
        let manifest: Manifest = Manifest.standard
        let generated: Int = Manifest.perBand - Manifest.authoredPerBand
        let start: ContinuousClock.Instant = ContinuousClock.now
        var bandStart: ContinuousClock.Instant = start
        let fresh: TimeLockLabyrinthCurriculum = try Compiler.compile(
            manifest,
            onBand: { (band: Int, rejections: [String: Int]) -> Void in
                let now: ContinuousClock.Instant = ContinuousClock.now
                var rejected: Int = 0
                for count in rejections.values { rejected += count }
                let model: String = band < Self.modelCompile.count ? Self.modelCompile[band] : "none"
                print("PROBE compile band \(band) seconds \(Self.seconds(now - bandStart))"
                      + " attempts \(generated + rejected) rejections \(Self.pairs(rejections)) model [\(model)]")
                bandStart = now
            })
        print("PROBE compile seconds \(Self.seconds(ContinuousClock.now - start)) entries \(fresh.entries.count)")
        let digest: String = fresh.digest
        print("PROBE curriculum-digest \(digest)")
        print("PROBE curriculum-model-digest \(digest == Self.modelDigest ? "equal" : "differ")"
              + " model \(Self.modelDigest)")
        var lines: [String] = []
        for index in 0..<fresh.entries.count {
            let line: String = TimeLockLabyrinthCurriculum.digestLine(fresh.entries[index])
            lines.append(line)
            print("PROBE curriculum-line \(index) \(line)")
        }
        for model in Self.modelLines where model.index < lines.count {
            let name: String = CurriculumText.levelID(prefix: TimeLockLabyrinthCurriculum.idPrefix,
                                                      index: model.index)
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
