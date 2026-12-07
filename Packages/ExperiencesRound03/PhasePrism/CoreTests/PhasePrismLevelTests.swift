// PhasePrismLevelTests — feature R03-G08-01 T-R03G0801-006 (FR-R03G0801-001 … 003, 005; SC-R03G0801-001;
// data-model.md). The level ranges, ten fixed levels (2 … 6 lanes, 1 … 8 layers, 1 … 3 packets, fixed and adjustable
// chambers, 0 … 12 traps) that round-trip byte for byte with pinned fingerprints, the canonical stored form (sorted
// keys, no whitespace, one LF), at least one refusal per `r3-g08.*` reason code in the validation order of API.md, the
// accepted edges and the decode refusals for unreadable, newer-version, mistyped and non-canonical bytes.
//
// Fixtures: r03-g08-fx-small is the certified fixture of the spec; r03-g08-cx-one-harmonic (with
// `certifiedImpossible`), r03-g08-cx-half-bead (fx-small with c0 starting at phase 0, the board of counterexample 2)
// and r03-g08-cx-recombine are the spec's counterexamples 1, 2 and 3; r03-g08-cx-tuned is counterexample 1 with B's
// harmonic over 1 … 4. Each fixture was checked before the run with an independent exact model of the rules (every
// setting enumerated, 2026-12-06): the setting counts of ``settingCounts`` and, for the crystal tests, the start
// judgements and solution counts.
//
// Pinning rule (tasks.md T-R03G0801-006): a pinned value "RECORD" prints the computed fingerprint and records an issue;
// the lead pins the value after two host runs agree. The fixtures are shared with the crystal tests. Explicit types,
// plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhasePrismCore

@Suite struct PhasePrismLevelTests {
    typealias Level = PhasePrismLevel
    typealias E = PhasePrismError

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned fingerprints of ``fixtures()``, in order. "RECORD" until the lead pins the values printed by two
    /// agreeing host runs; the test records an issue while a value is "RECORD".
    static let pinnedFingerprints: [String] = [
        "3a36b5ca3f0cf00ec3d51491e13b1e2382c77c2cd78492d9da1f36efd659805e", // r03-g08-fx-small
        "6e5f60d9cb60f3cc26b4dbbc1ae01ec07f225abc864f1d3cb99f234c66ecae8f", // r03-g08-cx-one-harmonic
        "91c869405d522e9038a4d29798be100ca71fa80ac79325cb5ddfe1f94a66ac9a", // r03-g08-cx-half-bead
        "06e392271a0e4ac07077779929db16344f8becb3223b7af5556ad5a50e9dc245", // r03-g08-cx-recombine
        "1037f5a0459fee797cbec24d14deb6e03a0d9790bc7c7c3e6e8afd6d07415ace", // r03-g08-cx-tuned
        "d3762cfd31a1429e6c3c594c250933f91aa38b4bd160fa8c8ce41410451b4d6f", // pp-wide
        "418e979dd59a677f5d8da47af634f69d8c03af8d8b64679d7d25f107b423f62a", // pp-four
        "21e7e9b82ad46cacb1f909bd140b807766d71b95c7dd1403023a6dd5b678a564", // pp-five
        "bc3b404ffaa919bbb23750a4da09f0e677a673d1bb6efdaf6dd34c367a4503ff", // pp-still
        "09d184d69f72d7c7bcf8f849dbbea4bcff749698fd70e98f65c01c0d5ddaf865", // pp-deep
    ]

    // MARK: Building blocks

    /// The chamber on lanes `lane`, `lane + 1` in `layer` with `arm` and start `phase`, adjustable unless `fixed`.
    static func chamber(_ lane: Int, _ layer: Int, _ arm: Int, _ phase: Int, fixed: Bool = false) -> PrismChamber {
        PrismChamber(lane: lane, layer: layer, arm: arm, phase: phase, adjustable: !fixed)
    }

    /// The facet under `layer` on `lane`.
    static func facet(_ layer: Int, _ lane: Int) -> PrismFacet {
        PrismFacet(layer: layer, lane: lane)
    }

    /// The packet from `source` at `harmonic` over `allowed` with beads given as (layer, lane) pairs.
    static func packet(_ source: Int, _ harmonic: Int, _ allowed: [Int], _ beads: [[Int]]) -> PrismPacket {
        var facets: [PrismFacet] = []
        for bead in beads { facets.append(facet(bead[0], bead[1])) }
        return PrismPacket(source: source, harmonic: harmonic, allowed: allowed, beads: facets)
    }

    /// The facets of (layer, lane) pairs.
    static func facets(_ pairs: [[Int]]) -> [PrismFacet] {
        var result: [PrismFacet] = []
        for pair in pairs { result.append(facet(pair[0], pair[1])) }
        return result
    }

    // MARK: The ten fixed levels

    /// The chambers of r03-g08-fx-small: c0 (lane 0, layer 1, arm 2, phase 3), c1 (1, 2, 1, 2), c2 (0, 3, 3, 3).
    static let smallChambers: [PrismChamber] = [chamber(0, 1, 2, 3), chamber(1, 2, 1, 2), chamber(0, 3, 3, 3)]

    /// The packets of r03-g08-fx-small: A from 0 at harmonic 1 (fixed), bead (3, 2); B from 2 at harmonic 2 of 1 … 3,
    /// bead (3, 0).
    static let smallPackets: [PrismPacket] = [packet(0, 1, [1], [[3, 2]]), packet(2, 2, [1, 2, 3], [[3, 0]])]

    /// The traps of r03-g08-fx-small: (2, 0).
    static let smallTraps: [PrismFacet] = [facet(2, 0)]

    /// r03-g08-fx-small (the certified fixture): 3 lanes, 3 layers, budget 6. 192 settings; only phases (0, 1, 3) with
    /// B at harmonic 1 solves; the start is beadDim(0, 3, 2, 16/64).
    static func fxSmall() throws(E) -> Level {
        try Level(id: "r03-g08-fx-small", lanes: 3, layers: 3, chambers: smallChambers, packets: smallPackets,
                  traps: smallTraps, budget: 6)
    }

    /// r03-g08-cx-one-harmonic (counterexample 1): 2 lanes, 1 layer; one adjustable chamber arm 1 phase 0; A and B
    /// from lane 0 at harmonic 1 (fixed) with beads (1, 0) and (1, 1); no traps. All 4 settings are refuted, so it
    /// carries `certifiedImpossible`.
    static func cxOneHarmonic() throws(E) -> Level {
        try Level(id: "r03-g08-cx-one-harmonic", lanes: 2, layers: 1, chambers: [chamber(0, 1, 1, 0)],
                  packets: [packet(0, 1, [1], [[1, 0]]), packet(0, 1, [1], [[1, 1]])], traps: [], budget: 6,
                  certifiedImpossible: true)
    }

    /// r03-g08-cx-half-bead (counterexample 2): r03-g08-fx-small with c0 starting at phase 0, the board after
    /// phase(c0, +1); its start is beadDim(0, 3, 2, 32/64).
    static func cxHalfBead() throws(E) -> Level {
        try Level(id: "r03-g08-cx-half-bead", lanes: 3, layers: 3,
                  chambers: [chamber(0, 1, 2, 0), chamber(1, 2, 1, 2), chamber(0, 3, 3, 3)], packets: smallPackets,
                  traps: smallTraps, budget: 6)
    }

    /// r03-g08-cx-recombine (counterexample 3): 2 lanes, 2 layers; chambers on lanes 0–1 in layers 1 and 2, arm 0,
    /// phase 1; one packet from 0 at harmonic 1, bead (2, 1); trap (1, 0). The start is trapLit(0, 0, 2/4); only
    /// phases (2, 0) solve.
    static func cxRecombine() throws(E) -> Level {
        try Level(id: "r03-g08-cx-recombine", lanes: 2, layers: 2, chambers: [chamber(0, 1, 0, 1), chamber(0, 2, 0, 1)],
                  packets: [packet(0, 1, [1], [[2, 1]])], traps: [facet(1, 0)], budget: 6)
    }

    /// r03-g08-cx-tuned: counterexample 1 with B's harmonic over 1 … 4 (start 1). 16 settings; only phase 3 with B at
    /// harmonic 3 solves.
    static func cxTuned() throws(E) -> Level {
        try Level(id: "r03-g08-cx-tuned", lanes: 2, layers: 1, chambers: [chamber(0, 1, 1, 0)],
                  packets: [packet(0, 1, [1], [[1, 0]]), packet(0, 1, [1, 2, 3, 4], [[1, 1]])], traps: [], budget: 6)
    }

    /// pp-wide: 6 lanes, 8 layers, 17 chambers (7 adjustable), 3 packets (harmonic dials over 1, 2 and 1 … 3, one
    /// fixed at 4), 12 traps, budget 40. 98,304 settings, none solving; the start is beadDim(0, 5, 0, 0/1,024).
    static func wide() throws(E) -> Level {
        let chambers: [PrismChamber] = [
            chamber(0, 1, 1, 1), chamber(2, 1, 2, 0, fixed: true), chamber(4, 1, 0, 2),
            chamber(1, 2, 3, 1), chamber(3, 2, 1, 3, fixed: true),
            chamber(0, 3, 2, 2, fixed: true), chamber(2, 3, 0, 1), chamber(4, 3, 3, 0, fixed: true),
            chamber(1, 4, 1, 2), chamber(3, 4, 2, 2, fixed: true),
            chamber(2, 5, 0, 0, fixed: true), chamber(4, 5, 1, 1),
            chamber(0, 6, 3, 3, fixed: true), chamber(3, 6, 2, 1),
            chamber(1, 7, 0, 2, fixed: true),
            chamber(2, 8, 1, 0, fixed: true), chamber(4, 8, 0, 3, fixed: true),
        ]
        let packets: [PrismPacket] = [
            packet(0, 1, [1, 2], [[2, 1], [5, 0]]), packet(3, 3, [1, 2, 3], [[8, 5]]),
            packet(5, 4, [4], [[1, 4], [8, 1]]),
        ]
        let traps: [PrismFacet] = facets([[1, 0], [2, 5], [3, 0], [3, 5], [4, 0], [4, 5], [5, 5], [6, 0], [6, 5],
                                          [7, 0], [7, 5], [8, 0]])
        return try Level(id: "pp-wide", lanes: 6, layers: 8, chambers: chambers, packets: packets, traps: traps,
                         budget: 40)
    }

    /// pp-four: 4 lanes, 4 layers, 6 chambers (4 adjustable), 2 packets (harmonic dial over 1, 2, 4 and one fixed),
    /// 2 traps, budget 12. 768 settings, none solving; the start is beadDim(0, 4, 3, 64/256).
    static func four() throws(E) -> Level {
        try Level(id: "pp-four", lanes: 4, layers: 4,
                  chambers: [chamber(0, 1, 1, 2), chamber(2, 1, 0, 0, fixed: true), chamber(1, 2, 2, 1),
                             chamber(0, 3, 0, 2, fixed: true), chamber(2, 3, 3, 3), chamber(1, 4, 1, 0)],
                  packets: [packet(1, 2, [1, 2, 4], [[4, 3]]), packet(2, 1, [1], [[2, 0], [4, 0]])],
                  traps: facets([[3, 1], [4, 1]]), budget: 12)
    }

    /// pp-five: 5 lanes, 5 layers, 8 chambers (6 adjustable), one packet over every harmonic with beads (3, 4) and
    /// (5, 0), 3 traps, budget 20. 16,384 settings, none solving; the start is beadDim(0, 3, 4, 32/64).
    static func five() throws(E) -> Level {
        try Level(id: "pp-five", lanes: 5, layers: 5,
                  chambers: [chamber(0, 1, 2, 0), chamber(2, 1, 1, 3), chamber(1, 2, 3, 0, fixed: true),
                             chamber(3, 2, 2, 2), chamber(2, 3, 0, 1), chamber(0, 4, 1, 1), chamber(3, 4, 3, 0),
                             chamber(1, 5, 2, 2, fixed: true)],
                  packets: [packet(2, 4, [1, 2, 3, 4], [[3, 4], [5, 0]])], traps: facets([[1, 0], [4, 4], [5, 4]]),
                  budget: 20)
    }

    /// pp-still: 2 lanes, 2 layers, two fixed chambers (a cross at phase 2, then arm 1 at phase 3, seen 0) and one
    /// fixed packet with beads (1, 1) and (2, 1), trap (2, 0), budget 1. One setting, solved at the start.
    static func still() throws(E) -> Level {
        try Level(id: "pp-still", lanes: 2, layers: 2,
                  chambers: [chamber(0, 1, 0, 2, fixed: true), chamber(0, 2, 1, 3, fixed: true)],
                  packets: [packet(0, 1, [1], [[1, 1], [2, 1]])], traps: [facet(2, 0)], budget: 1)
    }

    /// pp-deep: 3 lanes, 8 layers, 8 adjustable chambers alternating lanes 0 and 1, one packet from 1 at harmonic 3
    /// (fixed) with beads (4, 1) and (8, 2), traps (5, 0) and (6, 0), budget 60. 65,536 settings, 105 solving; the
    /// start is beadDim(0, 4, 1, 80/256).
    static func deep() throws(E) -> Level {
        try Level(id: "pp-deep", lanes: 3, layers: 8,
                  chambers: [chamber(0, 1, 1, 0), chamber(1, 2, 2, 1), chamber(0, 3, 3, 2), chamber(1, 4, 0, 3),
                             chamber(0, 5, 1, 1), chamber(1, 6, 2, 2), chamber(0, 7, 3, 3), chamber(1, 8, 1, 0)],
                  packets: [packet(1, 3, [3], [[4, 1], [8, 2]])], traps: facets([[5, 0], [6, 0]]), budget: 60)
    }

    /// The ten fixed levels, in pin order.
    static func fixtures() throws(E) -> [Level] {
        try [fxSmall(), cxOneHarmonic(), cxHalfBead(), cxRecombine(), cxTuned(), wide(), four(), five(), still(),
             deep()]
    }

    /// The setting count of each of ``fixtures()``, in fixture order, from the independent model.
    static let settingCounts: [Int] = [192, 4, 192, 16, 16, 98_304, 768, 16_384, 1, 65_536]

    // MARK: Refusal helpers

    /// The r03-g08-fx-small level with the given arguments replaced.
    static func base(id: String = "pp-base", lanes: Int = 3, layers: Int = 3, chambers: [PrismChamber]? = nil,
                     packets: [PrismPacket]? = nil, traps: [PrismFacet]? = nil, budget: Int = 6,
                     certifiedImpossible: Bool = false, version: Int = 1) throws(E) -> Level {
        try Level(id: id, lanes: lanes, layers: layers, chambers: chambers ?? smallChambers,
                  packets: packets ?? smallPackets, traps: traps ?? smallTraps, budget: budget,
                  certifiedImpossible: certifiedImpossible, version: version)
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

    /// One refusal case: a label, the expected code (without "r3-g08.") and the build that must throw it.
    struct Refusal {
        let label: String
        let code: String
        let build: () throws(E) -> Level
    }

    /// A refusal case that replaces the base chambers.
    static func chamberCase(_ label: String, _ chambers: [PrismChamber], _ code: String) -> Refusal {
        Refusal(label: label, code: code, build: { () throws(E) -> Level in try Self.base(chambers: chambers) })
    }

    /// A refusal case that replaces the base packets.
    static func packetCase(_ label: String, _ packets: [PrismPacket], _ code: String) -> Refusal {
        Refusal(label: label, code: code, build: { () throws(E) -> Level in try Self.base(packets: packets) })
    }

    /// A refusal case that replaces the base traps.
    static func trapCase(_ label: String, _ traps: [PrismFacet], _ code: String) -> Refusal {
        Refusal(label: label, code: code, build: { () throws(E) -> Level in try Self.base(traps: traps) })
    }

    /// The base packets with packet B (index 1) replaced by `value`.
    static func replacingB(_ value: PrismPacket) -> [PrismPacket] {
        [smallPackets[0], value]
    }

    /// `count` adjustable chambers on lanes 0 … 1 of a 6-lane, 8-layer crystal: lanes 0, 2, 4 per layer, layer by
    /// layer (no overlap).
    static func spread(_ count: Int) -> [PrismChamber] {
        var result: [PrismChamber] = []
        var layer: Int = 1
        var lane: Int = 0
        for _ in 0..<count {
            result.append(chamber(lane, layer, 1, 0))
            lane += 2
            if lane > 4 {
                lane = 0
                layer += 1
            }
        }
        return result
    }

    /// Three packets of a 6-lane, 8-layer crystal with the given allowed lists (start at the first entry).
    static func threePackets(_ allowed: [[Int]]) -> [PrismPacket] {
        var result: [PrismPacket] = []
        for index in 0..<allowed.count {
            result.append(packet(index, allowed[index][0], allowed[index], [[8, index]]))
        }
        return result
    }

    // MARK: Ranges

    @Test func rangesAndConstants() {
        #expect(Level.version == 1)
        #expect(Level.maxIDLength == 32)
        #expect(Level.laneRange == 2...6)
        #expect(Level.layerRange == 1...8)
        #expect(Level.chamberRange == 1...24)
        #expect(Level.maxAdjustableChambers == 8)
        #expect(Level.packetRange == 1...3)
        #expect(Level.beadRange == 1...8)
        #expect(Level.maxTraps == 12)
        #expect(Level.budgetRange == 1...60)
        #expect(Level.maxSettings == 1_000_000)
        let error: E = E(code: "lanes", detail: "lanes 7")
        #expect(error.reasonCode == "r3-g08.lanes" && error.detail == "lanes 7", "the code is prefixed")
        let coded: any ReasonCodedError = error
        #expect(coded.reasonCode == "r3-g08.lanes", "the error conforms to ReasonCodedError")
        // Bound first: `Self` inside the #expect expansion does not name this suite.
        let locked: PrismPacket = Self.packet(0, 1, [1], [[1, 0]])
        let tunable: PrismPacket = Self.packet(0, 1, [1, 2], [[1, 0]])
        #expect(locked.isAdjustable == false)
        #expect(tunable.isAdjustable)
    }

    @Test func startSettingAndSettingCounts() throws {
        let levels: [Level] = try Self.fixtures()
        #expect(levels[0].startSetting == PrismSetting(phases: [3, 2, 3], harmonics: [1, 2]))
        #expect(levels[0].startSetting.canonicalLine == "p=3,2,3;h=1,2")
        #expect(levels[2].startSetting.canonicalLine == "p=0,2,3;h=1,2", "the board of counterexample 2")
        #expect(levels[3].startSetting.canonicalLine == "p=1,1;h=1")
        #expect(levels[5].startSetting.phases.count == 17, "fixed chambers are part of the setting")
        #expect(levels[5].startSetting.harmonics == [1, 3, 4])
        #expect(levels[1].certifiedImpossible && !levels[0].certifiedImpossible)
        for index in 0..<levels.count {
            #expect(levels[index].settingCount == Self.settingCounts[index], "\(levels[index].id) settings")
        }
        var expected: Int = 1
        for _ in 0..<3 { expected *= 4 }
        #expect(levels[0].settingCount == expected * 3, "4³ · 3 = 192")
    }

    // MARK: Round trips and fingerprints

    @Test func tenLevelsRoundTripByteForByte() throws {
        let levels: [Level] = try Self.fixtures()
        #expect(levels.count == 10)
        var lanes: Set<Int> = []
        var layers: Set<Int> = []
        var packetCounts: Set<Int> = []
        var trapCounts: Set<Int> = []
        var fixedChambers: Int = 0
        var adjustableChambers: Int = 0
        var seen: Set<String> = []
        for index in 0..<levels.count {
            let level: Level = levels[index]
            lanes.insert(level.lanes)
            layers.insert(level.layers)
            packetCounts.insert(level.packets.count)
            trapCounts.insert(level.traps.count)
            for item in level.chambers {
                if item.adjustable { adjustableChambers += 1 } else { fixedChambers += 1 }
            }
            let bytes: Data = level.canonicalData()
            #expect(bytes.last == 0x0A, "\(level.id) ends with LF")
            var lineFeeds: Int = 0
            for byte in bytes {
                #expect(byte != 0x0D, "\(level.id) has no CR")
                #expect(byte != 0x20, "\(level.id) has no spaces")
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
            let pinned: String = Self.pinnedFingerprints[index]
            if pinned == "RECORD" {
                print("PhasePrismLevelTests pin \(index) \(level.id): \(level.fingerprint)")
                Issue.record("fingerprint of \(level.id) not pinned yet: \(level.fingerprint)")
            } else {
                #expect(level.fingerprint == pinned, "pinned fingerprint of \(level.id)")
            }
        }
        #expect(seen.count == 10, "ten distinct fingerprints")
        #expect(lanes == [2, 3, 4, 5, 6], "2 … 6 lanes")
        #expect(layers.contains(1) && layers.contains(8), "1 … 8 layers")
        #expect(packetCounts == [1, 2, 3], "1 … 3 packets")
        #expect(trapCounts.contains(0) && trapCounts.contains(12), "0 … 12 traps")
        #expect(fixedChambers > 0 && adjustableChambers > 0, "fixed and adjustable chambers")
    }

    /// The canonical text of r03-g08-fx-small.
    static let smallText: String = "{"
        + "\"budget\":6,\"certifiedImpossible\":false,"
        + "\"chambers\":[{\"adjustable\":true,\"arm\":2,\"lane\":0,\"layer\":1,\"phase\":3},"
        + "{\"adjustable\":true,\"arm\":1,\"lane\":1,\"layer\":2,\"phase\":2},"
        + "{\"adjustable\":true,\"arm\":3,\"lane\":0,\"layer\":3,\"phase\":3}],"
        + "\"id\":\"r03-g08-fx-small\",\"lanes\":3,\"layers\":3,"
        + "\"packets\":[{\"allowed\":[1],\"beads\":[{\"lane\":2,\"layer\":3}],\"harmonic\":1,\"source\":0},"
        + "{\"allowed\":[1,2,3],\"beads\":[{\"lane\":0,\"layer\":3}],\"harmonic\":2,\"source\":2}],"
        + "\"traps\":[{\"lane\":0,\"layer\":2}],\"version\":1}\n"

    @Test func storedFormIsSortedCompactJSON() throws {
        let level: Level = try Self.fxSmall()
        let text: String = String(decoding: level.canonicalData(), as: UTF8.self)
        #expect(text == Self.smallText)
        #expect(try Level.decode(Data(Self.smallText.utf8)) == level)
        #expect(level.fingerprint == StableHash.sha256Hex(Array(Self.smallText.utf8)), "SHA-256 of the stored bytes")
        let flagged: String = String(decoding: try Self.cxOneHarmonic().canonicalData(), as: UTF8.self)
        #expect(flagged.contains("\"certifiedImpossible\":true"))
        #expect(flagged.contains("\"traps\":[]"), "no trap stores an empty list")
        let wide: String = String(decoding: try Self.wide().canonicalData(), as: UTF8.self)
        #expect(wide.contains("{\"adjustable\":false,\"arm\":2,\"lane\":2,\"layer\":1,\"phase\":0}"), "a fixed chamber")
    }

    @Test func partsCodeAsTheirStoredForm() throws {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let item: PrismChamber = Self.chamber(1, 2, 3, 0, fixed: true)
        let chamberText: String = String(decoding: try encoder.encode(item), as: UTF8.self)
        #expect(chamberText == "{\"adjustable\":false,\"arm\":3,\"lane\":1,\"layer\":2,\"phase\":0}")
        #expect(try JSONDecoder().decode(PrismChamber.self, from: Data(chamberText.utf8)) == item)
        let light: PrismPacket = Self.packet(2, 3, [1, 3], [[1, 0], [4, 2]])
        let packetText: String = String(decoding: try encoder.encode(light), as: UTF8.self)
        #expect(packetText == "{\"allowed\":[1,3],\"beads\":[{\"lane\":0,\"layer\":1},{\"lane\":2,\"layer\":4}],"
                + "\"harmonic\":3,\"source\":2}", "isAdjustable is not stored")
        #expect(try JSONDecoder().decode(PrismPacket.self, from: Data(packetText.utf8)) == light)
        let trap: PrismFacet = Self.facet(5, 1)
        #expect(String(decoding: try encoder.encode(trap), as: UTF8.self) == "{\"lane\":1,\"layer\":5}")
    }

    // MARK: Refusals

    /// Version, id, lane, layer and chamber refusals.
    static func shapeRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        cases.append(Refusal(label: "version 2", code: "version",
                             build: { () throws(E) -> Level in try Self.base(version: 2) }))
        cases.append(Refusal(label: "version 0", code: "version",
                             build: { () throws(E) -> Level in try Self.base(version: 0) }))
        cases.append(Refusal(label: "id not a slug", code: "id",
                             build: { () throws(E) -> Level in try Self.base(id: "Pp_01") }))
        cases.append(Refusal(label: "empty id", code: "id", build: { () throws(E) -> Level in try Self.base(id: "") }))
        let long: String = String(repeating: "a", count: 33)
        cases.append(Refusal(label: "id of 33", code: "id",
                             build: { () throws(E) -> Level in try Self.base(id: long) }))
        cases.append(Refusal(label: "lanes 1", code: "lanes",
                             build: { () throws(E) -> Level in try Self.base(lanes: 1) }))
        cases.append(Refusal(label: "lanes 7", code: "lanes",
                             build: { () throws(E) -> Level in try Self.base(lanes: 7) }))
        cases.append(Refusal(label: "layers 0", code: "layers",
                             build: { () throws(E) -> Level in try Self.base(layers: 0) }))
        cases.append(Refusal(label: "layers 9", code: "layers",
                             build: { () throws(E) -> Level in try Self.base(layers: 9) }))
        cases.append(chamberCase("0 chambers", [], "chamberCount"))
        var many: [PrismChamber] = []
        for _ in 0..<25 { many.append(chamber(0, 1, 0, 0, fixed: true)) }
        cases.append(chamberCase("25 chambers", many, "chamberCount"))
        cases.append(chamberCase("lane + 1 = lanes", [chamber(2, 1, 0, 0)], "chamberPlace"))
        cases.append(chamberCase("lane −1", [chamber(-1, 1, 0, 0)], "chamberPlace"))
        cases.append(chamberCase("layer 0", [chamber(0, 0, 0, 0)], "chamberPlace"))
        cases.append(chamberCase("layer past the crystal", [chamber(0, 4, 0, 0)], "chamberPlace"))
        cases.append(chamberCase("arm 4", [chamber(0, 1, 4, 0)], "arm"))
        cases.append(chamberCase("arm −1", [chamber(0, 1, -1, 0)], "arm"))
        cases.append(chamberCase("phase −1", [chamber(0, 1, 0, -1)], "phase"))
        cases.append(chamberCase("phase 4", [chamber(0, 1, 0, 4)], "phase"))
        cases.append(chamberCase("neighbours share lane 1", smallChambers + [chamber(1, 1, 0, 0)], "overlap"))
        cases.append(chamberCase("one lane pair twice", [chamber(0, 2, 0, 0), chamber(0, 2, 1, 1)], "overlap"))
        cases.append(Refusal(label: "9 adjustable chambers", code: "adjustableCount",
                             build: { () throws(E) -> Level in
                                 try Self.base(lanes: 6, layers: 8, chambers: Self.spread(9))
                             }))
        return cases
    }

    /// Packet, trap, budget, impossible-flag and settings refusals.
    static func contentRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        cases.append(packetCase("0 packets", [], "packetCount"))
        cases.append(packetCase("4 packets", smallPackets + smallPackets, "packetCount"))
        cases.append(packetCase("source = lanes", replacingB(packet(3, 2, [1, 2, 3], [[3, 0]])), "source"))
        cases.append(packetCase("source −1", replacingB(packet(-1, 2, [1, 2, 3], [[3, 0]])), "source"))
        cases.append(packetCase("harmonic not allowed", replacingB(packet(2, 4, [1, 2, 3], [[3, 0]])), "harmonic"))
        cases.append(packetCase("empty allowed (harmonic first)", replacingB(packet(2, 2, [], [[3, 0]])), "harmonic"))
        cases.append(packetCase("allowed unsorted", replacingB(packet(2, 2, [2, 1, 3], [[3, 0]])), "allowed"))
        cases.append(packetCase("allowed repeated", replacingB(packet(2, 2, [1, 2, 2], [[3, 0]])), "allowed"))
        cases.append(packetCase("allowed 0", replacingB(packet(2, 1, [0, 1], [[3, 0]])), "allowed"))
        cases.append(packetCase("allowed 5", replacingB(packet(2, 1, [1, 5], [[3, 0]])), "allowed"))
        cases.append(packetCase("allowed of 5 entries", replacingB(packet(2, 1, [1, 2, 3, 4, 4], [[3, 0]])), "allowed"))
        cases.append(packetCase("0 beads", replacingB(packet(2, 2, [1, 2, 3], [])), "beads"))
        var nine: [[Int]] = []
        for layer in 1...9 { nine.append([layer, 0]) }
        cases.append(packetCase("9 beads", replacingB(packet(2, 2, [1, 2, 3], nine)), "beads"))
        cases.append(packetCase("beads descending", replacingB(packet(2, 2, [1, 2, 3], [[3, 0], [2, 1]])), "beads"))
        cases.append(packetCase("beads in one layer", replacingB(packet(2, 2, [1, 2, 3], [[2, 1], [2, 2]])), "beads"))
        cases.append(packetCase("bead in layer 0", replacingB(packet(2, 2, [1, 2, 3], [[0, 1]])), "beads"))
        cases.append(packetCase("bead past the lanes", replacingB(packet(2, 2, [1, 2, 3], [[3, 3]])), "beads"))
        var thirteen: [PrismFacet] = []
        for _ in 0..<13 { thirteen.append(facet(1, 1)) }
        cases.append(trapCase("13 traps", thirteen, "trapCount"))
        cases.append(trapCase("a repeated trap", [facet(2, 0), facet(1, 1), facet(2, 0)], "trap"))
        cases.append(trapCase("a trap on a bead", [facet(3, 2)], "trap"))
        cases.append(trapCase("a trap in layer 0", [facet(0, 0)], "trap"))
        cases.append(trapCase("a trap past the crystal", [facet(4, 0)], "trap"))
        cases.append(Refusal(label: "budget 0", code: "budget",
                             build: { () throws(E) -> Level in try Self.base(budget: 0) }))
        cases.append(Refusal(label: "budget 61", code: "budget",
                             build: { () throws(E) -> Level in try Self.base(budget: 61) }))
        cases.append(Refusal(label: "certifiedImpossible with nothing to turn", code: "impossibleFlag",
                             build: { () throws(E) -> Level in
                                 try Self.base(chambers: [Self.chamber(0, 1, 2, 3, fixed: true)],
                                               packets: [Self.packet(0, 1, [1], [[3, 2]])],
                                               certifiedImpossible: true)
                             }))
        cases.append(Refusal(label: "4,194,304 settings", code: "settings",
                             build: { () throws(E) -> Level in
                                 try Self.base(lanes: 6, layers: 8, chambers: Self.spread(8),
                                               packets: Self.threePackets([[1, 2, 3, 4], [1, 2, 3, 4], [1, 2, 3, 4]]),
                                               traps: [])
                             }))
        cases.append(Refusal(label: "1,048,576 settings", code: "settings",
                             build: { () throws(E) -> Level in
                                 try Self.base(lanes: 6, layers: 8, chambers: Self.spread(8),
                                               packets: Self.threePackets([[1, 2, 3, 4], [1, 2, 3, 4], [1]]),
                                               traps: [])
                             }))
        return cases
    }

    @Test func everyReasonCodeIsRefused() {
        var codes: Set<String> = []
        var count: Int = 0
        for refusalCase in Self.shapeRefusals() + Self.contentRefusals() {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error?.reasonCode == "r3-g08." + refusalCase.code,
                    "\(refusalCase.label): \(error?.reasonCode ?? "accepted") \(error?.detail ?? "")")
            if error?.reasonCode == "r3-g08." + refusalCase.code { codes.insert(refusalCase.code) }
            count += 1
        }
        #expect(count >= 20, "at least 20 refusals")
        let expected: Set<String> = [
            "version", "id", "lanes", "layers", "chamberCount", "chamberPlace", "arm", "phase", "overlap",
            "adjustableCount", "packetCount", "source", "harmonic", "allowed", "beads", "trapCount", "trap", "budget",
            "impossibleFlag", "settings",
        ]
        #expect(codes == expected, "every load-time reason code (20) is exercised")
    }

    /// Cases with two or more bad values: the first in the validation order wins. Every case holds whether the codes
    /// are checked item by item or code by code (each pair is of different stages, or of one item).
    static func orderRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        cases.append(Refusal(label: "version before id", code: "version",
                             build: { () throws(E) -> Level in try Self.base(id: "Bad", version: 2) }))
        cases.append(Refusal(label: "id before lanes", code: "id",
                             build: { () throws(E) -> Level in try Self.base(id: "Bad", lanes: 9) }))
        cases.append(Refusal(label: "lanes before layers", code: "lanes",
                             build: { () throws(E) -> Level in try Self.base(lanes: 9, layers: 0) }))
        cases.append(Refusal(label: "layers before the chambers", code: "layers",
                             build: { () throws(E) -> Level in try Self.base(layers: 0, chambers: []) }))
        cases.append(Refusal(label: "the chamber count before the packets", code: "chamberCount",
                             build: { () throws(E) -> Level in try Self.base(chambers: [], packets: []) }))
        cases.append(chamberCase("place before arm in one chamber", [chamber(5, 1, 7, 9)], "chamberPlace"))
        cases.append(chamberCase("arm before phase in one chamber", [chamber(0, 1, 7, 9)], "arm"))
        cases.append(chamberCase("phase before overlap", [chamber(0, 1, 0, 0), chamber(1, 1, 0, 9)], "phase"))
        cases.append(chamberCase("arm before overlap", [chamber(0, 1, 0, 0), chamber(1, 1, 5, 0)], "arm"))
        cases.append(Refusal(label: "overlap before the adjustable count", code: "overlap",
                             build: { () throws(E) -> Level in
                                 try Self.base(lanes: 6, layers: 8,
                                               chambers: Self.spread(9) + [Self.chamber(1, 1, 0, 0)])
                             }))
        cases.append(Refusal(label: "the adjustable count before the packets", code: "adjustableCount",
                             build: { () throws(E) -> Level in
                                 try Self.base(lanes: 6, layers: 8, chambers: Self.spread(9), packets: [])
                             }))
        cases.append(packetCase("source before harmonic in one packet", replacingB(packet(7, 9, [1], [[3, 0]])),
                                "source"))
        cases.append(packetCase("harmonic before allowed in one packet", replacingB(packet(2, 9, [3, 1], [[3, 0]])),
                                "harmonic"))
        cases.append(packetCase("allowed before beads in one packet", replacingB(packet(2, 3, [3, 3], [])),
                                "allowed"))
        cases.append(Refusal(label: "the packets before the traps", code: "beads",
                             build: { () throws(E) -> Level in
                                 try Self.base(packets: Self.replacingB(Self.packet(2, 2, [1, 2, 3], [])),
                                               traps: [Self.facet(9, 9)])
                             }))
        cases.append(Refusal(label: "the trap count before the budget", code: "trapCount",
                             build: { () throws(E) -> Level in
                                 var thirteen: [PrismFacet] = []
                                 for _ in 0..<13 { thirteen.append(Self.facet(9, 9)) }
                                 return try Self.base(traps: thirteen, budget: 0)
                             }))
        cases.append(Refusal(label: "a trap before the budget", code: "trap",
                             build: { () throws(E) -> Level in try Self.base(traps: [Self.facet(3, 2)], budget: 0) }))
        cases.append(Refusal(label: "the budget before the impossible flag", code: "budget",
                             build: { () throws(E) -> Level in
                                 try Self.base(chambers: [Self.chamber(0, 1, 2, 3, fixed: true)],
                                               packets: [Self.packet(0, 1, [1], [[3, 2]])], budget: 0,
                                               certifiedImpossible: true)
                             }))
        cases.append(Refusal(label: "the budget before the settings", code: "budget",
                             build: { () throws(E) -> Level in
                                 try Self.base(lanes: 6, layers: 8, chambers: Self.spread(8),
                                               packets: Self.threePackets([[1, 2, 3, 4], [1, 2, 3, 4], [1, 2, 3, 4]]),
                                               traps: [], budget: 0)
                             }))
        return cases
    }

    @Test func refusalsFollowTheValidationOrder() {
        for refusalCase in Self.orderRefusals() {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error?.reasonCode == "r3-g08." + refusalCase.code,
                    "\(refusalCase.label): \(error?.reasonCode ?? "accepted")")
        }
    }

    @Test func edgesThatAreAccepted() throws {
        let edge: Level = try Self.base(lanes: 6, layers: 8, chambers: Self.spread(8),
                                        packets: Self.threePackets([[1, 2, 3, 4], [1, 2, 3], [1]]), traps: [])
        #expect(edge.settingCount == 786_432, "8 adjustable chambers and 4 · 3 harmonics: 786,432 settings load")
        var twentyFour: [PrismChamber] = []
        for layer in 1...8 {
            for lane in [0, 2, 4] { twentyFour.append(Self.chamber(lane, layer, 0, 0, fixed: true)) }
        }
        let crowded: Level = try Self.base(lanes: 6, layers: 8, chambers: twentyFour,
                                           packets: [Self.packet(0, 1, [1, 2, 3, 4], [[1, 0]])], traps: [])
        #expect(crowded.chambers.count == 24 && crowded.settingCount == 4, "24 fixed chambers")
        var eight: [[Int]] = []
        for layer in 1...8 { eight.append([layer, layer % 2]) }
        var twelve: [PrismFacet] = []
        for layer in 1...6 {
            twelve.append(Self.facet(layer, 2))
            twelve.append(Self.facet(layer, 3))
        }
        let full: Level = try Self.base(lanes: 4, layers: 8, chambers: [Self.chamber(0, 1, 1, 0)],
                                        packets: [Self.packet(0, 1, [1], eight)], traps: twelve, budget: 60)
        #expect(full.packets[0].beads.count == 8 && full.traps.count == 12, "8 beads, 12 traps, budget 60")
        let fixedOnly: Level = try Self.still()
        #expect(fixedOnly.settingCount == 1 && !fixedOnly.certifiedImpossible, "nothing to turn loads unflagged")
        let flaggedByHarmonic: Level = try Self.base(chambers: [Self.chamber(0, 1, 2, 3, fixed: true)],
                                                     certifiedImpossible: true)
        #expect(flaggedByHarmonic.certifiedImpossible, "an adjustable harmonic is enough for the flag")
        let minimal: Level = try Self.base(id: String(repeating: "z", count: 32), lanes: 2, layers: 1,
                                           chambers: [Self.chamber(0, 1, 0, 0)],
                                           packets: [Self.packet(1, 4, [4], [[1, 1]])], traps: [], budget: 1)
        #expect(minimal.lanes == 2 && minimal.layers == 1 && minimal.id.count == 32, "the smallest crystal")
    }

    // MARK: Decoding

    @Test func decodeRefusesEveryNonCanonicalOrUnknownForm() throws {
        let text: String = Self.smallText
        #expect(Self.decodeRefusal(text) == nil, "the canonical form decodes")
        let unreadable: E? = Self.decodeRefusal("not json")
        #expect(unreadable?.reasonCode == "r3-g08.encoding" && unreadable?.detail == "unreadable")
        #expect(Self.decodeRefusal("")?.detail == "unreadable")
        let newer: String = text.replacingOccurrences(of: "\"version\":1", with: "\"version\":2")
        #expect(Self.decodeRefusal(newer)?.reasonCode == "r3-g08.version")
        let noBudget: String = text.replacingOccurrences(of: "\"budget\":6,", with: "")
        #expect(Self.decodeRefusal(noBudget)?.detail == "unreadable", "a missing field")
        let stringBudget: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\":\"6\"")
        #expect(Self.decodeRefusal(stringBudget)?.detail == "unreadable", "a mistyped field")
        let budget: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\":61")
        #expect(Self.decodeRefusal(budget)?.reasonCode == "r3-g08.budget", "decoding re-checks the rules")
        let lanes: String = text.replacingOccurrences(of: "\"lanes\":3", with: "\"lanes\":7")
        #expect(Self.decodeRefusal(lanes)?.reasonCode == "r3-g08.lanes")
        let arm: String = text.replacingOccurrences(of: "\"arm\":2,", with: "\"arm\":4,")
        #expect(Self.decodeRefusal(arm)?.reasonCode == "r3-g08.arm")
        let trap: String = text.replacingOccurrences(of: "\"traps\":[{\"lane\":0,\"layer\":2}]",
                                                     with: "\"traps\":[{\"lane\":2,\"layer\":3}]")
        #expect(Self.decodeRefusal(trap)?.reasonCode == "r3-g08.trap", "a trap on a bead")
        let spaced: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\": 6")
        let noncanonical: E? = Self.decodeRefusal(spaced)
        #expect(noncanonical?.reasonCode == "r3-g08.encoding" && noncanonical?.detail == "noncanonical", "whitespace")
        let noLineFeed: String = String(text.dropLast())
        #expect(Self.decodeRefusal(noLineFeed)?.detail == "noncanonical", "no final LF")
        let crlf: String = String(text.dropLast()) + "\r\n"
        #expect(Self.decodeRefusal(crlf)?.detail == "noncanonical", "a CR LF ending")
        let extra: String = text.replacingOccurrences(of: "\"budget\":6,", with: "\"budget\":6,\"bonus\":1,")
        #expect(Self.decodeRefusal(extra)?.detail == "noncanonical", "an unknown key")
        let reordered: String = text.replacingOccurrences(of: "{\"lane\":0,\"layer\":2}",
                                                          with: "{\"layer\":2,\"lane\":0}")
        #expect(Self.decodeRefusal(reordered)?.detail == "noncanonical", "unsorted keys")
        let derived: String = text.replacingOccurrences(of: "\"harmonic\":1,\"source\":0}",
                                                        with: "\"harmonic\":1,\"isAdjustable\":false,\"source\":0}")
        #expect(Self.decodeRefusal(derived)?.detail == "noncanonical", "a derived field is not stored")
    }

    @Test func decodeKeepsTheCertifiedFlag() throws {
        let flagged: String = Self.smallText.replacingOccurrences(of: "\"certifiedImpossible\":false",
                                                                  with: "\"certifiedImpossible\":true")
        let decoded: Level = try Level.decode(Data(flagged.utf8))
        #expect(decoded.certifiedImpossible, "the flag round-trips")
        #expect(decoded.canonicalData() == Data(flagged.utf8))
        let plain: Level = try Self.fxSmall()
        #expect(decoded.fingerprint != plain.fingerprint, "the flag is part of the fingerprint")
        let one: Level = try Self.cxOneHarmonic()
        #expect(try Level.decode(one.canonicalData()) == one)
    }
}
