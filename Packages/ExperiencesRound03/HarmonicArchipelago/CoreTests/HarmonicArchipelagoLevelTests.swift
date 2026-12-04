// HarmonicArchipelagoLevelTests — feature R03-G04-01 T-R03G0401-007 (FR-R03G0401-001 … 003; SC-R03G0401-001, 002;
// clarifications 1 … 3 and the second pass). The level ranges, ten fixed levels that round-trip byte for byte with
// pinned fingerprints, the canonical stored form (sorted keys, no whitespace, one LF), every refusal with its field and
// reason code in the stated validation order, decode refusals for unreadable, newer-schema, wrong-hold, re-checked and
// non-canonical bytes, and the `Codable` conformance.
//
// Pinning rule (tasks.md T-R03G0401-007): a pinned value "RECORD" prints the computed fingerprint and records an issue;
// the lead pins the value after two host runs agree. Fixtures: `ArchipelagoFixtures`. Explicit types, plain loops,
// fixed values only.
import Foundation
import Testing
import VisualCoreMath
@testable import HarmonicArchipelagoCore

@Suite struct HarmonicArchipelagoLevelTests {
    typealias Level = HarmonicArchipelagoLevel
    typealias E = HarmonicArchipelagoError
    typealias F = ArchipelagoFixtures

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned fingerprints of ``ArchipelagoFixtures/fixtures()``, in order, recorded on 2026-12-04 from two
    /// agreeing host runs; a value of "RECORD" would print the computed fingerprint and record an issue.
    static let pinnedFingerprints: [String] = [
        "889688a82354618211c60334469c7370987d6448a7d1ac93acbeb834634f22ca", // ha-01-span
        "e2bc9f4a24fdebf07b44e4687eb831984bbb6619da5224780fd0489632e940fe", // ha-02-order
        "3a54d76d3b7f530d4999f7f1bcfc53fe4eb6ba69f35c4110220ab30e6499a43b", // ha-03-pair
        "b03b389930152ac2a89f8925a47c82998ca0388cd48b018f75b65b087f3d4be5", // ha-04-graze
        "22db75637a8fd0fa3aff946ea117731b7d93709cccc719f07fe402bd43bac611", // ha-05-cross
        "e1606cbe86eb62f08dfbc0b1ca177170b988dbe344e9bf5b9f6b154985407c8c", // ha-06-shared
        "946ae455284929a4a4f6f84e1477cb57aae00dacb4ef61412a79fe11095e01ca", // ha-07-drift
        "ae4867fcf40de6febc31536ebdaf807d5be9f9e3e901517892fc3354073c2a05", // ha-08-wide
        "b56b42d0f6b6cc07ef73bcf7769a5adeca4589fd451a868627c9780772b2ecd4", // ha-09-maximal
        "353958cb80dd315b4f185587d7d1142f2b621163634d57c78ecd3a659875783b", // ha-10-impossible
    ]

    // MARK: Helpers

    /// The refusal `body` throws, or nil when it succeeds.
    static func refusal(_ body: () throws(HarmonicArchipelagoError) -> Level) -> HarmonicArchipelagoError? {
        do {
            _ = try body()
            return nil
        } catch {
            return error
        }
    }

    /// The decode refusal of `text` (UTF-8), or nil when it decodes.
    static func decodeRefusal(_ text: String) -> HarmonicArchipelagoError? {
        do {
            _ = try Level.decode(Data(text.utf8))
            return nil
        } catch {
            return error
        }
    }

    /// `list` with entry `index` replaced by `value`.
    static func replacing<T>(_ list: [T], at index: Int, with value: T) -> [T] {
        var copy: [T] = list
        copy[index] = value
        return copy
    }

    /// The smallest stored-form level: two islands (the first adjustable by mode only), one bridge with one fixed
    /// mode, one stone, one sphere volume, budget 1.
    static func form() throws(HarmonicArchipelagoError) -> Level {
        let islands: [ArchipelagoIsland] = [
            F.island(F.point(0, 0, 0), amplitude: 2, modes: [1, 2], startMode: 1, steps: 1),
            F.island(F.point(8, 0, 0), amplitude: 4, modes: [3], steps: 1, phase: 65_535),
        ]
        return try Level(id: "ha-form", islands: islands, bridges: [F.bridge(0, 1, fixed: [F.mode(1, 2, 7)])],
                         stones: [F.stone(0, 0, F.point(4, 0, 0), radius: 1)],
                         volumes: [F.volume(F.point(1, 2, 3), F.point(1, 2, 3), radius: 5)], budget: 1)
    }

    /// The canonical text of ``form()``.
    static let formText: String = "{"
        + "\"bridges\":[{\"fixed\":[{\"amplitude\":2,\"mode\":1,\"phase\":7}],\"from\":0,\"segments\":8,\"to\":1}],"
        + "\"budget\":1,\"certifiedImpossible\":false,\"clearance\":0,\"drift\":0,\"hold\":7,\"id\":\"ha-form\","
        + "\"islands\":[{\"amplitude\":2,\"anchor\":{\"x\":0,\"y\":0,\"z\":0},\"modes\":[1,2],\"phase\":0,"
        + "\"startMode\":1,\"startStep\":0,\"steps\":1},"
        + "{\"amplitude\":4,\"anchor\":{\"x\":8,\"y\":0,\"z\":0},\"modes\":[3],\"phase\":65535,"
        + "\"startMode\":0,\"startStep\":0,\"steps\":1}],"
        + "\"schema\":1,"
        + "\"stones\":[{\"bridge\":0,\"centre\":{\"x\":4,\"y\":0,\"z\":0},\"order\":0,\"radius\":1}],"
        + "\"volumes\":[{\"a\":{\"x\":1,\"y\":2,\"z\":3},\"b\":{\"x\":1,\"y\":2,\"z\":3},\"radius\":5}]}\n"

    // MARK: Ranges

    @Test func rangesAndConstants() {
        #expect(Level.schema == 1)
        #expect(Level.hold == 7)
        #expect(Level.maxIDLength == 64)
        #expect(Level.islandCounts == 2...8)
        #expect(Level.anchorPlane == -200_000...200_000)
        #expect(Level.anchorHeights == 0...400_000)
        #expect(Level.amplitudes == 2...32_768)
        #expect(Level.modeNumbers == 1...8)
        #expect(Level.stepCounts == [1, 4, 8, 16])
        #expect(Level.phases == 0...65_535)
        #expect(Level.bridgeCounts == 1...8)
        #expect(Level.segmentCounts == [8, 16, 32])
        #expect(Level.maxFixedModes == 2)
        #expect(Level.maxStones == 24)
        #expect(Level.maxStonesPerBridge == 6)
        #expect(Level.maxVolumes == 16)
        #expect(Level.maxCoordinate == 1_000_000)
        #expect(Level.radii == 1...100_000)
        #expect(Level.clearances == 0...100_000)
        #expect(Level.drifts == 0...512)
        #expect(Level.budgets == 1...50)
    }

    @Test func startSettingsControlsAndTouchingBridges() throws {
        let levels: [Level] = try F.fixtures()
        #expect(levels[0].startSettings == F.settings([1, 0], [2, 0]))
        #expect(levels[0].adjustableIslands == [0])
        #expect(levels[4].adjustableIslands == [0])
        #expect(levels[4].bridges(touching: 0) == [0])
        #expect(levels[5].bridges(touching: 0) == [0, 1], "the shared island drives both bridges")
        #expect(levels[5].bridges(touching: 2) == [1])
        #expect(levels[7].startSettings == F.settings([2, 0, 0, 7, 0], [3, 5, 0, 0, 0]))
        #expect(levels[7].adjustableIslands == [0, 1, 3])
        #expect(levels[7].bridges(touching: 3) == [1, 2])
        #expect(levels[7].bridges(touching: 9) == [])
        #expect(levels[8].adjustableIslands.count == 8)
        let quiet: ArchipelagoIsland = F.quiet(F.east)
        #expect(!quiet.isAdjustable && !quiet.hasModeControl && !quiet.hasPhaseControl)
        let phaseOnly: ArchipelagoIsland = F.driver(F.west, modes: [1])
        #expect(phaseOnly.isAdjustable && !phaseOnly.hasModeControl && phaseOnly.hasPhaseControl)
        let modeOnly: ArchipelagoIsland = F.driver(F.west, steps: 1)
        #expect(modeOnly.isAdjustable && modeOnly.hasModeControl && !modeOnly.hasPhaseControl)
    }

    // MARK: Round trips and fingerprints

    @Test func tenLevelsRoundTripByteForByte() throws {
        let levels: [Level] = try F.fixtures()
        #expect(levels.count == 10)
        var islandCounts: Set<Int> = []
        var bridgeCounts: Set<Int> = []
        var segmentCounts: Set<Int> = []
        var seen: Set<String> = []
        for index in 0..<levels.count {
            let level: Level = levels[index]
            islandCounts.insert(level.islands.count)
            bridgeCounts.insert(level.bridges.count)
            for bridge in level.bridges { segmentCounts.insert(bridge.segments) }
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
                print("HarmonicArchipelagoLevelTests pin \(index) \(level.id): \(level.fingerprint)")
                Issue.record("fingerprint of \(level.id) not pinned yet: \(level.fingerprint)")
            } else {
                #expect(level.fingerprint == pinned, "pinned fingerprint of \(level.id)")
            }
        }
        #expect(seen.count == 10, "ten distinct fingerprints")
        #expect(islandCounts.contains(2) && islandCounts.contains(8), "2 … 8 islands")
        #expect(bridgeCounts.contains(1) && bridgeCounts.contains(8), "1 … 8 bridges")
        #expect(segmentCounts == [8, 16, 32], "all three segment counts")
    }

    @Test func storedFormIsSortedCompactJSON() throws {
        let level: Level = try Self.form()
        let text: String = String(decoding: level.canonicalData(), as: UTF8.self)
        #expect(text == Self.formText)
        #expect(try Level.decode(Data(Self.formText.utf8)) == level)
        let flagged: Level = try F.impossible()
        let flaggedText: String = String(decoding: flagged.canonicalData(), as: UTF8.self)
        #expect(flaggedText.contains("\"certifiedImpossible\":true"))
        #expect(flaggedText.contains("\"bridges\":[{\"fixed\":[],\"from\":0,\"segments\":8,\"to\":1}]"))
    }

    @Test func codableConformanceMatchesTheStoredForm() throws {
        let level: Level = try F.wide()
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        var bytes: Data = try encoder.encode(level)
        bytes.append(0x0A)
        #expect(bytes == level.canonicalData(), "Codable writes the canonical keys")
        #expect(try JSONDecoder().decode(Level.self, from: bytes) == level)
        let broken: String = String(decoding: level.canonicalData(), as: UTF8.self)
            .replacingOccurrences(of: "\"budget\":30", with: "\"budget\":51")
        var refused: HarmonicArchipelagoError? = nil
        do {
            _ = try JSONDecoder().decode(Level.self, from: Data(broken.utf8))
        } catch {
            refused = error as? HarmonicArchipelagoError
        }
        #expect(refused?.code == "r3-g04.budget", "Codable decoding re-checks the rules")
        let bridge: ArchipelagoBridge = level.bridges[1]
        let bridgeBytes: Data = try encoder.encode(bridge)
        #expect(try JSONDecoder().decode(ArchipelagoBridge.self, from: bridgeBytes) == bridge)
        let badMode: String = String(decoding: bridgeBytes, as: UTF8.self)
            .replacingOccurrences(of: "\"mode\":6", with: "\"mode\":9")
        #expect(throws: (any Error).self) {
            _ = try JSONDecoder().decode(ArchipelagoBridge.self, from: Data(badMode.utf8))
        }
    }

    // MARK: Refusals

    /// One refusal case: a label, the expected field and the build that must throw it.
    struct Refusal {
        let label: String
        let field: String
        let build: () throws(HarmonicArchipelagoError) -> Level
    }

    /// Id and island refusals.
    static func islandRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        cases.append(Refusal(label: "id not a slug", field: "id",
                             build: { () throws(E) -> Level in try F.base(id: "HA_01") }))
        cases.append(Refusal(label: "empty id", field: "id", build: { () throws(E) -> Level in try F.base(id: "") }))
        let long: String = String(repeating: "a", count: 65)
        cases.append(Refusal(label: "id of 65", field: "id", build: { () throws(E) -> Level in try F.base(id: long) }))
        let one: [ArchipelagoIsland] = [F.spanIslands[0]]
        cases.append(Refusal(label: "1 island", field: "islands",
                             build: { () throws(E) -> Level in try F.base(islands: one) }))
        var nine: [ArchipelagoIsland] = F.spanIslands
        for x in 1...7 { nine.append(F.quiet(F.point(x, 0, 0))) }
        cases.append(Refusal(label: "9 islands", field: "islands",
                             build: { () throws(E) -> Level in try F.base(islands: nine) }))
        let driverCases: [(label: String, island: ArchipelagoIsland, field: String)] = [
            ("an anchor at x 200,001", F.driver(F.point(200_001, 0, 0)), "island.anchor"),
            ("an anchor at y -200,001", F.driver(F.point(0, -200_001, 0)), "island.anchor"),
            ("an anchor at z -1", F.driver(F.point(0, 0, -1)), "island.anchor"),
            ("an anchor at z 400,001", F.driver(F.point(0, 0, 400_001)), "island.anchor"),
            ("an odd amplitude", F.driver(F.west, amplitude: 3), "island.amplitude"),
            ("amplitude 0", F.driver(F.west, amplitude: 0), "island.amplitude"),
            ("amplitude 32,770", F.driver(F.west, amplitude: 32_770), "island.amplitude"),
            ("a mode 0", F.driver(F.west, modes: [0, 1]), "island.modes"),
            ("a mode 9", F.driver(F.west, modes: [1, 9]), "island.modes"),
            ("an unsorted mode list", F.driver(F.west, modes: [3, 1]), "island.modes"),
            ("a repeated mode", F.driver(F.west, modes: [2, 2]), "island.modes"),
            ("an empty mode list", F.driver(F.west, modes: []), "island.modes"),
            ("a start mode past the list", F.driver(F.west, startMode: 2), "island.startMode"),
            ("a start mode of -1", F.driver(F.west, startMode: -1), "island.startMode"),
            ("3 steps", F.driver(F.west, steps: 3), "island.steps"),
            ("32 steps", F.driver(F.west, steps: 32), "island.steps"),
            ("a start step past the ring", F.driver(F.west, startStep: 4), "island.startStep"),
            ("a start step of -1", F.driver(F.west, startStep: -1), "island.startStep"),
            ("phase 65,536", F.island(F.west, amplitude: 2, modes: [1, 2], steps: 1, phase: 65_536), "island.phase"),
            ("phase -1", F.island(F.west, amplitude: 2, modes: [1, 2], steps: 1, phase: -1), "island.phase"),
        ]
        for driverCase in driverCases {
            let islands: [ArchipelagoIsland] = replacing(F.spanIslands, at: 0, with: driverCase.island)
            cases.append(Refusal(label: driverCase.label, field: driverCase.field,
                                 build: { () throws(E) -> Level in try F.base(islands: islands) }))
        }
        let fixedOnly: [ArchipelagoIsland] = [F.quiet(F.west), F.quiet(F.east)]
        cases.append(Refusal(label: "no adjustable island", field: "adjustable",
                             build: { () throws(E) -> Level in try F.base(islands: fixedOnly) }))
        return cases
    }

    /// Bridge refusals.
    static func bridgeRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        let three: [ArchipelagoIsland] = F.spanIslands + [F.quiet(F.north)]
        cases.append(Refusal(label: "0 bridges", field: "bridges",
                             build: { () throws(E) -> Level in try F.base(bridges: [], stones: []) }))
        var nine: [ArchipelagoBridge] = []
        for _ in 0..<9 { nine.append(F.bridge(0, 1)) }
        cases.append(Refusal(label: "9 bridges", field: "bridges",
                             build: { () throws(E) -> Level in try F.base(bridges: nine) }))
        let bridgeCases: [(label: String, bridges: [ArchipelagoBridge], field: String)] = [
            ("a bridge to a missing island", [F.bridge(0, 2)], "bridge.island"),
            ("a bridge from island -1", [F.bridge(-1, 1)], "bridge.island"),
            ("a bridge to itself", [F.bridge(1, 1)], "bridge.self"),
            ("segments 12", [F.bridge(0, 1, segments: 12)], "bridge.segments"),
            ("segments 64", [F.bridge(0, 1, segments: 64)], "bridge.segments"),
            ("3 fixed modes", [F.bridge(0, 1, fixed: [F.mode(1, 2, 0), F.mode(2, 2, 0), F.mode(3, 2, 0)])],
             "bridge.fixed"),
        ]
        for bridgeCase in bridgeCases {
            let bridges: [ArchipelagoBridge] = bridgeCase.bridges
            cases.append(Refusal(label: bridgeCase.label, field: bridgeCase.field,
                                 build: { () throws(E) -> Level in try F.base(bridges: bridges) }))
        }
        let pairCases: [(label: String, bridges: [ArchipelagoBridge])] = [
            ("a repeated pair", [F.bridge(0, 1), F.bridge(1, 2), F.bridge(0, 1)]),
            ("a repeated pair in the other direction", [F.bridge(0, 1), F.bridge(1, 0)]),
        ]
        for pairCase in pairCases {
            let bridges: [ArchipelagoBridge] = pairCase.bridges
            cases.append(Refusal(label: pairCase.label, field: "bridge.pair",
                                 build: { () throws(E) -> Level in try F.base(islands: three, bridges: bridges) }))
        }
        return cases
    }

    /// Stone, volume, clearance, drift, budget and order refusals.
    static func restRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        let crest: GridPoint = F.crestStone.centre
        let stoneCases: [(label: String, stones: [ArchipelagoStone], field: String)] = [
            ("a stone order that skips", [F.stone(0, 0, crest, radius: 9), F.stone(0, 2, crest, radius: 9)],
             "stone.order"),
            ("a stone order that repeats", [F.stone(0, 0, crest, radius: 9), F.stone(0, 0, crest, radius: 9)],
             "stone.order"),
            ("a stone order that starts at 1", [F.stone(0, 1, crest, radius: 9)], "stone.order"),
            ("a stone on a missing bridge", [F.stone(1, 0, crest, radius: 9)], "stone.bridge"),
            ("a stone radius of 0", [F.stone(0, 0, crest, radius: 0)], "stone.radius"),
            ("a stone radius of 100,001", [F.stone(0, 0, crest, radius: 100_001)], "stone.radius"),
            ("a stone centre at 1,000,001", [F.stone(0, 0, F.point(0, 0, 1_000_001), radius: 9)], "stone.centre"),
        ]
        for stoneCase in stoneCases {
            let stones: [ArchipelagoStone] = stoneCase.stones
            cases.append(Refusal(label: stoneCase.label, field: stoneCase.field,
                                 build: { () throws(E) -> Level in try F.base(stones: stones) }))
        }
        var seven: [ArchipelagoStone] = []
        for order in 0..<7 { seven.append(F.stone(0, order, crest, radius: 9)) }
        cases.append(Refusal(label: "7 stones on one bridge", field: "stone.count",
                             build: { () throws(E) -> Level in try F.base(stones: seven) }))
        var many: [ArchipelagoStone] = []
        for order in 0..<25 { many.append(F.stone(0, order, crest, radius: 9)) }
        cases.append(Refusal(label: "25 stones", field: "stones",
                             build: { () throws(E) -> Level in try F.base(stones: many) }))
        var seventeen: [ArchipelagoVolume] = []
        for _ in 0..<17 { seventeen.append(F.sideCapsule) }
        cases.append(Refusal(label: "17 volumes", field: "volumes",
                             build: { () throws(E) -> Level in try F.base(volumes: seventeen) }))
        let zero: ArchipelagoVolume = F.volume(F.west, F.east, radius: 0)
        cases.append(Refusal(label: "a volume radius of 0", field: "volume.radius",
                             build: { () throws(E) -> Level in try F.base(volumes: [zero]) }))
        let far: ArchipelagoVolume = F.volume(F.west, F.point(-1_000_001, 0, 0), radius: 5)
        cases.append(Refusal(label: "a volume end at -1,000,001", field: "volume.point",
                             build: { () throws(E) -> Level in try F.base(volumes: [far]) }))
        let scalars: [(label: String, field: String, build: () throws(E) -> Level)] = [
            ("clearance 100,001", "clearance", { () throws(E) -> Level in try F.base(clearance: 100_001) }),
            ("clearance -1", "clearance", { () throws(E) -> Level in try F.base(clearance: -1) }),
            ("drift 513", "drift", { () throws(E) -> Level in try F.base(drift: 513) }),
            ("drift -1", "drift", { () throws(E) -> Level in try F.base(drift: -1) }),
            ("budget 0", "budget", { () throws(E) -> Level in try F.base(budget: 0) }),
            ("budget 51", "budget", { () throws(E) -> Level in try F.base(budget: 51) }),
            ("id before budget", "id", { () throws(E) -> Level in try F.base(id: "", budget: 0) }),
            ("islands before bridges", "islands", { () throws(E) -> Level in try F.base(islands: [], bridges: []) }),
            ("bridges before stones", "bridges",
             { () throws(E) -> Level in try F.base(bridges: [], stones: [F.stone(5, 0, crest, radius: 0)]) }),
            ("stones before volumes", "stone.radius",
             { () throws(E) -> Level in try F.base(stones: [F.stone(0, 0, crest, radius: 0)], volumes: [zero]) }),
            ("volumes before clearance", "volume.radius",
             { () throws(E) -> Level in try F.base(volumes: [zero], clearance: -1) }),
            ("clearance before drift", "clearance", { () throws(E) -> Level in try F.base(clearance: -1, drift: -1) }),
            ("drift before budget", "drift", { () throws(E) -> Level in try F.base(drift: -1, budget: 0) }),
        ]
        for scalar in scalars {
            cases.append(Refusal(label: scalar.label, field: scalar.field, build: scalar.build))
        }
        return cases
    }

    @Test func everyRefusalNamesItsField() {
        let cases: [Refusal] = Self.islandRefusals() + Self.bridgeRefusals() + Self.restRefusals()
        #expect(cases.count >= 12)
        for refusalCase in cases {
            let error: HarmonicArchipelagoError? = Self.refusal(refusalCase.build)
            #expect(error?.field == refusalCase.field, "\(refusalCase.label)")
            #expect(error?.code == "r3-g04." + refusalCase.field, "\(refusalCase.label) reason code")
        }
    }

    @Test func limitsAreAccepted() throws {
        let maximal: Level = try F.maximal()
        #expect(maximal.islands.count == 8)
        #expect(maximal.bridges.count == 8)
        #expect(maximal.stones.count == 24)
        #expect(maximal.volumes.count == 16)
        #expect(maximal.clearance == 100_000)
        #expect(maximal.drift == 512)
        #expect(maximal.budget == 50)
        var six: [ArchipelagoStone] = []
        for order in 0..<6 { six.append(F.stone(0, order, F.crestStone.centre, radius: 9)) }
        #expect(Self.refusal { () throws(E) -> Level in try F.base(stones: six) } == nil, "6 stones on one bridge")
        let shuffled: [ArchipelagoStone] = [F.stone(0, 1, F.west, radius: 9), F.stone(0, 0, F.east, radius: 9)]
        #expect(Self.refusal { () throws(E) -> Level in try F.base(stones: shuffled) } == nil,
                "orders may be stored in any order")
        let sphere: ArchipelagoVolume = F.volume(F.point(-1_000_000, 0, 1_000_000), F.point(-1_000_000, 0, 1_000_000),
                                                 radius: 100_000)
        #expect(Self.refusal { () throws(E) -> Level in try F.base(volumes: [sphere]) } == nil, "a = b is a sphere")
        let coincident: Level = try F.coincident()
        #expect(coincident.islands[0].anchor == coincident.islands[3].anchor, "two islands may share an anchor")
        let edge: [ArchipelagoIsland] = [
            F.island(F.point(-200_000, 200_000, 400_000), amplitude: 32_768, modes: [1, 2, 3, 4, 5, 6, 7, 8],
                     startMode: 7, steps: 16, startStep: 15, phase: 65_535),
            F.island(F.point(200_000, -200_000, 0), amplitude: 2, modes: [8], steps: 1),
        ]
        #expect(Self.refusal { () throws(E) -> Level in try F.base(islands: edge, stones: [], volumes: []) } == nil,
                "every island value at its limit")
    }

    // MARK: Decoding

    @Test func decodeRefusesBadBytes() throws {
        let text: String = Self.formText
        #expect(Self.decodeRefusal(text) == nil, "the canonical form decodes")
        #expect(Self.decodeRefusal("not json")?.field == "encoding")
        #expect(Self.decodeRefusal("")?.field == "encoding")
        let newer: String = text.replacingOccurrences(of: "\"schema\":1", with: "\"schema\":2")
        #expect(Self.decodeRefusal(newer)?.code == "r3-g04.schema")
        let older: String = text.replacingOccurrences(of: "\"schema\":1", with: "\"schema\":0")
        #expect(Self.decodeRefusal(older)?.field == "schema")
        let noBudget: String = text.replacingOccurrences(of: "\"budget\":1,", with: "")
        #expect(Self.decodeRefusal(noBudget)?.field == "encoding", "a missing field")
        let hold: String = text.replacingOccurrences(of: "\"hold\":7", with: "\"hold\":6")
        #expect(Self.decodeRefusal(hold)?.code == "r3-g04.hold")
        let broke: String = text.replacingOccurrences(of: "\"budget\":1,", with: "\"budget\":51,")
        #expect(Self.decodeRefusal(broke)?.field == "budget", "decoding re-checks the rules")
        let brokeAndHold: String = broke.replacingOccurrences(of: "\"hold\":7", with: "\"hold\":6")
        #expect(Self.decodeRefusal(brokeAndHold)?.field == "budget", "the budget is checked before the hold")
        let fixedCases: [(from: String, to: String, field: String)] = [
            ("\"mode\":1,\"phase\":7", "\"mode\":9,\"phase\":7", "bridge.fixed.mode"),
            ("\"mode\":1,\"phase\":7", "\"mode\":0,\"phase\":7", "bridge.fixed.mode"),
            ("{\"amplitude\":2,\"mode\":1", "{\"amplitude\":3,\"mode\":1", "bridge.fixed.amplitude"),
            ("{\"amplitude\":2,\"mode\":1", "{\"amplitude\":32770,\"mode\":1", "bridge.fixed.amplitude"),
            ("\"mode\":1,\"phase\":7", "\"mode\":1,\"phase\":65536", "bridge.fixed.phase"),
        ]
        for fixedCase in fixedCases {
            let changed: String = text.replacingOccurrences(of: fixedCase.from, with: fixedCase.to)
            #expect(changed != text)
            #expect(Self.decodeRefusal(changed)?.field == fixedCase.field, "\(fixedCase.to)")
        }
        let badIsland: String = text.replacingOccurrences(of: "\"modes\":[1,2]", with: "\"modes\":[1,9]")
        let badBoth: String = badIsland.replacingOccurrences(of: "\"mode\":1,\"phase\":7",
                                                             with: "\"mode\":9,\"phase\":7")
        #expect(Self.decodeRefusal(badBoth)?.field == "island.modes", "islands are checked before fixed modes")
        let spaced: String = text.replacingOccurrences(of: "\"budget\":1,", with: "\"budget\": 1,")
        #expect(Self.decodeRefusal(spaced)?.field == "encoding", "whitespace is not canonical")
        let noLineFeed: String = String(text.dropLast())
        #expect(Self.decodeRefusal(noLineFeed)?.field == "encoding")
        let crlf: String = String(text.dropLast()) + "\r\n"
        #expect(Self.decodeRefusal(crlf)?.field == "encoding")
        let mistyped: String = text.replacingOccurrences(of: "\"budget\":1,", with: "\"budget\":\"1\",")
        #expect(Self.decodeRefusal(mistyped)?.field == "encoding")
        let huge: String = text.replacingOccurrences(of: "\"budget\":1,", with: "\"budget\":99999999999999999999,")
        #expect(Self.decodeRefusal(huge)?.field == "encoding", "a value beyond Int")
    }

    @Test func aFailureNeverChangesALevel() throws {
        let level: Level = try F.span()
        let before: String = level.fingerprint
        let bytes: Data = level.canonicalData()
        _ = Self.refusal { () throws(E) -> Level in try F.base(id: "ha-01-span", budget: 0) }
        _ = Self.decodeRefusal("not json")
        #expect(level.fingerprint == before)
        #expect(level.canonicalData() == bytes)
    }

    @Test func reasonCodesAreFieldsUnderTheGamePrefix() {
        let fields: [String] = ["schema", "id", "islands", "island.amplitude", "bridge.pair", "stone.order",
                                "volume.radius", "clearance", "drift", "budget", "hold", "encoding"]
        for field in fields {
            let error: HarmonicArchipelagoError = HarmonicArchipelagoError(field: field)
            #expect(error.code == "r3-g04." + field)
            #expect(error.field == field)
        }
    }
}
