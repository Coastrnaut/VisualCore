// GeodeLocksmithCurriculumTests — feature R03-G25-03 T-R03G2503-015, 026, 029, 033, 034, 037, 039, 042 (agent C)
// (FR-R03G2503-001 … 003, 005 … 012; SC-R03G2503-001 … 007, 009; contracts/compiler.md §Tests, contracts/
// catalog-resource.md; tasks.md §Fixtures). The tests of the manifest, the stored catalog and their refusals.
//
// The catalog under test is the bundled resource, decoded once per process (``GeodeLocksmithCurriculumTests/stored``,
// shared with the oracle and recompile suites). Sections: the standard manifest; the catalog (order, shapes, witnesses,
// variety, move order, rejections); digest and resource; the load time; the proofs per band; authored levels and ideas;
// manifest refusals; the 34 tampers.
//
// Fixed values come from tasks.md §Fixtures and the plan's independent model (its out.txt), never from the Swift
// sources. The digest follows the RECORD rule: while the pin reads "RECORD" it is printed and nothing is recorded as an
// issue (`GeodeLocksmithCurriculumPinSetTests` fails then).
//
// Tampers: `StoredJSONValue` holds no fraction and the variety values are fractions, so the stored bytes are read into
// ``GeodeTree``, a JSON tree of this file. Nearly every refusal is the same `resource`, so a refusal alone does not
// show which check refused. ``GeodeLocksmithCurriculumTests/failingSteps(_:base:)`` therefore judges each tampered tree
// itself, step by step from the contract's two tables, and each tamper must fail exactly the steps its row names, the
// intended one first; the untouched tree must fail none. It judges with the tests' plain evaluation, the level's own
// decoder and the committed replay, never with the curriculum's decoder or the compiler.
//
// Seconds are printed, never asserted. Explicit types, plain loops, plain `catch`.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import GeodeLocksmithCore

/// Any JSON value, fractions included, so that a stored catalog re-encodes byte for byte after one edit.
indirect enum GeodeTree: Codable, Sendable, Equatable {
    case null
    case bool(Bool)
    case int(Int)
    case number(Double)
    case string(String)
    case array([GeodeTree])
    case object([String: GeodeTree])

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
        } else if let value = try? box.decode([String: GeodeTree].self) {
            self = .object(value)
        } else if let value = try? box.decode([GeodeTree].self) {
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
    subscript(key: String) -> GeodeTree? {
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
    var items: [GeodeTree] {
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

/// One tamper of contract `catalog-resource.md` §Decoder refusals.
struct GeodeTamper: Sendable, CustomTestStringConvertible {
    /// The contract's number, 1 … 34.
    let number: Int
    /// What is changed.
    let label: String
    /// Every step of the contract that the tampered tree fails, in order; the first is the one the tamper is for: "S1"
    /// … "S13", or a further refusal: "document", "seed", "edit", "idea", "contrast", "verify", "authored", "tags". S6
    /// also names the level's refusal code.
    let fails: [String]
    /// The refusal of `decode`.
    let expected: GeodeLocksmithCurriculumError

    /// The step the tamper is for.
    var step: String { String((fails.first ?? "").prefix(while: { $0 != ":" })) }

    var testDescription: String { "tamper \(number) \(step) \(label)" }
}

/// The manifest, catalog and refusal suite.
@Suite struct GeodeLocksmithCurriculumTests {
    typealias Curriculum = GeodeLocksmithCurriculum
    typealias Manifest = GeodeLocksmithCurriculumManifest
    typealias Compiler = GeodeLocksmithCompiler
    typealias Entry = GeodeLocksmithCurriculumEntry
    typealias Level = GeodeLocksmithLevel
    typealias State = GeodeLocksmithState
    typealias Edit = GeodeLocksmithEdit
    typealias Shape = GeodeLocksmithBandShape
    typealias Recipe = GeodeLocksmithRecipe
    typealias Idea = GeodeLocksmithIdea
    typealias Failure = GeodeLocksmithCurriculumError
    typealias Plain = GeodeLocksmithPlain

    // MARK: Pins and fixed values (tasks.md §Fixtures)

    /// The catalog digest pin: "RECORD" until two agreeing RECORD runs equal the model; the lead writes this line.
    static let pinnedDigest: String = "e18d068d94a344e3039582f2b5d56a78d8827689470b1f26cd83ad988e9cf7c4"
    /// The model's catalog digest, a comparison value.
    static let modelDigest: String = "e18d068d94a344e3039582f2b5d56a78d8827689470b1f26cd83ad988e9cf7c4"
    /// The reason code of every curriculum refusal.
    static let reasonCode: String = "r3-g25.curriculum"
    /// The standard manifest's seed.
    static let standardSeed: UInt64 = 0x0000_8d2e_a7af_d36b
    /// The catalog id.
    static let catalogID: String = "geode-locksmith"

    /// The band table of the spec, built field by field.
    static func bandTable() -> [Shape] {
        var taught: Set<Idea> = [.turn, .shift]
        var shapes: [Shape] = []
        shapes.append(Shape(name: "first-cut", rings: 2, crystals: [2...3, 3...5], offset: 0...1, prelocked: 0...0,
                            mostLocked: 0, halfNormal: 0, halfOffset: 1, halfTurn: 1, moves: 1...2, slack: 4,
                            attempts: 2_000, ideas: taught))
        taught.formUnion([.tilt, .lock])
        shapes.append(Shape(name: "tilted-cut", rings: 2, crystals: [2...3, 3...6], offset: 0...1, prelocked: 0...0,
                            mostLocked: 1, halfNormal: 1, halfOffset: 1, halfTurn: 2, moves: 2...3, slack: 4,
                            attempts: 2_000, ideas: taught))
        taught.formUnion([.pair, .thin])
        shapes.append(Shape(name: "two-turns", rings: 2, crystals: [2...4, 4...7], offset: -2...1, prelocked: 0...0,
                            mostLocked: 1, halfNormal: 2, halfOffset: 2, halfTurn: 2, moves: 3...4, slack: 3,
                            attempts: 4_000, ideas: taught))
        taught.formUnion([.shell, .crowd])
        shapes.append(Shape(name: "third-shell", rings: 3, crystals: [2...3, 3...5, 4...7], offset: -2...2,
                            prelocked: 0...0, mostLocked: 1, halfNormal: 2, halfOffset: 2, halfTurn: 2, moves: 4...5,
                            slack: 3, attempts: 6_000, ideas: taught))
        taught.formUnion([.halfturn, .hollow])
        shapes.append(Shape(name: "deep-geode", rings: 3, crystals: [2...4, 4...7, 5...9], offset: -2...2,
                            prelocked: 0...0, mostLocked: 2, halfNormal: 3, halfOffset: 2, halfTurn: 3, moves: 5...6,
                            slack: 2, attempts: 10_000, ideas: taught))
        return shapes
    }

    /// The ten notes in recipe order.
    static let notes: [String] = [
        "Turn one ring a single step until the key matches the target.",
        "Slide the cut one step, then turn the outer ring.",
        "The cut can tilt: turn its direction, then slide it and turn a ring.",
        "The inner ring is locked: only the cut and the outer ring can move.",
        "Both rings must turn this time, and the cut tilts once.",
        "A thin cut: only two crystals stay on its side.",
        "A third shell surrounds the geode: three rings now hold crystals.",
        "Fourteen crystals crowd the shells; the key keeps nine of them.",
        "The middle ring must make a half turn: three steps either way.",
        "No inner crystal is in the key: tilt the cut until none lies on its side.",
    ]

    /// The ten recipes' other values and their levels, one `;`-separated row each: idea, search, moves, budget, witness
    /// (the recipe table), then start, target state, contrast and work (the model's §authored).
    static let authoredRows: [String] = [
        "turn;0;1;5;g1-;30/5/0;20/5/0;g1+ missing:1.0;103",
        "shift;0;2;6;shift- g2+;51/4/2;52/4/1;g1+ missing:-1.0;145",
        "tilt;10;3;7;cut+ shift+ g1-;44/4/0;34/5/1;g1+ missing:0.-1;133",
        "lock;7;3;7;cut- shift+ g2+;04/0/-1;05/5/0;g2+ missing:2.0;91",
        "pair;12;4;7;cut- g1- g2- g2-;51/5/1;45/4/1;g1+ missing:-1.0;133",
        "thin;5;4;7;cut+ cut+ g2- g2-;45/1/-1;43/3/-1;g2+ missing:2.-1;61",
        "shell;1;4;7;shift- g1+ g1+ g2+;233/1/2;443/1/1;g1+ missing:-1.0;199",
        "crowd;1;4;7;cut- g1+ g2+ g2+;112/4/0;232/3/0;g1+ missing:0.-1;199",
        "halfturn;0;6;8;cut+ shift+ g2+ g2+ g2+ g3+;000/5/-1;031/0/0;g1+ missing:0.-1;211",
        "hollow;20;6;8;cut+ cut+ cut+ g3+ g3+ g3+;420/3/0;423/0/0;g1+ excess:0.1;127",
    ]

    /// The first digest line (tasks.md §Fixtures).
    static let firstLine: String = "163d10f7d166e0cd5df4cd098712221474d96d621a8960d10329d87be4bf6bb3 1 20/5/0"

    /// The levels that use each idea (tasks.md, T-R03G2503-037).
    static let ideaUse: [String: Int] = [
        "crowd": 34, "halfturn": 9, "hollow": 1, "lock": 34, "pair": 34, "shell": 40, "shift": 73, "thin": 26,
        "tilt": 60, "turn": 95,
    ]

    // MARK: The stored catalog

    /// The bundled catalog, decoded once per process.
    static let stored: Result<GeodeLocksmithCurriculum, GeodeLocksmithCurriculumError> = loaded()

    /// One `load()` as a result.
    static func loaded() -> Result<GeodeLocksmithCurriculum, GeodeLocksmithCurriculumError> {
        do {
            return .success(try GeodeLocksmithCurriculum.load())
        } catch {
            return .failure(error)
        }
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

    /// Prints the digest and whether it equals the model's; compares it with `pinned` once that is not "RECORD". Never
    /// records an issue while it is.
    static func checkDigest(_ actual: String, pinned: String) {
        print("PROBE curriculum-digest \(actual)")
        print("PROBE curriculum-model-digest \(actual == modelDigest ? "equal" : "differ")")
        if pinned == "RECORD" { return }
        #expect(actual == pinned, "the catalog digest differs from the pin")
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

    /// "cut+", "shift-", "g<ring + 1>+", joined by spaces.
    static func editsText(_ edits: [Edit]) -> String {
        var parts: [String] = []
        for edit in edits {
            switch edit {
            case let .turnRing(ring, step): parts.append("g\(ring + 1)" + (step > 0 ? "+" : "-"))
            case let .turnCut(step): parts.append("cut" + (step > 0 ? "+" : "-"))
            case let .shiftCut(step): parts.append("shift" + (step > 0 ? "+" : "-"))
            }
        }
        return parts.joined(separator: " ")
    }

    /// The ring of a ring edit, nil for a cut edit.
    static func ring(_ edit: Edit) -> Int? {
        guard case let .turnRing(ring, _) = edit else { return nil }
        return ring
    }

    /// The witness stored in `entry`, built here; the stored form keeps no certificate.
    static func witness(_ entry: Entry) -> GeodeLocksmithWitness {
        var changed: Set<String> = []
        for edit in entry.moves { changed.insert(String(editsText([edit]).dropLast())) }
        return GeodeLocksmithWitness(target: entry.target, moves: entry.moves, changedEntries: changed.count,
                                     solutionCount: entry.solutionCount, work: entry.work, contrast: entry.contrast,
                                     certificate: nil, contradictsFlag: false)
    }

    /// `level` with the given fields replaced.
    static func copy(_ level: Level, id: String? = nil, crystals: [HexCell]? = nil, start: State? = nil,
                     target: [HexCell]? = nil, budget: Int? = nil) throws -> Level {
        let stored: (q: [Int], r: [Int]) = GeodeLocksmithFixtures.columns(Plain.rowMajor(crystals ?? level.crystals))
        let wanted: (q: [Int], r: [Int]) = GeodeLocksmithFixtures.columns(Plain.rowMajor(target ?? level.target))
        let first: State = start ?? level.startState
        return try Level(id: id ?? level.id, rings: level.rings, crystalQ: stored.q, crystalR: stored.r,
                         turns: first.turns, cutNormal: first.cutNormal, cutOffset: first.cutOffset,
                         locked: level.locked, targetQ: wanted.q, targetR: wanted.r, budget: budget ?? level.budget,
                         certifiedImpossible: level.certifiedImpossible)
    }

    /// The fingerprint of `level` under the id "gl-key" and budget 40, built here from the level's fields.
    static func keyFingerprint(_ level: Level) throws -> String {
        try copy(level, id: "gl-key", budget: 40).fingerprint
    }

    /// `cell` turned `times` sixth-turns, after the mirror (q, r) → (r, q) when `mirrored`; written out.
    static func image(_ cell: HexCell, times: Int, mirrored: Bool) -> HexCell {
        var q: Int = mirrored ? cell.r : cell.q
        var r: Int = mirrored ? cell.q : cell.r
        for _ in 0..<times {
            let turned: (q: Int, r: Int) = (q: -r, r: q + r)
            q = turned.q
            r = turned.r
        }
        return HexCell(q: q, r: r)
    }

    /// "[[q,r],…]" of `cells` under one symmetry, row-major.
    static func imageText(_ cells: [HexCell], times: Int, mirrored: Bool) -> String {
        var mapped: [HexCell] = []
        for cell in cells { mapped.append(image(cell, times: times, mirrored: mirrored)) }
        var parts: [String] = []
        for cell in Plain.rowMajor(mapped) { parts.append("[\(cell.q),\(cell.r)]") }
        return "[" + parts.joined(separator: ",") + "]"
    }

    /// The geometry key by hand (contract §Geometry key): the least SHA-256 of the twelve images' canonical texts, the
    /// crystals placed by the plain evaluation, the normal mapped by the literal table of the mirror.
    static func plainKey(_ level: Level, target: State) -> String {
        let mirrorNormals: [Int] = [2, 1, 0, 5, 4, 3]
        var best: String = ""
        for mirrored in [false, true] {
            for times in 0..<6 {
                var rings: [String] = []
                for ring in 0..<level.rings {
                    rings.append(imageText(Plain.placed(level, target, ring: ring), times: times, mirrored: mirrored))
                }
                let base: Int = mirrored ? mirrorNormals[target.cutNormal] : target.cutNormal
                var text: String = "{\"locked\":[" + CurriculumText.joined(level.locked) + "]"
                text += ",\"normal\":\((base + times) % 6),\"offset\":\(target.cutOffset)"
                text += ",\"rings\":[" + rings.joined(separator: ",") + "]"
                text += ",\"target\":" + imageText(level.target, times: times, mirrored: mirrored) + "}"
                let key: String = StableHash.sha256Hex(Array(text.utf8))
                if best.isEmpty || key < best { best = key }
            }
        }
        return best
    }

    /// The band index that introduces each idea (spec §Ideas, bands counted from 0).
    static func introduction(_ idea: Idea) -> Int {
        switch idea {
        case .turn, .shift: return 0
        case .tilt, .lock: return 1
        case .pair, .thin: return 2
        case .shell, .crowd: return 3
        case .halfturn, .hollow: return 4
        }
    }

    /// The crystals of ring index `ring` on the cut's side at `state`, by the plain evaluation.
    static func inKey(_ level: Level, _ state: State, ring: Int) -> Int {
        var count: Int = 0
        for cell in Plain.key(level, state) where Plain.ringDistance(cell.q, cell.r) == ring + 1 { count += 1 }
        return count
    }

    /// The ideas `entry` uses, by the table of spec §Ideas.
    static func plainIdeas(_ entry: Entry) -> Set<Idea> {
        let level: Level = entry.level
        var result: Set<Idea> = []
        var steps: [Int] = [Int](repeating: 0, count: 3)
        for edit in entry.moves {
            switch edit {
            case let .turnRing(ring, _):
                result.insert(.turn)
                if (0..<3).contains(ring) { steps[ring] += 1 }
            case .turnCut: result.insert(.tilt)
            case .shiftCut: result.insert(.shift)
            }
        }
        var turned: Int = 0
        for ring in 0..<3 {
            if steps[ring] > 0 { turned += 1 }
            if steps[ring] == 3 { result.insert(.halfturn) }
        }
        if turned >= 2 { result.insert(.pair) }
        if !level.locked.isEmpty { result.insert(.lock) }
        if entry.target.cutOffset < 0 { result.insert(.thin) }
        if level.rings == 3 { result.insert(.shell) }
        if level.crystalQ.count >= 12 { result.insert(.crowd) }
        for ring in 0..<level.rings where !level.locked.contains(ring) {
            if inKey(level, entry.target, ring: ring) == 0 { result.insert(.hollow) }
        }
        return result
    }

    /// Raw values, sorted and joined by ",".
    static func text(_ ideas: Set<Idea>) -> String {
        var names: [String] = []
        for idea in ideas { names.append(idea.rawValue) }
        return names.sorted().joined(separator: ",")
    }

    /// The first edit of `target` that no longer opens, as "<edit> <judgement>", by the plain evaluation: each free
    /// ring inside out + then −, the cut + then −, the shift + then − inside −R … R; "" when every edit opens.
    static func contrastText(_ level: Level, target: State) -> String {
        var tries: [(String, State)] = []
        for ring in 0..<level.rings where !level.locked.contains(ring) {
            for step in [1, 5] {
                var turns: [Int] = target.turns
                turns[ring] = (turns[ring] + step) % 6
                let next: State = State(turns: turns, cutNormal: target.cutNormal, cutOffset: target.cutOffset)
                tries.append(("g\(ring + 1)" + (step == 1 ? "+" : "-"), next))
            }
        }
        for step in [1, 5] {
            let next: State = State(turns: target.turns, cutNormal: (target.cutNormal + step) % 6,
                                    cutOffset: target.cutOffset)
            tries.append((step == 1 ? "cut+" : "cut-", next))
        }
        for step in [1, -1] where abs(target.cutOffset + step) <= level.rings {
            let next: State = State(turns: target.turns, cutNormal: target.cutNormal,
                                    cutOffset: target.cutOffset + step)
            tries.append((step == 1 ? "shift+" : "shift-", next))
        }
        for (name, next) in tries {
            let judgement: String = Plain.judgeText(level, next)
            if judgement != "solved" { return name + " " + judgement }
        }
        return ""
    }

    /// The shorter way between two values on a ring of `count`.
    static func apart(_ first: Int, _ second: Int, count: Int) -> Int {
        let distance: Int = abs(first - second)
        return min(distance, count - distance)
    }

    /// A duration in seconds with three decimals.
    static func seconds(_ duration: Duration) -> String {
        let value: Double = Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
        return String(format: "%.3f", value)
    }

    // MARK: The standard manifest (T-R03G2503-015)

    /// The standard manifest equals the band table and the ten recipes field by field; the constants equal theirs.
    @Test func standardManifestEqualsTheTables() throws {
        let standard: Manifest = Manifest.standard
        #expect(standard.id == Self.catalogID)
        #expect(standard.seed == Self.standardSeed)
        #expect(Manifest.perBand == 20 && Manifest.authoredPerBand == 2 && Manifest.bandCount == 5)
        #expect(Manifest.maxNoteLength == 80 && Manifest.maxIDLength == 64)
        #expect(Manifest.keyID == "gl-key" && Manifest.keyBudget == 40)
        #expect(Curriculum.schema == 1 && Curriculum.resourceName == "GeodeLocksmithCurriculum")
        #expect(Compiler.workBudget == 20_000 && Compiler.maxRepairs == 3)
        let table: [Shape] = Self.bandTable()
        try #require(standard.shapes.count == 5 && standard.authored.count == 10)
        for band in 0..<5 {
            let shape: Shape = standard.shapes[band]
            let row: Shape = table[band]
            #expect(shape.name == row.name, "band \(band)")
            #expect(shape.rings == row.rings && shape.crystals == row.crystals, "band \(band) rings, crystals")
            #expect(shape.offset == row.offset, "band \(band) offset")
            #expect(shape.prelocked == row.prelocked && shape.mostLocked == row.mostLocked, "band \(band) locks")
            #expect(shape.halfNormal == row.halfNormal && shape.halfOffset == row.halfOffset, "band \(band) half cut")
            #expect(shape.halfTurn == row.halfTurn && shape.moves == row.moves, "band \(band) half turn, moves")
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

    /// The ten ideas in the order of spec §Ideas are the recipes' ideas; each shape teaches exactly the ideas whose
    /// `introduction(of:)` is at most its band index.
    @Test func ideasAreIntroducedInOrder() {
        let order: [String] = ["turn", "shift", "tilt", "lock", "pair", "thin", "shell", "crowd", "halfturn", "hollow"]
        var cases: [String] = []
        for idea in Idea.allCases { cases.append(idea.rawValue) }
        #expect(cases == order)
        var recipes: [String] = []
        for recipe in Manifest.standard.authored { recipes.append(recipe.idea.rawValue) }
        #expect(recipes == order)
        for idea in Idea.allCases {
            #expect(Compiler.introduction(of: idea) == Self.introduction(idea), "\(idea)")
        }
        for band in 0..<Manifest.standard.shapes.count {
            var taught: Set<Idea> = []
            for idea in Idea.allCases where Compiler.introduction(of: idea) <= band { taught.insert(idea) }
            let shape: Shape = Manifest.standard.shapes[band]
            #expect(shape.ideas == taught, "band \(band) teaches \(Self.text(shape.ideas))")
        }
    }

    // MARK: The catalog (T-R03G2503-026)

    /// SC-R03G2503-001, US1-AC1: 100 entries, 20 per band, ids gl-001 … gl-100, worlds and tiers 1 … 10 with ten levels
    /// each, authored exactly at positions 0 and 1, the slots of a band a permutation of 0 … 19.
    @Test func catalogHoldsOneHundredLevelsInOrder() throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.id == Self.catalogID)
        #expect(catalog.seed == Self.standardSeed && catalog.seed == Manifest.standard.seed)
        try #require(catalog.entries.count == 100)
        var worlds: [Int] = [Int](repeating: 0, count: 11)
        for index in 0..<100 {
            let entry: Entry = catalog.entries[index]
            let digits: String = String(index + 1)
            let id: String = "gl-" + String(repeating: "0", count: 3 - digits.count) + digits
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
                let limit: Int = entry.authored ? 10_000 : Self.bandTable()[band].attempts
                #expect(entry.attempt >= 0 && entry.attempt < limit, "\(entry.level.id) attempt \(entry.attempt)")
            }
            #expect(Array(slots.prefix(2)) == [0, 1], "band \(band) slots \(slots)")
            #expect(slots.sorted() == Array(0..<20), "band \(band) slots \(slots)")
        }
    }

    /// FR-R03G2503-003: every level lies inside its band's shape: rings, crystals per ring, the target's offset, locks
    /// (one per repair round), the start within the half widths of the target (the offset drawn on a ring of 2R + 1),
    /// moves, and budget = moves + slack ≤ 8.
    @Test func levelsFitTheirBandShapes() throws {
        let table: [Shape] = Self.bandTable()
        for entry in try Self.catalog().entries {
            let level: Level = entry.level
            let id: String = level.id
            let shape: Shape = table[entry.band]
            try #require(level.rings == shape.rings && entry.target.turns.count == level.rings, "\(id) rings")
            for ring in 0..<level.rings {
                let count: Int = Plain.placed(level, level.startState, ring: ring).count
                #expect(shape.crystals[ring].contains(count), "\(id) ring \(ring) crystals \(count)")
                let turned: Int = Self.apart(level.turns[ring], entry.target.turns[ring], count: 6)
                #expect(turned <= (level.locked.contains(ring) ? 0 : shape.halfTurn), "\(id) ring \(ring) \(turned)")
            }
            #expect((5...19).contains(level.crystalQ.count), "\(id) crystals \(level.crystalQ.count)")
            #expect((2...14).contains(level.targetQ.count), "\(id) target \(level.targetQ.count)")
            #expect(shape.offset.contains(entry.target.cutOffset), "\(id) offset \(entry.target.cutOffset)")
            let tilt: Int = Self.apart(level.cutNormal, entry.target.cutNormal, count: 6)
            let slide: Int = Self.apart(level.cutOffset, entry.target.cutOffset, count: 2 * level.rings + 1)
            #expect(tilt <= shape.halfNormal && slide <= shape.halfOffset, "\(id) cut \(tilt), \(slide)")
            #expect(level.locked.count <= shape.mostLocked, "\(id) locked \(level.locked)")
            #expect(entry.repairs == level.locked.count, "\(id) repairs \(entry.repairs) locked \(level.locked)")
            #expect(shape.moves.contains(entry.moveCount), "\(id) moves \(entry.moveCount)")
            #expect(level.budget == entry.moveCount + shape.slack && level.budget <= 8, "\(id) budget \(level.budget)")
        }
    }

    /// SC-R03G2503-001: every witness verifies within its budget; the contrast is the target's first listed edit that
    /// no longer opens, by the plain evaluation.
    @Test func witnessesVerifyWithinTheirBudgets() throws {
        for entry in try Self.catalog().entries {
            let level: Level = entry.level
            let id: String = level.id
            #expect(!level.certifiedImpossible, "\(id)")
            #expect(Plain.judgeText(level, entry.target) == "solved", "\(id)")
            #expect(GeodeLocksmithReplay.verify(level, witness: Self.witness(entry)), "\(id)")
            let contrast: String = Self.editsText([entry.contrast.move]) + " " + entry.contrast.reason.canonicalText
            #expect(contrast == Self.contrastText(level, target: entry.target), "\(id) contrast \(contrast)")
        }
    }

    /// FR-R03G2503-011: palette and variety values are the planner's for scope "r03-g25" and the names of clarify Q5.
    @Test func paletteAndVarietyAreThePlanners() throws {
        var ranges: [VarietyRange] = []
        ranges.append(try VarietyRange(name: "facetGlow", lower: 0.8, upper: 1.2))
        ranges.append(try VarietyRange(name: "shellIridescence", lower: 0.85, upper: 1.15))
        ranges.append(try VarietyRange(name: "sparkleRate", lower: 0.9, upper: 1.1))
        let palettes: [String] = ["amethyst", "citrine", "agate", "quartz", "obsidian"]
        let spec: VarietySpec = try VarietySpec(scope: "r03-g25", palettes: palettes, ranges: ranges)
        let planned: [LevelVariety] = LevelVarietyPlanner.planCurriculum(spec, seed: Self.standardSeed, bands: 5,
                                                                         perBand: 20)
        let entries: [Entry] = try Self.catalog().entries
        try #require(planned.count == 100 && entries.count == 100)
        for index in 0..<100 {
            #expect(entries[index].palette == planned[index].paletteID, "\(entries[index].level.id)")
            #expect(entries[index].variety == planned[index].values, "\(entries[index].level.id)")
            #expect(entries[index].variety.count == 3, "\(entries[index].level.id)")
        }
    }

    /// SC-R03G2503-006, US1-AC2: the generated moves of a band never decrease, ties stand in ascending "gl-key"
    /// fingerprint, and the medians are 2, 3, 4, 5, 6.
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
            #expect(sorted[8] + sorted[9] == 2 * (band + 2), "band \(band) moves \(moves)")
        }
    }

    /// FR-R03G2503-009: the stored rejections total the generated entries' `attempt` values (each accepted attempt k
    /// follows k refused ones) and equal the model's counts, 74 in all.
    @Test func rejectionsEqualTheAttempts() throws {
        let catalog: Curriculum = try Self.catalog()
        var attempts: Int = 0
        for entry in catalog.entries where !entry.authored { attempts += entry.attempt }
        var total: Int = 0
        for (_, count) in catalog.rejections { total += count }
        #expect(total == attempts, "rejections \(total), attempts \(attempts)")
        #expect(total == 74)
        let model: [String: Int] = ["ambiguous": 55, "noStart": 1, "untaught": 18]
        #expect(catalog.rejections == model, "\(catalog.rejections)")
    }

    // MARK: Digest and resource (T-R03G2503-029)

    /// US2-AC2: the digest under the RECORD rule.
    @Test func digestFollowsTheRecordRule() throws {
        let digest: String = try Self.catalog().digest
        #expect(digest.utf8.count == 64)
        Self.checkDigest(digest, pinned: Self.pinnedDigest)
    }

    /// SC-R03G2503-004: the digest is the SHA-256 of the catalog id and one "<stored fingerprint> <moveCount> <target
    /// line>" line per entry, each with its LF; the first line is the model's.
    @Test func digestIsRebuiltFromItsLines() throws {
        let catalog: Curriculum = try Self.catalog()
        var lines: [String] = []
        var text: String = "geode-locksmith\n"
        for entry in catalog.entries {
            let line: String = "\(entry.level.fingerprint) \(entry.moveCount) \(entry.target.line)"
            #expect(Curriculum.digestLine(entry) == line, "\(entry.level.id)")
            lines.append(line)
            text += line + "\n"
        }
        #expect(catalog.digest == StableHash.sha256Hex(Array(text.utf8)))
        #expect(catalog.digest == CurriculumText.catalogDigest(id: Self.catalogID, lines: lines))
        #expect(lines.first == Self.firstLine, "the first line is \(lines.first ?? "missing")")
    }

    /// US2-AC2: `load()` encoded again gives the stored bytes: canonical JSON with sorted keys and one final LF, each
    /// entry with exactly the contract's keys.
    @Test func resourceIsCanonicalAndRoundTrips() throws {
        let catalog: Curriculum = try Self.catalog()
        let bytes: Data = try Curriculum.resourceBytes()
        #expect(catalog.encoded() == bytes, "the resource is not the canonical encoding of its catalog")
        #expect(try Curriculum.decode(bytes) == catalog)
        print("PROBE resource-bytes \(bytes.count)")
        #expect(bytes.last == 0x0A && bytes.dropLast().last == 0x7D)
        let text: String = String(decoding: bytes, as: UTF8.self)
        #expect(text.hasPrefix("{\"digest\":\"\(catalog.digest)\",\"entries\":["))
        #expect(text.hasSuffix(",\"schema\":1,\"seed\":\"00008d2ea7afd36b\"}\n"))
        let tree: GeodeTree = try Self.storedTree.get()
        #expect(try CanonicalJSON.data(tree) == bytes, "the test's own tree does not re-encode the stored bytes")
        for entry in tree["entries"]?.items ?? [] {
            var keys: [String] = []
            if case .object(let fields) = entry { keys = fields.keys.sorted() }
            var expected: [String] = [
                "attempt", "authored", "band", "contrast", "index", "level", "moveCount", "moves", "palette",
                "repairs", "slot", "solutionCount", "target", "tier", "variety", "work", "world",
            ]
            if entry["authored"] == .bool(true) { expected += ["idea", "note"] }
            #expect(keys == expected.sorted(), "\(entry["level"]?["id"]?.text ?? "-") keys \(keys)")
        }
    }

    /// A changed palette leaves the digest and changes the bytes.
    @Test func paletteIsOutsideTheDigest() throws {
        let catalog: Curriculum = try Self.catalog()
        var entries: [Entry] = catalog.entries
        try #require(!entries.isEmpty)
        let e: Entry = entries[0]
        entries[0] = Entry(index: e.index, band: e.band, world: e.world, tier: e.tier, slot: e.slot,
                           attempt: e.attempt, authored: e.authored, level: e.level, target: e.target, moves: e.moves,
                           moveCount: e.moveCount, solutionCount: e.solutionCount, work: e.work, repairs: e.repairs,
                           contrast: e.contrast, idea: e.idea, note: e.note, palette: e.palette + "-x",
                           variety: e.variety)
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

    // MARK: Load time (T-R03G2503-033)

    /// SC-R03G2503-009: one `load()` succeeds with 100 entries; its seconds are printed for `load-measure`.
    @Test func loadTimeIsPrinted() throws {
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let catalog: Curriculum = try Curriculum.load()
        let elapsed: String = Self.seconds(clock.now - started)
        #expect(catalog.entries.count == 100)
        print("PROBE load seconds \(elapsed) entries \(catalog.entries.count)")
    }

    // MARK: Proofs (T-R03G2503-034)

    /// US3-AC1, SC-R03G2503-001, 002: every level of the band solves with one solution, the stored target, edits,
    /// contrast and work (at most 211); its certificate re-checks to 1; the solver's and the stored witness verify at
    /// the stored budget.
    @Test(arguments: 0..<5)
    func rangeIsUniqueAndProven(band: Int) throws {
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        var proven: Int = 0
        for entry in try Self.storedBand(band) {
            let level: Level = entry.level
            let id: String = level.id
            let result: GeodeLocksmithSolverResult = try GeodeLocksmithSolver.solve(level)
            guard case .solved(let found) = result else {
                Issue.record("\(id) is not solved: \(result)")
                continue
            }
            #expect(found.solutionCount == 1 && !found.contradictsFlag, "\(id) solutions \(found.solutionCount)")
            #expect(found.target == entry.target && found.moves == entry.moves, "\(id)")
            #expect(found.contrast == entry.contrast, "\(id) contrast")
            #expect(found.work == entry.work && found.work <= 211, "\(id) work \(found.work) stored \(entry.work)")
            let certificate: ProductRefutation = try #require(found.certificate, "\(id) has no certificate")
            #expect(try GeodeLocksmithReplay.verifyCertificate(level, certificate) == 1, "\(id)")
            #expect(GeodeLocksmithReplay.verify(level, witness: found), "\(id)")
            #expect(GeodeLocksmithReplay.verify(level, witness: Self.witness(entry)), "\(id)")
            proven += 1
        }
        #expect(proven == 20)
        print("PROBE proof-seconds band \(band) proven \(proven) seconds \(Self.seconds(clock.now - started))")
    }

    /// SC-R03G2503-003: 100 distinct geometry keys, stored fingerprints and "gl-key" fingerprints; the key equals the
    /// one written out here; `seenKeys(of:)` gives key and "gl-key" fingerprint; `isProven(_:)` accepts the catalog and
    /// refuses a repeated entry.
    @Test func keysAndFingerprintsAreDistinct() throws {
        let entries: [Entry] = try Self.catalog().entries
        try #require(entries.count == 100)
        var keys: Set<String> = []
        var prints: Set<String> = []
        var storedPrints: Set<String> = []
        for entry in entries {
            let key: String = Compiler.geometryKey(entry.level, target: entry.target)
            let print: String = try Self.keyFingerprint(entry.level)
            #expect(key == Self.plainKey(entry.level, target: entry.target), "\(entry.level.id) key \(key)")
            #expect(Compiler.seenKeys(of: entry) == [key, print], "\(entry.level.id)")
            keys.insert(key)
            prints.insert(print)
            storedPrints.insert(entry.level.fingerprint)
        }
        #expect(keys.count == 100 && prints.count == 100 && storedPrints.count == 100)
        #expect(Curriculum.isProven(entries))
        var repeated: [Entry] = entries
        repeated[7] = entries[6]
        #expect(!Curriculum.isProven(repeated))
    }

    // MARK: Authored levels and ideas (T-R03G2503-037)

    /// US4-AC1: entries 0 and 1 of each band are its two recipes in order, with tag, note, search index, moves, budget,
    /// witness, start, target, contrast and work of the fixture rows; position 0 uses the band's first idea and lacks
    /// the second, position 1 uses the second; no other entry has a tag or note.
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
            #expect(Self.editsText(entry.moves) == row[4], "\(id) witness \(Self.editsText(entry.moves))")
            #expect(entry.level.startState.line == row[5], "\(id) start \(entry.level.startState.line)")
            #expect(entry.target.line == row[6], "\(id) target \(entry.target.line)")
            let contrast: String = Self.editsText([entry.contrast.move]) + " " + entry.contrast.reason.canonicalText
            #expect(contrast == row[7], "\(id) contrast \(contrast)")
            #expect(String(entry.work) == row[8], "\(id) work \(entry.work)")
            let used: Set<Idea> = Self.plainIdeas(entry)
            let first: Idea = Idea.allCases[2 * (index / 2)]
            let second: Idea = Idea.allCases[2 * (index / 2) + 1]
            #expect(used.contains(index % 2 == 0 ? first : second), "\(id) uses \(Self.text(used))")
            if index % 2 == 0 { #expect(!used.contains(second), "\(id) uses \(Self.text(used))") }
        }
    }

    /// The facts that the ten notes state about their levels, by the plain evaluation.
    @Test func notesTellTheTruth() throws {
        let all: [Entry] = try Self.catalog().entries
        try #require(all.count == 100)
        var entries: [Entry] = []
        for index in 0..<10 { entries.append(all[20 * (index / 2) + index % 2]) }
        var turned: [[Int]] = []
        for entry in entries {
            var rings: [Int] = []
            for edit in entry.moves { if let ring = Self.ring(edit) { rings.append(ring) } }
            turned.append(rings)
        }
        // gl-001: one ring, a single step, nothing else.
        #expect(turned[0].count == 1 && entries[0].moves.count == 1)
        // gl-002: the slide comes first, then the outer ring turns.
        #expect(Self.editsText(entries[1].moves).hasPrefix("shift") && turned[1] == [1])
        #expect(entries[1].moves.count == 2 && entries[1].level.rings == 2)
        // gl-021: the direction, then the slide, then a ring.
        let kinds: [String] = Self.editsText(entries[2].moves).split(separator: " ").map { String($0) }
        try #require(kinds.count == 3)
        #expect(kinds[0].hasPrefix("cut") && kinds[1].hasPrefix("shift") && kinds[2].hasPrefix("g"))
        // gl-022: the inner ring is locked, the outer one is free and turns.
        #expect(entries[3].level.locked == [0] && entries[3].level.rings == 2 && turned[3] == [1])
        // gl-041: both rings turn, the cut tilts once and does not slide.
        #expect(Set(turned[4]) == [0, 1] && entries[4].level.rings == 2)
        #expect(entries[4].moves.count == turned[4].count + 1)
        #expect(Self.editsText(entries[4].moves).hasPrefix("cut"))
        // gl-042: two crystals on the side of a cut below the core.
        #expect(Plain.key(entries[5].level, entries[5].target).count == 2 && entries[5].target.cutOffset < 0)
        // gl-061: three rings, each with crystals; no ring index 2 before band index 3.
        #expect(entries[6].level.rings == 3)
        for ring in 0..<3 {
            let count: Int = Plain.placed(entries[6].level, entries[6].target, ring: ring).count
            #expect(count > 0, "gl-061 ring \(ring)")
        }
        for index in 0..<60 { #expect(all[index].level.rings == 2, "\(all[index].level.id)") }
        // gl-062: fourteen crystals, nine in the key.
        #expect(entries[7].level.crystalQ.count == 14)
        #expect(Plain.key(entries[7].level, entries[7].target).count == 9)
        // gl-081: the middle ring lies half a turn away, so three steps either way.
        let middle: Int = Self.apart(entries[8].level.turns[1], entries[8].target.turns[1], count: 6)
        #expect(middle == 3 && turned[8].filter { $0 == 1 }.count == 3)
        // gl-082: the inner ring has crystals on the cut's side at the start and none at the target; the cut tilts.
        let hollow: Entry = entries[9]
        #expect(Self.inKey(hollow.level, hollow.target, ring: 0) == 0)
        #expect(Self.inKey(hollow.level, hollow.level.startState, ring: 0) > 0)
        #expect(Self.editsText(hollow.moves).hasPrefix("cut") && !turned[9].contains(0))
    }

    /// US4-AC2, SC-R03G2503-005: `ideas(_:witness:)` gives the ideas of the spec's table; none is introduced after the
    /// entry's band; the uses add up as the model's.
    @Test func ideasAreTaughtBeforeUse() throws {
        var use: [String: Int] = [:]
        for entry in try Self.catalog().entries {
            let id: String = entry.level.id
            let used: Set<Idea> = Self.plainIdeas(entry)
            let found: Set<Idea> = Compiler.ideas(entry.level, witness: Self.witness(entry))
            #expect(found == used, "\(id) finds \(Self.text(found)), uses \(Self.text(used))")
            for idea in used {
                #expect(Self.introduction(idea) <= entry.band, "\(id) uses \(idea) early")
                use[idea.rawValue, default: 0] += 1
            }
        }
        #expect(use == Self.ideaUse, "\(use)")
    }

    // MARK: Manifest refusals (T-R03G2503-039)

    /// The refusal of a manifest; the parts not given are the standard ones.
    static func manifestRefusal(id: String = "geode-locksmith", shapes: [Shape] = Manifest.standard.shapes,
                                authored: [Recipe] = Manifest.standard.authored) -> Failure? {
        refusal { _ = try Manifest(id: id, seed: 1, shapes: shapes, authored: authored) }
    }

    /// `shape` with the given fields replaced.
    static func reshaped(_ shape: Shape, name: String? = nil, rings: Int? = nil, crystals: [ClosedRange<Int>]? = nil,
                         offset: ClosedRange<Int>? = nil, prelocked: ClosedRange<Int>? = nil, mostLocked: Int? = nil,
                         halfNormal: Int? = nil, halfOffset: Int? = nil, halfTurn: Int? = nil,
                         moves: ClosedRange<Int>? = nil, slack: Int? = nil, attempts: Int? = nil,
                         ideas: Set<Idea>? = nil) -> Shape {
        Shape(name: name ?? shape.name, rings: rings ?? shape.rings, crystals: crystals ?? shape.crystals,
              offset: offset ?? shape.offset, prelocked: prelocked ?? shape.prelocked,
              mostLocked: mostLocked ?? shape.mostLocked, halfNormal: halfNormal ?? shape.halfNormal,
              halfOffset: halfOffset ?? shape.halfOffset, halfTurn: halfTurn ?? shape.halfTurn,
              moves: moves ?? shape.moves, slack: slack ?? shape.slack, attempts: attempts ?? shape.attempts,
              ideas: ideas ?? shape.ideas)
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

    /// The id, then the number of shapes, then the number of recipes; every refusal has the one reason code.
    @Test func manifestSizesAreChecked() {
        let shapes: [Shape] = Manifest.standard.shapes
        let authored: [Recipe] = Manifest.standard.authored
        for id in ["", "Geode", "geode locksmith", String(repeating: "g", count: 65)] {
            #expect(Self.manifestRefusal(id: id) == .manifest("id"), "id \(id)")
        }
        #expect(Self.manifestRefusal(id: String(repeating: "g", count: 64)) == nil)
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

    /// The thirteen shape fields, each just outside its bounds, in each case the only bad value. A shape of 1 or 4
    /// rings has as many crystal ranges, so nothing but `rings` is wrong with it.
    static func badShapes(_ base: Shape) -> [(String, Shape)] {
        var cases: [(String, Shape)] = []
        for name in ["", String(repeating: "n", count: 33)] { cases.append(("name", reshaped(base, name: name))) }
        cases.append(("rings", reshaped(base, rings: 1, crystals: [2...4], offset: -1...0, mostLocked: 0,
                                        halfOffset: 1)))
        cases.append(("rings", reshaped(base, rings: 4, crystals: [2...4, 4...7, 4...7, 4...7])))
        for list in [[2...4], [2...4, 4...7, 4...7], [0...4, 4...7], [2...7, 4...7], [2...4, 0...7], [2...4, 4...13]] {
            cases.append(("crystals", reshaped(base, crystals: list)))
        }
        for range in [-3...1, -2...2] { cases.append(("offset", reshaped(base, offset: range))) }
        for range in [-1...0, 0...2] { cases.append(("prelocked", reshaped(base, prelocked: range))) }
        for value in [-1, 2] { cases.append(("mostLocked", reshaped(base, mostLocked: value))) }
        cases.append(("mostLocked", reshaped(base, prelocked: 0...1, mostLocked: 0)))
        for value in [-1, 4] { cases.append(("halfNormal", reshaped(base, halfNormal: value))) }
        for value in [-1, 3] { cases.append(("halfOffset", reshaped(base, halfOffset: value))) }
        for value in [-1, 4] { cases.append(("halfTurn", reshaped(base, halfTurn: value))) }
        for range in [0...4, 3...41] { cases.append(("moves", reshaped(base, moves: range))) }
        for value in [-1, 11] { cases.append(("slack", reshaped(base, slack: value))) }
        for value in [0, 10_001] { cases.append(("attempts", reshaped(base, attempts: value))) }
        cases.append(("ideas", reshaped(base, ideas: [])))
        return cases
    }

    /// US5-AC1: every shape field is refused by its name, with the band it stands in.
    @Test func shapeFieldsAreChecked() {
        var fields: Set<String> = []
        for (reason, shape) in Self.badShapes(Manifest.standard.shapes[2]) {
            fields.insert(reason)
            var shapes: [Shape] = Manifest.standard.shapes
            shapes[2] = shape
            let found: Failure? = Self.manifestRefusal(shapes: shapes)
            #expect(found == .shape(band: 2, reason: reason), "\(reason): \(String(describing: found)) for \(shape)")
        }
        #expect(fields.count == 13)
    }

    /// US5-AC1: every recipe field, just outside its bounds or at another recipe's place.
    @Test func recipeFieldsAreChecked() {
        let authored: [Recipe] = Manifest.standard.authored
        var cases: [(String, Int, Recipe)] = []
        for band in [-1, 5, 1] { cases.append(("band", 4, Self.rewritten(authored[4], band: band))) }
        for position in [-1, 2, 1] { cases.append(("position", 4, Self.rewritten(authored[4], position: position))) }
        for note in ["", String(repeating: "n", count: 81)] {
            cases.append(("note", 5, Self.rewritten(authored[5], note: note)))
        }
        for search in [-1, 10_000] { cases.append(("search", 9, Self.rewritten(authored[9], search: search))) }
        var fields: Set<String> = []
        for (reason, index, recipe) in cases {
            fields.insert(reason)
            let found: Failure? = Self.manifestRefusal(authored: Self.recipes(index, recipe))
            #expect(found == .recipe(index: index, reason: reason), "\(reason): \(String(describing: found))")
        }
        #expect(fields.count == 4)
    }

    /// The limits themselves are accepted, so each refusal above is one step outside.
    @Test func manifestLimitsAreAccepted() {
        let base: Shape = Manifest.standard.shapes[2]
        var shapes: [Shape] = []
        shapes.append(Self.reshaped(base, name: String(repeating: "n", count: 32), crystals: [1...6, 1...12]))
        shapes.append(Self.reshaped(base, name: "n", prelocked: 0...1, mostLocked: 1, moves: 1...40, slack: 0,
                                    attempts: 1))
        shapes.append(Self.reshaped(base, mostLocked: 0, halfNormal: 0, halfOffset: 0, halfTurn: 0))
        shapes.append(Self.reshaped(base, rings: 3, crystals: [1...6, 1...12, 1...18], offset: -3...2,
                                    prelocked: 0...2, mostLocked: 2, halfNormal: 3, halfOffset: 3, halfTurn: 3))
        shapes.append(Self.reshaped(base, slack: 10, attempts: 10_000, ideas: [.hollow]))
        var authored: [Recipe] = Manifest.standard.authored
        authored[0] = Self.rewritten(authored[0], note: "n", search: 9_999)
        authored[1] = Self.rewritten(authored[1], note: String(repeating: "n", count: 80), search: 0)
        let found: Failure? = Self.manifestRefusal(shapes: shapes, authored: authored)
        #expect(found == nil, "\(String(describing: found))")
    }

    /// `base` with a value below its bound in each of the named fields (4 rings for "rings").
    static func broken(_ base: Shape, _ fields: Set<String>) -> Shape {
        let low: Int? = -1
        return reshaped(base, name: fields.contains("name") ? "" : nil, rings: fields.contains("rings") ? 4 : nil,
                        crystals: fields.contains("crystals") ? [0...4, 4...7] : nil,
                        offset: fields.contains("offset") ? -3...1 : nil,
                        prelocked: fields.contains("prelocked") ? -1...0 : nil,
                        mostLocked: fields.contains("mostLocked") ? low : nil,
                        halfNormal: fields.contains("halfNormal") ? low : nil,
                        halfOffset: fields.contains("halfOffset") ? low : nil,
                        halfTurn: fields.contains("halfTurn") ? low : nil,
                        moves: fields.contains("moves") ? 0...4 : nil, slack: fields.contains("slack") ? low : nil,
                        attempts: fields.contains("attempts") ? 0 : nil, ideas: fields.contains("ideas") ? [] : nil)
    }

    /// Two bad values: the first in the contract's order is named, for every pair of shape fields, for two bands, for
    /// a shape before a recipe and for the id before both.
    @Test func firstBadValueIsNamed() {
        let standard: Manifest = Manifest.standard
        let order: [String] = ["name", "rings", "crystals", "offset", "prelocked", "mostLocked", "halfNormal",
                               "halfOffset", "halfTurn", "moves", "slack", "attempts", "ideas"]
        for first in 0..<order.count {
            for second in first..<order.count {
                var shapes: [Shape] = standard.shapes
                shapes[2] = Self.broken(shapes[2], [order[first], order[second]])
                let found: Failure? = Self.manifestRefusal(shapes: shapes)
                #expect(found == .shape(band: 2, reason: order[first]), "\(order[first]) before \(order[second])")
            }
        }
        let badRecipes: [Recipe] = Self.recipes(3, Self.rewritten(standard.authored[3], note: "", search: -1))
        #expect(Self.manifestRefusal(authored: badRecipes) == .recipe(index: 3, reason: "note"))
        var shapes: [Shape] = standard.shapes
        shapes[4] = Self.reshaped(shapes[4], name: "", ideas: [])
        #expect(Self.manifestRefusal(shapes: shapes) == .shape(band: 4, reason: "name"))
        shapes[1] = Self.reshaped(shapes[1], halfTurn: 4, attempts: 0)
        #expect(Self.manifestRefusal(shapes: shapes) == .shape(band: 1, reason: "halfTurn"))
        #expect(Self.manifestRefusal(shapes: shapes, authored: badRecipes) == .shape(band: 1, reason: "halfTurn"))
        #expect(Self.manifestRefusal(id: "", shapes: shapes, authored: badRecipes) == .manifest("id"))
    }

    // MARK: Tampers (T-R03G2503-042; contract catalog-resource.md §Decoder refusals)

    /// The stored bytes as a ``GeodeTree``, read once per process.
    static let storedTree: Result<GeodeTree, any Error> = Result {
        try JSONDecoder().decode(GeodeTree.self, from: try GeodeLocksmithCurriculum.resourceBytes())
    }

    /// The key and "gl-key" fingerprint of each stored entry, written out here, computed once per process.
    static let storedKeys: Result<[[String]], any Error> = Result {
        var result: [[String]] = []
        for entry in try stored.get().entries {
            result.append([plainKey(entry.level, target: entry.target), try keyFingerprint(entry.level)])
        }
        return result
    }

    /// The 34 rows of the contract's two tamper tables.
    static let tampers: [GeodeTamper] = {
        var rows: [GeodeTamper] = []
        func row(_ label: String, _ fails: String, _ expected: GeodeLocksmithCurriculumError = .resource) {
            rows.append(GeodeTamper(number: rows.count + 1, label: label,
                                    fails: fails.split(separator: " ").map { String($0) }, expected: expected))
        }
        row("schema 0", "S1", .schema(0))
        row("schema 2", "S1", .schema(2))
        row("id geode", "S2")
        row("id phase-garden", "S2")
        row("last entry removed", "S3 S4")
        row("first entry repeated at the end", "S3 S4 S5 S12")
        row("entry 19 in band 1", "S4")
        row("bands of entries 19 and 20 swapped", "S4")
        row("ids of entries 2 and 3 swapped", "S5")
        row("index of entry 50 off by one", "S5")
        row("first two crystals of entry 0 swapped", "S6:crystalCells")
        row("start of entry 0 set to its target", "S6:startSolved")
        row("flag set on entry 0", "S7 verify")
        row("flag set on entry 99", "S7 verify")
        row("a turn of 6 in the target of entry 0", "S8")
        row("target of entry 0 one turn off", "S8")
        row("last edit of entry 20 removed", "S9")
        row("first step of entry 20 reversed", "S9")
        row("moveCount of entry 20 plus 1", "S10")
        row("moveCount of entry 20 minus 1", "S10")
        row("budget of entry 5 below its 2 moves", "S11 verify")
        row("budget of entry 80 below its 6 moves", "S11 verify")
        row("entry 40's geode at another start in place of entry 41", "S12")
        row("a turned copy of gl-041 in place of gl-042", "S12")
        row("one digit of the digest", "S13", .digest)
        row("budgets of entries 2 and 3 changed, digest kept", "S13", .digest)
        row("the {} bootstrap file", "document")
        row("seed in upper case", "seed")
        row("edit of kind tilt in entry 20", "edit")
        row("idea sparkle on entry 0", "idea")
        row("another contrast reason in entry 0", "contrast")
        row("an edit and its inverse added to entry 80", "verify")
        row("authored flag of entry 2 flipped", "authored")
        row("note of entry 0 removed", "tags")
        return rows
    }()

    /// `edit` as a stored row.
    static func row(_ edit: Edit) -> GeodeTree {
        switch edit {
        case let .turnRing(ring, step):
            return .object(["kind": .string("ring"), "ring": .int(ring), "step": .int(step)])
        case let .turnCut(step):
            return .object(["kind": .string("cut"), "ring": .int(-1), "step": .int(step)])
        case let .shiftCut(step):
            return .object(["kind": .string("shift"), "ring": .int(-1), "step": .int(step)])
        }
    }

    /// `old` holding `level` instead of its own: the level is solved here, and target, moves, budget (moves + 3, the
    /// slack of band index 2), contrast and work come from that solve. The other fields stay.
    static func replaced(_ old: GeodeTree, by level: Level) throws -> GeodeTree {
        guard case .solved(let found) = try GeodeLocksmithSolver.solve(level) else {
            Issue.record("the replacement is not solved")
            return old
        }
        #expect(found.solutionCount == 1)
        let whole: Level = try copy(level, budget: found.moves.count + 3)
        let contrast: GeodeLocksmithContrast = try #require(found.contrast)
        var moves: [GeodeTree] = []
        for edit in found.moves { moves.append(row(edit)) }
        var entry: GeodeTree = old
        entry["level"] = try JSONDecoder().decode(GeodeTree.self, from: whole.canonicalData())
        entry["target"] = .string(found.target.line)
        entry["moves"] = .array(moves)
        entry["moveCount"] = .int(moves.count)
        entry["work"] = .int(found.work)
        entry["contrast"] = .object(["move": row(contrast.move), "reason": .string(contrast.reason.canonicalText)])
        return entry
    }

    /// gl-041 under the id gl-042: with its cut shifted by one step at the start, or turned by two sixth-turns.
    static func copyOfEntry40(turned: Bool) throws -> Level {
        let level: Level = try catalog().entries[40].level
        let start: State = level.startState
        if !turned {
            let shifted: State = State(turns: start.turns, cutNormal: start.cutNormal, cutOffset: start.cutOffset + 1)
            return try copy(level, id: "gl-042", start: shifted)
        }
        var crystals: [HexCell] = []
        for cell in level.crystals { crystals.append(image(cell, times: 2, mirrored: false)) }
        var target: [HexCell] = []
        for cell in level.target { target.append(image(cell, times: 2, mirrored: false)) }
        let tilted: State = State(turns: start.turns, cutNormal: (start.cutNormal + 2) % 6, cutOffset: start.cutOffset)
        return try copy(level, id: "gl-042", crystals: crystals, start: tilted, target: target)
    }

    /// `tree` after the one edit of tamper `number` (27 aside), its digest rebuilt from the edited tree except in 25
    /// and 26.
    static func tampered(_ number: Int, _ tree: GeodeTree) throws -> GeodeTree {
        var root: GeodeTree = tree
        var rows: [GeodeTree] = try #require(tree["entries"]).items
        try #require(rows.count == 100)
        switch number {
        case 1: root["schema"] = .int(0)
        case 2: root["schema"] = .int(2)
        case 3: root["id"] = .string("geode")
        case 4: root["id"] = .string("phase-garden")
        case 5: rows.removeLast()
        case 6: rows.append(rows[0])
        case 7: rows[19]["band"] = .int(1)
        case 8:
            rows[19]["band"] = .int(1)
            rows[20]["band"] = .int(0)
        case 9:
            rows[2]["level"]?["id"] = .string("gl-004")
            rows[3]["level"]?["id"] = .string("gl-003")
        case 10: rows[50]["index"] = .int(51)
        case 11:
            for key in ["crystalQ", "crystalR"] {
                var values: [GeodeTree] = rows[0]["level"]?[key]?.items ?? []
                try #require(values.count >= 2)
                values.swapAt(0, 1)
                rows[0]["level"]?[key] = .array(values)
            }
        case 12:
            rows[0]["level"]?["turns"] = .array([.int(2), .int(0)])
            rows[0]["level"]?["cutNormal"] = .int(5)
            rows[0]["level"]?["cutOffset"] = .int(0)
        case 13: rows[0]["level"]?["certifiedImpossible"] = .bool(true)
        case 14: rows[99]["level"]?["certifiedImpossible"] = .bool(true)
        case 15: rows[0]["target"] = .string("26/5/0")
        case 16: rows[0]["target"] = .string("21/5/0")
        case 17:
            rows[20]["moves"]?.items.removeLast()
            rows[20]["moveCount"] = .int(2)
        case 18: rows[20]["moves"]?.items[0]["step"] = .int(-1)
        case 19: rows[20]["moveCount"] = .int(4)
        case 20: rows[20]["moveCount"] = .int(2)
        case 21: rows[5]["level"]?["budget"] = .int(1)
        case 22: rows[80]["level"]?["budget"] = .int(5)
        case 23: rows[41] = try replaced(rows[41], by: try copyOfEntry40(turned: false))
        case 24: rows[41] = try replaced(rows[41], by: try copyOfEntry40(turned: true))
        case 25: break
        case 26:
            rows[2]["level"]?["budget"] = .int(6)
            rows[3]["level"]?["budget"] = .int(6)
        case 28: root["seed"] = .string("00008D2EA7AFD36B")
        case 29: rows[20]["moves"]?.items[0]["kind"] = .string("tilt")
        case 30: rows[0]["idea"] = .string("sparkle")
        case 31: rows[0]["contrast"]?["reason"] = .string("missing:-2.1")
        case 32:
            rows[80]["moves"]?.items.append(row(.turnRing(ring: 0, step: 1)))
            rows[80]["moves"]?.items.append(row(.turnRing(ring: 0, step: -1)))
            rows[80]["moveCount"] = .int(8)
        case 33: rows[2]["authored"] = .bool(true)
        case 34: rows[0]["note"] = nil
        default: Issue.record("no tamper \(number)")
        }
        root["entries"] = .array(rows)
        if number == 26 { return root }
        var digest: String = try treeDigest(root)
        if number == 25 { digest = (digest.hasPrefix("0") ? "1" : "0") + String(digest.dropFirst()) }
        root["digest"] = .string(digest)
        return root
    }

    /// The digest of a tree from the tree alone: its id, then per entry the SHA-256 of the level object's canonical
    /// bytes, the stored moveCount and the stored target text.
    static func treeDigest(_ tree: GeodeTree) throws -> String {
        var text: String = (tree["id"]?.text ?? "") + "\n"
        for entry in tree["entries"]?.items ?? [] {
            let bytes: Data = try CanonicalJSON.data(entry["level"] ?? .null)
            text += StableHash.sha256Hex(Array(bytes)) + " \(entry["moveCount"]?.integer ?? -1) "
            text += (entry["target"]?.text ?? "") + "\n"
        }
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// The steps of the contract that `tree` fails, in its order, judged here and not by the decoder. Entries equal to
    /// those of `base` (nil: none) at the same position are taken as good from S6 on, since the untouched tree is
    /// judged whole by ``untouchedTreeFailsNoStep()``.
    static func failingSteps(_ tree: GeodeTree, base: GeodeTree?) throws -> [String] {
        var failed: [String] = []
        let rows: [GeodeTree] = tree["entries"]?.items ?? []
        let old: [GeodeTree] = base?["entries"]?.items ?? []
        if tree["schema"] != .int(1) { failed.append("S1") }
        if tree["seed"] != .string("00008d2ea7afd36b") { failed.append("seed") }
        if tree["id"] != .string("geode-locksmith") { failed.append("S2") }
        if rows.count != 100 { failed.append("S3") }
        var bandSizes: [Int] = [Int](repeating: 0, count: 5)
        var bandsFit: Bool = true
        var placesFit: Bool = true
        for position in 0..<rows.count {
            let band: Int = rows[position]["band"]?.integer ?? -1
            if (0..<5).contains(band) { bandSizes[band] += 1 }
            if band != position / 20 { bandsFit = false }
            let digits: String = String(position + 1)
            let id: String = "gl-" + String(repeating: "0", count: max(0, 3 - digits.count)) + digits
            if rows[position]["index"] != .int(position) || rows[position]["level"]?["id"] != .string(id) {
                placesFit = false
            }
        }
        if !bandsFit || bandSizes != [20, 20, 20, 20, 20] { failed.append("S4") }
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
                if let level = try level(rows[position]).0,
                   let target = strictState(rows[position]["target"]?.text ?? "", level: level) {
                    keys = [plainKey(level, target: target), try keyFingerprint(level)]
                }
            }
            for key in keys where !seen.insert(key).inserted { repeated = true }
        }
        if repeated { failed.append("S12") }
        if tree["digest"] != .string(try treeDigest(tree)) { failed.append("S13") }
        var unique: [String] = []
        for step in failed where !unique.contains(step) { unique.append(step) }
        return unique
    }

    /// The level of a stored entry through its own decoder, or nil and the refusal's code.
    static func level(_ row: GeodeTree) throws -> (Level?, String) {
        let bytes: Data = try CanonicalJSON.data(row["level"] ?? .null)
        do {
            return (try Level.decode(bytes), "")
        } catch {
            return (nil, error.code.rawValue)
        }
    }

    /// The state of a target text read by hand: R digits 0 … 5, "/", a normal 0 … 5, "/", an offset −R … R in plain
    /// writing, the locked rings at their stored turns; nil otherwise.
    static func strictState(_ text: String, level: Level) -> State? {
        let parts: [String] = text.split(separator: "/", omittingEmptySubsequences: false).map { String($0) }
        guard parts.count == 3, parts[0].count == level.rings else { return nil }
        let digits: [String] = ["0", "1", "2", "3", "4", "5"]
        var turns: [Int] = []
        for character in parts[0] {
            guard let turn = digits.firstIndex(of: String(character)) else { return nil }
            turns.append(turn)
        }
        guard let normal = digits.firstIndex(of: parts[1]) else { return nil }
        for ring in level.locked where turns[ring] != level.turns[ring] { return nil }
        for offset in -level.rings...level.rings where String(offset) == parts[2] {
            return State(turns: turns, cutNormal: normal, cutOffset: offset)
        }
        return nil
    }

    /// The edits of stored rows; nil when one is no edit: an unknown kind, a cut or shift with a ring other than −1, or
    /// a step other than 1 and −1.
    static func edits(_ rows: [GeodeTree]) -> [Edit]? {
        var result: [Edit] = []
        for row in rows {
            let ring: Int = row["ring"]?.integer ?? -9
            guard let step = row["step"]?.integer, step == 1 || step == -1 else { return nil }
            switch row["kind"]?.text {
            case "ring" where ring >= 0: result.append(.turnRing(ring: ring, step: step))
            case "cut" where ring == -1: result.append(.turnCut(step: step))
            case "shift" where ring == -1: result.append(.shiftCut(step: step))
            default: return nil
            }
        }
        return result
    }

    /// The steps from S6 that one entry fails, S12 and S13 aside. A level that does not decode, a target that is no
    /// opening board and a row that is no edit end the list, since later steps have no meaning then; "verify" is judged
    /// only for edits that reach the target.
    static func entrySteps(_ row: GeodeTree, position: Int) throws -> [String] {
        let decoded: (Level?, String) = try level(row)
        guard let level = decoded.0 else { return ["S6:" + decoded.1] }
        var failed: [String] = []
        if level.certifiedImpossible { failed.append("S7") }
        guard let target = strictState(row["target"]?.text ?? "", level: level),
              Plain.judgeText(level, target) == "solved" else { return failed + ["S8"] }
        guard let edits = edits(row["moves"]?.items ?? []) else { return failed + ["edit"] }
        let puzzle: GeodeLocksmithPuzzle = GeodeLocksmithPuzzle(level: level)
        let reaches: Bool = PuzzleReplay.replayed(puzzle, moves: edits, from: level.startState) == target
        if !reaches { failed.append("S9") }
        if row["moveCount"] != .int(edits.count) { failed.append("S10") }
        if level.budget < edits.count { failed.append("S11") }
        let authored: Bool = position % 20 < 2
        if let tag = row["idea"], Idea(rawValue: tag.text ?? "") == nil { failed.append("idea") }
        var contrast: String = ""
        if let move = row["contrast"]?["move"], let edit = Self.edits([move]) {
            contrast = editsText(edit) + " " + (row["contrast"]?["reason"]?.text ?? "")
        }
        if contrast != contrastText(level, target: target) { failed.append("contrast") }
        let witness: GeodeLocksmithWitness = GeodeLocksmithWitness(
            target: target, moves: edits, changedEntries: edits.count, solutionCount: 1, work: 0, contrast: nil,
            certificate: nil, contradictsFlag: false)
        if reaches && !GeodeLocksmithReplay.verify(level, witness: witness) { failed.append("verify") }
        if row["authored"] != .bool(authored) { failed.append("authored") }
        if (row["idea"] != nil) != authored || (row["note"] != nil) != authored { failed.append("tags") }
        return failed
    }

    /// The untouched tree fails no step, all 100 entries judged, its digest is the catalog's, and its bytes decode.
    @Test func untouchedTreeFailsNoStep() throws {
        let tree: GeodeTree = try Self.storedTree.get()
        #expect(try Self.failingSteps(tree, base: nil) == [])
        #expect(try Self.treeDigest(tree) == Self.catalog().digest)
        let bytes: Data = try CanonicalJSON.data(tree)
        #expect(Self.refusal { _ = try Curriculum.decode(bytes) } == nil)
    }

    /// The table has the contract's 34 rows: S1 … S13 twice each as numbers 1 … 26, then each further refusal once.
    @Test func tamperTableReachesEveryStep() throws {
        try #require(Self.tampers.count == 34)
        for index in 0..<26 {
            #expect(Self.tampers[index].step == "S\(index / 2 + 1)", "\(Self.tampers[index].testDescription)")
        }
        var further: [String] = []
        for index in 26..<34 { further.append(Self.tampers[index].step) }
        #expect(further == ["document", "seed", "edit", "idea", "contrast", "verify", "authored", "tags"])
        for index in 0..<34 {
            let row: GeodeTamper = Self.tampers[index]
            #expect(row.number == index + 1)
            let special: Bool = [1, 2, 25, 26].contains(row.number)
            #expect((row.expected == .resource) != special, "\(row.testDescription)")
        }
    }

    /// US5-AC3, SC-R03G2503-007: each tampered copy fails exactly the steps of its row, the intended one first, and
    /// `decode` refuses it with the row's error.
    @Test(arguments: GeodeLocksmithCurriculumTests.tampers)
    func tamperedResourceIsRefused(tamper: GeodeTamper) throws {
        let bytes: Data = try Curriculum.resourceBytes()
        var copy: Data = Data("{}\n".utf8)
        var failing: [String] = ["document"]
        if tamper.number != 27 {
            let base: GeodeTree = try Self.storedTree.get()
            let tree: GeodeTree = try Self.tampered(tamper.number, base)
            copy = try CanonicalJSON.data(tree)
            failing = try Self.failingSteps(tree, base: base)
        }
        #expect(copy != bytes, "the tamper changes nothing")
        #expect(failing == tamper.fails, "fails \(failing)")
        let found: Failure? = Self.refusal { _ = try Curriculum.decode(copy) }
        #expect(found == tamper.expected, "\(String(describing: found))")
        #expect(found?.reasonCode == Self.reasonCode)
        print("PROBE tamper \(tamper.number) \(tamper.step) fails \(failing.joined(separator: " ")) refused "
              + (found.map { "\($0)" } ?? "nothing"))
    }

    /// The document is read before the entries: no JSON, no schema and a missing field are `resource`; another schema
    /// is named even when every other field is missing; the earlier step wins.
    @Test func documentFieldsAreCheckedFirst() throws {
        for text in ["", "[]", "{}", "{\"schema\":\"1\"}", "{\"schema\":1}"] {
            #expect(Self.refusal { _ = try Curriculum.decode(Data(text.utf8)) } == .resource, "\(text)")
        }
        #expect(Self.refusal { _ = try Curriculum.decode(Data("{\"schema\":7}".utf8)) } == .schema(7))
        var tree: GeodeTree = try Self.storedTree.get()
        try #require(tree["rejections"] != nil && tree["entries"]?.items.count == 100)
        tree["rejections"] = nil
        var bytes: Data = try CanonicalJSON.data(tree)
        #expect(Self.refusal { _ = try Curriculum.decode(bytes) } == .resource)
        tree = try Self.storedTree.get()
        tree["id"] = .string("geode")
        tree["digest"] = .string(String(repeating: "0", count: 64))
        bytes = try CanonicalJSON.data(tree)
        #expect(Self.refusal { _ = try Curriculum.decode(bytes) } == .resource)
        tree["schema"] = .int(2)
        bytes = try CanonicalJSON.data(tree)
        #expect(Self.refusal { _ = try Curriculum.decode(bytes) } == .schema(2))
    }

    /// Target texts and edit rows that only a strict reader refuses: a sign, a leading zero, a missing part; a cut row
    /// with a ring, a ring row outside the level, a step of 2.
    @Test func looseTargetAndEditTextsAreRefused() throws {
        let base: GeodeTree = try Self.storedTree.get()
        try #require(base["entries"]?.items.count == 100)
        for text in ["20/5/+0", "20/5/-0", "20/5/00", "20/05/0", "20/5", "20/5/0/", "20/5/3", "2/5/0", "200/5/0", ""] {
            var tree: GeodeTree = base
            tree["entries"]?.items[0]["target"] = .string(text)
            tree["digest"] = .string(try Self.treeDigest(tree))
            let bytes: Data = try CanonicalJSON.data(tree)
            #expect(Self.refusal { _ = try Curriculum.decode(bytes) } == .resource, "target \(text)")
        }
        let edits: [(String, Int, Int)] = [("cut", 0, -1), ("shift", 0, 1), ("ring", 2, -1), ("ring", -1, -1),
                                           ("ring", 0, -2), ("ring", 0, 0)]
        for (kind, ring, step) in edits {
            var tree: GeodeTree = base
            tree["entries"]?.items[0]["moves"]?.items[0] = .object(["kind": .string(kind), "ring": .int(ring),
                                                                    "step": .int(step)])
            tree["digest"] = .string(try Self.treeDigest(tree))
            let bytes: Data = try CanonicalJSON.data(tree)
            #expect(Self.refusal { _ = try Curriculum.decode(bytes) } == .resource, "edit \(kind) \(ring) \(step)")
        }
    }
}
