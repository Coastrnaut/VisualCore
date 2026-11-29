// CrystalQuarryWitness — feature 532 (R02-G24-02) T-R02G2402-006 (FR-R02G2402-004; SC-R02G2402-003; clarification
// Q5), on the rule kernel of feature 531 (R02-G24-01), modelled on `ErosionPainterWitness` (feature 522). The solver
// witness of one generated level: the manifest number, the level's stored form, the actions (the plan's selects,
// splits and lifts, then `commit`), the 16-hex state digest of the plan, the selected plane and the actions spent
// after every action, the play fingerprints after `begin`, after `dismissTutorial` (when the level has a tutorial)
// and after each action, the terminal commit report (the truth metric: the reachable exposed seam count, the targets
// exposed of all, the chunk grid and the stable chunk adjacency of the seeds, the pieces, the supported pieces and the
// support graph, the energy spent and left, the outcome), the counterexample (the depth one below the plan, the number
// of plans the solver judged at exactly that depth, none winning, and the nearest miss: its loss, its plan and its
// first failure, also in words), the difficulty and the candidates skipped. The stored form is JSON with sorted keys,
// pretty-printed, with one trailing newline. `verify()` rebuilds every part: the chunk grid and the chunk adjacency
// are recomputed from the level's seeds, the actions are replayed on a fresh `CrystalQuarryPlay`, the level is
// re-derived as candidate `skipped` of its manifest entry, whose solver plan must be exactly the stored actions; the
// counterexample and the difficulty come from that plan. Decoding re-checks the level under
// `CrystalQuarryLevel.decode`'s rules and then verifies. Integers only; no clock, no random source.
import Foundation
import VisualCoreMath

/// The proof that no plan reachable with one planning action fewer than a witness plan wins (clarification Q5).
///
/// The solver judges every plan at a depth smaller than the witness plan, depth by depth, and none won. For a plan of
/// length `p ≥ 1`, ``depth`` is `p − 1`, ``plans`` is the number of plans judged at exactly that depth
/// (`countsByDepth[p − 1]`; depth 0 is the start, 1 plan), ``nearestMiss`` is the smallest loss among all the plans
/// judged at smaller depths, ``plan`` is that nearest miss and ``failure`` its first failure.
public struct CrystalQuarryCounterexample: Sendable, Hashable, Codable {
    /// The depth one below the plan: the planning actions of the deepest plans refuted.
    public let depth: Int
    /// The plans the solver judged at exactly ``depth``, none winning.
    public let plans: Int
    /// The smallest loss (``CrystalQuarrySolver/loss(_:_:)``) among the plans judged below the witness plan.
    public let nearestMiss: Int
    /// The plan of ``nearestMiss``.
    public let plan: CrystalQuarryPlan
    /// Why ``plan`` fails: the judge's first failure.
    public let failure: CrystalQuarryFailure
    /// ``failure`` in words (``CrystalQuarryLevel/failureDescription(_:)``).
    public let failureWords: String

    /// A counterexample of the given values, unchecked.
    public init(depth: Int, plans: Int, nearestMiss: Int, plan: CrystalQuarryPlan, failure: CrystalQuarryFailure,
                failureWords: String) {
        self.depth = depth
        self.plans = plans
        self.nearestMiss = nearestMiss
        self.plan = plan
        self.failure = failure
        self.failureWords = failureWords
    }

    /// The counterexample of `solution` on `level`, or nil when the solution has no planning action, its counts do
    /// not cover every depth below the plan or its nearest miss has no failure.
    public init?(level: CrystalQuarryLevel, solution: CrystalQuarrySolution) {
        let length: Int = solution.length
        guard length >= 1, solution.countsByDepth.count == length,
              let failure = solution.nearestMissFailure else { return nil }
        self.init(depth: length - 1, plans: solution.countsByDepth[length - 1], nearestMiss: solution.nearestMissLoss,
                  plan: solution.nearestMiss, failure: failure, failureWords: level.failureDescription(failure))
    }
}

/// The terminal commit report of a witness: the winning commit, in stored form (the truth metric).
public struct CrystalQuarryWitnessReport: Sendable, Hashable, Codable {
    /// The reachable exposed seam count: the seams with both nodes exposed after the commit.
    public let exposedSeams: Int
    /// The target nodes exposed after the commit.
    public let targetsExposed: Int
    /// The target nodes of the level.
    public let targets: Int
    /// The chunk grid of the level's seeds: one string per row, one chunk code per column (``chunkCode(_:)``).
    public let chunks: [String]
    /// The stable chunk adjacency of the seeds: pairs [a, b] of chunk indices with a < b sharing an edge, ascending
    /// by (a, b).
    public let chunkAdjacency: [[Int]]
    /// The pieces after the plan's splits, lifted ones included.
    public let pieces: Int
    /// The supported remaining pieces.
    public let supported: Int
    /// The edge adjacency of the remaining pieces: pairs [a, b] of piece names with a < b, ascending by (a, b).
    public let supportGraph: [[CrystalQuarryCell]]
    /// The energy the splits spent.
    public let energySpent: Int
    /// The energy left after the commit.
    public let energyLeft: Int
    /// The outcome: "won", or the failure's code for a report that does not win.
    public let outcome: String

    /// A report of the given values, unchecked.
    public init(exposedSeams: Int, targetsExposed: Int, targets: Int, chunks: [String], chunkAdjacency: [[Int]],
                pieces: Int, supported: Int, supportGraph: [[CrystalQuarryCell]], energySpent: Int, energyLeft: Int,
                outcome: String) {
        self.exposedSeams = exposedSeams
        self.targetsExposed = targetsExposed
        self.targets = targets
        self.chunks = chunks
        self.chunkAdjacency = chunkAdjacency
        self.pieces = pieces
        self.supported = supported
        self.supportGraph = supportGraph
        self.energySpent = energySpent
        self.energyLeft = energyLeft
        self.outcome = outcome
    }

    /// The stored form of `report` on `level`: the exposed seams counted, the targets exposed of all, the report's
    /// chunk grid as code rows with its chunk adjacency, the pieces and supported pieces counted, the support graph,
    /// the energy spent and left, "won" or the failure's code (the per-cell pieces and the steps are not stored).
    public init(level: CrystalQuarryLevel, report: CrystalQuarryReport) {
        let exposed: Set<Int> = Set(report.exposedNodes)
        var targets: Int = 0
        var targetsExposed: Int = 0
        for index in 0..<level.nodes.count where level.nodes[index].kind == .target {
            targets += 1
            if exposed.contains(index) { targetsExposed += 1 }
        }
        self.init(exposedSeams: report.exposedSeams.count, targetsExposed: targetsExposed, targets: targets,
                  chunks: Self.chunkRows(report.chunks), chunkAdjacency: Self.chunkAdjacency(report.chunks),
                  pieces: report.pieceNames.count, supported: report.supported.count,
                  supportGraph: report.supportGraph, energySpent: report.energySpent, energyLeft: report.energyLeft,
                  outcome: report.failure?.code ?? "won")
    }

    /// The one-character code of chunk `index`: "0" … "9", then "a" … "z" (seed counts stay at most 12); "?" outside.
    public static func chunkCode(_ index: Int) -> String {
        let codes: [Character] = Array("0123456789abcdefghijklmnopqrstuvwxyz")
        guard index >= 0, index < codes.count else { return "?" }
        return String(codes[index])
    }

    /// The code rows of a chunk grid ([row][column]): one string per row, one ``chunkCode(_:)`` per column.
    public static func chunkRows(_ chunks: [[Int]]) -> [String] {
        var rows: [String] = []
        for line in chunks {
            var text: String = ""
            for chunk in line { text += chunkCode(chunk) }
            rows.append(text)
        }
        return rows
    }

    /// The edge adjacency of a chunk grid ([row][column]): pairs [a, b] of distinct chunk indices with a < b holding
    /// edge-neighbouring cells, ascending by (a, b).
    public static func chunkAdjacency(_ chunks: [[Int]]) -> [[Int]] {
        var pairs: Set<[Int]> = []
        for row in 0..<chunks.count {
            for column in 0..<chunks[row].count {
                let here: Int = chunks[row][column]
                var others: [Int] = []
                if column + 1 < chunks[row].count { others.append(chunks[row][column + 1]) }
                if row + 1 < chunks.count && column < chunks[row + 1].count { others.append(chunks[row + 1][column]) }
                for other in others where other != here { pairs.insert(here < other ? [here, other] : [other, here]) }
            }
        }
        return pairs.sorted { x, y in x[0] != y[0] ? x[0] < y[0] : x[1] < y[1] }
    }
}

/// The replayable proof that a generated Crystal Quarry level is won by its solver's plan within the budget and that
/// no plan reachable with one planning action fewer wins (clarification Q5).
public struct CrystalQuarryWitness: Sendable, Equatable, Codable {
    /// The stored-form schema.
    public static let schema: Int = 1

    /// The manifest number of the level, 1 … 100.
    public let number: Int
    /// The level, stored in its own fingerprinted form.
    public let level: CrystalQuarryLevel
    /// The witness actions: the plan's selects, splits and lifts, then `commit`.
    public let actions: [CrystalQuarryAction]
    /// The state digest (``digest(plan:selected:spent:)``) of the play after every action, in order.
    public let digests: [String]
    /// The play fingerprints after `begin`, after `dismissTutorial` when the level has a tutorial, and after each
    /// action.
    public let fingerprints: [String]
    /// The terminal commit report of the play after the `commit`.
    public let report: CrystalQuarryWitnessReport
    /// The proof that one planning action fewer cannot win.
    public let counterexample: CrystalQuarryCounterexample
    /// The level's difficulty, from the solver's actual work.
    public let difficulty: CrystalQuarryDifficulty
    /// The candidates the generator skipped before this level.
    public let skipped: Int

    /// A witness of the given values, unchecked (``verify()`` and ``decode(_:)`` check).
    init(number: Int, level: CrystalQuarryLevel, actions: [CrystalQuarryAction], digests: [String],
         fingerprints: [String], report: CrystalQuarryWitnessReport, counterexample: CrystalQuarryCounterexample,
         difficulty: CrystalQuarryDifficulty, skipped: Int) {
        self.number = number
        self.level = level
        self.actions = actions
        self.digests = digests
        self.fingerprints = fingerprints
        self.report = report
        self.counterexample = counterexample
        self.difficulty = difficulty
        self.skipped = skipped
    }

    /// The witness of a generated level, built by replaying its plan and the commit on a fresh play.
    ///
    /// The generator certifies that the plan wins through the play and that the solution carries its proof, so a
    /// generated level always yields a witness; anything else is a programming error.
    public init(generated: CrystalQuarryGeneratedLevel) {
        let replayed: Replay = Self.replay(generated.level, actions: generated.solution.actions)
        guard case .played(let play, let fingerprints, let digests) = replayed, play.stage == .won else {
            preconditionFailure("a generated Crystal Quarry level always replays to a win")
        }
        guard let counterexample = CrystalQuarryCounterexample(level: generated.level,
                                                               solution: generated.solution) else {
            preconditionFailure("a generated Crystal Quarry solution always carries its counterexample")
        }
        self.init(number: generated.entry.number, level: generated.level, actions: generated.solution.actions,
                  digests: digests, fingerprints: fingerprints,
                  report: CrystalQuarryWitnessReport(level: generated.level, report: play.report),
                  counterexample: counterexample, difficulty: generated.difficulty, skipped: generated.skipped)
    }

    /// The canonical text of a play state:
    /// `splits=[c,r,d,o],…;lifts=[c,r],…;selected=[d,o];spent=s` (splits in plan order, lifts ascending, plane
    /// directions as their raw numbers). Example: `splits=[2,1,0,2];lifts=[0,0];selected=[0,2];spent=2`.
    public static func canonicalText(plan: CrystalQuarryPlan, selected: CrystalQuarryPlane, spent: Int) -> String {
        "splits=" + CrystalQuarryPlay.splits(plan.splits) + ";lifts=" + CrystalQuarryPlay.cells(plan.lifts)
            + ";selected=[" + String(selected.direction.rawValue) + "," + String(selected.offset) + "];spent="
            + String(spent)
    }

    /// The state digest: the first 16 lowercase hex characters of `StableHash.sha256Hex` over the UTF-8 bytes of
    /// ``canonicalText(plan:selected:spent:)``.
    public static func digest(plan: CrystalQuarryPlan, selected: CrystalQuarryPlane, spent: Int) -> String {
        let text: String = canonicalText(plan: plan, selected: selected, spent: spent)
        return String(StableHash.sha256Hex(Array(text.utf8)).prefix(16))
    }

    /// The stored form: JSON with sorted keys, pretty-printed, without escaped slashes, followed by one newline.
    public func encoded() -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .prettyPrinted, .withoutEscapingSlashes]
        do {
            var data: Data = try encoder.encode(self)
            data.append(0x0A)
            return data
        } catch {
            preconditionFailure("a Crystal Quarry witness of checked values always encodes: \(error)")
        }
    }

    /// Decodes a stored witness and verifies it (``verify()``).
    ///
    /// - Throws: `.malformed("unreadable")` for damaged JSON, missing keys or values of the wrong type;
    ///   `.newerSchema(s)` for a schema above ``schema``; `.malformed("schema s")` for a schema below 1;
    ///   `.malformed("level")` for a level the level rules refuse (an edited field breaks its fingerprint); any
    ///   `.witness(part)` that ``verify()`` names, `.witness("chunks")` for chunks that no longer match the seeds
    ///   among them.
    public static func decode(_ data: Data) throws(CrystalQuarryError) -> CrystalQuarryWitness {
        struct Probe: Decodable { let schema: Int }
        let probe: Probe
        do { probe = try JSONDecoder().decode(Probe.self, from: data) } catch { throw .malformed("unreadable") }
        guard probe.schema <= schema else { throw .newerSchema(probe.schema) }
        guard probe.schema >= 1 else { throw .malformed("schema \(probe.schema)") }
        let stored: CrystalQuarryWitness
        do {
            stored = try JSONDecoder().decode(CrystalQuarryWitness.self, from: data)
        } catch is LevelRefusal {
            throw .malformed("level")
        } catch {
            throw .malformed("unreadable")
        }
        try stored.verify()
        return stored
    }

    /// Rebuilds every part of the witness and compares it with the stored one: the chunk grid and the chunk adjacency
    /// are recomputed from the level's seeds, the actions are replayed on a fresh play from `begin` (and
    /// `dismissTutorial` when the level has a tutorial), the level is re-derived as candidate ``skipped`` of manifest
    /// entry ``number`` and its solver plan, counterexample and difficulty are recomputed.
    ///
    /// - Throws: `.witness(part)` for the first part that does not hold, in this order: `"number"` (no manifest entry,
    ///   or a level id that is not `crystal-quarry-NNN`), `"skipped"` (outside 0 … candidate bound − 1), `"actions"`
    ///   (no split or lift, more splits and lifts than the budget, an action other than a select, split or lift before
    ///   the end, or actions that do not end with exactly one `commit`), `"chunks"` (a chunk grid or chunk adjacency
    ///   other than the seeds give), `"replay <reason code>"` (a refused event or action) or `"replay not won"`,
    ///   `"digests"`, `"fingerprints"`, `"report"`, `"candidate"` (the level is not candidate ``skipped`` of its
    ///   entry), `"solution"` (the solver's plan is not these actions), `"counterexample"` (another depth, count,
    ///   nearest miss, plan or failure, or a nearest miss that wins or fails otherwise) and `"difficulty"`.
    public func verify() throws(CrystalQuarryError) {
        let entries: [CrystalQuarryManifestEntry] = CrystalQuarryManifest.entries
        guard number >= 1, number <= entries.count,
              level.id == CrystalQuarryGenerator.id(number) else { throw .witness("number") }
        guard skipped >= 0, skipped < CrystalQuarryGenerator.candidateBound else { throw .witness("skipped") }
        guard actions.count >= 2, actions.last == .commit else { throw .witness("actions") }
        var planning: Int = 0
        for action in actions.dropLast() {
            switch action {
            case .split, .lift: planning += 1
            case .select: break
            case .rotate, .unsplit, .unlift, .commit: throw .witness("actions")
            }
        }
        guard planning >= 1, planning <= level.budget else { throw .witness("actions") }
        let grid: [[Int]] = CrystalQuarryRock.chunks(level)
        guard report.chunks == CrystalQuarryWitnessReport.chunkRows(grid),
              report.chunkAdjacency == CrystalQuarryWitnessReport.chunkAdjacency(grid) else {
            throw .witness("chunks")
        }
        let play: CrystalQuarryPlay
        let replayedFingerprints: [String]
        let replayedDigests: [String]
        switch Self.replay(level, actions: actions) {
        case .refused(let error):
            throw .witness("replay " + error.reasonCode)
        case .played(let p, let f, let d):
            play = p
            replayedFingerprints = f
            replayedDigests = d
        }
        guard play.stage == .won else { throw .witness("replay not won") }
        guard replayedDigests == digests else { throw .witness("digests") }
        guard replayedFingerprints == fingerprints else { throw .witness("fingerprints") }
        guard CrystalQuarryWitnessReport(level: level, report: play.report) == report else {
            throw .witness("report")
        }
        let entry: CrystalQuarryManifestEntry = entries[number - 1]
        guard entry.number == number,
              case .success(let regenerated) = CrystalQuarryGenerator.attempt(entry, index: skipped, previous: nil),
              regenerated.level == level else { throw .witness("candidate") }
        guard regenerated.solution.actions == actions else { throw .witness("solution") }
        guard let rebuilt = CrystalQuarryCounterexample(level: level, solution: regenerated.solution),
              rebuilt == counterexample else { throw .witness("counterexample") }
        let miss: CrystalQuarryReport = CrystalQuarryRock.report(level, plan: rebuilt.plan)
        guard !miss.wins, miss.failure == rebuilt.failure,
              CrystalQuarrySolver.loss(level, miss) == rebuilt.nearestMiss else { throw .witness("counterexample") }
        guard CrystalQuarryDifficulty(level: level, solution: regenerated.solution) == difficulty,
              regenerated.difficulty == difficulty else { throw .witness("difficulty") }
    }

    /// The outcome of a replay: the play with its fingerprints and digests, or the refusal that stopped it.
    enum Replay {
        /// Every event and action was accepted.
        case played(play: CrystalQuarryPlay, fingerprints: [String], digests: [String])
        /// A stage event or an action was refused with `error`.
        case refused(CrystalQuarryError)
    }

    /// A play of `level` after `begin` (and `dismissTutorial` when the play shows a tutorial) and `actions`, each
    /// applied with the current fingerprint: the fingerprint after `begin`, after `dismissTutorial` and after each
    /// action, and the state digest after each action; or the refusal of a stage event or an action.
    static func replay(_ level: CrystalQuarryLevel, actions: [CrystalQuarryAction]) -> Replay {
        var play = CrystalQuarryPlay(level: level)
        var fingerprints: [String] = []
        var digests: [String] = []
        do {
            try play.handle(.begin)
            fingerprints.append(play.fingerprint)
            if play.stage == .tutorial {
                try play.handle(.dismissTutorial)
                fingerprints.append(play.fingerprint)
            }
            for action in actions {
                try play.apply(action, expecting: play.fingerprint)
                fingerprints.append(play.fingerprint)
                digests.append(digest(plan: play.plan, selected: play.selected, spent: play.actionsSpent))
            }
        } catch {
            return .refused(error)
        }
        return .played(play: play, fingerprints: fingerprints, digests: digests)
    }

    /// The error a stored level that the level rules refuse raises while decoding.
    private struct LevelRefusal: Error {}

    private enum CodingKeys: String, CodingKey {
        case schema, number, level, actions, digests, fingerprints, report, counterexample, difficulty, skipped
    }

    /// Decodes the stored fields without verifying them (the level is re-checked by its own rules); ``decode(_:)``
    /// decodes and verifies.
    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let schema: Int = try c.decode(Int.self, forKey: .schema)
        guard (1...Self.schema).contains(schema) else {
            throw DecodingError.dataCorruptedError(forKey: .schema, in: c, debugDescription: "schema \(schema)")
        }
        number = try c.decode(Int.self, forKey: .number)
        guard c.contains(.level) else {
            let context = DecodingError.Context(codingPath: c.codingPath, debugDescription: "level")
            throw DecodingError.keyNotFound(CodingKeys.level, context)
        }
        do { level = try c.decode(CrystalQuarryLevel.self, forKey: .level) } catch { throw LevelRefusal() }
        actions = try c.decode([CrystalQuarryAction].self, forKey: .actions)
        digests = try c.decode([String].self, forKey: .digests)
        fingerprints = try c.decode([String].self, forKey: .fingerprints)
        report = try c.decode(CrystalQuarryWitnessReport.self, forKey: .report)
        counterexample = try c.decode(CrystalQuarryCounterexample.self, forKey: .counterexample)
        difficulty = try c.decode(CrystalQuarryDifficulty.self, forKey: .difficulty)
        skipped = try c.decode(Int.self, forKey: .skipped)
    }

    /// Encodes the stored form with ``schema``.
    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(Self.schema, forKey: .schema)
        try c.encode(number, forKey: .number)
        try c.encode(level, forKey: .level)
        try c.encode(actions, forKey: .actions)
        try c.encode(digests, forKey: .digests)
        try c.encode(fingerprints, forKey: .fingerprints)
        try c.encode(report, forKey: .report)
        try c.encode(counterexample, forKey: .counterexample)
        try c.encode(difficulty, forKey: .difficulty)
        try c.encode(skipped, forKey: .skipped)
    }
}
