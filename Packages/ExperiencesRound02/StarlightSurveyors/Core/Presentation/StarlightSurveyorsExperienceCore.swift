// StarlightSurveyorsExperienceCore — feature 543 (R02-G25-03) T-R02G2503-002 (FR-R02G2503-003, 004, 005, 008, 009;
// SC-R02G2503-002, 004; clarifications Q3, Q4, Q5; research R11–R13, R16; data-model.md; contracts/api.md). The adapter
// of the Starlight Surveyors kernel to the shared experience contract. The core holds the level number, the kernel's
// `StarlightSurveyorsPlay` and the crystal state; it never draws and reads no clock. The presenter asks for an
// immutable `StarlightSurveyorsSceneSnapshot` at its own presentation time (`snapshot(time:reduceMotion:)`, or
// `snapshotForRendering` at time 0), so the twinkle, sparkle, dust, ray pulse and the blaze can move while the state
// and its digest stay put (renderer purity). The snapshot carries the kernel's exact alignment report and the kernel's
// sky at the current pose, so no drawn value decides a projection, a lens, a glare or the verdict.
//
// The crystal fraction f (research R11) is presentation state of the adapter, never in the digest, the snapshot payload
// or `==`: 0 while playing and after a failed commit; after a won commit smoothstep of (time − committedAt) / 0.5 s
// clamped to 0 … 1, where committedAt is set by the presenter's `noteShown(time:)` after it draws the first snapshot
// after the commit (so that snapshot has f = 0); 1 under Reduce Motion, after a restore of a won play and in
// `snapshotForRendering` of a won play (the settled frame the frame checks draw); 0 again after undo, `level.next`,
// reset and a restore of a playing trace. Every accepted action clears committedAt and the settled flag. Lives in
// `Core/Presentation/`, outside the kernel's source scans (research R2). Modelled on `CrystalQuarryExperienceCore` as
// recorded at feature 533 (research R12).
//
// Preparation: the certified level number `seed % 100 + 1` of `StarlightSurveyorsManifest`, certified once per process
// (lazily, one level at a time) directly from its certified candidate (`certifiedCandidates`, each R02-G25-02
// witness's `skipped`) through the generator's `attempt(_:index:previous:profile:)` with no previous level (the
// candidate's seed derives from the planned seed and the index only; `previous` feeds only the same-sky skip), the
// whole catalog (`StarlightSurveyorsCatalog.levels()`, once per process) only if that candidate no longer certifies;
// begun (and its tutorial dismissed) so the play is in stage `playing`. Seed 0 opens level 1.
//
// Actions (the engine refuses an undeclared control, a wrong value count, a non-finite or out-of-range value before the
// core sees it; called directly, the core refuses them itself with the same reasons):
//   gimbal.turn [0…2, −1…1]   axis (0 x, 1 y, 2 z) and step, whole numbers (`r02-g25.not-whole` otherwise); a step of 0
//                             is refused `r02-g25.step` without touching the kernel; the kernel turns the gimbal one
//                             5° step (1 action); a fixed gimbal or y past ±17 is `r02-g25.action`; no action left is
//                             `r02-g25.budget`;
//   zoom.step [−1…1]          the neighbouring listed zoom (1 action); a step of 0 is `r02-g25.step`; past either end
//                             of the list is `r02-g25.action`; no action left is `r02-g25.budget`;
//   checkpoint.lock           locks the current pose for the next checkpoint (no action spent); every checkpoint
//                             locked is `r02-g25.action`;
//   checkpoint.unlock         removes the last lock (no action spent or refunded); none locked is `r02-g25.action`;
//   alignment.commit          the commit that ends the level (no action spent): `won` when the report wins, else
//                             `failed` with its failure;
//   play.undo, play.redo      the kernel's exact undo and redo (`r02-g25.action` when there is nothing to undo or
//                             redo; undo works in a failed play and returns it to playing; a won play is final);
//   level.next                the next certified level with a fresh play (since feature 545 the next open level in
//                             campaign mode, `r02-g25.locked` when none; no wrap from 100 to 1).
// Outside stage `playing` the kernel refuses every action and the commit with `r02-g25.stage` (undo also works in
// `failed`). The kernel checks an action's legality before the budget. Every action is applied with the play's
// fingerprint as the expected one, so `r02-g25.stale` cannot arise. A kernel refusal (`StarlightSurveyorsError`)
// becomes `.rule(code: error.reasonCode)`. A refused action changes nothing, the crystal state included.
//
// Digest ("r02-g25.starlight-surveyors.v1" until feature 545, see below): the level number and the play's fingerprint
// (not its record history, so undo restores the earlier digest exactly); never the crystal fraction, the quality tier
// or a time. Snapshot schema 1 (until feature 545): the JSON object `{"level", "records"}` with sorted keys; restoring
// replays the records on a fresh play of that level (`StarlightSurveyorsPlay.replay`) and throws
// `StarlightSurveyorsRestoreRefusal` for a damaged payload, a level number outside 1 … 100 or a trace the kernel
// refuses. An envelope of a newer schema is refused by the engine before the core sees it.
//
// Quality (research R13): three host tiers, best first as the contract requires; `qualityTiers` is their count and the
// profile's level names are `StarlightSurveyorsTier.all`'s names (`level-0`, `level-1`, `level-2`). Host tier `t` draws
// `StarlightSurveyorsTier.of(t)`. Outcome: `won` or `failed` while the play is in that stage, else nil. Rules use
// integers only.
//
// Feature 544 (R02-G25-04) T-R02G2504-002 (FR-R02G2504-002, 005, 006, 008, 014; SC-R02G2504-003; research R9, R14,
// R16, R18): presentation state of the adapter — the previewed single steps (``StarlightSurveyorsPreview``), the
// grabbed ring, the inspected target (``StarlightSurveyorsInspection``) and the view orbit
// (``StarlightSurveyorsViewOrbit``) — never in the digest, the snapshot payload or `==`, and carried into every
// snapshot (`snapshot(time:reduceMotion:)`, `snapshotForRendering`). `preview(_:)` applies single steps in turn to a
// copy of the play with the kernel's own `apply`, stopping at the first refusal, without changing anything. The
// preview, the grabbed ring, the inspection and the orbit return to their defaults (none, none, none, authored) at an
// opening, `level.next`, reset and restore; any other accepted action clears the preview (its plan is gone), keeping
// the grabbed ring, the inspection and the orbit; a refused action changes nothing. The snapshot schema stays 1.
//
// Feature 545 (R02-G25-05) T-R02G2505-004 (FR-R02G2505-001, 004 … 007, 009, 010; SC-R02G2505-004 … 006;
// clarifications Q2, Q4, Q5; research R9 … R12): the core also holds the player's progress
// (`StarlightSurveyorsProgress`: won levels with the least turns and zooms spent and stars, the open frontier), the
// mode (campaign, practice with the budget raised to the kernel's maximum 24 on a copy of the level, daily) and the
// tutorial step (`StarlightSurveyorsTutorialStep`). No level is ever gated by payment: a locked level is one not yet
// unlocked (FR-R02G2505-006). New actions, appended in this order (8 → 13 controls):
//   level.select [1…100]           an open level, fresh, in campaign mode (`r02-g25.locked` otherwise);
//   mode.daily [year, month, day]  the date's daily level ((days from 2026-01-01 × 9) mod 100 + 1), fresh
//                                  (`r02-g25.date` for an impossible date); a daily level still locked in the campaign
//                                  is playable and is not opened;
//   mode.practice                  the current level fresh with the budget raised to 24 (a copy of the level,
//                                  ``practiceLevel(of:)``); no stars, no unlocks;
//   mode.campaign                  the current level fresh in campaign mode (the frontier when it is not open);
//   tutorial.dismiss               the tutorial ends for this opening (always accepted; the play, the crystal state and
//                                  the presentation state kept).
// Non-whole values of the new controls are refused `r02-g25.not-whole`. Choosing a level or a mode starts a fresh play:
// the left level's records are dropped, the crystal fraction 0, the tutorial at its first step, and the preview, the
// grabbed ring, the inspection and the orbit at their defaults (as at an opening, `level.next`, reset and restore; the
// quality tier, set by the host, is kept). `level.next` (above) moves to the next open level in campaign mode and is
// refused `r02-g25.locked` when there is none (100 no longer wraps to 1). A win (the play reaching `won` on an accepted
// `alignment.commit` or redo) records `progress.record(level:actionsSpent:certified:mode:)` with the turns and zooms
// spent (`StarlightSurveyorsProgress.actionsSpent`: every accepted turn and zoom record, undone ones included) against
// the certified length (`certifiedActionCount`: the certified plan's turns and zooms, 3, 4, 5, 6 or 7 by band):
// campaign opens the next level, daily records the level's best result and stars and opens nothing, practice records
// nothing. The certified plan (`certifiedMoves`: the certified witness's puzzle moves, `solution.moves`, turns, zooms
// and locks, no commit; from `generated(number:)`, certified once per process) feeds the hints (`hint(level:)`) and the
// stars. A fresh opening of level N (prepare, reset) has levels 1 … N open and no won levels. The tutorial starts at
// `StarlightSurveyorsTutorialStep.initial(level:)` at every opening (levels 1 … 3 in every mode) and is advanced after
// every accepted turn, zoom, lock, commit and redo by `advanced(afterAction:locksThisOpening:ended:)` (afterAction for
// a turn, zoom or lock; the lock records of this opening, undone ones included; ended when the play is won or failed —
// a redo only when it commits again); unlock and undo never move it, never back. Digest
// "r02-g25.starlight-surveyors.v2": level, play fingerprint, progress and mode (never the tutorial step or the
// presentation state). Snapshot schema 2:
// `{"level", "mode", "progress", "records", "tutorial"}` with sorted keys; schema-1 payloads migrate
// (``migratedToSchemaTwo(_:)``: no won levels, levels 1 … the restored level open, campaign mode, the tutorial at its
// first step — `aim` on levels 1 … 3, else `done` —, the records replayed exactly); a damaged payload (invalid progress
// — a frontier or a won level outside 1 … 100, a won level listed twice, stars outside 1 … 3, a count below 1 —, an
// unknown mode or tutorial step, a daily mode naming another level) throws `.damaged`, a level outside 1 … 100
// `.levelNumber`, a trace the kernel refuses `.kernel`; an envelope of a newer schema is refused by the engine.
// Modelled on feature 535's `CrystalQuarryExperienceCore`.
//
// Feature 547 (R02-G25-07) T-R02G2507-003 (FR-R02G2507-001 … 004, 006 … 009; SC-R02G2507-001 … 004, 006;
// clarifications Q1 … Q5; research R2 … R5, R8 … R10, R12, R13; data-model.md; contracts/api.md): a campaign or daily
// win records its winning effective actions (`StarlightSurveyorsReconciliation.winningTrace(_:)`: the turns, zooms and
// locks not undone and not taken back by an unlock, then the one `commit`) as a verified result; practice and replay
// record nothing. Restore reconciles every result (`StarlightSurveyorsReconciliation.reconcile(_:)`, the frontier as
// saved) and exposes `reconciliationDropped` (not digested, not in `==`). The replay mode `replay(level)` plays a
// verified trace action by action on a fresh play of the certified level (the campaign budget, the tutorial done, the
// presentation state at its defaults; `hint(level:)` nil). New actions, appended in this order (13 → 17 controls):
//   replay.start [1…100]  a fresh play of that level in mode `replay(level)` (`r02-g25.no-replay` without a verified
//                         result with a trace); during a replay it restarts it;
//   replay.step           the next action of the trace — a turn, a zoom, a lock or finally the commit
//                         (`r02-g25.replay-end` after the last or once the play has left `playing`; `r02-g25.no-replay`
//                         outside replay); the commit step judges the locked poses and the constellations crystallize
//                         as after any won commit;
//   replay.stop           campaign at that level, the frontier when it is not open (`r02-g25.no-replay` outside
//                         replay);
//   settings.sound [0…1]  the sound choice: 1 on, 0 off; whole (`r02-g25.not-whole`); allowed in every mode; the play,
//                         the crystal state and the presentation state are kept.
// In replay every other action except `tutorial.dismiss` and `settings.sound` is refused with `r02-g25.replay`, and
// nothing is recorded. `replayPosition` is the play's turn, zoom, lock and commit records (replay never undoes or
// unlocks) and `replayLength` the trace's count. A restored replay whose turn, zoom, lock and commit records are not
// exactly the first actions of its level's verified trace, in order, with no unlock, undo or redo record, or whose mode
// names another level, is refused as `damaged`; a restored replay whose result did not survive reconciliation, or was
// never verified, returns to campaign at that level (the frontier when it is not open), the crystal state cleared.
// Digest "r02-g25.starlight-surveyors.v3": level, play fingerprint, progress (with its traces and verified flags) and
// mode; never the tutorial step, the sound choice, the dropped count, the crystal fraction or committedAt, the preview,
// the grabbed ring, the inspected target, the orbit, the hint level, the light levels, the quality tier or a time.
// Snapshot schema 3: `{"level", "mode", "progress", "records", "sound", "tutorial"}` (results carry `trace` and
// `verified`), migrating 1 → 2 → 3 (2 → 3, ``migratedToSchemaThree(_:)``: every result an empty trace and `verified`
// false, sound off). The snapshot always writes the `"sound"` key (read as off when absent); a result's `trace` and
// `verified` keys follow `StarlightSurveyorsProgress`'s encoding (written when not empty and when true). The caller
// keeps a restore refusal's reason for diagnostics (FR-R02G2507-009). Modelled on feature 537's
// `CrystalQuarryExperienceCore`.
import Foundation
import Synchronization
import VisualCoreDiagnostics
import VisualCoreExperience
import VisualCorePersistence

/// The rule codes of Starlight Surveyors' adapter refusals (feature 543; `locked` and `date` since feature 545).
public enum StarlightSurveyorsExperienceRule {
    /// A value that must be a whole number (an axis, a step, a level or a date part) and is not.
    public static let notWhole: String = "r02-g25.not-whole"
    /// A step of 0 (`gimbal.turn` or `zoom.step`), refused without touching the kernel.
    public static let step: String = "r02-g25.step"
    /// A level that is not open yet, or no next open level (feature 545). Never a payment gate.
    public static let locked: String = "r02-g25.locked"
    /// An impossible calendar date (`mode.daily`, feature 545).
    public static let date: String = "r02-g25.date"
    /// No verified result with a trace to replay, or a replay control outside replay (feature 547).
    public static let noReplay: String = "r02-g25.no-replay"
    /// The replay has no further action: the trace is over or the play has left `playing` (feature 547).
    public static let replayEnd: String = "r02-g25.replay-end"
    /// An action that is not allowed during replay (feature 547).
    public static let replay: String = "r02-g25.replay"
}

/// Why a saved Starlight Surveyors state was refused on restore (feature 543). A refused restore changes nothing.
public enum StarlightSurveyorsRestoreRefusal: Error, Equatable, Sendable {
    /// The payload is not the JSON object of its schema, a field has the wrong type, or the progress, the mode or the
    /// tutorial step is invalid (feature 545); or a saved replay is not on its level's verified trace or names another
    /// level (feature 547).
    case damaged
    /// The level number is outside 1 … 100; the value is that number.
    case levelNumber(Int)
    /// The kernel refused the level's generation or the record trace; the value is that refusal.
    case kernel(StarlightSurveyorsError)
}

/// The state of Starlight Surveyors as an experience (see the file header). Snapshot schema 3 (feature 547).
public struct StarlightSurveyorsExperienceCore: ExperienceCore, Equatable {
    /// The experience's id in the catalog.
    public static let experienceID: String = "r02-g25.starlight-surveyors"
    /// The snapshot schema this build writes (3 since feature 547).
    public static let schemaVersion: Int = 3
    /// The digest's domain string (schema 3, feature 547).
    public static let digestDomain: String = "r02-g25.starlight-surveyors.v3"
    /// The action ids in declaration order (feature 545 appended `level.select` … `tutorial.dismiss`, feature 547 the
    /// last four).
    public static let actionIDs: [String] = ["gimbal.turn", "zoom.step", "checkpoint.lock", "checkpoint.unlock",
                                             "alignment.commit", "play.undo", "play.redo", "level.next",
                                             "level.select", "mode.daily", "mode.practice", "mode.campaign",
                                             "tutorial.dismiss", "replay.start", "replay.step", "replay.stop",
                                             "settings.sound"]
    /// The declared range of `settings.sound`: 0 off, 1 on (feature 547).
    public static let soundRange: ClosedRange<Int> = 0...1
    /// The budget of a practice play: the kernel's maximum (`StarlightSurveyorsMode.practiceBudget`,
    /// `StarlightSurveyorsLevel.budgets.upperBound`, 24).
    public static let practiceBudget: Int = StarlightSurveyorsMode.practiceBudget
    /// The level numbers of the catalog.
    public static let levelNumbers: ClosedRange<Int> = 1...100
    /// The declared range of an axis: 0 x, 1 y, 2 z.
    public static let axisRange: ClosedRange<Int> = 0...(StarlightSurveyorsAxis.allCases.count - 1)
    /// The declared range of a step: −1 … 1 (a step of 0 is refused `r02-g25.step`).
    public static let stepRange: ClosedRange<Int> = -1...1
    /// The seconds the constellations take to crystallize after a won commit (research R11).
    public static let crystalSeconds: Double = 0.5
    /// The outcome code of a won play.
    public static let wonCode: String = "won"
    /// The outcome code of a failed play.
    public static let failedCode: String = "failed"

    /// The number of the certified level being played (1 … 100).
    public private(set) var levelNumber: Int
    /// The kernel's play of that level (of its practice copy in practice mode).
    public private(set) var play: StarlightSurveyorsPlay
    /// The player's progress (feature 545): in the digest, the snapshot and `==`.
    public private(set) var progress: StarlightSurveyorsProgress
    /// The mode (feature 545): in the digest, the snapshot and `==`.
    public private(set) var mode: StarlightSurveyorsMode
    /// The tutorial step (feature 545): in the snapshot and `==`, not in the digest.
    public private(set) var tutorial: StarlightSurveyorsTutorialStep
    /// The certified plan of the current level as puzzle moves (the certified witness's `solution.moves`: turns, zooms
    /// and locks, no commit), which the hints follow and the stars count against (feature 545). Derived from the level
    /// number.
    public private(set) var certifiedMoves: [StarlightSurveyorsMove]
    /// The level number the seed chose; a reset returns to it. Derived from the seed, so not in the digest or `==`.
    public let openingNumber: Int
    /// The opening state; a reset returns to it. Derived from the seed, so not in the digest or `==`.
    private let opening: Opening
    /// The host quality tier (0 = level-0, the best, … 2, clamped); presentation only — not in the digest, the snapshot
    /// payload or `==`.
    public private(set) var qualityTier: Int = 0
    /// The presentation time of the first snapshot drawn after a won commit (``noteShown(time:)``); nil while playing
    /// and until then. Presentation only — not in the digest, the snapshot payload or `==`.
    public private(set) var committedAt: Double?
    /// Whether the constellations stand crystallized without a blaze-in (after a restore of a won play). Presentation
    /// only — not in the digest, the snapshot payload or `==`.
    public private(set) var crystalSettled: Bool = false
    /// The previewed single steps with the kernel's judgement (feature 544); presentation only — not in the digest,
    /// the snapshot payload or `==`.
    public private(set) var previewed: StarlightSurveyorsPreview? = nil
    /// The grabbed gimbal ring's axis (feature 544); presentation only — not in the digest, the snapshot payload or
    /// `==`.
    public private(set) var grabbed: StarlightSurveyorsAxis? = nil
    /// The inspected target (feature 544); presentation only — not in the digest, the snapshot payload or `==`.
    public private(set) var inspected: StarlightSurveyorsInspection? = nil
    /// The view orbit, clamped (feature 544); presentation only — not in the digest, the snapshot payload or `==`.
    public private(set) var orbit: StarlightSurveyorsViewOrbit = .authored
    /// The number of saved results the last restore dropped because their traces did not replay (feature 547): kept
    /// for diagnostics and the presenter's one announcement; not in the digest, the snapshot payload or `==`; 0 for a
    /// state that was not restored.
    public private(set) var reconciliationDropped: Int = 0
    /// The player's sound choice (feature 547), set by `settings.sound`: in the snapshot (key `"sound"`) and `==`, not
    /// in the digest; off at an opening, a reset and in a migrated save.
    public private(set) var soundOn: Bool = false

    /// What a reset restores (feature 545).
    struct Opening: Sendable {
        /// The fresh play of the opening level.
        let play: StarlightSurveyorsPlay
        /// The opening progress: levels 1 … the opening level open, none won.
        let progress: StarlightSurveyorsProgress
        /// The opening level's initial tutorial step.
        let tutorial: StarlightSurveyorsTutorialStep
        /// The opening level's certified plan as puzzle moves.
        let certifiedMoves: [StarlightSurveyorsMove]
    }

    /// A state playing `play` of level `levelNumber` with `progress`, `mode`, `tutorial` and the certified plan
    /// `certifiedMoves`, whose reset returns to `opening` of `openingNumber`; the constellations stand crystallized
    /// when `settled` and the play is won (a restored won play).
    init(levelNumber: Int, play: StarlightSurveyorsPlay, progress: StarlightSurveyorsProgress,
         mode: StarlightSurveyorsMode, tutorial: StarlightSurveyorsTutorialStep,
         certifiedMoves: [StarlightSurveyorsMove], openingNumber: Int, opening: Opening, settled: Bool = false) {
        self.levelNumber = levelNumber
        self.play = play
        self.progress = progress
        self.mode = mode
        self.tutorial = tutorial
        self.certifiedMoves = certifiedMoves
        self.openingNumber = openingNumber
        self.opening = opening
        self.crystalSettled = settled && Self.isWon(play)
    }

    // MARK: Teaching and progression (feature 545)

    /// The certified length of the current level: its certified plan's turns and zooms, locks excluded (3, 4, 5, 6 or
    /// 7 by band; `StarlightSurveyorsProgress.certifiedLength(_:)`), against which a win's stars are counted.
    public var certifiedActionCount: Int { StarlightSurveyorsProgress.certifiedLength(certifiedMoves) }

    /// The difficulty band (1 … 5) of the current level: 20 levels per band (`StarlightSurveyorsProgress.band(of:)`).
    public var band: Int { StarlightSurveyorsProgress.band(of: levelNumber) }

    /// The hint at `level` (1 … 3) for the current play against the certified plan
    /// (`StarlightSurveyorsHints.hint(level:play:certified:)`); nil when the play is won or not playing (a failed play
    /// gives the retry advice), and nil in replay (feature 547: the hint shows nothing). Reads only; it may settle up
    /// to `StarlightSurveyorsHints.workBound` states, so the presenter runs it off the main actor.
    public func hint(level: Int) -> StarlightSurveyorsHint? {
        if isReplaying { return nil }
        return StarlightSurveyorsHints.hint(level: level, play: play, certified: certifiedMoves)
    }

    /// The explanation of the play's failure (`StarlightSurveyorsFailureExplanation(play:)`); nil unless it failed.
    public var failureExplanation: StarlightSurveyorsFailureExplanation? {
        StarlightSurveyorsFailureExplanation(play: play)
    }

    /// The level number a seed chooses: `seed % 100 + 1`.
    public static func levelNumber(forSeed seed: UInt64) -> Int {
        Int(seed % UInt64(levelNumbers.count)) + 1
    }

    /// The certified level of manifest number `number` (1 … 100).
    ///
    /// - Throws: `.level("number")` for a number outside 1 … 100; the generator's `.generation(number)`.
    public static func level(number: Int) throws(StarlightSurveyorsError) -> StarlightSurveyorsLevel {
        try generated(number: number).level
    }

    /// The certified levels prepared so far, by manifest number: certification runs the solver, so each level is
    /// certified once per process, and only when first asked for.
    private static let generatedCache: Mutex<[Int: StarlightSurveyorsGeneratedLevel]> =
        Mutex<[Int: StarlightSurveyorsGeneratedLevel]>([:])

    /// The certified candidate of each manifest number 1 … 100: the candidates the generator skips before the one it
    /// keeps (each stored witness's `skipped`, `docs/games/starlight-surveyors/levels/NNN.witness.json`, read
    /// 2026-11-29: 12 non-zero; recomputed with the generator by `StarlightSurveyorsExperienceCoreTests`).
    public static let certifiedCandidates: [Int] = [
        0, 0, 1, 1, 0, 2, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 1, 0, 1,
        0, 0, 0, 0, 1, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 2, 1, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    ]

    /// Candidate `index` of `entry` certified as ``StarlightSurveyorsGenerator/generate(_:previous:)`` certifies a
    /// candidate (the draw, the level rules, the generating plan winning through the play and the solver's minimal plan
    /// of the band's length within its work bound); nil otherwise. The same-sky rule is not checked here: the table
    /// names the candidate the generator kept under it.
    static func certify(_ entry: StarlightSurveyorsManifestEntry, index: Int) -> StarlightSurveyorsGeneratedLevel? {
        if case .success(let generated) = StarlightSurveyorsGenerator.attempt(entry, index: index, previous: nil,
                                                                              profile: nil) {
            return generated
        }
        return nil
    }

    /// The certified level and its plan of manifest number `number` (1 … 100), certified once per process: its
    /// certified candidate (``certifiedCandidates``) is certified directly; the whole catalog is generated only if that
    /// candidate does not certify.
    ///
    /// - Throws: `.level("number")` for a number outside 1 … 100; the generator's `.generation(number)`.
    public static func generated(number: Int) throws(StarlightSurveyorsError) -> StarlightSurveyorsGeneratedLevel {
        guard levelNumbers.contains(number) else { throw .level("number") }
        if let cached = generatedCache.withLock({ (cache: inout [Int: StarlightSurveyorsGeneratedLevel])
            -> StarlightSurveyorsGeneratedLevel? in cache[number] }) {
            return cached
        }
        let entry: StarlightSurveyorsManifestEntry = StarlightSurveyorsManifest.entries[number - 1]
        let fresh: StarlightSurveyorsGeneratedLevel
        if let direct = certify(entry, index: certifiedCandidates[number - 1]) {
            fresh = direct
        } else {
            fresh = try StarlightSurveyorsCatalog.levels()[number - 1]
        }
        generatedCache.withLock { (cache: inout [Int: StarlightSurveyorsGeneratedLevel]) -> Void in
            cache[number] = fresh
        }
        return fresh
    }

    /// A fresh play of `level` in stage `playing`: begun, with its tutorial dismissed when it has one.
    ///
    /// - Throws: the kernel's refusal of `begin` or `dismissTutorial` (never for a new play).
    public static func freshPlay(of level: StarlightSurveyorsLevel) throws(StarlightSurveyorsError)
        -> StarlightSurveyorsPlay {
        var play: StarlightSurveyorsPlay = StarlightSurveyorsPlay(level: level)
        try play.handle(.begin)
        if play.stage == .tutorial { try play.handle(.dismissTutorial) }
        return play
    }

    /// The practice copy of `level` (feature 545): every field kept (id, seed, difficulty, stars, lenses, near, zooms,
    /// zoom, start, turnable gimbals, checkpoints, tutorial flag), the budget raised to ``practiceBudget`` (24, the
    /// kernel's maximum). The seed is kept, so a practice trace replays on the copy only.
    ///
    /// - Throws: the kernel's refusal of the copy (never for a certified level).
    public static func practiceLevel(of level: StarlightSurveyorsLevel) throws(StarlightSurveyorsError)
        -> StarlightSurveyorsLevel {
        try StarlightSurveyorsLevel(id: level.id, seed: level.seed, difficulty: level.difficulty, stars: level.stars,
                                    lenses: level.lenses, near: level.near, zooms: level.zooms, zoom: level.zoom,
                                    start: (x: level.start.x, y: level.start.y, z: level.start.z),
                                    turnable: level.turnable, checkpoints: level.checkpoints,
                                    budget: StarlightSurveyorsMode.practice.budget(base: level.budget),
                                    tutorial: level.tutorial)
    }

    /// The level a play of `certified` in `mode` uses: the practice copy in practice mode, otherwise the certified
    /// level.
    ///
    /// - Throws: as ``practiceLevel(of:)``.
    static func playedLevel(of certified: StarlightSurveyorsGeneratedLevel, mode: StarlightSurveyorsMode)
        throws(StarlightSurveyorsError) -> StarlightSurveyorsLevel {
        mode == .practice ? try practiceLevel(of: certified.level) : certified.level
    }

    /// The opening state of manifest number `number`: a play begun and past the kernel's tutorial stage, ready to
    /// accept actions; campaign mode, levels 1 … `number` open, none won, the tutorial at its first step (feature
    /// 545).
    ///
    /// - Throws: as ``level(number:)``.
    public static func opening(number: Int) throws(StarlightSurveyorsError) -> StarlightSurveyorsExperienceCore {
        let certified: StarlightSurveyorsGeneratedLevel = try generated(number: number)
        let play: StarlightSurveyorsPlay = try freshPlay(of: certified.level)
        var progress: StarlightSurveyorsProgress = StarlightSurveyorsProgress()
        progress.open(through: number)
        let tutorial: StarlightSurveyorsTutorialStep = StarlightSurveyorsTutorialStep.initial(level: number)
        let moves: [StarlightSurveyorsMove] = certified.solution.moves
        let opening: Opening = Opening(play: play, progress: progress, tutorial: tutorial, certifiedMoves: moves)
        return StarlightSurveyorsExperienceCore(levelNumber: number, play: play, progress: progress, mode: .campaign,
                                                tutorial: tutorial, certifiedMoves: moves, openingNumber: number,
                                                opening: opening)
    }

    // MARK: Crystal fraction and scene snapshots

    /// Whether `play` is won: stage `won`, or the result shown after a winning commit.
    static func isWon(_ play: StarlightSurveyorsPlay) -> Bool {
        play.stage == .won || (play.stage == .result && play.failure == nil)
    }

    /// The crystal fraction at presentation time `time` (research R11): 0 unless the play is won; 1 under
    /// `reduceMotion` or with the crystal settled; after a won commit smoothstep of (time − committedAt) /
    /// ``crystalSeconds`` clamped to 0 … 1, and 0 until ``noteShown(time:)`` has set committedAt. A non-finite or
    /// negative time counts as 0. Reads only.
    public func crystalFraction(time: Double, reduceMotion: Bool) -> Double {
        guard Self.isWon(play) else { return 0 }
        if reduceMotion || crystalSettled { return 1 }
        guard let start = committedAt else { return 0 }
        let now: Double = time.isFinite ? max(0, time) : 0
        let x: Double = min(max((now - start) / Self.crystalSeconds, 0), 1)
        return x * x * (3 - 2 * x)
    }

    /// Notes that the presenter drew a snapshot at presentation time `time`: after a won commit the first call sets
    /// committedAt, so the blaze starts from the frame drawn at f = 0. Changes nothing unless the play is won, with the
    /// crystal settled or once committedAt is set; the state and its digest do not change.
    public mutating func noteShown(time: Double) {
        guard Self.isWon(play), !crystalSettled, committedAt == nil else { return }
        committedAt = time.isFinite ? max(0, time) : 0
    }

    /// An immutable copy of the play (the level; the stage, pose, locks and actions left; the report; the kernel's sky;
    /// the failure and the budget) with the level number and the crystal fraction at presentation time `time`
    /// (``crystalFraction(time:reduceMotion:)``; a non-finite or negative time becomes 0), carrying the preview, the
    /// grabbed ring, the inspection and the orbit (feature 544). Reads only; the state and its digest do not change.
    public func snapshot(time: Double, reduceMotion: Bool) -> StarlightSurveyorsSceneSnapshot {
        StarlightSurveyorsSceneSnapshot(play: play,
                                        crystalFraction: crystalFraction(time: time, reduceMotion: reduceMotion),
                                        levelNumber: levelNumber, time: time)
            .presenting(preview: previewed, grabbed: grabbed, inspected: inspected, orbit: orbit)
    }

    /// The settled snapshot the frame checks draw: presentation time 0, f = 1 when the play is won (0 otherwise),
    /// carrying the presentation state (feature 544; at its defaults feature 543's snapshot); the presenter supplies
    /// its own time through ``snapshot(time:reduceMotion:)``.
    public var snapshotForRendering: StarlightSurveyorsSceneSnapshot {
        StarlightSurveyorsSceneSnapshot(play: play, crystalFraction: Self.isWon(play) ? 1 : 0,
                                        levelNumber: levelNumber, time: 0)
            .presenting(preview: previewed, grabbed: grabbed, inspected: inspected, orbit: orbit)
    }

    // MARK: Presentation state (feature 544)

    /// The preview of the single steps `actions` on the play (``StarlightSurveyorsPreview/of(_:play:)``): each applied
    /// in turn to a copy with the kernel's own `apply`, stopping at the first refusal. Reads only.
    public func preview(_ actions: [StarlightSurveyorsAction]) -> StarlightSurveyorsPreview {
        StarlightSurveyorsPreview.of(actions, play: play)
    }

    /// Shows the preview of `actions` (``preview(_:)``); the state and its digest do not change.
    public mutating func setPreview(_ actions: [StarlightSurveyorsAction]) {
        previewed = preview(actions)
    }

    /// Clears the preview; the state and its digest do not change.
    public mutating func clearPreview() {
        previewed = nil
    }

    /// Grabs the ring of `axis` (nil: none); the state and its digest do not change.
    public mutating func grab(_ axis: StarlightSurveyorsAxis?) {
        grabbed = axis
    }

    /// Inspects `target` (nil, or a target the level lacks, clears the inspection); the state and its digest do not
    /// change.
    public mutating func inspect(_ target: StarlightSurveyorsInspection?) {
        if let value = target, value.exists(in: play.level) {
            inspected = value
        } else {
            inspected = nil
        }
    }

    /// Sets the view orbit (clamped); the state and its digest do not change.
    public mutating func setOrbit(_ orbit: StarlightSurveyorsViewOrbit) {
        self.orbit = orbit.clamped()
    }

    /// Returns to the authored view at once; the state and its digest do not change.
    public mutating func resetView() {
        orbit = .authored
    }

    /// The preview, the grabbed ring, the inspection and the orbit back to their defaults (an opening, `level.next`,
    /// a level or mode chosen (feature 545), a reset or a restore).
    mutating func resetPresentation() {
        previewed = nil
        grabbed = nil
        inspected = nil
        orbit = .authored
    }

    /// The tier the host quality tier draws: `StarlightSurveyorsTier.of(qualityTier)` (both ordered richest first).
    public var renderTier: StarlightSurveyorsTier { StarlightSurveyorsTier.of(qualityTier) }

    // MARK: Quality

    /// Three quality tiers: level-0 (richest) … level-2 (cheapest), as many as `StarlightSurveyorsTier.all`.
    public static var qualityTiers: Int { StarlightSurveyorsTier.all.count }

    /// One level per host tier, best first, named as `StarlightSurveyorsTier.all` (research R13): the element share is
    /// the sparkle and dust over the best tier's 112 (1, 0.5, 0), the iteration share the ring segments over 96 (1,
    /// 0.5, 0.25), the effect passes the glow shells (2, 1, 0); every level draws at the full resolution.
    public static var qualityProfile: QualityProfile {
        let best: StarlightSurveyorsTier = StarlightSurveyorsTier.all[0]
        let bestElements: Int = best.sparkle + best.dust
        var levels: [QualityLevel] = []
        for hostTier in 0..<StarlightSurveyorsTier.all.count {
            let tier: StarlightSurveyorsTier = StarlightSurveyorsTier.of(hostTier)
            levels.append(QualityLevel(name: tier.name, resolutionShare: 1,
                                       elementShare: Double(tier.sparkle + tier.dust) / Double(bestElements),
                                       iterationShare: Double(tier.ringSegments) / Double(best.ringSegments),
                                       effectPasses: tier.glowShells))
        }
        return (try? QualityProfile(levels: levels)) ?? .uniform(levels: levels.count)
    }

    /// Stores `tier` clamped to 0 ..< `qualityTiers`; the state and its digest do not change.
    public mutating func setQualityTier(_ tier: Int) {
        qualityTier = min(max(tier, 0), Self.qualityTiers - 1)
    }

    /// Equal states: the level number, the play, the progress, the mode, the tutorial step (feature 545) and the sound
    /// choice (feature 547); not the crystal state, the quality tier, the opening level, the presentation state of
    /// feature 544 or the dropped count.
    public static func == (lhs: StarlightSurveyorsExperienceCore, rhs: StarlightSurveyorsExperienceCore) -> Bool {
        lhs.levelNumber == rhs.levelNumber && lhs.play == rhs.play && lhs.progress == rhs.progress
            && lhs.mode == rhs.mode && lhs.tutorial == rhs.tutorial && lhs.soundOn == rhs.soundOn
    }

    // MARK: Contract

    /// Schema 3 with the steps 1 → 2 (``migratedToSchemaTwo(_:)``, feature 545) and 2 → 3
    /// (``migratedToSchemaThree(_:)``, feature 547); a payload that does not decode is refused.
    public static var migrations: MigrationChain {
        MigrationChain(currentVersion: schemaVersion,
                       steps: [1: { (payload: [String: Any]) throws -> [String: Any] in
                                   try migratedToSchemaTwo(payload)
                               },
                               2: { (payload: [String: Any]) throws -> [String: Any] in
                                   try migratedToSchemaThree(payload)
                               }])
    }

    /// The schema-3 object of a schema-2 object (feature 547, clarification Q1): every won result gains an empty
    /// `trace` and `verified` false, and the sound choice is off; everything else is copied, so the records replay
    /// exactly.
    ///
    /// - Throws: ``StarlightSurveyorsRestoreRefusal/damaged`` when `object` has no progress with a solved list.
    public static func migratedToSchemaThree(_ object: [String: Any]) throws -> [String: Any] {
        guard var progress = object["progress"] as? [String: Any], let solved = progress["solved"] as? [Any] else {
            throw StarlightSurveyorsRestoreRefusal.damaged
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

    /// The schema-2 object of a schema-1 object `{"level", "records"}` (feature 545, clarification Q5): no won levels
    /// with levels 1 … the restored level open, campaign mode, no tutorial key (restore starts the tutorial at its
    /// first step: `aim` on the tutorial levels 1 … 3, else `done`); the records are kept, so they replay exactly. A
    /// level outside 1 … 100 is kept as it is, so restore refuses it with
    /// ``StarlightSurveyorsRestoreRefusal/levelNumber(_:)``.
    ///
    /// - Throws: ``StarlightSurveyorsRestoreRefusal/damaged`` when `object` is not a schema-1 object (no whole level
    ///   number or no record array).
    public static func migratedToSchemaTwo(_ object: [String: Any]) throws -> [String: Any] {
        guard let level = object["level"] as? Int, object["records"] is [Any] else {
            throw StarlightSurveyorsRestoreRefusal.damaged
        }
        var progress: StarlightSurveyorsProgress = StarlightSurveyorsProgress()
        progress.open(through: level)
        var migrated: [String: Any] = object
        migrated["progress"] = try JSONSerialization.jsonObject(with: try payloadEncoder().encode(progress))
        migrated["mode"] = try JSONSerialization.jsonObject(
            with: try payloadEncoder().encode(StarlightSurveyorsMode.campaign))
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
        ExperienceControl(id: "gimbal.turn", ranges: [declared(axisRange), declared(stepRange)]),
        ExperienceControl(id: "zoom.step", ranges: [declared(stepRange)]),
        ExperienceControl(id: "checkpoint.lock"),
        ExperienceControl(id: "checkpoint.unlock"),
        ExperienceControl(id: "alignment.commit"),
        ExperienceControl(id: "play.undo"),
        ExperienceControl(id: "play.redo"),
        ExperienceControl(id: "level.next"),
        ExperienceControl(id: "level.select", ranges: [declared(levelNumbers)]),
        ExperienceControl(id: "mode.daily", ranges: [declared(StarlightSurveyorsProgress.dailyYears), 1...12, 1...31]),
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

    /// The seventeen controls with their declared ranges (see the file header); `checkpoint.lock`,
    /// `checkpoint.unlock`, `alignment.commit`, `play.undo`, `play.redo`, `level.next`, `mode.practice`,
    /// `mode.campaign`, `tutorial.dismiss`, `replay.step` and `replay.stop` take no values.
    public static var controls: [ExperienceControl] { declaredControls }

    /// The opening state of level `seed % 100 + 1`, in stage `playing`; no clock is read.
    ///
    /// - Throws: `ExperienceFailure` with the kernel's reason code when the level cannot be certified.
    public static func prepare(seed: UInt64) async throws -> StarlightSurveyorsExperienceCore {
        try Task.checkCancellation()
        let number: Int = levelNumber(forSeed: seed)
        do throws(StarlightSurveyorsError) {
            return try opening(number: number)
        } catch {
            throw ExperienceFailure(code: error.reasonCode, message: "Starlight Surveyors level \(number): \(error)")
        }
    }

    /// A host step changes nothing: the sky changes only on an action, and the blaze, twinkle, sparkle, dust and pulse
    /// move with the presenter's time, not the state.
    public mutating func update(step: Int) {}

    /// The kernel action of a turn, zoom, lock, unlock or commit control's whole values (in the declared ranges, steps
    /// not 0); nil for any other control.
    static func kernelAction(_ control: String, _ values: [Int]) -> StarlightSurveyorsAction? {
        switch control {
        case "gimbal.turn":
            guard let axis = StarlightSurveyorsAxis(rawValue: values[0]),
                  let step = StarlightSurveyorsStep(rawValue: values[1]) else { return nil }
            return .turn(axis, step)
        case "zoom.step":
            guard let step = StarlightSurveyorsStep(rawValue: values[0]) else { return nil }
            return .zoom(step)
        case "checkpoint.lock": return .lock
        case "checkpoint.unlock": return .unlock
        case "alignment.commit": return .commit
        default: return nil
        }
    }

    /// Whether `control` with whole `values` asks for a step of 0 (`gimbal.turn` or `zoom.step`).
    static func isZeroStep(_ control: String, _ values: [Int]) -> Bool {
        switch control {
        case "gimbal.turn": values.count == 2 && values[1] == 0
        case "zoom.step": values.count == 1 && values[0] == 0
        default: false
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
                return .rejected(.rule(code: StarlightSurveyorsExperienceRule.notWhole))
            }
            values.append(whole)
        }
        // Feature 547: during a replay only the replay controls, `tutorial.dismiss` and `settings.sound`.
        if isReplaying && !Self.replayControls.contains(action.control) {
            return .rejected(.rule(code: StarlightSurveyorsExperienceRule.replay))
        }
        // A step of 0: the adapter's own code, the kernel untouched.
        if Self.isZeroStep(action.control, values) {
            return .rejected(.rule(code: StarlightSurveyorsExperienceRule.step))
        }
        do throws(StarlightSurveyorsError) {
            if let kernel = Self.kernelAction(action.control, values) {
                try play.apply(kernel, expecting: play.fingerprint)
                // Feature 545: a turn, zoom or lock advances the tutorial, the commit ends it and may record a win;
                // unlock never moves it.
                advanceTutorial(afterAction: StarlightSurveyorsTutorialStep.advances(kernel))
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
                    // The next open level in campaign mode; no wrap from 100 to 1 (feature 545).
                    guard let next = progress.nextOpen(after: levelNumber) else {
                        return .rejected(.rule(code: StarlightSurveyorsExperienceRule.locked))
                    }
                    try open(number: next, mode: .campaign)
                case "level.select":
                    guard progress.isOpen(values[0]) else {
                        return .rejected(.rule(code: StarlightSurveyorsExperienceRule.locked))
                    }
                    try open(number: values[0], mode: .campaign)
                case "mode.daily":
                    guard let daily = StarlightSurveyorsProgress.dailyLevel(year: values[0], month: values[1],
                                                                            day: values[2]) else {
                        return .rejected(.rule(code: StarlightSurveyorsExperienceRule.date))
                    }
                    try open(number: daily, mode: .daily(level: daily))
                case "mode.practice":
                    try open(number: levelNumber, mode: .practice)
                case "mode.campaign":
                    try open(number: progress.isOpen(levelNumber) ? levelNumber : progress.frontier, mode: .campaign)
                case "replay.start":
                    // Feature 547: a verified result with a trace; during a replay this restarts it.
                    guard canReplay(level: values[0]) else {
                        return .rejected(.rule(code: StarlightSurveyorsExperienceRule.noReplay))
                    }
                    try open(number: values[0], mode: .replay(level: values[0]))
                    tutorial = .done
                case "replay.step":
                    guard case .replay(let level) = mode, let result = progress.solved[level], result.verified else {
                        return .rejected(.rule(code: StarlightSurveyorsExperienceRule.noReplay))
                    }
                    // Replay never undoes or unlocks, so each trace action made exactly one turn, zoom, lock or commit
                    // record (the fresh play's begin and tutorial records are not counted).
                    let index: Int = replayPosition
                    guard play.stage == .playing, index < result.trace.count else {
                        return .rejected(.rule(code: StarlightSurveyorsExperienceRule.replayEnd))
                    }
                    // Applied like the action itself; the tutorial is done and replay records nothing.
                    try play.apply(result.trace[index], expecting: play.fingerprint)
                case "replay.stop":
                    guard case .replay(let level) = mode else {
                        return .rejected(.rule(code: StarlightSurveyorsExperienceRule.noReplay))
                    }
                    try open(number: progress.isOpen(level) ? level : progress.frontier, mode: .campaign)
                case "settings.sound":
                    // Feature 547: the sound choice; the play, the crystal state and the presentation state do not
                    // change.
                    soundOn = values[0] == 1
                    return .accepted
                default:   // tutorial.dismiss: the play, the crystal state and the presentation state do not change.
                    tutorial = tutorial.dismissed()
                    return .accepted
                }
            }
        } catch {
            return .rejected(.rule(code: error.reasonCode))
        }
        // Every accepted action restarts the crystal state: a won commit blazes from the next frame drawn.
        committedAt = nil
        crystalSettled = false
        // Feature 544: the previewed plan is gone.
        previewed = nil
        return .accepted
    }

    /// `value` as an `Int` when it is a finite whole number; nil otherwise.
    static func whole(_ value: Double) -> Int? {
        guard value.isFinite, value == value.rounded() else { return nil }
        return Int(value)
    }

    /// Advances the tutorial step after an accepted turn, zoom, lock, unlock, commit or redo
    /// (`StarlightSurveyorsTutorialStep.advanced(afterAction:locksThisOpening:ended:)`): `afterAction` for a turn, zoom
    /// or lock, the lock records of this opening (`StarlightSurveyorsTutorialStep.locksThisOpening`, undone ones
    /// included), ended when the play is won or failed (after a commit, or a redo that commits again). Never back.
    private mutating func advanceTutorial(afterAction: Bool) {
        guard tutorial != .done else { return }
        let ended: Bool = play.stage == .won || play.stage == .failed
        tutorial = tutorial.advanced(afterAction: afterAction,
                                     locksThisOpening: StarlightSurveyorsTutorialStep.locksThisOpening(play),
                                     ended: ended)
    }

    /// A fresh play of manifest number `number` in `mode` (the practice copy in practice mode) with the level's first
    /// tutorial step, its certified plan and the presentation state at its defaults (feature 544); the records of the
    /// level left are dropped. The crystal state is cleared by the caller (`apply(_:)`, as for every accepted action).
    /// Changes nothing when the kernel refuses.
    private mutating func open(number: Int, mode: StarlightSurveyorsMode) throws(StarlightSurveyorsError) {
        let certified: StarlightSurveyorsGeneratedLevel = try Self.generated(number: number)
        let fresh: StarlightSurveyorsPlay = try Self.freshPlay(of: try Self.playedLevel(of: certified, mode: mode))
        levelNumber = number
        play = fresh
        self.mode = mode
        certifiedMoves = certified.solution.moves
        tutorial = StarlightSurveyorsTutorialStep.initial(level: number)
        resetPresentation()
    }

    /// After an accepted action that won the play: records the turns and zooms spent
    /// (`StarlightSurveyorsProgress.actionsSpent(_:)`) against the certified length in the current mode with the
    /// play's winning trace (``StarlightSurveyorsReconciliation/winningTrace(_:)``, feature 547) as a verified result
    /// (campaign opens the next level; daily records the best result and stars and opens nothing; practice and replay
    /// record nothing). A won play is final, so a win is recorded once.
    private mutating func recordIfWon() {
        guard play.stage == .won, mode.awardsStars else { return }
        progress.record(level: levelNumber, actionsSpent: StarlightSurveyorsProgress.actionsSpent(play),
                        certified: certifiedActionCount, mode: mode,
                        trace: StarlightSurveyorsReconciliation.winningTrace(play))
    }

    // MARK: Replay (feature 547)

    /// The controls accepted during replay (feature 547): the replay controls, `tutorial.dismiss` and
    /// `settings.sound`.
    public static let replayControls: Set<String> = ["replay.start", "replay.step", "replay.stop", "tutorial.dismiss",
                                                     "settings.sound"]

    /// The number of turn, zoom, lock and commit records among `records` (feature 547): in a replay, the trace actions
    /// applied so far.
    static func actionRecordCount(_ records: [StarlightSurveyorsRecord]) -> Int {
        var count: Int = 0
        for record in records {
            switch record.kind {
            case .turn, .zoom, .lock, .commit: count += 1
            case .unlock, .undo, .redo, .begin, .dismissTutorial, .pause, .resume, .showResult: break
            }
        }
        return count
    }

    /// Whether `replay.start` can start a replay of `level`: a verified result with a trace is stored for it (feature
    /// 547). Reads only.
    public func canReplay(level: Int) -> Bool {
        guard let result = progress.solved[level] else { return false }
        return result.verified && !result.trace.isEmpty
    }

    /// Whether the mode is a replay (feature 547).
    var isReplaying: Bool {
        if case .replay = mode { return true }
        return false
    }

    /// In a replay, the trace actions applied so far: the play's turn, zoom, lock and commit records
    /// (0 … ``replayLength``); 0 outside a replay (feature 547).
    public var replayPosition: Int {
        guard isReplaying else { return 0 }
        return Self.actionRecordCount(play.records)
    }

    /// In a replay, the length of the replayed trace (its turns, zooms and locks and the commit); 0 outside a replay
    /// (feature 547).
    public var replayLength: Int {
        guard case .replay(let level) = mode else { return 0 }
        return progress.solved[level]?.trace.count ?? 0
    }

    /// Back to the opening state the seed chose (levels 1 … the opening level open, none won, campaign mode, the
    /// tutorial at its first step; feature 545; sound off, feature 547), with the crystal state cleared and the
    /// presentation state at its defaults (feature 544); the quality tier and the dropped count, which are not state,
    /// are kept.
    public mutating func reset() {
        levelNumber = openingNumber
        play = opening.play
        progress = opening.progress
        mode = .campaign
        tutorial = opening.tutorial
        certifiedMoves = opening.certifiedMoves
        committedAt = nil
        crystalSettled = false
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

    /// "r02-g25.starlight-surveyors.v3", then the level number, the play's fingerprint (actions spent, failure, level,
    /// locks, pose, stage), the progress (with its traces and verified flags, feature 547) and the mode (their sorted
    /// JSON; feature 545); never the tutorial step, the sound choice, the dropped count, the crystal fraction or
    /// committedAt, the presentation state, the hint level, the light levels, the quality tier or a time.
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

    /// The payload's JSON form (schema 3, feature 547); `tutorial` is absent in a migrated schema-1 payload and
    /// `sound` in a payload written before schema 3.
    private struct Payload: Codable {
        /// The level number.
        var level: Int
        /// The mode.
        var mode: StarlightSurveyorsMode
        /// The progress.
        var progress: StarlightSurveyorsProgress
        /// The play's records.
        var records: [StarlightSurveyorsRecord]
        /// The tutorial step; nil in a migrated schema-1 payload.
        var tutorial: StarlightSurveyorsTutorialStep?
        /// The sound choice (feature 547); nil (off) in a payload written before schema 3.
        var sound: Bool?
    }

    /// The JSON object `{"level", "mode", "progress", "records", "sound", "tutorial"}` with sorted keys and unescaped
    /// slashes (the `"sound"` key always written, feature 547).
    public func snapshotPayload() throws -> Data {
        try Self.payloadEncoder().encode(Payload(level: levelNumber, mode: mode, progress: progress,
                                                 records: play.records, tutorial: tutorial, sound: soundOn))
    }

    /// Checks a saved replay (feature 547): its turn, zoom, lock and commit records are exactly the first actions of
    /// `trace`, in order, and it holds no unlock, undo or redo record; event records are skipped.
    ///
    /// - Throws: ``StarlightSurveyorsRestoreRefusal/damaged`` otherwise.
    static func checkReplayPrefix(_ records: [StarlightSurveyorsRecord], trace: [StarlightSurveyorsAction]) throws {
        var applied: [StarlightSurveyorsAction] = []
        for record in records {
            switch record.kind {
            case .turn, .zoom, .lock, .commit:
                guard let action = record.action else { throw StarlightSurveyorsRestoreRefusal.damaged }
                applied.append(action)
            case .unlock, .undo, .redo:
                throw StarlightSurveyorsRestoreRefusal.damaged
            case .begin, .dismissTutorial, .pause, .resume, .showResult:
                continue
            }
        }
        guard applied.count <= trace.count, Array(trace.prefix(applied.count)) == applied else {
            throw StarlightSurveyorsRestoreRefusal.damaged
        }
    }

    /// The core of `payload` (schema 3): the records replayed on a fresh play of the saved level (the practice copy in
    /// practice mode) with the saved progress (reconciled, feature 547: results that do not replay are dropped and
    /// counted in ``reconciliationDropped``; the frontier as saved), mode, tutorial step (the level's first step when
    /// absent) and sound choice (off when absent), the constellations standing crystallized when the play is won
    /// (f = 1) and dark otherwise, the presentation state at its defaults (feature 544); a saved replay whose result
    /// was dropped or is not verified returns to campaign at that level (the frontier when it is not open) with the
    /// crystal state cleared; a reset returns to the opening state `seed` chooses.
    ///
    /// - Throws: ``StarlightSurveyorsRestoreRefusal`` for a damaged payload (invalid progress — a frontier or a won
    ///   level outside 1 … 100, a won level listed twice, stars outside 1 … 3, a count below 1, an unknown trace
    ///   action —, an unknown mode or tutorial step, a daily or replay mode naming another level, or a saved replay
    ///   whose action records are not exactly the first actions of its level's verified trace among them), a level
    ///   number outside 1 … 100 or a level or trace the kernel refuses. The caller keeps the refusal's reason for
    ///   diagnostics (FR-R02G2507-009).
    public static func restore(payload: Data, seed: UInt64) throws -> StarlightSurveyorsExperienceCore {
        guard let decoded = try? JSONDecoder().decode(Payload.self, from: payload) else {
            throw StarlightSurveyorsRestoreRefusal.damaged
        }
        guard levelNumbers.contains(decoded.level) else {
            throw StarlightSurveyorsRestoreRefusal.levelNumber(decoded.level)
        }
        guard decoded.mode.isValid else { throw StarlightSurveyorsRestoreRefusal.damaged }
        if case .daily(let daily) = decoded.mode, daily != decoded.level {
            throw StarlightSurveyorsRestoreRefusal.damaged
        }
        if case .replay(let replayed) = decoded.mode, replayed != decoded.level {
            throw StarlightSurveyorsRestoreRefusal.damaged
        }
        // Feature 547: a saved replay's turn, zoom, lock and commit records are exactly the first actions of its
        // level's saved trace — in order, no unlock, undo or redo — or the payload is damaged.
        if case .replay(let replayed) = decoded.mode, let saved = decoded.progress.solved[replayed], saved.verified {
            try checkReplayPrefix(decoded.records, trace: saved.trace)
        }
        do throws(StarlightSurveyorsError) {
            let certified: StarlightSurveyorsGeneratedLevel = try generated(number: decoded.level)
            let play: StarlightSurveyorsPlay = try StarlightSurveyorsPlay.replay(
                level: try playedLevel(of: certified, mode: decoded.mode), records: decoded.records)
            let tutorial: StarlightSurveyorsTutorialStep = decoded.tutorial
                ?? StarlightSurveyorsTutorialStep.initial(level: decoded.level)
            let openingCore: StarlightSurveyorsExperienceCore = try opening(number: levelNumber(forSeed: seed))
            // Feature 547: every saved result is checked by replaying its trace; the frontier stays as saved.
            let reconciled: (progress: StarlightSurveyorsProgress, dropped: Int) =
                StarlightSurveyorsReconciliation.reconcile(decoded.progress)
            var core: StarlightSurveyorsExperienceCore = StarlightSurveyorsExperienceCore(
                levelNumber: decoded.level, play: play, progress: reconciled.progress, mode: decoded.mode,
                tutorial: tutorial, certifiedMoves: certified.solution.moves, openingNumber: openingCore.openingNumber,
                opening: openingCore.opening, settled: true)
            core.reconciliationDropped = reconciled.dropped
            core.soundOn = decoded.sound ?? false
            // A replay whose result did not survive the check returns to campaign at that level (or the frontier).
            if case .replay(let level) = decoded.mode, !core.canReplay(level: level) {
                try core.open(number: core.progress.isOpen(level) ? level : core.progress.frontier, mode: .campaign)
                core.crystalSettled = false
                core.committedAt = nil
            }
            return core
        } catch {
            throw StarlightSurveyorsRestoreRefusal.kernel(error)
        }
    }
}
