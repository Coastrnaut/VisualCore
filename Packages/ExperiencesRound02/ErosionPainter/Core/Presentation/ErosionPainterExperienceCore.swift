// ErosionPainterExperienceCore — feature 523 (R02-G23-03) T-R02G2303-002 (FR-R02G2303-003, 004, 005, 008, 009;
// SC-R02G2303-002, 004; clarifications Q3, Q4, Q5; research R11–R13; data-model.md; contracts/api.md). The adapter of
// the Erosion Painter kernel to the shared experience contract. The core holds the level number, the kernel's
// `ErosionPainterPlay` and the shown epoch; it never draws and reads no clock. The presenter asks for an immutable
// `ErosionPainterSceneSnapshot` at its own presentation time (`snapshot(time:)`, or `snapshotForRendering` at time 0),
// so the water dashes can move while the state and its digest stay put (renderer purity). The snapshot carries the
// kernel's exact erosion report of the current arrangement, so no drawn value decides a height, a drain or the verdict.
// The shown epoch is presentation state of the adapter (`erosion.show [epoch]`, research R11): equal to the report's
// epochs run (the failing epoch for a flood or ridge run) at an opening and after every accepted action, undo, redo,
// `level.next`, reset and restore; never advanced by time and never in the digest, the snapshot payload or `==`. Lives
// in `Core/Presentation/`, outside the kernel's source scans (research R2). Modelled on `MyceliumArchitectExperienceCore`
// as recorded at feature 513.
//
// Preparation: the certified level number `seed % 100 + 1` of `ErosionPainterManifest`, certified once per process
// (lazily, one level at a time) directly from its certified candidate (`certifiedCandidates`, each R02-G23-02
// witness's `skipped`), the whole catalog (`ErosionPainterGenerator.catalog()`, once per process) only if that
// candidate no longer certifies; begun (and its tutorial dismissed) so the play is in stage `playing`. Seed 0 opens
// level 1.
//
// Actions (the engine refuses an undeclared control, a wrong value count, a non-finite or out-of-range value before the
// core sees it; called directly, the core refuses them itself with the same reasons):
//   cell.raise [0…15, 0…15]      column and row, whole numbers (`r02-g23.not-whole` otherwise); raises an editable
//                                cell by 1 from the reserve (1 action); a cell off the board or not editable, a raise
//                                above the ceiling or without reserve is the kernel's `r02-g23.action`; no action
//                                left is `r02-g23.budget`;
//   cell.lower [0…15, 0…15]      lowers an editable cell by 1 (1 action); below the floor is `r02-g23.action`;
//   cell.spillway [0…15, 0…15]   digs a spillway, −2 (1 action); h − 2 below the floor is `r02-g23.action`;
//   cell.rain [0…15, 0…15]       places a cloud (1 action); off the board, on an outlet, on a fixed or placed cloud,
//                                off the rain sites or at the cloud limit is `r02-g23.action`;
//   cell.clear [0…15, 0…15]      clears a placed cloud (1 action); a cell without one is `r02-g23.action`;
//   erosion.run                  the run that ends the level (no action spent): `won` when the report wins, else
//                                `failed` with its failure;
//   play.undo, play.redo         the kernel's exact undo and redo (`r02-g23.action` when there is nothing to undo or
//                                redo; undo works in a failed play and returns it to playing; a won play is final);
//   level.next                   the next certified level with a fresh play (since feature 525 the next open level in
//                                campaign mode, `r02-g23.locked` when none; no wrap from 100 to 1);
//   erosion.show [0…32]          shows epoch 0 … the epochs run (presentation only; accepted in every stage); an epoch
//                                above the epochs run is refused `r02-g23.epoch` without touching the kernel.
// The declared ranges are column and row 0 … 15 (`ErosionPainterLevel.sides` upper bound − 1) and epoch 0 … 32
// (`ErosionPainterLevel.epochRange` upper bound), so the engine refuses only values outside them and the kernel's and
// the adapter's own codes stay observable (research R11). Outside stage `playing` the kernel refuses an arrangement
// action and the run with `r02-g23.stage`. Every action is applied with the play's fingerprint as the expected one, so
// `r02-g23.stale` cannot arise. A kernel refusal (`ErosionPainterError`) becomes `.rule(code: error.reasonCode)`. A
// refused action changes nothing, the shown epoch included.
//
// Digest ("r02-g23.erosion-painter.v1" until feature 525, see below): the level number and the play's fingerprint (not
// its record history, so undo restores the earlier digest exactly); never the shown epoch, the quality tier or a time.
// Snapshot schema 1 (until feature 525): the JSON object `{"level", "records"}` with sorted keys; restoring replays the
// records on a fresh play of that level (`ErosionPainterPlay.replay`), shows the epochs run and throws
// `ErosionPainterRestoreRefusal` for a damaged payload, a level number outside 1 … 100 or a trace the kernel refuses (a
// record of a newer schema or of another level's seed among them). An envelope of a newer schema is refused by the
// engine before the core sees it.
//
// Quality (research R13): three host tiers, best first as the contract requires (`qualityProfile` level 0 is the best
// and no budget may rise); `qualityTiers` is their count and the profile's level names are `ErosionPainterTier.all`'s
// names (`level-0`, `level-1`, `level-2`). Host tier `t` draws `ErosionPainterTier.of(t)`. Outcome: `won` or `failed`
// while the play is in that stage, else nil. Rules use integers only.
//
// Feature 524 (R02-G23-04) T-R02G2304-002 (FR-R02G2304-002, 003, 005, 006, 008, 014; SC-R02G2304-003, 006;
// clarifications Q2, Q3, Q4, Q5; research R4, R5, R7): the core also holds the presentation state of the gestures and
// the panel — the tool (raise by default), the preview (``ErosionPainterPreview``, computed by the kernel's change rule
// and erosion), the inspected cell and the view orbit — never in the digest, the snapshot payload or `==`, and carried
// into `snapshot(time:)`. ``previewReport(_:)`` gives the kernel's report of the arrangement one action or a
// clear-then-rain pair would make, or the first refusal, without changing anything. The tool, the preview, the
// inspection and the orbit return to their defaults at an opening, at `level.next`, at `reset()` and at restore (with
// the shown epoch at the epochs run, as before); every other accepted action but `erosion.show` clears the preview
// (its arrangement is gone), keeping the tool, the inspection and the orbit. The snapshot schema stays 1.
//
// Feature 525 (R02-G23-05) T-R02G2305-004 (FR-R02G2305-001, 003 … 007, 010; SC-R02G2305-003 … 005; clarifications
// Q2–Q5): the core also holds the player's progress (`ErosionPainterProgress`: won levels with the least actions spent
// and stars, the open frontier), the mode (campaign, practice with the budget raised to the kernel's maximum 24 on a
// copy of the level, daily) and the tutorial step (`ErosionPainterTutorialStep`). No level is ever gated by payment: a
// locked level is one not yet unlocked (FR-R02G2305-006). New actions:
//   level.select [1…100]           an open level, fresh, in campaign mode (`r02-g23.locked` otherwise);
//   mode.daily [year, month, day]  the date's daily level ((days from 2026-01-01 × 7) mod 100 + 1), fresh
//                                  (`r02-g23.date` for an impossible date); a daily level still locked in the campaign
//                                  is playable and is not opened;
//   mode.practice                  the current level fresh with the budget raised to 24 (a copy of the level);
//   mode.campaign                  the current level fresh in campaign mode (the frontier when it is not open);
//   tutorial.dismiss               the tutorial ends for this opening (the shown epoch and the preview are kept).
// Non-whole values of the new controls are refused `r02-g23.not-whole`. Choosing a level or a mode starts a fresh play:
// the left level's records are dropped, the epochs run shown, the tutorial at its first step, and the tool, the
// preview, the inspection and the orbit at their defaults (as at an opening). `level.next` (above) moves to the next
// open level in campaign mode and is refused with `r02-g23.locked` when there is none (100 no longer wraps to 1). A win
// (the play reaching `won` on an accepted `erosion.run` or redo) records
// `progress.record(level:actionsSpent:certified:mode:)` with the actions spent (`ErosionPainterProgress.actionsSpent`:
// every accepted raise, lower, spillway, rain and clearRain record, undone ones included) against the certified plan's
// action count (`certifiedActionCount`): campaign opens the next level, daily records the level's best result and stars
// and opens nothing, practice records nothing. The certified plan (`certifiedPlan`: the certified witness's arrangement
// actions, without the run) feeds the hints (`hint(level:)`) and the stars. A fresh opening of level N (prepare,
// reset) has levels 1 … N open and no won levels. The tutorial starts at `ErosionPainterTutorialStep.initial(level:)`
// at every opening (levels 1 … 3 in every mode) and is advanced after every accepted raise, lower, spillway, rain,
// clear, run, undo and redo by `advanced(afterAction:actionsThisOpening:ended:)` (afterAction for an arrangement
// action, the actions this opening counted as for the stars, ended when the play is won or failed — an undo never ends
// it, a redo only when it restores a won or failed moment), never back; `erosion.show` never moves it. The shown epoch,
// the quality tier, the tool, the preview, the inspected cell and the orbit stay presentation. Digest
// "r02-g23.erosion-painter.v2": level, play fingerprint, progress and mode (never the tutorial step or the presentation
// state). Snapshot schema 2: `{"level", "mode", "progress", "records", "tutorial"}` with sorted keys; schema-1 payloads
// migrate (no won levels, levels 1 … the restored level open, campaign mode, the tutorial at its first step — `shape`
// on levels 1 … 3, else `done`); a damaged payload (invalid progress — a frontier or a won level outside 1 … 100, stars
// outside 1 … 3, actions below 1 —, an unknown mode or tutorial step, a daily mode naming another level) throws
// `.damaged`, a level outside 1 … 100 `.levelNumber`, a trace the kernel refuses `.kernel`; an envelope of a newer
// schema is refused by the engine. Modelled on feature 515's `MyceliumArchitectExperienceCore`.
//
// Feature 527 (R02-G23-07) T-R02G2307-003 (FR-R02G2307-001 … 009; clarifications Q1–Q5; research R2 … R12): a campaign
// or daily win records its winning trace (`ErosionPainterReconciliation.netTrace` of the play's records: the effective
// raise, lower, spillway, rain and clearRain actions, an undone action left out unless redone, then the run) as a
// verified result; restore reconciles every result (`ErosionPainterReconciliation.reconcile`, the frontier as saved)
// and exposes `reconciliationDropped` (not digested, not in `==`); the replay mode `replay(level)` plays a verified
// trace action by action:
//   replay.start [1…100]  a fresh play of that level in mode `replay(level)` (campaign budget) with the epochs run
//                         shown and the tutorial done (`r02-g23.no-replay` without a verified result with a trace);
//                         during a replay it restarts it;
//   replay.step           the next action of the trace, a raise, lower, spillway, rain or clearRain or finally the run
//                         (`r02-g23.replay-end` after the last or once the run ended; `r02-g23.no-replay` outside
//                         replay); after a step the epochs run are shown, as after any accepted action;
//   replay.stop           campaign at that level, the frontier when it is not open (`r02-g23.no-replay` outside
//                         replay);
//   settings.sound [0…1]  the sound choice: 1 on, 0 off; whole (`r02-g23.not-whole`); allowed in every mode; the
//                         shown epoch and the preview are kept.
// In replay every other action except `tutorial.dismiss`, `erosion.show` (presentation, so the player can scrub the
// epochs at any step) and `settings.sound` is refused with `r02-g23.replay`, and nothing is recorded. A restored replay
// whose raise, lower, spillway, rain, clearRain and run records are not exactly the first actions of its level's
// verified trace (in order, no undo or redo) is refused as `damaged`; a restored replay whose result did not survive
// reconciliation, or was never verified, returns to campaign at that level (the frontier when it is not open). Digest
// "r02-g23.erosion-painter.v3" (the same parts as v2, the progress now with traces; never the tutorial step, the shown
// epoch, the sound choice or the dropped count); snapshot schema 3 `{"level", "mode", "progress", "records", "sound",
// "tutorial"}` (results carry `trace` and `verified`), migrating 1 → 2 → 3 (2 → 3: every result an empty trace and
// `verified` false, sound off). The snapshot always writes the `"sound"` key; a result's `trace` and `verified` keys
// follow `ErosionPainterProgress`'s encoding (written when the trace is not empty or the result is verified; the
// decoder reads both forms). A refused restore throws `ErosionPainterRestoreRefusal`, whose reason the caller keeps for
// diagnostics (FR-R02G2307-009). Modelled on feature 517's `MyceliumArchitectExperienceCore`.
import Foundation
import Synchronization
import VisualCoreDiagnostics
import VisualCoreExperience
import VisualCorePersistence

/// The rule codes of Erosion Painter's adapter refusals (feature 523; `locked` and `date` since feature 525;
/// `noReplay`, `replayEnd` and `replay` since feature 527).
public enum ErosionPainterExperienceRule {
    /// A value that must be a whole number (a column, a row, an epoch, a level or a date part) and is not.
    public static let notWhole = "r02-g23.not-whole"
    /// A shown epoch above the epochs run within the declared range 0 … 32 (`erosion.show`).
    public static let epoch = "r02-g23.epoch"
    /// A level that is not open yet, or no next open level (feature 525). Never a payment gate.
    public static let locked = "r02-g23.locked"
    /// An impossible calendar date (`mode.daily`, feature 525).
    public static let date = "r02-g23.date"
    /// No verified result with a trace to replay, or a replay control outside replay (feature 527).
    public static let noReplay = "r02-g23.no-replay"
    /// The replay has no further action: the trace is over or the run ended (feature 527).
    public static let replayEnd = "r02-g23.replay-end"
    /// An action that is not allowed during replay (feature 527).
    public static let replay = "r02-g23.replay"
}

/// Why a saved Erosion Painter state was refused on restore (feature 523). A refused restore changes nothing.
public enum ErosionPainterRestoreRefusal: Error, Equatable, Sendable {
    /// The payload is not the JSON object of its schema, a field has the wrong type, or the progress, the mode or the
    /// tutorial step is invalid (feature 525).
    case damaged
    /// The level number is outside 1 … 100; the value is that number.
    case levelNumber(Int)
    /// The kernel refused the level's generation or the record trace; the value is that refusal.
    case kernel(ErosionPainterError)
}

/// The state of Erosion Painter as an experience (see the file header). Snapshot schema 3.
public struct ErosionPainterExperienceCore: ExperienceCore, Equatable {
    /// The experience's id in the catalog.
    public static let experienceID = "r02-g23.erosion-painter"
    /// The snapshot schema this build writes.
    public static let schemaVersion = 3
    /// The digest's domain string (schema 3, feature 527).
    public static let digestDomain = "r02-g23.erosion-painter.v3"
    /// The action ids in declaration order.
    public static let actionIDs = ["cell.raise", "cell.lower", "cell.spillway", "cell.rain", "cell.clear",
                                   "erosion.run", "play.undo", "play.redo", "level.next", "erosion.show",
                                   "level.select", "mode.daily", "mode.practice", "mode.campaign", "tutorial.dismiss",
                                   "replay.start", "replay.step", "replay.stop", "settings.sound"]
    /// The declared range of `settings.sound`: 0 off, 1 on (feature 527).
    public static let soundRange: ClosedRange<Int> = 0...1
    /// The budget of a practice play: the kernel's maximum (`ErosionPainterMode.practiceBudget`, 24).
    public static let practiceBudget: Int = ErosionPainterMode.practiceBudget
    /// The level numbers of the catalog.
    public static let levelNumbers: ClosedRange<Int> = 1...100
    /// The declared range of a column or a row: 0 … `ErosionPainterLevel.sides` upper bound − 1 (0 … 15).
    public static let cellRange: ClosedRange<Int> = 0...(ErosionPainterLevel.sides.upperBound - 1)
    /// The declared range of a shown epoch: 0 … `ErosionPainterLevel.epochRange` upper bound (0 … 32).
    public static let epochRange: ClosedRange<Int> = 0...ErosionPainterLevel.epochRange.upperBound
    /// The outcome code of a won play.
    public static let wonCode = "won"
    /// The outcome code of a failed play.
    public static let failedCode = "failed"

    /// The number of the certified level being played (1 … 100).
    public private(set) var levelNumber: Int
    /// The kernel's play of that level (of its practice copy in practice mode).
    public private(set) var play: ErosionPainterPlay
    /// The player's progress (feature 525): in the digest, the snapshot and `==`.
    public private(set) var progress: ErosionPainterProgress
    /// The mode (feature 525): in the digest, the snapshot and `==`.
    public private(set) var mode: ErosionPainterMode
    /// The tutorial step (feature 525): in the snapshot and `==`, not in the digest.
    public private(set) var tutorial: ErosionPainterTutorialStep
    /// The certified plan of the current level: its certified witness's arrangement actions without the closing run
    /// (1, 2, 3, 3 or 4 by band), which the hints follow and the stars count against (feature 525). Derived from the
    /// level number.
    public private(set) var certifiedPlan: [ErosionPainterAction]
    /// The shown epoch, 0 … the epochs run; presentation only — not in the digest, the snapshot payload or `==`.
    public private(set) var shownEpoch: Int
    /// The level number the seed chose; a reset returns to it. Derived from the seed, so not in the digest or `==`.
    public let openingNumber: Int
    /// The opening state; a reset returns to it. Derived from the seed, so not in the digest or `==`.
    private let opening: Opening
    /// The host quality tier (0 = level-0, the best, … 2, clamped); presentation only — not in the digest, the snapshot
    /// or `==`.
    public private(set) var qualityTier = 0
    /// The tool (feature 524); presentation only — not in the digest, the snapshot payload or `==`.
    public private(set) var tool: ErosionPainterTool = .raise
    /// The previewed change (feature 524); presentation only — not in the digest, the snapshot payload or `==`.
    public private(set) var preview: ErosionPainterPreview? = nil
    /// The inspected cell (feature 524); presentation only — not in the digest, the snapshot payload or `==`.
    public private(set) var inspected: ErosionPainterCell? = nil
    /// The view orbit, clamped (feature 524); presentation only — not in the digest, the snapshot payload or `==`.
    public private(set) var orbit: ErosionPainterViewOrbit = .authored
    /// How many saved results the last restore dropped because they did not verify (feature 527); not in the digest,
    /// the snapshot or `==`. 0 at an opening.
    public private(set) var reconciliationDropped = 0
    /// The player's sound choice (feature 527), set by `settings.sound`: in the snapshot (key `"sound"`) and `==`,
    /// never in the digest; off at an opening, after a reset and in a migrated save.
    public private(set) var soundOn = false

    /// What a reset restores (feature 525).
    struct Opening: Sendable {
        /// The fresh play of the opening level.
        let play: ErosionPainterPlay
        /// The opening progress: levels 1 … the opening level open, none won.
        let progress: ErosionPainterProgress
        /// The opening level's initial tutorial step.
        let tutorial: ErosionPainterTutorialStep
        /// The opening level's certified plan (arrangement actions, without the run).
        let certifiedPlan: [ErosionPainterAction]
    }

    /// A state playing `play` of level `levelNumber` with `progress`, `mode` and `tutorial` and the epochs run shown,
    /// whose reset returns to `opening` of `openingNumber`.
    init(levelNumber: Int, play: ErosionPainterPlay, progress: ErosionPainterProgress, mode: ErosionPainterMode,
         tutorial: ErosionPainterTutorialStep, certifiedPlan: [ErosionPainterAction], openingNumber: Int,
         opening: Opening) {
        self.levelNumber = levelNumber
        self.play = play
        self.progress = progress
        self.mode = mode
        self.tutorial = tutorial
        self.certifiedPlan = certifiedPlan
        self.shownEpoch = play.report.epochs.count
        self.openingNumber = openingNumber
        self.opening = opening
    }

    // MARK: Teaching and progression (feature 525)

    /// The certified plan's action count of the current level (raise, lower, spillway, rain and clearRain actions, the
    /// run excluded: 1, 2, 3, 3 or 4 by band), against which a win's stars are counted.
    public var certifiedActionCount: Int { certifiedPlan.count }

    /// The difficulty band (1 … 5) of the current level: 20 levels per band, the certified difficulty bands
    /// (`ErosionPainterProgress.band(of:)`).
    public var band: Int { ErosionPainterProgress.band(of: levelNumber) }

    /// The hint at `level` (1 … 3) for the current play against the certified plan
    /// (`ErosionPainterHints.hint(level:play:certified:)`); nil when the play is won or not playing (a failed play
    /// gives the retry advice). Reads only; it may search up to `ErosionPainterHints.workBound` arrangements, so the
    /// presenter runs it off the main actor.
    public func hint(level: Int) -> ErosionPainterHint? {
        ErosionPainterHints.hint(level: level, play: play, certified: certifiedPlan)
    }

    /// The explanation of the play's failure (`ErosionPainterFailureExplanation(play:)`); nil unless it failed.
    public var failureExplanation: ErosionPainterFailureExplanation? {
        ErosionPainterFailureExplanation(play: play)
    }

    /// The arrangement actions of `generated`'s certified plan: its solution's actions without the closing run.
    public static func arrangementPlan(of generated: ErosionPainterGeneratedLevel) -> [ErosionPainterAction] {
        var actions: [ErosionPainterAction] = []
        for action in generated.solution.actions where action != .run { actions.append(action) }
        return actions
    }

    /// The level number a seed chooses: `seed % 100 + 1`.
    public static func levelNumber(forSeed seed: UInt64) -> Int {
        Int(seed % UInt64(levelNumbers.count)) + 1
    }

    /// The certified level of manifest number `number` (1 … 100).
    ///
    /// - Throws: `.level("number")` for a number outside 1 … 100; the generator's `.generation(number)`.
    public static func level(number: Int) throws(ErosionPainterError) -> ErosionPainterLevel {
        try generated(number: number).level
    }

    /// The certified levels prepared so far, by manifest number: certification runs the solver, so each level is
    /// certified once per process, and only when first asked for.
    private static let generatedCache = Mutex<[Int: ErosionPainterGeneratedLevel]>([:])

    /// The certified candidate of each manifest number 1 … 100: the candidates the generator skips before the one it
    /// keeps (each stored witness's `skipped`, `docs/games/erosion-painter/levels/NNN.witness.json`, read 2026-11-28;
    /// recomputed with the generator by `ErosionPainterExperienceCoreTests`).
    public static let certifiedCandidates: [Int] = [
        133, 1, 44, 41, 0, 127, 4, 8, 5, 0, 75, 2, 61, 15, 1, 20, 5, 6, 106, 0,
        46, 1, 119, 646, 14, 38, 170, 38, 50, 13, 256, 5, 407, 10, 4, 68, 73, 88, 167, 4,
        749, 309, 219, 515, 13, 271, 569, 31, 509, 93, 1199, 209, 282, 88, 42, 425, 136, 139, 1838, 115,
        63, 520, 38, 2088, 56, 56, 40, 1226, 599, 27, 224, 325, 211, 33, 97, 499, 128, 2203, 437, 86,
        165, 90, 382, 409, 48, 1061, 164, 55, 26, 7, 233, 518, 1199, 116, 90, 328, 59, 217, 237, 15,
    ]

    /// Candidate `index` of `entry` certified as ``ErosionPainterGenerator/generate(_:previous:)`` certifies a
    /// candidate (the level rules, the solver's minimal plan of the band's length within its work bound and the plan
    /// winning through the play); nil otherwise. The neighbour rule is not checked here: the table names the candidate
    /// the generator kept under it.
    static func certify(_ entry: ErosionPainterManifestEntry, index: Int) -> ErosionPainterGeneratedLevel? {
        ErosionPainterGenerator.candidate(entry, index: index, previous: nil)
    }

    /// The certified level and its plan of manifest number `number` (1 … 100), certified once per process: its
    /// certified candidate (``certifiedCandidates``) is certified directly; the whole catalog is generated only if that
    /// candidate does not certify.
    ///
    /// - Throws: `.level("number")` for a number outside 1 … 100; the generator's `.generation(number)`.
    public static func generated(number: Int) throws(ErosionPainterError) -> ErosionPainterGeneratedLevel {
        guard levelNumbers.contains(number) else { throw .level("number") }
        if let cached = generatedCache.withLock({ $0[number] }) { return cached }
        let entry: ErosionPainterManifestEntry = ErosionPainterManifest.entries[number - 1]
        let fresh: ErosionPainterGeneratedLevel
        if let direct = certify(entry, index: certifiedCandidates[number - 1]) {
            fresh = direct
        } else {
            fresh = try ErosionPainterGenerator.catalog()[number - 1]
        }
        generatedCache.withLock { $0[number] = fresh }
        return fresh
    }

    /// A fresh play of `level` in stage `playing`: begun, with its tutorial dismissed when it has one.
    ///
    /// - Throws: the kernel's refusal of `begin` or `dismissTutorial` (never for a new play).
    public static func freshPlay(of level: ErosionPainterLevel) throws(ErosionPainterError) -> ErosionPainterPlay {
        var play = ErosionPainterPlay(level: level)
        try play.handle(.begin)
        if play.stage == .tutorial { try play.handle(.dismissTutorial) }
        return play
    }

    /// The practice copy of `level` (feature 525): every field kept, the budget raised to ``practiceBudget``.
    ///
    /// - Throws: the kernel's refusal of the copy (never for a certified level).
    public static func practiceLevel(of level: ErosionPainterLevel) throws(ErosionPainterError) -> ErosionPainterLevel {
        try ErosionPainterLevel(id: level.id, seed: level.seed, difficulty: level.difficulty, width: level.width,
                                height: level.height, heights: level.heights, floor: level.floor,
                                ceiling: level.ceiling, outlets: level.outlets, ridges: level.ridges,
                                basin: level.basin, canyon: level.canyon, drainageTolerance: level.drainageTolerance,
                                depthTolerance: level.depthTolerance, editable: level.editable,
                                reserve: level.reserve, maxClouds: level.maxClouds, fixedRain: level.fixedRain,
                                rainAmount: level.rainAmount, erosionRate: level.erosionRate,
                                capacity: level.capacity, epochs: level.epochs,
                                budget: ErosionPainterMode.practice.budget(base: level.budget),
                                tutorial: level.tutorial, rainSites: level.rainSites)
    }

    /// The level a play of `certified` in `mode` uses: the practice copy in practice mode, otherwise the certified
    /// level.
    ///
    /// - Throws: as ``practiceLevel(of:)``.
    static func playedLevel(of certified: ErosionPainterGeneratedLevel, mode: ErosionPainterMode)
        throws(ErosionPainterError) -> ErosionPainterLevel {
        mode == .practice ? try practiceLevel(of: certified.level) : certified.level
    }

    /// The opening state of manifest number `number`: a play begun and past the kernel's tutorial stage, ready to
    /// accept actions, with the epochs run shown; campaign mode, levels 1 … `number` open, none won, the tutorial at
    /// its first step (feature 525).
    ///
    /// - Throws: as ``level(number:)``.
    public static func opening(number: Int) throws(ErosionPainterError) -> ErosionPainterExperienceCore {
        let certified: ErosionPainterGeneratedLevel = try generated(number: number)
        let play: ErosionPainterPlay = try freshPlay(of: certified.level)
        var progress: ErosionPainterProgress = ErosionPainterProgress()
        progress.open(through: number)
        let tutorial: ErosionPainterTutorialStep = ErosionPainterTutorialStep.initial(level: number)
        let plan: [ErosionPainterAction] = arrangementPlan(of: certified)
        let opening: Opening = Opening(play: play, progress: progress, tutorial: tutorial, certifiedPlan: plan)
        return ErosionPainterExperienceCore(levelNumber: number, play: play, progress: progress, mode: .campaign,
                                            tutorial: tutorial, certifiedPlan: plan, openingNumber: number,
                                            opening: opening)
    }

    // MARK: Scene snapshots

    /// An immutable copy of the play (the level; the arrangement; the report; the epochs run and the shown epoch with
    /// its heights, drains, flow, sediment and ledger; the fit scale, the failure, the stage, the actions left and the
    /// budget) with the level number, for drawing at the presenter's presentation time `time` (a non-finite or
    /// negative time becomes 0). Reads only; the state and its digest do not change.
    public func snapshot(time: Double) -> ErosionPainterSceneSnapshot {
        ErosionPainterSceneSnapshot(play: play, shownEpoch: shownEpoch, levelNumber: levelNumber, time: time)
            .presenting(tool: tool, preview: preview, inspected: inspected, orbit: orbit)
    }

    /// The snapshot the renderer reads at presentation time 0 (``snapshot(time:)``); the presenter supplies its own
    /// time through ``snapshot(time:)``.
    public var snapshotForRendering: ErosionPainterSceneSnapshot { snapshot(time: 0) }

    /// The tier the host quality tier draws: `ErosionPainterTier.of(qualityTier)` (both ordered richest first).
    public var renderTier: ErosionPainterTier { ErosionPainterTier.of(qualityTier) }

    // MARK: Presentation state (feature 524)

    /// The kernel's erosion report of the arrangement `actions` would make applied in turn (one action, or a clear
    /// then a rain), or the first refusal the play would give them, in the play's order (`.stage` outside `playing`;
    /// per action the change rule `ErosionPainterPlay.changed`, then `.budget` when fewer actions are left than it
    /// previews), through ``ErosionPainterPreview/of(_:level:arrangement:stage:actionsLeft:)`` —
    /// `ErosionPainterPlay.changed` and `ErosionPainterErosion.report`, never a second implementation. Reads only: the
    /// state, its digest and the preview do not change.
    public func previewReport(_ actions: [ErosionPainterAction]) -> Result<ErosionPainterReport, ErosionPainterError> {
        let previewed: ErosionPainterPreview = ErosionPainterPreview.of(
            actions, level: play.level, arrangement: play.arrangement, stage: play.stage,
            actionsLeft: play.actionsLeft)
        switch previewed.outcome {
        case .accepted(_, let report): return .success(report)
        case .refused(let error): return .failure(error)
        }
    }

    /// Chooses `tool`; the state and its digest do not change.
    public mutating func setTool(_ tool: ErosionPainterTool) {
        self.tool = tool
    }

    /// Previews `actions` (``ErosionPainterPreview/of(_:level:arrangement:stage:actionsLeft:)`` of the play); the
    /// state and its digest do not change.
    public mutating func setPreview(_ actions: [ErosionPainterAction]) {
        preview = ErosionPainterPreview.of(actions, level: play.level, arrangement: play.arrangement,
                                           stage: play.stage, actionsLeft: play.actionsLeft)
    }

    /// Clears the preview; the state and its digest do not change.
    public mutating func clearPreview() {
        preview = nil
    }

    /// Inspects `cell` (nil, or a cell off the board, clears the inspection); the state and its digest do not change.
    public mutating func inspect(_ cell: ErosionPainterCell?) {
        if let target = cell, play.level.contains(target) {
            inspected = target
        } else {
            inspected = nil
        }
    }

    /// Sets the view orbit (clamped); the state and its digest do not change.
    public mutating func setOrbit(_ orbit: ErosionPainterViewOrbit) {
        self.orbit = orbit.clamped()
    }

    /// Returns to the authored view; the state and its digest do not change.
    public mutating func resetView() {
        orbit = .authored
    }

    /// The tool, the preview, the inspection and the orbit back to their defaults (an opening, `level.next`, a level
    /// or mode chosen, reset).
    mutating func resetPresentation() {
        tool = .raise
        preview = nil
        inspected = nil
        orbit = .authored
    }

    // MARK: Quality

    /// Three quality tiers: level-0 (richest) … level-2 (cheapest), as many as `ErosionPainterTier.all`.
    public static var qualityTiers: Int { ErosionPainterTier.all.count }

    /// One level per host tier, best first, named as `ErosionPainterTier.all` (research R13): the element share is the
    /// weather particles over the best tier's (1, 0.5, 0), the iteration share the sub-quads per side over the best
    /// tier's (1, 0.5, 0.25), the effect passes the glow shells (2, 1, 0); every level draws at the full resolution.
    public static var qualityProfile: QualityProfile {
        let best: ErosionPainterTier = ErosionPainterTier.all[0]
        var levels: [QualityLevel] = []
        for hostTier in 0..<ErosionPainterTier.all.count {
            let tier: ErosionPainterTier = ErosionPainterTier.of(hostTier)
            levels.append(QualityLevel(name: tier.name, resolutionShare: 1,
                                       elementShare: Double(tier.particles) / Double(best.particles),
                                       iterationShare: Double(tier.subdivisions) / Double(best.subdivisions),
                                       effectPasses: tier.glowShells))
        }
        return (try? QualityProfile(levels: levels)) ?? .uniform(levels: levels.count)
    }

    /// Stores `tier` clamped to 0 ..< `qualityTiers`; the state and its digest do not change.
    public mutating func setQualityTier(_ tier: Int) {
        qualityTier = min(max(tier, 0), Self.qualityTiers - 1)
    }

    /// Equal states: the level number, the play, the progress, the mode, the tutorial step and the sound choice (not
    /// the shown epoch, the quality tier, the dropped count, the opening level or the presentation state of feature
    /// 524).
    public static func == (lhs: ErosionPainterExperienceCore, rhs: ErosionPainterExperienceCore) -> Bool {
        lhs.levelNumber == rhs.levelNumber && lhs.play == rhs.play && lhs.progress == rhs.progress
            && lhs.mode == rhs.mode && lhs.tutorial == rhs.tutorial && lhs.soundOn == rhs.soundOn
    }

    // MARK: Contract

    /// Schema 3 with the steps 1 → 2 (``migratedToSchemaTwo(_:)``) and 2 → 3 (``migratedToSchemaThree(_:)``,
    /// feature 527); a payload that does not decode is refused.
    public static var migrations: MigrationChain {
        MigrationChain(currentVersion: schemaVersion, steps: [1: { payload in try migratedToSchemaTwo(payload) },
                                                             2: { payload in try migratedToSchemaThree(payload) }])
    }

    /// The schema-3 object of a schema-2 object (feature 527): every won result gains an empty `trace` and `verified`
    /// false, and the sound choice is off.
    ///
    /// - Throws: ``ErosionPainterRestoreRefusal/damaged`` when `object` has no progress with a solved list.
    public static func migratedToSchemaThree(_ object: [String: Any]) throws -> [String: Any] {
        guard var progress = object["progress"] as? [String: Any], let solved = progress["solved"] as? [Any] else {
            throw ErosionPainterRestoreRefusal.damaged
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

    /// The schema-2 object of a schema-1 object `{"level", "records"}` (feature 525): no won levels with levels 1 … the
    /// restored level open, campaign mode, no tutorial key (restore starts the tutorial at its first step: `shape` on
    /// the tutorial levels 1 … 3, else `done`).
    ///
    /// - Throws: ``ErosionPainterRestoreRefusal/damaged`` when `object` is not a schema-1 object.
    public static func migratedToSchemaTwo(_ object: [String: Any]) throws -> [String: Any] {
        guard let level = object["level"] as? Int, object["records"] is [Any] else {
            throw ErosionPainterRestoreRefusal.damaged
        }
        var progress: ErosionPainterProgress = ErosionPainterProgress()
        progress.open(through: level)
        var migrated: [String: Any] = object
        migrated["progress"] = try JSONSerialization.jsonObject(with: try payloadEncoder().encode(progress))
        migrated["mode"] = try JSONSerialization.jsonObject(
            with: try payloadEncoder().encode(ErosionPainterMode.campaign))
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
        ExperienceControl(id: "cell.raise", ranges: [declared(cellRange), declared(cellRange)]),
        ExperienceControl(id: "cell.lower", ranges: [declared(cellRange), declared(cellRange)]),
        ExperienceControl(id: "cell.spillway", ranges: [declared(cellRange), declared(cellRange)]),
        ExperienceControl(id: "cell.rain", ranges: [declared(cellRange), declared(cellRange)]),
        ExperienceControl(id: "cell.clear", ranges: [declared(cellRange), declared(cellRange)]),
        ExperienceControl(id: "erosion.run"),
        ExperienceControl(id: "play.undo"),
        ExperienceControl(id: "play.redo"),
        ExperienceControl(id: "level.next"),
        ExperienceControl(id: "erosion.show", ranges: [declared(epochRange)]),
        ExperienceControl(id: "level.select", ranges: [declared(levelNumbers)]),
        ExperienceControl(id: "mode.daily", ranges: [declared(ErosionPainterProgress.dailyYears), 1...12, 1...31]),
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

    /// The nineteen controls with their declared ranges (see the file header); `erosion.run`, `play.undo`,
    /// `play.redo`, `level.next`, `mode.practice`, `mode.campaign`, `tutorial.dismiss`, `replay.step` and `replay.stop`
    /// take no values.
    public static var controls: [ExperienceControl] { declaredControls }

    /// The opening state of level `seed % 100 + 1`, in stage `playing` with the epochs run shown; no clock is read.
    ///
    /// - Throws: `ExperienceFailure` with the kernel's reason code when the level cannot be certified.
    public static func prepare(seed: UInt64) async throws -> ErosionPainterExperienceCore {
        try Task.checkCancellation()
        let number: Int = levelNumber(forSeed: seed)
        do throws(ErosionPainterError) {
            return try opening(number: number)
        } catch {
            throw ExperienceFailure(code: error.reasonCode, message: "Erosion Painter level \(number): \(error)")
        }
    }

    /// A host step changes nothing: the erosion changes only on an action, and the water dashes move with the
    /// presenter's time, not the state (the shown epoch is never advanced by time).
    public mutating func update(step: Int) {}

    /// The kernel action of an arrangement control's or the run's whole values (in the declared ranges); nil for any
    /// other control.
    static func kernelAction(_ control: String, _ values: [Int]) -> ErosionPainterAction? {
        switch control {
        case "cell.raise": .raise(ErosionPainterCell(column: values[0], row: values[1]))
        case "cell.lower": .lower(ErosionPainterCell(column: values[0], row: values[1]))
        case "cell.spillway": .spillway(ErosionPainterCell(column: values[0], row: values[1]))
        case "cell.rain": .rain(ErosionPainterCell(column: values[0], row: values[1]))
        case "cell.clear": .clearRain(ErosionPainterCell(column: values[0], row: values[1]))
        case "erosion.run": .run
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
                return .rejected(.rule(code: ErosionPainterExperienceRule.notWhole))
            }
            values.append(whole)
        }
        // Feature 527: during a replay only the replay controls, `tutorial.dismiss`, `erosion.show` and
        // `settings.sound`.
        if case .replay = mode, !Self.replayControls.contains(action.control) {
            return .rejected(.rule(code: ErosionPainterExperienceRule.replay))
        }
        do throws(ErosionPainterError) {
            if let kernel = Self.kernelAction(action.control, values) {
                try play.apply(kernel, expecting: play.fingerprint)
                if case .run = kernel {
                    advanceTutorial(afterAction: false)
                    recordIfWon()
                } else {
                    advanceTutorial(afterAction: true)
                }
            } else {
                switch action.control {
                case "play.undo":
                    try play.undo()
                    advanceTutorial(afterAction: false)
                case "play.redo":
                    try play.redo()
                    advanceTutorial(afterAction: false)
                    recordIfWon()
                case "erosion.show":
                    // Presentation only: the play and the digest do not change, and the kernel is not consulted.
                    guard values[0] <= play.report.epochs.count else {
                        return .rejected(.rule(code: ErosionPainterExperienceRule.epoch))
                    }
                    shownEpoch = values[0]
                    return .accepted
                case "level.next":
                    // The next open level in campaign mode; no wrap from 100 to 1 (feature 525).
                    guard let next = progress.nextOpen(after: levelNumber) else {
                        return .rejected(.rule(code: ErosionPainterExperienceRule.locked))
                    }
                    try open(number: next, mode: .campaign)
                case "level.select":
                    guard progress.isOpen(values[0]) else {
                        return .rejected(.rule(code: ErosionPainterExperienceRule.locked))
                    }
                    try open(number: values[0], mode: .campaign)
                case "mode.daily":
                    guard let daily = ErosionPainterProgress.dailyLevel(year: values[0], month: values[1],
                                                                        day: values[2]) else {
                        return .rejected(.rule(code: ErosionPainterExperienceRule.date))
                    }
                    try open(number: daily, mode: .daily(level: daily))
                case "mode.practice":
                    try open(number: levelNumber, mode: .practice)
                case "mode.campaign":
                    try open(number: progress.isOpen(levelNumber) ? levelNumber : progress.frontier, mode: .campaign)
                case "replay.start":
                    // Feature 527: a verified result with a trace; during a replay this restarts it.
                    guard canReplay(level: values[0]) else {
                        return .rejected(.rule(code: ErosionPainterExperienceRule.noReplay))
                    }
                    try open(number: values[0], mode: .replay(level: values[0]))
                    tutorial = .done
                case "replay.step":
                    guard case .replay(let level) = mode, let result = progress.solved[level], result.verified else {
                        return .rejected(.rule(code: ErosionPainterExperienceRule.noReplay))
                    }
                    // Replay never undoes, so each trace action made exactly one raise, lower, spillway, rain,
                    // clearRain or run record (the fresh play's begin and tutorial records are not counted).
                    let index: Int = replayPosition
                    guard play.stage == .playing, index < result.trace.count else {
                        return .rejected(.rule(code: ErosionPainterExperienceRule.replayEnd))
                    }
                    try play.apply(result.trace[index], expecting: play.fingerprint)
                case "replay.stop":
                    guard case .replay(let level) = mode else {
                        return .rejected(.rule(code: ErosionPainterExperienceRule.noReplay))
                    }
                    try open(number: progress.isOpen(level) ? level : progress.frontier, mode: .campaign)
                case "settings.sound":
                    // Feature 527: the sound choice; the play, the shown epoch and the preview do not change.
                    soundOn = values[0] == 1
                    return .accepted
                default:   // tutorial.dismiss: the play, the shown epoch and the preview do not change.
                    tutorial = tutorial.dismissed()
                    return .accepted
                }
            }
        } catch {
            return .rejected(.rule(code: error.reasonCode))
        }
        // Every accepted action but `erosion.show` shows the epochs run again, and its preview is gone.
        shownEpoch = play.report.epochs.count
        preview = nil
        return .accepted
    }

    /// `value` as an `Int` when it is a finite whole number; nil otherwise.
    static func whole(_ value: Double) -> Int? {
        guard value.isFinite, value == value.rounded() else { return nil }
        return Int(value)
    }

    /// Advances the tutorial step after an accepted raise, lower, spillway, rain, clear, run, undo or redo
    /// (`ErosionPainterTutorialStep.advanced(afterAction:actionsThisOpening:ended:)`): `afterAction` for an
    /// arrangement action, the actions this opening counted as for the stars (`ErosionPainterProgress.actionsSpent`,
    /// undone ones included), ended when the play is won or failed (never after an undo, which always lands on a moment
    /// before the end; after a redo only when it restores a won or failed moment). Never back.
    private mutating func advanceTutorial(afterAction: Bool) {
        guard tutorial != .done else { return }
        let ended: Bool = play.stage == .won || play.stage == .failed
        tutorial = tutorial.advanced(afterAction: afterAction,
                                     actionsThisOpening: ErosionPainterProgress.actionsSpent(play), ended: ended)
    }

    /// A fresh play of manifest number `number` in `mode` (the practice copy in practice mode) with the level's first
    /// tutorial step, the epochs run shown and the presentation state at its defaults (feature 524); the records of
    /// the level left are dropped. Changes nothing when the kernel refuses.
    private mutating func open(number: Int, mode: ErosionPainterMode) throws(ErosionPainterError) {
        let certified: ErosionPainterGeneratedLevel = try Self.generated(number: number)
        let fresh: ErosionPainterPlay = try Self.freshPlay(of: try Self.playedLevel(of: certified, mode: mode))
        levelNumber = number
        play = fresh
        self.mode = mode
        certifiedPlan = Self.arrangementPlan(of: certified)
        tutorial = ErosionPainterTutorialStep.initial(level: number)
        shownEpoch = play.report.epochs.count
        resetPresentation()
    }

    /// After an accepted action that won the play: records the actions spent
    /// (`ErosionPainterProgress.actionsSpent(_:)`) against the certified plan's action count in the current mode
    /// (campaign opens the next level; daily records the best result and stars and opens nothing; practice records
    /// nothing). A won play is final, so a win is recorded once.
    private mutating func recordIfWon() {
        guard play.stage == .won else { return }
        if case .replay = mode { return }
        progress.record(level: levelNumber, actionsSpent: ErosionPainterProgress.actionsSpent(play),
                        certified: certifiedActionCount, mode: mode, trace: winningTrace)
    }

    /// The controls accepted during replay (feature 527): the replay controls, `tutorial.dismiss` and `erosion.show`
    /// (presentation) and `settings.sound`.
    public static let replayControls: Set<String> = ["replay.start", "replay.step", "replay.stop", "tutorial.dismiss",
                                                     "erosion.show", "settings.sound"]

    /// The winning trace of the current play (feature 527): its effective raise, lower, spillway, rain and clearRain
    /// actions in order, then the run (``ErosionPainterReconciliation/netTrace(_:)``), never an undo or a redo.
    var winningTrace: [ErosionPainterAction] { ErosionPainterReconciliation.netTrace(play.records) }

    /// The number of raise, lower, spillway, rain, clearRain and run records among `records` (feature 527): in a
    /// replay, the trace actions applied so far.
    static func actionRecordCount(_ records: [ErosionPainterRecord]) -> Int {
        var count: Int = 0
        for record in records {
            switch record.kind {
            case .raise, .lower, .spillway, .rain, .clearRain, .run: count += 1
            case .undo, .redo, .begin, .dismissTutorial, .pause, .resume, .showResult: break
            }
        }
        return count
    }

    /// Whether `replay.start` can start a replay of `level`: a verified result with a trace is stored for it (feature
    /// 527). Reads only.
    public func canReplay(level: Int) -> Bool {
        guard let result = progress.solved[level] else { return false }
        return result.verified && !result.trace.isEmpty
    }

    /// Whether the mode is a replay (feature 527).
    public var isReplaying: Bool {
        if case .replay = mode { return true }
        return false
    }

    /// In a replay, the trace actions applied so far (0 … ``replayLength``); 0 outside a replay (feature 527).
    public var replayPosition: Int {
        guard isReplaying else { return 0 }
        return Self.actionRecordCount(play.records)
    }

    /// In a replay, the length of the replayed trace (its arrangement actions and the run); 0 outside a replay
    /// (feature 527).
    public var replayLength: Int {
        guard case .replay(let level) = mode else { return 0 }
        return progress.solved[level]?.trace.count ?? 0
    }

    /// Back to the opening state the seed chose (levels 1 … the opening level open, none won, campaign mode, the
    /// tutorial at its first step, the epochs run shown, sound off — feature 527) with the presentation state at its
    /// defaults (feature 524); the quality tier and the dropped count, which are not state, are kept.
    public mutating func reset() {
        levelNumber = openingNumber
        play = opening.play
        progress = opening.progress
        mode = .campaign
        tutorial = opening.tutorial
        certifiedPlan = opening.certifiedPlan
        shownEpoch = play.report.epochs.count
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

    /// "r02-g23.erosion-painter.v3", then the level number, the play's fingerprint (actions spent, clouds, edits,
    /// failure, level, schema, stage), the progress (with its traces and verified flags) and the mode (their sorted
    /// JSON); never the tutorial step, the shown epoch, the sound choice, the dropped count, the presentation state,
    /// the quality tier or a time.
    public func writeDigest(into builder: inout DigestBuilder) throws(DigestError) {
        builder.add(Self.digestDomain)
        builder.add(levelNumber)
        // The play's fingerprint and not its record history, so undo restores the earlier digest exactly; never the
        // shown epoch (presentation) or the tutorial step.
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
        var mode: ErosionPainterMode
        /// The progress.
        var progress: ErosionPainterProgress
        /// The play's records.
        var records: [ErosionPainterRecord]
        /// The tutorial step; nil in a migrated schema-1 payload.
        var tutorial: ErosionPainterTutorialStep?
        /// The sound choice (feature 527); nil (off) in a payload written before schema 3.
        var sound: Bool?
    }

    /// The JSON object `{"level", "mode", "progress", "records", "sound", "tutorial"}` with sorted keys and unescaped
    /// slashes.
    public func snapshotPayload() throws -> Data {
        try Self.payloadEncoder().encode(Payload(level: levelNumber, mode: mode, progress: progress,
                                                 records: play.records, tutorial: tutorial, sound: soundOn))
    }

    /// The core of `payload` (schema 3): the records replayed on a fresh play of the saved level (the practice copy in
    /// practice mode) with the saved progress (reconciled, feature 527: results that do not replay are dropped and
    /// counted in ``reconciliationDropped``; the frontier as saved), mode, tutorial step (the first step when absent)
    /// and sound choice (off when absent), the epochs run shown and the presentation state at its defaults; a saved
    /// replay whose result was dropped or is not verified returns to campaign at that level (the frontier when it is
    /// not open); a reset returns to the opening state `seed` chooses.
    ///
    /// - Throws: ``ErosionPainterRestoreRefusal`` for a damaged payload (invalid progress — a frontier or a won level
    ///   outside 1 … 100, stars outside 1 … 3, actions spent below 1 —, an unknown mode or tutorial step, a daily or
    ///   replay mode naming another level, or a saved replay whose action records are not exactly the first actions of
    ///   its level's verified trace among them), a level number outside 1 … 100 or a level or trace the kernel
    ///   refuses. The caller keeps the refusal's reason for diagnostics (FR-R02G2307-009).
    public static func restore(payload: Data, seed: UInt64) throws -> ErosionPainterExperienceCore {
        guard let decoded = try? JSONDecoder().decode(Payload.self, from: payload) else {
            throw ErosionPainterRestoreRefusal.damaged
        }
        guard levelNumbers.contains(decoded.level) else {
            throw ErosionPainterRestoreRefusal.levelNumber(decoded.level)
        }
        guard decoded.progress.isValid, decoded.mode.isValid else { throw ErosionPainterRestoreRefusal.damaged }
        if case .daily(let daily) = decoded.mode, daily != decoded.level {
            throw ErosionPainterRestoreRefusal.damaged
        }
        if case .replay(let replayed) = decoded.mode, replayed != decoded.level {
            throw ErosionPainterRestoreRefusal.damaged
        }
        // Feature 527: a saved replay's raise, lower, spillway, rain, clearRain and run records are exactly the first
        // actions of its level's saved trace — in order, no undo or redo — or the payload is damaged.
        if case .replay(let replayed) = decoded.mode, let saved = decoded.progress.solved[replayed], saved.verified {
            var applied: [ErosionPainterAction] = []
            for record in decoded.records {
                switch record.kind {
                case .raise, .lower, .spillway, .rain, .clearRain, .run:
                    guard let action = record.action else { throw ErosionPainterRestoreRefusal.damaged }
                    applied.append(action)
                case .undo, .redo:
                    throw ErosionPainterRestoreRefusal.damaged
                case .begin, .dismissTutorial, .pause, .resume, .showResult:
                    continue
                }
            }
            guard applied.count <= saved.trace.count, Array(saved.trace.prefix(applied.count)) == applied else {
                throw ErosionPainterRestoreRefusal.damaged
            }
        }
        do throws(ErosionPainterError) {
            let certified: ErosionPainterGeneratedLevel = try generated(number: decoded.level)
            let play: ErosionPainterPlay = try ErosionPainterPlay.replay(
                level: try playedLevel(of: certified, mode: decoded.mode), records: decoded.records)
            let tutorial: ErosionPainterTutorialStep = decoded.tutorial
                ?? ErosionPainterTutorialStep.initial(level: decoded.level)
            let openingCore: ErosionPainterExperienceCore = try opening(number: levelNumber(forSeed: seed))
            // Feature 527: every saved result is checked by replaying its trace; the frontier stays as saved.
            let reconciled: (progress: ErosionPainterProgress, dropped: Int) =
                ErosionPainterReconciliation.reconcile(decoded.progress)
            var core: ErosionPainterExperienceCore = ErosionPainterExperienceCore(
                levelNumber: decoded.level, play: play, progress: reconciled.progress, mode: decoded.mode,
                tutorial: tutorial, certifiedPlan: arrangementPlan(of: certified),
                openingNumber: openingCore.openingNumber, opening: openingCore.opening)
            core.reconciliationDropped = reconciled.dropped
            core.soundOn = decoded.sound ?? false
            // A replay whose result did not survive the check returns to campaign at that level (or the frontier).
            if case .replay(let level) = decoded.mode, !core.canReplay(level: level) {
                try core.open(number: core.progress.isOpen(level) ? level : core.progress.frontier, mode: .campaign)
            }
            return core
        } catch {
            throw ErosionPainterRestoreRefusal.kernel(error)
        }
    }
}
