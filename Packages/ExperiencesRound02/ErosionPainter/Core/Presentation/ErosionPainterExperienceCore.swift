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
//   level.next                   the next certified level (100 wraps to 1) with a fresh play;
//   erosion.show [0…32]          shows epoch 0 … the epochs run (presentation only; accepted in every stage); an epoch
//                                above the epochs run is refused `r02-g23.epoch` without touching the kernel.
// The declared ranges are column and row 0 … 15 (`ErosionPainterLevel.sides` upper bound − 1) and epoch 0 … 32
// (`ErosionPainterLevel.epochRange` upper bound), so the engine refuses only values outside them and the kernel's and
// the adapter's own codes stay observable (research R11). Outside stage `playing` the kernel refuses an arrangement
// action and the run with `r02-g23.stage`. Every action is applied with the play's fingerprint as the expected one, so
// `r02-g23.stale` cannot arise. A kernel refusal (`ErosionPainterError`) becomes `.rule(code: error.reasonCode)`. A
// refused action changes nothing, the shown epoch included.
//
// Digest ("r02-g23.erosion-painter.v1"): the level number and the play's fingerprint (not its record history, so undo
// restores the earlier digest exactly); never the shown epoch, the quality tier or a time. Snapshot schema 1: the JSON
// object `{"level", "records"}` with sorted keys; restoring replays the records on a fresh play of that level
// (`ErosionPainterPlay.replay`), shows the epochs run and throws `ErosionPainterRestoreRefusal` for a damaged payload, a
// level number outside 1 … 100 or a trace the kernel refuses (a record of a newer schema or of another level's seed
// among them). An envelope of a newer schema is refused by the engine before the core sees it.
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
import Foundation
import Synchronization
import VisualCoreDiagnostics
import VisualCoreExperience
import VisualCorePersistence

/// The rule codes of Erosion Painter's adapter refusals (feature 523).
public enum ErosionPainterExperienceRule {
    /// A value that must be a whole number (a column, a row or an epoch) and is not.
    public static let notWhole = "r02-g23.not-whole"
    /// A shown epoch above the epochs run within the declared range 0 … 32 (`erosion.show`).
    public static let epoch = "r02-g23.epoch"
}

/// Why a saved Erosion Painter state was refused on restore (feature 523). A refused restore changes nothing.
public enum ErosionPainterRestoreRefusal: Error, Equatable, Sendable {
    /// The payload is not the JSON object `{"level", "records"}` or a field has the wrong type.
    case damaged
    /// The level number is outside 1 … 100; the value is that number.
    case levelNumber(Int)
    /// The kernel refused the level's generation or the record trace; the value is that refusal.
    case kernel(ErosionPainterError)
}

/// The state of Erosion Painter as an experience (see the file header). Snapshot schema 1.
public struct ErosionPainterExperienceCore: ExperienceCore, Equatable {
    /// The experience's id in the catalog.
    public static let experienceID = "r02-g23.erosion-painter"
    /// The snapshot schema this build writes.
    public static let schemaVersion = 1
    /// The digest's domain string (schema 1).
    public static let digestDomain = "r02-g23.erosion-painter.v1"
    /// The action ids in declaration order.
    public static let actionIDs = ["cell.raise", "cell.lower", "cell.spillway", "cell.rain", "cell.clear",
                                   "erosion.run", "play.undo", "play.redo", "level.next", "erosion.show"]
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
    /// The kernel's play of that level.
    public private(set) var play: ErosionPainterPlay
    /// The shown epoch, 0 … the epochs run; presentation only — not in the digest, the snapshot payload or `==`.
    public private(set) var shownEpoch: Int
    /// The level number the seed chose; a reset returns to it. Derived from the seed, so not in the digest or `==`.
    public let openingNumber: Int
    /// The fresh play of the opening level; a reset returns to it. Derived from the seed, so not in the digest or `==`.
    private let openingPlay: ErosionPainterPlay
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

    /// A state playing `play` of level `levelNumber` with the epochs run shown, whose reset returns to `openingPlay` of
    /// `openingNumber`.
    init(levelNumber: Int, play: ErosionPainterPlay, openingNumber: Int, openingPlay: ErosionPainterPlay) {
        self.levelNumber = levelNumber
        self.play = play
        self.shownEpoch = play.report.epochs.count
        self.openingNumber = openingNumber
        self.openingPlay = openingPlay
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

    /// The opening state of manifest number `number`: a play begun and past the kernel's tutorial stage, ready to
    /// accept actions, with the epochs run shown.
    ///
    /// - Throws: as ``level(number:)``.
    public static func opening(number: Int) throws(ErosionPainterError) -> ErosionPainterExperienceCore {
        let play: ErosionPainterPlay = try freshPlay(of: try level(number: number))
        return ErosionPainterExperienceCore(levelNumber: number, play: play, openingNumber: number, openingPlay: play)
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

    /// The tool, the preview, the inspection and the orbit back to their defaults (an opening, `level.next`, reset).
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

    /// Equal states: the level number and the play (not the shown epoch, the quality tier, the opening level or the
    /// presentation state of feature 524).
    public static func == (lhs: ErosionPainterExperienceCore, rhs: ErosionPainterExperienceCore) -> Bool {
        lhs.levelNumber == rhs.levelNumber && lhs.play == rhs.play
    }

    // MARK: Contract

    /// Schema 1, no migration steps; a payload that does not decode is refused.
    public static var migrations: MigrationChain { MigrationChain(currentVersion: schemaVersion) }

    /// The encoder of payloads: sorted keys, unescaped slashes.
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
    ]

    /// `range` as the `Double` range a control declares.
    private static func declared(_ range: ClosedRange<Int>) -> ClosedRange<Double> {
        Double(range.lowerBound)...Double(range.upperBound)
    }

    /// The ten controls with their declared ranges (see the file header); `erosion.run`, `play.undo`, `play.redo` and
    /// `level.next` take no values.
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
        do throws(ErosionPainterError) {
            if let kernel = Self.kernelAction(action.control, values) {
                try play.apply(kernel, expecting: play.fingerprint)
            } else {
                switch action.control {
                case "play.undo":
                    try play.undo()
                case "play.redo":
                    try play.redo()
                case "erosion.show":
                    // Presentation only: the play and the digest do not change, and the kernel is not consulted.
                    guard values[0] <= play.report.epochs.count else {
                        return .rejected(.rule(code: ErosionPainterExperienceRule.epoch))
                    }
                    shownEpoch = values[0]
                    return .accepted
                default:   // level.next: the next certified level, 100 wraps to 1.
                    let next: Int = levelNumber < Self.levelNumbers.upperBound
                        ? levelNumber + 1 : Self.levelNumbers.lowerBound
                    let fresh: ErosionPainterPlay = try Self.freshPlay(of: try Self.level(number: next))
                    levelNumber = next
                    play = fresh
                    resetPresentation()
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

    /// Back to the opening state the seed chose with the epochs run shown and the presentation state at its defaults
    /// (feature 524); the quality tier, which is not state, is kept.
    public mutating func reset() {
        levelNumber = openingNumber
        play = openingPlay
        shownEpoch = play.report.epochs.count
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

    /// "r02-g23.erosion-painter.v1", then the level number and the play's fingerprint (actions spent, clouds, edits,
    /// failure, level, schema, stage); never the shown epoch, the quality tier or a time.
    public func writeDigest(into builder: inout DigestBuilder) throws(DigestError) {
        builder.add(Self.digestDomain)
        builder.add(levelNumber)
        // The play's fingerprint and not its record history, so undo restores the earlier digest exactly.
        builder.add(play.fingerprint)
    }

    // MARK: Snapshot

    /// The payload's JSON form (schema 1).
    private struct Payload: Codable {
        /// The level number.
        var level: Int
        /// The play's records.
        var records: [ErosionPainterRecord]
    }

    /// The JSON object `{"level", "records"}` with sorted keys and unescaped slashes.
    public func snapshotPayload() throws -> Data {
        try Self.payloadEncoder().encode(Payload(level: levelNumber, records: play.records))
    }

    /// The core of `payload` (schema 1): the records replayed on a fresh play of the saved level, with the epochs run
    /// shown; a reset returns to the opening state `seed` chooses.
    ///
    /// - Throws: ``ErosionPainterRestoreRefusal`` for a damaged payload, a level number outside 1 … 100 or a level or
    ///   trace the kernel refuses.
    public static func restore(payload: Data, seed: UInt64) throws -> ErosionPainterExperienceCore {
        guard let decoded = try? JSONDecoder().decode(Payload.self, from: payload) else {
            throw ErosionPainterRestoreRefusal.damaged
        }
        guard levelNumbers.contains(decoded.level) else {
            throw ErosionPainterRestoreRefusal.levelNumber(decoded.level)
        }
        do throws(ErosionPainterError) {
            let level: ErosionPainterLevel = try level(number: decoded.level)
            let play: ErosionPainterPlay = try ErosionPainterPlay.replay(level: level, records: decoded.records)
            let openingCore: ErosionPainterExperienceCore = try opening(number: levelNumber(forSeed: seed))
            return ErosionPainterExperienceCore(levelNumber: decoded.level, play: play,
                                                openingNumber: openingCore.openingNumber,
                                                openingPlay: openingCore.openingPlay)
        } catch {
            throw ErosionPainterRestoreRefusal.kernel(error)
        }
    }
}
