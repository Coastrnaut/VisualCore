// PrismSymphonyLevelTests — feature R03-G03-01 T-R03G0301-006 (FR-R03G0301-001 … 003; SC-R03G0301-001, 002;
// clarifications 1 … 5 and the second pass; research D6). The level ranges, ten fixed levels that round-trip byte for
// byte with pinned fingerprints, the canonical stored form (sorted keys, no whitespace, `root` null for any root, one
// LF), every refusal with its error case and reason code in the stated validation order, the implied neighbour pairs,
// and decode refusals for unreadable, newer-schema, wrong-hold, re-checked and non-canonical bytes.
//
// Pinning rule (tasks.md T-R03G0301-006): a pinned value "RECORD" prints the computed fingerprint and records an issue;
// the lead pins the value after two host runs agree. The fixtures are the levels the field tests judge (triad, clash,
// shared, listed, augmented) plus levels at the limits. Explicit types, plain loops, fixed values only.
import Foundation
import Testing
import VisualCoreMath
@testable import PrismSymphonyCore

@Suite struct PrismSymphonyLevelTests {
    typealias Level = PrismSymphonyLevel
    typealias E = PrismSymphonyError

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned fingerprints of ``fixtures()``, in order. "RECORD" until the lead pins the values printed by two
    /// agreeing host runs; the test records an issue for every value still "RECORD".
    static let pinnedFingerprints: [String] = [
        "b30ba1e871a55759bdddf6a0befcaff446e1dea9dbf990ed1211ba8e58329df5", // ps-01-triad
        "c47a7b4f64483deca5c24ce232fc7ed8d04edf2fccf7b09d61a51db722a40116", // ps-02-clash
        "d1530c66d5030c9dc10a52806e905bcc8d4708e3e77ad3b49b93d17dfa3fd7eb", // ps-03-shared
        "2dc53805c183380c379528f64a03e2e24dbef6b5b402316c8bcbf7d39c05845e", // ps-04-listed
        "60c47fe0fc88d43f0f49e018e851fe414a26a8589d082fe751d999204150972e", // ps-05-augmented
        "5a37e7afd39671bee82e0482b63151bafda5e465edf576f9f071f4ef01cf0361", // 6 (minimal)
        "687e6ec1d6165c7d9a23e1ab05ccbb1534ef1c85057e7228ebba58fcb8c81d79", // ps-07-chain
        "ab48541559c6235f1d0e6d3bcdc2338d6de1538cb78960f8f98e29bdb2830fc3", // ps-08-impossible
        "fb83f7de3a8df211323b3bdea2c99e7b643c4b4ef00d10360c27b750b8cbc1ec", // ps-09-maximal-…
        "b9a62e624ab6338b9c557b13c9fb3d6b24d286e50e391671a0a6f7901fa0ec5d", // ps-10-wide
    ]

    // MARK: Builders

    /// A prism over `allowed` from index `start`.
    static func prism(_ allowed: [Int], start: Int = 0) -> SpectralPrism {
        SpectralPrism(allowed: allowed, start: start)
    }

    /// A voice from `source` along `path`.
    static func voice(_ source: Int, _ path: [Int]) -> SpectralVoice {
        SpectralVoice(source: source, path: path)
    }

    /// The position k of voice v.
    static func pos(_ voice: Int, _ k: Int) -> VoicePosition {
        VoicePosition(voice: voice, k: k)
    }

    /// The pair of positions (va, ka) and (vb, kb).
    static func pair(_ va: Int, _ ka: Int, _ vb: Int, _ kb: Int) -> NeighbourPair {
        NeighbourPair(a: VoicePosition(voice: va, k: ka), b: VoicePosition(voice: vb, k: kb))
    }

    /// A junction at `at` sounding `kind` at `root` (nil: any root).
    static func junction(_ at: [Int], _ kind: ChordKind, _ root: Int?) -> ChordJunction {
        ChordJunction(at: at, kind: kind, root: root)
    }

    /// The triad prisms: P0 [1, 2, 3] (A), P1 [1, 3, 5] (B), P2 [3, 5, 7] (C), P3 [9, 10] (A), P4 [8] (B), P5 [9] (C).
    static let triadPrisms: [SpectralPrism] = [
        prism([1, 2, 3]), prism([1, 3, 5]), prism([3, 5, 7]), prism([9, 10]), prism([8]), prism([9]),
    ]

    /// The triad voices: A from 10 through P0, P3; B from 1 through P1, P4; C from 2 through P2, P5 (no shared prism).
    static let triadVoices: [SpectralVoice] = [voice(10, [0, 3]), voice(1, [1, 4]), voice(2, [2, 5])]

    /// The triad junctions: C major (root 0) after one prism, a minor chord at any root at the path ends.
    static let triadJunctions: [ChordJunction] = [
        junction([1, 1, 1], .major, 0), junction([2, 2, 2], .minor, nil),
    ]

    /// The triad level with any part replaced. Its only solving setting is [1, 1, 1, 0, 0, 0]: hues A 10, 0, 9;
    /// B 1, 4, 0; C 2, 7, 4 (C major, then A minor at root 9).
    static func base(id: String = "ps-base", prisms: [SpectralPrism] = triadPrisms,
                     voices: [SpectralVoice] = triadVoices, junctions: [ChordJunction] = triadJunctions,
                     neighbours: [NeighbourPair] = [], budget: Int = 10,
                     impossible: Bool = false) throws(PrismSymphonyError) -> Level {
        try Level(id: id, prisms: prisms, voices: voices, junctions: junctions, neighbours: neighbours, budget: budget,
                  certifiedImpossible: impossible)
    }

    /// The clash pairs: (C, 0)–(A, 0) never conflicts; (A, 1)–(B, 2) carries hue 0 twice at the triad's witness.
    static let clashPairs: [NeighbourPair] = [pair(2, 0, 0, 0), pair(0, 1, 1, 2)]

    /// The shared prisms: P0 [1, 2, 3] (A), P1 [2, 3, 4] (B), P2 [5] shared by A and B, P3 [4, 5, 7] (C), P4 [4] (A),
    /// P5 [7] (B).
    static let sharedPrisms: [SpectralPrism] = [
        prism([1, 2, 3]), prism([2, 3, 4]), prism([5]), prism([4, 5, 7]), prism([4]), prism([7]),
    ]

    /// The shared level: A from 0 through P0, P2, P4; B from 0 through P1, P2, P5; C from 0 through P3; one major
    /// junction at any root at the ends [3, 3, 1]. P2 implies the pair (A, 2)–(B, 2). Wins at roots 10, 3 and 0.
    static func shared(id: String, neighbours: [NeighbourPair] = []) throws(PrismSymphonyError) -> Level {
        try Level(id: id, prisms: sharedPrisms,
                  voices: [voice(0, [0, 2, 4]), voice(0, [1, 2, 5]), voice(0, [3])],
                  junctions: [junction([3, 3, 1], .major, nil)], neighbours: neighbours, budget: 8)
    }

    /// The augmented level: A from 0 through P0 [4, 5], B from 4 through P1 [4], C from 8 through P2 [4]; an augmented
    /// junction at any root at the sources and one at root 4 at the ends.
    static func augmented() throws(PrismSymphonyError) -> Level {
        try Level(id: "ps-05-augmented", prisms: [prism([4, 5]), prism([4]), prism([4])],
                  voices: [voice(0, [0]), voice(4, [1]), voice(8, [2])],
                  junctions: [junction([0, 0, 0], .augmented, nil), junction([1, 1, 1], .augmented, 4)],
                  neighbours: [], budget: 3)
    }

    /// The smallest level: one prism [1, 2] at index 1 on every voice, sources 0, 4, 7, a major junction at any root
    /// at the ends, budget 1 and the one-character id "6".
    static func minimal() throws(PrismSymphonyError) -> Level {
        try Level(id: "6", prisms: [prism([1, 2], start: 1)], voices: [voice(0, [0]), voice(4, [0]), voice(7, [0])],
                  junctions: [junction([1, 1, 1], .major, nil)], neighbours: [], budget: 1)
    }

    /// A chain level: P1 is shared by all three voices (A and B at path index 1, C at index 2); suspended, diminished
    /// (root 3) and quartal junctions; two listed pairs.
    static func chain() throws(PrismSymphonyError) -> Level {
        let prisms: [SpectralPrism] = [
            prism([2, 9], start: 1), prism([1, 4, 6, 10], start: 2), prism([7]), prism([3, 8]), prism([11]),
            prism([5]), prism([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], start: 5),
        ]
        return try Level(id: "ps-07-chain", prisms: prisms,
                         voices: [voice(1, [0, 1, 2]), voice(5, [3, 1, 4]), voice(8, [5, 6, 1])],
                         junctions: [junction([1, 1, 1], .suspended, nil), junction([2, 2, 2], .diminished, 3),
                                     junction([3, 3, 3], .quartal, nil)],
                         neighbours: [pair(0, 0, 2, 0), pair(1, 3, 0, 1)], budget: 20)
    }

    /// The 64-character id of the maximal level.
    static let maximalID: String = "ps-09-maximal-" + String(repeating: "0123456789", count: 5)

    /// A level with every count at its limit: 24 prisms of 11 transfers, paths of 12 (A P0 … P11, B P12 … P23, C P0 …
    /// P5 and P12 … P17), 6 junctions, 32 listed pairs, budget 50 and a 64-character id.
    static func maximal() throws(PrismSymphonyError) -> Level {
        var prisms: [SpectralPrism] = []
        for p in 0..<24 { prisms.append(prism([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], start: p % 11)) }
        var pathA: [Int] = []
        var pathB: [Int] = []
        var pathC: [Int] = []
        for p in 0..<12 { pathA.append(p) }
        for p in 12..<24 { pathB.append(p) }
        for p in 0..<6 { pathC.append(p) }
        for p in 12..<18 { pathC.append(p) }
        let junctions: [ChordJunction] = [
            junction([0, 0, 0], .major, nil), junction([2, 2, 2], .minor, 2), junction([4, 4, 4], .diminished, nil),
            junction([6, 6, 6], .augmented, 4), junction([9, 9, 9], .suspended, nil),
            junction([12, 12, 12], .quartal, 11),
        ]
        var pairs: [NeighbourPair] = []
        for k in 0...12 { pairs.append(pair(0, k, 1, k)) }
        for k in 7...12 { pairs.append(pair(0, k, 2, k)) }
        for k in 0...12 { pairs.append(pair(1, k, 2, k)) }
        return try Level(id: maximalID, prisms: prisms, voices: [voice(0, pathA), voice(11, pathB), voice(5, pathC)],
                         junctions: junctions, neighbours: pairs, budget: 50)
    }

    /// A wide level: P0 [11] fixed (B, C), P1 [1 … 11] from index 10 (A, C); a minor junction at root 11; budget 50.
    static func wide() throws(PrismSymphonyError) -> Level {
        try Level(id: "ps-10-wide", prisms: [prism([11]), prism([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], start: 10)],
                  voices: [voice(11, [1]), voice(0, [0]), voice(6, [0, 1])],
                  junctions: [junction([1, 1, 2], .minor, 11)], neighbours: [pair(0, 0, 1, 0)], budget: 50)
    }

    /// The ten fixed levels.
    static func fixtures() throws -> [Level] {
        var levels: [Level] = []
        levels.append(try base(id: "ps-01-triad"))
        levels.append(try base(id: "ps-02-clash", neighbours: clashPairs))
        levels.append(try shared(id: "ps-03-shared"))
        levels.append(try shared(id: "ps-04-listed", neighbours: [pair(2, 1, 0, 2)]))
        levels.append(try augmented())
        levels.append(try minimal())
        levels.append(try chain())
        levels.append(try base(id: "ps-08-impossible", impossible: true))
        levels.append(try maximal())
        levels.append(try wide())
        return levels
    }

    /// The refusal `body` throws, or nil when it succeeds.
    static func refusal(_ body: () throws(PrismSymphonyError) -> Level) -> PrismSymphonyError? {
        do {
            _ = try body()
            return nil
        } catch {
            return error
        }
    }

    /// The decode refusal of `text` (UTF-8), or nil when it decodes.
    static func decodeRefusal(_ text: String) -> PrismSymphonyError? {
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

    // MARK: Ranges

    @Test func rangesAndConstants() {
        #expect(Level.schema == 1)
        #expect(Level.hold == 5)
        #expect(Level.voiceCount == 3)
        #expect(Level.maxIDLength == 64)
        #expect(Level.prismCounts == 1...24)
        #expect(Level.allowedCounts == 1...11)
        #expect(Level.transfers == 1...11)
        #expect(Level.hues == 0...11)
        #expect(Level.pathLengths == 1...12)
        #expect(Level.junctionCounts == 1...6)
        #expect(Level.neighbourCounts == 0...32)
        #expect(Level.budgets == 1...50)
        #expect(Self.maximalID.count == Level.maxIDLength)
    }

    @Test func startSettingsAndAdjustablePrisms() throws {
        let levels: [Level] = try Self.fixtures()
        #expect(levels[0].startSettings == PrismSettings(indices: [0, 0, 0, 0, 0, 0]))
        #expect(levels[0].adjustablePrisms == [0, 1, 2, 3])
        #expect(levels[2].adjustablePrisms == [0, 1, 3])
        #expect(levels[4].adjustablePrisms == [0])
        #expect(levels[5].startSettings == PrismSettings(indices: [1]))
        #expect(levels[6].startSettings == PrismSettings(indices: [1, 2, 0, 0, 0, 0, 5]))
        #expect(levels[6].adjustablePrisms == [0, 1, 3, 6])
        #expect(levels[8].adjustablePrisms.count == 24)
        #expect(levels[9].startSettings == PrismSettings(indices: [0, 10]))
        #expect(levels[9].adjustablePrisms == [1])
        #expect(Self.prism([8]).isAdjustable == false)
        #expect(Self.prism([8, 9]).isAdjustable)
    }

    // MARK: Implied pairs

    @Test func impliedPairsFollowPrismOrderAndVoicePairs() throws {
        let levels: [Level] = try Self.fixtures()
        #expect(levels[0].impliedPairs.isEmpty, "the triad shares no prism")
        #expect(levels[2].impliedPairs == [Self.pair(0, 2, 1, 2)], "P2 at path index 1 of A and B")
        #expect(levels[4].impliedPairs.isEmpty)
        #expect(levels[5].impliedPairs == [Self.pair(0, 1, 1, 1), Self.pair(0, 1, 2, 1), Self.pair(1, 1, 2, 1)],
                "one prism on all three voices: (A, B), (A, C), (B, C)")
        #expect(levels[6].impliedPairs == [Self.pair(0, 2, 1, 2), Self.pair(0, 2, 2, 3), Self.pair(1, 2, 2, 3)],
                "P1 at path index 1 of A and B and index 2 of C")
        #expect(levels[9].impliedPairs == [Self.pair(1, 1, 2, 1), Self.pair(0, 1, 2, 2)], "P0 before P1")
        var expected: [NeighbourPair] = []
        for p in 0..<6 { expected.append(Self.pair(0, p + 1, 2, p + 1)) }
        for p in 12..<18 { expected.append(Self.pair(1, p - 11, 2, p - 5)) }
        #expect(levels[8].impliedPairs == expected, "maximal: A–C for P0 … P5, then B–C for P12 … P17")
    }

    // MARK: Round trips and fingerprints

    @Test func tenLevelsRoundTripByteForByte() throws {
        let levels: [Level] = try Self.fixtures()
        #expect(levels.count == 10)
        var seen: Set<String> = []
        for index in 0..<levels.count {
            let level: Level = levels[index]
            let bytes: Data = level.encoded()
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
            #expect(decoded.encoded() == bytes, "\(level.id) re-encodes byte for byte")
            #expect(decoded.fingerprint == level.fingerprint)
            #expect(level.fingerprint == StableHash.sha256Hex(Array(bytes)))
            #expect(level.fingerprint.count == 64)
            seen.insert(level.fingerprint)
            let pinned: String = Self.pinnedFingerprints[index]
            if pinned == "RECORD" {
                print("PrismSymphonyLevelTests pin \(index) \(level.id): \(level.fingerprint)")
                Issue.record("fingerprint of \(level.id) not pinned yet: \(level.fingerprint)")
            } else {
                #expect(level.fingerprint == pinned, "pinned fingerprint of \(level.id)")
            }
        }
        #expect(seen.count == 10, "ten distinct fingerprints")
    }

    @Test func storedFormIsSortedCompactJSON() throws {
        let level: Level = try Self.minimal()
        let text: String = String(decoding: level.encoded(), as: UTF8.self)
        let expected: String = "{\"budget\":1,\"certifiedImpossible\":false,\"hold\":5,\"id\":\"6\","
            + "\"junctions\":[{\"at\":[1,1,1],\"kind\":\"major\",\"root\":null}],"
            + "\"neighbours\":[],"
            + "\"prisms\":[{\"allowed\":[1,2],\"start\":1}],"
            + "\"schema\":1,"
            + "\"voices\":[{\"path\":[0],\"source\":0},{\"path\":[0],\"source\":4},{\"path\":[0],\"source\":7}]}\n"
        #expect(text == expected)
        let rooted: Level = try Level(id: "ps-form", prisms: [Self.prism([1, 2], start: 1)],
                                      voices: [Self.voice(0, [0]), Self.voice(4, [0]), Self.voice(7, [0])],
                                      junctions: [Self.junction([1, 1, 1], .quartal, 3)],
                                      neighbours: [Self.pair(0, 0, 1, 1)], budget: 2, certifiedImpossible: true)
        let rootedText: String = String(decoding: rooted.encoded(), as: UTF8.self)
        let rootedExpected: String = "{\"budget\":2,\"certifiedImpossible\":true,\"hold\":5,\"id\":\"ps-form\","
            + "\"junctions\":[{\"at\":[1,1,1],\"kind\":\"quartal\",\"root\":3}],"
            + "\"neighbours\":[{\"a\":{\"k\":0,\"voice\":0},\"b\":{\"k\":1,\"voice\":1}}],"
            + "\"prisms\":[{\"allowed\":[1,2],\"start\":1}],"
            + "\"schema\":1,"
            + "\"voices\":[{\"path\":[0],\"source\":0},{\"path\":[0],\"source\":4},{\"path\":[0],\"source\":7}]}\n"
        #expect(rootedText == rootedExpected)
    }

    // MARK: Refusals

    /// One refusal case: a label, the expected error, its reason code and the build that must throw it.
    struct Refusal {
        let label: String
        let expected: PrismSymphonyError
        let code: String
        let build: () throws(PrismSymphonyError) -> Level
    }

    /// Id, prism and voice refusals.
    static func prismAndVoiceRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        let prisms: [SpectralPrism] = triadPrisms
        let voices: [SpectralVoice] = triadVoices
        cases.append(Refusal(label: "id not a slug", expected: E.id("PS_01"), code: "r3-g03.id",
                             build: { () throws(E) -> Level in try base(id: "PS_01") }))
        cases.append(Refusal(label: "empty id", expected: E.id(""), code: "r3-g03.id",
                             build: { () throws(E) -> Level in try base(id: "") }))
        let long: String = String(repeating: "a", count: 65)
        cases.append(Refusal(label: "id of 65", expected: E.id(long), code: "r3-g03.id",
                             build: { () throws(E) -> Level in try base(id: long) }))
        cases.append(Refusal(label: "0 prisms", expected: E.prism(index: 0, reason: "count"), code: "r3-g03.prism",
                             build: { () throws(E) -> Level in try base(prisms: []) }))
        var many: [SpectralPrism] = []
        for _ in 0..<25 { many.append(prism([1, 2])) }
        cases.append(Refusal(label: "25 prisms", expected: E.prism(index: 25, reason: "count"), code: "r3-g03.prism",
                             build: { () throws(E) -> Level in try base(prisms: many) }))
        let lists: [(label: String, index: Int, prism: SpectralPrism, reason: String)] = [
            ("a transfer of 0", 1, prism([0, 3, 5]), "allowed-range"),
            ("a transfer of 12", 3, prism([9, 12]), "allowed-range"),
            ("an unsorted allowed list", 1, prism([5, 3, 1]), "allowed-order"),
            ("a repeated transfer", 2, prism([3, 3, 5]), "allowed-order"),
            ("an empty allowed list", 4, prism([]), "allowed-count"),
            ("twelve allowed transfers", 0, prism([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 11]), "allowed-count"),
            ("a start past the list", 1, prism([1, 3, 5], start: 3), "start"),
            ("a start of -1", 0, prism([1, 2, 3], start: -1), "start"),
            ("a fixed prism started at 1", 4, prism([8], start: 1), "start"),
        ]
        for list in lists {
            let changed: [SpectralPrism] = replacing(prisms, at: list.index, with: list.prism)
            cases.append(Refusal(label: list.label, expected: E.prism(index: list.index, reason: list.reason),
                                 code: "r3-g03.prism",
                                 build: { () throws(E) -> Level in try base(prisms: changed) }))
        }
        let fixedOnly: [SpectralPrism] = [prism([1]), prism([3]), prism([3]), prism([9]), prism([8]), prism([9])]
        cases.append(Refusal(label: "no adjustable prism", expected: E.prism(index: 6, reason: "adjustable"),
                             code: "r3-g03.prism", build: { () throws(E) -> Level in try base(prisms: fixedOnly) }))
        let two: [SpectralVoice] = [voices[0], voices[1]]
        cases.append(Refusal(label: "2 voices", expected: E.voice(index: 2, reason: "count"), code: "r3-g03.voice",
                             build: { () throws(E) -> Level in try base(voices: two) }))
        let four: [SpectralVoice] = voices + [voice(3, [0])]
        cases.append(Refusal(label: "4 voices", expected: E.voice(index: 4, reason: "count"), code: "r3-g03.voice",
                             build: { () throws(E) -> Level in try base(voices: four) }))
        let voiceCases: [(label: String, index: Int, voice: SpectralVoice, reason: String)] = [
            ("a source of 12", 1, voice(12, [1, 4]), "source"),
            ("a source of -1", 0, voice(-1, [0, 3]), "source"),
            ("an empty path", 2, voice(2, []), "path-count"),
            ("a path of 13", 0, voice(10, [0, 1, 2, 3, 4, 5, 0, 1, 2, 3, 4, 5, 0]), "path-count"),
            ("a path naming a missing prism", 0, voice(10, [0, 6]), "path-prism"),
            ("a path naming prism -1", 1, voice(1, [-1, 4]), "path-prism"),
            ("a path naming one prism twice", 0, voice(10, [3, 3]), "path-repeat"),
            ("a path naming one prism twice apart", 2, voice(2, [2, 5, 2]), "path-repeat"),
        ]
        for voiceCase in voiceCases {
            let changed: [SpectralVoice] = replacing(voices, at: voiceCase.index, with: voiceCase.voice)
            cases.append(Refusal(label: voiceCase.label, expected: E.voice(index: voiceCase.index,
                                                                           reason: voiceCase.reason),
                                 code: "r3-g03.voice",
                                 build: { () throws(E) -> Level in try base(voices: changed) }))
        }
        return cases
    }

    /// Junction, neighbour, budget and order refusals.
    static func junctionAndPairRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        let ends: ChordJunction = junction([2, 2, 2], .minor, nil)
        let first: ChordJunction = junction([1, 1, 1], .major, 0)
        cases.append(Refusal(label: "0 junctions", expected: E.junction(index: 0, reason: "count"),
                             code: "r3-g03.junction", build: { () throws(E) -> Level in try base(junctions: []) }))
        var seven: [ChordJunction] = []
        for _ in 0..<7 { seven.append(ends) }
        cases.append(Refusal(label: "7 junctions", expected: E.junction(index: 7, reason: "count"),
                             code: "r3-g03.junction", build: { () throws(E) -> Level in try base(junctions: seven) }))
        let junctionCases: [(label: String, list: [ChordJunction], index: Int, reason: String)] = [
            ("two positions", [junction([1, 1], .major, 0), ends], 0, "at-count"),
            ("a position past its path's end", [junction([1, 1, 3], .major, 0), ends], 0, "position"),
            ("a position of -1", [junction([-1, 1, 1], .major, 0), ends], 0, "position"),
            ("a root of 12", [junction([1, 1, 1], .major, 12), ends], 0, "root"),
            ("a root of -1", [first, junction([2, 2, 2], .minor, -1)], 1, "root"),
            ("positions that decrease", [first, junction([0, 2, 1], .minor, nil), ends], 1, "order"),
            ("two junctions alike", [first, junction([1, 1, 1], .minor, nil), ends], 1, "duplicate"),
            ("a single junction not at the ends", [first], 0, "end"),
            ("a last junction not at the ends", [first, junction([2, 2, 1], .minor, nil)], 1, "end"),
        ]
        for junctionCase in junctionCases {
            let list: [ChordJunction] = junctionCase.list
            cases.append(Refusal(label: junctionCase.label,
                                 expected: E.junction(index: junctionCase.index, reason: junctionCase.reason),
                                 code: "r3-g03.junction",
                                 build: { () throws(E) -> Level in try base(junctions: list) }))
        }
        let pairCases: [(label: String, list: [NeighbourPair], index: Int, reason: String)] = [
            ("a pair within one voice", [pair(0, 0, 0, 1)], 0, "same-voice"),
            ("a pair repeated", [pair(0, 0, 1, 0), pair(0, 0, 1, 0)], 1, "duplicate"),
            ("a pair repeated in the other order", [pair(0, 0, 1, 0), pair(2, 1, 0, 1), pair(1, 0, 0, 0)], 2,
             "duplicate"),
            ("a pair naming voice 3", [pair(0, 0, 3, 0)], 0, "voice"),
            ("a pair naming voice -1", [pair(-1, 0, 1, 0)], 0, "voice"),
            ("a pair past a path's end", [pair(0, 1, 2, 3)], 0, "position"),
            ("a pair at k -1", [pair(0, -1, 2, 0)], 0, "position"),
        ]
        for pairCase in pairCases {
            let list: [NeighbourPair] = pairCase.list
            cases.append(Refusal(label: pairCase.label,
                                 expected: E.neighbour(index: pairCase.index, reason: pairCase.reason),
                                 code: "r3-g03.neighbour",
                                 build: { () throws(E) -> Level in try base(neighbours: list) }))
        }
        cases.append(Refusal(label: "a pair implied by a shared prism",
                             expected: E.neighbour(index: 0, reason: "implied"), code: "r3-g03.neighbour",
                             build: { () throws(E) -> Level in
                                 try shared(id: "ps-x", neighbours: [pair(0, 2, 1, 2)])
                             }))
        cases.append(Refusal(label: "an implied pair in the other order",
                             expected: E.neighbour(index: 1, reason: "implied"), code: "r3-g03.neighbour",
                             build: { () throws(E) -> Level in
                                 try shared(id: "ps-x", neighbours: [pair(2, 1, 0, 2), pair(1, 2, 0, 2)])
                             }))
        var thirtyThree: [NeighbourPair] = []
        for k in 0...2 {
            for other in 0...2 {
                thirtyThree.append(pair(0, k, 1, other))
                thirtyThree.append(pair(0, k, 2, other))
                thirtyThree.append(pair(1, k, 2, other))
            }
        }
        for k in 0..<6 { thirtyThree.append(pair(0, 0, 1, k)) }
        cases.append(Refusal(label: "33 neighbour pairs", expected: E.neighbour(index: 33, reason: "count"),
                             code: "r3-g03.neighbour",
                             build: { () throws(E) -> Level in try base(neighbours: thirtyThree) }))
        cases.append(Refusal(label: "budget 0", expected: E.budget(0), code: "r3-g03.budget",
                             build: { () throws(E) -> Level in try base(budget: 0) }))
        cases.append(Refusal(label: "budget 51", expected: E.budget(51), code: "r3-g03.budget",
                             build: { () throws(E) -> Level in try base(budget: 51) }))
        cases.append(Refusal(label: "id before budget", expected: E.id(""), code: "r3-g03.id",
                             build: { () throws(E) -> Level in try base(id: "", budget: 0) }))
        cases.append(Refusal(label: "prisms before voices", expected: E.prism(index: 0, reason: "count"),
                             code: "r3-g03.prism",
                             build: { () throws(E) -> Level in try base(prisms: [], voices: []) }))
        cases.append(Refusal(label: "voices before junctions", expected: E.voice(index: 0, reason: "count"),
                             code: "r3-g03.voice",
                             build: { () throws(E) -> Level in try base(voices: [], junctions: []) }))
        cases.append(Refusal(label: "junctions before neighbours", expected: E.junction(index: 0, reason: "count"),
                             code: "r3-g03.junction",
                             build: { () throws(E) -> Level in
                                 try base(junctions: [], neighbours: [pair(0, 0, 0, 0)])
                             }))
        cases.append(Refusal(label: "neighbours before budget", expected: E.neighbour(index: 0, reason: "same-voice"),
                             code: "r3-g03.neighbour",
                             build: { () throws(E) -> Level in try base(neighbours: [pair(0, 0, 0, 1)], budget: 0) }))
        return cases
    }

    @Test func everyRefusalNamesItsField() {
        let cases: [Refusal] = Self.prismAndVoiceRefusals() + Self.junctionAndPairRefusals()
        #expect(cases.count >= 12)
        for refusalCase in cases {
            let error: PrismSymphonyError? = Self.refusal(refusalCase.build)
            #expect(error == refusalCase.expected, "\(refusalCase.label)")
            #expect(error?.reasonCode == refusalCase.code, "\(refusalCase.label) reason code")
        }
    }

    @Test func limitsAreAccepted() throws {
        let maximal: Level = try Self.maximal()
        #expect(maximal.prisms.count == 24)
        #expect(maximal.neighbours.count == 32)
        #expect(maximal.junctions.count == 6)
        #expect(maximal.voices[0].path.count == 12)
        #expect(maximal.id.count == 64)
        let tied: [ChordJunction] = [Self.junction([1, 1, 1], .major, 0), Self.junction([1, 2, 2], .minor, nil),
                                     Self.junction([2, 2, 2], .minor, nil)]
        #expect(Self.refusal { () throws(E) -> Level in try Self.base(junctions: tied) } == nil,
                "a position may stay equal from one junction to the next")
        let sameKind: [ChordJunction] = [Self.junction([1, 1, 1], .minor, nil), Self.junction([2, 2, 2], .minor, nil)]
        #expect(Self.refusal { () throws(E) -> Level in try Self.base(junctions: sameKind) } == nil,
                "two junctions of one kind at different positions are not alike")
    }

    @Test func reasonCodesAreStable() {
        let errors: [E] = [.schema(2), .id("x"), .prism(index: 0, reason: "start"), .voice(index: 0, reason: "source"),
                           .junction(index: 0, reason: "end"), .neighbour(index: 0, reason: "implied"), .budget(0),
                           .hold(6), .encoding("noncanonical")]
        let codes: [String] = ["r3-g03.schema", "r3-g03.id", "r3-g03.prism", "r3-g03.voice", "r3-g03.junction",
                               "r3-g03.neighbour", "r3-g03.budget", "r3-g03.hold", "r3-g03.encoding"]
        for index in 0..<errors.count {
            #expect(errors[index].reasonCode == codes[index])
        }
    }

    // MARK: Decoding

    @Test func decodeRefusesBadBytes() throws {
        let level: Level = try Self.base(id: "ps-decode")
        let text: String = String(decoding: level.encoded(), as: UTF8.self)
        #expect(Self.decodeRefusal(text) == nil, "the canonical form decodes")
        #expect(Self.decodeRefusal("not json") == .encoding("unreadable"))
        #expect(Self.decodeRefusal("") == .encoding("unreadable"))
        let newer: String = text.replacingOccurrences(of: "\"schema\":1", with: "\"schema\":2")
        #expect(Self.decodeRefusal(newer) == .schema(2))
        #expect(Self.decodeRefusal(newer)?.reasonCode == "r3-g03.schema")
        let older: String = text.replacingOccurrences(of: "\"schema\":1", with: "\"schema\":0")
        #expect(Self.decodeRefusal(older) == .schema(0))
        let noBudget: String = text.replacingOccurrences(of: "\"budget\":10,", with: "")
        #expect(Self.decodeRefusal(noBudget) == .encoding("unreadable"))
        let hold: String = text.replacingOccurrences(of: "\"hold\":5", with: "\"hold\":6")
        #expect(Self.decodeRefusal(hold) == .hold(6))
        #expect(Self.decodeRefusal(hold)?.reasonCode == "r3-g03.hold")
        let broke: String = text.replacingOccurrences(of: "\"budget\":10", with: "\"budget\":51")
        #expect(Self.decodeRefusal(broke) == .budget(51), "decoding re-checks the rules")
        let brokeAndHold: String = broke.replacingOccurrences(of: "\"hold\":5", with: "\"hold\":6")
        #expect(Self.decodeRefusal(brokeAndHold) == .budget(51), "the budget is checked before the hold")
        let far: String = text.replacingOccurrences(of: "\"at\":[2,2,2]", with: "\"at\":[2,2,3]")
        #expect(Self.decodeRefusal(far) == .junction(index: 1, reason: "position"))
        let unknownKind: String = text.replacingOccurrences(of: "\"kind\":\"minor\"", with: "\"kind\":\"lydian\"")
        #expect(Self.decodeRefusal(unknownKind) == .encoding("unreadable"), "an unknown chord kind")
        let noRoot: String = text.replacingOccurrences(of: ",\"root\":null", with: "")
        #expect(noRoot != text)
        #expect(Self.decodeRefusal(noRoot) == .encoding("noncanonical"), "an any-root junction stores root null")
        let spaced: String = text.replacingOccurrences(of: "\"budget\":10", with: "\"budget\": 10")
        #expect(Self.decodeRefusal(spaced) == .encoding("noncanonical"))
        let noLineFeed: String = String(text.dropLast())
        #expect(Self.decodeRefusal(noLineFeed) == .encoding("noncanonical"))
        let crlf: String = String(text.dropLast()) + "\r\n"
        #expect(Self.decodeRefusal(crlf) == .encoding("noncanonical"))
        let mistyped: String = text.replacingOccurrences(of: "\"budget\":10", with: "\"budget\":\"10\"")
        #expect(Self.decodeRefusal(mistyped) == .encoding("unreadable"))
        let huge: String = text.replacingOccurrences(of: "\"budget\":10", with: "\"budget\":99999999999999999999")
        #expect(Self.decodeRefusal(huge) == .encoding("unreadable"), "a value beyond Int")
    }

    @Test func aFailureNeverChangesALevel() throws {
        let level: Level = try Self.base(id: "ps-stable")
        let before: String = level.fingerprint
        let bytes: Data = level.encoded()
        _ = Self.refusal { () throws(E) -> Level in try Self.base(id: "ps-stable", budget: 0) }
        _ = Self.decodeRefusal("not json")
        #expect(level.fingerprint == before)
        #expect(level.encoded() == bytes)
    }
}
