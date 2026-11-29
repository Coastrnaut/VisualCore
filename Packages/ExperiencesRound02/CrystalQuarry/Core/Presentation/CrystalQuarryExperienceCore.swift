// CrystalQuarryExperienceCore — feature 533 (R02-G24-03) T-R02G2403-002 (FR-R02G2403-003, 004, 005, 008, 009;
// SC-R02G2403-002, 004; clarifications Q3, Q4, Q5; research R11–R13; data-model.md; contracts/api.md). The adapter of
// the Crystal Quarry kernel to the shared experience contract. The core holds the level number, the kernel's
// `CrystalQuarryPlay` and the lift state; it never draws and reads no clock. The presenter asks for an immutable
// `CrystalQuarrySceneSnapshot` at its own presentation time (`snapshot(time:reduceMotion:)`, or `snapshotForRendering`
// at time 0), so the dashes, sparkle, dust and the rise can move while the state and its digest stay put (renderer
// purity). The snapshot carries the kernel's exact commit report of the current plan, so no drawn value decides a
// piece, a cost, a support or the verdict.
//
// The lift fraction f (research R11) is presentation state of the adapter, never in the digest, the snapshot payload
// or `==`: 0 while playing; after a commit smoothstep of (time − committedAt) / 0.5 s clamped to 0 … 1, where
// committedAt is set by the presenter's `noteShown(time:)` after it draws the first snapshot after the commit (so that
// snapshot has f = 0); 1 under Reduce Motion, after a restore of a committed play and in `snapshotForRendering` of a
// committed play (the settled frame the frame checks draw); 0 again after undo, `level.next`, reset and a restore of
// a playing trace. Every accepted action clears committedAt and the settled flag, so a commit redone after an undo
// rises again. Lives in `Core/Presentation/`, outside the kernel's source scans (research R2). Modelled on
// `ErosionPainterExperienceCore` as recorded at feature 523.
//
// Preparation: the certified level number `seed % 100 + 1` of `CrystalQuarryManifest`, certified once per process
// (lazily, one level at a time) directly from its certified candidate (`certifiedCandidates`, each R02-G24-02
// witness's `skipped`) through the generator's `attempt(_:index:previous:profile:)` with no previous level, the whole
// catalog (`CrystalQuarryCatalog.levels()`, once per process) only if that candidate no longer certifies; begun (and
// its tutorial dismissed) so the play is in stage `playing`. Seed 0 opens level 1.
//
// Actions (the engine refuses an undeclared control, a wrong value count, a non-finite or out-of-range value before the
// core sees it; called directly, the core refuses them itself with the same reasons):
//   plane.select [0…15]          selects the level's plane of that index (planes in ascending order); an index at or
//                                above the level's plane count is refused `r02-g24.plane` without touching the kernel;
//                                the selected plane again is the kernel's `r02-g24.action`;
//   plane.rotate                 the first plane of the next direction in the level's set (`r02-g24.action` with one
//                                direction);
//   cell.split [0…11, 0…9]       column and row, whole numbers (`r02-g24.not-whole` otherwise); splits the piece
//                                holding the cell along the selected plane (1 action); off the lattice, on a bedrock or
//                                lifted piece, repeated or with an empty side is `r02-g24.action`; no action left is
//                                `r02-g24.budget`;
//   plan.unsplit                 takes back the last split (no action spent or refunded); nothing to take back or a
//                                lifted piece in the divided piece is `r02-g24.action`;
//   cell.lift [0…11, 0…9]        marks the piece holding the cell for lifting (1 action); off the lattice, bedrock or
//                                already lifted is `r02-g24.action`; no action left is `r02-g24.budget`;
//   cell.unlift [0…11, 0…9]      takes back a lift (no action spent or refunded); a piece not lifted is
//                                `r02-g24.action`;
//   quarry.commit                the commit that ends the level (no action spent): `won` when the report wins, else
//                                `failed` with its failure;
//   play.undo, play.redo         the kernel's exact undo and redo (`r02-g24.action` when there is nothing to undo or
//                                redo; undo works in a failed play and returns it to playing; a won play is final);
//   level.next                   the next certified level with a fresh play (since feature 535 the next open level in
//                                campaign mode, `r02-g24.locked` when none; no wrap from 100 to 1).
// The declared ranges are column 0 … 11 and row 0 … 9 (`CrystalQuarryLevel.widths` and `heights` upper bounds − 1)
// and index 0 … 15 (`planeCounts` upper bound − 1), so the engine refuses only values outside them and the kernel's and
// the adapter's own codes stay observable. Outside stage `playing` the kernel refuses a planning action and the commit
// with `r02-g24.stage` (undo also works in `failed`). Every action is applied with the play's fingerprint as the
// expected one, so `r02-g24.stale` cannot arise. A kernel refusal (`CrystalQuarryError`) becomes
// `.rule(code: error.reasonCode)`. A refused action changes nothing, the lift state included.
//
// Digest ("r02-g24.crystal-quarry.v1" until feature 535, see below): the level number and the play's fingerprint (not
// its record history, so undo restores the earlier digest exactly); never the lift fraction, the quality tier or a
// time. Snapshot schema 1 (until feature 535): the JSON object `{"level", "records"}` with sorted keys; restoring
// replays the records on a fresh play of that level (`CrystalQuarryPlay.replay`) and throws
// `CrystalQuarryRestoreRefusal` for a damaged payload, a level number outside 1 … 100 or a trace the kernel refuses (a
// record of a newer schema or of another level's seed among them). An envelope of a newer schema is refused by the
// engine before the core sees it.
//
// Quality (research R13): three host tiers, best first as the contract requires (`qualityProfile` level 0 is the best
// and no budget may rise); `qualityTiers` is their count and the profile's level names are `CrystalQuarryTier.all`'s
// names (`level-0`, `level-1`, `level-2`). Host tier `t` draws `CrystalQuarryTier.of(t)`. Outcome: `won` or `failed`
// while the play is in that stage, else nil. Rules use integers only.
//
// Feature 534 (R02-G24-04) T-R02G2404-002 (FR-R02G2404-002, 004, 005, 006, 008, 014; SC-R02G2404-003, 006;
// clarifications Q2–Q4; research R6, R7, R9): the core also holds the presentation state of the gestures and the
// panel — the preview (``CrystalQuarryPreview``, computed by the kernel's own `apply` on a copy of the play), the
// inspected cell and the view orbit — never in the digest, the snapshot payload or `==`, and carried into
// `snapshot(time:reduceMotion:)` and `snapshotForRendering`. ``preview(_:)`` gives the kernel's judgement of a split
// with its select, or a lift or an unlift, without changing anything. The preview, the inspection and the orbit return
// to their defaults at an opening, at `level.next`, at `reset()` and at restore; every other accepted action clears the
// preview (its plan is gone), keeping the inspection and the orbit; a refused action changes nothing. The snapshot
// schema stays 1.
//
// Feature 535 (R02-G24-05) T-R02G2405-004 (FR-R02G2405-001, 004 … 007, 009, 010; SC-R02G2405-004 … 006;
// clarifications Q2, Q4, Q5): the core also holds the player's progress (`CrystalQuarryProgress`: won levels with the
// least actions spent and stars, the open frontier), the mode (campaign, practice with the budget raised to the
// kernel's maximum 24 on a copy of the level, daily) and the tutorial step (`CrystalQuarryTutorialStep`). No level is
// ever gated by payment: a locked level is one not yet unlocked (FR-R02G2405-006). New actions:
//   level.select [1…100]           an open level, fresh, in campaign mode (`r02-g24.locked` otherwise);
//   mode.daily [year, month, day]  the date's daily level ((days from 2026-01-01 × 3) mod 100 + 1), fresh
//                                  (`r02-g24.date` for an impossible date); a daily level still locked in the campaign
//                                  is playable and is not opened;
//   mode.practice                  the current level fresh with the budget raised to 24 (a copy of the level);
//   mode.campaign                  the current level fresh in campaign mode (the frontier when it is not open);
//   tutorial.dismiss               the tutorial ends for this opening (the play, the preview and the lift state kept).
// Non-whole values of the new controls are refused `r02-g24.not-whole`. Choosing a level or a mode starts a fresh play:
// the left level's records are dropped, the level's first plane selected, the lift fraction 0, the tutorial at its
// first step, and the preview, the inspection and the orbit at their defaults (as at an opening). `level.next` (above)
// moves to the next open level in campaign mode and is refused with `r02-g24.locked` when there is none (100 no longer
// wraps to 1). A win (the play reaching `won` on an accepted `quarry.commit` or redo) records
// `progress.record(level:actionsSpent:certified:mode:)` with the actions spent (`CrystalQuarryProgress.actionsSpent`:
// every accepted split and lift record, undone ones included) against the certified plan's length
// (`certifiedActionCount`, the certified witness's split and lift count: 2, 2, 3, 3 or 4 by band): campaign opens the
// next level, daily records the level's best result and stars and opens nothing, practice records nothing. The
// certified plan (`certifiedMoves`: the certified witness's puzzle moves, `solution.moves`, no select, no commit) feeds
// the hints (`hint(level:)`) and the stars. A fresh opening of level N (prepare, reset) has levels 1 … N open and no
// won levels. The tutorial starts at `CrystalQuarryTutorialStep.initial(level:)` at every opening (levels 1 … 3 in
// every mode) and is advanced after every accepted split, lift, commit and redo by
// `advanced(afterAction:actionsThisOpening:ended:)` (afterAction for a split or lift, the actions this opening counted
// as for the stars, ended when the play is won or failed — a redo only when it commits again); select, rotate,
// unsplit, unlift and undo never move it, never back. The lift fraction and its rules, the quality tier, the preview,
// the inspected cell and the orbit stay presentation. Digest "r02-g24.crystal-quarry.v2": level, play fingerprint,
// progress and mode (never the tutorial step or the presentation state). Snapshot schema 2:
// `{"level", "mode", "progress", "records", "tutorial"}` with sorted keys; schema-1 payloads migrate (no won levels,
// levels 1 … the restored level open, campaign mode, the tutorial at its first step — `cleave` on levels 1 … 3, else
// `done` —, the records replayed exactly); a damaged payload (invalid progress — a frontier or a won level outside
// 1 … 100, stars outside 1 … 3, actions below 1 —, an unknown mode or tutorial step, a daily mode naming another
// level) throws `.damaged`, a level outside 1 … 100 `.levelNumber`, a trace the kernel refuses `.kernel`; an envelope
// of a newer schema is refused by the engine. Modelled on feature 525's `ErosionPainterExperienceCore`.
//
// Feature 537 (R02-G24-07) T-R02G2407-003 (FR-R02G2407-001 … 009; clarifications Q1–Q5; research R2 … R7): a campaign
// or daily win records its winning trace (`CrystalQuarryReconciliation.winningTrace(play)`: the splits and lifts still
// in the final plan in the order accepted, each named by its piece's name cell, a `select(plane)` before each split
// whose plane is not the one then selected, then the one `commit`) as a verified result; practice and replay record
// nothing. Restore reconciles every result (`CrystalQuarryReconciliation.reconcile`, the frontier as saved) and exposes
// `reconciliationDropped` (not digested, not in `==`). The replay mode `replay(level)` plays a verified trace action by
// action on the certified level with the campaign budget, the tutorial done, the presentation at its defaults and the
// hint empty (`hint(level:)` nil):
//   replay.start [1…100]  a fresh play of that level in mode `replay(level)` (`r02-g24.no-replay` without a verified
//                         result with a trace); during a replay it restarts it;
//   replay.step           the next action of the trace — a select, a split, a lift or finally the commit
//                         (`r02-g24.replay-end` after the last or once the play is won; `r02-g24.no-replay` outside
//                         replay); the commit step settles the plan and the lifted pieces rise as after any commit;
//   replay.stop           campaign at that level, the frontier when it is not open (`r02-g24.no-replay` outside
//                         replay);
//   settings.sound [0…1]  the sound choice: 1 on, 0 off; whole (`r02-g24.not-whole`); allowed in every mode; the play,
//                         the preview and the lift state are kept.
// In replay every other action except `tutorial.dismiss` and `settings.sound` is refused with `r02-g24.replay`, and
// nothing is recorded. `replayPosition` is the play's select, split, lift and commit records (replay never undoes) and
// `replayLength` the trace's count. A restored replay whose select, split, lift and commit records are not exactly
// the first actions of its level's verified trace (in order, with no rotate, unsplit, unlift, undo or redo record), or
// whose mode names another level, is refused as `damaged`; a restored replay whose result did not survive
// reconciliation, or was never verified, returns to campaign at that level (the frontier when it is not open). Digest
// "r02-g24.crystal-quarry.v3" (the same parts as v2, the progress now with its traces and verified flags; never the
// tutorial step, the sound choice, the dropped count, the lift fraction or committedAt, the preview, the inspected
// cell, the orbit, the hint level, the quality tier or a time); snapshot schema 3 `{"level", "mode", "progress",
// "records", "sound", "tutorial"}` (results carry `trace` and `verified`), migrating 1 → 2 → 3 (2 → 3,
// ``migratedToSchemaThree``: every result an empty trace and `verified` false, sound off). The snapshot always writes
// the `"sound"` key; a result's `trace` and `verified` keys follow `CrystalQuarryProgress`'s encoding (written when the
// trace is not empty or the result is verified; the decoder reads both forms). A refused restore throws
// `CrystalQuarryRestoreRefusal`, whose reason the caller keeps for diagnostics (FR-R02G2407-009). Modelled on feature
// 527's `ErosionPainterExperienceCore`.
import Foundation
import Synchronization
import VisualCoreDiagnostics
import VisualCoreExperience
import VisualCorePersistence

/// The rule codes of Crystal Quarry's adapter refusals (feature 533; `locked` and `date` since feature 535;
/// `noReplay`, `replayEnd` and `replay` since feature 537).
public enum CrystalQuarryExperienceRule {
    /// A value that must be a whole number (a column, a row, a plane index, a level or a date part) and is not.
    public static let notWhole = "r02-g24.not-whole"
    /// A plane index at or above the level's plane count within the declared range 0 … 15 (`plane.select`).
    public static let plane = "r02-g24.plane"
    /// A level that is not open yet, or no next open level (feature 535). Never a payment gate.
    public static let locked = "r02-g24.locked"
    /// An impossible calendar date (`mode.daily`, feature 535).
    public static let date = "r02-g24.date"
    /// No verified result with a trace to replay, or a replay control outside replay (feature 537).
    public static let noReplay = "r02-g24.no-replay"
    /// The replay has no further action: the trace is over or the play is won (feature 537).
    public static let replayEnd = "r02-g24.replay-end"
    /// An action that is not allowed during replay (feature 537).
    public static let replay = "r02-g24.replay"
}

/// Why a saved Crystal Quarry state was refused on restore (feature 533). A refused restore changes nothing.
public enum CrystalQuarryRestoreRefusal: Error, Equatable, Sendable {
    /// The payload is not the JSON object of its schema, a field has the wrong type, or the progress, the mode or the
    /// tutorial step is invalid (feature 535); or a saved replay is not on its level's verified trace or names another
    /// level (feature 537).
    case damaged
    /// The level number is outside 1 … 100; the value is that number.
    case levelNumber(Int)
    /// The kernel refused the level's generation or the record trace; the value is that refusal.
    case kernel(CrystalQuarryError)
}

/// The state of Crystal Quarry as an experience (see the file header). Snapshot schema 3.
public struct CrystalQuarryExperienceCore: ExperienceCore, Equatable {
    /// The experience's id in the catalog.
    public static let experienceID = "r02-g24.crystal-quarry"
    /// The snapshot schema this build writes.
    public static let schemaVersion = 3
    /// The digest's domain string (schema 3, feature 537).
    public static let digestDomain = "r02-g24.crystal-quarry.v3"
    /// The action ids in declaration order.
    public static let actionIDs = ["plane.select", "plane.rotate", "cell.split", "plan.unsplit", "cell.lift",
                                   "cell.unlift", "quarry.commit", "play.undo", "play.redo", "level.next",
                                   "level.select", "mode.daily", "mode.practice", "mode.campaign", "tutorial.dismiss",
                                   "replay.start", "replay.step", "replay.stop", "settings.sound"]
    /// The declared range of `settings.sound`: 0 off, 1 on (feature 537).
    public static let soundRange: ClosedRange<Int> = 0...1
    /// The budget of a practice play: the kernel's maximum (`CrystalQuarryMode.practiceBudget`, 24).
    public static let practiceBudget: Int = CrystalQuarryMode.practiceBudget
    /// The level numbers of the catalog.
    public static let levelNumbers: ClosedRange<Int> = 1...100
    /// The declared range of a column: 0 … `CrystalQuarryLevel.widths` upper bound − 1 (0 … 11).
    public static let columnRange: ClosedRange<Int> = 0...(CrystalQuarryLevel.widths.upperBound - 1)
    /// The declared range of a row: 0 … `CrystalQuarryLevel.heights` upper bound − 1 (0 … 9).
    public static let rowRange: ClosedRange<Int> = 0...(CrystalQuarryLevel.heights.upperBound - 1)
    /// The declared range of a plane index: 0 … `CrystalQuarryLevel.planeCounts` upper bound − 1 (0 … 15).
    public static let planeRange: ClosedRange<Int> = 0...(CrystalQuarryLevel.planeCounts.upperBound - 1)
    /// The seconds the lifted pieces take to rise after a commit (research R11).
    public static let liftSeconds: Double = 0.5
    /// The outcome code of a won play.
    public static let wonCode = "won"
    /// The outcome code of a failed play.
    public static let failedCode = "failed"

    /// The number of the certified level being played (1 … 100).
    public private(set) var levelNumber: Int
    /// The kernel's play of that level (of its practice copy in practice mode).
    public private(set) var play: CrystalQuarryPlay
    /// The player's progress (feature 535): in the digest, the snapshot and `==`.
    public private(set) var progress: CrystalQuarryProgress
    /// The mode (feature 535): in the digest, the snapshot and `==`.
    public private(set) var mode: CrystalQuarryMode
    /// The tutorial step (feature 535): in the snapshot and `==`, not in the digest.
    public private(set) var tutorial: CrystalQuarryTutorialStep
    /// The certified plan of the current level as puzzle moves (the certified witness's `solution.moves`: splits with
    /// their planes and lifts, no select, no commit; 2, 2, 3, 3 or 4 by band), which the hints follow and the stars
    /// count against (feature 535). Derived from the level number.
    public private(set) var certifiedMoves: [CrystalQuarryMove]
    /// The level number the seed chose; a reset returns to it. Derived from the seed, so not in the digest or `==`.
    public let openingNumber: Int
    /// The opening state; a reset returns to it. Derived from the seed, so not in the digest or `==`.
    private let opening: Opening
    /// The host quality tier (0 = level-0, the best, … 2, clamped); presentation only — not in the digest, the snapshot
    /// payload or `==`.
    public private(set) var qualityTier = 0
    /// The presentation time of the first snapshot drawn after the commit (``noteShown(time:)``); nil while playing and
    /// until then. Presentation only — not in the digest, the snapshot payload or `==`.
    public private(set) var committedAt: Double?
    /// Whether the lifted pieces stand risen without a rise (after a restore of a committed play). Presentation only —
    /// not in the digest, the snapshot payload or `==`.
    public private(set) var liftSettled = false
    /// The previewed actions with the kernel's judgement (feature 534); presentation only — not in the digest, the
    /// snapshot payload or `==`.
    public private(set) var previewed: CrystalQuarryPreview? = nil
    /// The inspected cell (feature 534); presentation only — not in the digest, the snapshot payload or `==`.
    public private(set) var inspected: CrystalQuarryCell? = nil
    /// The view orbit, clamped (feature 534); presentation only — not in the digest, the snapshot payload or `==`.
    public private(set) var orbit: CrystalQuarryViewOrbit = .authored
    /// How many saved results the last restore dropped because they did not verify (feature 537); not in the digest,
    /// the snapshot or `==`. 0 at an opening.
    public private(set) var reconciliationDropped: Int = 0
    /// The player's sound choice (feature 537), set by `settings.sound`: in the snapshot (key `"sound"`) and `==`,
    /// never in the digest; off at an opening, after a reset and in a migrated save.
    public private(set) var soundOn: Bool = false

    /// What a reset restores (feature 535).
    struct Opening: Sendable {
        /// The fresh play of the opening level.
        let play: CrystalQuarryPlay
        /// The opening progress: levels 1 … the opening level open, none won.
        let progress: CrystalQuarryProgress
        /// The opening level's initial tutorial step.
        let tutorial: CrystalQuarryTutorialStep
        /// The opening level's certified plan as puzzle moves.
        let certifiedMoves: [CrystalQuarryMove]
    }

    /// A state playing `play` of level `levelNumber` with `progress`, `mode`, `tutorial` and the certified plan
    /// `certifiedMoves`, whose reset returns to `opening` of `openingNumber`; the lifted pieces stand risen when
    /// `settled` (a restored committed play).
    init(levelNumber: Int, play: CrystalQuarryPlay, progress: CrystalQuarryProgress, mode: CrystalQuarryMode,
         tutorial: CrystalQuarryTutorialStep, certifiedMoves: [CrystalQuarryMove], openingNumber: Int,
         opening: Opening, settled: Bool = false) {
        self.levelNumber = levelNumber
        self.play = play
        self.progress = progress
        self.mode = mode
        self.tutorial = tutorial
        self.certifiedMoves = certifiedMoves
        self.openingNumber = openingNumber
        self.opening = opening
        self.liftSettled = settled && Self.isCommitted(play.stage)
    }

    // MARK: Teaching and progression (feature 535)

    /// The certified plan's length of the current level (its split and lift count, no select, no commit: 2, 2, 3, 3
    /// or 4 by band), against which a win's stars are counted.
    public var certifiedActionCount: Int { certifiedMoves.count }

    /// The difficulty band (1 … 5) of the current level: 20 levels per band (`CrystalQuarryProgress.band(of:)`).
    public var band: Int { CrystalQuarryProgress.band(of: levelNumber) }

    /// The hint at `level` (1 … 3) for the current play against the certified plan
    /// (`CrystalQuarryHints.hint(level:play:certified:)`); nil when the play is won or not playing (a failed play
    /// gives the retry advice), and nil in replay (feature 537: the hint shows nothing). Reads only; it may judge up
    /// to `CrystalQuarryHints.workBound` plans, so the presenter runs it off the main actor.
    public func hint(level: Int) -> CrystalQuarryHint? {
        if case .replay = mode { return nil }
        return CrystalQuarryHints.hint(level: level, play: play, certified: certifiedMoves)
    }

    /// The explanation of the play's failure (`CrystalQuarryFailureExplanation(play:)`); nil unless it failed.
    public var failureExplanation: CrystalQuarryFailureExplanation? {
        CrystalQuarryFailureExplanation(play: play)
    }

    /// The level number a seed chooses: `seed % 100 + 1`.
    public static func levelNumber(forSeed seed: UInt64) -> Int {
        Int(seed % UInt64(levelNumbers.count)) + 1
    }

    /// The certified level of manifest number `number` (1 … 100).
    ///
    /// - Throws: `.level("number")` for a number outside 1 … 100; the generator's `.generation(number)`.
    public static func level(number: Int) throws(CrystalQuarryError) -> CrystalQuarryLevel {
        try generated(number: number).level
    }

    /// The certified levels prepared so far, by manifest number: certification runs the solver, so each level is
    /// certified once per process, and only when first asked for.
    private static let generatedCache = Mutex<[Int: CrystalQuarryGeneratedLevel]>([:])

    /// The certified candidate of each manifest number 1 … 100: the candidates the generator skips before the one it
    /// keeps (each stored witness's `skipped`, `docs/games/crystal-quarry/levels/NNN.witness.json`, read 2026-11-29;
    /// recomputed with the generator by `CrystalQuarryExperienceCoreTests`).
    public static let certifiedCandidates: [Int] = [
        53, 14, 4, 0, 7, 139, 0, 3, 0, 3, 182, 0, 1, 3, 0, 29, 4, 2, 11, 0,
        8, 7, 0, 5, 3, 0, 6, 0, 1, 5, 3, 1, 4, 0, 0, 0, 7, 0, 5, 4,
        73, 23, 14, 19, 0, 12, 17, 20, 11, 3, 123, 31, 4, 22, 12, 5, 9, 4, 23, 3,
        0, 6, 5, 10, 8, 33, 1, 2, 10, 1, 130, 0, 16, 0, 12, 55, 20, 10, 6, 12,
        54, 1, 4, 8, 2, 63, 31, 18, 113, 21, 24, 7, 32, 19, 38, 24, 247, 46, 37, 82,
    ]

    /// Candidate `index` of `entry` certified as ``CrystalQuarryGenerator/generate(_:previous:)`` certifies a candidate
    /// (the level rules, the solver's minimal plan of the band's length within its work bound and the plan winning
    /// through the play); nil otherwise. The neighbour rule is not checked here: the table names the candidate the
    /// generator kept under it.
    static func certify(_ entry: CrystalQuarryManifestEntry, index: Int) -> CrystalQuarryGeneratedLevel? {
        if case .success(let generated) = CrystalQuarryGenerator.attempt(entry, index: index, previous: nil) {
            return generated
        }
        return nil
    }

    /// The certified level and its plan of manifest number `number` (1 … 100), certified once per process: its
    /// certified candidate (``certifiedCandidates``) is certified directly; the whole catalog is generated only if that
    /// candidate does not certify.
    ///
    /// - Throws: `.level("number")` for a number outside 1 … 100; the generator's `.generation(number)`.
    public static func generated(number: Int) throws(CrystalQuarryError) -> CrystalQuarryGeneratedLevel {
        guard levelNumbers.contains(number) else { throw .level("number") }
        if let cached = generatedCache.withLock({ $0[number] }) { return cached }
        let entry: CrystalQuarryManifestEntry = CrystalQuarryManifest.entries[number - 1]
        let fresh: CrystalQuarryGeneratedLevel
        if let direct = certify(entry, index: certifiedCandidates[number - 1]) {
            fresh = direct
        } else {
            fresh = try CrystalQuarryCatalog.levels()[number - 1]
        }
        generatedCache.withLock { $0[number] = fresh }
        return fresh
    }

    /// A fresh play of `level` in stage `playing`: begun, with its tutorial dismissed when it has one.
    ///
    /// - Throws: the kernel's refusal of `begin` or `dismissTutorial` (never for a new play).
    public static func freshPlay(of level: CrystalQuarryLevel) throws(CrystalQuarryError) -> CrystalQuarryPlay {
        var play = CrystalQuarryPlay(level: level)
        try play.handle(.begin)
        if play.stage == .tutorial { try play.handle(.dismissTutorial) }
        return play
    }

    /// The practice copy of `level` (feature 535): every field kept, the budget raised to ``practiceBudget``.
    ///
    /// - Throws: the kernel's refusal of the copy (never for a certified level).
    public static func practiceLevel(of level: CrystalQuarryLevel) throws(CrystalQuarryError) -> CrystalQuarryLevel {
        try CrystalQuarryLevel(id: level.id, seed: level.seed, difficulty: level.difficulty, width: level.width,
                               height: level.height, seeds: level.seeds, bedrock: level.bedrock, nodes: level.nodes,
                               seams: level.seams, planes: level.planes, energy: level.energy,
                               budget: CrystalQuarryMode.practice.budget(base: level.budget),
                               tutorial: level.tutorial)
    }

    /// The level a play of `certified` in `mode` uses: the practice copy in practice mode, otherwise the certified
    /// level.
    ///
    /// - Throws: as ``practiceLevel(of:)``.
    static func playedLevel(of certified: CrystalQuarryGeneratedLevel, mode: CrystalQuarryMode)
        throws(CrystalQuarryError) -> CrystalQuarryLevel {
        mode == .practice ? try practiceLevel(of: certified.level) : certified.level
    }

    /// The opening state of manifest number `number`: a play begun and past the kernel's tutorial stage, ready to
    /// accept actions; campaign mode, levels 1 … `number` open, none won, the tutorial at its first step (feature
    /// 535).
    ///
    /// - Throws: as ``level(number:)``.
    public static func opening(number: Int) throws(CrystalQuarryError) -> CrystalQuarryExperienceCore {
        let certified: CrystalQuarryGeneratedLevel = try generated(number: number)
        let play: CrystalQuarryPlay = try freshPlay(of: certified.level)
        var progress: CrystalQuarryProgress = CrystalQuarryProgress()
        progress.open(through: number)
        let tutorial: CrystalQuarryTutorialStep = CrystalQuarryTutorialStep.initial(level: number)
        let moves: [CrystalQuarryMove] = certified.solution.moves
        let opening: Opening = Opening(play: play, progress: progress, tutorial: tutorial, certifiedMoves: moves)
        return CrystalQuarryExperienceCore(levelNumber: number, play: play, progress: progress, mode: .campaign,
                                           tutorial: tutorial, certifiedMoves: moves, openingNumber: number,
                                           opening: opening)
    }

    // MARK: Lift fraction and scene snapshots

    /// Whether `stage` follows a commit: `won`, `failed` or `result`.
    static func isCommitted(_ stage: CrystalQuarryStage) -> Bool {
        stage == .won || stage == .failed || stage == .result
    }

    /// The lift fraction at presentation time `time` (research R11): 0 while playing; 1 under `reduceMotion` or with
    /// the lift settled; after a commit smoothstep of (time − committedAt) / ``liftSeconds`` clamped to 0 … 1, and 0
    /// until ``noteShown(time:)`` has set committedAt. A non-finite or negative time counts as 0. Reads only.
    public func liftFraction(time: Double, reduceMotion: Bool) -> Double {
        guard Self.isCommitted(play.stage) else { return 0 }
        if reduceMotion || liftSettled { return 1 }
        guard let start = committedAt else { return 0 }
        let now: Double = time.isFinite ? max(0, time) : 0
        let x: Double = min(max((now - start) / Self.liftSeconds, 0), 1)
        return x * x * (3 - 2 * x)
    }

    /// Notes that the presenter drew a snapshot at presentation time `time`: after a commit the first call sets
    /// committedAt, so the rise starts from the frame drawn at f = 0. Changes nothing while playing, with the lift
    /// settled or once committedAt is set; the state and its digest do not change.
    public mutating func noteShown(time: Double) {
        guard Self.isCommitted(play.stage), !liftSettled, committedAt == nil else { return }
        committedAt = time.isFinite ? max(0, time) : 0
    }

    /// An immutable copy of the play (the level; the stage, plan, selected plane and actions left; the report; the
    /// fit scale, the failure and the budget) with the level number and the lift fraction at presentation time `time`
    /// (``liftFraction(time:reduceMotion:)``; a non-finite or negative time becomes 0). Reads only; the state and its
    /// digest do not change.
    public func snapshot(time: Double, reduceMotion: Bool) -> CrystalQuarrySceneSnapshot {
        CrystalQuarrySceneSnapshot(play: play, liftFraction: liftFraction(time: time, reduceMotion: reduceMotion),
                                   levelNumber: levelNumber, time: time)
            .presenting(preview: previewed, inspected: inspected, orbit: orbit)
    }

    /// The settled snapshot the frame checks draw: presentation time 0, f = 1 when the plan is committed (0 while
    /// playing); the presenter supplies its own time through ``snapshot(time:reduceMotion:)``.
    public var snapshotForRendering: CrystalQuarrySceneSnapshot {
        CrystalQuarrySceneSnapshot(play: play, liftFraction: Self.isCommitted(play.stage) ? 1 : 0,
                                   levelNumber: levelNumber, time: 0)
            .presenting(preview: previewed, inspected: inspected, orbit: orbit)
    }

    /// The tier the host quality tier draws: `CrystalQuarryTier.of(qualityTier)` (both ordered richest first).
    public var renderTier: CrystalQuarryTier { CrystalQuarryTier.of(qualityTier) }

    // MARK: Presentation state (feature 534)

    /// What the kernel's own play makes of `actions` applied in turn to a copy of the play
    /// (``CrystalQuarryPreview/of(_:play:)``: `CrystalQuarryPlay.apply`, never a second implementation): the changed
    /// plan's report and verdict with the split's record, or the first refusal (`.stage` outside playing). Reads only:
    /// the state, its digest and the shown preview do not change.
    public func preview(_ actions: [CrystalQuarryAction]) -> CrystalQuarryPreview {
        CrystalQuarryPreview.of(actions, play: play)
    }

    /// Shows the preview of `actions` (``preview(_:)``); the state and its digest do not change.
    public mutating func setPreview(_ actions: [CrystalQuarryAction]) {
        previewed = preview(actions)
    }

    /// Clears the preview; the state and its digest do not change.
    public mutating func clearPreview() {
        previewed = nil
    }

    /// Inspects `cell` (nil, or a cell off the lattice, clears the inspection); the state and its digest do not
    /// change.
    public mutating func inspect(_ cell: CrystalQuarryCell?) {
        if let target = cell, play.level.contains(target) {
            inspected = target
        } else {
            inspected = nil
        }
    }

    /// Sets the view orbit (clamped); the state and its digest do not change.
    public mutating func setOrbit(_ orbit: CrystalQuarryViewOrbit) {
        self.orbit = orbit.clamped()
    }

    /// Returns to the authored view; the state and its digest do not change.
    public mutating func resetView() {
        orbit = .authored
    }

    /// The preview, the inspection and the orbit back to their defaults (an opening, `level.next`, a level or mode
    /// chosen, reset).
    mutating func resetPresentation() {
        previewed = nil
        inspected = nil
        orbit = .authored
    }

    // MARK: Quality

    /// Three quality tiers: level-0 (richest) … level-2 (cheapest), as many as `CrystalQuarryTier.all`.
    public static var qualityTiers: Int { CrystalQuarryTier.all.count }

    /// One level per host tier, best first, named as `CrystalQuarryTier.all` (research R13): the element share is the
    /// sparkle and dust over the best tier's (1, 0.5, 0), the iteration share (bevel segments + 1) / 4 (1, 0.5, 0.25),
    /// the effect passes the glow shells (2, 1, 0); every level draws at the full resolution.
    public static var qualityProfile: QualityProfile {
        let best: CrystalQuarryTier = CrystalQuarryTier.all[0]
        let bestElements: Int = best.sparkle + best.dust
        var levels: [QualityLevel] = []
        for hostTier in 0..<CrystalQuarryTier.all.count {
            let tier: CrystalQuarryTier = CrystalQuarryTier.of(hostTier)
            levels.append(QualityLevel(name: tier.name, resolutionShare: 1,
                                       elementShare: Double(tier.sparkle + tier.dust) / Double(bestElements),
                                       iterationShare: Double(tier.bevelSegments + 1) / Double(best.bevelSegments + 1),
                                       effectPasses: tier.glowShells))
        }
        return (try? QualityProfile(levels: levels)) ?? .uniform(levels: levels.count)
    }

    /// Stores `tier` clamped to 0 ..< `qualityTiers`; the state and its digest do not change.
    public mutating func setQualityTier(_ tier: Int) {
        qualityTier = min(max(tier, 0), Self.qualityTiers - 1)
    }

    /// Equal states: the level number, the play, the progress, the mode, the tutorial step and the sound choice (not
    /// the lift state, the quality tier, the dropped count, the opening level or the presentation state of feature
    /// 534).
    public static func == (lhs: CrystalQuarryExperienceCore, rhs: CrystalQuarryExperienceCore) -> Bool {
        lhs.levelNumber == rhs.levelNumber && lhs.play == rhs.play && lhs.progress == rhs.progress
            && lhs.mode == rhs.mode && lhs.tutorial == rhs.tutorial && lhs.soundOn == rhs.soundOn
    }

    // MARK: Contract

    /// Schema 3 with the steps 1 → 2 (``migratedToSchemaTwo(_:)``) and 2 → 3 (``migratedToSchemaThree(_:)``,
    /// feature 537); a payload that does not decode is refused.
    public static var migrations: MigrationChain {
        MigrationChain(currentVersion: schemaVersion, steps: [1: { payload in try migratedToSchemaTwo(payload) },
                                                             2: { payload in try migratedToSchemaThree(payload) }])
    }

    /// The schema-3 object of a schema-2 object (feature 537, clarification Q1): every won result gains an empty
    /// `trace` and `verified` false, and the sound choice is off; everything else is copied.
    ///
    /// - Throws: ``CrystalQuarryRestoreRefusal/damaged`` when `object` has no progress with a solved list.
    public static func migratedToSchemaThree(_ object: [String: Any]) throws -> [String: Any] {
        guard var progress = object["progress"] as? [String: Any], let solved = progress["solved"] as? [Any] else {
            throw CrystalQuarryRestoreRefusal.damaged
        }
        var entries: [Any] = []
        for entry in solved {
            guard var result = entry as? [String: Any] else {
                entries.append(entry)
                continue
            }
            result["trace"] = [Any]()
            result["verified"] = false
            entries.append(result)
        }
        progress["solved"] = entries
        var migrated: [String: Any] = object
        migrated["progress"] = progress
        migrated["sound"] = false
        return migrated
    }

    /// The schema-2 object of a schema-1 object `{"level", "records"}` (feature 535, clarification Q5): no won levels
    /// with levels 1 … the restored level open, campaign mode, no tutorial key (restore starts the tutorial at its
    /// first step: `cleave` on the tutorial levels 1 … 3, else `done`); the records are kept, so they replay exactly.
    ///
    /// - Throws: ``CrystalQuarryRestoreRefusal/damaged`` when `object` is not a schema-1 object.
    public static func migratedToSchemaTwo(_ object: [String: Any]) throws -> [String: Any] {
        guard let level = object["level"] as? Int, object["records"] is [Any] else {
            throw CrystalQuarryRestoreRefusal.damaged
        }
        var progress: CrystalQuarryProgress = CrystalQuarryProgress()
        progress.open(through: level)
        var migrated: [String: Any] = object
        migrated["progress"] = try JSONSerialization.jsonObject(with: try payloadEncoder().encode(progress))
        migrated["mode"] = try JSONSerialization.jsonObject(
            with: try payloadEncoder().encode(CrystalQuarryMode.campaign))
        return migrated
    }

    /// The encoder of payloads and digested values: sorted keys, unescaped slashes.
    static func payloadEncoder() -> JSONEncoder {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return encoder
    }

    /// The declared controls, built once: the ranges of the file header as `Double` ranges.
    private static let declaredControls: [ExperienceControl] = [
        ExperienceControl(id: "plane.select", ranges: [declared(planeRange)]),
        ExperienceControl(id: "plane.rotate"),
        ExperienceControl(id: "cell.split", ranges: [declared(columnRange), declared(rowRange)]),
        ExperienceControl(id: "plan.unsplit"),
        ExperienceControl(id: "cell.lift", ranges: [declared(columnRange), declared(rowRange)]),
        ExperienceControl(id: "cell.unlift", ranges: [declared(columnRange), declared(rowRange)]),
        ExperienceControl(id: "quarry.commit"),
        ExperienceControl(id: "play.undo"),
        ExperienceControl(id: "play.redo"),
        ExperienceControl(id: "level.next"),
        ExperienceControl(id: "level.select", ranges: [declared(levelNumbers)]),
        ExperienceControl(id: "mode.daily", ranges: [declared(CrystalQuarryProgress.dailyYears), 1...12, 1...31]),
        ExperienceControl(id: "mode.practice"),
        ExperienceControl(id: "mode.campaign"),
        ExperienceControl(id: "tutorial.dismiss"),
        ExperienceControl(id: "replay.start", ranges: [declared(levelNumbers)]),
        ExperienceControl(id: "replay.step"),
        ExperienceControl(id: "replay.stop"),
        ExperienceControl(id: "settings.sound", ranges: [declared(soundRange)]),
    ]

    /// `range` as the `Double` range a control declares.
    private static func declared(_ range: ClosedRange<Int>) -> ClosedRange<Double> {
        Double(range.lowerBound)...Double(range.upperBound)
    }

    /// The nineteen controls with their declared ranges (see the file header); `plane.rotate`, `plan.unsplit`,
    /// `quarry.commit`, `play.undo`, `play.redo`, `level.next`, `mode.practice`, `mode.campaign`, `tutorial.dismiss`,
    /// `replay.step` and `replay.stop` take no values.
    public static var controls: [ExperienceControl] { declaredControls }

    /// The opening state of level `seed % 100 + 1`, in stage `playing`; no clock is read.
    ///
    /// - Throws: `ExperienceFailure` with the kernel's reason code when the level cannot be certified.
    public static func prepare(seed: UInt64) async throws -> CrystalQuarryExperienceCore {
        try Task.checkCancellation()
        let number: Int = levelNumber(forSeed: seed)
        do throws(CrystalQuarryError) {
            return try opening(number: number)
        } catch {
            throw ExperienceFailure(code: error.reasonCode, message: "Crystal Quarry level \(number): \(error)")
        }
    }

    /// A host step changes nothing: the rock changes only on an action, and the rise, dashes, sparkle and dust move
    /// with the presenter's time, not the state.
    public mutating func update(step: Int) {}

    /// The kernel action of a planning control's or the commit's whole values (in the declared ranges; a plane index
    /// below the level's plane count); nil for any other control.
    static func kernelAction(_ control: String, _ values: [Int], level: CrystalQuarryLevel) -> CrystalQuarryAction? {
        switch control {
        case "plane.select": .select(level.planes[values[0]])
        case "plane.rotate": .rotate
        case "cell.split": .split(CrystalQuarryCell(column: values[0], row: values[1]))
        case "plan.unsplit": .unsplit
        case "cell.lift": .lift(CrystalQuarryCell(column: values[0], row: values[1]))
        case "cell.unlift": .unlift(CrystalQuarryCell(column: values[0], row: values[1]))
        case "quarry.commit": .commit
        default: nil
        }
    }

    /// Carries out a well-formed action (see the file header); a refused action changes nothing.
    public mutating func apply(_ action: ExperienceAction) -> ActionResult {
        if let refusal = ExperienceInput.validate(control: action.control, values: action.values,
                                                  controls: Self.declaredControls) {
            return .rejected(refusal)
        }
        var values: [Int] = []
        for value in action.values {
            guard let whole = Self.whole(value) else {
                return .rejected(.rule(code: CrystalQuarryExperienceRule.notWhole))
            }
            values.append(whole)
        }
        // Feature 537: during a replay only the replay controls, `tutorial.dismiss` and `settings.sound`.
        if case .replay = mode, !Self.replayControls.contains(action.control) {
            return .rejected(.rule(code: CrystalQuarryExperienceRule.replay))
        }
        // A plane index the level lacks: the adapter's own code, the kernel untouched.
        if action.control == "plane.select" && values[0] >= play.level.planes.count {
            return .rejected(.rule(code: CrystalQuarryExperienceRule.plane))
        }
        do throws(CrystalQuarryError) {
            if let kernel = Self.kernelAction(action.control, values, level: play.level) {
                try play.apply(kernel, expecting: play.fingerprint)
                // Feature 535: a split or lift advances the tutorial, the commit ends it and may record a win;
                // select, rotate, unsplit and unlift never move it.
                advanceTutorial(afterAction: CrystalQuarryTutorialStep.advances(kernel))
                if case .commit = kernel { recordIfWon() }
            } else {
                switch action.control {
                case "play.undo":
                    // An undo always lands before the end of the level, so the tutorial never moves.
                    try play.undo()
                case "play.redo":
                    try play.redo()
                    advanceTutorial(afterAction: false)
                    recordIfWon()
                case "level.next":
                    // The next open level in campaign mode; no wrap from 100 to 1 (feature 535).
                    guard let next = progress.nextOpen(after: levelNumber) else {
                        return .rejected(.rule(code: CrystalQuarryExperienceRule.locked))
                    }
                    try open(number: next, mode: .campaign)
                case "level.select":
                    guard progress.isOpen(values[0]) else {
                        return .rejected(.rule(code: CrystalQuarryExperienceRule.locked))
                    }
                    try open(number: values[0], mode: .campaign)
                case "mode.daily":
                    guard let daily = CrystalQuarryProgress.dailyLevel(year: values[0], month: values[1],
                                                                       day: values[2]) else {
                        return .rejected(.rule(code: CrystalQuarryExperienceRule.date))
                    }
                    try open(number: daily, mode: .daily(level: daily))
                case "mode.practice":
                    try open(number: levelNumber, mode: .practice)
                case "mode.campaign":
                    try open(number: progress.isOpen(levelNumber) ? levelNumber : progress.frontier, mode: .campaign)
                case "replay.start":
                    // Feature 537: a verified result with a trace; during a replay this restarts it.
                    guard canReplay(level: values[0]) else {
                        return .rejected(.rule(code: CrystalQuarryExperienceRule.noReplay))
                    }
                    try open(number: values[0], mode: .replay(level: values[0]))
                    tutorial = .done
                case "replay.step":
                    guard case .replay(let level) = mode, let result = progress.solved[level], result.verified else {
                        return .rejected(.rule(code: CrystalQuarryExperienceRule.noReplay))
                    }
                    // Replay never undoes, so each trace action made exactly one select, split, lift or commit record
                    // (the fresh play's begin and tutorial records are not counted).
                    let index: Int = replayPosition
                    guard play.stage == .playing, index < result.trace.count else {
                        return .rejected(.rule(code: CrystalQuarryExperienceRule.replayEnd))
                    }
                    // Applied like the action itself; the tutorial is done and replay records nothing.
                    try play.apply(result.trace[index], expecting: play.fingerprint)
                case "replay.stop":
                    guard case .replay(let level) = mode else {
                        return .rejected(.rule(code: CrystalQuarryExperienceRule.noReplay))
                    }
                    try open(number: progress.isOpen(level) ? level : progress.frontier, mode: .campaign)
                case "settings.sound":
                    // Feature 537: the sound choice; the play, the preview and the lift state do not change.
                    soundOn = values[0] == 1
                    return .accepted
                default:   // tutorial.dismiss: the play, the preview and the lift state do not change.
                    tutorial = tutorial.dismissed()
                    return .accepted
                }
            }
        } catch {
            return .rejected(.rule(code: error.reasonCode))
        }
        // Every accepted action restarts the lift state: a commit rises from the next frame drawn, anything else plays.
        committedAt = nil
        liftSettled = false
        // Feature 534: the previewed plan is gone.
        previewed = nil
        return .accepted
    }

    /// `value` as an `Int` when it is a finite whole number; nil otherwise.
    static func whole(_ value: Double) -> Int? {
        guard value.isFinite, value == value.rounded() else { return nil }
        return Int(value)
    }

    /// Advances the tutorial step after an accepted split, lift, commit or redo
    /// (`CrystalQuarryTutorialStep.advanced(afterAction:actionsThisOpening:ended:)`): `afterAction` for a split or
    /// lift, the actions this opening counted as for the stars (`CrystalQuarryProgress.actionsSpent`, undone ones
    /// included), ended when the play is won or failed (after a commit, or a redo that commits again). Never back.
    private mutating func advanceTutorial(afterAction: Bool) {
        guard tutorial != .done else { return }
        let ended: Bool = play.stage == .won || play.stage == .failed
        tutorial = tutorial.advanced(afterAction: afterAction,
                                     actionsThisOpening: CrystalQuarryProgress.actionsSpent(play), ended: ended)
    }

    /// A fresh play of manifest number `number` in `mode` (the practice copy in practice mode, the level's first plane
    /// selected) with the level's first tutorial step and the presentation state at its defaults (feature 534); the
    /// records of the level left are dropped. The lift state is cleared by the caller (`apply(_:)`, as for every
    /// accepted action). Changes nothing when the kernel refuses.
    private mutating func open(number: Int, mode: CrystalQuarryMode) throws(CrystalQuarryError) {
        let certified: CrystalQuarryGeneratedLevel = try Self.generated(number: number)
        let fresh: CrystalQuarryPlay = try Self.freshPlay(of: try Self.playedLevel(of: certified, mode: mode))
        levelNumber = number
        play = fresh
        self.mode = mode
        certifiedMoves = certified.solution.moves
        tutorial = CrystalQuarryTutorialStep.initial(level: number)
        resetPresentation()
    }

    /// After an accepted action that won the play: records the actions spent
    /// (`CrystalQuarryProgress.actionsSpent(_:)`) against the certified plan's length in the current mode with the
    /// play's winning trace (``CrystalQuarryReconciliation/winningTrace(_:)``, feature 537) as a verified result
    /// (campaign opens the next level; daily records the best result and stars and opens nothing; practice and replay
    /// record nothing). A won play is final, so a win is recorded once.
    private mutating func recordIfWon() {
        guard play.stage == .won, mode.awardsStars else { return }
        progress.record(level: levelNumber, actionsSpent: CrystalQuarryProgress.actionsSpent(play),
                        certified: certifiedActionCount, mode: mode,
                        trace: CrystalQuarryReconciliation.winningTrace(play))
    }

    // MARK: Replay (feature 537)

    /// The controls accepted during replay (feature 537): the replay controls, `tutorial.dismiss` and
    /// `settings.sound`.
    public static let replayControls: Set<String> = ["replay.start", "replay.step", "replay.stop", "tutorial.dismiss",
                                                     "settings.sound"]

    /// The number of select, split, lift and commit records among `records` (feature 537): in a replay, the trace
    /// actions applied so far.
    static func actionRecordCount(_ records: [CrystalQuarryRecord]) -> Int {
        var count: Int = 0
        for record in records {
            switch record.kind {
            case .select, .split, .lift, .commit: count += 1
            case .rotate, .unsplit, .unlift, .undo, .redo, .begin, .dismissTutorial, .pause, .resume, .showResult:
                break
            }
        }
        return count
    }

    /// Whether `replay.start` can start a replay of `level`: a verified result with a trace is stored for it (feature
    /// 537). Reads only.
    public func canReplay(level: Int) -> Bool {
        guard let result = progress.solved[level] else { return false }
        return result.verified && !result.trace.isEmpty
    }

    /// Whether the mode is a replay (feature 537).
    var isReplaying: Bool {
        if case .replay = mode { return true }
        return false
    }

    /// In a replay, the trace actions applied so far: the play's select, split, lift and commit records
    /// (0 … ``replayLength``); 0 outside a replay (feature 537).
    public var replayPosition: Int {
        guard isReplaying else { return 0 }
        return Self.actionRecordCount(play.records)
    }

    /// In a replay, the length of the replayed trace (its selects, splits and lifts and the commit); 0 outside a
    /// replay (feature 537).
    public var replayLength: Int {
        guard case .replay(let level) = mode else { return 0 }
        return progress.solved[level]?.trace.count ?? 0
    }

    /// Back to the opening state the seed chose (levels 1 … the opening level open, none won, campaign mode, the
    /// tutorial at its first step, sound off — feature 537), with the lift state cleared and the presentation state at
    /// its defaults (feature 534); the quality tier and the dropped count, which are not state, are kept.
    public mutating func reset() {
        levelNumber = openingNumber
        play = opening.play
        progress = opening.progress
        mode = .campaign
        tutorial = opening.tutorial
        certifiedMoves = opening.certifiedMoves
        committedAt = nil
        liftSettled = false
        soundOn = false
        resetPresentation()
    }

    /// `won` or `failed` while the play is in that stage; nil otherwise.
    public var outcome: ExperienceOutcome? {
        switch play.stage {
        case .won: ExperienceOutcome(code: Self.wonCode)
        case .failed: ExperienceOutcome(code: Self.failedCode)
        default: nil
        }
    }

    /// "r02-g24.crystal-quarry.v3", then the level number, the play's fingerprint (actions spent, failure, plan,
    /// selection, stage), the progress (with its traces and verified flags) and the mode (their sorted JSON); never the
    /// tutorial step, the sound choice, the dropped count, the lift fraction, the presentation state, the hint level,
    /// the quality tier or a time.
    public func writeDigest(into builder: inout DigestBuilder) throws(DigestError) {
        builder.add(Self.digestDomain)
        builder.add(levelNumber)
        // The play's fingerprint and not its record history, so undo restores the earlier digest exactly; never the
        // tutorial step.
        builder.add(play.fingerprint)
        let encoder: JSONEncoder = Self.payloadEncoder()
        builder.add(String(decoding: (try? encoder.encode(progress)) ?? Data(), as: UTF8.self))
        builder.add(String(decoding: (try? encoder.encode(mode)) ?? Data(), as: UTF8.self))
    }

    // MARK: Snapshot

    /// The payload's JSON form (schema 3); `tutorial` is absent in a migrated schema-1 payload.
    private struct Payload: Codable {
        /// The level number.
        var level: Int
        /// The mode.
        var mode: CrystalQuarryMode
        /// The progress.
        var progress: CrystalQuarryProgress
        /// The play's records.
        var records: [CrystalQuarryRecord]
        /// The tutorial step; nil in a migrated schema-1 payload.
        var tutorial: CrystalQuarryTutorialStep?
        /// The sound choice (feature 537); nil (off) in a payload written before schema 3.
        var sound: Bool?
    }

    /// The JSON object `{"level", "mode", "progress", "records", "sound", "tutorial"}` with sorted keys and unescaped
    /// slashes.
    public func snapshotPayload() throws -> Data {
        try Self.payloadEncoder().encode(Payload(level: levelNumber, mode: mode, progress: progress,
                                                 records: play.records, tutorial: tutorial, sound: soundOn))
    }

    /// Checks a saved replay of `level` (feature 537): its select, split, lift and commit records are exactly the
    /// first actions of `trace`, in order, and it holds no rotate, unsplit, unlift, undo or redo record; event records
    /// are skipped.
    ///
    /// - Throws: ``CrystalQuarryRestoreRefusal/damaged`` otherwise.
    static func checkReplayPrefix(_ records: [CrystalQuarryRecord], trace: [CrystalQuarryAction]) throws {
        var applied: [CrystalQuarryAction] = []
        for record in records {
            switch record.kind {
            case .select, .split, .lift, .commit:
                guard let action = record.action else { throw CrystalQuarryRestoreRefusal.damaged }
                applied.append(action)
            case .rotate, .unsplit, .unlift, .undo, .redo:
                throw CrystalQuarryRestoreRefusal.damaged
            case .begin, .dismissTutorial, .pause, .resume, .showResult:
                continue
            }
        }
        guard applied.count <= trace.count, Array(trace.prefix(applied.count)) == applied else {
            throw CrystalQuarryRestoreRefusal.damaged
        }
    }

    /// The core of `payload` (schema 3): the records replayed on a fresh play of the saved level (the practice copy in
    /// practice mode) with the saved progress (reconciled, feature 537: results that do not replay are dropped and
    /// counted in ``reconciliationDropped``; the frontier as saved), mode, tutorial step (the first step when absent)
    /// and sound choice (off when absent), the lifted pieces standing risen when the play is committed (f = 1) and down
    /// while playing, and the presentation state at its defaults; a saved replay whose result was dropped or is not
    /// verified returns to campaign at that level (the frontier when it is not open); a reset returns to the opening
    /// state `seed` chooses.
    ///
    /// - Throws: ``CrystalQuarryRestoreRefusal`` for a damaged payload (invalid progress — a frontier or a won level
    ///   outside 1 … 100, stars outside 1 … 3, actions spent below 1 —, an unknown mode or tutorial step, a daily or
    ///   replay mode naming another level, or a saved replay whose action records are not exactly the first actions of
    ///   its level's verified trace among them), a level number outside 1 … 100 or a level or trace the kernel
    ///   refuses. The caller keeps the refusal's reason for diagnostics (FR-R02G2407-009).
    public static func restore(payload: Data, seed: UInt64) throws -> CrystalQuarryExperienceCore {
        guard let decoded = try? JSONDecoder().decode(Payload.self, from: payload) else {
            throw CrystalQuarryRestoreRefusal.damaged
        }
        guard levelNumbers.contains(decoded.level) else {
            throw CrystalQuarryRestoreRefusal.levelNumber(decoded.level)
        }
        guard decoded.progress.isValid, decoded.mode.isValid else { throw CrystalQuarryRestoreRefusal.damaged }
        if case .daily(let daily) = decoded.mode, daily != decoded.level {
            throw CrystalQuarryRestoreRefusal.damaged
        }
        if case .replay(let replayed) = decoded.mode, replayed != decoded.level {
            throw CrystalQuarryRestoreRefusal.damaged
        }
        // Feature 537: a saved replay's select, split, lift and commit records are exactly the first actions of its
        // level's saved trace — in order, no rotate, unsplit, unlift, undo or redo — or the payload is damaged.
        if case .replay(let replayed) = decoded.mode, let saved = decoded.progress.solved[replayed], saved.verified {
            try checkReplayPrefix(decoded.records, trace: saved.trace)
        }
        do throws(CrystalQuarryError) {
            let certified: CrystalQuarryGeneratedLevel = try generated(number: decoded.level)
            let play: CrystalQuarryPlay = try CrystalQuarryPlay.replay(
                level: try playedLevel(of: certified, mode: decoded.mode), records: decoded.records)
            let tutorial: CrystalQuarryTutorialStep = decoded.tutorial
                ?? CrystalQuarryTutorialStep.initial(level: decoded.level)
            let openingCore: CrystalQuarryExperienceCore = try opening(number: levelNumber(forSeed: seed))
            // Feature 537: every saved result is checked by replaying its trace; the frontier stays as saved.
            let reconciled: (progress: CrystalQuarryProgress, dropped: Int) =
                CrystalQuarryReconciliation.reconcile(decoded.progress)
            var core: CrystalQuarryExperienceCore = CrystalQuarryExperienceCore(
                levelNumber: decoded.level, play: play, progress: reconciled.progress, mode: decoded.mode,
                tutorial: tutorial, certifiedMoves: certified.solution.moves, openingNumber: openingCore.openingNumber,
                opening: openingCore.opening, settled: true)
            core.reconciliationDropped = reconciled.dropped
            core.soundOn = decoded.sound ?? false
            // A replay whose result did not survive the check returns to campaign at that level (or the frontier).
            if case .replay(let level) = decoded.mode, !core.canReplay(level: level) {
                try core.open(number: core.progress.isOpen(level) ? level : core.progress.frontier, mode: .campaign)
                core.liftSettled = false
            }
            return core
        } catch {
            throw CrystalQuarryRestoreRefusal.kernel(error)
        }
    }
}
