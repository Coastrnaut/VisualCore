// SnowflakeFoundryCompilerTests — feature R03-G24-03 T-R03G2403-018, 020, 022 and 023 (agent E) (FR-R03G2403-004,
// -005, -007, -008; SC-R03G2403-003, -007; research D2 … D5, D7; contracts/compiler.md §Tests and §Internal surface).
// The level compiler of Snowflake Foundry, stage by stage:
// - T-018: the five first drafts with every field, reason and draw count; the refused mould; every draw taken for a
//   one-value range; every draft equal to a plain redraw in the normative order and inside its shape; the exact
//   counter against a plain enumeration through `SnowflakeFoundryMould.physicalJudge` on a carrier level without a
//   lock and with start `000000` (it grows nothing, so it never solves and no draft is skipped);
// - T-020: counterexamples 1 and 2, the repair's choice and tie rule against a restatement of the rule, the walk
//   level and the walked start against `PuzzleWalk.walk` and `PuzzleReplay.replayed`;
// - T-022: the twelve key images, the key over the 156 symmetric and translated copies of fx-small, the changes that
//   move the key and those that do not, the ideas, the introduction table;
// - T-023: the stages after the walk, one case per reason, and their order.
//
// Bands count from 0 here (the spec's band 1 is band index 0). Expected numbers are the spec's or the lead's
// independent model's (`g2403`, prediction digest 9e69f069…), marked `MODEL:`; everything else is restated by plain
// code in this file and in `SnowflakeFoundryPlain` (its own cells, growth and symmetry maps), never read from the
// compiler. The symmetric copies use this file's own turn (q, r) → (−r, q + r) and mirror (q, r) → (r, q).
// Draw counts are compared by generator equality with a fresh generator advanced by that many `next()` calls.
// Every seed derives from the standard manifest seed, the probe seeds or a literal. Seconds are printed, never
// asserted.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SnowflakeFoundryCore

@Suite struct SnowflakeFoundryCompilerTests {
    typealias Compiler = SnowflakeFoundryCompiler
    typealias Manifest = SnowflakeFoundryCurriculumManifest
    typealias Shape = SnowflakeFoundryBandShape
    typealias Draft = SnowflakeFoundryDraft
    typealias Level = SnowflakeFoundryLevel
    typealias Rule = SnowflakeFoundryRule
    typealias Edit = SnowflakeFoundryEdit
    typealias Cell = SnowflakeFoundryCell
    typealias Idea = SnowflakeFoundryIdea
    typealias Witness = SnowflakeFoundryWitness
    typealias F = SnowflakeFoundryFixtures
    typealias Plain = SnowflakeFoundryPlain

    // MARK: Expected values

    /// One first draft: position 2, attempt 0 of a band (all five are `bare`).
    struct FirstDraft: Sendable {
        /// The level seed `derive(S, 20 · band + 2)`.
        let levelSeed: UInt64
        /// The drawn bounds, seeds (row-major), ticks and hidden rule.
        let bounds: [Int]
        let seeds: String
        let ticks: Int
        let hidden: String
        /// The draws of the draft (and of the whole attempt, since `bare` ends it).
        let draws: Int
    }

    /// The five first drafts by band index (MODEL: out.txt "## first drafts").
    static let firstDrafts: [FirstDraft] = [
        FirstDraft(levelSeed: 0x71a5_21fb_3c4f_db32, bounds: [3, 3, 3, 3, 3, 3], seeds: "1.1", ticks: 2,
                   hidden: "020111", draws: 10),
        FirstDraft(levelSeed: 0x2e85_6618_dd2e_f931, bounds: [4, 4, 4, 4, 4, 4], seeds: "-2.4", ticks: 3,
                   hidden: "022220", draws: 10),
        FirstDraft(levelSeed: 0x34e5_3c49_bbdf_37c3, bounds: [3, 4, 3, 4, 2, 2], seeds: "-3.3", ticks: 5,
                   hidden: "210120", draws: 15),
        FirstDraft(levelSeed: 0x7392_0d58_d454_67b6, bounds: [4, 3, 3, 3, 3, 4], seeds: "3.-3 2.1", ticks: 5,
                   hidden: "210010", draws: 16),
        FirstDraft(levelSeed: 0x3a21_2bc0_cc57_d3b9, bounds: [6, 6, 4, 6, 5, 3], seeds: "3.-2 0.-1 -3.0", ticks: 8,
                   hidden: "011221", draws: 17),
    ]

    /// One counter case: the non-`bare` probe drafts number `first` … `first + count − 1` of a band, with the model's
    /// total of solving rules and the digest of its lines "<attempt> <hidden> <solving rules…>".
    struct CounterRange: Sendable, CustomTestStringConvertible {
        let band: Int
        let first: Int
        let count: Int
        let total: Int
        let digest: String

        var testDescription: String { "band \(band) drafts \(first)…\(first + count - 1)" }
    }

    /// The counter cases, 200 drafts in all; band indices 3 and 4 in halves, so that no case exceeds 10 s serial
    /// (MODEL: the model's `count` without locks on the same probe drafts).
    static let counterRanges: [CounterRange] = [
        CounterRange(band: 0, first: 0, count: 45, total: 5_004,
                     digest: "3ac45724aa4a37613afa7fd66be1a36c83b2262af5940770c893f0aab4ed4c96"),
        CounterRange(band: 1, first: 0, count: 45, total: 1_466,
                     digest: "6d8b698ae9b6847d7b841df3505b3b61412b133f742c7ae896d292a86bb0471e"),
        CounterRange(band: 2, first: 0, count: 45, total: 692,
                     digest: "5888a0b801428707fa2dea484128ccb5f434a911c5ee946b2d0cfd253b3c8db4"),
        CounterRange(band: 3, first: 0, count: 23, total: 79,
                     digest: "34d5161f02beb33f48be0f09fefb236c1d1944038b6b5934ec3a08ee1fb8d880"),
        CounterRange(band: 3, first: 23, count: 22, total: 97,
                     digest: "bf377bd640856cd8f4a6a105bc9e4a449061cda2e3cbf40a113380cc58c311f8"),
        CounterRange(band: 4, first: 0, count: 10, total: 62,
                     digest: "1b09d44d7d8ce77ab41fc230d74224459806efb2fe451161d4d6601c2df7544e"),
        CounterRange(band: 4, first: 10, count: 10, total: 50,
                     digest: "6bc122f33ed00bae960ad328998e345c3fd3356d1ebce8ced1b025a9a52188da"),
    ]

    /// The repairs and walks of one band's sampled drafts, as the model has them: `ambiguous` drafts, repair rounds
    /// decided by a tie, and the digests of the lines "<attempt> <locks|-> <rounds>" (or "<attempt> ambiguous") and
    /// "<attempt> <steps> <start>".
    struct RepairRow: Sendable {
        let ambiguous: Int
        let ties: Int
        let repairs: String
        let walks: String
    }

    /// The repair rows by band index (MODEL: the model's `repaired` and `started` on the same probe drafts).
    static let repairRows: [RepairRow] = [
        RepairRow(ambiguous: 0, ties: 10,
                  repairs: "798203412660d1aa2f9fea1d389d8f699ec6b95a31dd2663a37050403c5888bf",
                  walks: "f1780a7ceac264dbc19077c28ea5f0bee898af95c46685a88399d9af31d9e2bc"),
        RepairRow(ambiguous: 5, ties: 2,
                  repairs: "590c6e6d98e80b4072e7ff46f2ae25d592ac975bf162ba192d3942e83df8635e",
                  walks: "f4949223e515bc27e7e78aae7b4c367a4e859950124bf57681f21d6c8295ccc1"),
        RepairRow(ambiguous: 11, ties: 6,
                  repairs: "5746d0d017b579c0d8d30e07f2967c52304c952849d6b537c350269c70109e79",
                  walks: "78e26312ad33b1872bc672e3d0646fe7f320ed161f3b7ff647473875ecb030ed"),
        RepairRow(ambiguous: 5, ties: 0,
                  repairs: "8236bcc5a49a5f9b4500c15013cb06c636d862eea8ba60dd04290201ec2c5dc2",
                  walks: "2800fd3ecdfd8088e8d41c5913b8a9c506d11dfc892813f5a9687674f2126deb"),
        RepairRow(ambiguous: 9, ties: 1,
                  repairs: "af7f4cea5615255820c7bbe5afdd07e880c0afc677f0e497a43e199ea6e68476",
                  walks: "2fbbeb580a1d3a518a41bb037eab36be39c7ed338cb7c7d95de1e01bb5ca1070"),
    ]

    /// One authored level as literals, with the ideas it uses.
    struct IdeaRow: Sendable {
        let id: String
        let mould: [Int]
        let seeds: String
        let ticks: Int
        let locked: [Int]
        let start: String
        let target: String
        let budget: Int
        /// The first 16 digits of the stored fingerprint.
        let fingerprint: String
        /// The ideas, sorted by raw value, comma-separated.
        let ideas: String
    }

    /// The ten authored levels, typed in and not compiled (MODEL: out.txt "## authored"; research D6).
    static let ideaRows: [IdeaRow] = [
        IdeaRow(id: "sf-001", mould: [3, 3, 3, 3, 3, 3], seeds: "3.-3", ticks: 2, locked: [2, 3, 4, 5],
                start: "111002", target: "101002", budget: 5, fingerprint: "cff634cb994a7f36", ideas: "lock"),
        IdeaRow(id: "sf-002", mould: [2, 2, 2, 2, 2, 2], seeds: "1.1", ticks: 2, locked: [2, 3, 4, 5],
                start: "210121", target: "110121", budget: 5, fingerprint: "48026fbc12404425", ideas: "freeze,lock"),
        IdeaRow(id: "sf-021", mould: [3, 3, 3, 3, 3, 3], seeds: "1.1 0.2", ticks: 2, locked: [2, 3, 4, 5],
                start: "221100", target: "101100", budget: 6, fingerprint: "998663168760552b",
                ideas: "freeze,lock,twin"),
        IdeaRow(id: "sf-022", mould: [2, 2, 2, 2, 2, 2], seeds: "0.-1 1.0", ticks: 2, locked: [0, 3, 4, 5],
                start: "220121", target: "212121", budget: 6, fingerprint: "a605fa2a7c7cd4fa",
                ideas: "freeze,lock,thaw,twin"),
        IdeaRow(id: "sf-041", mould: [4, 2, 3, 4, 4, 4], seeds: "-2.-2 -1.-1", ticks: 3, locked: [3, 4, 5],
                start: "011010", target: "120010", budget: 6, fingerprint: "848966fea4dd90be",
                ideas: "facet,freeze,lock,thaw,twin"),
        IdeaRow(id: "sf-042", mould: [3, 4, 3, 2, 2, 2], seeds: "2.-1", ticks: 5, locked: [4, 5],
                start: "222000", target: "120100", budget: 6, fingerprint: "d62a89adba1bf2a0",
                ideas: "crowd,facet,freeze,lock,thaw"),
        IdeaRow(id: "sf-061", mould: [4, 3, 4, 3, 4, 4], seeds: "1.-3", ticks: 6, locked: [5],
                start: "011202", target: "101022", budget: 7, fingerprint: "1f501845c17e7555",
                ideas: "crowd,facet,freeze,lock,long,thaw"),
        IdeaRow(id: "sf-062", mould: [3, 3, 3, 4, 3, 3], seeds: "1.-1 2.-1 1.2", ticks: 5, locked: [5],
                start: "220100", target: "121010", budget: 7, fingerprint: "8b1691daa7941d85",
                ideas: "crowd,facet,freeze,lock,thaw,trio,twin"),
        IdeaRow(id: "sf-081", mould: [5, 5, 6, 4, 4, 6], seeds: "-2.0 0.1", ticks: 5, locked: [5],
                start: "021102", target: "102222", budget: 7, fingerprint: "eb8d1d31767b71d1",
                ideas: "crowd,facet,freeze,lock,thaw,twin,wide"),
        IdeaRow(id: "sf-082", mould: [5, 3, 6, 6, 3, 3], seeds: "3.-1 -4.3", ticks: 7, locked: [],
                start: "022200", target: "110112", budget: 8, fingerprint: "53296e947e730e9c",
                ideas: "crowd,facet,freeze,hexad,long,thaw,twin,wide"),
    ]

    // MARK: Helpers

    /// "accepted" or the rejection reason.
    static func outcome<Value>(_ result: Result<Value, CurriculumRejection>) -> String {
        switch result {
        case .success: return "accepted"
        case .failure(let rejection): return rejection.reason
        }
    }

    /// The dials of a six-digit rule line ("112021").
    static func dials(_ line: String) -> [Int] {
        var result: [Int] = []
        for character in line { result.append(character.wholeNumberValue ?? -1) }
        return result
    }

    /// The rule line of `values`.
    static func line(_ values: [Int]) -> String {
        Rule(dials: values).line
    }

    /// The SHA-256 of a text's UTF-8 bytes.
    static func sha(_ text: String) -> String {
        StableHash.sha256Hex(Array(text.utf8))
    }

    /// Seconds since `start` with two decimals.
    static func seconds(since start: ContinuousClock.Instant) -> String {
        let duration: Duration = ContinuousClock.now - start
        let value: Double = Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
        return String(format: "%.2f", value)
    }

    /// The standard shape of band index `band`.
    static func shape(_ band: Int) -> Shape {
        Manifest.standard.shapes[band]
    }

    /// `base` with some fields replaced.
    static func changed(_ base: Shape, bounds: ClosedRange<Int>? = nil, regular: Bool? = nil,
                        seeds: ClosedRange<Int>? = nil, ticks: ClosedRange<Int>? = nil, growth: Int? = nil,
                        prelocked: [Int]? = nil, mostLocked: Int? = nil, walk: ClosedRange<Int>? = nil) -> Shape {
        Shape(name: base.name, bounds: bounds ?? base.bounds, regular: regular ?? base.regular,
              seeds: seeds ?? base.seeds, ticks: ticks ?? base.ticks, growth: growth ?? base.growth,
              prelocked: prelocked ?? base.prelocked, mostLocked: mostLocked ?? base.mostLocked,
              walk: walk ?? base.walk, moves: base.moves, slack: base.slack, attempts: base.attempts,
              ideas: base.ideas)
    }

    /// A fresh generator of `seed` after `draws` calls of `next()`.
    static func advanced(seed: UInt64, draws: Int) -> SeededRandom {
        advanced(SeededRandom(seed: seed), draws: draws)
    }

    /// `random` after `draws` more calls of `next()`.
    static func advanced(_ random: SeededRandom, draws: Int) -> SeededRandom {
        var result: SeededRandom = random
        for _ in 0..<max(0, draws) { _ = result.next() }
        return result
    }

    /// The probe seed `derive(0x2403 ^ (band + 1), attempt)`.
    static func probeSeed(band: Int, attempt: Int) -> UInt64 {
        SeedDerivation.derive(0x2403 ^ UInt64(band + 1), index: UInt64(attempt))
    }

    /// The draws of a full draft: the bounds (one or six), the seed count, one per seed, the ticks, six dials.
    static func draftDraws(_ shape: Shape, seeds: Int) -> Int {
        (shape.regular ? 1 : 6) + 1 + seeds + 1 + 6
    }

    /// One plain redraw of an attempt in the normative order of research D3, on the plain cells and the plain growth.
    struct Redraw {
        var bounds: [Int] = []
        var seeds: [Cell] = []
        var ticks: Int = 0
        var hidden: [Int] = []
        var target: [Cell] = []
        /// "accepted", "mould" or "bare".
        var outcome: String = "accepted"
    }

    /// Whether every facet of `bounds` touches a plain mould cell.
    static func touches(_ bounds: [Int]) -> Bool {
        bounds == facetMaxima(Plain.cells(mould: bounds))
    }

    /// The largest value of each facet form over `cells`: q, q + r, r, −q, −q − r, −r.
    static func facetMaxima(_ cells: [Cell]) -> [Int] {
        var result: [Int] = Array(repeating: Int.min, count: 6)
        for cell in cells {
            let forms: [Int] = [cell.q, cell.q + cell.r, cell.r, -cell.q, -cell.q - cell.r, -cell.r]
            for facet in 0..<6 { result[facet] = max(result[facet], forms[facet]) }
        }
        return result
    }

    /// The attempt `random` draws under `shape`, restated plainly.
    static func redraw(_ shape: Shape, random: inout SeededRandom) -> Redraw {
        var result: Redraw = Redraw()
        if shape.regular {
            result.bounds = Array(repeating: random.int(shape.bounds), count: 6)
        } else {
            for _ in 0..<6 { result.bounds.append(random.int(shape.bounds)) }
        }
        if !touches(result.bounds) {
            result.outcome = "mould"
            return result
        }
        var pool: [Cell] = Plain.cells(mould: result.bounds)
        let count: Int = random.int(shape.seeds)
        for _ in 0..<count { result.seeds.append(pool.remove(at: random.int(0...(pool.count - 1)))) }
        result.seeds.sort { (left: Cell, right: Cell) -> Bool in (left.r, left.q) < (right.r, right.q) }
        result.ticks = random.int(shape.ticks)
        for _ in 0..<6 { result.hidden.append(random.int(0...2)) }
        result.target = Plain.finalIce(mould: result.bounds, seeds: result.seeds, ticks: result.ticks,
                                       dials: result.hidden)
        if result.target.count < count + shape.growth { result.outcome = "bare" }
        return result
    }

    /// One sampled draft: its probe attempt and the generator after the draft (the next draw is the walk length).
    struct Sample: Sendable {
        let attempt: Int
        let draft: Draft
        let random: SeededRandom
    }

    /// The first non-`bare` probe drafts of every band: 45 in band indices 0 … 3, 20 in band index 4.
    static let samples: [[Sample]] = {
        var result: [[Sample]] = []
        for band in 0..<5 {
            let wanted: Int = band < 4 ? 45 : 20
            var list: [Sample] = []
            var attempt: Int = 0
            while list.count < wanted && attempt < 1_000 {
                var random: SeededRandom = SeededRandom(seed: probeSeed(band: band, attempt: attempt))
                if case .success(let draft) = Compiler.draft(shape(band), random: &random) {
                    list.append(Sample(attempt: attempt, draft: draft, random: random))
                }
                attempt += 1
            }
            result.append(list)
        }
        return result
    }()

    /// The repairs of ``samples``, computed once.
    static let repairs: [[Result<Compiler.Repaired, CurriculumRejection>]] = {
        var result: [[Result<Compiler.Repaired, CurriculumRejection>]] = []
        for band in 0..<5 {
            var list: [Result<Compiler.Repaired, CurriculumRejection>] = []
            for sample in samples[band] { list.append(Compiler.repaired(sample.draft, shape: shape(band))) }
            result.append(list)
        }
        return result
    }()

    /// A hand-built draft whose target is the plain final ice of `hidden`.
    static func handDraft(bounds: [Int], seeds: String, ticks: Int, hidden: String) -> Draft {
        let cells: [Cell] = F.cells(seeds)
        let rule: [Int] = dials(hidden)
        return Draft(bounds: bounds, seeds: cells, ticks: ticks, hidden: rule,
                     target: Plain.finalIce(mould: bounds, seeds: cells, ticks: ticks, dials: rule))
    }

    /// Counterexample 1: mould 2 × 6, seed 0.0, 1 tick, rule `100000`.
    static func manyAnswers() -> Draft {
        handDraft(bounds: [2, 2, 2, 2, 2, 2], seeds: "0.0", ticks: 1, hidden: "100000")
    }

    /// Counterexample 2: mould 5,4,6,4,6,6, seeds -1.-1 0.-1 -1.5, 8 ticks, rule `210011`.
    static func sixAnswers() -> Draft {
        handDraft(bounds: [5, 4, 6, 4, 6, 6], seeds: "-1.-1 0.-1 -1.5", ticks: 8, hidden: "210011")
    }

    /// The level of `draft` with the given start and locks.
    static func level(_ draft: Draft, id: String, start: [Int], locked: [Int]) throws -> Level {
        let seeds: (q: [Int], r: [Int]) = F.columns(draft.seeds)
        let target: (q: [Int], r: [Int]) = F.columns(draft.target)
        return try Level(id: id, mould: draft.bounds, seedQ: seeds.q, seedR: seeds.r, ticks: draft.ticks,
                         dials: start, locked: locked, targetQ: target.q, targetR: target.r, budget: 40)
    }

    /// `level` with some fields replaced (target cells sorted row-major).
    static func copy(_ level: Level, id: String? = nil, ticks: Int? = nil, start: [Int]? = nil,
                     locked: [Int]? = nil, target: [Cell]? = nil, budget: Int? = nil) throws -> Level {
        let cells: (q: [Int], r: [Int]) = F.columns((target ?? level.target).sorted())
        return try Level(id: id ?? level.id, mould: level.mould, seedQ: level.seedQ, seedR: level.seedR,
                         ticks: ticks ?? level.ticks, dials: start ?? level.dials, locked: locked ?? level.locked,
                         targetQ: cells.q, targetR: cells.r, budget: budget ?? level.budget)
    }

    /// The image of `cell`: the mirror (q, r) → (r, q) when `mirrored`, then `turns` sixth-turns (−r, q + r).
    static func image(_ cell: Cell, turns: Int, mirrored: Bool) -> Cell {
        var q: Int = mirrored ? cell.r : cell.q
        var r: Int = mirrored ? cell.q : cell.r
        for _ in 0..<turns { (q, r) = (-r, q + r) }
        return Cell(q: q, r: r)
    }

    /// `level` turned, mirrored and moved by `shift`: the bounds from the plain image cells; id, start, locks, ticks
    /// and budget kept.
    static func moved(_ level: Level, turns: Int, mirrored: Bool, shift: Cell = Cell(q: 0, r: 0)) throws -> Level {
        func map(_ cells: [Cell]) -> [Cell] {
            var result: [Cell] = []
            for cell in cells {
                let turned: Cell = image(cell, turns: turns, mirrored: mirrored)
                result.append(Cell(q: turned.q + shift.q, r: turned.r + shift.r))
            }
            return result.sorted()
        }
        let seeds: (q: [Int], r: [Int]) = F.columns(map(level.seeds))
        let target: (q: [Int], r: [Int]) = F.columns(map(level.target))
        return try Level(id: level.id, mould: facetMaxima(map(Plain.cells(level))), seedQ: seeds.q, seedR: seeds.r,
                         ticks: level.ticks, dials: level.dials, locked: level.locked, targetQ: target.q,
                         targetR: target.r, budget: level.budget)
    }

    /// The translations that keep every bound of the turned (and mirrored) `level` within 1 … 6.
    static func shifts(_ level: Level, turns: Int, mirrored: Bool) -> [Cell] {
        var cells: [Cell] = []
        for cell in Plain.cells(level) { cells.append(image(cell, turns: turns, mirrored: mirrored)) }
        let bounds: [Int] = facetMaxima(cells)
        var result: [Cell] = []
        for q in -6...6 {
            for r in -6...6 {
                let forms: [Int] = [q, q + r, r, -q, -q - r, -r]
                var fits: Bool = true
                for facet in 0..<6 where !(1...6).contains(bounds[facet] + forms[facet]) { fits = false }
                if fits { result.append(Cell(q: q, r: r)) }
            }
        }
        return result
    }

    /// The witness of `level` from the committed solver; records an issue unless the level is `solved`.
    static func witness(_ level: Level) throws -> Witness {
        let result: SnowflakeFoundrySolverResult = try SnowflakeFoundrySolver.solve(level)
        guard case .solved(let found) = result else {
            Issue.record("\(level.id) is not solved: \(result)")
            throw CurriculumRejection(reason: "unsolved")
        }
        return found
    }

    /// The level "sf-key" of recipe `index` through the authored check (its own seen set).
    static func authoredLevel(_ index: Int) throws -> (level: Level, target: Rule) {
        var seen: Set<String> = []
        let recipe: SnowflakeFoundryRecipe = Manifest.standard.authored[index]
        let accepted: Compiler.Accepted = try Compiler.checkAuthored(recipe, index: index,
                                                                     manifest: Manifest.standard, seen: &seen)
        return (level: accepted.level, target: accepted.witness.target)
    }

    // MARK: T-018 — drafts

    @Test(arguments: 0..<5) func firstDraftsEqualTheModel(band: Int) throws {
        let row: FirstDraft = Self.firstDrafts[band]
        let shape: Shape = Self.shape(band)
        let levelSeed: UInt64 = SeedDerivation.derive(Manifest.standard.seed, index: UInt64(20 * band + 2))
        #expect(levelSeed == row.levelSeed)
        let seed: UInt64 = SeedDerivation.derive(levelSeed, index: 0)
        let after: SeededRandom = Self.advanced(seed: seed, draws: row.draws)

        var random: SeededRandom = SeededRandom(seed: seed)
        let refused: Result<Draft, CurriculumRejection> = Compiler.draft(shape, random: &random)
        #expect(Self.outcome(refused) == "bare")
        #expect(random == after, "band \(band) draws")

        // Without the growth floor (which draws nothing) the same seed shows every drawn field.
        var open: SeededRandom = SeededRandom(seed: seed)
        let draft: Draft = try Compiler.draft(Self.changed(shape, growth: 0), random: &open).get()
        #expect(draft.bounds == row.bounds)
        #expect(draft.seeds == F.cells(row.seeds))
        #expect(draft.ticks == row.ticks)
        #expect(Self.line(draft.hidden) == row.hidden)
        #expect(draft.target == Plain.finalIce(mould: row.bounds, seeds: F.cells(row.seeds), ticks: row.ticks,
                                               dials: Self.dials(row.hidden)))
        #expect(draft.target.count < draft.seeds.count + shape.growth)
        #expect(open == after, "band \(band) draws without the floor")

        var whole: SeededRandom = SeededRandom(seed: seed)
        let attempt: Result<CurriculumCandidate<Compiler.Accepted>, CurriculumRejection> =
            Compiler.candidate(shape, band: band, random: &whole, seen: [])
        #expect(Self.outcome(attempt) == "bare")
        #expect(whole == after, "band \(band) candidate draws")
        print("PROBE compiler-first-draft band \(band) level-seed \(String(levelSeed, radix: 16)) draws \(row.draws)"
              + " verdict \(Self.outcome(attempt))")
    }

    @Test func slackMouldIsRefusedAfterItsBounds() {
        let shape: Shape = Self.changed(Self.shape(4), bounds: 1...6)
        let seed: UInt64 = SeedDerivation.derive(0x2403, index: 0)
        var bounds: SeededRandom = SeededRandom(seed: seed)
        var drawn: [Int] = []
        for _ in 0..<6 { drawn.append(bounds.int(1...6)) }
        #expect(drawn == [4, 3, 1, 6, 2, 5])
        #expect(!Self.touches(drawn))
        var random: SeededRandom = SeededRandom(seed: seed)
        #expect(Self.outcome(Compiler.draft(shape, random: &random)) == "mould")
        #expect(random == Self.advanced(seed: seed, draws: 6))
    }

    @Test func oneValueRangesStillDraw() throws {
        for regular in [true, false] {
            let shape: Shape = Self.changed(Self.shape(4), bounds: 4...4, regular: regular, seeds: 2...2,
                                            ticks: 5...5, growth: 0, walk: 3...3)
            for attempt in 0..<8 {
                let seed: UInt64 = Self.probeSeed(band: 4, attempt: attempt)
                var random: SeededRandom = SeededRandom(seed: seed)
                let draft: Draft = try Compiler.draft(shape, random: &random).get()
                #expect(draft.bounds == [4, 4, 4, 4, 4, 4] && draft.seeds.count == 2 && draft.ticks == 5)
                let draws: Int = regular ? 11 : 16
                #expect(random == Self.advanced(seed: seed, draws: draws), "regular \(regular) k \(attempt)")
                // The walk length of a one-value range is a draw too, then one draw per step.
                guard draft.target.count > draft.seeds.count else { continue }
                let start: Result<Rule, CurriculumRejection> = Compiler.started(draft, locked: [], shape: shape,
                                                                                random: &random)
                #expect(Self.outcome(start) == "accepted")
                #expect(random == Self.advanced(seed: seed, draws: draws + 4), "regular \(regular) k \(attempt) walk")
            }
        }
    }

    @Test(arguments: 0..<5) func draftsEqualAPlainRedraw(band: Int) {
        let shape: Shape = Self.shape(band)
        var counts: [String: Int] = [:]
        for attempt in 0..<150 {
            let label: String = "band \(band) k \(attempt)"
            let seed: UInt64 = Self.probeSeed(band: band, attempt: attempt)
            var random: SeededRandom = SeededRandom(seed: seed)
            var again: SeededRandom = random
            let result: Result<Draft, CurriculumRejection> = Compiler.draft(shape, random: &random)
            let plain: Redraw = Self.redraw(shape, random: &again)
            #expect(Self.outcome(result) == plain.outcome, "\(label)")
            #expect(random == again, "\(label) draws")
            counts[plain.outcome, default: 0] += 1
            guard case .success(let draft) = result else { continue }
            #expect(draft.bounds == plain.bounds && draft.seeds == plain.seeds && draft.ticks == plain.ticks
                        && draft.hidden == plain.hidden && draft.target == plain.target, "\(label) fields")
            for bound in draft.bounds { #expect(shape.bounds.contains(bound), "\(label) bound") }
            #expect(!shape.regular || Set(draft.bounds).count == 1, "\(label) regular")
            #expect(shape.seeds.contains(draft.seeds.count), "\(label) seed count")
            #expect(draft.seeds == draft.seeds.sorted() && Set(draft.seeds).count == draft.seeds.count,
                    "\(label) seeds sorted and distinct")
            #expect(shape.ticks.contains(draft.ticks), "\(label) ticks")
            #expect(draft.target.count >= draft.seeds.count + shape.growth, "\(label) growth floor")
            #expect(random == Self.advanced(seed: seed, draws: Self.draftDraws(shape, seeds: draft.seeds.count)),
                    "\(label) draw count")
        }
        #expect((counts["accepted"] ?? 0) > 0 && (counts["bare"] ?? 0) > 0, "band \(band) \(counts)")
    }

    // MARK: T-018 — the exact counter

    @Test(arguments: SnowflakeFoundryCompilerTests.counterRanges)
    func counterEqualsAPlainEnumeration(range: CounterRange) throws {
        let begin: ContinuousClock.Instant = ContinuousClock.now
        let shape: Shape = Self.shape(range.band)
        let all: [Sample] = Self.samples[range.band]
        try #require(all.count >= range.first + range.count)
        var text: String = ""
        var total: Int = 0
        for number in range.first..<(range.first + range.count) {
            let sample: Sample = all[number]
            let draft: Draft = sample.draft
            let label: String = "band \(range.band) k \(sample.attempt)"
            // Start 000000 grows nothing and the growth floor asks for more, so the carrier is always a level.
            let carrier: Level = try Self.level(draft, id: "sf-carrier", start: [0, 0, 0, 0, 0, 0], locked: [])
            var plain: [[Int]] = []
            for rule in F.allRules(carrier) where SnowflakeFoundryMould.physicalJudge(carrier, rule) == .solved {
                plain.append(rule.dials)
            }
            #expect(plain.contains(draft.hidden), "\(label) hidden rule")
            #expect(Compiler.solvingRules(draft, locked: []) == plain, "\(label)")
            if number < range.first + 5 {
                let locks: [Int] = shape.prelocked.isEmpty ? [0] : shape.prelocked
                #expect(Compiler.solvingRules(draft, locked: locks) == Self.keeping(plain, draft.hidden, locks),
                        "\(label) with locks \(locks)")
            }
            total += plain.count
            text += "\(sample.attempt) \(Self.line(draft.hidden))"
            for rule in plain { text += " " + Self.line(rule) }
            text += "\n"
        }
        #expect(total == range.total)
        #expect(Self.sha(text) == range.digest)
        print("PROBE compiler-counter \(range.testDescription) rules \(729 * range.count) solving \(total)"
              + " seconds \(Self.seconds(since: begin))")
    }

    // MARK: T-020 — repair

    /// The rules of `rules` that keep every dial of `locked` at `hidden`'s value, in order.
    static func keeping(_ rules: [[Int]], _ hidden: [Int], _ locked: [Int]) -> [[Int]] {
        var result: [[Int]] = []
        for rule in rules {
            var keeps: Bool = true
            for dial in locked where rule[dial] != hidden[dial] { keeps = false }
            if keeps { result.append(rule) }
        }
        return result
    }

    /// The repair rule restated: while more than one rule is left, the first one other than the hidden rule is the
    /// competitor; the free dial where it differs whose lock leaves the fewest rules is locked, the lowest on a tie.
    /// Nil once `most` locks are spent. `ties` counts the rounds in which several dials left the fewest.
    static func plainRepair(_ rules: [[Int]], hidden: [Int], prelocked: [Int], most: Int)
        -> (locked: [Int]?, rounds: Int, ties: Int) {
        var locked: [Int] = prelocked
        var rounds: Int = 0
        var ties: Int = 0
        while true {
            let left: [[Int]] = keeping(rules, hidden, locked)
            if left.count == 1 { return (locked: locked, rounds: rounds, ties: ties) }
            guard locked.count < most, let rival = left.first(where: { (rule: [Int]) -> Bool in rule != hidden })
            else { return (locked: nil, rounds: rounds, ties: ties) }
            var fewest: Int = Int.max
            var dials: [Int] = []
            for dial in 0..<6 where !locked.contains(dial) && rival[dial] != hidden[dial] {
                let count: Int = keeping(left, hidden, [dial]).count
                if count < fewest {
                    fewest = count
                    dials = [dial]
                } else if count == fewest {
                    dials.append(dial)
                }
            }
            if dials.count > 1 { ties += 1 }
            locked = (locked + [dials[0]]).sorted()
            rounds += 1
        }
    }

    /// "<locks> <rounds>" ("-" without a lock) or the rejection reason.
    static func repairText(_ result: Result<Compiler.Repaired, CurriculumRejection>) -> String {
        guard case .success(let repaired) = result else { return outcome(result) }
        return (repaired.locked.isEmpty ? "-" : line(repaired.locked)) + " \(repaired.rounds)"
    }

    @Test func counterexampleOneNeedsFiveLocks() {
        let draft: Draft = Self.manyAnswers()
        #expect(Plain.cells(mould: draft.bounds).count == 19 && draft.target.count == 7)
        #expect(Compiler.solvingRules(draft, locked: []).count == 243)
        #expect(Compiler.solvingRules(draft, locked: [3, 4, 5]).count == 9)
        #expect(Self.repairText(Compiler.repaired(draft, shape: Self.shape(0))) == "12345 2")
        #expect(Self.repairText(Compiler.repaired(draft, shape: Self.shape(1))) == "ambiguous")
    }

    @Test func counterexampleTwoStaysAmbiguousBelowThreeLocks() {
        let draft: Draft = Self.sixAnswers()
        #expect(Plain.cells(mould: draft.bounds).count == 92 && draft.target.count == 38)
        var lines: [String] = []
        for rule in Compiler.solvingRules(draft, locked: []) { lines.append(Self.line(rule)) }
        #expect(lines == ["010001", "010010", "010011", "210001", "210010", "210011"])
        #expect(Compiler.solvingRules(draft, locked: [0]).count == 3)
        #expect(Compiler.solvingRules(draft, locked: [4]).count == 4)
        let expected: [String] = ["ambiguous", "ambiguous", "ambiguous", "045 3"]
        for most in 0...3 {
            let shape: Shape = Self.changed(Self.shape(4), mostLocked: most)
            #expect(Self.repairText(Compiler.repaired(draft, shape: shape)) == expected[most], "most \(most)")
        }
        #expect(Self.repairText(Compiler.repaired(draft, shape: Self.shape(4))) == "ambiguous")
    }

    @Test(arguments: 0..<5) func repairLocksTheFewestLeftLowestDial(band: Int) {
        let shape: Shape = Self.shape(band)
        let row: RepairRow = Self.repairRows[band]
        var text: String = ""
        var ambiguous: Int = 0
        var ties: Int = 0
        for number in 0..<Self.samples[band].count {
            let sample: Sample = Self.samples[band][number]
            let draft: Draft = sample.draft
            let result: Result<Compiler.Repaired, CurriculumRejection> = Self.repairs[band][number]
            let plain: (locked: [Int]?, rounds: Int, ties: Int) = Self.plainRepair(
                Compiler.solvingRules(draft, locked: shape.prelocked), hidden: draft.hidden,
                prelocked: shape.prelocked, most: shape.mostLocked)
            let label: String = "band \(band) k \(sample.attempt)"
            ties += plain.ties
            if let locked = plain.locked {
                let expected: Compiler.Repaired = Compiler.Repaired(locked: locked, rounds: plain.rounds)
                #expect(result == .success(expected), "\(label)")
                #expect(locked.count <= shape.mostLocked && plain.rounds <= Manifest.maxRepairs, "\(label) bounds")
            } else {
                ambiguous += 1
                #expect(Self.outcome(result) == "ambiguous", "\(label)")
            }
            text += "\(sample.attempt) \(Self.repairText(result))\n"
        }
        #expect(ambiguous == row.ambiguous)
        #expect(ties == row.ties)
        #expect(Self.sha(text) == row.repairs)
    }

    // MARK: T-020 — walk

    @Test(arguments: 0..<5) func walkedStartsFollowPuzzleWalk(band: Int) throws {
        let shape: Shape = Self.shape(band)
        var text: String = ""
        for number in 0..<Self.samples[band].count {
            let sample: Sample = Self.samples[band][number]
            let draft: Draft = sample.draft
            let label: String = "band \(band) k \(sample.attempt)"
            var locked: [Int] = shape.prelocked
            var isRepaired: Bool = false
            if case .success(let repaired) = Self.repairs[band][number] {
                locked = repaired.locked
                isRepaired = true
            }
            let carrier: Level = try #require(Compiler.walkLevel(draft, locked: locked), "\(label) walk level")
            #expect(carrier.id == Manifest.walkID && carrier.budget == Level.maxBudget, "\(label) id and budget")
            #expect(carrier.mould == draft.bounds && carrier.seeds == draft.seeds && carrier.ticks == draft.ticks,
                    "\(label) mould")
            #expect(carrier.target == draft.seeds, "\(label) target")
            #expect(carrier.dials == draft.hidden && carrier.locked == locked, "\(label) rule and locks")

            var random: SeededRandom = sample.random
            var plain: SeededRandom = sample.random
            let result: Result<Rule, CurriculumRejection> = Compiler.started(draft, locked: locked, shape: shape,
                                                                             random: &random)
            let steps: Int = plain.int(shape.walk)
            let hidden: Rule = Rule(dials: draft.hidden)
            let puzzle: SnowflakeFoundryPuzzle = SnowflakeFoundryPuzzle(level: carrier)
            let walk: [Edit] = try #require(PuzzleWalk.walk(puzzle, from: hidden, steps: steps, random: &plain))
            let end: Rule = try #require(PuzzleReplay.replayed(puzzle, moves: walk, from: hidden))
            #expect(result == .success(end), "\(label) start")
            #expect(random == plain, "\(label) generator")
            #expect(random == Self.advanced(sample.random, draws: 1 + steps), "\(label) one draw per step")
            for dial in locked { #expect(end.dials[dial] == draft.hidden[dial], "\(label) locked dial") }
            if isRepaired { text += "\(sample.attempt) \(steps) \(end.line)\n" }
        }
        #expect(Self.sha(text) == Self.repairRows[band].walks)
    }

    // MARK: T-022 — the geometry key

    @Test func keyImagesAreTheTwelveCanonicalImages() throws {
        for level in [try F.fxSmall(), try F.locked(), try F.plain()] {
            var locks: [[Int]] = []
            for dial in level.locked { locks.append([dial, level.dials[dial]]) }
            var expected: [SnowflakeFoundryKeyImage] = []
            for mirrored in [false, true] {
                for turns in 0..<6 {
                    var least: Level? = nil
                    for shift in Self.shifts(level, turns: turns, mirrored: mirrored) {
                        let other: Level = try Self.moved(level, turns: turns, mirrored: mirrored, shift: shift)
                        if let best = least, !other.mould.lexicographicallyPrecedes(best.mould) { continue }
                        least = other
                    }
                    let chosen: Level = try #require(least)
                    expected.append(SnowflakeFoundryKeyImage(bounds: chosen.mould, seeds: chosen.seeds,
                                                             ticks: chosen.ticks, target: chosen.target,
                                                             locked: locks))
                }
            }
            let images: [SnowflakeFoundryKeyImage] = Compiler.keyImages(level)
            #expect(images.count == 12, "\(level.id)")
            for image in images { #expect(expected.contains(image), "\(level.id) \(image.bounds)") }
            for image in expected { #expect(images.contains(image), "\(level.id) missing \(image.bounds)") }
        }
    }

    @Test func everyCopyKeepsTheKey() throws {
        let level: Level = try F.fxSmall()
        let key: String = Compiler.geometryKey(level)
        let solo: Level = try F.solo()
        #expect(key.count == 64 && key != Compiler.geometryKey(solo), "a key that tells levels apart")
        var fingerprints: Set<String> = []
        for mirrored in [false, true] {
            for turns in 0..<6 {
                for shift in Self.shifts(level, turns: turns, mirrored: mirrored) {
                    let other: Level = try Self.moved(level, turns: turns, mirrored: mirrored, shift: shift)
                    #expect(Compiler.geometryKey(other) == key, "turns \(turns) mirrored \(mirrored) by \(shift.text)")
                    fingerprints.insert(other.fingerprint)
                }
            }
        }
        // MODEL: out.txt "cx3a key images of fx-small: 156"; no copy repeats another, so all fingerprints differ.
        #expect(fingerprints.count == 156)
    }

    @Test func keyFollowsTheGeometryOnly() throws {
        let level: Level = try F.locked()
        let key: String = Compiler.geometryKey(level)
        #expect(key.count == 64)

        var fewer: [Cell] = level.target
        let dropped: Int = try #require(fewer.firstIndex { (cell: Cell) -> Bool in !level.seeds.contains(cell) })
        fewer.remove(at: dropped)
        #expect(Compiler.geometryKey(try Self.copy(level, target: fewer)) != key, "one target cell")
        #expect(Compiler.geometryKey(try Self.copy(level, ticks: level.ticks + 1)) != key, "one tick")
        #expect(level.locked == [0, 1] && level.dials == [1, 0, 1, 2, 0, 2])
        #expect(Compiler.geometryKey(try Self.copy(level, start: [1, 2, 1, 2, 0, 2])) != key, "one locked value")
        #expect(Compiler.geometryKey(try Self.copy(level, locked: [0])) != key, "one lock")

        #expect(Compiler.geometryKey(try Self.copy(level, start: [1, 0, 1, 2, 1, 2])) == key, "a free start value")
        #expect(Compiler.geometryKey(try Self.copy(level, budget: level.budget + 1)) == key, "the budget")
        #expect(Compiler.geometryKey(try Self.copy(level, id: "sf-other")) == key, "the id")

        let keyed: Level = try Self.copy(level, id: Manifest.keyID, budget: Level.maxBudget)
        let seen: (key: String, fingerprint: String) = Compiler.seenKeys(of: level)
        #expect(seen.key == key && seen.fingerprint == keyed.fingerprint)
        #expect(Compiler.rebuilt(level, id: Manifest.keyID, budget: Level.maxBudget) == keyed)
        #expect(Compiler.rebuilt(level, id: Manifest.keyID, budget: 0) == nil)
    }

    @Test func counterexampleThreeCopiesSolveAlikeWithTheSameKey() throws {
        let level: Level = try F.fxSmall()
        let solo: Level = try F.solo()
        #expect(Compiler.geometryKey(level) != Compiler.geometryKey(solo))
        // MODEL: out.txt "cx3a" (moulds, seeds, first 16 fingerprint digits).
        let rows: [(turns: Int, mirrored: Bool, shift: Cell, mould: [Int], seeds: String, fingerprint: String)] = [
            (turns: 1, mirrored: false, shift: Cell(q: 0, r: 0), mould: [3, 2, 3, 3, 2, 3], seeds: "0.0 -1.2",
             fingerprint: "7830d4f290aa4ea3"),
            (turns: 0, mirrored: true, shift: Cell(q: 0, r: 0), mould: [3, 3, 2, 3, 3, 2], seeds: "0.0 1.1",
             fingerprint: "664b83fc6663118f"),
            (turns: 0, mirrored: false, shift: Cell(q: 1, r: 0), mould: [3, 4, 3, 1, 2, 3], seeds: "1.0 2.1",
             fingerprint: "0cee64825e68fd90"),
        ]
        for row in rows {
            let other: Level = try Self.moved(level, turns: row.turns, mirrored: row.mirrored, shift: row.shift)
            #expect(other.mould == row.mould && other.seeds == F.cells(row.seeds))
            #expect(other.fingerprint.hasPrefix(row.fingerprint) && other.fingerprint != level.fingerprint)
            let found: Witness = try Self.witness(other)
            #expect(found.solutionCount == 1 && found.target.line == "112021", "\(row.mould)")
            #expect(Compiler.geometryKey(other) == Compiler.geometryKey(level), "\(row.mould)")
        }
    }

    // MARK: T-022 — ideas

    /// The raw values of `ideas`, sorted and comma-separated.
    static func ideaText(_ ideas: Set<Idea>) -> String {
        var names: [String] = []
        for idea in ideas { names.append(idea.rawValue) }
        return names.sorted().joined(separator: ",")
    }

    @Test func ideasOfTheFixturesEqualTheModel() throws {
        // MODEL: the model's `ideas_of` on the committed fixtures that solve.
        let rows: [(level: Level, ideas: String)] = [
            (level: try F.fxSmall(), ideas: "crowd,facet,freeze,hexad,thaw,twin"),
            (level: try F.solo(), ideas: "crowd,facet,freeze,hexad,thaw"),
            (level: try F.locked(), ideas: "crowd,facet,freeze,hexad,lock,thaw,twin"),
            (level: try F.plain(), ideas: "crowd,freeze,hexad,thaw,twin"),
            (level: try F.thaw(), ideas: "crowd,facet,freeze,hexad,thaw,twin"),
            (level: try F.wide(), ideas: "crowd,freeze,hexad,long,thaw,trio,twin,wide"),
            (level: try F.tight(), ideas: "crowd,hexad,thaw,twin"),
        ]
        for row in rows {
            let found: Set<Idea> = Compiler.ideas(row.level, witness: try Self.witness(row.level))
            #expect(Self.ideaText(found) == row.ideas, "\(row.level.id)")
        }
    }

    @Test func everyIdeaHasALevelWithAndWithoutIt() throws {
        var used: Set<Idea> = []
        var lacking: Set<Idea> = []
        for row in Self.ideaRows {
            let draft: Draft = Self.handDraft(bounds: row.mould, seeds: row.seeds, ticks: row.ticks,
                                              hidden: row.target)
            let level: Level = try Self.copy(Self.level(draft, id: row.id, start: Self.dials(row.start),
                                                        locked: row.locked), budget: row.budget)
            #expect(level.fingerprint.hasPrefix(row.fingerprint), "\(row.id) literals")
            let found: Witness = try Self.witness(level)
            #expect(found.target.line == row.target && found.solutionCount == 1, "\(row.id) witness")
            let ideas: Set<Idea> = Compiler.ideas(level, witness: found)
            #expect(Self.ideaText(ideas) == row.ideas, "\(row.id)")
            for idea in Idea.allCases {
                if ideas.contains(idea) { used.insert(idea) } else { lacking.insert(idea) }
            }
        }
        #expect(Idea.allCases.count == 10 && used.count == 10 && lacking.count == 10)
    }

    @Test func introductionEqualsTheStandardShapes() {
        for idea in Idea.allCases {
            var bands: [Int] = []
            for band in 0..<5 where Self.shape(band).ideas.contains(idea) { bands.append(band) }
            #expect(bands == [Compiler.introduction(of: idea)], "\(idea.rawValue)")
        }
    }

    // MARK: T-023 — the stages after the walk

    /// The outcome of `finish` for `level` in band index `band`.
    static func finished(_ level: Level, target: Rule, band: Int, seen: Set<String> = []) -> String {
        outcome(Compiler.finish(level, target: target, shape: shape(band), band: band, seen: seen))
    }

    @Test func walkHomeIsAnInvalidLevel() throws {
        let small: Level = try F.fxSmall()
        let hidden: Rule = Rule(dials: [1, 1, 2, 0, 2, 1])
        let draft: Draft = Draft(bounds: small.mould, seeds: small.seeds, ticks: small.ticks, hidden: hidden.dials,
                                 target: small.target)
        // Counterexample 3b: k1=2, k1=0, k1=1 never steps straight back and still returns to the hidden rule.
        let home: [Edit] = [Edit(dial: 0, value: 2), Edit(dial: 0, value: 0), Edit(dial: 0, value: 1)]
        let carrier: Level = try #require(Compiler.walkLevel(draft, locked: []))
        let end: Rule = try #require(PuzzleReplay.replayed(SnowflakeFoundryPuzzle(level: carrier), moves: home,
                                                           from: hidden))
        #expect(end == hidden)
        #expect(Self.outcome(Compiler.keyLevel(draft, locked: [], start: end)) == "invalidLevel")
        do {
            _ = try Self.level(draft, id: Manifest.keyID, start: end.dials, locked: [])
            Issue.record("a start that solves is a level")
        } catch {
            #expect((error as? SnowflakeFoundryError)?.code == .startSolved)
        }
        let kept: Level = try Compiler.keyLevel(draft, locked: [5], start: Rule(dials: [0, 1, 2, 0, 2, 1])).get()
        #expect(kept == (try Self.level(draft, id: Manifest.keyID, start: [0, 1, 2, 0, 2, 1], locked: [5])))
    }

    @Test func foldedWalkIsOutOfBandBeforeEverythingElse() throws {
        // Counterexample 3b: k1=2, k1=0 ends one edit away, below band index 1's two moves.
        let folded: Level = try Self.copy(F.fxSmall(), id: Manifest.keyID, start: [0, 1, 2, 0, 2, 1], budget: 40)
        let target: Rule = Rule(dials: [1, 1, 2, 0, 2, 1])
        #expect(Self.finished(folded, target: target, band: 1) == "outOfBand")
        // The same level is also a duplicate and uses ideas of later bands: the distance is judged first.
        let seen: (key: String, fingerprint: String) = Compiler.seenKeys(of: folded)
        #expect(Self.finished(folded, target: target, band: 1, seen: [seen.key, seen.fingerprint]) == "outOfBand")
        // Six edits away in a mould with 243 solving rules: outOfBand, not ambiguous.
        let far: Level = try Self.level(Self.manyAnswers(), id: Manifest.keyID, start: [0, 2, 2, 2, 2, 2], locked: [])
        #expect(Self.finished(far, target: Rule(dials: [1, 0, 0, 0, 0, 0]), band: 0) == "outOfBand")
    }

    @Test func severalAnswersAreAmbiguousBeforeUntaughtAndDuplicate() throws {
        let level: Level = try Self.level(Self.manyAnswers(), id: Manifest.keyID, start: [0, 0, 0, 0, 0, 0],
                                          locked: [])
        let target: Rule = Rule(dials: [1, 0, 0, 0, 0, 0])
        #expect(Self.finished(level, target: target, band: 0) == "ambiguous")
        // No lock leaves dials 3 … 5 free (crowd, hexad), which band index 0 does not teach; its key is seen too.
        let ideas: Set<Idea> = Compiler.ideas(level, witness: try Self.witness(level))
        #expect(ideas.contains(.crowd) && ideas.contains(.hexad))
        let seen: (key: String, fingerprint: String) = Compiler.seenKeys(of: level)
        #expect(Self.finished(level, target: target, band: 0, seen: [seen.key, seen.fingerprint]) == "ambiguous")
    }

    @Test func copiesOfAnAuthoredLevelAreRefused() throws {
        let made: (level: Level, target: Rule) = try Self.authoredLevel(6)
        #expect(made.level.mould == [4, 3, 4, 3, 4, 4] && made.target.line == "101022")
        let seen: (key: String, fingerprint: String) = Compiler.seenKeys(of: made.level)
        #expect(seen.fingerprint == made.level.fingerprint)
        let copies: [(name: String, level: Level, mould: [Int])] = [
            (name: "sixth-turn", level: try Self.moved(made.level, turns: 1, mirrored: false),
             mould: [4, 4, 3, 4, 3, 4]),
            (name: "mirror", level: try Self.moved(made.level, turns: 0, mirrored: true), mould: [4, 3, 4, 4, 4, 3]),
        ]
        for copy in copies {
            #expect(copy.level.mould == copy.mould, "\(copy.name)")
            #expect(copy.level.fingerprint != seen.fingerprint, "\(copy.name) fingerprint")
            let both: Set<String> = [seen.key, seen.fingerprint]
            #expect(Self.finished(copy.level, target: made.target, band: 3, seen: both) == "duplicate", "\(copy.name)")
            // `long` belongs to band index 3, so band index 2 refuses the copy as untaught, seen or not.
            #expect(Self.finished(copy.level, target: made.target, band: 2) == "untaught", "\(copy.name)")
            #expect(Self.finished(copy.level, target: made.target, band: 2, seen: both) == "untaught", "\(copy.name)")
            #expect(Self.finished(copy.level, target: made.target, band: 3) == "accepted", "\(copy.name) unseen")
        }
    }

    @Test func aRepeatedKeyOrFingerprintAloneIsADuplicate() throws {
        let made: (level: Level, target: Rule) = try Self.authoredLevel(6)
        let seen: (key: String, fingerprint: String) = Compiler.seenKeys(of: made.level)
        #expect(Self.finished(made.level, target: made.target, band: 3) == "accepted")
        #expect(Self.finished(made.level, target: made.target, band: 3, seen: [seen.fingerprint]) == "duplicate")
        #expect(Self.finished(made.level, target: made.target, band: 3, seen: [seen.key]) == "duplicate")
        #expect(Self.finished(made.level, target: made.target, band: 3, seen: ["other"]) == "accepted")
    }

    @Test func flaggedLevelsAreUnsolvableOrUnverified() throws {
        // Counterexample 3c: no rule grows cx-symmetry's target; cx-flag has one, against its own flag.
        let none: Level = try F.cxSymmetry()
        #expect(Self.outcome(Compiler.accept(none, target: none.startRule, moves: 1...6, slack: 2)) == "unsolvable")
        let flagged: Level = try SnowflakeFoundrySolverFixtures.cxFlag()
        let found: Witness = try Self.witness(flagged)
        #expect(found.contradictsFlag && found.solutionCount == 1 && found.moves.count == 2)
        #expect(Self.outcome(Compiler.accept(flagged, target: found.target, moves: 1...6, slack: 2)) == "unverified")
        // The same level without the flag passes the same call.
        let plain: Level = try F.locked()
        let accepted: Witness = try Compiler.accept(plain, target: found.target, moves: 1...6, slack: 2).get()
        #expect(accepted.target.line == "100102" && !accepted.contradictsFlag)
    }

    @Test func acceptedCandidateCarriesItsOrderAndKeys() throws {
        let recipe: SnowflakeFoundryRecipe = Manifest.standard.authored[6]
        let recipeSeed: UInt64 = SeedDerivation.derive(Manifest.standard.seed, index: 1_006)
        var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(recipeSeed, index: UInt64(recipe.search)))
        let found: CurriculumCandidate<Compiler.Accepted> =
            try Compiler.candidate(Self.shape(3), band: 3, random: &random, seen: []).get()
        let made: (level: Level, target: Rule) = try Self.authoredLevel(6)
        #expect(found.value.level == made.level && found.value.witness.target == made.target)
        #expect(found.value.slot == 0 && found.value.attempt == 0 && found.value.slack == 3)
        #expect(found.value.level.id == Manifest.keyID && found.value.level.budget == Level.maxBudget)
        #expect(found.order == 4 && found.order == found.value.witness.moves.count)
        #expect(found.fingerprint == made.level.fingerprint && found.key == Compiler.geometryKey(made.level))
        let placed: Compiler.Accepted = found.value.placed(slot: 7, attempt: 11)
        #expect(placed.slot == 7 && placed.attempt == 11 && placed.level == made.level && placed.repairs
                    == found.value.repairs)
    }
}
