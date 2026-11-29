// StarlightSurveyorsWitness — feature 542 (R02-G25-02) T-R02G2502-006 (agent B) (FR-R02G2502-004, 008;
// SC-R02G2502-003, 005; clarification Q5; research R7), on the rule kernel of feature 541 (R02-G25-01), modelled on
// `CrystalQuarryWitness` (feature 532). The solver witness of one generated level: the manifest number, the level's
// stored form, the actions (the plan's turns, zooms and locks, then `commit`), the 16-hex state digest of
// `pose=[x,y,z,q];locks=[x,y,z,q],…;spent=s` after every action, the play fingerprints after `begin`, after
// `dismissTutorial` (when the level has a tutorial) and after each action, the terminal commit report (per locked
// checkpoint its pose and per pair the star, the lens, the camera coordinates, u, v, the reprojection residual and the
// aperture intersection error as reduced fractions; the outcome), the counterexample (the depth one below the plan,
// the states settled there and at each smaller depth, none winning, and the nearest miss: its loss, its moves and its
// failure, also in words), the difficulty and the candidates skipped. The stored form is JSON with sorted keys,
// pretty-printed, with one trailing newline. `verify()` rebuilds every part: the actions are replayed on a fresh
// `StarlightSurveyorsPlay`, the level is re-derived as candidate `skipped` of its manifest entry, whose solver plan
// must be exactly the stored actions; the counterexample and the difficulty come from that plan, and the nearest miss
// is replayed through the puzzle contract and judged again. Decoding re-checks the level under
// `StarlightSurveyorsLevel.decode`'s rules and then verifies. Integers and exact fractions only; no clock, no random
// source.
import Foundation
import VisualCoreMath

/// The proof that no plan with one turn or zoom fewer than a witness plan wins (clarification Q3, Q5).
///
/// The solver settles every state reachable below the witness length, depth by depth, and none has every checkpoint
/// locked. For a plan of length `p ≥ 1` (turns and zooms), ``depth`` is `p − 1`, ``states`` is the number of states
/// settled at exactly that depth (`countsByDepth[p − 1]`), ``countsByDepth`` the states settled at each depth below
/// `p` (depth 0 holds the start and the locks it allows), ``nearestMiss`` the smallest loss among them, ``moves`` the
/// moves that reach it and ``failure`` the kernel's first failure with its pose locked for its next checkpoint.
public struct StarlightSurveyorsCounterexample: Sendable, Hashable, Codable {
    /// The depth one below the plan: the turns and zooms of the deepest states refuted.
    public let depth: Int
    /// The states the solver settled at exactly ``depth``, none winning.
    public let states: Int
    /// The states the solver settled at each depth below the plan, from depth 0; none winning.
    public let countsByDepth: [Int]
    /// The smallest loss (``StarlightSurveyorsSolver/loss(_:locked:pose:)``) among the states settled below the plan.
    public let nearestMiss: StarlightSurveyorsLoss
    /// The moves (turns, zooms and locks) from the start to ``nearestMiss``.
    public let moves: [StarlightSurveyorsMove]
    /// Why ``moves`` fails: the kernel's first failure with the reached pose locked for the next checkpoint.
    public let failure: StarlightSurveyorsFailure
    /// ``failure`` in words (``StarlightSurveyorsLevel/failureDescription(_:)``).
    public let failureWords: String

    /// A counterexample of the given values, unchecked.
    public init(depth: Int, states: Int, countsByDepth: [Int], nearestMiss: StarlightSurveyorsLoss,
                moves: [StarlightSurveyorsMove], failure: StarlightSurveyorsFailure, failureWords: String) {
        self.depth = depth
        self.states = states
        self.countsByDepth = countsByDepth
        self.nearestMiss = nearestMiss
        self.moves = moves
        self.failure = failure
        self.failureWords = failureWords
    }

    /// The counterexample of `solution` on `level`, or nil when the solution has no turn or zoom, its counts do not
    /// hold exactly one entry per depth below the plan, or its nearest miss has no failure.
    public init?(level: StarlightSurveyorsLevel, solution: StarlightSurveyorsSolution) {
        let length: Int = solution.length
        guard length >= 1, solution.countsByDepth.count == length,
              let failure = solution.nearestMissFailure else { return nil }
        self.init(depth: length - 1, states: solution.countsByDepth[length - 1], countsByDepth: solution.countsByDepth,
                  nearestMiss: solution.nearestMissLoss, moves: solution.nearestMiss, failure: failure,
                  failureWords: level.failureDescription(failure))
    }
}

/// One required pair of a locked checkpoint in a witness's terminal report, as reduced fractions.
public struct StarlightSurveyorsWitnessPair: Sendable, Hashable, Codable {
    /// The designated star's index (0-based).
    public let star: Int
    /// The lens index (0-based).
    public let lens: Int
    /// The star's camera coordinates [x, y, z] in whole units (z is the depth d).
    public let camera: [Int]
    /// The horizontal position u = q·c_x/(4d), reduced; nil when the star is not projected.
    public let u: StarlightSurveyorsFraction?
    /// The vertical position v = q·c_y/(4d), reduced; nil when the star is not projected.
    public let v: StarlightSurveyorsFraction?
    /// The reprojection residual N/(256·d)², reduced.
    public let residual: StarlightSurveyorsFraction
    /// The aperture intersection error max(0, N − (d·r)²)/(256·d)², reduced.
    public let error: StarlightSurveyorsFraction

    /// A pair of the given values, unchecked.
    public init(star: Int, lens: Int, camera: [Int], u: StarlightSurveyorsFraction?, v: StarlightSurveyorsFraction?,
                residual: StarlightSurveyorsFraction, error: StarlightSurveyorsFraction) {
        self.star = star
        self.lens = lens
        self.camera = camera
        self.u = u
        self.v = v
        self.residual = residual
        self.error = error
    }

    /// The stored form of the kernel's pair report.
    public init(report: StarlightSurveyorsPairReport) {
        self.init(star: report.star, lens: report.lens, camera: [report.camera.x, report.camera.y, report.camera.z],
                  u: report.u, v: report.v, residual: report.residual, error: report.error)
    }
}

/// One locked checkpoint in a witness's terminal report: its index, its locked pose and its pairs in level order.
public struct StarlightSurveyorsWitnessCheckpoint: Sendable, Hashable, Codable {
    /// The checkpoint index (0-based).
    public let checkpoint: Int
    /// The locked pose of the checkpoint.
    public let pose: StarlightSurveyorsPose
    /// The checkpoint's pairs, in level order.
    public let pairs: [StarlightSurveyorsWitnessPair]

    /// A checkpoint of the given values, unchecked.
    public init(checkpoint: Int, pose: StarlightSurveyorsPose, pairs: [StarlightSurveyorsWitnessPair]) {
        self.checkpoint = checkpoint
        self.pose = pose
        self.pairs = pairs
    }

    /// The stored form of the kernel's checkpoint report (its glare entries are not stored; a winning report has none).
    public init(report: StarlightSurveyorsCheckpointReport) {
        var pairs: [StarlightSurveyorsWitnessPair] = []
        for pair in report.pairs { pairs.append(StarlightSurveyorsWitnessPair(report: pair)) }
        self.init(checkpoint: report.checkpoint, pose: report.pose, pairs: pairs)
    }
}

/// The terminal commit report of a witness: every locked checkpoint and the outcome, in stored form.
public struct StarlightSurveyorsWitnessReport: Sendable, Hashable, Codable {
    /// The locked checkpoints in lock order.
    public let checkpoints: [StarlightSurveyorsWitnessCheckpoint]
    /// The outcome: "won", or the failure's code for a report that does not win.
    public let outcome: String

    /// A report of the given values, unchecked.
    public init(checkpoints: [StarlightSurveyorsWitnessCheckpoint], outcome: String) {
        self.checkpoints = checkpoints
        self.outcome = outcome
    }

    /// The stored form of the kernel's alignment report: its locked checkpoints and "won" or the failure's code (the
    /// preview and the glare entries are not stored).
    public init(report: StarlightSurveyorsReport) {
        var checkpoints: [StarlightSurveyorsWitnessCheckpoint] = []
        for checkpoint in report.checkpoints {
            checkpoints.append(StarlightSurveyorsWitnessCheckpoint(report: checkpoint))
        }
        self.init(checkpoints: checkpoints, outcome: report.failure?.code ?? "won")
    }
}

/// The replayable proof that a generated Starlight Surveyors level is won by its solver's plan within the budget and
/// that no plan with one turn or zoom fewer wins (clarification Q5).
public struct StarlightSurveyorsWitness: Sendable, Equatable, Codable {
    /// The stored-form schema.
    public static let schema: Int = 1

    /// The manifest number of the level, 1 … 100.
    public let number: Int
    /// The level, stored in its own fingerprinted form.
    public let level: StarlightSurveyorsLevel
    /// The witness actions: the plan's turns, zooms and locks, then `commit`.
    public let actions: [StarlightSurveyorsAction]
    /// The state digest (``digest(_:)``) of the play after every action, in order.
    public let digests: [String]
    /// The play fingerprints after `begin`, after `dismissTutorial` when the level has a tutorial, and after each
    /// action.
    public let fingerprints: [String]
    /// The terminal commit report of the play after the `commit`.
    public let report: StarlightSurveyorsWitnessReport
    /// The proof that one turn or zoom fewer cannot win.
    public let counterexample: StarlightSurveyorsCounterexample
    /// The level's difficulty, from the solver's actual work.
    public let difficulty: StarlightSurveyorsDifficulty
    /// The candidates the generator skipped before this level.
    public let skipped: Int

    /// A witness of the given values, unchecked (``verify()`` and ``decode(_:)`` check).
    init(number: Int, level: StarlightSurveyorsLevel, actions: [StarlightSurveyorsAction], digests: [String],
         fingerprints: [String], report: StarlightSurveyorsWitnessReport,
         counterexample: StarlightSurveyorsCounterexample, difficulty: StarlightSurveyorsDifficulty, skipped: Int) {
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
    public init(generated: StarlightSurveyorsGeneratedLevel) {
        let replayed: Replay = Self.replay(generated.level, actions: generated.solution.actions)
        guard case .played(let play, let fingerprints, let digests) = replayed, play.stage == .won else {
            preconditionFailure("a generated Starlight Surveyors level always replays to a win")
        }
        guard let counterexample = StarlightSurveyorsCounterexample(level: generated.level,
                                                                    solution: generated.solution) else {
            preconditionFailure("a generated Starlight Surveyors solution always carries its counterexample")
        }
        self.init(number: generated.entry.number, level: generated.level, actions: generated.solution.actions,
                  digests: digests, fingerprints: fingerprints,
                  report: StarlightSurveyorsWitnessReport(report: play.report), counterexample: counterexample,
                  difficulty: generated.difficulty, skipped: generated.skipped)
    }

    /// The canonical text of a position: `pose=[x,y,z,q];locks=[x,y,z,q],…;spent=s` (locks in lock order, feature
    /// 541's pose text). Example: `pose=[71,17,5,16];locks=[0,0,0,4],[3,-2,70,8];spent=11`.
    public static func canonicalText(_ position: StarlightSurveyorsPuzzle.Position) -> String {
        var locks: [String] = []
        for lock in position.locks { locks.append(StarlightSurveyorsPlay.poseText(lock)) }
        return "pose=" + StarlightSurveyorsPlay.poseText(position.pose) + ";locks=" + locks.joined(separator: ",")
            + ";spent=" + String(position.actionsSpent)
    }

    /// The state digest: the first 16 lowercase hex characters of `StableHash.sha256Hex` over the UTF-8 bytes of
    /// ``canonicalText(_:)``.
    public static func digest(_ position: StarlightSurveyorsPuzzle.Position) -> String {
        let text: String = canonicalText(position)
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
            preconditionFailure("a Starlight Surveyors witness of checked values always encodes: \(error)")
        }
    }

    /// Decodes a stored witness and verifies it (``verify()``).
    ///
    /// - Throws: `.malformed("unreadable")` for damaged JSON, missing keys or values of the wrong type;
    ///   `.newerSchema(s)` for a schema above ``schema``; `.malformed("schema s")` for a schema below 1;
    ///   `.malformed("level")` for a level the kernel refuses (an edited field breaks its fingerprint or a level
    ///   rule); any `.witness(part)` that ``verify()`` names.
    public static func decode(_ data: Data) throws(StarlightSurveyorsError) -> StarlightSurveyorsWitness {
        struct Probe: Decodable { let schema: Int }
        let probe: Probe
        do { probe = try JSONDecoder().decode(Probe.self, from: data) } catch { throw .malformed("unreadable") }
        guard probe.schema <= schema else { throw .newerSchema(probe.schema) }
        guard probe.schema >= 1 else { throw .malformed("schema \(probe.schema)") }
        let stored: StarlightSurveyorsWitness
        do {
            stored = try JSONDecoder().decode(StarlightSurveyorsWitness.self, from: data)
        } catch is LevelRefusal {
            throw .malformed("level")
        } catch {
            throw .malformed("unreadable")
        }
        try stored.verify()
        return stored
    }

    /// Rebuilds every part of the witness and compares it with the stored one: the actions are replayed on a fresh
    /// play from `begin` (and `dismissTutorial` when the level has a tutorial), the level is re-derived as candidate
    /// ``skipped`` of manifest entry ``number`` and its solver plan, counterexample and difficulty are recomputed, and
    /// the nearest miss is replayed through the puzzle contract and judged again.
    ///
    /// The candidate is re-derived by ``StarlightSurveyorsGenerator/generate(_:previous:)`` with no previous level;
    /// when that skips fewer candidates than stored (the neighbour rule against the previous level can only skip
    /// more), the level is looked up in the cached ``StarlightSurveyorsCatalog/levels()`` instead.
    ///
    /// - Throws: `.witness(part)` for the first part that does not hold, in this order: `"number"` (no manifest entry,
    ///   or a level id that is not `starlight-surveyors-NNN`), `"skipped"` (outside 0 … candidate bound − 1),
    ///   `"actions"` (no turn or zoom, more turns and zooms than the budget, a lock count other than the checkpoint
    ///   count, an unlock or a commit before the end, or actions that do not end with exactly one `commit`),
    ///   `"replay <reason code>"` (a refused event or action) or `"replay not won"`, `"digests"`, `"fingerprints"`,
    ///   `"report"`, `"candidate"` (the level is not candidate ``skipped`` of its entry), `"solution"` (the solver's
    ///   plan is not these actions), `"counterexample"` (another depth, count, nearest miss, moves or failure, or a
    ///   nearest miss that does not replay, wins, reaches the plan's length or fails otherwise) and `"difficulty"`.
    public func verify() throws(StarlightSurveyorsError) {
        let entries: [StarlightSurveyorsManifestEntry] = StarlightSurveyorsManifest.entries
        guard number >= 1, number <= entries.count, level.id == Self.levelID(number) else {
            throw .witness("number")
        }
        guard skipped >= 0, skipped < StarlightSurveyorsGenerator.candidateBound else { throw .witness("skipped") }
        try checkShape()
        let play: StarlightSurveyorsPlay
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
        guard StarlightSurveyorsWitnessReport(report: play.report) == report else { throw .witness("report") }
        let entry: StarlightSurveyorsManifestEntry = entries[number - 1]
        guard entry.number == number, let regenerated = Self.candidate(entry, skipped: skipped),
              regenerated.level == level else { throw .witness("candidate") }
        guard regenerated.solution.actions == actions else { throw .witness("solution") }
        guard let rebuilt = StarlightSurveyorsCounterexample(level: level, solution: regenerated.solution),
              rebuilt == counterexample else { throw .witness("counterexample") }
        guard Self.nearestMissHolds(rebuilt, level: level, length: regenerated.solution.length) else {
            throw .witness("counterexample")
        }
        guard StarlightSurveyorsDifficulty(level: level, solution: regenerated.solution) == difficulty,
              regenerated.difficulty == difficulty else { throw .witness("difficulty") }
    }

    /// Checks the shape of ``actions`` before any replay: turns, zooms and locks, then exactly one `commit`; at least
    /// one and at most the budget's turns and zooms; exactly one lock per checkpoint.
    ///
    /// - Throws: `.witness("actions")` when the shape does not hold.
    func checkShape() throws(StarlightSurveyorsError) {
        guard actions.count >= 2, actions.last == .commit else { throw .witness("actions") }
        var spending: Int = 0
        var locks: Int = 0
        for action in actions.dropLast() {
            switch action {
            case .turn, .zoom: spending += 1
            case .lock: locks += 1
            case .unlock, .commit: throw .witness("actions")
            }
        }
        guard spending >= 1, spending <= level.budget, locks == level.checkpoints.count else {
            throw .witness("actions")
        }
    }

    /// The id of manifest level `number`: `starlight-surveyors-NNN` (three digits).
    static func levelID(_ number: Int) -> String {
        let digits: String = String(number)
        let padding: String = String(repeating: "0", count: max(0, 3 - digits.count))
        return "starlight-surveyors-" + padding + digits
    }

    /// Candidate `skipped` of `entry`, or nil when it cannot be re-derived: the generator's level with no previous
    /// level when it skipped exactly `skipped` candidates; otherwise, when it skipped fewer (the neighbour rule
    /// against the previous level can only skip more), the cached catalog's level of `entry` when that one skipped
    /// exactly `skipped`.
    static func candidate(_ entry: StarlightSurveyorsManifestEntry,
                          skipped: Int) -> StarlightSurveyorsGeneratedLevel? {
        let alone: StarlightSurveyorsGeneratedLevel
        do { alone = try StarlightSurveyorsGenerator.generate(entry, previous: nil) } catch { return nil }
        if alone.skipped == skipped { return alone }
        guard alone.skipped < skipped else { return nil }
        let levels: [StarlightSurveyorsGeneratedLevel]
        do { levels = try StarlightSurveyorsCatalog.levels() } catch { return nil }
        guard entry.number >= 1, entry.number <= levels.count else { return nil }
        let listed: StarlightSurveyorsGeneratedLevel = levels[entry.number - 1]
        guard listed.entry == entry, listed.skipped == skipped else { return nil }
        return listed
    }

    /// Whether the nearest miss of `counterexample` holds on `level` for a plan of `length` turns and zooms: its
    /// moves replay through the puzzle contract from the start, use fewer turns and zooms than `length`, reach a
    /// state that is not solved, whose loss is the stored one, whose failure with its pose locked for the next
    /// checkpoint (`StarlightSurveyorsSky.report(level, pose:, locks: locks + [pose]).failure`) is the stored one, in
    /// the stored words; and the counts cover every depth below the plan with at least one state each.
    static func nearestMissHolds(_ counterexample: StarlightSurveyorsCounterexample, level: StarlightSurveyorsLevel,
                                 length: Int) -> Bool {
        guard counterexample.depth == length - 1, counterexample.countsByDepth.count == length,
              counterexample.states == counterexample.countsByDepth[length - 1] else { return false }
        for count in counterexample.countsByDepth where count < 1 { return false }
        let rules = StarlightSurveyorsPuzzle(level: level)
        var state: StarlightSurveyorsPuzzle.Position = rules.initialState
        var spending: Int = 0
        for move in counterexample.moves {
            guard let next = rules.apply(move, to: state) else { return false }
            if move != .lock { spending += 1 }
            state = next
        }
        guard spending < length, !rules.isSolved(state) else { return false }
        let locked: Int = state.locks.count
        guard locked < level.checkpoints.count,
              StarlightSurveyorsSolver.loss(level, locked: locked, pose: state.pose) == counterexample.nearestMiss
        else { return false }
        var locks: [StarlightSurveyorsPose] = state.locks
        locks.append(state.pose)
        let judged: StarlightSurveyorsReport = StarlightSurveyorsSky.report(level, pose: state.pose, locks: locks)
        guard let failure = judged.failure, failure == counterexample.failure else { return false }
        return level.failureDescription(failure) == counterexample.failureWords
    }

    /// The outcome of a replay: the play with its fingerprints and digests, or the refusal that stopped it.
    enum Replay {
        /// Every event and action was accepted.
        case played(play: StarlightSurveyorsPlay, fingerprints: [String], digests: [String])
        /// A stage event or an action was refused with `error`.
        case refused(StarlightSurveyorsError)
    }

    /// A play of `level` after `begin` (and `dismissTutorial` when the play shows a tutorial) and `actions`, each
    /// applied with the current fingerprint: the fingerprint after `begin`, after `dismissTutorial` and after each
    /// action, and the state digest after each action; or the refusal of a stage event or an action.
    static func replay(_ level: StarlightSurveyorsLevel, actions: [StarlightSurveyorsAction]) -> Replay {
        var play = StarlightSurveyorsPlay(level: level)
        var fingerprints: [String] = []
        var digests: [String] = []
        do throws(StarlightSurveyorsError) {
            try play.handle(.begin)
            fingerprints.append(play.fingerprint)
            if play.stage == .tutorial {
                try play.handle(.dismissTutorial)
                fingerprints.append(play.fingerprint)
            }
            for action in actions {
                try play.apply(action, expecting: play.fingerprint)
                fingerprints.append(play.fingerprint)
                let position = StarlightSurveyorsPuzzle.Position(pose: play.pose, locks: play.locks,
                                                                 actionsSpent: play.actionsSpent)
                digests.append(digest(position))
            }
        } catch {
            return .refused(error)
        }
        return .played(play: play, fingerprints: fingerprints, digests: digests)
    }

    /// The error a stored level that the kernel refuses raises while decoding.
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
        do { level = try c.decode(StarlightSurveyorsLevel.self, forKey: .level) } catch { throw LevelRefusal() }
        actions = try c.decode([StarlightSurveyorsAction].self, forKey: .actions)
        digests = try c.decode([String].self, forKey: .digests)
        fingerprints = try c.decode([String].self, forKey: .fingerprints)
        report = try c.decode(StarlightSurveyorsWitnessReport.self, forKey: .report)
        counterexample = try c.decode(StarlightSurveyorsCounterexample.self, forKey: .counterexample)
        difficulty = try c.decode(StarlightSurveyorsDifficulty.self, forKey: .difficulty)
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
