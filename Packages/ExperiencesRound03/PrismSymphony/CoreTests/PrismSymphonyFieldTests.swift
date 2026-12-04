// PrismSymphonyFieldTests — feature R03-G03-01 T-R03G0301-008 (FR-R03G0301-005 … 007, 011; SC-R03G0301-004, 007;
// clarifications 1 … 3, 6 and the second pass). Transfers and hues against an in-test recomputation by explicit
// integer sums mod 12; fixed judgements each equal to an independent brute force and to hand-worked facts; every
// setting of five levels against the brute force; the reason precedence; the pinned judgement digest and its limit.
//
// The brute force never calls the field or the shared kernel's chord code: the hue of voice v at position k is
// (source + the first k transfers) % 12 summed afresh for every k; a chord's roots are the r in 0 … 11 whose three
// notes (r + each interval of a table written here) % 12, sorted, equal the three junction hues sorted (so a repeated
// hue never matches); implied pairs are found by scanning the paths prism by prism; conflicts are the listed pairs in
// stored order, then the implied pairs, with equal hues.
//
// Fixtures (worked out before the run with an independent model of the rules; levels from PrismSymphonyLevelTests):
// - triad: A 10 → P0 [1, 2, 3] → P3 [9, 10]; B 1 → P1 [1, 3, 5] → P4 [8]; C 2 → P2 [3, 5, 7] → P5 [9]; junction 0
//   major at root 0 at [1, 1, 1], junction 1 minor at any root at the ends. Only [1, 1, 1, 0, 0, 0] wins (A 10, 0, 9;
//   B 1, 4, 0; C 2, 7, 4: {0, 4, 7}, then {9, 0, 4} = minor at 9). [1, 1, 2, 0, 0, 0] misses by one step of P2;
//   [2, 1, 2, 0, 0, 0] sounds major at root 9 ({1, 4, 9}), the wrong fixed root; [1, 1, 1, 1, 0, 0] sounds junction 0
//   only (A ends at 10: {10, 0, 4} is no minor chord).
// - clash: the triad plus listed pairs (C, 0)–(A, 0) and (A, 1)–(B, 2); at the triad's witness every chord sounds but
//   A1 = B2 = 0.
// - shared: A 0 → P0 [1, 2, 3] → P2 [5] → P4 [4]; B 0 → P1 [2, 3, 4] → P2 → P5 [7]; C 0 → P3 [4, 5, 7]; one major
//   junction at any root at [3, 3, 1]; P2 implies (A, 2)–(B, 2). Wins at roots 10 ([0, 0, 0, 1, 0, 0]), 3
//   ([0, 1, 0, 2, 0, 0]) and 0 ([2, 2, 0, 2, 0, 0]); [1, 0, 0, 2, 0, 0] sounds G major {11, 2, 7} with A2 = B2 = 7 (an
//   implied conflict); [0, 2, 0, 0, 0, 0] puts hue 4 on B and C at the junction (a repeated hue).
// - listed: the shared level plus the listed pair (C, 1)–(A, 2): at [1, 0, 0, 2, 0, 0] both pairs conflict, the
//   listed one first.
// - augmented: A 0 → P0 [4, 5]; B 4 → P1 [4]; C 8 → P2 [4]; augmented at any root at the sources (roots 0, 4, 8) and
//   at root 4 at the ends.
// Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
@testable import PrismSymphonyCore

@Suite struct PrismSymphonyFieldTests {
    typealias Level = PrismSymphonyLevel
    typealias Field = PrismSymphonyField
    typealias Fixtures = PrismSymphonyLevelTests

    // MARK: Pinned value (RECORD: the lead fills it in after two agreeing host runs)

    /// The pinned judgement digest of the triad level (54 settings). "RECORD" until the lead pins the value printed by
    /// two agreeing host runs; the test records an issue while it is "RECORD".
    static let pinnedTriadDigest: String = "f76d941b4521fee4539a5e7fa7e6ee463b2b55256d9b9e073897868886d48755"

    // MARK: Brute force (independent of the field and of ChordKind.roots)

    /// The chord shapes, written here from the spec (clarification 2), by chord-kind raw name.
    static let shapes: [String: [Int]] = [
        "major": [0, 4, 7], "minor": [0, 3, 7], "diminished": [0, 3, 6], "augmented": [0, 4, 8],
        "suspended": [0, 5, 7], "quartal": [0, 5, 10],
    ]

    /// A judgement recomputed by brute force.
    struct Brute: Equatable {
        let hues: [[Int]]
        let roots: [[Int]]
        let conflicts: [NeighbourPair]
        var firstUnsounded: Int? {
            for index in 0..<roots.count where roots[index].isEmpty { return index }
            return nil
        }
        var solved: Bool { firstUnsounded == nil && conflicts.isEmpty }
    }

    /// The hues of every voice at every position: (source + the first k transfers) % 12, summed afresh for each k.
    static func bruteHues(_ level: Level, _ indices: [Int]) -> [[Int]] {
        var table: [[Int]] = []
        for voice in level.voices {
            var row: [Int] = []
            for k in 0...voice.path.count {
                var sum: Int = voice.source
                for step in 0..<k {
                    let prism: Int = voice.path[step]
                    sum += level.prisms[prism].allowed[indices[prism]]
                }
                row.append(sum % 12)
            }
            table.append(row)
        }
        return table
    }

    /// The roots r in 0 … 11 at which the shape of `kind` equals the three `hues` as sorted lists.
    static func bruteRoots(_ kind: ChordKind, _ hues: [Int]) -> [Int] {
        let shape: [Int] = shapes[kind.rawValue] ?? []
        let target: [Int] = hues.sorted()
        var roots: [Int] = []
        for root in 0..<12 {
            var notes: [Int] = []
            for interval in shape { notes.append((root + interval) % 12) }
            if notes.sorted() == target { roots.append(root) }
        }
        return roots
    }

    /// The implied pairs by a scan of the paths, prism by prism, voice pairs (A, B), (A, C), (B, C).
    static func bruteImplied(_ level: Level) -> [NeighbourPair] {
        let voicePairs: [[Int]] = [[0, 1], [0, 2], [1, 2]]
        var result: [NeighbourPair] = []
        for prism in 0..<level.prisms.count {
            for voicePair in voicePairs {
                var outgoing: [Int] = []
                for voice in voicePair {
                    let path: [Int] = level.voices[voice].path
                    for step in 0..<path.count where path[step] == prism { outgoing.append(step + 1) }
                }
                if outgoing.count == 2 {
                    result.append(NeighbourPair(a: VoicePosition(voice: voicePair[0], k: outgoing[0]),
                                                b: VoicePosition(voice: voicePair[1], k: outgoing[1])))
                }
            }
        }
        return result
    }

    /// The whole brute-force judgement of `indices` (each an index into its prism's list).
    static func brute(_ level: Level, _ indices: [Int]) -> Brute {
        let hues: [[Int]] = bruteHues(level, indices)
        var roots: [[Int]] = []
        for junction in level.junctions {
            let three: [Int] = [hues[0][junction.at[0]], hues[1][junction.at[1]], hues[2][junction.at[2]]]
            var found: [Int] = bruteRoots(junction.kind, three)
            if let fixed = junction.root {
                found = found.contains(fixed) ? [fixed] : []
            }
            roots.append(found)
        }
        var conflicts: [NeighbourPair] = []
        for pair in level.neighbours where hues[pair.a.voice][pair.a.k] == hues[pair.b.voice][pair.b.k] {
            conflicts.append(pair)
        }
        for pair in bruteImplied(level) where hues[pair.a.voice][pair.a.k] == hues[pair.b.voice][pair.b.k] {
            conflicts.append(pair)
        }
        return Brute(hues: hues, roots: roots, conflicts: conflicts)
    }

    /// The field's judgement in the brute force's integer form.
    static func asBrute(_ judgement: PrismJudgement) -> Brute {
        var hues: [[Int]] = []
        for row in judgement.hues {
            var values: [Int] = []
            for hue in row { values.append(hue.rawValue) }
            hues.append(values)
        }
        var roots: [[Int]] = []
        for row in judgement.junctionRoots {
            var values: [Int] = []
            for root in row { values.append(root.rawValue) }
            roots.append(values)
        }
        return Brute(hues: hues, roots: roots, conflicts: judgement.conflicts)
    }

    /// Every setting of `level` in odometer order, the last prism fastest.
    static func allSettings(_ level: Level) -> [[Int]] {
        var total: Int = 1
        for prism in level.prisms { total *= prism.allowed.count }
        var result: [[Int]] = []
        var indices: [Int] = Array(repeating: 0, count: level.prisms.count)
        for _ in 0..<total {
            result.append(indices)
            var prism: Int = level.prisms.count - 1
            while prism >= 0 {
                indices[prism] += 1
                if indices[prism] < level.prisms[prism].allowed.count { break }
                indices[prism] = 0
                prism -= 1
            }
        }
        return result
    }

    /// The comma-separated decimal text of `values`.
    static func commaText(_ values: [Int]) -> String {
        var parts: [String] = []
        for value in values { parts.append(String(value)) }
        return parts.joined(separator: ",")
    }

    /// The digest text of `level` written from the brute force (the format of the field's header).
    static func bruteDigestText(_ level: Level) -> String {
        var text: String = ""
        for indices in allSettings(level) {
            let judged: Brute = brute(level, indices)
            var hueRows: [String] = []
            for row in judged.hues { hueRows.append(commaText(row)) }
            var rootRows: [String] = []
            for row in judged.roots { rootRows.append(commaText(row)) }
            var pairs: [String] = []
            for pair in judged.conflicts { pairs.append("\(pair.a.voice).\(pair.a.k)-\(pair.b.voice).\(pair.b.k)") }
            text += commaText(indices) + "|" + hueRows.joined(separator: ";") + "|" + rootRows.joined(separator: ";")
            text += "|" + pairs.joined(separator: ";") + "|" + (judged.solved ? "1" : "0") + "\n"
        }
        return text
    }

    /// The pair of positions (va, ka) and (vb, kb).
    static func pair(_ va: Int, _ ka: Int, _ vb: Int, _ kb: Int) -> NeighbourPair {
        Fixtures.pair(va, ka, vb, kb)
    }

    /// The triad, clash, shared, listed and augmented levels.
    static func judgedLevels() throws -> [Level] {
        var levels: [Level] = []
        levels.append(try Fixtures.base(id: "ps-01-triad"))
        levels.append(try Fixtures.base(id: "ps-02-clash", neighbours: Fixtures.clashPairs))
        levels.append(try Fixtures.shared(id: "ps-03-shared"))
        levels.append(try Fixtures.shared(id: "ps-04-listed", neighbours: [pair(2, 1, 0, 2)]))
        levels.append(try Fixtures.augmented())
        return levels
    }

    // MARK: Transfers and hues

    @Test func transfersAreTheAllowedEntries() throws {
        let triad: Level = try Fixtures.base(id: "ps-01-triad")
        for indices in Self.allSettings(triad) {
            let transfers: [Int] = Field.transfers(triad, PrismSettings(indices: indices))
            #expect(transfers.count == triad.prisms.count)
            for prism in 0..<triad.prisms.count {
                #expect(transfers[prism] == triad.prisms[prism].allowed[indices[prism]], "\(indices) prism \(prism)")
            }
        }
        let wrapped: [Int] = Field.transfers(triad, PrismSettings(indices: [3, -1, 5, -3, 7, 0]))
        #expect(wrapped == [1, 5, 7, 10, 8, 9], "indices are taken modulo the list length, never negative")
        let short: [Int] = Field.transfers(triad, PrismSettings(indices: [2]))
        #expect(short == [3, 1, 3, 9, 8, 9], "a missing index reads as the prism's start")
    }

    @Test func huesEqualExplicitSumsAtEveryPosition() throws {
        let levels: [Level] = [try Fixtures.base(id: "ps-01-triad"), try Fixtures.shared(id: "ps-03-shared"),
                               try Fixtures.augmented()]
        var positions: Int = 0
        for level in levels {
            for indices in Self.allSettings(level) {
                let hues: [[HueStep]] = Field.hues(level, PrismSettings(indices: indices))
                let expected: [[Int]] = Self.bruteHues(level, indices)
                #expect(hues.count == 3)
                for voice in 0..<3 {
                    #expect(hues[voice].count == level.voices[voice].path.count + 1)
                    for k in 0..<hues[voice].count {
                        #expect(hues[voice][k].rawValue == expected[voice][k], "\(level.id) \(indices) \(voice) \(k)")
                        positions += 1
                    }
                }
            }
        }
        #expect(positions == 54 * 9 + 27 * 10 + 2 * 6)
        let triad: Level = try Fixtures.base(id: "ps-01-triad")
        let witness: [[HueStep]] = Field.hues(triad, PrismSettings(indices: [1, 1, 1, 0, 0, 0]))
        let witnessValues: [[Int]] = Self.asBrute(PrismJudgement(hues: witness, junctionRoots: [],
                                                                 conflicts: [])).hues
        #expect(witnessValues == [[10, 0, 9], [1, 4, 0], [2, 7, 4]], "hand-worked witness hues (11 + 1 is 0)")
    }

    // MARK: Fixed judgements

    /// One fixed judgement: the level, the setting and the hand-worked roots, conflicts and first unsounded junction.
    struct Case {
        let label: String
        let level: Level
        let indices: [Int]
        let roots: [[Int]]
        let conflicts: [NeighbourPair]
        let firstUnsounded: Int?
    }

    /// The fixed judgements of SC-R03G0301-004 and the reason precedence.
    static func cases() throws -> [Case] {
        let levels: [Level] = try judgedLevels()
        let triad: Level = levels[0]
        let clash: Level = levels[1]
        let shared: Level = levels[2]
        let listed: Level = levels[3]
        let augmented: Level = levels[4]
        let implied: NeighbourPair = pair(0, 2, 1, 2)
        var list: [Case] = []
        list.append(Case(label: "win", level: triad, indices: [1, 1, 1, 0, 0, 0], roots: [[0], [9]], conflicts: [],
                         firstUnsounded: nil))
        list.append(Case(label: "a chord missed by one prism step", level: triad, indices: [1, 1, 2, 0, 0, 0],
                         roots: [[], []], conflicts: [], firstUnsounded: 0))
        list.append(Case(label: "a listed neighbour conflict", level: clash, indices: [1, 1, 1, 0, 0, 0],
                         roots: [[0], [9]], conflicts: [pair(0, 1, 1, 2)], firstUnsounded: nil))
        list.append(Case(label: "the right kind at the wrong fixed root", level: triad, indices: [2, 1, 2, 0, 0, 0],
                         roots: [[], []], conflicts: [], firstUnsounded: 0))
        list.append(Case(label: "a transposed win at root 10", level: shared, indices: [0, 0, 0, 1, 0, 0],
                         roots: [[10]], conflicts: [], firstUnsounded: nil))
        list.append(Case(label: "a transposed win at root 3", level: shared, indices: [0, 1, 0, 2, 0, 0],
                         roots: [[3]], conflicts: [], firstUnsounded: nil))
        list.append(Case(label: "a transposed win at root 0", level: shared, indices: [2, 2, 0, 2, 0, 0],
                         roots: [[0]], conflicts: [], firstUnsounded: nil))
        list.append(Case(label: "augmented symmetry", level: augmented, indices: [0, 0, 0], roots: [[0, 4, 8], [4]],
                         conflicts: [], firstUnsounded: nil))
        list.append(Case(label: "augmented off by one step", level: augmented, indices: [1, 0, 0],
                         roots: [[0, 4, 8], []], conflicts: [], firstUnsounded: 1))
        list.append(Case(label: "a repeated hue at a junction", level: shared, indices: [0, 2, 0, 0, 0, 0],
                         roots: [[]], conflicts: [], firstUnsounded: 0))
        list.append(Case(label: "a conflict implied by a shared prism", level: shared, indices: [1, 0, 0, 2, 0, 0],
                         roots: [[7]], conflicts: [implied], firstUnsounded: nil))
        list.append(Case(label: "listed conflicts before implied ones", level: listed, indices: [1, 0, 0, 2, 0, 0],
                         roots: [[7]], conflicts: [pair(2, 1, 0, 2), implied], firstUnsounded: nil))
        list.append(Case(label: "an unsounded junction before a conflict", level: clash, indices: [1, 1, 1, 1, 0, 0],
                         roots: [[0], []], conflicts: [pair(0, 1, 1, 2)], firstUnsounded: 1))
        list.append(Case(label: "the triad start", level: triad, indices: [0, 0, 0, 0, 0, 0], roots: [[], []],
                         conflicts: [], firstUnsounded: 0))
        return list
    }

    @Test func fixedJudgementsEqualTheBruteForce() throws {
        let list: [Case] = try Self.cases()
        #expect(list.count >= 8)
        var solved: Int = 0
        for judged in list {
            let judgement: PrismJudgement = Field.judge(judged.level, PrismSettings(indices: judged.indices))
            let expected: Brute = Self.brute(judged.level, judged.indices)
            #expect(Self.asBrute(judgement) == expected, "\(judged.label): field equals brute force")
            #expect(expected.roots == judged.roots, "\(judged.label): hand-worked roots")
            #expect(expected.conflicts == judged.conflicts, "\(judged.label): hand-worked conflicts")
            #expect(judgement.firstUnsounded == judged.firstUnsounded, "\(judged.label): first unsounded junction")
            let isSolved: Bool = judged.firstUnsounded == nil && judged.conflicts.isEmpty
            #expect(judgement.isSolved == isSolved, "\(judged.label): solved")
            if isSolved { solved += 1 }
        }
        #expect(solved == 5, "one triad win, three transposed wins, one augmented win")
    }

    @Test func caseFactsHoldIndependently() throws {
        #expect(Self.bruteRoots(.major, [1, 4, 9]) == [9], "the wrong-root setting sounds major at 9")
        #expect(Self.bruteRoots(.major, [7, 0, 4]) == [0], "a chord is a set: voice order does not matter")
        #expect(Self.bruteRoots(.augmented, [0, 4, 8]) == [0, 4, 8], "augmented is symmetric")
        #expect(Self.bruteRoots(.major, [10, 4, 4]).isEmpty, "a repeated hue never sounds")
        #expect(ChordKind.major.roots(sounding: [HueStep(wrapping: 7), HueStep(wrapping: 0), HueStep(wrapping: 4)])
                == [HueStep(wrapping: 0)])
        let shared: Level = try Fixtures.shared(id: "ps-03-shared")
        let repeated: [[Int]] = Self.bruteHues(shared, [0, 2, 0, 0, 0, 0])
        let repeatedAtJunction: [Int] = [repeated[0][3], repeated[1][3], repeated[2][1]]
        #expect(repeatedAtJunction == [10, 4, 4])
        let implied: [[Int]] = Self.bruteHues(shared, [1, 0, 0, 2, 0, 0])
        #expect(implied[0][2] == 7 && implied[1][2] == 7, "P2 emits hue 7 on A and B")
        #expect(Self.bruteImplied(shared) == shared.impliedPairs)
    }

    @Test func everySettingEqualsTheBruteForce() throws {
        var judged: Int = 0
        var wins: Int = 0
        for level in try Self.judgedLevels() {
            for indices in Self.allSettings(level) {
                let judgement: PrismJudgement = Field.judge(level, PrismSettings(indices: indices))
                let expected: Brute = Self.brute(level, indices)
                #expect(Self.asBrute(judgement) == expected, "\(level.id) \(indices)")
                #expect(judgement.isSolved == expected.solved, "\(level.id) \(indices)")
                #expect(judgement.firstUnsounded == expected.firstUnsounded, "\(level.id) \(indices)")
                judged += 1
                if expected.solved { wins += 1 }
            }
        }
        #expect(judged == 54 + 54 + 27 + 27 + 2)
        #expect(wins == 1 + 0 + 3 + 3 + 1, "triad 1, clash 0, shared 3, listed 3, augmented 1")
    }

    @Test func judgementDependsOnlyOnTheSettings() throws {
        let triad: Level = try Fixtures.base(id: "ps-01-triad")
        let settings: PrismSettings = PrismSettings(indices: [1, 1, 1, 0, 0, 0])
        let first: PrismJudgement = Field.judge(triad, settings)
        for _ in 0..<3 {
            #expect(Field.judge(triad, settings) == first)
        }
        let other: Level = try Fixtures.base(id: "ps-other", budget: 50)
        #expect(Field.judge(other, settings) == first, "id and budget do not change a judgement")
        let wrapped: PrismJudgement = Field.judge(triad, PrismSettings(indices: [4, -2, 1, 2, 0, 0]))
        #expect(wrapped == first, "wrapped indices judge like their remainders")
    }

    // MARK: Judgement digest

    @Test func judgementDigestIsPinnedAndCoversEverySetting() throws {
        let triad: Level = try Fixtures.base(id: "ps-01-triad")
        let digest: String? = Field.judgementDigest(triad)
        let text: String = Self.bruteDigestText(triad)
        var lines: Int = 0
        for byte in text.utf8 where byte == 0x0A { lines += 1 }
        #expect(lines == 54, "one line per setting")
        #expect(digest == StableHash.sha256Hex(Array(text.utf8)), "the digest hashes the brute-force text")
        #expect(digest?.count == 64)
        #expect(Field.judgementDigest(triad) == digest, "repeatable")
        let clash: Level = try Fixtures.base(id: "ps-02-clash", neighbours: Fixtures.clashPairs)
        #expect(Field.judgementDigest(clash) != digest, "a listed pair changes the digest")
        let value: String = digest ?? "nil"
        if Self.pinnedTriadDigest == "RECORD" {
            print("PrismSymphonyFieldTests pin digest ps-01-triad: \(value)")
            Issue.record("judgement digest of ps-01-triad not pinned yet: \(value)")
        } else {
            #expect(value == Self.pinnedTriadDigest, "pinned judgement digest")
        }
    }

    /// A level of `count` prisms of [1, 2]: A passes P0 … P11, B P0, C P1 (and P12 when there are 13).
    static func binaryLevel(count: Int) throws(PrismSymphonyError) -> Level {
        var prisms: [SpectralPrism] = []
        for _ in 0..<count { prisms.append(SpectralPrism(allowed: [1, 2], start: 0)) }
        var pathA: [Int] = []
        for p in 0..<12 { pathA.append(p) }
        let pathC: [Int] = count > 12 ? [1, 12] : [1]
        return try Level(id: "ps-binary-\(count)", prisms: prisms,
                         voices: [SpectralVoice(source: 0, path: pathA), SpectralVoice(source: 1, path: [0]),
                                  SpectralVoice(source: 2, path: pathC)],
                         junctions: [ChordJunction(at: [12, 1, pathC.count], kind: .major, root: nil)],
                         neighbours: [], budget: 50)
    }

    @Test func judgementDigestIsBoundedAt4096Settings() throws {
        #expect(Field.digestLimit == 4_096)
        let atLimit: Level = try Self.binaryLevel(count: 12)
        let digest: String? = Field.judgementDigest(atLimit)
        #expect(digest?.count == 64, "2^12 = 4,096 settings are enumerated")
        let over: Level = try Self.binaryLevel(count: 13)
        #expect(Field.judgementDigest(over) == nil, "2^13 = 8,192 settings have no digest")
        let maximal: Level = try Fixtures.maximal()
        #expect(Field.judgementDigest(maximal) == nil, "11^24 settings have no digest (no overflow)")
        let augmented: Level = try Fixtures.augmented()
        let small: String = Self.bruteDigestText(augmented)
        #expect(small == "0,0,0|0,4;4,8;8,0|0,4,8;4||1\n1,0,0|0,5;4,8;8,0|0,4,8;||0\n", "the canonical text")
        #expect(Field.judgementDigest(augmented) == StableHash.sha256Hex(Array(small.utf8)))
    }
}
