// GeodeLocksmithCompilerTests — feature R03-G25-03 T-R03G2503-018, -020, -022, -023, -040 (agent B)
// (FR-R03G2503-004, -005, -007, -008; SC-R03G2503-003, -007; contracts/compiler.md §Tests and §Internal surface).
// The level compiler of Geode Locksmith, stage by stage:
// - T-018: the five first drafts with every field and draw count; every sampled draft equal to a plain redraw in the
//   normative order and inside its shape; one-value ranges drawn; the empty target; the exact counter against the plain
//   enumeration on 167 drafts and three committed levels;
// - T-020: the repair's choice, tie and limits, against fixed cases and a restatement of the rule; the start against a
//   direct `CurriculumDraw.start` call; counterexamples 1b, 2 and 3a;
// - T-022: the `HexSymmetry` signatures, the cut normal's image, the key images and what moves the key, the ideas;
// - T-023: `accept` and `finish`, one case per reachable reason, their order, and the copies of gl-041;
// - T-040: the refused recipes and slots.
//
// Four rejection reasons of the shared acceptance cannot occur here, so no case reaches them; `probe(range:)` asserts
// them absent over its attempts:
// - `trivial`: `GeodeLocksmithLevel` refuses a start that solves it, so a level's own start is never trivial;
// - `undecided`: a level visits at most 10,885 search nodes, and the solver's work budget is 20,000;
// - `uncertified`: a certificate has at most 9,072 entries, and the solver keeps up to 65,536;
// - `noContrast`: uniqueness is checked first, and every edit from the only opening state leaves the lock closed.
//
// Bands count from 0 here (the spec's band 1 is band index 0). Values marked `MODEL:` are those of the lead's Python
// model (`g2503`, prediction digest e4c1ebf5…); everything else is restated by plain code in this file and in
// `GeodeLocksmithPlain`, never read from the compiler, and nothing reads the stored catalog. Draw counts are compared
// by generator equality with a second generator advanced by that many `next()` calls. Every seed derives from the
// standard manifest seed or the probe seeds. Seconds are printed, never asserted.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import GeodeLocksmithCore

@Suite struct GeodeLocksmithCompilerTests {
    typealias Compiler = GeodeLocksmithCompiler
    typealias Manifest = GeodeLocksmithCurriculumManifest
    typealias Shape = GeodeLocksmithBandShape
    typealias Recipe = GeodeLocksmithRecipe
    typealias Failure = GeodeLocksmithCurriculumError
    typealias Idea = GeodeLocksmithIdea
    typealias Level = GeodeLocksmithLevel
    typealias State = GeodeLocksmithState
    typealias Edit = GeodeLocksmithEdit
    typealias Witness = GeodeLocksmithWitness
    typealias Draft = GeodeLocksmithCompiler.GeodeDraft
    typealias Accepted = GeodeLocksmithCompiler.Accepted
    typealias Cell = HexCell
    typealias F = GeodeLocksmithFixtures
    typealias Plain = GeodeLocksmithPlain

    // MARK: Expected values

    /// One first draft: slot 2, attempt 0 of a band.
    struct FirstDraft: Sendable {
        /// The level seed `derive(S, 20 · band + 2)`.
        let levelSeed: UInt64
        let crystals: String
        let hidden: String
        let target: String
        let draws: Int
    }

    /// The five first drafts by band index (MODEL: authored_refusals.txt; the level seeds are the task list's).
    static let firstDrafts: [FirstDraft] = [
        FirstDraft(levelSeed: 0x690c_3304_0c9f_2320, crystals: "1.-2 2.-2 -1.-1 1.-1 2.-1 1.0 0.1", hidden: "33/1/1",
                   target: "0.-1 -1.0 -2.1 -1.1 -2.2 -1.2", draws: 14),
        FirstDraft(levelSeed: 0x2c48_ae07_ed02_ec7f, crystals: "2.-2 0.-1 -1.0 1.1 -1.2", hidden: "34/0/0",
                   target: "-2.0 0.1", draws: 12),
        FirstDraft(levelSeed: 0x6058_45b2_0f45_ef6d, crystals: "0.-2 1.-2 -1.0 1.0 2.0 -1.1 0.1 1.1 -2.2",
                   hidden: "25/4/0", target: "2.-2 1.-1 2.-1 -1.1 0.2", draws: 16),
        FirstDraft(levelSeed: 0x3420_b172_a41e_e61d,
                   crystals: "0.-3 2.-3 3.-3 -1.-1 0.-1 2.-1 -2.0 1.0 0.1 -3.2 -1.2 -2.3 -1.3 0.3", hidden: "430/2/0",
                   target: "0.-3 2.-3 3.-3 1.-2 0.-1 1.-1 2.0", draws: 23),
        FirstDraft(levelSeed: 0x965f_a98d_8197_f0c2,
                   crystals: "0.-3 3.-3 1.-2 2.-2 1.-1 2.-1 1.0 2.0 3.0 -3.1 -1.1 2.1 -2.2 -3.3 -2.3 -1.3",
                   hidden: "252/5/2", target: "-1.-2 0.-2 1.-2 2.-2 -2.-1 -1.-1 0.-1 3.0 -1.1 0.1 -3.2 0.2 -3.3 0.3",
                   draws: 25),
    ]

    /// The model's figures of one band's probe attempts 0 … 45 and of its first drafts with a target.
    struct SampleRow: Sendable {
        /// The attempts whose target is empty.
        let empty: [Int]
        /// The digest of the lines "<k> <crystals> | <hidden> | <target> | <draws>" (or "<k> empty <draws>").
        let drafts: String
        /// How many of the first drafts with a target are compared by the counter, the repair and the start.
        let count: Int
        /// The opening states of those drafts, without locks.
        let openings: Int
        /// Those drafts whose target holds every crystal, so that the carrier starts at offset −R.
        let whole: Int
        /// The digest of the lines "<k> <locks|-> <rounds>" or "<k> ambiguous".
        let repairs: String
        /// The digest of the lines "<k> <start>" or "<k> none" of the settled drafts.
        let starts: String
    }

    /// The sample rows by band index (MODEL: the model's `draft`, `counter`, `repaired` and `draw_start` run on the
    /// probe seeds, 2026-12-26).
    static let sampleRows: [SampleRow] = [
        SampleRow(empty: [], drafts: "ca9066908c93f22850bcdf6886f0df904b78a100b4cdd6192cba00f216ce9e82", count: 45,
                  openings: 119, whole: 6, repairs: "c1de0cedb8dcbab5470becd4c0a1a06fca2d9649189b6dc545b1c2070549190f",
                  starts: "5e30402fffe05629d2aac4fcb2376e146faef95a3c9247a6784862cb9bbb37b5"),
        SampleRow(empty: [], drafts: "aa69e7157f2d2bd308472910aa2f1ad614fabd0c137e7b9af6c081e3523aeba6", count: 45,
                  openings: 157, whole: 5, repairs: "76dbd8c2e201b395ca5ef0e89105421b3074091de578af632a1b5b51e7fc5375",
                  starts: "47dc0f9774eebfc2c9b8af24c8838c72460418ec855811f2163570c8467e9ab3"),
        SampleRow(empty: [17], drafts: "1049b23d401e1e388dc0bab8832a84eedfe42d49822917db651f6da4f8ded929", count: 45,
                  openings: 188, whole: 1, repairs: "3411d01855f063901bf0de5af9a2106c79c4c6420c2e723df04ce7cf1bf285ee",
                  starts: "9543781b1cc9c9f75be175bbace6a42258e4fd2b1174016d9bd58cac93f65d4f"),
        SampleRow(empty: [], drafts: "1c3b6ea5e7830dd94bfeb3b3126dad0d3332800117525ea6a353665e0c9c51a9", count: 16,
                  openings: 77, whole: 1, repairs: "997d6b03161633c5f85982d77af8a7ddc14623a7512c2b86c83e9eb5cc5ed332",
                  starts: "b4e5a18fa0297265c800e1afd35c93d770ea27950281bf68504555ed7c6e7033"),
        SampleRow(empty: [], drafts: "660272c8eecb6a2f290a5adefdaae1b7125d584e77a4c3f0b27d967290a658fd", count: 16,
                  openings: 75, whole: 1, repairs: "2dfd5e935d44601d8ffea06c207a7ff1664edcc78987188320299989230fe2d3",
                  starts: "46d04f8ad3b46796b530a81be563eaa1432975c9c73bba297a6a2e73d21dfe35"),
    ]

    /// One repair case on a probe draft.
    struct RepairCase: Sendable, CustomTestStringConvertible {
        let name: String
        let band: Int
        let attempt: Int
        /// The opening states without a lock, and with only ring index 0, 1, … locked.
        let openings: Int
        let left: [Int]
        /// The ring indices where the first competitor differs from the hidden state.
        let differs: [Int]
        /// The locks and rounds under the band's most locks; nil when `ambiguous`.
        let locked: [Int]?
        let rounds: Int

        var testDescription: String { name }
    }

    /// The repair cases (MODEL; the first three are the task list's; the others show the choice in the result).
    static let repairCases: [RepairCase] = [
        RepairCase(name: "outer ring, then ambiguous", band: 1, attempt: 22, openings: 16, left: [8, 5],
                   differs: [0, 1], locked: nil, rounds: 0),
        RepairCase(name: "tie", band: 4, attempt: 36, openings: 4, left: [2, 2, 4], differs: [0, 1], locked: [0, 1],
                   rounds: 2),
        RepairCase(name: "inner ring", band: 4, attempt: 6, openings: 12, left: [2, 6, 12], differs: [0, 1],
                   locked: [0, 1], rounds: 2),
        RepairCase(name: "a tie locks the inner ring", band: 1, attempt: 222, openings: 2, left: [1, 1],
                   differs: [0, 1], locked: [0], rounds: 1),
        RepairCase(name: "outer ring settles", band: 2, attempt: 729, openings: 4, left: [2, 1], differs: [0, 1],
                   locked: [1], rounds: 1),
        RepairCase(name: "only the outer ring differs", band: 1, attempt: 65, openings: 2, left: [2, 1],
                   differs: [1], locked: [1], rounds: 1),
        RepairCase(name: "only the inner ring differs", band: 1, attempt: 13, openings: 2, left: [1, 2],
                   differs: [0], locked: [0], rounds: 1),
        RepairCase(name: "only the cut differs", band: 2, attempt: 0, openings: 3, left: [2, 3], differs: [],
                   locked: nil, rounds: 0),
    ]

    /// One authored level as the model has it.
    struct AuthoredRow: Sendable {
        let start: String
        let target: String
        let moves: String
        let locked: [Int]
        let budget: Int
        /// The geometry key and the fingerprint of the "gl-key" level at budget 40.
        let key: String
        let fingerprint: String
        /// The ideas, sorted by raw value, comma-separated.
        let ideas: String
    }

    /// The ten authored levels (MODEL: out.txt §authored; keys and fingerprints from the model's `candidate`).
    static let authoredRows: [AuthoredRow] = [
        AuthoredRow(start: "30/5/0", target: "20/5/0", moves: "g1-", locked: [], budget: 5,
                    key: "14bcdab9174261cdb0561bd289711060925fb95f7bbe0ce19991fbccd7839e66",
                    fingerprint: "79c34d326f8ad90c4747edcfb3c7609e3d6afe00793f59f5ccab42abc3e05cd9", ideas: "turn"),
        AuthoredRow(start: "51/4/2", target: "52/4/1", moves: "shift- g2+", locked: [], budget: 6,
                    key: "00deb78f277dbb534d8ff08ba4168cac9d000c586bb5640bd4eab177a0889945",
                    fingerprint: "5d08a9f05efeb0bf00ee44195c75c56e3739d5a8068d477b0b87c0b342f14601",
                    ideas: "shift,turn"),
        AuthoredRow(start: "44/4/0", target: "34/5/1", moves: "cut+ shift+ g1-", locked: [], budget: 7,
                    key: "00f92d894988b034e059aff56a0081b86a681e5cdb762e7e12af8dff0a8a60b1",
                    fingerprint: "6b79a7dc1079df0409c3f4182189448d363f4a7e5c20499ec0aeab09de95285b",
                    ideas: "shift,tilt,turn"),
        AuthoredRow(start: "04/0/-1", target: "05/5/0", moves: "cut- shift+ g2+", locked: [0], budget: 7,
                    key: "042243bf7dc95ec5023862e3c8175e6dcca506dcab6e382fe7a288f32b0a13d8",
                    fingerprint: "49c678e5272c03f02430b5fa402541c260b02dc6fab38147139e46129205703e",
                    ideas: "lock,shift,tilt,turn"),
        AuthoredRow(start: "51/5/1", target: "45/4/1", moves: "cut- g1- g2- g2-", locked: [], budget: 7,
                    key: "1548c289d0b7ec3df23d2262ad42696a3737ce8c16d6353fe7b70553d21a3e0a",
                    fingerprint: "dbabb317954ad40e9ef3e0079536b3255a3adf6767ae4fe8519f6c3dabbbc528",
                    ideas: "pair,tilt,turn"),
        AuthoredRow(start: "45/1/-1", target: "43/3/-1", moves: "cut+ cut+ g2- g2-", locked: [0], budget: 7,
                    key: "2554d00a8457e9fb3ab7fb5b1ea13a305235e1718b1ec80f6252567c2a113047",
                    fingerprint: "01770fc7cd95e3b892d8dd4e6cb9f5b2b7671e7e7e1c223df589d1608d64c6d4",
                    ideas: "lock,thin,tilt,turn"),
        AuthoredRow(start: "233/1/2", target: "443/1/1", moves: "shift- g1+ g1+ g2+", locked: [], budget: 7,
                    key: "1c04e39661acc61d791da1bb9e15baf802b5ecda62da1f1112b4274183946a3c",
                    fingerprint: "be8867242dd9b932a13ba4728d80861a2c60f7de3862076e225cc69967e3648f",
                    ideas: "pair,shell,shift,turn"),
        AuthoredRow(start: "112/4/0", target: "232/3/0", moves: "cut- g1+ g2+ g2+", locked: [], budget: 7,
                    key: "1be4ff4524e741d4167d26fea7bc0e7f86777cc22688ff1b11f65d6a141fbde6",
                    fingerprint: "522651e5ee6d180c847643edeb06f0c355e768123f6bfae0f7e52e6ebfd50f95",
                    ideas: "crowd,pair,shell,tilt,turn"),
        AuthoredRow(start: "000/5/-1", target: "031/0/0", moves: "cut+ shift+ g2+ g2+ g2+ g3+", locked: [], budget: 8,
                    key: "23384d95031a2c61dd2e93de0c1965c3edf1dd1c9673b7c39bfbb6ffd550d257",
                    fingerprint: "35487c51356d468cfc3cef3880c1b7630d0248fceb1d43d68e04c0884c918b25",
                    ideas: "crowd,halfturn,pair,shell,shift,tilt,turn"),
        AuthoredRow(start: "420/3/0", target: "423/0/0", moves: "cut+ cut+ cut+ g3+ g3+ g3+", locked: [], budget: 8,
                    key: "0f3f1917914cae50f5fcd8aba895a87688eabf7d33a2dfdb95a800737f962694",
                    fingerprint: "fc5029a9b406cda7feeb543e9e1b81c20a9e0f842b548ab8f366465d807c3dfc",
                    ideas: "crowd,halfturn,hollow,shell,tilt,turn"),
    ]

    /// One accepted probe attempt at the edge of an idea.
    struct EdgeRow: Sendable {
        let fact: String
        let band: Int
        let attempt: Int
        let start: String
        let target: String
        let ideas: String
    }

    /// Accepted probe attempts at the edges of the ideas (MODEL).
    static let edgeRows: [EdgeRow] = [
        EdgeRow(fact: "no ring turns", band: 0, attempt: 2, start: "10/3/1", target: "10/3/0", ideas: "shift"),
        EdgeRow(fact: "offset 0 is not thin", band: 2, attempt: 1, start: "51/5/-1", target: "52/3/0",
                ideas: "shift,tilt,turn"),
        EdgeRow(fact: "11 crystals are no crowd", band: 2, attempt: 3, start: "11/1/1", target: "03/2/1",
                ideas: "pair,tilt,turn"),
        EdgeRow(fact: "12 crystals are a crowd", band: 3, attempt: 0, start: "035/1/0", target: "531/1/1",
                ideas: "crowd,pair,shell,shift,turn"),
        EdgeRow(fact: "two turns are no half turn", band: 4, attempt: 2, start: "101/2/-2", target: "105/5/-1",
                ideas: "crowd,lock,shell,shift,thin,tilt,turn"),
        EdgeRow(fact: "a locked ring off the cut is not hollow", band: 1, attempt: 464, start: "14/3/0",
                target: "34/3/0", ideas: "lock,turn"),
    ]

    // MARK: Helpers

    /// "accepted" or the rejection reason.
    static func outcome<Value>(_ result: Result<Value, CurriculumRejection>) -> String {
        switch result {
        case .success: return "accepted"
        case .failure(let rejection): return rejection.reason
        }
    }

    /// The accepted value, or nil.
    static func value<Value>(_ result: Result<Value, CurriculumRejection>) -> Value? {
        switch result {
        case .success(let value): return value
        case .failure: return nil
        }
    }

    /// The SHA-256 of `lines`, each followed by LF.
    static func digest(_ lines: [String]) -> String {
        var text: String = ""
        for line in lines { text += line + "\n" }
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// "q.r q.r …" in the given order.
    static func text(_ cells: [Cell]) -> String {
        var parts: [String] = []
        for cell in cells { parts.append("\(cell.q).\(cell.r)") }
        return parts.joined(separator: " ")
    }

    /// "cut+ g1- …" of the edits.
    static func text(_ moves: [Edit]) -> String {
        var parts: [String] = []
        for move in moves { parts.append(GeodeLocksmithSolverFixtures.editText(move)) }
        return parts.joined(separator: " ")
    }

    /// The raw values of `ideas`, sorted, comma-separated.
    static func text(_ ideas: Set<Idea>) -> String {
        var parts: [String] = []
        for idea in ideas { parts.append(idea.rawValue) }
        return parts.sorted().joined(separator: ",")
    }

    /// Prints the seconds since `begin`.
    static func printSeconds(_ label: String, since begin: ContinuousClock.Instant) {
        let parts: (seconds: Int64, attoseconds: Int64) = (ContinuousClock.now - begin).components
        let value: Double = Double(parts.seconds) + Double(parts.attoseconds) / 1e18
        print("GeodeLocksmithCompilerTests \(label) seconds \(String(format: "%.2f", value))")
    }

    /// The standard shape of band index `band`.
    static func shape(_ band: Int) -> Shape {
        Manifest.standard.shapes[band]
    }

    /// `base` with some fields replaced.
    static func changed(_ base: Shape, crystals: [ClosedRange<Int>]? = nil, offset: ClosedRange<Int>? = nil,
                        prelocked: ClosedRange<Int>? = nil, mostLocked: Int? = nil) -> Shape {
        Shape(name: base.name, rings: base.rings, crystals: crystals ?? base.crystals, offset: offset ?? base.offset,
              prelocked: prelocked ?? base.prelocked, mostLocked: mostLocked ?? base.mostLocked,
              halfNormal: base.halfNormal, halfOffset: base.halfOffset, halfTurn: base.halfTurn, moves: base.moves,
              slack: base.slack, attempts: base.attempts, ideas: base.ideas)
    }

    /// `random` after `draws` calls of `next()`.
    static func advanced(_ random: SeededRandom, draws: Int) -> SeededRandom {
        var result: SeededRandom = random
        for _ in 0..<draws { _ = result.next() }
        return result
    }

    /// The generator of probe attempt `attempt` of band index `band`.
    static func probeRandom(band: Int, attempt: Int) -> SeededRandom {
        SeededRandom(seed: SeedDerivation.derive(0x2503 ^ UInt64(band + 1), index: UInt64(attempt)))
    }

    /// The generator of attempt `attempt` at generated level index `index` (0 … 99, by position).
    static func levelRandom(index: Int, attempt: Int) -> SeededRandom {
        let levelSeed: UInt64 = SeedDerivation.derive(Manifest.standardSeed, index: UInt64(index))
        return SeededRandom(seed: SeedDerivation.derive(levelSeed, index: UInt64(attempt)))
    }

    /// The cells of ring `radius` in row-major order, found by the plain distance.
    static func ringCells(_ radius: Int) -> [Cell] {
        var result: [Cell] = []
        for r in -radius...radius {
            for q in -radius...radius where Plain.ringDistance(q, r) == radius { result.append(Cell(q: q, r: r)) }
        }
        return result
    }

    /// `cell` turned by `turns` sixth-turns (q, r) → (−r, q + r).
    static func turned(_ cell: Cell, _ turns: Int) -> Cell {
        var q: Int = cell.q
        var r: Int = cell.r
        for _ in 0..<(((turns % 6) + 6) % 6) { (q, r) = (-r, q + r) }
        return Cell(q: q, r: r)
    }

    /// The image of `cell`: (q, r) → (r, q) when `mirrored`, then `turns` sixth-turns.
    static func image(_ cell: Cell, turns: Int, mirrored: Bool) -> Cell {
        turned(mirrored ? Cell(q: cell.r, r: cell.q) : cell, turns)
    }

    /// `cells` as sorted [q, r] pairs, row-major.
    static func pairs(_ cells: [Cell]) -> [[Int]] {
        var result: [[Int]] = []
        for cell in Plain.rowMajor(cells) { result.append([cell.q, cell.r]) }
        return result
    }

    /// One plain redraw of a draft: the draft (nil for an empty target) and the number of draws.
    static func redraw(_ shape: Shape, random: inout SeededRandom) -> (draft: Draft?, draws: Int) {
        var draws: Int = 0
        func draw(_ range: ClosedRange<Int>) -> Int {
            draws += 1
            return random.int(range)
        }
        var crystals: [Cell] = []
        for ring in 0..<shape.rings {
            var pool: [Cell] = ringCells(ring + 1)
            let count: Int = draw(shape.crystals[ring])
            for _ in 0..<count { crystals.append(pool.remove(at: draw(0...(pool.count - 1)))) }
        }
        var turns: [Int] = []
        for _ in 0..<shape.rings { turns.append(draw(0...5)) }
        let normal: Int = draw(0...5)
        let offset: Int = draw(shape.offset)
        var unlocked: [Int] = Array(0..<shape.rings)
        var prelocked: [Int] = []
        let locks: Int = draw(shape.prelocked)
        for _ in 0..<locks { prelocked.append(unlocked.remove(at: draw(0...(unlocked.count - 1)))) }
        var target: [Cell] = []
        for crystal in crystals {
            let cell: Cell = turned(crystal, turns[Plain.ringDistance(crystal.q, crystal.r) - 1])
            if Plain.normalA[normal] * cell.q + Plain.normalB[normal] * cell.r <= offset { target.append(cell) }
        }
        if target.isEmpty { return (draft: nil, draws: draws) }
        let draft: Draft = Draft(rings: shape.rings, crystals: Plain.rowMajor(crystals),
                                 hidden: State(turns: turns, cutNormal: normal, cutOffset: offset),
                                 target: Plain.rowMajor(target), prelocked: prelocked.sorted())
        return (draft: draft, draws: draws)
    }

    /// One sampled draft: its probe attempt and the generator after the draft.
    struct Sample: Sendable {
        let attempt: Int
        let draft: Draft
        let random: SeededRandom
    }

    /// The first `count` probe drafts of band index `band` with a target, from attempts 0 … 45.
    static func samples(_ band: Int, count: Int) -> [Sample] {
        var result: [Sample] = []
        for attempt in 0...45 where result.count < count {
            var random: SeededRandom = probeRandom(band: band, attempt: attempt)
            guard let draft = value(Compiler.draft(shape(band), random: &random)) else { continue }
            result.append(Sample(attempt: attempt, draft: draft, random: random))
        }
        return result
    }

    /// The draft of probe attempt `attempt` of band index `band`.
    static func probeDraft(_ band: Int, _ attempt: Int) throws -> Draft {
        var random: SeededRandom = probeRandom(band: band, attempt: attempt)
        return try #require(value(Compiler.draft(shape(band), random: &random)))
    }

    /// `draft` with other pre-locked rings.
    static func prelocked(_ draft: Draft, _ rings: [Int]) -> Draft {
        Draft(rings: draft.rings, crystals: draft.crystals, hidden: draft.hidden, target: draft.target,
              prelocked: rings)
    }

    /// The vector [normal, offset + R, turn of each ring not in `locked`] of `state`.
    static func vector(_ state: State, rings: Int, locked: [Int]) -> [Int] {
        var result: [Int] = [state.cutNormal, state.cutOffset + rings]
        for ring in 0..<rings where !locked.contains(ring) { result.append(state.turns[ring]) }
        return result
    }

    /// The state of `vector`, the locked rings at the hidden turns of `draft`.
    static func state(_ vector: [Int], draft: Draft, locked: [Int]) -> State {
        var turns: [Int] = draft.hidden.turns
        var position: Int = 2
        for ring in 0..<draft.rings where !locked.contains(ring) {
            turns[ring] = vector[position]
            position += 1
        }
        return State(turns: turns, cutNormal: vector[0], cutOffset: vector[1] - draft.rings)
    }

    /// The lines of the opening vectors of `draft` under `locked`.
    static func openingLines(_ draft: Draft, locked: [Int]) -> [String] {
        var result: [String] = []
        for vector in Compiler.openings(draft, locked: locked) {
            result.append(state(vector, draft: draft, locked: locked).line)
        }
        return result
    }

    /// A level of `draft` with no lock that the plain oracle can judge (contract §Counter): turns 0, normal 0 and
    /// offset R, where the key holds every crystal, or offset −R when the target does.
    static func carrier(_ draft: Draft) throws -> Level {
        let stored: (q: [Int], r: [Int]) = F.columns(draft.crystals)
        let wanted: (q: [Int], r: [Int]) = F.columns(draft.target)
        let isWhole: Bool = draft.target.count == draft.crystals.count
        return try Level(id: "gl-carrier", rings: draft.rings, crystalQ: stored.q, crystalR: stored.r,
                         turns: Array(repeating: 0, count: draft.rings), cutNormal: 0,
                         cutOffset: isWhole ? -draft.rings : draft.rings, targetQ: wanted.q, targetR: wanted.r,
                         budget: 40)
    }

    /// A draft that hides `hidden` in the committed `level`, its locked rings pre-locked.
    static func draft(of level: Level, hidden: String) -> Draft {
        Draft(rings: level.rings, crystals: level.crystals, hidden: F.state(hidden), target: level.target,
              prelocked: level.locked)
    }

    /// `level` with some fields replaced (crystals and target sorted row-major).
    static func copy(_ level: Level, id: String? = nil, crystals: [Cell]? = nil, start: State? = nil,
                     locked: [Int]? = nil, target: [Cell]? = nil, budget: Int? = nil) throws -> Level {
        let stored: (q: [Int], r: [Int]) = F.columns(Plain.rowMajor(crystals ?? level.crystals))
        let wanted: (q: [Int], r: [Int]) = F.columns(Plain.rowMajor(target ?? level.target))
        let first: State = start ?? level.startState
        return try Level(id: id ?? level.id, rings: level.rings, crystalQ: stored.q, crystalR: stored.r,
                         turns: first.turns, cutNormal: first.cutNormal, cutOffset: first.cutOffset,
                         locked: locked ?? level.locked, targetQ: wanted.q, targetR: wanted.r,
                         budget: budget ?? level.budget)
    }

    /// The cut normal's image under each symmetry, one digit per normal 0 … 5: turns 0 … 5, then the mirrored turns
    /// 0 … 5 (written out from (n + turns) mod 6 and (2 − n + turns) mod 6).
    static let normalImages: [String] = [
        "012345", "123450", "234501", "345012", "450123", "501234",
        "210543", "321054", "432105", "543210", "054321", "105432",
    ]

    /// The digits of `text`.
    static func digits(_ text: String) -> [Int] {
        var result: [Int] = []
        for character in text { result.append(character.wholeNumberValue ?? -1) }
        return result
    }

    /// `state` turned by `turns` sixth-turns after the optional mirror: a mirrored ring turns the other way.
    static func moved(_ state: State, turns: Int, mirrored: Bool) -> State {
        var rings: [Int] = []
        for turn in state.turns { rings.append(mirrored ? (6 - turn) % 6 : turn) }
        let row: [Int] = digits(normalImages[turns + (mirrored ? 6 : 0)])
        return State(turns: rings, cutNormal: row[state.cutNormal], cutOffset: state.cutOffset)
    }

    /// `level` turned and mirrored: crystals, target and cut mapped by plain code; id, locks and budget kept.
    static func moved(_ level: Level, turns: Int, mirrored: Bool) throws -> Level {
        var crystals: [Cell] = []
        for cell in level.crystals { crystals.append(image(cell, turns: turns, mirrored: mirrored)) }
        var target: [Cell] = []
        for cell in level.target { target.append(image(cell, turns: turns, mirrored: mirrored)) }
        return try copy(level, crystals: crystals, start: moved(level.startState, turns: turns, mirrored: mirrored),
                        target: target)
    }

    /// What `checkAuthored` made of a recipe: the accepted level or the refusal, and the seen set afterwards.
    struct AuthoredOutcome {
        var accepted: Accepted?
        var refusal: Failure?
        var seen: Set<String>
    }

    /// `checkAuthored` on the standard recipe `index`, with another search index when given.
    static func checked(_ index: Int, search: Int? = nil, seen: Set<String> = []) -> AuthoredOutcome {
        let base: Recipe = Manifest.standard.authored[index]
        let recipe: Recipe = Recipe(band: base.band, position: base.position, idea: base.idea, note: base.note,
                                    search: search ?? base.search)
        var result: AuthoredOutcome = AuthoredOutcome(seen: seen)
        do {
            result.accepted = try Compiler.checkAuthored(recipe, index: index, manifest: Manifest.standard,
                                                         seen: &result.seen)
        } catch {
            result.refusal = error
        }
        return result
    }

    /// The accepted level of the standard recipe `index`, position 1 with position 0's keys already seen.
    static func authored(_ index: Int) throws -> Accepted {
        let first: AuthoredOutcome = checked(index - index % 2)
        let result: AuthoredOutcome = index % 2 == 0 ? first : checked(index, seen: first.seen)
        return try #require(result.accepted, "recipe \(index): \(String(describing: result.refusal))")
    }

    /// The accepted candidate of probe attempt `attempt` of band index `band`, with an empty seen set.
    static func probed(_ band: Int, _ attempt: Int) throws -> CurriculumCandidate<Accepted> {
        var random: SeededRandom = probeRandom(band: band, attempt: attempt)
        let result: Result<CurriculumCandidate<Accepted>, CurriculumRejection> =
            Compiler.candidate(shape(band), band: band, random: &random, seen: [])
        return try #require(value(result), "band \(band) attempt \(attempt): \(outcome(result))")
    }

    // MARK: T-018 — the draft

    @Test(arguments: 0..<5) func firstDraftEqualsTheModel(band: Int) throws {
        let row: FirstDraft = Self.firstDrafts[band]
        let levelSeed: UInt64 = SeedDerivation.derive(Manifest.standardSeed, index: UInt64(20 * band + 2))
        #expect(levelSeed == row.levelSeed)
        let begin: SeededRandom = Self.levelRandom(index: 20 * band + 2, attempt: 0)
        var random: SeededRandom = begin
        let draft: Draft = try #require(Self.value(Compiler.draft(Self.shape(band), random: &random)))
        #expect(draft.rings == Self.shape(band).rings)
        #expect(Self.text(draft.crystals) == row.crystals)
        #expect(draft.hidden.line == row.hidden)
        #expect(Self.text(draft.target) == row.target)
        #expect(draft.prelocked.isEmpty)
        #expect(random == Self.advanced(begin, draws: row.draws))
    }

    @Test(arguments: 0..<5) func draftsEqualThePlainRedrawAndStayInsideTheirShape(band: Int) {
        let shape: Shape = Self.shape(band)
        let row: SampleRow = Self.sampleRows[band]
        var lines: [String] = []
        var empty: [Int] = []
        for attempt in 0...45 {
            let begin: SeededRandom = Self.probeRandom(band: band, attempt: attempt)
            var random: SeededRandom = begin
            var plainRandom: SeededRandom = begin
            let result: Result<Draft, CurriculumRejection> = Compiler.draft(shape, random: &random)
            let plain: (draft: Draft?, draws: Int) = Self.redraw(shape, random: &plainRandom)
            #expect(Self.value(result) == plain.draft, "attempt \(attempt)")
            #expect(random == Self.advanced(begin, draws: plain.draws), "attempt \(attempt)")
            guard let draft = Self.value(result) else {
                #expect(Self.outcome(result) == "invalidLevel", "attempt \(attempt)")
                empty.append(attempt)
                lines.append("\(attempt) empty \(plain.draws)")
                continue
            }
            var counts: [Int] = Array(repeating: 0, count: shape.rings)
            for cell in draft.crystals { counts[Plain.ringDistance(cell.q, cell.r) - 1] += 1 }
            for ring in 0..<shape.rings {
                #expect(shape.crystals[ring].contains(counts[ring]), "attempt \(attempt) ring \(ring)")
            }
            #expect(shape.offset.contains(draft.hidden.cutOffset), "attempt \(attempt)")
            #expect(shape.prelocked.contains(draft.prelocked.count), "attempt \(attempt)")
            #expect(draft.crystals == Plain.rowMajor(draft.crystals), "attempt \(attempt)")
            #expect(draft.target == Plain.rowMajor(draft.target), "attempt \(attempt)")
            lines.append("\(attempt) \(Self.text(draft.crystals)) | \(draft.hidden.line) | \(Self.text(draft.target))"
                         + " | \(plain.draws)")
        }
        #expect(empty == row.empty)
        #expect(Self.digest(lines) == row.drafts)
    }

    @Test func oneValueRangesAndPrelocksAreDrawn() throws {
        // Two crystals on each of two rings, offset 1 and one pre-lock: 2 + 4 + 2 + 1 + 1 + 2 = 12 draws.
        let fixed: Shape = Self.changed(Self.shape(1), crystals: [2...2, 2...2], offset: 1...1, prelocked: 1...1)
        // As before without a pre-lock: its count is still drawn, 11 draws.
        let free: Shape = Self.changed(fixed, prelocked: 0...0)
        var locks: Set<Int> = []
        for attempt in 0..<20 {
            for (shape, draws) in [(fixed, 12), (free, 11)] {
                let begin: SeededRandom = Self.probeRandom(band: 1, attempt: attempt)
                var random: SeededRandom = begin
                var plainRandom: SeededRandom = begin
                let result: Result<Draft, CurriculumRejection> = Compiler.draft(shape, random: &random)
                #expect(random == Self.advanced(begin, draws: draws), "attempt \(attempt) draws \(draws)")
                #expect(Self.value(result) == Self.redraw(shape, random: &plainRandom).draft, "attempt \(attempt)")
                if draws == 12, let draft = Self.value(result) { locks.formUnion(draft.prelocked) }
            }
        }
        #expect(locks == [0, 1])
    }

    // MARK: T-018 — the counter

    @Test(arguments: 0..<5) func openingsEqualThePlainEnumeration(band: Int) throws {
        let row: SampleRow = Self.sampleRows[band]
        let begin: ContinuousClock.Instant = ContinuousClock.now
        let samples: [Sample] = Self.samples(band, count: row.count)
        try #require(samples.count == row.count)
        var total: Int = 0
        var whole: Int = 0
        for sample in samples {
            let draft: Draft = sample.draft
            if draft.target.count == draft.crystals.count { whole += 1 }
            let level: Level = try Self.carrier(draft)
            var expected: [[Int]] = []
            for state in F.allStates(level) where Plain.judgeText(level, state) == "solved" {
                expected.append(Self.vector(state, rings: draft.rings, locked: []))
            }
            let found: [[Int]] = Compiler.openings(draft, locked: [])
            #expect(found == expected, "attempt \(sample.attempt)")
            #expect(found.contains(Self.vector(draft.hidden, rings: draft.rings, locked: [])),
                    "attempt \(sample.attempt)")
            total += found.count
        }
        #expect(total == row.openings)
        #expect(whole == row.whole)
        Self.printSeconds("openings band \(band) drafts \(samples.count)", since: begin)
    }

    @Test func openingsOfTheCommittedLevels() throws {
        let cases: [(level: Level, hidden: String, lines: [String])] = [
            (level: try F.tight(), hidden: "12/0/1", lines: ["12/0/0", "12/0/1"]),
            (level: try F.solo(), hidden: "20/3/0", lines: ["20/3/0"]),
            (level: try F.locked(), hidden: "10/4/0", lines: ["10/4/0"]),
        ]
        for item in cases {
            let level: Level = item.level
            var expected: [[Int]] = []
            for state in F.allStates(level) where Plain.judgeText(level, state) == "solved" {
                expected.append(Self.vector(state, rings: level.rings, locked: level.locked))
            }
            let draft: Draft = Self.draft(of: level, hidden: item.hidden)
            #expect(Compiler.openings(draft, locked: level.locked) == expected, "\(level.id)")
            #expect(Self.openingLines(draft, locked: level.locked) == item.lines, "\(level.id)")
        }
    }

    // MARK: T-020 — the repair

    @Test(arguments: GeodeLocksmithCompilerTests.repairCases) func repairLocksTheRingThatLeavesFewest(
        item: RepairCase) throws {
        let draft: Draft = try Self.probeDraft(item.band, item.attempt)
        let hidden: [Int] = Self.vector(draft.hidden, rings: draft.rings, locked: [])
        let all: [[Int]] = Compiler.openings(draft, locked: [])
        #expect(all.count == item.openings)
        var left: [Int] = []
        for ring in 0..<draft.rings { left.append(Compiler.openings(draft, locked: [ring]).count) }
        #expect(left == item.left)
        let rival: [Int] = try #require(all.first(where: { (vector: [Int]) -> Bool in vector != hidden }))
        var differs: [Int] = []
        for ring in 0..<draft.rings where rival[2 + ring] != hidden[2 + ring] { differs.append(ring) }
        #expect(differs == item.differs)
        let result: Result<Compiler.Repaired, CurriculumRejection> =
            Compiler.repaired(draft, mostLocked: Self.shape(item.band).mostLocked)
        if let locked = item.locked {
            #expect(Self.value(result) == Compiler.Repaired(locked: locked, rounds: item.rounds))
        } else {
            #expect(Self.outcome(result) == "ambiguous")
        }
    }

    @Test func repairStopsAtTheMostLocksAndAtOneFreeRing() throws {
        // Locking ring index 0 settles this draft, so only the limit refuses it.
        let inner: Draft = try Self.probeDraft(1, 13)
        #expect(Self.outcome(Compiler.repaired(inner, mostLocked: 0)) == "ambiguous")
        #expect(Self.value(Compiler.repaired(inner, mostLocked: 1)) == Compiler.Repaired(locked: [0], rounds: 1))
        // Ring index 1 is already locked: the only free ring is the one that differs, and one ring must stay free.
        #expect(Self.outcome(Compiler.repaired(Self.prelocked(inner, [1]), mostLocked: 2)) == "ambiguous")
        // A pre-lock that settles the draft costs no round and is kept.
        #expect(Self.value(Compiler.repaired(Self.prelocked(inner, [0]), mostLocked: 1))
                == Compiler.Repaired(locked: [0], rounds: 0))
        // Two locks needed, one allowed.
        let deep: Draft = try Self.probeDraft(4, 6)
        #expect(Self.outcome(Compiler.repaired(deep, mostLocked: 1)) == "ambiguous")
        #expect(Compiler.maxRepairs == 3)
    }

    /// The repair rule restated on the unlocked opening vectors: the locks and rounds, or nil for `ambiguous`.
    static func plainRepair(_ draft: Draft, openings: [[Int]], mostLocked: Int) -> (locked: [Int], rounds: Int)? {
        let hidden: [Int] = vector(draft.hidden, rings: draft.rings, locked: [])
        var locked: [Int] = draft.prelocked
        for rounds in 0...3 {
            var open: [[Int]] = []
            for vector in openings {
                var agrees: Bool = true
                for ring in locked where vector[2 + ring] != hidden[2 + ring] { agrees = false }
                if agrees { open.append(vector) }
            }
            if open.count == 1 { return (locked: locked.sorted(), rounds: rounds) }
            guard rounds < 3, locked.count < mostLocked, draft.rings - locked.count >= 2 else { return nil }
            guard let rival = open.first(where: { (vector: [Int]) -> Bool in vector != hidden }) else { return nil }
            var best: (ring: Int, left: Int)?
            for ring in 0..<draft.rings where !locked.contains(ring) && rival[2 + ring] != hidden[2 + ring] {
                var left: Int = 0
                for vector in open where vector[2 + ring] == hidden[2 + ring] { left += 1 }
                if let known = best, known.left <= left { continue }
                best = (ring: ring, left: left)
            }
            guard let choice = best else { return nil }
            locked.append(choice.ring)
        }
        return nil
    }

    /// The fewest steps from `from` to `to` on a ring of six.
    static func ringSteps(_ from: Int, _ to: Int) -> Int {
        let forward: Int = ((to - from) % 6 + 6) % 6
        return min(forward, 6 - forward)
    }

    @Test(arguments: 0..<5) func repairsAndStartsEqualTheirRules(band: Int) throws {
        let begin: ContinuousClock.Instant = ContinuousClock.now
        let shape: Shape = Self.shape(band)
        let row: SampleRow = Self.sampleRows[band]
        var repairs: [String] = []
        var starts: [String] = []
        for sample in Self.samples(band, count: row.count) {
            let draft: Draft = sample.draft
            let label: String = "attempt \(sample.attempt)"
            let result: Result<Compiler.Repaired, CurriculumRejection> =
                Compiler.repaired(draft, mostLocked: shape.mostLocked)
            let plain: (locked: [Int], rounds: Int)? = Self.plainRepair(
                draft, openings: Compiler.openings(draft, locked: []), mostLocked: shape.mostLocked)
            guard let settled = Self.value(result) else {
                #expect(plain == nil, "\(label)")
                #expect(Self.outcome(result) == "ambiguous", "\(label)")
                repairs.append("\(sample.attempt) ambiguous")
                continue
            }
            let locked: [Int] = settled.locked
            #expect(locked == plain?.locked, "\(label)")
            #expect(settled.rounds == plain?.rounds, "\(label)")
            var parts: [String] = []
            for ring in locked { parts.append(String(ring)) }
            repairs.append("\(sample.attempt) \(parts.isEmpty ? "-" : parts.joined(separator: ",")) \(settled.rounds)")

            let hidden: [Int] = Self.vector(draft.hidden, rings: draft.rings, locked: locked)
            var sizes: [Int] = [6, 2 * draft.rings + 1]
            var halves: [Int] = [shape.halfNormal, shape.halfOffset]
            for _ in 2..<hidden.count {
                sizes.append(6)
                halves.append(shape.halfTurn)
            }
            // The offset wraps in the draw and is measured as a line.
            func distance(_ vector: [Int]) -> Int? {
                var steps: Int = Self.ringSteps(hidden[0], vector[0]) + abs(hidden[1] - vector[1])
                for index in 2..<hidden.count { steps += Self.ringSteps(hidden[index], vector[index]) }
                return steps
            }
            var random: SeededRandom = sample.random
            var direct: SeededRandom = sample.random
            // The repair left one opening state, so a draw solves exactly when it is the hidden vector.
            let wanted: [Int]? = CurriculumDraw.start(
                target: hidden, sizes: sizes, halfWidths: halves, moves: shape.moves, tries: 16, random: &direct,
                distance: distance, solves: { (vector: [Int]) -> Bool in vector == hidden })
            let start: State? = Compiler.started(draft, locked: locked, shape: shape, random: &random)
            #expect(random == direct, "\(label)")
            #expect(start == wanted.map { (vector: [Int]) -> State in
                Self.state(vector, draft: draft, locked: locked)
            }, "\(label)")
            guard let start, let wanted else {
                starts.append("\(sample.attempt) none")
                continue
            }
            starts.append("\(sample.attempt) \(start.line)")
            let steps: Int = try #require(distance(wanted))
            #expect(shape.moves.contains(steps), "\(label)")
            for ring in locked { #expect(start.turns[ring] == draft.hidden.turns[ring], "\(label) ring \(ring)") }
            let level: Level = try Compiler.build(draft, locked: locked, start: start, id: "gl-key", budget: 40)
            #expect(level.startState == start && level.locked == locked, "\(label)")
            #expect(level.crystals == draft.crystals && level.target == draft.target, "\(label)")
            #expect(level.id == "gl-key" && level.budget == 40 && !level.certifiedImpossible, "\(label)")
            #expect(GeodeLocksmithSolver.editDistance(level, from: start, to: draft.hidden) == steps, "\(label)")
        }
        #expect(repairs.count == row.count)
        #expect(Self.digest(repairs) == row.repairs)
        #expect(Self.digest(starts) == row.starts)
        Self.printSeconds("repairs band \(band) drafts \(repairs.count)", since: begin)
    }

    @Test func noLevelStandsAtTheHiddenState() throws {
        let draft: Draft = try Self.probeDraft(1, 13)
        var refusal: GeodeLocksmithError?
        do {
            _ = try Compiler.build(draft, locked: [], start: draft.hidden, id: "gl-key", budget: 40)
        } catch {
            refusal = error
        }
        #expect(refusal?.code == .startSolved)
    }

    // MARK: T-020 — the counterexamples of the draft, the repair and the start

    @Test func counterexampleOneBDiffersOnlyInTheCut() throws {
        var random: SeededRandom = Self.levelRandom(index: 2, attempt: 0)
        let draft: Draft = try #require(Self.value(Compiler.draft(Self.shape(0), random: &random)))
        #expect(Self.text(draft.crystals) == "1.-2 2.-2 -1.-1 1.-1 2.-1 1.0 0.1")
        #expect(draft.hidden.line == "33/1/1")
        #expect(Self.openingLines(draft, locked: []) == ["33/0/0", "33/1/1"])
        // No ring differs, so no lock helps, however many are allowed.
        for mostLocked in 0...2 {
            #expect(Self.outcome(Compiler.repaired(draft, mostLocked: mostLocked)) == "ambiguous")
        }
        #expect(Self.outcomeOfCandidate(band: 0, index: 2) == "ambiguous")
    }

    @Test func counterexampleTwoStaysAmbiguousAfterItsLock() throws {
        var random: SeededRandom = Self.levelRandom(index: 30, attempt: 0)
        let draft: Draft = try #require(Self.value(Compiler.draft(Self.shape(1), random: &random)))
        #expect(Self.text(draft.crystals) == "-1.-1 0.-1 2.-1 2.0 0.1")
        #expect(draft.hidden.line == "00/3/0")
        #expect(Self.text(draft.target) == "0.-1 2.-1 2.0 0.1")
        // Ring index 0 holds 0.-1 and 0.1, the same under a half turn.
        #expect(Self.openingLines(draft, locked: []) == ["00/3/0", "30/3/0", "00/4/1", "30/4/1"])
        #expect(Self.openingLines(draft, locked: [0]) == ["00/3/0", "00/4/1"])
        #expect(Self.outcome(Compiler.repaired(draft, mostLocked: 1)) == "ambiguous")
        #expect(Self.outcomeOfCandidate(band: 1, index: 30) == "ambiguous")
    }

    @Test func counterexampleThreeAFindsNoStart() throws {
        let begin: SeededRandom = Self.levelRandom(index: 90, attempt: 0)
        var random: SeededRandom = begin
        let draft: Draft = try #require(Self.value(Compiler.draft(Self.shape(4), random: &random)))
        #expect(draft.crystals.count == 16)
        #expect(draft.hidden.line == "100/3/2")
        #expect(random == Self.advanced(begin, draws: 25))
        #expect(Self.value(Compiler.repaired(draft, mostLocked: 2)) == Compiler.Repaired(locked: [], rounds: 0))
        #expect(Compiler.started(draft, locked: [], shape: Self.shape(4), random: &random) == nil)
        // Sixteen tries of five shifts each (normal, offset and three rings).
        #expect(Compiler.startTries == 16)
        #expect(random == Self.advanced(begin, draws: 25 + 16 * 5))
        #expect(Self.outcomeOfCandidate(band: 4, index: 90) == "noStart")
    }

    /// The outcome of attempt 0 at generated level index `index` of band index `band`, with an empty seen set.
    static func outcomeOfCandidate(band: Int, index: Int) -> String {
        var random: SeededRandom = levelRandom(index: index, attempt: 0)
        return outcome(Compiler.candidate(shape(band), band: band, random: &random, seen: []))
    }

    // MARK: T-022 — the symmetries and the key

    @Test func hexSymmetryHasTheContractSignatures() {
        // Contract hex-symmetry.md §Proof of the signatures: a differing declaration breaks the build here.
        let make: (Int, Bool) -> HexSymmetry = HexSymmetry.init(turns:mirrored:)
        let all: [HexSymmetry] = HexSymmetry.all
        let turns: KeyPath<HexSymmetry, Int> = \.turns
        let mirrored: KeyPath<HexSymmetry, Bool> = \.mirrored
        let inverse: KeyPath<HexSymmetry, HexSymmetry> = \.inverse
        let apply: (HexSymmetry) -> (HexCell) -> HexCell = HexSymmetry.apply(_:)
        let direction: (HexSymmetry) -> (Int) -> Int = HexSymmetry.directionIndex(_:)
        let form: (HexSymmetry) -> (Int, Int) -> (a: Int, b: Int) = HexSymmetry.formImage(a:b:)
        #expect(all.count == 12)
        #expect(all.first == make(0, false))
        let symmetry: HexSymmetry = make(2, true)
        #expect(symmetry[keyPath: turns] == 2)
        #expect(symmetry[keyPath: mirrored])
        #expect(symmetry[keyPath: inverse] == symmetry)
        #expect(apply(symmetry)(Cell(q: 1, r: 0)) == Self.image(Cell(q: 1, r: 0), turns: 2, mirrored: true))
        #expect(direction(symmetry)(0) == 3)
        let normal: (a: Int, b: Int) = form(symmetry)(1, 0)
        #expect(normal.a == -1 && normal.b == -1)
    }

    @Test func normalImageEqualsTheTable() {
        for (position, symmetry) in HexSymmetry.all.enumerated() {
            let row: [Int] = Self.digits(Self.normalImages[position])
            for normal in 0..<6 {
                let found: Int = Compiler.normalImage(normal, under: symmetry)
                #expect(found == row[normal], "symmetry \(position) normal \(normal)")
                // The half plane moves with its cells: the form keeps its value on every cell and its image.
                for cell in Self.ringCells(1) + Self.ringCells(3) {
                    let moved: Cell = Self.image(cell, turns: position % 6, mirrored: position >= 6)
                    let before: Int = Plain.normalA[normal] * cell.q + Plain.normalB[normal] * cell.r
                    let after: Int = Plain.normalA[row[normal]] * moved.q + Plain.normalB[row[normal]] * moved.r
                    #expect(before == after, "symmetry \(position) normal \(normal) cell \(cell.text)")
                }
            }
        }
    }

    @Test func keyImagesOfTheFifthAuthoredLevelEqualTheHandWrittenMaps() throws {
        // gl-041 at its target state 45/4/1, as it is, turned by 2 and mirrored (MODEL: `images`, entries 0, 2 and 6).
        let level: Level = try Self.authored(4).level
        let target: State = F.state("45/4/1")
        let maps: [(symmetry: HexSymmetry, inner: String, outer: String, target: String, normal: Int)] = [
            (symmetry: HexSymmetry(turns: 0, mirrored: false), inner: "0.-1 1.-1 -1.0 1.0",
             outer: "1.-2 -1.-1 -2.1 1.1 -1.2 0.2", target: "1.-2 0.-1 1.-1 -1.0 1.0 -2.1 1.1 -1.2 0.2", normal: 4),
            (symmetry: HexSymmetry(turns: 2, mirrored: false), inner: "1.-1 1.0 -1.1 0.1",
             outer: "1.-2 -1.-1 2.-1 -2.0 -2.1 1.1", target: "1.-2 -1.-1 1.-1 -2.0 1.0 -2.1 -1.1 0.1 1.1", normal: 0),
            (symmetry: HexSymmetry(turns: 0, mirrored: true), inner: "0.-1 -1.0 -1.1 0.1",
             outer: "1.-2 -1.-1 2.-1 2.0 -2.1 1.1", target: "1.-2 0.-1 2.-1 -1.0 2.0 -2.1 -1.1 0.1 1.1", normal: 4),
        ]
        for map in maps {
            let expected: Compiler.KeyImage = Compiler.KeyImage(
                rings: [Self.pairs(F.cells(map.inner)), Self.pairs(F.cells(map.outer))], locked: [],
                target: Self.pairs(F.cells(map.target)), normal: map.normal, offset: 1)
            #expect(Compiler.keyImage(level, target: target, symmetry: map.symmetry) == expected, "\(map.symmetry)")
        }
    }

    @Test(arguments: 0..<5) func keyIsTheSameForEveryImageAndRebasedRing(band: Int) throws {
        let row: FirstDraft = Self.firstDrafts[band]
        let crystals: [Cell] = F.cells(row.crystals)
        let hidden: State = F.state(row.hidden)
        let draft: Draft = Draft(rings: hidden.turns.count, crystals: crystals, hidden: hidden,
                                 target: F.cells(row.target), prelocked: [])
        let level: Level = try Self.copy(Self.carrier(draft), locked: [0])
        let key: String = Compiler.geometryKey(level, target: hidden)
        #expect(key.count == 64)
        let other: State = State(turns: hidden.turns, cutNormal: (hidden.cutNormal + 1) % 6,
                                 cutOffset: hidden.cutOffset)
        #expect(Compiler.geometryKey(level, target: other) != key)
        for turns in 0..<6 {
            for mirrored in [false, true] {
                let label: String = "turns \(turns) mirrored \(mirrored)"
                let copy: Level = try Self.moved(level, turns: turns, mirrored: mirrored)
                let target: State = Self.moved(hidden, turns: turns, mirrored: mirrored)
                #expect(Plain.judgeText(copy, target) == "solved", "\(label)")
                #expect(Compiler.geometryKey(copy, target: target) == key, "\(label)")
                #expect((copy.fingerprint == level.fingerprint) == (turns == 0 && !mirrored), "\(label)")
            }
        }
        for ring in 0..<level.rings {
            for turns in 1..<6 {
                // Ring `ring` stored `turns` further on and turned `turns` less: the same geode.
                let label: String = "ring \(ring) stored \(turns) further"
                var stored: [Cell] = []
                for cell in crystals {
                    let isOnRing: Bool = Plain.ringDistance(cell.q, cell.r) == ring + 1
                    stored.append(isOnRing ? Self.turned(cell, turns) : cell)
                }
                var wanted: [Int] = hidden.turns
                wanted[ring] = (wanted[ring] + 6 - turns) % 6
                let target: State = State(turns: wanted, cutNormal: hidden.cutNormal, cutOffset: hidden.cutOffset)
                let copy: Level = try Self.copy(level, crystals: stored)
                #expect(Plain.judgeText(copy, target) == "solved", "\(label)")
                #expect(Compiler.geometryKey(copy, target: target) == key, "\(label)")
            }
        }
    }

    @Test func onlyTheGeometryMovesTheKey() throws {
        let level: Level = try Self.authored(4).level
        let target: State = F.state("45/4/1")
        let key: String = Compiler.geometryKey(level, target: target)
        #expect(key == Self.authoredRows[4].key)
        // Not keyed: the id, the budget and the start.
        #expect(try Compiler.geometryKey(Self.copy(level, id: "gl-other"), target: target) == key)
        #expect(try Compiler.geometryKey(Self.copy(level, budget: 7), target: target) == key)
        #expect(try Compiler.geometryKey(Self.copy(level, start: F.state("00/0/2")), target: target) == key)
        // Keyed: the target cells, the locks, the target cut and the placed crystals.
        var cells: [Cell] = level.target
        #expect(cells.removeLast() == Cell(q: 0, r: 2))
        var copies: [(name: String, level: Level, target: State)] = [
            (name: "a target cell less", level: try Self.copy(level, target: cells), target: target),
            (name: "a target cell moved", level: try Self.copy(level, target: cells + [Cell(q: 2, r: 0)]),
             target: target),
            (name: "a lock", level: try Self.copy(level, locked: [0]), target: target),
            (name: "the other lock", level: try Self.copy(level, locked: [1]), target: target),
            (name: "the target offset", level: level, target: F.state("45/4/0")),
            (name: "the target normal", level: level, target: F.state("45/3/1")),
            (name: "a target turn", level: level, target: F.state("35/4/1")),
        ]
        copies.append((name: "a crystal less",
                       level: try Self.copy(level, crystals: Array(level.crystals.dropFirst())), target: target))
        var keys: Set<String> = [key]
        for copy in copies {
            let changed: String = Compiler.geometryKey(copy.level, target: copy.target)
            #expect(keys.insert(changed).inserted, "\(copy.name)")
        }
    }

    // MARK: T-022 — the ideas

    @Test func authoredLevelsEqualTheModel() throws {
        for (index, row) in Self.authoredRows.enumerated() {
            let before: Set<String> = index % 2 == 0 ? [] : Self.checked(index - 1).seen
            let result: AuthoredOutcome = Self.checked(index, seen: before)
            let made: Accepted = try #require(result.accepted, "recipe \(index)")
            let label: String = "recipe \(index)"
            #expect(made.level.id == Manifest.keyID && made.level.budget == Manifest.keyBudget, "\(label)")
            #expect(made.level.startState.line == row.start && made.level.locked == row.locked, "\(label)")
            #expect(made.witness.target.line == row.target, "\(label)")
            #expect(Self.text(made.witness.moves) == row.moves, "\(label)")
            #expect(made.witness.moveCount + made.slack == row.budget, "\(label)")
            #expect(made.repairs == row.locked.count, "\(label)")
            #expect(made.level.fingerprint == row.fingerprint, "\(label)")
            #expect(Compiler.geometryKey(made.level, target: made.witness.target) == row.key, "\(label)")
            #expect(result.seen == before.union([row.key, row.fingerprint]), "\(label)")
            #expect(Self.text(Compiler.ideas(made.level, witness: made.witness)) == row.ideas, "\(label)")
        }
    }

    @Test func ideasAtTheirEdges() throws {
        for row in Self.edgeRows {
            let found: CurriculumCandidate<Accepted> = try Self.probed(row.band, row.attempt)
            let made: Accepted = found.value
            #expect(made.level.startState.line == row.start, "\(row.fact)")
            #expect(made.witness.target.line == row.target, "\(row.fact)")
            #expect(Self.text(Compiler.ideas(made.level, witness: made.witness)) == row.ideas, "\(row.fact)")
            // What the filler sorts and remembers by.
            #expect(found.order == made.witness.moveCount, "\(row.fact)")
            #expect(found.fingerprint == made.level.fingerprint, "\(row.fact)")
            #expect(found.key == Compiler.geometryKey(made.level, target: made.witness.target), "\(row.fact)")
        }
    }

    @Test func everyIdeaHasALevelWithItAndOneWithoutIt() {
        var rows: [String] = []
        for row in Self.authoredRows { rows.append(row.ideas) }
        for row in Self.edgeRows { rows.append(row.ideas) }
        for idea in Idea.allCases {
            var with: Int = 0
            for row in rows where row.split(separator: ",").contains(Substring(idea.rawValue)) { with += 1 }
            #expect(with > 0 && with < rows.count, "\(idea.rawValue)")
        }
    }

    @Test func ideasAreIntroducedTwoPerBand() {
        let names: [String] = ["turn", "shift", "tilt", "lock", "pair", "thin", "shell", "crowd", "halfturn", "hollow"]
        #expect(Idea.allCases.count == names.count)
        for (position, idea) in Idea.allCases.enumerated() {
            #expect(idea.rawValue == names[position])
            #expect(Compiler.introduction(of: idea) == position / 2, "\(idea.rawValue)")
        }
    }

    // MARK: T-023 — the stages after the start

    @Test func acceptRefusesWithTheFirstFailedCheck() throws {
        let level: Level = try Self.authored(4).level
        let target: State = F.state("45/4/1")
        let witness: Witness = try #require(
            Self.value(Compiler.accept(level, target: target, moves: 3...4, slack: 3)))
        #expect(Self.text(witness.moves) == "cut- g1- g2- g2-")
        #expect(witness.target == target && witness.solutionCount == 1 && witness.certificate != nil)

        let tight: Level = try F.tight()
        let flagged: Level = try GeodeLocksmithSolverFixtures.cxFlag()
        let cleave: Level = try F.cxCleave()
        let other: State = F.state("45/4/0")
        let opened: State = F.state("10/4/0")
        let cases: [(name: String, result: Result<Witness, CurriculumRejection>, reason: String)] = [
            // Counterexample 3d: flagged, and no state opens it.
            (name: "cx-cleave", result: Compiler.accept(cleave, target: other, moves: 1...6, slack: 2),
             reason: "unsolvable"),
            // Counterexample 1: two states open it. The count is judged before the target, the moves and the slack.
            (name: "tight", result: Compiler.accept(tight, target: F.state("12/0/1"), moves: 1...2, slack: 2),
             reason: "ambiguous"),
            (name: "tight, all wrong", result: Compiler.accept(tight, target: other, moves: 5...6, slack: 40),
             reason: "ambiguous"),
            (name: "another target", result: Compiler.accept(level, target: other, moves: 3...4, slack: 3),
             reason: "targetFails"),
            (name: "another target and range", result: Compiler.accept(level, target: other, moves: 5...6, slack: 40),
             reason: "targetFails"),
            (name: "above the range", result: Compiler.accept(level, target: target, moves: 2...3, slack: 3),
             reason: "outOfBand"),
            (name: "below the range, slack too large",
             result: Compiler.accept(level, target: target, moves: 5...6, slack: 40), reason: "outOfBand"),
            (name: "slack 36", result: Compiler.accept(level, target: target, moves: 4...4, slack: 36),
             reason: "accepted"),
            (name: "slack 37", result: Compiler.accept(level, target: target, moves: 4...4, slack: 37),
             reason: "overBudget"),
            // Counterexample 3c: solved in three edits, but flagged as impossible.
            (name: "cx-flag", result: Compiler.accept(flagged, target: opened, moves: 3...3, slack: 2),
             reason: "unverified"),
            (name: "cx-flag, slack 38", result: Compiler.accept(flagged, target: opened, moves: 3...3, slack: 38),
             reason: "overBudget"),
        ]
        for item in cases { #expect(Self.outcome(item.result) == item.reason, "\(item.name)") }
        #expect(Compiler.workBudget == GeodeLocksmithSolver.defaultBudget)
    }

    @Test func counterexamplesOfTheSolverKeepTheirFigures() throws {
        guard case .solved(let witness) = try GeodeLocksmithSolver.solve(GeodeLocksmithSolverFixtures.cxFlag()) else {
            Issue.record("cx-flag is not solved")
            return
        }
        #expect(Self.text(witness.moves) == "cut+ cut+ g1+" && witness.solutionCount == 1)
        guard case .unsolvable(let work, let certificate) = try GeodeLocksmithSolver.solve(F.cxCleave()) else {
            Issue.record("cx-cleave is not unsolvable")
            return
        }
        #expect(work == 97 && certificate?.entries.count == 80)
    }

    @Test func drawnAttemptsReachFourReasons() {
        // Band index 2's attempt 17 has an empty target; the others are counterexamples 1b, 3a and 3b.
        var random: SeededRandom = Self.probeRandom(band: 2, attempt: 17)
        #expect(Self.outcome(Compiler.candidate(Self.shape(2), band: 2, random: &random, seen: [])) == "invalidLevel")
        #expect(Self.outcomeOfCandidate(band: 0, index: 2) == "ambiguous")
        #expect(Self.outcomeOfCandidate(band: 4, index: 90) == "noStart")
        #expect(Self.outcomeOfCandidate(band: 0, index: 6) == "untaught")
    }

    @Test func counterexampleThreeBTurnsTwoRingsTooEarly() throws {
        var random: SeededRandom = Self.levelRandom(index: 6, attempt: 0)
        let draft: Draft = try #require(Self.value(Compiler.draft(Self.shape(0), random: &random)))
        #expect(draft.hidden.line == "51/1/1")
        let start: State = try #require(Compiler.started(draft, locked: [], shape: Self.shape(0), random: &random))
        #expect(start.line == "40/1/1")
        let level: Level = try Compiler.build(draft, locked: [], start: start, id: "gl-key", budget: 40)
        let witness: Witness = try #require(
            Self.value(Compiler.accept(level, target: draft.hidden, moves: 1...2, slack: 4)))
        #expect(Self.text(witness.moves) == "g1+ g2+")
        #expect(Self.text(Compiler.ideas(level, witness: witness)) == "pair,turn")
        // `pair` is taught from band index 2 on.
        for band in 0..<5 {
            let result: Result<Witness, CurriculumRejection> =
                Compiler.finish(level, target: draft.hidden, shape: Self.shape(0), band: band, seen: [])
            #expect(Self.outcome(result) == (band < 2 ? "untaught" : "accepted"), "band \(band)")
        }
    }

    @Test func turnedAndMirroredCopiesAreRefused() throws {
        let level: Level = try Self.authored(4).level
        let row: AuthoredRow = Self.authoredRows[4]
        let seen: Set<String> = [row.key, row.fingerprint]
        for (turns, mirrored, line) in [(2, false, "45/0/1"), (0, true, "21/4/1")] {
            let copy: Level = try Self.moved(level, turns: turns, mirrored: mirrored)
            let target: State = Self.moved(F.state(row.target), turns: turns, mirrored: mirrored)
            #expect(target.line == line)
            #expect(Compiler.geometryKey(copy, target: target) == row.key, "\(line)")
            #expect(copy.fingerprint != row.fingerprint, "\(line)")
            let fresh: Result<Witness, CurriculumRejection> =
                Compiler.finish(copy, target: target, shape: Self.shape(2), band: 2, seen: [])
            let witness: Witness = try #require(Self.value(fresh), "\(line): \(Self.outcome(fresh))")
            #expect(witness.solutionCount == 1 && witness.moveCount == 4, "\(line)")
            let cases: [(shape: Int, band: Int, reason: String)] = [
                (shape: 2, band: 2, reason: "duplicate"),
                // The ideas are judged before the seen set, the moves before the ideas.
                (shape: 2, band: 1, reason: "untaught"),
                (shape: 1, band: 1, reason: "outOfBand"),
            ]
            for item in cases {
                let result: Result<Witness, CurriculumRejection> = Compiler.finish(
                    copy, target: target, shape: Self.shape(item.shape), band: item.band, seen: seen)
                #expect(Self.outcome(result) == item.reason, "\(line) shape \(item.shape) band \(item.band)")
            }
        }
    }

    @Test func keyOrFingerprintAloneIsADuplicate() throws {
        let level: Level = try Self.authored(4).level
        let row: AuthoredRow = Self.authoredRows[4]
        let cases: [(seen: Set<String>, reason: String)] = [
            (seen: [], reason: "accepted"),
            (seen: [Self.authoredRows[5].key, Self.authoredRows[5].fingerprint], reason: "accepted"),
            (seen: [row.key], reason: "duplicate"),
            (seen: [row.fingerprint], reason: "duplicate"),
        ]
        for item in cases {
            let result: Result<Witness, CurriculumRejection> = Compiler.finish(
                level, target: F.state(row.target), shape: Self.shape(2), band: 2, seen: item.seen)
            #expect(Self.outcome(result) == item.reason, "\(item.seen.count) seen")
        }
    }

    // MARK: The entry of an accepted level

    @Test func firstRecipeBecomesTheFirstEntry() throws {
        let manifest: Manifest = Manifest.standard
        let recipe: Recipe = manifest.authored[0]
        let varieties: [LevelVariety] = Compiler.varieties(manifest)
        #expect(varieties.count == 100)
        let entry: GeodeLocksmithCurriculumEntry = try Compiler.entry(
            manifest, band: 0, index: 0, accepted: Self.authored(0), idea: recipe.idea, note: recipe.note,
            varieties: varieties)
        #expect(entry.level.id == "gl-001" && entry.level.budget == 5)
        #expect(entry.index == 0 && entry.band == 0 && entry.slot == 0 && entry.attempt == 0 && entry.authored)
        #expect(entry.moveCount == 1 && entry.idea == .turn && entry.note == recipe.note)
        // MODEL: the first digest line.
        #expect(GeodeLocksmithCurriculum.digestLine(entry)
                == "163d10f7d166e0cd5df4cd098712221474d96d621a8960d10329d87be4bf6bb3 1 20/5/0")
        #expect(Compiler.seenKeys(of: entry) == [Self.authoredRows[0].key, Self.authoredRows[0].fingerprint])
    }

    // MARK: T-040 — refused recipes and slots

    @Test func recipesOutsideTheirRuleAreRefused() {
        // MODEL: authored_refusals.txt.
        let cases: [(index: Int, search: Int, reason: String)] = [
            (index: 2, search: 0, reason: "untaught"),
            (index: 2, search: 3, reason: "ambiguous"),
            // A third shell, but with 12 or more crystals: position 0 must lack the band's second idea.
            (index: 6, search: 0, reason: "idea"),
            // No hollow ring: position 1 must use its idea.
            (index: 9, search: 0, reason: "idea"),
        ]
        for item in cases {
            let label: String = "recipe \(item.index) search \(item.search)"
            var seen: Set<String> = []
            if item.index % 2 == 1 { seen = Self.checked(item.index - 1).seen }
            #expect(seen.count == (item.index % 2 == 1 ? 2 : 0), "\(label)")
            let result: AuthoredOutcome = Self.checked(item.index, search: item.search, seen: seen)
            #expect(result.accepted == nil, "\(label)")
            #expect(result.refusal == .recipe(index: item.index, reason: item.reason), "\(label)")
            #expect(result.seen == seen, "\(label)")
        }
    }

    @Test func repeatedRecipeIsRefusedAsADuplicate() {
        let first: AuthoredOutcome = Self.checked(0)
        #expect(first.accepted != nil && first.seen.count == 2)
        let second: AuthoredOutcome = Self.checked(0, seen: first.seen)
        #expect(second.refusal == .recipe(index: 0, reason: "duplicate"))
        #expect(second.seen == first.seen)
    }

    @Test func bandsAndSlotsOutsideTheCatalogAreRefused() {
        let cases: [(band: Int, slot: Int, reason: String)] = [
            (band: 5, slot: 2, reason: "band"),
            (band: -1, slot: 2, reason: "band"),
            (band: 0, slot: 1, reason: "position"),
            (band: 4, slot: 20, reason: "position"),
        ]
        for item in cases {
            var entry: GeodeLocksmithCurriculumEntry?
            var refusal: Failure?
            do {
                entry = try Compiler.compileSlot(Manifest.standard, band: item.band, slot: item.slot, seen: [])
            } catch {
                refusal = error
            }
            #expect(entry == nil, "band \(item.band) slot \(item.slot)")
            #expect(refusal == .shape(band: item.band, reason: item.reason), "band \(item.band) slot \(item.slot)")
        }
    }
}
