// ErosionPainterWitness — feature 522 (R02-G23-02) T-R02G2302-006 (FR-R02G2302-004; SC-R02G2302-003; clarification
// Q5; research R6), on the rule kernel of feature 521 (R02-G23-01), modelled on `MyceliumArchitectWitness` (feature
// 512). The solver witness of one generated level: the manifest number, the level's stored form, the actions (the
// solver's plan, then `run`), the 16-hex state digest of the arrangement and the actions spent after every action, the
// play fingerprints after `begin`, after `dismissTutorial` (when the level has a tutorial) and after each action, the
// terminal erosion report (the truth metric: the material ledger — ground, reserve, exported, total —, the outlet
// drainage graph of the final heights with each outlet's catchment and the pooled cells, the canyon depths against
// their targets, the ridge heights against their guards, the basin water, the epochs run and the outcome), the
// counterexample (the depth one below the plan, the number of arrangements the solver judged at exactly that depth,
// none winning, and the nearest miss: its loss, its arrangement and its failure, also in words), the difficulty and
// the candidates skipped. The stored form is JSON with sorted keys, pretty-printed, with one trailing newline.
// `verify()` rebuilds every part: the stored ledger must balance against the level's material total, the actions are
// replayed on a fresh `ErosionPainterPlay`, the level is re-derived as candidate `skipped` of its manifest entry, whose
// solver plan must be exactly the stored actions; the counterexample and the difficulty come from that plan. Decoding
// re-checks the level under `ErosionPainterLevel.decode`'s rules and then verifies. Integers only; no clock, no random
// source.
import Foundation
import VisualCoreMath

/// The proof that no arrangement reachable with one action fewer than a witness plan wins (clarification Q5).
///
/// The solver judges every arrangement at a depth smaller than the plan, depth by depth, and none won. For a plan
/// of length `p ≥ 1`, ``depth`` is `p − 1`, ``arrangements`` is the number of arrangements judged at exactly that depth
/// (`countsByDepth[p − 1]`; depth 0 is the start, 1 arrangement), ``nearestMiss`` is the smallest loss among all the
/// arrangements judged at smaller depths, ``arrangement`` is that nearest miss and ``failure`` its first failure.
public struct ErosionPainterCounterexample: Sendable, Hashable, Codable {
    /// The depth one below the plan: the arrangement actions of the deepest arrangements refuted.
    public let depth: Int
    /// The arrangements the solver judged at exactly ``depth``, none winning.
    public let arrangements: Int
    /// The smallest loss (``ErosionPainterSolver/loss(_:_:)``) among the arrangements judged below the plan.
    public let nearestMiss: Int
    /// The arrangement of ``nearestMiss``.
    public let arrangement: ErosionPainterArrangement
    /// Why ``arrangement`` fails: the judge's first failure.
    public let failure: ErosionPainterFailure
    /// ``failure`` in words (``ErosionPainterLevel/failureDescription(_:)``).
    public let failureWords: String

    /// A counterexample of the given values, unchecked.
    public init(depth: Int, arrangements: Int, nearestMiss: Int, arrangement: ErosionPainterArrangement,
                failure: ErosionPainterFailure, failureWords: String) {
        self.depth = depth
        self.arrangements = arrangements
        self.nearestMiss = nearestMiss
        self.arrangement = arrangement
        self.failure = failure
        self.failureWords = failureWords
    }

    /// The counterexample of `solution` on `level`, or nil when the solution has no plan, its counts do not cover
    /// every depth below the plan or its nearest miss has no failure.
    public init?(level: ErosionPainterLevel, solution: ErosionPainterSolution) {
        let length: Int = solution.actions.count - 1
        guard length >= 1, solution.countsByDepth.count == length,
              let failure = solution.nearestMissFailure else { return nil }
        self.init(depth: length - 1, arrangements: solution.countsByDepth[length - 1],
                  nearestMiss: solution.nearestMissLoss, arrangement: solution.nearestMiss, failure: failure,
                  failureWords: level.failureDescription(failure))
    }
}

/// The terminal erosion report of a witness: the winning run after the `run`, in stored form (the truth metric).
public struct ErosionPainterWitnessReport: Sendable, Hashable, Codable {
    /// The material ledger after the last epoch run, with its total.
    public struct Ledger: Sendable, Hashable, Codable {
        /// Σ final heights.
        public let ground: Int
        /// The reserve left by the arrangement's edits.
        public let reserve: Int
        /// The ground that left the land at the outlets, summed over the epochs run.
        public let exported: Int
        /// ground + reserve + exported as stored; it must equal the level's Σ start heights + reserve.
        public let total: Int

        /// A ledger of the given values, unchecked.
        public init(ground: Int, reserve: Int, exported: Int, total: Int) {
            self.ground = ground
            self.reserve = reserve
            self.exported = exported
            self.total = total
        }

        /// The stored form of `ledger`, its total included.
        public init(_ ledger: ErosionPainterLedger) {
            self.init(ground: ledger.ground, reserve: ledger.reserve, exported: ledger.exported, total: ledger.total)
        }

        /// Whether the ledger balances on `level`: ground + reserve + exported = total = the level's material total
        /// (``ErosionPainterLevel/materialTotal``).
        public func balances(on level: ErosionPainterLevel) -> Bool {
            ground + reserve + exported == total && total == level.materialTotal
        }
    }

    /// One canyon cell on the final heights against its target.
    public struct Canyon: Sendable, Hashable, Codable {
        /// The canyon cell's index in the level, from 0.
        public let index: Int
        /// The canyon cell.
        public let cell: ErosionPainterCell
        /// Its drain on the final heights (``ErosionPainterWitnessReport/drainCode(_:)``).
        public let drain: String
        /// Its target drain, the code of `toward(target)`.
        public let targetDrain: String
        /// Its height after the last epoch.
        public let finalHeight: Int
        /// Its target height.
        public let targetHeight: Int

        /// A canyon entry of the given values, unchecked.
        public init(index: Int, cell: ErosionPainterCell, drain: String, targetDrain: String, finalHeight: Int,
                    targetHeight: Int) {
            self.index = index
            self.cell = cell
            self.drain = drain
            self.targetDrain = targetDrain
            self.finalHeight = finalHeight
            self.targetHeight = targetHeight
        }
    }

    /// One protected ridge on the final heights against its guard.
    public struct Ridge: Sendable, Hashable, Codable {
        /// The ridge cell.
        public let cell: ErosionPainterCell
        /// Its height after the last epoch.
        public let finalHeight: Int
        /// The height it must keep.
        public let guardHeight: Int

        /// A ridge entry of the given values, unchecked.
        public init(cell: ErosionPainterCell, finalHeight: Int, guardHeight: Int) {
            self.cell = cell
            self.finalHeight = finalHeight
            self.guardHeight = guardHeight
        }
    }

    /// The material ledger after the last epoch run.
    public let ledger: Ledger
    /// The outlet drainage graph of the final heights: one string per row, one code per column
    /// (``drainCode(_:)``).
    public let drains: [String]
    /// Per outlet, in its numbered order, the cells whose water reaches it along the final drains, the outlet included.
    public let catchments: [Int]
    /// The cells whose water ends in a pit along the final drains; catchments + pooled = the board cells.
    public let pooled: Int
    /// Each canyon cell, by index.
    public let canyon: [Canyon]
    /// Each protected ridge, in ascending (row, column).
    public let ridges: [Ridge]
    /// The flow into flood basin pits at the last epoch run.
    public let basinWater: Int
    /// The epochs run.
    public let epochsRun: Int
    /// The outcome: "won", or the failure's code for a report that does not win.
    public let outcome: String

    /// A report of the given values, unchecked.
    public init(ledger: Ledger, drains: [String], catchments: [Int], pooled: Int, canyon: [Canyon], ridges: [Ridge],
                basinWater: Int, epochsRun: Int, outcome: String) {
        self.ledger = ledger
        self.drains = drains
        self.catchments = catchments
        self.pooled = pooled
        self.canyon = canyon
        self.ridges = ridges
        self.basinWater = basinWater
        self.epochsRun = epochsRun
        self.outcome = outcome
    }

    /// The stored form of `report` on `level`: the ledger with its total; the final drains as code rows with the
    /// outlet catchments and the pooled cells; per canyon cell its final drain and height against the target; per
    /// ridge its final height against the guard; the basin water; the epochs run; "won" or the failure's code (the
    /// epochs' grids and the start heights are not stored).
    public init(level: ErosionPainterLevel, report: ErosionPainterReport) {
        var rows: [String] = []
        for line in report.finalDrains {
            var text: String = ""
            for drain in line { text += Self.drainCode(drain) }
            rows.append(text)
        }
        let graph = Self.catchments(report.finalDrains, outlets: level.outlets.count)
        var canyon: [Canyon] = []
        for (index, target) in level.canyon.enumerated() {
            let row: Int = target.cell.row
            let column: Int = target.cell.column
            let drain: String = Self.drainCode(report.finalDrains[row][column])
            canyon.append(Canyon(index: index, cell: target.cell, drain: drain,
                                 targetDrain: Self.drainCode(.toward(target.drain)),
                                 finalHeight: report.finalHeights[row][column], targetHeight: target.targetHeight))
        }
        var ridges: [Ridge] = []
        for ridge in level.ridges {
            ridges.append(Ridge(cell: ridge.cell, finalHeight: report.finalHeights[ridge.cell.row][ridge.cell.column],
                                guardHeight: ridge.guardHeight))
        }
        self.init(ledger: Ledger(report.ledger), drains: rows, catchments: graph.catchments, pooled: graph.pooled,
                  canyon: canyon, ridges: ridges, basinWater: report.basinWater, epochsRun: report.epochs.count,
                  outcome: report.failure?.code ?? "won")
    }

    /// The one-character code of a drain, consistent with ``ErosionPainterDrain``: "N", "E", "S" or "W" for
    /// `toward(direction)`, the 0-based outlet index "0" … "2" for `outlet(index)` and "." for `pit`.
    public static func drainCode(_ drain: ErosionPainterDrain) -> String {
        switch drain {
        case .toward(.north): "N"
        case .toward(.east): "E"
        case .toward(.south): "S"
        case .toward(.west): "W"
        case .outlet(let index): String(index)
        case .pit: "."
        }
    }

    /// Follows every cell's drain on `drains` ([row][column]) to its end: the cells ending at each of the `outlets`
    /// outlets (by index) and the cells ending in a pit. A path is at most the board's cell count long (drains on
    /// heights only fall); a longer one is counted as pooled.
    public static func catchments(_ drains: [[ErosionPainterDrain]],
                                  outlets: Int) -> (catchments: [Int], pooled: Int) {
        var counts: [Int] = Array(repeating: 0, count: outlets)
        var pooled: Int = 0
        var cellCount: Int = 0
        for line in drains { cellCount += line.count }
        for row in drains.indices {
            for column in drains[row].indices {
                var cell = ErosionPainterCell(column: column, row: row)
                var steps: Int = 0
                var end: Int?
                while steps <= cellCount {
                    guard cell.row >= 0, cell.row < drains.count, cell.column >= 0,
                          cell.column < drains[cell.row].count else { break }
                    let drain: ErosionPainterDrain = drains[cell.row][cell.column]
                    if case .outlet(let index) = drain {
                        if index >= 0 && index < outlets { end = index }
                        break
                    }
                    guard case .toward(let direction) = drain else { break }
                    cell = cell.moved(direction)
                    steps += 1
                }
                if let end { counts[end] += 1 } else { pooled += 1 }
            }
        }
        return (counts, pooled)
    }
}

/// The replayable proof that a generated Erosion Painter level is won by its solver's plan within the budget and that
/// no arrangement reachable with one action fewer wins (clarification Q5).
public struct ErosionPainterWitness: Sendable, Equatable, Codable {
    /// The stored-form schema.
    public static let schema: Int = 1

    /// The manifest number of the level, 1 … 100.
    public let number: Int
    /// The level, stored in its own fingerprinted form.
    public let level: ErosionPainterLevel
    /// The witness actions: the plan's raise, lower, spillway and rain actions, then `run`.
    public let actions: [ErosionPainterAction]
    /// The state digest (``digest(arrangement:spent:)``) of the play after every action, in order.
    public let digests: [String]
    /// The play fingerprints after `begin`, after `dismissTutorial` when the level has a tutorial, and after each
    /// action.
    public let fingerprints: [String]
    /// The terminal erosion report of the play after the `run`.
    public let report: ErosionPainterWitnessReport
    /// The proof that one action fewer cannot win.
    public let counterexample: ErosionPainterCounterexample
    /// The level's difficulty, from the solver's actual work.
    public let difficulty: ErosionPainterDifficulty
    /// The candidates the generator skipped before this level.
    public let skipped: Int

    /// A witness of the given values, unchecked (``verify()`` and ``decode(_:)`` check).
    init(number: Int, level: ErosionPainterLevel, actions: [ErosionPainterAction], digests: [String],
         fingerprints: [String], report: ErosionPainterWitnessReport, counterexample: ErosionPainterCounterexample,
         difficulty: ErosionPainterDifficulty, skipped: Int) {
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

    /// The witness of a generated level, built by replaying its plan and the run on a fresh play.
    ///
    /// The generator certifies that the plan wins through the play and that the solution carries its proof, so a
    /// generated level always yields a witness; anything else is a programming error.
    public init(generated: ErosionPainterGeneratedLevel) {
        let replayed: Replay = Self.replay(generated.level, actions: generated.solution.actions)
        guard case .played(let play, let fingerprints, let digests) = replayed, play.stage == .won else {
            preconditionFailure("a generated Erosion Painter level always replays to a win")
        }
        guard let counterexample = ErosionPainterCounterexample(level: generated.level,
                                                                solution: generated.solution) else {
            preconditionFailure("a generated Erosion Painter solution always carries its counterexample")
        }
        self.init(number: generated.entry.number, level: generated.level, actions: generated.solution.actions,
                  digests: digests, fingerprints: fingerprints,
                  report: ErosionPainterWitnessReport(level: generated.level, report: play.report),
                  counterexample: counterexample, difficulty: generated.difficulty, skipped: generated.skipped)
    }

    /// The canonical text of a play state: `edits=[c,r,d],…;clouds=[c,r],…;spent=s` (edits and placed clouds in the
    /// arrangement's sorted order). Example: `edits=[3,4,1];clouds=;spent=1`.
    public static func canonicalText(arrangement: ErosionPainterArrangement, spent: Int) -> String {
        "edits=" + ErosionPainterPlay.edits(arrangement.edits) + ";clouds="
            + ErosionPainterPlay.cells(arrangement.clouds) + ";spent=" + String(spent)
    }

    /// The state digest: the first 16 lowercase hex characters of `StableHash.sha256Hex` over the UTF-8 bytes of
    /// ``canonicalText(arrangement:spent:)``.
    public static func digest(arrangement: ErosionPainterArrangement, spent: Int) -> String {
        String(StableHash.sha256Hex(Array(canonicalText(arrangement: arrangement, spent: spent).utf8)).prefix(16))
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
            preconditionFailure("an Erosion Painter witness of checked values always encodes: \(error)")
        }
    }

    /// Decodes a stored witness and verifies it (``verify()``).
    ///
    /// - Throws: `.malformed("unreadable")` for damaged JSON, missing keys or values of the wrong type;
    ///   `.newerSchema(s)` for a schema above ``schema``; `.malformed("schema s")` for a schema below 1;
    ///   `.malformed("level")` for a level the level rules refuse (an edited field breaks its fingerprint); any
    ///   `.witness(part)` that ``verify()`` names, `.witness("ledger")` for a ledger that does not balance among them.
    public static func decode(_ data: Data) throws(ErosionPainterError) -> ErosionPainterWitness {
        struct Probe: Decodable { let schema: Int }
        let probe: Probe
        do { probe = try JSONDecoder().decode(Probe.self, from: data) } catch { throw .malformed("unreadable") }
        guard probe.schema <= schema else { throw .newerSchema(probe.schema) }
        guard probe.schema >= 1 else { throw .malformed("schema \(probe.schema)") }
        let stored: ErosionPainterWitness
        do {
            stored = try JSONDecoder().decode(ErosionPainterWitness.self, from: data)
        } catch is LevelRefusal {
            throw .malformed("level")
        } catch {
            throw .malformed("unreadable")
        }
        try stored.verify()
        return stored
    }

    /// Rebuilds every part of the witness and compares it with the stored one: the stored ledger is balanced against
    /// the level, the actions are replayed on a fresh play from `begin` (and `dismissTutorial` when the level has a
    /// tutorial), the level is re-derived as candidate ``skipped`` of manifest entry ``number`` and its solver plan,
    /// counterexample and difficulty are recomputed.
    ///
    /// - Throws: `.witness(part)` for the first part that does not hold, in this order: `"number"` (no manifest entry,
    ///   or a level id that is not `erosion-painter-NNN`), `"skipped"` (outside 0 … candidate bound − 1), `"actions"`
    ///   (no arrangement action, more than the budget, an action that is not a raise, lower, spillway or rain, or
    ///   actions that do not end with exactly one `run`), `"ledger"` (ground + reserve + exported is not the stored
    ///   total, or the total is not the level's Σ start heights + reserve), `"replay <reason code>"` (a refused event
    ///   or action) or `"replay not won"`, `"digests"`, `"fingerprints"`, `"report"`, `"candidate"` (the level is not
    ///   candidate ``skipped`` of its entry), `"solution"` (the solver's plan is not these actions), `"counterexample"`
    ///   (another depth, count, nearest miss, arrangement or failure, or a nearest miss that wins) and `"difficulty"`.
    public func verify() throws(ErosionPainterError) {
        let entries: [ErosionPainterManifestEntry] = ErosionPainterManifest.entries
        guard number >= 1, number <= entries.count,
              level.id == String(format: "erosion-painter-%03d", number) else { throw .witness("number") }
        guard skipped >= 0, skipped < ErosionPainterGenerator.candidateBound else { throw .witness("skipped") }
        guard actions.count >= 2, actions.last == .run, actions.count - 1 <= level.budget else {
            throw .witness("actions")
        }
        for action in actions.dropLast() where !Self.isShaped(action) { throw .witness("actions") }
        guard report.ledger.balances(on: level) else { throw .witness("ledger") }
        let play: ErosionPainterPlay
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
        guard ErosionPainterWitnessReport(level: level, report: play.report) == report else {
            throw .witness("report")
        }
        let entry: ErosionPainterManifestEntry = entries[number - 1]
        guard entry.number == number,
              let regenerated = ErosionPainterGenerator.candidate(entry, index: skipped, previous: nil),
              regenerated.level == level else { throw .witness("candidate") }
        guard regenerated.solution.actions == actions else { throw .witness("solution") }
        guard let rebuilt = ErosionPainterCounterexample(level: level, solution: regenerated.solution),
              rebuilt == counterexample,
              !ErosionPainterErosion.report(level, arrangement: rebuilt.arrangement).wins else {
            throw .witness("counterexample")
        }
        guard ErosionPainterDifficulty(level: level, solution: regenerated.solution) == difficulty,
              regenerated.difficulty == difficulty else { throw .witness("difficulty") }
    }

    /// The outcome of a replay: the play with its fingerprints and digests, or the refusal that stopped it.
    enum Replay {
        /// Every event and action was accepted.
        case played(play: ErosionPainterPlay, fingerprints: [String], digests: [String])
        /// A stage event or an action was refused with `error`.
        case refused(ErosionPainterError)
    }

    /// A play of `level` after `begin` (and `dismissTutorial` when the play shows a tutorial) and `actions`, each
    /// applied with the current fingerprint: the fingerprint after `begin`, after `dismissTutorial` and after each
    /// action, and the state digest after each action; or the refusal of a stage event or an action.
    static func replay(_ level: ErosionPainterLevel, actions: [ErosionPainterAction]) -> Replay {
        var play = ErosionPainterPlay(level: level)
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
                digests.append(digest(arrangement: play.arrangement, spent: play.actionsSpent))
            }
        } catch {
            return .refused(error)
        }
        return .played(play: play, fingerprints: fingerprints, digests: digests)
    }

    /// Whether `action` is an arrangement action of the witness shape: a raise, a lower, a spillway or a rain (a
    /// minimal plan from the start never clears a cloud or runs early).
    static func isShaped(_ action: ErosionPainterAction) -> Bool {
        switch action {
        case .raise, .lower, .spillway, .rain: true
        case .clearRain, .run: false
        }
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
        do { level = try c.decode(ErosionPainterLevel.self, forKey: .level) } catch { throw LevelRefusal() }
        actions = try c.decode([ErosionPainterAction].self, forKey: .actions)
        digests = try c.decode([String].self, forKey: .digests)
        fingerprints = try c.decode([String].self, forKey: .fingerprints)
        report = try c.decode(ErosionPainterWitnessReport.self, forKey: .report)
        counterexample = try c.decode(ErosionPainterCounterexample.self, forKey: .counterexample)
        difficulty = try c.decode(ErosionPainterDifficulty.self, forKey: .difficulty)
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
