// SurfaceSonataLevelTests — feature R03-G14-01 T-R03G1401-008 (FR-R03G1401-001 … 004; SC-R03G1401-001, 002;
// data-model.md). The level ranges, the ten fixed levels of `SonataFixtures` (1 … 4 patches, 1 … 3 turnable, 1 … 4
// beads, wrapping cradles) that round-trip byte for byte with pinned fingerprints, the canonical stored form (sorted
// keys, no whitespace, one LF), the derived turnable patches, start setting, setting counts and cradle membership, at
// least one refusal per `r3-g14.*` reason code in the validation order of data-model.md, the accepted edges and the
// decode refusals for unreadable, newer-version, mistyped and non-canonical bytes.
//
// Predictions of the independent model (outside the repository, 2026-12-22): the fixture's turnable patches 0, 1 and
// its 2,304 settings (48 for each counterexample); the fingerprints are the SHA-256 of the canonical bytes, predicted
// for the ten levels in order: 086f87bc…aa8bef0, 718f0705…dee1239e, 6b59eadb…79fd84a6, 4375eb7e…d4fc2b7d,
// 52b4556a…9bd25e84, f8aac85e…70c7fbce, a98ff409…3391da28, dcdbe9b2…a5f7ed (beads4), 88faece8…03c46d (wide),
// 02414e6c…a8180776f (trio) — the lead compares the printed values with the full predictions.
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed value and fails; the lead pins the value after
// two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SurfaceSonataCore

@Suite struct SurfaceSonataLevelTests {
    typealias Level = SurfaceSonataLevel
    typealias E = SurfaceSonataError
    typealias F = SonataFixtures

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned fingerprints of ``SonataFixtures/fixtures()``, in order. "RECORD" until the lead pins the values
    /// printed by two agreeing host runs; a "RECORD" pin fails.
    static let pinnedFingerprints: [String] = [
        "086f87bc9faacfb4c5c515e26f4d094123c6bd485416a705e4320e879aa8bef0", // r03-g14-fx-small
        "718f070595022051262336441506accf628964d9ff6514a296e41d45dee1239e", // r03-g14-cx-teeter
        "6b59eadbb35770a5726d513ec56672bd37a6b7c7d0c528854497e44179fd84a6", // r03-g14-cx-clash
        "4375eb7e8c2c637c220ffc16106ad91b4c655875c982b69787b7d283d4fc2b7d", // r03-g14-cx-steep
        "52b4556a86ff225d3e29a5bc16a5dfff95b88f834e60b4c6cb743ad49bd25e84", // r03-g14-solo
        "f8aac85e30488a62a1a40e58f91236505a450c51100e83a9ae7cd15670c7fbce", // r03-g14-wrap
        "a98ff409cbd61f3bd951061bbdba71a05c0e0a71371829133ffd59c03391da28", // r03-g14-duo
        "dcdbe9b252614bcd8fb4861522c04ef552a6b0f265dc2e0b740930af44a5f7ed", // r03-g14-beads4
        "88faece885ec21737e7de81bc3443f7349ea18a06be328229a75711057e3c46d", // r03-g14-wide
        "02414e6c6b44079699522bd8990887d3c4f9f3a38035783ccd4f66ca8180776f", // r03-g14-trio
    ]

    // MARK: Refusal helpers

    /// The fixture r03-g14-fx-small (id "r03-g14-base") with the given arguments replaced.
    static func base(version: Int = 1, id: String = "r03-g14-base", amplitudes: [Int] = [2, 1, 4],
                     frequencies: [Int] = [4, 1, 2], phases: [Int] = [2, 3, 1], pinned: [Int] = [2],
                     beads: [Int] = [7, 14, 20], cradleStarts: [Int] = [8, 13, 17], cradleLengths: [Int] = [4, 4, 3],
                     budget: Int = 8, certifiedImpossible: Bool = false) throws(E) -> Level {
        try Level(version: version, id: id, amplitudes: amplitudes, frequencies: frequencies, phases: phases,
                  pinned: pinned, beads: beads, cradleStarts: cradleStarts, cradleLengths: cradleLengths,
                  budget: budget, certifiedImpossible: certifiedImpossible)
    }

    /// The r03-g14-wide layout (four patches) with `pinned` replaced: no pin gives four turnable patches.
    static func wide(pinned: [Int]) throws(E) -> Level {
        try Level(id: "r03-g14-wide", amplitudes: [1, 1, 4, 3], frequencies: [3, 2, 2, 2], phases: [3, 2, 5, 7],
                  pinned: pinned, beads: [12, 6, 21], cradleStarts: [7, 11, 19], cradleLengths: [6, 1, 3],
                  budget: 60)
    }

    /// The refusal `body` throws, or nil when it succeeds.
    static func refusal(_ body: () throws(E) -> Level) -> E? {
        do {
            _ = try body()
            return nil
        } catch {
            return error
        }
    }

    /// The decode refusal of `text` (UTF-8), or nil when it decodes.
    static func decodeRefusal(_ text: String) -> E? {
        do {
            _ = try Level.decode(Data(text.utf8))
            return nil
        } catch {
            return error
        }
    }

    /// One refusal case: a label, the expected code and the build that must throw it.
    struct Refusal {
        let label: String
        let code: E.Code
        let build: () throws(E) -> Level
    }

    // MARK: Ranges

    @Test func rangesAndConstants() {
        #expect(Level.schemaVersion == 1)
        #expect(Level.samples == 24)
        #expect(Level.maxPatches == 4 && Level.maxBeads == 4 && Level.maxTurnable == 3)
        #expect(Level.maxBudget == 60 && Level.maxIDLength == 32 && Level.phaseCount == 12)
        #expect(Level.amplitudeRange == 1...4 && Level.frequencyRange == 1...4 && Level.phaseRange == 0...11)
        #expect(Level.cradleLengthRange == 1...6 && Level.budgetRange == 1...60)
        let error: E = E(.cradle, detail: "cradle length 0 is 7")
        #expect(error.reasonCode == "r3-g14.cradle" && error.detail == "cradle length 0 is 7", "prefixed")
        let coded: any ReasonCodedError = error
        #expect(coded.reasonCode == "r3-g14.cradle", "the error conforms to ReasonCodedError")
        #expect(E.Code.allCases.count == 12, "11 load-time codes and encoding")
        var names: [String] = []
        for code in E.Code.allCases { names.append(code.rawValue) }
        #expect(names == ["version", "id", "patches", "amplitude", "frequency", "phase", "pinned", "beads", "cradle",
                          "budget", "startSolved", "encoding"])
    }

    // MARK: Derived values

    @Test func turnablePatchesSettingsAndCounts() throws {
        let levels: [Level] = try F.fixtures()
        #expect(levels.count == F.ids.count)
        for index in 0..<levels.count {
            let level: Level = levels[index]
            #expect(level.id == F.ids[index])
            #expect(level.turnablePatches == F.turnable[index], "\(level.id) turnable patches")
            #expect(level.turnablePatches == F.plainTurnable(level), "\(level.id) turnable patches, plain")
            #expect(level.settingCount == F.settingCounts[index], "\(level.id) settings")
            let start: SonataSetting = SonataSetting(frequencies: level.frequencies, phases: level.phases)
            #expect(level.startSetting == start, "\(level.id) start")
            #expect(level.startSetting.line == F.plainLine(start), "\(level.id) start line")
        }
        let small: Level = levels[0]
        #expect(small.turnablePatches == [0, 1])
        #expect(small.settingCount == 2_304, "48²")
        #expect(small.startSetting.line == "f0=4,p0=2;f1=1,p1=3;f2=2,p2=1")
        #expect(F.fxSolution.line == "f0=4,p0=1;f1=3,p1=2;f2=2,p2=1")
        for index in 1...3 {
            #expect(levels[index].settingCount == 48 && levels[index].turnablePatches == [0], "\(levels[index].id)")
        }
        #expect(levels[1].certifiedImpossible && levels[2].certifiedImpossible && !levels[3].certifiedImpossible)
        #expect(SonataSetting(frequencies: [1], phases: []).line == "", "entries past the shorter list are left out")
        var patchCounts: Set<Int> = []
        var turnableCounts: Set<Int> = []
        var beadCounts: Set<Int> = []
        var wrapping: Int = 0
        for level in levels {
            patchCounts.insert(level.amplitudes.count)
            turnableCounts.insert(level.turnablePatches.count)
            beadCounts.insert(level.beads.count)
            for bead in 0..<level.beads.count where level.cradleStarts[bead] + level.cradleLengths[bead] > 24 {
                wrapping += 1
            }
        }
        #expect(patchCounts == [1, 2, 3, 4], "1 … 4 patches")
        #expect(turnableCounts == [1, 2, 3], "1 … 3 turnable patches")
        #expect(beadCounts == [1, 2, 3, 4], "1 … 4 beads")
        #expect(wrapping == 3, "three wrapping cradles (wrap, duo, beads4)")
    }

    @Test func cradleMembershipWraps() throws {
        let wrap: Level = try F.wrap()
        var held: [Int] = []
        for sample in 0..<24 where wrap.inCradle(bead: 0, sample: sample) { held.append(sample) }
        #expect(held == [0, 1, 22, 23], "start 22, length 4 holds 22, 23, 0 and 1")
        #expect(!wrap.inCradle(bead: 0, sample: 2) && !wrap.inCradle(bead: 0, sample: 21))
        #expect(wrap.inCradle(bead: 1, sample: 10) && wrap.inCradle(bead: 1, sample: 11))
        #expect(!wrap.inCradle(bead: 1, sample: 9) && !wrap.inCradle(bead: 1, sample: 12))
        #expect(!wrap.inCradle(bead: 0, sample: 24) && !wrap.inCradle(bead: 0, sample: -1), "outside 0 … 23")
        #expect(!wrap.inCradle(bead: 2, sample: 10) && !wrap.inCradle(bead: -1, sample: 22), "no such bead")
        for level in try F.fixtures() {
            for bead in 0..<level.beads.count {
                for sample in 0..<24 {
                    let plain: Bool = F.plainInCradle(level, bead: bead, sample: sample)
                    #expect(level.inCradle(bead: bead, sample: sample) == plain, "\(level.id) bead \(bead) \(sample)")
                }
            }
        }
    }

    // MARK: Round trips and fingerprints

    @Test func tenLevelsRoundTripByteForByte() throws {
        let levels: [Level] = try F.fixtures()
        #expect(levels.count == 10)
        var seen: Set<String> = []
        for index in 0..<levels.count {
            let level: Level = levels[index]
            let bytes: Data = level.canonicalData()
            #expect(bytes.last == 0x0A, "\(level.id) ends with LF")
            var lineFeeds: Int = 0
            for byte in bytes {
                #expect(byte != 0x0D && byte != 0x20, "\(level.id) has no CR and no spaces")
                if byte == 0x0A { lineFeeds += 1 }
            }
            #expect(lineFeeds == 1, "\(level.id) has exactly one LF")
            let decoded: Level = try Level.decode(bytes)
            #expect(decoded == level, "\(level.id) decodes to itself")
            #expect(decoded.canonicalData() == bytes, "\(level.id) re-encodes byte for byte")
            #expect(decoded.fingerprint == level.fingerprint)
            #expect(level.fingerprint == StableHash.sha256Hex(Array(bytes)))
            #expect(level.fingerprint.count == 64)
            seen.insert(level.fingerprint)
            F.checkPin("fingerprint \(index) \(level.id)", level.fingerprint, Self.pinnedFingerprints[index])
        }
        #expect(seen.count == 10, "ten distinct fingerprints")
    }

    /// The canonical text of r03-g14-fx-small.
    static let smallText: String = "{\"amplitudes\":[2,1,4],\"beads\":[7,14,20],\"budget\":8,"
        + "\"certifiedImpossible\":false,\"cradleLengths\":[4,4,3],\"cradleStarts\":[8,13,17],"
        + "\"frequencies\":[4,1,2],\"id\":\"r03-g14-fx-small\",\"phases\":[2,3,1],\"pinned\":[2],\"version\":1}\n"

    /// The canonical text of r03-g14-solo (one patch, nothing pinned).
    static let soloText: String = "{\"amplitudes\":[2],\"beads\":[3],\"budget\":10,\"certifiedImpossible\":false,"
        + "\"cradleLengths\":[4],\"cradleStarts\":[14],\"frequencies\":[1],\"id\":\"r03-g14-solo\",\"phases\":[4],"
        + "\"pinned\":[],\"version\":1}\n"

    @Test func storedFormIsSortedCompactJSON() throws {
        let level: Level = try F.fxSmall()
        let text: String = String(decoding: level.canonicalData(), as: UTF8.self)
        #expect(text == Self.smallText)
        #expect(try Level.decode(Data(Self.smallText.utf8)) == level)
        #expect(level.fingerprint == StableHash.sha256Hex(Array(Self.smallText.utf8)), "SHA-256 of the stored bytes")
        let solo: Level = try F.solo()
        #expect(String(decoding: solo.canonicalData(), as: UTF8.self) == Self.soloText)
        let flagged: String = String(decoding: try F.cxTeeter().canonicalData(), as: UTF8.self)
        #expect(flagged.contains("\"certifiedImpossible\":true") && flagged.contains("\"pinned\":[1]"))
        let setting: Data = try CanonicalJSON.data(F.fxSolution)
        #expect(String(decoding: setting, as: UTF8.self) == "{\"frequencies\":[4,3,2],\"phases\":[1,2,1]}\n",
                "a setting encodes as its two lists")
        let back: SonataSetting = try JSONDecoder().decode(SonataSetting.self, from: setting)
        #expect(back == F.fxSolution)
    }

    // MARK: Refusals

    /// At least one refusal per load-time reason code (data-model.md), each with a single bad value.
    static func refusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("version 2", .version) { () throws(E) -> Level in try Self.base(version: 2) }
        add("version 0", .version) { () throws(E) -> Level in try Self.base(version: 0) }
        add("an id that is not a slug", .id) { () throws(E) -> Level in try Self.base(id: "Bad Id") }
        add("an id of 33", .id) { () throws(E) -> Level in try Self.base(id: String(repeating: "a", count: 33)) }
        add("an empty id", .id) { () throws(E) -> Level in try Self.base(id: "") }
        add("no patch", .patches) { () throws(E) -> Level in
            try Self.base(amplitudes: [], frequencies: [], phases: [], pinned: [])
        }
        add("five patches", .patches) { () throws(E) -> Level in
            try Self.base(amplitudes: [2, 1, 4, 1, 1], frequencies: [4, 1, 2, 1, 1], phases: [2, 3, 1, 0, 0])
        }
        add("too few frequencies", .patches) { () throws(E) -> Level in try Self.base(frequencies: [4, 1]) }
        add("too many phases", .patches) { () throws(E) -> Level in try Self.base(phases: [2, 3, 1, 0]) }
        add("amplitude 0", .amplitude) { () throws(E) -> Level in try Self.base(amplitudes: [0, 1, 4]) }
        add("amplitude 5", .amplitude) { () throws(E) -> Level in try Self.base(amplitudes: [2, 1, 5]) }
        add("frequency 0", .frequency) { () throws(E) -> Level in try Self.base(frequencies: [0, 1, 2]) }
        add("frequency 5", .frequency) { () throws(E) -> Level in try Self.base(frequencies: [4, 5, 2]) }
        add("phase −1", .phase) { () throws(E) -> Level in try Self.base(phases: [-1, 3, 1]) }
        add("phase 12", .phase) { () throws(E) -> Level in try Self.base(phases: [2, 3, 12]) }
        add("pinned unsorted", .pinned) { () throws(E) -> Level in try Self.base(pinned: [2, 1]) }
        add("pinned repeated", .pinned) { () throws(E) -> Level in try Self.base(pinned: [2, 2]) }
        add("pinned outside the patches", .pinned) { () throws(E) -> Level in try Self.base(pinned: [3]) }
        add("a negative pin", .pinned) { () throws(E) -> Level in try Self.base(pinned: [-1]) }
        add("every patch pinned", .pinned) { () throws(E) -> Level in try Self.base(pinned: [0, 1, 2]) }
        add("four turnable patches", .pinned) { () throws(E) -> Level in try Self.wide(pinned: []) }
        add("no bead", .beads) { () throws(E) -> Level in
            try Self.base(beads: [], cradleStarts: [], cradleLengths: [])
        }
        add("five beads", .beads) { () throws(E) -> Level in
            try Self.base(beads: [1, 2, 3, 4, 5], cradleStarts: [8, 13, 17, 0, 0], cradleLengths: [4, 4, 3, 1, 1])
        }
        add("a repeated bead", .beads) { () throws(E) -> Level in try Self.base(beads: [7, 7, 20]) }
        add("a bead on −1", .beads) { () throws(E) -> Level in try Self.base(beads: [-1, 14, 20]) }
        add("a bead on 24", .beads) { () throws(E) -> Level in try Self.base(beads: [7, 14, 24]) }
        add("missing cradle starts", .cradle) { () throws(E) -> Level in try Self.base(cradleStarts: [8, 13]) }
        add("missing cradle lengths", .cradle) { () throws(E) -> Level in try Self.base(cradleLengths: [4, 4]) }
        add("a cradle start 24", .cradle) { () throws(E) -> Level in try Self.base(cradleStarts: [8, 13, 24]) }
        add("a cradle start −1", .cradle) { () throws(E) -> Level in try Self.base(cradleStarts: [-1, 13, 17]) }
        add("a cradle length 0", .cradle) { () throws(E) -> Level in try Self.base(cradleLengths: [0, 4, 3]) }
        add("a cradle length 7", .cradle) { () throws(E) -> Level in try Self.base(cradleLengths: [4, 7, 3]) }
        add("budget 0", .budget) { () throws(E) -> Level in try Self.base(budget: 0) }
        add("budget 61", .budget) { () throws(E) -> Level in try Self.base(budget: 61) }
        add("a start that already solves", .startSolved) { () throws(E) -> Level in
            try Self.base(frequencies: [4, 3, 2], phases: [1, 2, 1])
        }
        add("a solved start on a certified level", .startSolved) { () throws(E) -> Level in
            try Self.base(frequencies: [4, 3, 2], phases: [1, 2, 1], certifiedImpossible: true)
        }
        add("solo starting at phase 10", .startSolved) { () throws(E) -> Level in
            try Level(id: "r03-g14-solo", amplitudes: [2], frequencies: [1], phases: [10], pinned: [], beads: [3],
                      cradleStarts: [14], cradleLengths: [4], budget: 10)
        }
        return cases
    }

    @Test func everyReasonCodeIsRefused() {
        var codes: Set<E.Code> = []
        var count: Int = 0
        for refusalCase in Self.refusals() {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error?.code == refusalCase.code,
                    "\(refusalCase.label): \(error?.reasonCode ?? "accepted") \(error?.detail ?? "")")
            #expect(error?.reasonCode == "r3-g14." + refusalCase.code.rawValue, "\(refusalCase.label)")
            if error?.code == refusalCase.code { codes.insert(refusalCase.code) }
            count += 1
        }
        #expect(count >= 11, "at least 11 refusals")
        var expected: Set<E.Code> = Set(E.Code.allCases)
        expected.remove(.encoding)
        #expect(expected.count == 11)
        #expect(codes == expected, "every load-time reason code (11) is exercised")
        let budget: E? = Self.refusal({ () throws(E) -> Level in try Self.base(budget: 61) })
        #expect(budget?.detail == "budget 61")
        let turnable: E? = Self.refusal({ () throws(E) -> Level in try Self.wide(pinned: []) })
        #expect(turnable?.detail == "turnable patches 4")
        let none: E? = Self.refusal({ () throws(E) -> Level in try Self.base(pinned: [0, 1, 2]) })
        #expect(none?.detail == "turnable patches 0")
        let shared: E? = Self.refusal({ () throws(E) -> Level in try Self.base(beads: [7, 14, 7]) })
        #expect(shared?.detail == "beads 0 and 2 share 7")
        let solved: E? = Self.refusal({ () throws(E) -> Level in
            try Self.base(frequencies: [4, 3, 2], phases: [1, 2, 1])
        })
        #expect(solved?.detail == "start f0=4,p0=1;f1=3,p1=2;f2=2,p2=1 solves")
    }

    /// Cases with two or more bad values: the first in the validation order of data-model.md wins.
    static func orderRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("version before id", .version) { () throws(E) -> Level in try Self.base(version: 2, id: "Bad") }
        add("id before patches", .id) { () throws(E) -> Level in try Self.base(id: "Bad", frequencies: [4]) }
        add("patches before amplitude", .patches) { () throws(E) -> Level in
            try Self.base(amplitudes: [0, 1, 4], phases: [2, 3])
        }
        add("amplitude before frequency", .amplitude) { () throws(E) -> Level in
            try Self.base(amplitudes: [2, 1, 5], frequencies: [0, 1, 2])
        }
        add("frequency before phase", .frequency) { () throws(E) -> Level in
            try Self.base(frequencies: [4, 1, 5], phases: [-1, 3, 1])
        }
        add("phase before pinned", .phase) { () throws(E) -> Level in
            try Self.base(phases: [2, 3, 12], pinned: [2, 1])
        }
        add("pinned before beads", .pinned) { () throws(E) -> Level in
            try Self.base(pinned: [0, 1, 2], beads: [7, 7, 20])
        }
        add("beads before cradle", .beads) { () throws(E) -> Level in
            try Self.base(beads: [7, 14, 24], cradleLengths: [4, 7, 3])
        }
        add("cradle before budget", .cradle) { () throws(E) -> Level in
            try Self.base(cradleStarts: [8, 13], budget: 0)
        }
        add("budget before startSolved", .budget) { () throws(E) -> Level in
            try Self.base(frequencies: [4, 3, 2], phases: [1, 2, 1], budget: 61)
        }
        return cases
    }

    @Test func refusalsFollowTheValidationOrder() {
        let cases: [Refusal] = Self.orderRefusals()
        #expect(cases.count == 10, "one case per adjacent pair of the 11 codes")
        for refusalCase in cases {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error?.code == refusalCase.code, "\(refusalCase.label): \(error?.reasonCode ?? "accepted")")
        }
    }

    @Test func edgesThatAreAccepted() throws {
        let longID: Level = try Self.base(id: String(repeating: "z", count: 32))
        #expect(longID.id.count == 32, "an id of 32")
        let one: Level = try Self.base(budget: 1)
        let sixty: Level = try Self.base(budget: 60)
        #expect(one.budget == 1 && sixty.budget == 60, "budget 1 and 60")
        let flagged: Level = try Self.base(certifiedImpossible: true)
        #expect(flagged.certifiedImpossible, "the flag is not checked at load (the solver proves it)")
        let phases: Level = try Self.base(phases: [0, 11, 1])
        #expect(phases.phases == [0, 11, 1], "phases 0 and 11")
        let amplitudes: Level = try Self.base(amplitudes: [1, 4, 4])
        #expect(amplitudes.amplitudes == [1, 4, 4], "amplitudes 1 and 4")
        let frequencies: Level = try Self.base(frequencies: [1, 4, 2])
        #expect(frequencies.frequencies == [1, 4, 2], "frequencies 1 and 4")
        let samples: Level = try Self.base(beads: [0, 23, 20])
        #expect(samples.beads == [0, 23, 20], "beads on 0 and 23")
        let lengths: Level = try Self.base(cradleLengths: [6, 1, 3])
        #expect(lengths.cradleLengths == [6, 1, 3], "cradle lengths 6 and 1")
        let solo: Level = try F.solo()
        #expect(solo.pinned.isEmpty && solo.turnablePatches == [0] && solo.settingCount == 48, "one free patch")
        let trio: Level = try F.trio()
        #expect(trio.turnablePatches.count == 3 && trio.settingCount == 110_592, "three turnable patches")
        let wide: Level = try F.wide()
        #expect(wide.amplitudes.count == 4 && wide.budget == 60, "four patches with budget 60")
        let threePinned: Level = try Self.wide(pinned: [0, 1, 3])
        #expect(threePinned.turnablePatches == [2], "three of four patches pinned")
        let beads: Level = try F.beads4()
        #expect(beads.beads == [21, 13, 4, 3], "beads in any order; the stored order is the bead order")
    }

    // MARK: Decoding

    @Test func decodeRefusesEveryNonCanonicalOrUnknownForm() throws {
        let text: String = Self.smallText
        #expect(Self.decodeRefusal(text) == nil, "the canonical form decodes")
        let unreadable: E? = Self.decodeRefusal("not json")
        #expect(unreadable?.reasonCode == "r3-g14.encoding" && unreadable?.detail == "unreadable")
        #expect(Self.decodeRefusal("")?.detail == "unreadable")
        let newer: String = text.replacingOccurrences(of: "\"version\":1", with: "\"version\":2")
        #expect(Self.decodeRefusal(newer)?.reasonCode == "r3-g14.version")
        let newerWithoutBudget: String = newer.replacingOccurrences(of: "\"budget\":8,", with: "")
        #expect(Self.decodeRefusal(newerWithoutBudget)?.reasonCode == "r3-g14.version", "the version is read first")
        let noBudget: String = text.replacingOccurrences(of: "\"budget\":8,", with: "")
        #expect(Self.decodeRefusal(noBudget)?.detail == "unreadable", "a missing field")
        let noPinned: String = text.replacingOccurrences(of: "\"pinned\":[2],", with: "")
        #expect(Self.decodeRefusal(noPinned)?.detail == "unreadable", "the pinned list is always stored")
        let stringBudget: String = text.replacingOccurrences(of: "\"budget\":8", with: "\"budget\":\"8\"")
        #expect(Self.decodeRefusal(stringBudget)?.detail == "unreadable", "a mistyped field")
        let budget: String = text.replacingOccurrences(of: "\"budget\":8", with: "\"budget\":61")
        #expect(Self.decodeRefusal(budget)?.reasonCode == "r3-g14.budget", "decoding re-checks the rules")
        let phase: String = text.replacingOccurrences(of: "\"phases\":[2,3,1]", with: "\"phases\":[2,3,12]")
        #expect(Self.decodeRefusal(phase)?.reasonCode == "r3-g14.phase")
        let bead: String = text.replacingOccurrences(of: "\"beads\":[7,14,20]", with: "\"beads\":[7,14,7]")
        #expect(Self.decodeRefusal(bead)?.reasonCode == "r3-g14.beads", "a repeated bead")
        let solved: String = text.replacingOccurrences(of: "\"frequencies\":[4,1,2]", with: "\"frequencies\":[4,3,2]")
            .replacingOccurrences(of: "\"phases\":[2,3,1]", with: "\"phases\":[1,2,1]")
        #expect(Self.decodeRefusal(solved)?.reasonCode == "r3-g14.startSolved", "a solved start")
        let spaced: String = text.replacingOccurrences(of: "\"budget\":8", with: "\"budget\": 8")
        let noncanonical: E? = Self.decodeRefusal(spaced)
        #expect(noncanonical?.reasonCode == "r3-g14.encoding" && noncanonical?.detail == "noncanonical", "whitespace")
        let noLineFeed: String = String(text.dropLast())
        #expect(Self.decodeRefusal(noLineFeed)?.detail == "noncanonical", "no final LF")
        let crlf: String = String(text.dropLast()) + "\r\n"
        #expect(Self.decodeRefusal(crlf)?.detail == "noncanonical", "a CR LF ending")
        let extra: String = text.replacingOccurrences(of: "\"budget\":8,", with: "\"budget\":8,\"bonus\":1,")
        #expect(Self.decodeRefusal(extra)?.detail == "noncanonical", "an unknown key")
        let reordered: String = text.replacingOccurrences(of: "\"amplitudes\":[2,1,4],\"beads\":[7,14,20],",
                                                          with: "\"beads\":[7,14,20],\"amplitudes\":[2,1,4],")
        #expect(Self.decodeRefusal(reordered)?.detail == "noncanonical", "unsorted keys")
        let derived: String = text.replacingOccurrences(of: "\"id\":\"r03-g14-fx-small\",",
                                                        with: "\"id\":\"r03-g14-fx-small\",\"settingCount\":2304,")
        #expect(Self.decodeRefusal(derived)?.detail == "noncanonical", "a derived field is not stored")
    }

    @Test func decodeKeepsTheCertifiedFlag() throws {
        let flagged: String = Self.smallText.replacingOccurrences(of: "\"certifiedImpossible\":false",
                                                                  with: "\"certifiedImpossible\":true")
        let decoded: Level = try Level.decode(Data(flagged.utf8))
        #expect(decoded.certifiedImpossible, "the flag round-trips")
        #expect(decoded.canonicalData() == Data(flagged.utf8))
        let plain: Level = try F.fxSmall()
        #expect(decoded.fingerprint != plain.fingerprint, "the flag is part of the fingerprint")
        let teeter: Level = try F.cxTeeter()
        #expect(try Level.decode(teeter.canonicalData()) == teeter)
        let clash: Level = try F.cxClash()
        #expect(teeter.fingerprint != clash.fingerprint)
    }
}
