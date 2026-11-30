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
//   level.next                the next certified level (100 wraps to 1 until progression at R02-G25-05) with a fresh
//                             play.
// Outside stage `playing` the kernel refuses every action and the commit with `r02-g25.stage` (undo also works in
// `failed`). The kernel checks an action's legality before the budget. Every action is applied with the play's
// fingerprint as the expected one, so `r02-g25.stale` cannot arise. A kernel refusal (`StarlightSurveyorsError`)
// becomes `.rule(code: error.reasonCode)`. A refused action changes nothing, the crystal state included.
//
// Digest ("r02-g25.starlight-surveyors.v1"): the level number and the play's fingerprint (not its record history, so
// undo restores the earlier digest exactly); never the crystal fraction, the quality tier or a time. Snapshot schema 1:
// the JSON object `{"level", "records"}` with sorted keys; restoring replays the records on a fresh play of that level
// (`StarlightSurveyorsPlay.replay`) and throws `StarlightSurveyorsRestoreRefusal` for a damaged payload, a level number
// outside 1 … 100 or a trace the kernel refuses. An envelope of a newer schema is refused by the engine before the core
// sees it.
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
import Foundation
import Synchronization
import VisualCoreDiagnostics
import VisualCoreExperience
import VisualCorePersistence

/// The rule codes of Starlight Surveyors' adapter refusals (feature 543).
public enum StarlightSurveyorsExperienceRule {
    /// A value that must be a whole number (an axis or a step) and is not.
    public static let notWhole: String = "r02-g25.not-whole"
    /// A step of 0 (`gimbal.turn` or `zoom.step`), refused without touching the kernel.
    public static let step: String = "r02-g25.step"
}

/// Why a saved Starlight Surveyors state was refused on restore (feature 543). A refused restore changes nothing.
public enum StarlightSurveyorsRestoreRefusal: Error, Equatable, Sendable {
    /// The payload is not the JSON object `{"level", "records"}` or a field has the wrong type.
    case damaged
    /// The level number is outside 1 … 100; the value is that number.
    case levelNumber(Int)
    /// The kernel refused the level's generation or the record trace; the value is that refusal.
    case kernel(StarlightSurveyorsError)
}

/// The state of Starlight Surveyors as an experience (see the file header). Snapshot schema 1.
public struct StarlightSurveyorsExperienceCore: ExperienceCore, Equatable {
    /// The experience's id in the catalog.
    public static let experienceID: String = "r02-g25.starlight-surveyors"
    /// The snapshot schema this build writes.
    public static let schemaVersion: Int = 1
    /// The digest's domain string (schema 1).
    public static let digestDomain: String = "r02-g25.starlight-surveyors.v1"
    /// The action ids in declaration order.
    public static let actionIDs: [String] = ["gimbal.turn", "zoom.step", "checkpoint.lock", "checkpoint.unlock",
                                             "alignment.commit", "play.undo", "play.redo", "level.next"]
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
    /// The kernel's play of that level.
    public private(set) var play: StarlightSurveyorsPlay
    /// The level number the seed chose; a reset returns to it. Derived from the seed, so not in the digest or `==`.
    public let openingNumber: Int
    /// The fresh play of the opening level; a reset returns to it. Derived from the seed, so not in the digest or `==`.
    private let openingPlay: StarlightSurveyorsPlay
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

    /// A state playing `play` of level `levelNumber`, whose reset returns to `openingPlay` of `openingNumber`; the
    /// constellations stand crystallized when `settled` and the play is won (a restored won play).
    init(levelNumber: Int, play: StarlightSurveyorsPlay, openingNumber: Int, openingPlay: StarlightSurveyorsPlay,
         settled: Bool = false) {
        self.levelNumber = levelNumber
        self.play = play
        self.openingNumber = openingNumber
        self.openingPlay = openingPlay
        self.crystalSettled = settled && Self.isWon(play)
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

    /// The opening state of manifest number `number`: a play begun and past the kernel's tutorial stage, ready to
    /// accept actions.
    ///
    /// - Throws: as ``level(number:)``.
    public static func opening(number: Int) throws(StarlightSurveyorsError) -> StarlightSurveyorsExperienceCore {
        let play: StarlightSurveyorsPlay = try freshPlay(of: try level(number: number))
        return StarlightSurveyorsExperienceCore(levelNumber: number, play: play, openingNumber: number,
                                                openingPlay: play)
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
    /// a reset or a restore).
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

    /// Equal states: the level number and the play (not the crystal state, the quality tier, the opening level or the
    /// presentation state of feature 544).
    public static func == (lhs: StarlightSurveyorsExperienceCore, rhs: StarlightSurveyorsExperienceCore) -> Bool {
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
        ExperienceControl(id: "gimbal.turn", ranges: [declared(axisRange), declared(stepRange)]),
        ExperienceControl(id: "zoom.step", ranges: [declared(stepRange)]),
        ExperienceControl(id: "checkpoint.lock"),
        ExperienceControl(id: "checkpoint.unlock"),
        ExperienceControl(id: "alignment.commit"),
        ExperienceControl(id: "play.undo"),
        ExperienceControl(id: "play.redo"),
        ExperienceControl(id: "level.next"),
    ]

    /// `range` as the `Double` range a control declares.
    private static func declared(_ range: ClosedRange<Int>) -> ClosedRange<Double> {
        Double(range.lowerBound)...Double(range.upperBound)
    }

    /// The eight controls with their declared ranges (see the file header); `checkpoint.lock`, `checkpoint.unlock`,
    /// `alignment.commit`, `play.undo`, `play.redo` and `level.next` take no values.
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
        // A step of 0: the adapter's own code, the kernel untouched.
        if Self.isZeroStep(action.control, values) {
            return .rejected(.rule(code: StarlightSurveyorsExperienceRule.step))
        }
        do throws(StarlightSurveyorsError) {
            if let kernel = Self.kernelAction(action.control, values) {
                try play.apply(kernel, expecting: play.fingerprint)
            } else {
                switch action.control {
                case "play.undo":
                    try play.undo()
                case "play.redo":
                    try play.redo()
                default:   // level.next: the next certified level, 100 wraps to 1.
                    let next: Int = levelNumber < Self.levelNumbers.upperBound
                        ? levelNumber + 1 : Self.levelNumbers.lowerBound
                    let fresh: StarlightSurveyorsPlay = try Self.freshPlay(of: try Self.level(number: next))
                    levelNumber = next
                    play = fresh
                    // Feature 544: a new level opens with the presentation state at its defaults.
                    resetPresentation()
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

    /// Back to the opening state the seed chose, with the crystal state cleared and the presentation state at its
    /// defaults (feature 544); the quality tier, which is not state, is kept.
    public mutating func reset() {
        levelNumber = openingNumber
        play = openingPlay
        committedAt = nil
        crystalSettled = false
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

    /// "r02-g25.starlight-surveyors.v1", then the level number and the play's fingerprint (actions spent, failure,
    /// level, locks, pose, stage); never the crystal fraction, the quality tier or a time.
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
        var records: [StarlightSurveyorsRecord]
    }

    /// The JSON object `{"level", "records"}` with sorted keys and unescaped slashes.
    public func snapshotPayload() throws -> Data {
        try Self.payloadEncoder().encode(Payload(level: levelNumber, records: play.records))
    }

    /// The core of `payload` (schema 1): the records replayed on a fresh play of the saved level, the constellations
    /// standing crystallized when the play is won (f = 1) and dark otherwise, the presentation state at its defaults
    /// (feature 544); a reset returns to the opening state `seed` chooses.
    ///
    /// - Throws: ``StarlightSurveyorsRestoreRefusal`` for a damaged payload, a level number outside 1 … 100 or a level
    ///   or trace the kernel refuses.
    public static func restore(payload: Data, seed: UInt64) throws -> StarlightSurveyorsExperienceCore {
        guard let decoded = try? JSONDecoder().decode(Payload.self, from: payload) else {
            throw StarlightSurveyorsRestoreRefusal.damaged
        }
        guard levelNumbers.contains(decoded.level) else {
            throw StarlightSurveyorsRestoreRefusal.levelNumber(decoded.level)
        }
        do throws(StarlightSurveyorsError) {
            let level: StarlightSurveyorsLevel = try level(number: decoded.level)
            let play: StarlightSurveyorsPlay = try StarlightSurveyorsPlay.replay(level: level,
                                                                                records: decoded.records)
            let openingCore: StarlightSurveyorsExperienceCore = try opening(number: levelNumber(forSeed: seed))
            return StarlightSurveyorsExperienceCore(levelNumber: decoded.level, play: play,
                                                    openingNumber: openingCore.openingNumber,
                                                    openingPlay: openingCore.openingPlay, settled: true)
        } catch {
            throw StarlightSurveyorsRestoreRefusal.kernel(error)
        }
    }
}
