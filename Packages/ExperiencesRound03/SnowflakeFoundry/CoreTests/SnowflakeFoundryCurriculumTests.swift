// SnowflakeFoundryCurriculumTests — feature R03-G24-03 T-R03G2403-015, 026, 029, 034, 037, 039, 040, 041 (agent F)
// (FR-R03G2403-001 … 003, 005 … 012; SC-R03G2403-001 … 007; contracts/compiler.md §Tests, contracts/
// catalog-resource.md; tasks.md §Fixtures). The tests of the manifest, the stored catalog and their refusals.
//
// The catalog under test is the bundled resource, decoded once per process (``SnowflakeFoundryCurriculumTests/stored``,
// shared with the oracle and recompile suites). Sections: the standard manifest; the catalog (order, shapes, witnesses,
// variety, move order, rejections); digest and resource; the proofs per ``ProofRange``; authored levels and ideas;
// manifest refusals; compile refusals; the 28 tampers.
//
// Fixed values come from tasks.md §Fixtures and the plan's independent model (its out.txt), never from the Swift
// sources. The digest follows the RECORD rule: while the pin reads "RECORD" it is printed and nothing is recorded as an
// issue (`SnowflakeFoundryCurriculumPinSetTests` fails then).
//
// Tampers: `StoredJSONValue` holds no fraction and the variety values are fractions, so the stored bytes are read into
// ``CatalogTree``, a JSON tree of this file. Every refusal but two is the same `resource`, so a refusal alone does not
// show which check refused. ``SnowflakeFoundryCurriculumTests/failingSteps(_:base:)`` therefore judges each tampered
// tree itself, step by step from the contract's S-table on the committed rules, and each tamper must fail exactly the
// steps its row names, the intended one first; the untouched tree must fail none.
//
// Seconds are printed, never asserted. Explicit types, plain loops, plain `catch`.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SnowflakeFoundryCore

/// A band and a range of its band-order positions 0 … 19 (catalog index mod 20) that one proof or oracle case checks;
/// shared with `SnowflakeFoundryOracleTests`.
struct ProofRange: Sendable, CustomTestStringConvertible {
    /// The band index, 0 … 4.
    let band: Int
    /// The band-order positions, inside 0 … 19.
    let slots: ClosedRange<Int>

    var testDescription: String { "band \(band) slots \(slots.lowerBound)…\(slots.upperBound)" }
}

/// Any JSON value, fractions included, so that a stored catalog re-encodes byte for byte after one edit.
indirect enum CatalogTree: Codable, Sendable, Equatable {
    case null
    case bool(Bool)
    case int(Int)
    case number(Double)
    case string(String)
    case array([CatalogTree])
    case object([String: CatalogTree])

    init(from decoder: any Decoder) throws {
        let box: any SingleValueDecodingContainer = try decoder.singleValueContainer()
        if let value = try? box.decode(String.self) {
            self = .string(value)
        } else if let value = try? box.decode(Int.self) {
            self = .int(value)
        } else if let value = try? box.decode(Double.self) {
            self = .number(value)
        } else if let value = try? box.decode(Bool.self) {
            self = .bool(value)
        } else if let value = try? box.decode([String: CatalogTree].self) {
            self = .object(value)
        } else if let value = try? box.decode([CatalogTree].self) {
            self = .array(value)
        } else {
            guard box.decodeNil() else {
                throw DecodingError.dataCorruptedError(in: box, debugDescription: "not a JSON value")
            }
            self = .null
        }
    }

    func encode(to encoder: any Encoder) throws {
        var box: any SingleValueEncodingContainer = encoder.singleValueContainer()
        switch self {
        case .null: try box.encodeNil()
        case .bool(let value): try box.encode(value)
        case .int(let value): try box.encode(value)
        case .number(let value): try box.encode(value)
        case .string(let value): try box.encode(value)
        case .array(let value): try box.encode(value)
        case .object(let value): try box.encode(value)
        }
    }

    /// The member `key` of an object (writing nil removes it); nil for another value.
    subscript(key: String) -> CatalogTree? {
        get {
            guard case .object(let fields) = self else { return nil }
            return fields[key]
        }
        set {
            guard case .object(var fields) = self else { return }
            fields[key] = newValue
            self = .object(fields)
        }
    }

    /// The items of an array, or none for another value; writing replaces an array.
    var items: [CatalogTree] {
        get {
            guard case .array(let values) = self else { return [] }
            return values
        }
        set { self = .array(newValue) }
    }

    /// The integer, or nil for another value.
    var integer: Int? {
        guard case .int(let value) = self else { return nil }
        return value
    }

    /// The string, or nil for another value.
    var text: String? {
        guard case .string(let value) = self else { return nil }
        return value
    }
}

/// One tamper of contract `catalog-resource.md` §Tampers.
struct CatalogTamper: Sendable, CustomTestStringConvertible {
    /// The contract's number, 1 … 28.
    let number: Int
    /// What is changed.
    let label: String
    /// Every step of the S-table that the tampered tree fails, in order; the first is the one the tamper is for. S6
    /// names the level's refusal code, S13 the part refused.
    let fails: [String]
    /// The refusal of `decode`.
    let expected: SnowflakeFoundryCurriculumError

    /// The step the tamper is for, "S0" … "S15".
    var step: String { String((fails.first ?? "").prefix(while: { $0 != ":" })) }

    var testDescription: String { "tamper \(number) \(step) \(label)" }
}

/// The manifest, catalog and refusal suite.
@Suite struct SnowflakeFoundryCurriculumTests {
    typealias Curriculum = SnowflakeFoundryCurriculum
    typealias Manifest = SnowflakeFoundryCurriculumManifest
    typealias Compiler = SnowflakeFoundryCompiler
    typealias Entry = SnowflakeFoundryCurriculumEntry
    typealias Level = SnowflakeFoundryLevel
    typealias Shape = SnowflakeFoundryBandShape
    typealias Recipe = SnowflakeFoundryRecipe
    typealias Idea = SnowflakeFoundryIdea
    typealias Failure = SnowflakeFoundryCurriculumError

    // MARK: Pins and fixed values (tasks.md §Fixtures)

    /// The catalog digest pin: "RECORD" until two agreeing RECORD runs equal the model; the lead writes this line.
    static let pinnedDigest: String = "b1f4607195e45f4ed73c4fb5730b20a8dd17de59838fc82cfb624d524ab5aa02"
    /// The model's catalog digest, a comparison value.
    static let modelDigest: String = "b1f4607195e45f4ed73c4fb5730b20a8dd17de59838fc82cfb624d524ab5aa02"
    /// The reason code of every curriculum refusal.
    static let reasonCode: String = "r3-g24.curriculum"
    /// The standard manifest's seed.
    static let standardSeed: UInt64 = 0x0000_9189_efbd_1b22
    /// The catalog id.
    static let catalogID: String = "snowflake-foundry"

    /// The proof ranges: band indices 0 … 3 whole, 4 in five ranges, so that a case stays below 10 s alone.
    static let proofRanges: [ProofRange] = {
        var ranges: [ProofRange] = []
        for band in 0..<4 { ranges.append(ProofRange(band: band, slots: 0...19)) }
        let last: [ClosedRange<Int>] = [0...4, 5...9, 10...14, 15...16, 17...19]
        for slots in last { ranges.append(ProofRange(band: 4, slots: slots)) }
        return ranges
    }()

    /// The band table of the contract, built field by field.
    static func bandTable() -> [Shape] {
        var shapes: [Shape] = []
        shapes.append(Shape(name: "first-frost", bounds: 2...3, regular: true, seeds: 1...1, ticks: 1...3, growth: 3,
                            prelocked: [3, 4, 5], mostLocked: 5, walk: 1...2, moves: 1...2, slack: 4,
                            attempts: 2_000, ideas: [.lock, .freeze]))
        shapes.append(Shape(name: "twin-seeds", bounds: 2...4, regular: true, seeds: 1...2, ticks: 2...4, growth: 4,
                            prelocked: [3, 4, 5], mostLocked: 4, walk: 2...3, moves: 2...3, slack: 4,
                            attempts: 2_000, ideas: [.twin, .thaw]))
        shapes.append(Shape(name: "facet-walls", bounds: 2...4, regular: false, seeds: 1...2, ticks: 3...5, growth: 5,
                            prelocked: [5], mostLocked: 3, walk: 3...4, moves: 3...4, slack: 3,
                            attempts: 4_000, ideas: [.facet, .crowd]))
        shapes.append(Shape(name: "long-growth", bounds: 3...4, regular: false, seeds: 1...3, ticks: 4...7, growth: 6,
                            prelocked: [5], mostLocked: 2, walk: 4...5, moves: 4...5, slack: 3,
                            attempts: 6_000, ideas: [.long, .trio]))
        shapes.append(Shape(name: "full-dendrite", bounds: 3...6, regular: false, seeds: 1...3, ticks: 4...8,
                            growth: 8, prelocked: [], mostLocked: 1, walk: 5...6, moves: 5...6, slack: 2,
                            attempts: 10_000, ideas: [.wide, .hexad]))
        return shapes
    }

    /// The ten notes in recipe order.
    static let notes: [String] = [
        "A locked dial cannot change: turn a free one to inert.",
        "Set a dial to freeze so frost spreads where that many neighbours touch.",
        "Two seeds now: their frost meets and counts more neighbours.",
        "A thaw dial melts grown ice back; seeds never melt.",
        "The mould is uneven: its walls stop the frost on some sides first.",
        "The four-neighbour dial is free now: crowded cells can freeze or thaw.",
        "Six ticks or more: early choices echo through a longer growth.",
        "Three seeds grow at once; find the one rule all three obey.",
        "A wide mould gives long arms room to branch.",
        "The sixth dial is free: a cell ringed by ice can freeze or thaw.",
    ]

    /// The ten recipes' other values and their levels, one `;`-separated row each: idea, search, moves, budget (the
    /// recipe table), then start, target, witness and contrast (the model's §authored).
    static let authoredRows: [String] = [
        "lock;7;1;5;111002;101002;k2=0;k1=0 missing:1.-3",
        "freeze;0;1;5;210121;110121;k1=1;k1=0 missing:1.-1",
        "twin;67;2;6;221100;101100;k1=1 k2=0;k1=0 missing:1.-1",
        "thaw;9;2;6;220121;212121;k2=1 k3=2;k2=0 missing:1.-2",
        "facet;28;3;6;011010;120010;k1=1 k2=2 k3=0;k1=0 missing:0.-4",
        "crowd;8;3;6;222000;120100;k1=1 k3=0 k4=1;k1=0 missing:1.-2",
        "long;39;4;7;011202;101022;k1=1 k2=0 k4=0 k5=2;k1=0 missing:0.-4",
        "trio;31;4;7;220100;121010;k1=1 k3=1 k4=0 k5=1;k1=0 missing:1.-3",
        "wide;36;5;7;021102;102222;k1=1 k2=0 k3=2 k4=2 k5=2;k1=0 missing:2.-5",
        "hexad;12;6;8;022200;110112;k1=1 k2=1 k3=0 k4=1 k5=1 k6=2;k1=0 missing:0.-3",
    ]

    /// The model's digest lines of some entries ("<catalog index> <line>"); the first is asserted, the others printed.
    static let modelLines: [String] = [
        "0 cff634cb994a7f36915db7a05a60349b99cb9f1ffd3d4f10ac06a1afec356e79 1 101002",
        "1 48026fbc1240442503804054419b0cd093ffce45a1dceb644689d997b3d6e1fc 1 110121",
        "2 31795f0d36f622cef5e012fc159463269253a12736a3adaf3c47ef53be3f3aef 1 110020",
        "20 998663168760552bf8f965653809e5ec2e9fa7f9f3868248ebe660b69e5c4a81 2 101100",
        "40 848966fea4dd90bedaa089732e67bf92f284c5a11faa18ea29139713342a82f3 3 120010",
        "60 1f501845c17e75557bce73bee9ac9e9c639389f2178b90fee42ddb3e653094cc 4 101022",
        "80 eb8d1d31767b71d121384e3e90b97807a8f5cf9358f11dbc53870ebb3c0c8696 5 102222",
        "81 53296e947e730e9cd138c942e06fb29d1dae25733b48f94cc68dcb429317dbf8 6 110112",
        "99 94079107bc77464056d3adea743838edf8f9525676de986d1343cedffd17bc28 6 111022",
    ]

    /// The levels that use each idea (tasks.md, T-R03G2403-037).
    static let ideaUse: [String: Int] = [
        "crowd": 56, "facet": 60, "freeze": 95, "hexad": 16, "lock": 84, "long": 22, "thaw": 70, "trio": 21,
        "twin": 57, "wide": 20,
    ]

    // MARK: The stored catalog

    /// The bundled catalog, decoded once per process.
    static let stored: Result<SnowflakeFoundryCurriculum, any Error> = Result {
        try SnowflakeFoundryCurriculum.load()
    }

    /// The bundled catalog, or its load error.
    static func catalog() throws -> Curriculum {
        try stored.get()
    }

    /// The 20 stored entries of `band` in band order.
    static func storedBand(_ band: Int) throws -> [Entry] {
        let entries: [Entry] = try catalog().entries
        try #require(entries.count == 100, "the catalog has \(entries.count) entries")
        return Array(entries[(20 * band)..<(20 * band + 20)])
    }

    // MARK: Helpers

    /// Prints the digest and whether it equals the model's; compares it with the pin once the pin is not "RECORD".
    /// Never records an issue while it is.
    static func checkDigest(_ actual: String) {
        print("PROBE curriculum-digest \(actual)")
        print("PROBE curriculum-model-digest \(actual == modelDigest ? "equal" : "differ")")
        if pinnedDigest == "RECORD" { return }
        #expect(actual == pinnedDigest, "the catalog digest differs from the pin")
    }

    /// The refusal that `body` throws, nil when it returns; another error is an issue.
    static func refusal(_ body: () throws -> Void) -> Failure? {
        do {
            try body()
        } catch {
            if let failure = error as? Failure { return failure }
            Issue.record("not a curriculum refusal: \(error)")
        }
        return nil
    }

    /// Edits as "k<dial + 1>=<value>", joined by spaces.
    static func editsText(_ edits: [SnowflakeFoundryEdit]) -> String {
        var parts: [String] = []
        for edit in edits { parts.append("k\(edit.dial + 1)=\(edit.value)") }
        return parts.joined(separator: " ")
    }

    /// The witness stored in `entry`; the stored form keeps no certificate.
    static func witness(_ entry: Entry) -> SnowflakeFoundryWitness {
        SnowflakeFoundryWitness(target: entry.target, moves: entry.moves, changedEntries: entry.moves.count,
                                solutionCount: entry.solutionCount, work: entry.work, contrast: entry.contrast,
                                certificate: nil, contradictsFlag: false)
    }

    /// The fingerprint of `level` under the id "sf-key" and budget 40, built here from the level's fields.
    static func keyFingerprint(_ level: Level) throws -> String {
        try Level(id: "sf-key", mould: level.mould, seedQ: level.seedQ, seedR: level.seedR, ticks: level.ticks,
                  dials: level.dials, locked: level.locked, targetQ: level.targetQ, targetR: level.targetR,
                  budget: 40).fingerprint
    }

    /// The band index that introduces each idea (spec §Ideas, bands counted from 0).
    static func introduction(_ idea: Idea) -> Int {
        switch idea {
        case .lock, .freeze: return 0
        case .twin, .thaw: return 1
        case .facet, .crowd: return 2
        case .long, .trio: return 3
        case .wide, .hexad: return 4
        }
    }

    /// The ideas `entry` uses, by the table of spec §Ideas; the thaw is read from the plain growth of the tests.
    static func plainIdeas(_ entry: Entry) -> Set<Idea> {
        let level: Level = entry.level
        var result: Set<Idea> = []
        if !level.locked.isEmpty { result.insert(.lock) }
        for edit in entry.moves where edit.value == 1 { result.insert(.freeze) }
        if level.seedQ.count >= 2 { result.insert(.twin) }
        if level.seedQ.count == 3 { result.insert(.trio) }
        for bound in level.mould {
            if bound != level.mould[0] { result.insert(.facet) }
            if bound >= 5 { result.insert(.wide) }
        }
        if !level.locked.contains(3) || !level.locked.contains(4) { result.insert(.crowd) }
        if !level.locked.contains(5) { result.insert(.hexad) }
        if level.ticks >= 6 { result.insert(.long) }
        let frames: [[SnowflakeFoundryCell]] = SnowflakeFoundryPlain.frames(level, entry.target.dials)
        for tick in 1..<max(1, frames.count) {
            let ice: Set<SnowflakeFoundryCell> = Set(frames[tick])
            for cell in frames[tick - 1] where !ice.contains(cell) { result.insert(.thaw) }
        }
        return result
    }

    /// Raw values, sorted and joined by ",".
    static func text(_ ideas: Set<Idea>) -> String {
        var names: [String] = []
        for idea in ideas { names.append(idea.rawValue) }
        return names.sorted().joined(separator: ",")
    }

    /// A duration in seconds with three decimals.
    static func seconds(_ duration: Duration) -> String {
        let value: Double = Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
        return String(format: "%.3f", value)
    }

    // MARK: The standard manifest (T-R03G2403-015)

    /// The standard manifest equals the band table and the ten recipes field by field; the constants equal theirs.
    @Test func standardManifestEqualsTheTables() throws {
        let standard: Manifest = Manifest.standard
        #expect(standard.id == Self.catalogID)
        #expect(standard.seed == Self.standardSeed)
        #expect(Manifest.perBand == 20 && Manifest.authoredPerBand == 2 && Manifest.bandCount == 5)
        #expect(Manifest.maxNoteLength == 80 && Manifest.maxIDLength == 64 && Manifest.maxRepairs == 5)
        #expect(Manifest.keyID == "sf-key" && Manifest.walkID == "sf-walk")
        #expect(Curriculum.schema == 1 && Curriculum.resourceName == "SnowflakeFoundryCurriculum")
        let table: [Shape] = Self.bandTable()
        try #require(standard.shapes.count == 5 && standard.authored.count == 10)
        for band in 0..<5 {
            let shape: Shape = standard.shapes[band]
            let row: Shape = table[band]
            #expect(shape.name == row.name, "band \(band)")
            #expect(shape.bounds == row.bounds && shape.regular == row.regular, "band \(band) bounds")
            #expect(shape.seeds == row.seeds && shape.ticks == row.ticks, "band \(band) seeds, ticks")
            #expect(shape.growth == row.growth, "band \(band) growth")
            #expect(shape.prelocked == row.prelocked && shape.mostLocked == row.mostLocked, "band \(band) locks")
            #expect(shape.walk == row.walk && shape.moves == row.moves, "band \(band) walk, moves")
            #expect(shape.slack == row.slack && shape.attempts == row.attempts, "band \(band) slack, attempts")
            #expect(shape.ideas == row.ideas, "band \(band) ideas")
            #expect(shape == row, "band \(band)")
        }
        for index in 0..<10 {
            let recipe: Recipe = standard.authored[index]
            let row: [String] = Self.authoredRows[index].split(separator: ";").map { String($0) }
            #expect(recipe.band == index / 2 && recipe.position == index % 2, "recipe \(index)")
            #expect(recipe.idea.rawValue == row[0], "recipe \(index)")
            #expect(String(recipe.search) == row[1], "recipe \(index)")
            #expect(recipe.note == Self.notes[index], "recipe \(index)")
        }
    }

    // MARK: The catalog (T-R03G2403-026)

    /// SC-R03G2403-001: 100 entries, 20 per band, ids sf-001 … sf-100, worlds and tiers 1 … 10 with ten levels each,
    /// authored exactly at positions 0 and 1, the generated entries of a band holding slots 2 … 19 once each.
    @Test func catalogHoldsOneHundredLevelsInOrder() throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.id == Self.catalogID)
        #expect(catalog.seed == Self.standardSeed)
        try #require(catalog.entries.count == 100)
        var worlds: [Int] = [Int](repeating: 0, count: 11)
        for index in 0..<100 {
            let entry: Entry = catalog.entries[index]
            let digits: String = String(index + 1)
            let id: String = "sf-" + String(repeating: "0", count: 3 - digits.count) + digits
            #expect(entry.level.id == id)
            #expect(entry.index == index && entry.band == index / 20, "\(id)")
            #expect(entry.world == index / 10 + 1 && entry.tier == entry.world, "\(id)")
            if (1...10).contains(entry.tier) { worlds[entry.tier] += 1 }
            #expect(entry.authored == (index % 20 < 2), "\(id)")
            #expect(entry.moveCount == entry.moves.count && entry.solutionCount == 1, "\(id)")
        }
        for world in 1...10 { #expect(worlds[world] == 10, "world \(world) has \(worlds[world]) levels") }
        for band in 0..<5 {
            var slots: [Int] = []
            for entry in try Self.storedBand(band) {
                slots.append(entry.slot)
                let limit: Int = Manifest.standard.shapes[band].attempts
                #expect(entry.attempt >= 0 && entry.attempt < limit, "\(entry.level.id) attempt \(entry.attempt)")
            }
            #expect(Array(slots.prefix(2)) == [0, 1], "band \(band) slots \(slots)")
            #expect(slots.sorted() == Array(0..<20), "band \(band) slots \(slots)")
        }
    }

    /// FR-R03G2403-003: every level lies inside its band's shape; it has 1 … 6 free dials and at most that many moves;
    /// budget = moves + slack ≤ 8; each repair round added one lock to the prelocks.
    @Test func levelsFitTheirBandShapes() throws {
        for entry in try Self.catalog().entries {
            let level: Level = entry.level
            let id: String = level.id
            let shape: Shape = Self.bandTable()[entry.band]
            for bound in level.mould {
                #expect(shape.bounds.contains(bound), "\(id) mould \(level.mould)")
                if shape.regular { #expect(bound == level.mould[0], "\(id) mould \(level.mould)") }
            }
            #expect(shape.seeds.contains(level.seedQ.count), "\(id) seeds \(level.seedQ.count)")
            #expect(shape.ticks.contains(level.ticks), "\(id) ticks \(level.ticks)")
            #expect(level.targetQ.count >= level.seedQ.count + shape.growth, "\(id) target \(level.targetQ.count)")
            for dial in shape.prelocked { #expect(level.locked.contains(dial), "\(id) dial \(dial) is free") }
            #expect(level.locked.count <= shape.mostLocked, "\(id) locked \(level.locked)")
            #expect(entry.repairs == level.locked.count - shape.prelocked.count, "\(id) repairs \(entry.repairs)")
            let free: Int = 6 - level.locked.count
            #expect((1...6).contains(free) && entry.moveCount <= free, "\(id) moves \(entry.moveCount) free \(free)")
            #expect(shape.moves.contains(entry.moveCount), "\(id) moves \(entry.moveCount)")
            #expect(level.budget == entry.moveCount + shape.slack && level.budget <= 8, "\(id) budget \(level.budget)")
        }
    }

    /// SC-R03G2403-001: every witness verifies; its edits are the dials in which start and target differ, ascending,
    /// none of them locked; the contrast is the target's first listed edit that no longer solves.
    @Test func witnessesVerifyWithinTheirBudgets() throws {
        for entry in try Self.catalog().entries {
            let level: Level = entry.level
            let id: String = level.id
            #expect(!level.certifiedImpossible, "\(id)")
            #expect(SnowflakeFoundryReplay.verify(level, witness: Self.witness(entry)), "\(id)")
            var edits: [SnowflakeFoundryEdit] = []
            for dial in 0..<6 where level.dials[dial] != entry.target.dials[dial] {
                edits.append(SnowflakeFoundryEdit(dial: dial, value: entry.target.dials[dial]))
                #expect(!level.locked.contains(dial), "\(id) edits locked dial \(dial)")
            }
            #expect(entry.moves == edits, "\(id) edits \(Self.editsText(entry.moves))")
            #expect(Self.contrastText(level, target: entry.target.dials)
                    == Self.editsText([entry.contrast.move]) + " " + entry.contrast.reason.canonicalText, "\(id)")
        }
    }

    /// "k<dial + 1>=<value> <judgement>" of the first edit of `target` (free dials, then values, ascending) that the
    /// tests' plain growth does not call solved; "" when every edit solves.
    static func contrastText(_ level: Level, target: [Int]) -> String {
        for dial in 0..<6 where !level.locked.contains(dial) {
            for value in 0..<3 where value != target[dial] {
                var dials: [Int] = target
                dials[dial] = value
                let judgement: String = SnowflakeFoundryPlain.judgeText(level, dials)
                if judgement != "solved" { return "k\(dial + 1)=\(value) \(judgement)" }
            }
        }
        return ""
    }

    /// FR-R03G2403-011: palette and variety values are the planner's for scope "r03-g24" and the contract's names.
    @Test func paletteAndVarietyAreThePlanners() throws {
        var ranges: [VarietyRange] = []
        ranges.append(try VarietyRange(name: "dendriteGlow", lower: 0.8, upper: 1.2))
        ranges.append(try VarietyRange(name: "facetSheen", lower: 0.85, upper: 1.15))
        ranges.append(try VarietyRange(name: "growthPace", lower: 0.9, upper: 1.1))
        let palettes: [String] = ["hoarfrost", "glacier", "aurora-ice", "dawn-rime", "polar-night"]
        let spec: VarietySpec = try VarietySpec(scope: "r03-g24", palettes: palettes, ranges: ranges)
        let planned: [LevelVariety] = LevelVarietyPlanner.planCurriculum(spec, seed: Self.standardSeed, bands: 5,
                                                                         perBand: 20)
        let entries: [Entry] = try Self.catalog().entries
        try #require(planned.count == 100 && entries.count == 100)
        for index in 0..<100 {
            #expect(entries[index].palette == planned[index].paletteID, "\(entries[index].level.id)")
            #expect(entries[index].variety == planned[index].values, "\(entries[index].level.id)")
        }
    }

    /// SC-R03G2403-006, US1-AC2: the generated moves of a band never decrease, ties stand in ascending "sf-key"
    /// fingerprint, and the medians are 1, 2, 3, 4, 5.
    @Test func generatedMovesNeverDecrease() throws {
        for band in 0..<5 {
            var moves: [Int] = []
            var prints: [String] = []
            for entry in try Self.storedBand(band) where !entry.authored {
                moves.append(entry.moveCount)
                prints.append(try Self.keyFingerprint(entry.level))
            }
            try #require(moves.count == 18)
            for place in 1..<18 {
                #expect(moves[place - 1] <= moves[place], "band \(band) moves \(moves)")
                if moves[place - 1] == moves[place] {
                    #expect(prints[place - 1] < prints[place], "band \(band) place \(place) out of fingerprint order")
                }
            }
            let sorted: [Int] = moves.sorted()
            #expect(sorted[8] + sorted[9] == 2 * (band + 1), "band \(band) moves \(moves)")
        }
    }

    /// FR-R03G2403-009: the stored rejections total the generated entries' `attempt` values (each accepted attempt k
    /// follows k refused ones) and equal the model's counts, 1,082 in all.
    @Test func rejectionsEqualTheAttempts() throws {
        let catalog: Curriculum = try Self.catalog()
        var attempts: Int = 0
        for entry in catalog.entries where !entry.authored { attempts += entry.attempt }
        var total: Int = 0
        for (_, count) in catalog.rejections { total += count }
        #expect(total == attempts, "rejections \(total), attempts \(attempts)")
        #expect(total == 1_082)
        let model: [String: Int] = ["ambiguous": 116, "bare": 751, "invalidLevel": 4, "outOfBand": 189,
                                    "untaught": 22]
        #expect(catalog.rejections == model, "\(catalog.rejections)")
    }

    // MARK: Digest and resource (T-R03G2403-029)

    /// The digest under the RECORD rule.
    @Test func digestFollowsTheRecordRule() throws {
        let digest: String = try Self.catalog().digest
        #expect(digest.utf8.count == 64)
        Self.checkDigest(digest)
    }

    /// SC-R03G2403-004: the digest is the SHA-256 of the catalog id and one "<stored fingerprint> <moveCount> <target
    /// line>" line per entry, each with its LF; the first line is the model's.
    @Test func digestIsRebuiltFromItsLines() throws {
        let catalog: Curriculum = try Self.catalog()
        var lines: [String] = []
        var text: String = "snowflake-foundry\n"
        for entry in catalog.entries {
            let line: String = "\(entry.level.fingerprint) \(entry.moveCount) \(entry.target.line)"
            lines.append(line)
            text += line + "\n"
        }
        #expect(catalog.digest == StableHash.sha256Hex(Array(text.utf8)))
        #expect(catalog.digest == CurriculumText.catalogDigest(id: Self.catalogID, lines: lines))
        for row in Self.modelLines {
            let parts: [Substring] = row.split(separator: " ", maxSplits: 1)
            let index: Int = try #require(Int(parts[0]))
            try #require(index < lines.count)
            let same: Bool = lines[index] == String(parts[1])
            print("PROBE curriculum-model-line \(index) \(same ? "equal" : "differ") \(lines[index])")
            if index == 0 { #expect(same, "the first line is \(lines[0])") }
        }
    }

    /// US2-AC2: `load()` encoded again gives the stored bytes: canonical JSON with sorted keys and one final LF.
    @Test func resourceReencodesToItsBytes() throws {
        let catalog: Curriculum = try Self.catalog()
        let bytes: Data = try Curriculum.resourceBytes()
        #expect(catalog.encoded() == bytes, "the resource is not the canonical encoding of its catalog")
        print("PROBE resource-bytes \(bytes.count)")
        #expect(bytes.last == 0x0A && bytes.dropLast().last == 0x7D)
        let text: String = String(decoding: bytes, as: UTF8.self)
        #expect(text.hasPrefix("{\"digest\":\"\(catalog.digest)\",\"entries\":["))
        #expect(text.hasSuffix(",\"schema\":1,\"seed\":\"00009189efbd1b22\"}\n"))
        let tree: CatalogTree = try Self.storedTree.get()
        #expect(try CanonicalJSON.data(tree) == bytes, "the test's own tree does not re-encode the stored bytes")
        for entry in tree["entries"]?.items ?? [] {
            var keys: [String] = []
            if case .object(let fields) = entry { keys = fields.keys.sorted() }
            var expected: [String] = [
                "attempt", "authored", "band", "contrast", "ideas", "index", "level", "moveCount", "moves", "palette",
                "repairs", "slot", "solutionCount", "target", "tier", "variety", "work", "world",
            ]
            if entry["authored"] == .bool(true) { expected += ["idea", "note"] }
            #expect(keys == expected.sorted(), "\(entry["level"]?["id"]?.text ?? "-") keys \(keys)")
        }
    }

    /// The variety is outside the digest and inside the bytes.
    @Test func varietyIsOutsideTheDigest() throws {
        let catalog: Curriculum = try Self.catalog()
        var entries: [Entry] = catalog.entries
        try #require(!entries.isEmpty)
        let e: Entry = entries[0]
        entries[0] = Entry(index: e.index, band: e.band, world: e.world, tier: e.tier, slot: e.slot,
                           attempt: e.attempt, authored: e.authored, idea: e.idea, note: e.note, level: e.level,
                           target: e.target, moves: e.moves, ideas: e.ideas, contrast: e.contrast,
                           repairs: e.repairs, solutionCount: e.solutionCount, work: e.work, palette: e.palette,
                           variety: ["dendriteGlow": 1.5])
        let changed: Curriculum = Curriculum(id: catalog.id, seed: catalog.seed, entries: entries,
                                             rejections: catalog.rejections)
        #expect(changed.digest == catalog.digest)
        #expect(changed.encoded() != catalog.encoded())
    }

    /// US2-AC1: one slot of band index 0 compiled twice gives equal entries and equal bytes.
    @Test func oneSlotCompilesTwiceToEqualBytes() throws {
        let standard: Manifest = Manifest.standard
        var copies: [Data] = []
        var entries: [Entry] = []
        for _ in 0..<2 {
            let entry: Entry = try Compiler.compileSlot(standard, band: 0, slot: 2, seen: [])
            entries.append(entry)
            copies.append(Curriculum(id: standard.id, seed: standard.seed, entries: [entry], rejections: [:]).encoded())
        }
        #expect(entries[0] == entries[1])
        #expect(copies[0] == copies[1])
        #expect(entries[0].slot == 2 && !entries[0].authored)
    }

    // MARK: Proofs (T-R03G2403-034)

    /// SC-R03G2403-001, 002: every level of the range solves with one solution, the stored target, edits, contrast and
    /// work (at most 166); its certificate re-checks to 1; the solver's and the stored witness verify.
    @Test(arguments: SnowflakeFoundryCurriculumTests.proofRanges)
    func rangeIsUniqueAndProven(range: ProofRange) throws {
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let band: [Entry] = try Self.storedBand(range.band)
        for position in range.slots {
            let entry: Entry = band[position]
            let level: Level = entry.level
            let id: String = level.id
            let result: SnowflakeFoundrySolverResult = try SnowflakeFoundrySolver.solve(level)
            guard case .solved(let found) = result else {
                Issue.record("\(id) is not solved: \(result)")
                continue
            }
            #expect(found.solutionCount == 1 && !found.contradictsFlag, "\(id) solutions \(found.solutionCount)")
            #expect(found.target == entry.target && found.moves == entry.moves, "\(id)")
            #expect(found.contrast == entry.contrast, "\(id) contrast")
            #expect(found.work == entry.work && found.work <= 166, "\(id) work \(found.work) stored \(entry.work)")
            let certificate: ProductRefutation = try #require(found.certificate, "\(id) has no certificate")
            #expect(try SnowflakeFoundryReplay.verifyCertificate(level, certificate) == 1, "\(id)")
            #expect(SnowflakeFoundryReplay.verify(level, witness: found), "\(id)")
            #expect(SnowflakeFoundryReplay.verify(level, witness: Self.witness(entry)), "\(id)")
        }
        print("PROBE oracle-seconds \(range.testDescription) proof \(Self.seconds(clock.now - started)) oracle -")
    }

    /// SC-R03G2403-003: 100 distinct geometry keys, stored fingerprints and "sf-key" fingerprints; `seenKeys` gives a
    /// level's key and "sf-key" fingerprint, and `hasDistinctKeys` accepts the catalog and refuses a repeated entry.
    @Test func keysAndFingerprintsAreDistinct() throws {
        let entries: [Entry] = try Self.catalog().entries
        var keys: Set<String> = []
        var prints: Set<String> = []
        var storedPrints: Set<String> = []
        for entry in entries {
            let seen: (key: String, fingerprint: String) = Compiler.seenKeys(of: entry.level)
            #expect(seen.key == Compiler.geometryKey(entry.level), "\(entry.level.id)")
            #expect(seen.fingerprint == (try Self.keyFingerprint(entry.level)), "\(entry.level.id)")
            keys.insert(seen.key)
            prints.insert(seen.fingerprint)
            storedPrints.insert(entry.level.fingerprint)
        }
        #expect(keys.count == 100 && prints.count == 100 && storedPrints.count == 100)
        #expect(Curriculum.hasDistinctKeys(entries))
        try #require(entries.count == 100)
        var repeated: [Entry] = entries
        repeated[7] = entries[6]
        #expect(!Curriculum.hasDistinctKeys(repeated))
    }

    // MARK: Authored levels and ideas (T-R03G2403-037)

    /// US4-AC1: entries 0 and 1 of each band are its two recipes in order, with tag, note, search index, moves, budget,
    /// start, target, edits and contrast of the fixture rows; position 0 uses the band's first idea and lacks the
    /// second, position 1 uses the second; no other entry has a tag or note.
    @Test func authoredLevelsOpenEachBand() throws {
        let entries: [Entry] = try Self.catalog().entries
        try #require(entries.count == 100)
        for entry in entries where entry.index % 20 >= 2 {
            #expect(entry.idea == nil && entry.note == nil, "\(entry.level.id)")
        }
        for index in 0..<10 {
            let entry: Entry = entries[20 * (index / 2) + index % 2]
            let id: String = entry.level.id
            let row: [String] = Self.authoredRows[index].split(separator: ";").map { String($0) }
            #expect(entry.authored && entry.slot == index % 2, "\(id)")
            #expect(entry.idea?.rawValue == row[0], "\(id)")
            #expect(entry.note == Self.notes[index], "\(id)")
            #expect((1...80).contains(Self.notes[index].count), "\(id)")
            #expect(String(entry.attempt) == row[1], "\(id) search \(entry.attempt)")
            #expect(String(entry.moveCount) == row[2], "\(id) moves \(entry.moveCount)")
            #expect(String(entry.level.budget) == row[3], "\(id) budget \(entry.level.budget)")
            #expect(entry.level.startRule.line == row[4], "\(id) start")
            #expect(entry.target.line == row[5], "\(id) target")
            #expect(Self.editsText(entry.moves) == row[6], "\(id) edits")
            #expect(Self.editsText([entry.contrast.move]) + " " + entry.contrast.reason.canonicalText == row[7],
                    "\(id) contrast")
            let bandIdeas: [Idea] = Self.bandTable()[index / 2].ideas
            let used: Set<Idea> = Self.plainIdeas(entry)
            #expect(used.contains(bandIdeas[index % 2]), "\(id) uses \(Self.text(used))")
            if index % 2 == 0 { #expect(!used.contains(bandIdeas[1]), "\(id) uses \(Self.text(used))") }
        }
    }

    /// US4-AC2, SC-R03G2403-005: the stored ideas are those the spec's table gives (the thaw from the plain growth) and
    /// `ideas(_:witness:)` answers; none is introduced after the entry's band; the uses add up as the model's.
    @Test func ideasAreTaughtBeforeUse() throws {
        #expect(Idea.allCases.count == 10)
        for band in 0..<5 {
            for idea in Manifest.standard.shapes[band].ideas {
                #expect(Self.introduction(idea) == band && Compiler.introduction(of: idea) == band, "\(idea)")
            }
        }
        var use: [String: Int] = [:]
        for entry in try Self.catalog().entries {
            let id: String = entry.level.id
            let used: Set<Idea> = Self.plainIdeas(entry)
            #expect(entry.ideas == used, "\(id) stores \(Self.text(entry.ideas)), uses \(Self.text(used))")
            #expect(Compiler.ideas(entry.level, witness: Self.witness(entry)) == used, "\(id)")
            for idea in used {
                #expect(Self.introduction(idea) <= entry.band, "\(id) uses \(idea) early")
                use[idea.rawValue, default: 0] += 1
            }
        }
        #expect(use == Self.ideaUse, "\(use)")
    }

    // MARK: Manifest refusals (T-R03G2403-039)

    /// The refusal of a manifest; the parts not given are the standard ones.
    static func manifestRefusal(id: String = "snowflake-foundry", shapes: [Shape] = Manifest.standard.shapes,
                                authored: [Recipe] = Manifest.standard.authored) -> Failure? {
        refusal { _ = try Manifest(id: id, seed: 1, shapes: shapes, authored: authored) }
    }

    /// `shape` with the given fields replaced.
    static func reshaped(_ shape: Shape, name: String? = nil, bounds: ClosedRange<Int>? = nil,
                         seeds: ClosedRange<Int>? = nil, ticks: ClosedRange<Int>? = nil, growth: Int? = nil,
                         prelocked: [Int]? = nil, mostLocked: Int? = nil, walk: ClosedRange<Int>? = nil,
                         moves: ClosedRange<Int>? = nil, slack: Int? = nil, attempts: Int? = nil,
                         ideas: [Idea]? = nil) -> Shape {
        Shape(name: name ?? shape.name, bounds: bounds ?? shape.bounds, regular: shape.regular,
              seeds: seeds ?? shape.seeds, ticks: ticks ?? shape.ticks, growth: growth ?? shape.growth,
              prelocked: prelocked ?? shape.prelocked, mostLocked: mostLocked ?? shape.mostLocked,
              walk: walk ?? shape.walk, moves: moves ?? shape.moves, slack: slack ?? shape.slack,
              attempts: attempts ?? shape.attempts, ideas: ideas ?? shape.ideas)
    }

    /// `recipe` with the given fields replaced.
    static func rewritten(_ recipe: Recipe, band: Int? = nil, position: Int? = nil, note: String? = nil,
                          search: Int? = nil) -> Recipe {
        Recipe(band: band ?? recipe.band, position: position ?? recipe.position, idea: recipe.idea,
               note: note ?? recipe.note, search: search ?? recipe.search)
    }

    /// The standard recipes with recipe `index` replaced.
    static func recipes(_ index: Int, _ recipe: Recipe) -> [Recipe] {
        var list: [Recipe] = Manifest.standard.authored
        list[index] = recipe
        return list
    }

    /// The id, then the number of shapes, then the number of recipes.
    @Test func manifestSizesAreChecked() {
        let shapes: [Shape] = Manifest.standard.shapes
        let authored: [Recipe] = Manifest.standard.authored
        for id in ["", "Snowflake", "snow flake", String(repeating: "s", count: 65)] {
            #expect(Self.manifestRefusal(id: id) == .manifest("id"), "id \(id)")
        }
        #expect(Self.manifestRefusal(id: String(repeating: "s", count: 64)) == nil)
        #expect(Self.manifestRefusal(shapes: Array(shapes.dropLast())) == .manifest("shapes"))
        #expect(Self.manifestRefusal(shapes: shapes + [shapes[4]]) == .manifest("shapes"))
        #expect(Self.manifestRefusal(authored: Array(authored.dropLast())) == .manifest("authored"))
        #expect(Self.manifestRefusal(authored: authored + [authored[9]]) == .manifest("authored"))
        #expect(Self.manifestRefusal(id: "", shapes: [], authored: []) == .manifest("id"))
        #expect(Self.manifestRefusal(shapes: [], authored: []) == .manifest("shapes"))
        let codes: [Failure] = [.manifest("id"), .shape(band: 0, reason: "name"), .recipe(index: 0, reason: "note"),
                                .exhausted(band: 4, level: 82, rejections: [:]), .schema(2), .digest, .resource]
        for failure in codes { #expect(failure.reasonCode == Self.reasonCode, "\(failure)") }
    }

    /// Every shape field, one value just outside each of its bounds, in each case the only bad value.
    @Test func shapeFieldsAreChecked() {
        let base: Shape = Manifest.standard.shapes[2]
        var cases: [(String, Shape)] = []
        for name in ["", String(repeating: "n", count: 33)] { cases.append(("name", Self.reshaped(base, name: name))) }
        for range in [0...4, 2...7] { cases.append(("bounds", Self.reshaped(base, bounds: range))) }
        for range in [0...2, 1...4] { cases.append(("seeds", Self.reshaped(base, seeds: range))) }
        for range in [0...5, 3...9] { cases.append(("ticks", Self.reshaped(base, ticks: range))) }
        for value in [-1, 127] { cases.append(("growth", Self.reshaped(base, growth: value))) }
        for list in [[1, 0], [1, 1], [-1], [6]] { cases.append(("prelocked", Self.reshaped(base, prelocked: list))) }
        cases.append(("prelocked", Self.reshaped(base, prelocked: [0, 1, 2, 3, 4, 5], mostLocked: 6)))
        for value in [0, 6] { cases.append(("mostLocked", Self.reshaped(base, mostLocked: value))) }
        for range in [0...4, 3...13] { cases.append(("walk", Self.reshaped(base, walk: range))) }
        for range in [0...4, 3...7] { cases.append(("moves", Self.reshaped(base, moves: range))) }
        for value in [-1, 11] { cases.append(("slack", Self.reshaped(base, slack: value))) }
        for value in [0, 10_001] { cases.append(("attempts", Self.reshaped(base, attempts: value))) }
        cases.append(("ideas", Self.reshaped(base, ideas: [])))
        var fields: Set<String> = []
        for (reason, shape) in cases {
            fields.insert(reason)
            var shapes: [Shape] = Manifest.standard.shapes
            shapes[2] = shape
            let found: Failure? = Self.manifestRefusal(shapes: shapes)
            #expect(found == .shape(band: 2, reason: reason), "\(reason): \(String(describing: found)) for \(shape)")
        }
        #expect(fields.count == 12)
    }

    /// Every recipe field, one value just outside each of its bounds; a recipe at another recipe's place included.
    @Test func recipeFieldsAreChecked() {
        let authored: [Recipe] = Manifest.standard.authored
        var cases: [(String, Int, Recipe)] = []
        for band in [-1, 5, 1] { cases.append(("band", 4, Self.rewritten(authored[4], band: band))) }
        for position in [-1, 2, 1] { cases.append(("position", 4, Self.rewritten(authored[4], position: position))) }
        for note in ["", String(repeating: "n", count: 81)] {
            cases.append(("note", 5, Self.rewritten(authored[5], note: note)))
        }
        for search in [-1, 10_000] { cases.append(("search", 9, Self.rewritten(authored[9], search: search))) }
        for (reason, index, recipe) in cases {
            let found: Failure? = Self.manifestRefusal(authored: Self.recipes(index, recipe))
            #expect(found == .recipe(index: index, reason: reason), "\(reason): \(String(describing: found))")
        }
    }

    /// The limits themselves are accepted, so each refusal above is one step outside.
    @Test func manifestLimitsAreAccepted() {
        let base: Shape = Manifest.standard.shapes[2]
        var shapes: [Shape] = []
        shapes.append(Self.reshaped(base, name: String(repeating: "n", count: 32), bounds: 1...6, seeds: 1...3))
        shapes.append(Self.reshaped(base, name: "n", ticks: 1...8, growth: 0, slack: 0, attempts: 1))
        shapes.append(Self.reshaped(base, growth: 126, prelocked: [0, 1, 2, 3, 4], mostLocked: 5))
        shapes.append(Self.reshaped(base, prelocked: [], mostLocked: 0, walk: 1...12, moves: 1...6))
        shapes.append(Self.reshaped(base, slack: 10, attempts: 10_000, ideas: [.hexad]))
        var authored: [Recipe] = Manifest.standard.authored
        authored[0] = Self.rewritten(authored[0], note: "n", search: 9_999)
        authored[1] = Self.rewritten(authored[1], note: String(repeating: "n", count: 80), search: 0)
        #expect(Self.manifestRefusal(shapes: shapes, authored: authored) == nil)
    }

    /// Two bad values: the first in the contract's order is named (field, band, shapes before recipes).
    @Test func firstBadValueIsNamed() {
        let standard: Manifest = Manifest.standard
        let badRecipes: [Recipe] = Self.recipes(3, Self.rewritten(standard.authored[3], note: "", search: -1))
        #expect(Self.manifestRefusal(authored: badRecipes) == .recipe(index: 3, reason: "note"))
        var shapes: [Shape] = standard.shapes
        shapes[4] = Self.reshaped(shapes[4], name: "", ideas: [])
        #expect(Self.manifestRefusal(shapes: shapes) == .shape(band: 4, reason: "name"))
        shapes[1] = Self.reshaped(shapes[1], growth: -1, attempts: 0)
        #expect(Self.manifestRefusal(shapes: shapes) == .shape(band: 1, reason: "growth"))
        #expect(Self.manifestRefusal(shapes: shapes, authored: badRecipes) == .shape(band: 1, reason: "growth"))
        #expect(Self.manifestRefusal(id: "", shapes: shapes, authored: badRecipes) == .manifest("id"))
    }

    // MARK: Compile refusals (T-R03G2403-040)

    /// US5-AC2: a recipe whose search index gives no fitting level stops its band with the candidate's reason, or with
    /// "idea" when the accepted level does not use the recipe's idea alone.
    @Test func recipesThatDoNotFitAreRefused() throws {
        var cases: [(Int, Int, String)] = []
        cases.append((0, 0, "idea"))
        cases.append((0, 1, "untaught"))
        cases.append((0, 2, "bare"))
        cases.append((3, 7, "idea"))
        let standard: Manifest = Manifest.standard
        for (index, search, reason) in cases {
            let list: [Recipe] = Self.recipes(index, Self.rewritten(standard.authored[index], search: search))
            let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: standard.shapes,
                                                  authored: list)
            let found: Failure? = Self.refusal { _ = try Compiler.compileBand(manifest, band: index / 2) }
            #expect(found == .recipe(index: index, reason: reason), "\(search): \(String(describing: found))")
        }
    }

    /// US5-AC2: with one attempt per slot in band index 4 the whole compile throws `exhausted` at slot 82, whose first
    /// attempt is `bare`, and returns no partial catalog.
    @Test func unfillableBandThrowsExhausted() throws {
        let standard: Manifest = Manifest.standard
        var shapes: [Shape] = standard.shapes
        shapes[4] = Self.reshaped(shapes[4], attempts: 1)
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: shapes,
                                              authored: standard.authored)
        var partial: Curriculum? = nil
        let found: Failure? = Self.refusal { partial = try Compiler.compile(manifest) }
        #expect(found == .exhausted(band: 4, level: 82, rejections: ["bare": 1]), "\(String(describing: found))")
        #expect(partial == nil)
    }

    // MARK: Tampers (T-R03G2403-041; contract catalog-resource.md)

    /// The stored bytes as a ``CatalogTree``, read once per process.
    static let storedTree: Result<CatalogTree, any Error> = Result {
        try JSONDecoder().decode(CatalogTree.self, from: try SnowflakeFoundryCurriculum.resourceBytes())
    }

    /// The key and "sf-key" fingerprint of each stored entry, computed once per process.
    static let storedKeys: Result<[[String]], any Error> = Result {
        var result: [[String]] = []
        for entry in try stored.get().entries {
            let seen: (key: String, fingerprint: String) = SnowflakeFoundryCompiler.seenKeys(of: entry.level)
            result.append([seen.key, seen.fingerprint])
        }
        return result
    }

    /// The 28 rows of the contract's tamper list.
    static let tampers: [CatalogTamper] = {
        var rows: [CatalogTamper] = []
        func row(_ label: String, _ fails: String, _ expected: SnowflakeFoundryCurriculumError = .resource) {
            rows.append(CatalogTamper(number: rows.count + 1, label: label,
                                      fails: fails.split(separator: " ").map { String($0) }, expected: expected))
        }
        row("file cut in half", "S0")
        row("schema 2", "S1", .schema(2))
        row("id snowflake-foundri", "S2")
        row("99 entries", "S3")
        row("101 entries", "S3 S4 S5 S13:idea S13:authored S13:note S14")
        row("sf-020 in band 1", "S4")
        row("indices of sf-003 and sf-004 swapped", "S5")
        row("level id sf-1", "S5")
        row("mould bound 7", "S6:mould")
        row("seed outside the mould", "S6:seedCells")
        row("ticks 9", "S6:ticks")
        row("dial value 3", "S6:dials")
        row("start equal to the target", "S6:startSolved")
        row("unknown key in a level", "S6:encoding")
        row("certifiedImpossible true", "S7 S13:verify")
        row("target of five digits", "S8")
        row("target with a locked dial changed", "S8")
        row("target that does not grow the form", "S9")
        row("edit dropped", "S10 S11")
        row("edit on a locked dial", "S10")
        row("moveCount + 1", "S11")
        row("budget 1 below 2 moves", "S12 S13:verify")
        row("idea frost", "S13:idea")
        row("contrast move changed", "S13:contrast")
        row("authored flag on slot 2", "S13:authored")
        row("note on a generated entry", "S13:note")
        row("sf-007 copied into sf-008", "S14")
        row("one digest digit changed", "S15", .digest)
        return rows
    }()

    /// `tree` after the one edit of tamper `number` (2 … 28), its digest rebuilt from the edited tree except for 28.
    static func tampered(_ number: Int, _ tree: CatalogTree) throws -> CatalogTree {
        var root: CatalogTree = tree
        var rows: [CatalogTree] = try #require(tree["entries"]).items
        try #require(rows.count == 100)
        switch number {
        case 2: root["schema"] = .int(2)
        case 3: root["id"] = .string("snowflake-foundri")
        case 4: rows.removeLast()
        case 5: rows.append(rows[99])
        case 6: rows[19]["band"] = .int(1)
        case 7:
            rows[2]["index"] = .int(3)
            rows[3]["index"] = .int(2)
        case 8: rows[0]["level"]?["id"] = .string("sf-1")
        case 9: rows[0]["level"]?["mould"]?.items[0] = .int(7)
        case 10: rows[0]["level"]?["seedQ"]?.items[0] = .int(6)
        case 11: rows[0]["level"]?["ticks"] = .int(9)
        case 12: rows[0]["level"]?["dials"]?.items[0] = .int(3)
        case 13: rows[0]["level"]?["dials"] = .array([.int(1), .int(0), .int(1), .int(0), .int(0), .int(2)])
        case 14: rows[0]["level"]?["extra"] = .int(1)
        case 15: rows[0]["level"]?["certifiedImpossible"] = .bool(true)
        case 16: rows[0]["target"] = .string("10100")
        case 17: rows[0]["target"] = .string("100002")
        case 18: rows[0]["target"] = .string("201002")
        case 19: rows[20]["moves"]?.items.removeLast()
        case 20: rows[0]["moves"]?.items[0]["dial"] = .int(2)
        case 21: rows[20]["moveCount"] = .int(3)
        case 22: rows[20]["level"]?["budget"] = .int(1)
        case 23: rows[0]["idea"] = .string("frost")
        case 24: rows[0]["contrast"]?["move"]?["value"] = .int(2)
        case 25: rows[2]["authored"] = .bool(true)
        case 26: rows[2]["note"] = .string("A note.")
        case 27:
            let id: CatalogTree? = rows[7]["level"]?["id"]
            for key in ["level", "target", "moves", "moveCount", "contrast"] { rows[7][key] = rows[6][key] }
            rows[7]["level"]?["id"] = id
        case 28: break
        default: Issue.record("no tamper \(number)")
        }
        root["entries"] = .array(rows)
        var digest: String = try treeDigest(root)
        if number == 28 { digest = (digest.hasPrefix("0") ? "1" : "0") + String(digest.dropFirst()) }
        root["digest"] = .string(digest)
        return root
    }

    /// The digest of a tree from the tree alone: its id, then per entry the SHA-256 of the level object's canonical
    /// bytes, the stored moveCount and the stored target text.
    static func treeDigest(_ tree: CatalogTree) throws -> String {
        var text: String = (tree["id"]?.text ?? "") + "\n"
        for entry in tree["entries"]?.items ?? [] {
            let bytes: Data = try CanonicalJSON.data(entry["level"] ?? .null)
            text += StableHash.sha256Hex(Array(bytes)) + " \(entry["moveCount"]?.integer ?? -1) "
            text += (entry["target"]?.text ?? "") + "\n"
        }
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// The steps S1 … S15 of the contract's S-table that `tree` fails, in order, judged here and not by the decoder.
    /// Entries equal to those of `base` (nil: none) at the same position are taken as good in S6 … S13, since the
    /// untouched tree is judged whole by ``untouchedTreeFailsNoStep()``.
    static func failingSteps(_ tree: CatalogTree, base: CatalogTree?) throws -> [String] {
        var failed: [String] = []
        let rows: [CatalogTree] = tree["entries"]?.items ?? []
        let old: [CatalogTree] = base?["entries"]?.items ?? []
        if tree["schema"] != .int(1) { failed.append("S1") }
        if tree["id"] != .string("snowflake-foundry") { failed.append("S2") }
        if rows.count != 100 { failed.append("S3") }
        var bandsFit: Bool = true
        var placesFit: Bool = true
        for position in 0..<rows.count {
            if rows[position]["band"] != .int(position / 20) { bandsFit = false }
            let id: String = CurriculumText.levelID(prefix: "sf", index: position)
            if rows[position]["index"] != .int(position) || rows[position]["level"]?["id"] != .string(id) {
                placesFit = false
            }
        }
        if !bandsFit { failed.append("S4") }
        if !placesFit { failed.append("S5") }
        let known: [[String]] = try storedKeys.get()
        var seen: Set<String> = []
        var repeated: Bool = false
        for position in 0..<rows.count {
            var keys: [String] = []
            if position < old.count && rows[position] == old[position] {
                keys = known[position]
            } else {
                failed += try entrySteps(rows[position], position: position)
                if let level = try level(rows[position]).0 {
                    let pair: (key: String, fingerprint: String) = Compiler.seenKeys(of: level)
                    keys = [pair.key, pair.fingerprint]
                }
            }
            for key in keys where !seen.insert(key).inserted { repeated = true }
        }
        if repeated { failed.append("S14") }
        if tree["digest"] != .string(try treeDigest(tree)) { failed.append("S15") }
        var unique: [String] = []
        for step in failed where !unique.contains(step) { unique.append(step) }
        return unique
    }

    /// The level of a stored entry through its own decoder, or nil and the refusal's code.
    static func level(_ row: CatalogTree) throws -> (Level?, String) {
        let bytes: Data = try CanonicalJSON.data(row["level"] ?? .null)
        do {
            return (try Level.decode(bytes), "")
        } catch {
            return (nil, error.code.rawValue)
        }
    }

    /// The steps S6 … S13 that one entry fails. A level that does not decode, a target that is no board and a target
    /// that does not grow the form end the list, since later steps have no meaning then; S13 is judged only for edits
    /// that reach the target.
    static func entrySteps(_ row: CatalogTree, position: Int) throws -> [String] {
        let decoded: (Level?, String) = try level(row)
        guard let level = decoded.0 else { return ["S6:" + decoded.1] }
        var failed: [String] = []
        if level.certifiedImpossible { failed.append("S7") }
        var dials: [Int] = []
        for character in row["target"]?.text ?? "" { dials.append(Int(String(character)) ?? -1) }
        let target: SnowflakeFoundryRule = SnowflakeFoundryRule(dials: dials)
        let puzzle: SnowflakeFoundryPuzzle = SnowflakeFoundryPuzzle(level: level)
        guard puzzle.isBoard(target) else { return failed + ["S8"] }
        guard SnowflakeFoundryPlain.judgeText(level, dials) == "solved" else { return failed + ["S9"] }
        var edits: [SnowflakeFoundryEdit] = []
        for move in row["moves"]?.items ?? [] {
            edits.append(SnowflakeFoundryEdit(dial: move["dial"]?.integer ?? -1, value: move["value"]?.integer ?? -1))
        }
        let reaches: Bool = PuzzleReplay.replayed(puzzle, moves: edits, from: level.startRule) == target
        if !reaches { failed.append("S10") }
        if row["moveCount"] != .int(edits.count) { failed.append("S11") }
        if level.budget < edits.count { failed.append("S12") }
        if !reaches { return failed }
        let authored: Bool = position % 20 < 2
        var names: [String] = []
        if let tag = row["idea"] { names.append(tag.text ?? "") }
        for name in row["ideas"]?.items ?? [] { names.append(name.text ?? "") }
        var known: Bool = (row["idea"] != nil) == authored
        for name in names where Idea(rawValue: name) == nil { known = false }
        if !known { failed.append("S13:idea") }
        let move: CatalogTree? = row["contrast"]?["move"]
        let contrast: String = "k\((move?["dial"]?.integer ?? -2) + 1)=\(move?["value"]?.integer ?? -1) "
            + (row["contrast"]?["reason"]?.text ?? "")
        if contrast != contrastText(level, target: dials) { failed.append("S13:contrast") }
        let witness: SnowflakeFoundryWitness = SnowflakeFoundryWitness(
            target: target, moves: edits, changedEntries: edits.count, solutionCount: 1, work: 0, contrast: nil,
            certificate: nil, contradictsFlag: false)
        if !SnowflakeFoundryReplay.verify(level, witness: witness) { failed.append("S13:verify") }
        if row["authored"] != .bool(authored) { failed.append("S13:authored") }
        if (row["note"] != nil) != authored { failed.append("S13:note") }
        return failed
    }

    /// The untouched tree fails no step, all 100 entries judged, its digest is the catalog's, and its bytes decode.
    @Test func untouchedTreeFailsNoStep() throws {
        let tree: CatalogTree = try Self.storedTree.get()
        #expect(try Self.failingSteps(tree, base: nil) == [])
        #expect(try Self.treeDigest(tree) == Self.catalog().digest)
        let bytes: Data = try CanonicalJSON.data(tree)
        #expect(Self.refusal { _ = try Curriculum.decode(bytes) } == nil)
    }

    /// The table has the contract's 28 rows and reaches every step S0 … S15; only 2 and 28 name another refusal.
    @Test func tamperTableReachesEveryStep() {
        #expect(Self.tampers.count == 28)
        var steps: Set<String> = []
        for row in Self.tampers {
            steps.insert(row.step)
            let special: Bool = row.number == 2 || row.number == 28
            #expect((row.expected == .resource) != special, "\(row.testDescription)")
        }
        for step in 0...15 { #expect(steps.contains("S\(step)"), "no tamper for S\(step)") }
        #expect(steps.count == 16)
    }

    /// US5-AC3, SC-R03G2403-007: each tampered copy fails exactly the steps of its row, the intended one first, and
    /// `decode` refuses it with the row's error.
    @Test(arguments: SnowflakeFoundryCurriculumTests.tampers)
    func tamperedResourcesAreRefused(row: CatalogTamper) throws {
        let bytes: Data = try Curriculum.resourceBytes()
        var copy: Data = Data(bytes.prefix(bytes.count / 2))
        var failing: [String] = ["S0"]
        if row.number == 1 {
            var reads: Bool = true
            do { _ = try JSONDecoder().decode(CatalogTree.self, from: copy) } catch { reads = false }
            #expect(!reads, "half of the file is still JSON")
        } else {
            let base: CatalogTree = try Self.storedTree.get()
            let tree: CatalogTree = try Self.tampered(row.number, base)
            copy = try CanonicalJSON.data(tree)
            failing = try Self.failingSteps(tree, base: base)
        }
        #expect(copy != bytes, "the tamper changes nothing")
        #expect(failing == row.fails, "fails \(failing)")
        let found: Failure? = Self.refusal { _ = try Curriculum.decode(copy) }
        #expect(found == row.expected, "\(String(describing: found))")
        #expect(found?.reasonCode == Self.reasonCode)
        print("PROBE tamper \(row.number) \(row.step) fails \(failing.joined(separator: " ")) refused "
              + (found.map { "\($0)" } ?? "nothing"))
    }

    /// S0 and S1 on small documents: no JSON, no schema and a missing field are `resource`; another schema is named
    /// even when every other field is missing; a seed text in capitals is `resource`; the earlier step wins.
    @Test func documentFieldsAreCheckedFirst() throws {
        for text in ["", "[]", "{}", "{\"schema\":\"1\"}", "{\"schema\":1}"] {
            #expect(Self.refusal { _ = try Curriculum.decode(Data(text.utf8)) } == .resource, "\(text)")
        }
        #expect(Self.refusal { _ = try Curriculum.decode(Data("{\"schema\":7}".utf8)) } == .schema(7))
        var tree: CatalogTree = try Self.storedTree.get()
        tree["seed"] = .string("00009189EFBD1B22")
        var bytes: Data = try CanonicalJSON.data(tree)
        #expect(Self.refusal { _ = try Curriculum.decode(bytes) } == .resource)
        tree = try Self.storedTree.get()
        tree["rejections"] = nil
        bytes = try CanonicalJSON.data(tree)
        #expect(Self.refusal { _ = try Curriculum.decode(bytes) } == .resource)
        tree = try Self.storedTree.get()
        tree["id"] = .string("snowflake-foundri")
        tree["digest"] = .string(String(repeating: "0", count: 64))
        bytes = try CanonicalJSON.data(tree)
        #expect(Self.refusal { _ = try Curriculum.decode(bytes) } == .resource)
        tree["schema"] = .int(2)
        bytes = try CanonicalJSON.data(tree)
        #expect(Self.refusal { _ = try Curriculum.decode(bytes) } == .schema(2))
    }
}
