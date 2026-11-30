// StarlightSurveyorsSceneSnapshot — feature 543 (R02-G25-03) T-R02G2503-002 (FR-R02G2503-002, 003, 004; clarifications
// Q1–Q4; research R1, R3, R11, R13; data-model.md; contracts/api.md). What the renderer may read: an immutable copy of
// the kernel's state — the level (stars with kinds and whole-number directions, lenses, near depth, zoom list, turnable
// gimbals, checkpoints of star–lens pairs, budget); the play state (stage, pose, locked poses, actions left); the
// kernel's alignment report (locked checkpoint reports with their poses, pair reports and glare; the preview of the
// next checkpoint at the current pose; the first failure); the sky: the camera coordinates of every star at the
// current pose (`StarlightSurveyorsSky.camera` at `basis(pose)`); the view state: the failure, the budget, the level
// number, the crystal fraction f (0 … 1) and the presentation time; plus the palette and the three quality tiers.
//
// Drawn values are judged values (research R3): while playing the snapshot draws the preview's pairs and, as ghost
// markers, every locked checkpoint's pairs at their own locked poses; after a commit every locked checkpoint's pairs of
// the same report. A lens is held when a drawn pair with that lens has the kernel's `insideLens`. Plain and bright
// stars are placed from the kernel's camera coordinates by the kernel's own law in integers,
// `StarlightSurveyorsFraction(q·c.x, 4·c.z)`, drawn only when c.z > near and q·|c_x| ≤ 4·c.z and q·|c_y| ≤ 4·c.z
// (`pairReport` is internal to the kernel; this file keeps to its public names); a host test pins this helper equal to
// the kernel's pair reports, so no second projection exists. Constellation lines join a checkpoint's pairs in pair
// order, close the loop for three or more and add the diagonal of pairs 1 and 3 for four, only between pairs inside
// the viewport (clarification Q2). Nothing is re-judged; the renderer never holds the kernel, so no drawing result can
// change the game (renderer purity). Lives in `Core/Presentation/`, outside the kernel's source scans of features 541
// and 542 (research R2). Modelled on `CrystalQuarrySceneSnapshot` (feature 533).
//
// Feature 544 (R02-G25-04) T-R02G2504-002 (FR-R02G2504-002, 005, 006, 013, 014; SC-R02G2504-003; clarifications
// Q2–Q4; research R9, R14, R16–R18) adds, presentation only: the preview of single steps
// (``StarlightSurveyorsPreview``: the requested turns, zooms, locks or unlocks applied in turn to a copy of the play
// with the kernel's own `StarlightSurveyorsPlay.apply`, never a second implementation, stopping at the first refusal:
// how many were accepted, the pose, locks, report and actions left after them, and the refusal); the grabbed ring (a gimbal axis); the
// inspected target (``StarlightSurveyorsInspection``: a star, a lens, a gimbal or a checkpoint, whose words come from
// the level's descriptions at the snapshot's pose and locks, so it follows later actions); and the view orbit
// (``StarlightSurveyorsViewOrbit``). Every initialiser leaves no preview, no grabbed ring, no inspection and the
// authored orbit, so the drawing of R02-G25-03 is unchanged; none of it enters the digest (the snapshot never does) and
// nothing is saved (snapshot schema 1).
import Foundation
import VisualCoreMath

/// The palette of Starlight Surveyors, as linear colours 0 … 1 with alpha 1 (deep ink, pearl rays and gold gears;
/// clarification Q2).
public enum StarlightSurveyorsPalette {
    /// The ink at the bottom of the backdrop, #0B1022.
    public static let inkLow: Vec4 = rgb(0x0B, 0x10, 0x22)
    /// The ink at the top of the backdrop, #03050C.
    public static let inkHigh: Vec4 = rgb(0x03, 0x05, 0x0C)
    /// The stardust motes, #9AA6D6.
    public static let stardust: Vec4 = rgb(0x9A, 0xA6, 0xD6)
    /// The gold of the gimbal rings, teeth and bezel, #D4A443.
    public static let gold: Vec4 = rgb(0xD4, 0xA4, 0x43)
    /// The deep gold the facing mixes toward, #7A5A1E.
    public static let goldDeep: Vec4 = rgb(0x7A, 0x5A, 0x1E)
    /// The gold highlight of the Blinn term, #FFE3A1.
    public static let goldHighlight: Vec4 = rgb(0xFF, 0xE3, 0xA1)
    /// The viewport plate, #10162B.
    public static let plate: Vec4 = rgb(0x10, 0x16, 0x2B)
    /// The plate's rim, #2A3150.
    public static let plateRim: Vec4 = rgb(0x2A, 0x31, 0x50)
    /// A lens ring, dashed, while the kernel says its star is outside, #8FA8D0.
    public static let lensRing: Vec4 = rgb(0x8F, 0xA8, 0xD0)
    /// A held lens ring, solid with glow, while the kernel says its star is inside, #D8F4FF.
    public static let lensHeld: Vec4 = rgb(0xD8, 0xF4, 0xFF)
    /// Designated stars, sky anchors, edge and tray markers, #E9E4F7.
    public static let pearl: Vec4 = rgb(0xE9, 0xE4, 0xF7)
    /// The emissive ray tubes, #F4EEFC.
    public static let pearlRay: Vec4 = rgb(0xF4, 0xEE, 0xFC)
    /// A bright star's disc, #FFE7A8.
    public static let brightStar: Vec4 = rgb(0xFF, 0xE7, 0xA8)
    /// A bright star's dashed halo and the glare cross, #FFC86B.
    public static let brightHalo: Vec4 = rgb(0xFF, 0xC8, 0x6B)
    /// A plain star's dim point, #6F7896.
    public static let plainStar: Vec4 = rgb(0x6F, 0x78, 0x96)
    /// The constellation lines, #B9B2E0.
    public static let constellation: Vec4 = rgb(0xB9, 0xB2, 0xE0)
    /// The ghost markers of the locked checkpoints, #5B6488.
    public static let ghost: Vec4 = rgb(0x5B, 0x64, 0x88)
    /// The gauge plate, #121829.
    public static let gaugePlate: Vec4 = rgb(0x12, 0x18, 0x29)
    /// The angle ticks on the rings, #E0E6EE.
    public static let tick: Vec4 = rgb(0xE0, 0xE6, 0xEE)
    /// A checkpoint pip (filled or hollow), #D4A443.
    public static let pip: Vec4 = rgb(0xD4, 0xA4, 0x43)
    /// A lit zoom-dial segment, #FFE3A1.
    public static let zoomLit: Vec4 = rgb(0xFF, 0xE3, 0xA1)
    /// An unlit zoom-dial segment, #2A3048.
    public static let zoomUnlit: Vec4 = rgb(0x2A, 0x30, 0x48)
    /// A lit actions bar, #E8C26A.
    public static let actionsLit: Vec4 = rgb(0xE8, 0xC2, 0x6A)
    /// An unlit actions bar, #2A2E38.
    public static let actionsUnlit: Vec4 = rgb(0x2A, 0x2E, 0x38)
    /// What a failure names, violet, #C34CFF (research R15).
    public static let broken: Vec4 = rgb(0xC3, 0x4C, 0xFF)
    /// The glow shells and the won blaze, #FFF4DC.
    public static let glow: Vec4 = rgb(0xFF, 0xF4, 0xDC)

    /// The palette's main hex values (ink high, plate, pearl, gold, ink low), as registered in the catalog.
    public static let hex: [String] = ["#03050C", "#10162B", "#E9E4F7", "#D4A443", "#0B1022"]

    /// Every colour of the palette by name with its hex value, in the order of clarification Q2 (26 entries).
    static let all: [(name: String, hex: String, colour: Vec4)] = [
        ("inkLow", "#0B1022", inkLow), ("inkHigh", "#03050C", inkHigh), ("stardust", "#9AA6D6", stardust),
        ("gold", "#D4A443", gold), ("goldDeep", "#7A5A1E", goldDeep), ("goldHighlight", "#FFE3A1", goldHighlight),
        ("plate", "#10162B", plate), ("plateRim", "#2A3150", plateRim), ("lensRing", "#8FA8D0", lensRing),
        ("lensHeld", "#D8F4FF", lensHeld), ("pearl", "#E9E4F7", pearl), ("pearlRay", "#F4EEFC", pearlRay),
        ("brightStar", "#FFE7A8", brightStar), ("brightHalo", "#FFC86B", brightHalo),
        ("plainStar", "#6F7896", plainStar), ("constellation", "#B9B2E0", constellation),
        ("ghost", "#5B6488", ghost), ("gaugePlate", "#121829", gaugePlate), ("tick", "#E0E6EE", tick),
        ("pip", "#D4A443", pip), ("zoomLit", "#FFE3A1", zoomLit), ("zoomUnlit", "#2A3048", zoomUnlit),
        ("actionsLit", "#E8C26A", actionsLit), ("actionsUnlit", "#2A2E38", actionsUnlit),
        ("broken", "#C34CFF", broken), ("glow", "#FFF4DC", glow),
    ]

    /// The linear colour of 8-bit components, alpha 1.
    static func rgb(_ r: Int, _ g: Int, _ b: Int) -> Vec4 {
        Vec4(Double(r) / 255, Double(g) / 255, Double(b) / 255, 1)
    }
}

/// A quality tier: what the scene draws beyond the shared content (clarification Q3). The backdrop, ring circles,
/// angles and ticks, bezel, plate, lens rings, sprite centres, sizes and shapes, constellation lines, tube centre lines,
/// markers, gauges, actions bars and colours are the same at every tier; only the tessellation, the star detail, the
/// sparkle, the dust and the glow differ.
public struct StarlightSurveyorsTier: Sendable, Equatable, Hashable {
    /// The tier's name, `level-0` … `level-2`.
    public let name: String
    /// The tier's index, 0 (richest) … 2 (the design's "Tier 0, D3-safe").
    public let index: Int
    /// The segments around each gimbal ring (96, 48, 24).
    public let ringSegments: Int
    /// The sides around each ring's tube (12, 6, 4).
    public let ringSides: Int
    /// The segments along each ray tube (24, 12, 6).
    public let tubeSegments: Int
    /// The sides around each ray tube (8, 6, 3).
    public let tubeSides: Int
    /// The sparkle points on locked stars and held lenses (48, 24, 0: none).
    public let sparkle: Int
    /// The stardust motes inside the sky shell (64, 32, 0: none).
    public let dust: Int
    /// The glow shells around designated stars, held lenses, ray tubes and won constellations (2, 1, 0: no glow).
    public let glowShells: Int
    /// Whether star sprites carry their falloff, rays and twinkle (true, true, false: flat sprites of the same shapes).
    public let starDetail: Bool

    /// The three tiers, richest first.
    public static let all: [StarlightSurveyorsTier] = [
        StarlightSurveyorsTier(index: 0, ringSegments: 96, ringSides: 12, tubeSegments: 24, tubeSides: 8,
                               sparkle: 48, dust: 64, glowShells: 2, starDetail: true),
        StarlightSurveyorsTier(index: 1, ringSegments: 48, ringSides: 6, tubeSegments: 12, tubeSides: 6,
                               sparkle: 24, dust: 32, glowShells: 1, starDetail: true),
        StarlightSurveyorsTier(index: 2, ringSegments: 24, ringSides: 4, tubeSegments: 6, tubeSides: 3,
                               sparkle: 0, dust: 0, glowShells: 0, starDetail: false),
    ]

    /// A tier of the given values, named `level-<index>`.
    init(index: Int, ringSegments: Int, ringSides: Int, tubeSegments: Int, tubeSides: Int, sparkle: Int, dust: Int,
         glowShells: Int, starDetail: Bool) {
        name = "level-\(index)"
        self.index = index
        self.ringSegments = ringSegments
        self.ringSides = ringSides
        self.tubeSegments = tubeSegments
        self.tubeSides = tubeSides
        self.sparkle = sparkle
        self.dust = dust
        self.glowShells = glowShells
        self.starDetail = starDetail
    }

    /// The tier of `index`, clamped to 0 … 2.
    public static func of(_ index: Int) -> StarlightSurveyorsTier {
        all[min(max(index, 0), all.count - 1)]
    }
}

/// The preview of single steps (feature 544, research R9): the requested turns, zooms, locks or unlocks applied in
/// turn to a copy of the play with the kernel's own `apply(_:expecting:)`, stopping at the first refusal; the pose,
/// locks, report and actions left after the accepted steps, and the refusal that stopped it. Presentation only; never
/// in the digest, the snapshot's game state or the kernel.
public struct StarlightSurveyorsPreview: Sendable, Equatable {
    /// The single steps requested, in order.
    public let actions: [StarlightSurveyorsAction]
    /// How many of ``actions`` the kernel accepted before refusing (all of them without a refusal).
    public let accepted: Int
    /// The pose after the accepted steps.
    public let pose: StarlightSurveyorsPose
    /// The locked poses after the accepted steps.
    public let locks: [StarlightSurveyorsPose]
    /// The kernel's report after the accepted steps (its `preview` is the next checkpoint at ``pose``).
    public let report: StarlightSurveyorsReport
    /// The actions left after the accepted steps.
    public let actionsLeft: Int
    /// The first refusal (`.stage`, `.action(reason)`, `.budget`), or nil when every step was accepted.
    public let refusal: StarlightSurveyorsError?

    /// A preview of the given values (unchecked; ``of(_:play:)`` computes one).
    public init(actions: [StarlightSurveyorsAction], accepted: Int, pose: StarlightSurveyorsPose,
                locks: [StarlightSurveyorsPose], report: StarlightSurveyorsReport, actionsLeft: Int,
                refusal: StarlightSurveyorsError?) {
        self.actions = actions
        self.accepted = accepted
        self.pose = pose
        self.locks = locks
        self.report = report
        self.actionsLeft = actionsLeft
        self.refusal = refusal
    }

    /// The accepted steps: the first ``accepted`` of ``actions``.
    public var acceptedActions: [StarlightSurveyorsAction] {
        Array(actions.prefix(max(0, min(accepted, actions.count))))
    }

    /// The preview of `actions` on `play`: each applied in turn to a copy of the play with the kernel's own
    /// `apply(_:expecting:)` (the copy's fingerprint expected, so `.stale` cannot arise), stopping at the first
    /// refusal; the copy's pose, locks, report and actions left after the accepted steps. No actions previews the
    /// current state. Pure: `play` is not changed.
    public static func of(_ actions: [StarlightSurveyorsAction],
                          play: StarlightSurveyorsPlay) -> StarlightSurveyorsPreview {
        var copy: StarlightSurveyorsPlay = play
        var accepted: Int = 0
        var refusal: StarlightSurveyorsError? = nil
        for action in actions {
            do throws(StarlightSurveyorsError) {
                try copy.apply(action, expecting: copy.fingerprint)
            } catch {
                refusal = error
                break
            }
            accepted += 1
        }
        return StarlightSurveyorsPreview(actions: actions, accepted: accepted, pose: copy.pose, locks: copy.locks,
                                         report: copy.report, actionsLeft: copy.actionsLeft, refusal: refusal)
    }
}

/// An inspected target (feature 544, research R14): a star, a lens, a gimbal or a checkpoint (0-based indices). It
/// names a target, not a value, so its words follow later actions. Presentation only.
public enum StarlightSurveyorsInspection: Sendable, Hashable {
    /// Star `index` of the level (any kind).
    case star(Int)
    /// Lens `index` of the level.
    case lens(Int)
    /// The gimbal of an axis.
    case gimbal(StarlightSurveyorsAxis)
    /// Checkpoint `index` of the level.
    case checkpoint(Int)

    /// Whether the target exists in `level` (a gimbal always does).
    public func exists(in level: StarlightSurveyorsLevel) -> Bool {
        switch self {
        case .star(let index): return level.stars.indices.contains(index)
        case .lens(let index): return level.lenses.indices.contains(index)
        case .gimbal: return true
        case .checkpoint(let index): return level.checkpoints.indices.contains(index)
        }
    }

    /// The target in words at `snapshot`'s pose and locks (research R14): a star's `starDescription`, a lens's
    /// `lensDescription`, "gimbal x at 30°, turns" or "gimbal y at 0°, fixed in this level", and for a checkpoint the
    /// `pairDescription` of each pair of its locked report, of the report's `preview` when it is the next one, else
    /// "checkpoint 3: star 2 with lens 1, star 4 with lens 2; not locked yet". A target the level lacks is named "not
    /// in this level".
    public func words(in snapshot: StarlightSurveyorsSceneSnapshot) -> String {
        let level: StarlightSurveyorsLevel = snapshot.level
        switch self {
        case .star(let index):
            return level.starDescription(index, pose: snapshot.pose, locks: snapshot.locks)
        case .lens(let index):
            return level.lensDescription(index, pose: snapshot.pose, locks: snapshot.locks)
        case .gimbal(let axis):
            let angle: String = StarlightSurveyorsPose.degrees(snapshot.pose.angle(axis))
            let turns: String = level.turnable.contains(axis) ? "turns" : "fixed in this level"
            return "\(axis.words) at \(angle), \(turns)"
        case .checkpoint(let index):
            guard level.checkpoints.indices.contains(index) else {
                return "checkpoint \(index + 1): not in this level"
            }
            var reports: [StarlightSurveyorsPairReport]? = nil
            for report in snapshot.report.checkpoints where report.checkpoint == index { reports = report.pairs }
            if reports == nil, let preview = snapshot.report.preview, preview.checkpoint == index {
                reports = preview.pairs
            }
            if let pairs = reports {
                var parts: [String] = []
                for pair in pairs { parts.append(level.pairDescription(pair)) }
                return parts.joined(separator: "; ")
            }
            var named: [String] = []
            for pair in level.checkpoints[index] { named.append("star \(pair.star + 1) with lens \(pair.lens + 1)") }
            return "checkpoint \(index + 1): " + named.joined(separator: ", ") + "; not locked yet"
        }
    }
}

/// An immutable copy of what the renderer may read (see the file header).
public struct StarlightSurveyorsSceneSnapshot: Sendable, Equatable {
    /// The level: stars, lenses, near depth, zoom list, turnable gimbals, checkpoints and budget.
    public let level: StarlightSurveyorsLevel
    /// The stage.
    public let stage: StarlightSurveyorsStage
    /// The observatory's pose (the kernel's; no easing at any setting).
    public let pose: StarlightSurveyorsPose
    /// The locked poses, one per locked checkpoint, in lock order.
    public let locks: [StarlightSurveyorsPose]
    /// The kernel's alignment report of the pose and the locks.
    public let report: StarlightSurveyorsReport
    /// The failure: the play's on a failed play, otherwise the report's prediction (nil when a commit would win). The
    /// renderer marks it broken only in stage `failed` (clarification Q3, research R15).
    public let failure: StarlightSurveyorsFailure?
    /// The camera coordinates of every star (level order) at the current pose: `StarlightSurveyorsSky.camera` at
    /// `StarlightSurveyorsSky.basis(pose)`, the kernel's sky.
    public let sky: [StarlightSurveyorsCamera]
    /// The actions left.
    public let actionsLeft: Int
    /// The action budget.
    public let budget: Int
    /// The level number, 1 … 100.
    public let levelNumber: Int
    /// The crystal fraction f, 0 … 1 (presentation only; never part of the digest; research R11).
    public let crystalFraction: Double
    /// The presentation time in seconds (never negative or non-finite).
    public let time: Double
    /// The previewed single steps with the kernel's judgement; nil from every initialiser (feature 544; presentation
    /// only; never in the digest).
    public private(set) var preview: StarlightSurveyorsPreview? = nil
    /// The grabbed gimbal ring's axis; nil from every initialiser (feature 544; presentation only).
    public private(set) var grabbed: StarlightSurveyorsAxis? = nil
    /// The inspected target; nil from every initialiser (feature 544; presentation only).
    public private(set) var inspected: StarlightSurveyorsInspection? = nil
    /// The view orbit; the authored view from every initialiser (feature 544; presentation only; never in the digest).
    public private(set) var orbit: StarlightSurveyorsViewOrbit = .authored

    /// A snapshot of `play` with crystal fraction `crystalFraction` (clamped to 0 … 1; non-finite becomes 0), at
    /// presentation time `time` (a non-finite or negative time becomes 0). Copies the play's report and computes the
    /// kernel's sky at the play's pose; never holds the kernel.
    public init(play: StarlightSurveyorsPlay, crystalFraction: Double, levelNumber: Int, time: Double) {
        self.init(level: play.level, stage: play.stage, pose: play.pose, locks: play.locks, report: play.report,
                  failure: play.failure ?? play.report.failure, actionsLeft: play.actionsLeft,
                  crystalFraction: crystalFraction, levelNumber: levelNumber, time: time)
    }

    /// A snapshot of `report` of `pose` and `locks` in `level` with the given stage, failure and actions left,
    /// unchecked (presentation variants and tests: failures and stages a play may not reach); `crystalFraction` is
    /// clamped to 0 … 1 and `time` made finite and non-negative.
    init(level: StarlightSurveyorsLevel, stage: StarlightSurveyorsStage, pose: StarlightSurveyorsPose,
         locks: [StarlightSurveyorsPose], report: StarlightSurveyorsReport, failure: StarlightSurveyorsFailure?,
         actionsLeft: Int, crystalFraction: Double, levelNumber: Int, time: Double) {
        self.level = level
        self.stage = stage
        self.pose = pose
        self.locks = locks
        self.report = report
        self.failure = failure
        sky = Self.sky(level, pose: pose)
        self.actionsLeft = actionsLeft
        budget = level.budget
        self.levelNumber = levelNumber
        self.crystalFraction = crystalFraction.isFinite ? min(max(crystalFraction, 0), 1) : 0
        self.time = time.isFinite ? max(0, time) : 0
    }

    /// The camera coordinates of every star of `level` at `pose`, in level order (the kernel's camera and basis).
    static func sky(_ level: StarlightSurveyorsLevel, pose: StarlightSurveyorsPose) -> [StarlightSurveyorsCamera] {
        let basis: [[Int]] = StarlightSurveyorsSky.basis(pose)
        var cameras: [StarlightSurveyorsCamera] = []
        for star in level.stars { cameras.append(StarlightSurveyorsSky.camera(star, basis: basis)) }
        return cameras
    }

    /// Whether the play is won (the won stage, or the result shown after a winning commit).
    public var isWon: Bool { stage == .won || (stage == .result && failure == nil) }

    /// Whether the alignment is committed: stage `won`, `failed` or `result`.
    public var isCommitted: Bool { stage == .won || stage == .failed || stage == .result }

    /// The drawn checkpoint reports: the preview while not committed (none when every checkpoint is locked); every
    /// locked checkpoint's report after a commit.
    var drawnCheckpoints: [StarlightSurveyorsCheckpointReport] {
        if isCommitted { return report.checkpoints }
        guard let preview = report.preview else { return [] }
        return [preview]
    }

    /// The drawn pairs: the preview's pairs while playing; every locked checkpoint's pairs of the commit report after
    /// a commit (checkpoint order, then pair order).
    public var drawnPairs: [StarlightSurveyorsPairReport] {
        var pairs: [StarlightSurveyorsPairReport] = []
        for checkpoint in drawnCheckpoints { pairs += checkpoint.pairs }
        return pairs
    }

    /// The ghost pairs: every locked checkpoint's pairs at its own locked pose while playing; none after a commit.
    public var ghostPairs: [StarlightSurveyorsPairReport] {
        guard !isCommitted else { return [] }
        var pairs: [StarlightSurveyorsPairReport] = []
        for checkpoint in report.checkpoints { pairs += checkpoint.pairs }
        return pairs
    }

    /// Whether lens `lens` is held: a drawn pair with this lens has the kernel's inside-lens verdict.
    public func isHeld(lens: Int) -> Bool {
        for pair in drawnPairs where pair.lens == lens && pair.insideLens { return true }
        return false
    }

    /// The kernel's projection law applied to star `star` of ``sky`` at the pose's zoom (research R3): projected when
    /// c.z > near; then u = q·c_x/(4·c.z) and v = q·c_y/(4·c.z) as exact fractions, inside the viewport when
    /// q·|c_x| ≤ 4·c.z and q·|c_y| ≤ 4·c.z. Any star kind; not projected (and nil fractions) for a star the level
    /// lacks. Equal to the kernel's pair report of a pair star (a host test pins it).
    public func skyProjection(star: Int)
        -> (projected: Bool, insideViewport: Bool, u: StarlightSurveyorsFraction?, v: StarlightSurveyorsFraction?) {
        guard sky.indices.contains(star) else { return (false, false, nil, nil) }
        let c: StarlightSurveyorsCamera = sky[star]
        let d: Int = c.z
        guard d > level.near else { return (false, false, nil, nil) }
        let q: Int = pose.zoom
        let inside: Bool = q * abs(c.x) <= 4 * d && q * abs(c.y) <= 4 * d
        return (true, inside, StarlightSurveyorsFraction(q * c.x, 4 * d), StarlightSurveyorsFraction(q * c.y, 4 * d))
    }

    /// The plate position (u, v) of a plain or bright star at the current pose by the kernel's integer law
    /// (``skyProjection(star:)``); nil for a designated star, a star the level lacks, a star not beyond the near depth
    /// or one outside the viewport (not drawn).
    public func skyPosition(star: Int) -> (u: StarlightSurveyorsFraction, v: StarlightSurveyorsFraction)? {
        guard level.stars.indices.contains(star), level.stars[star].kind != .designated else { return nil }
        let projection: (projected: Bool, insideViewport: Bool, u: StarlightSurveyorsFraction?,
                         v: StarlightSurveyorsFraction?) = skyProjection(star: star)
        guard projection.projected, projection.insideViewport, let u = projection.u, let v = projection.v else {
            return nil
        }
        return (u, v)
    }

    /// The constellation lines of checkpoint `checkpoint` as pairs of pair indices (clarification Q2): pairs i and
    /// i + 1 in pair order, the loop closed (last, first) for three or more pairs and the diagonal (first, third) for
    /// four, each kept only when both pairs are inside the viewport. Drawn from the preview while not committed (empty
    /// for another checkpoint) and from the commit report's checkpoint after a commit; empty for a checkpoint not drawn.
    public func constellationLines(checkpoint: Int) -> [(Int, Int)] {
        var pairs: [StarlightSurveyorsPairReport] = []
        for drawn in drawnCheckpoints where drawn.checkpoint == checkpoint { pairs = drawn.pairs }
        let count: Int = pairs.count
        guard count >= 2 else { return [] }
        var candidates: [(Int, Int)] = []
        for index in 0..<(count - 1) { candidates.append((index, index + 1)) }
        if count >= 3 { candidates.append((count - 1, 0)) }
        if count == 4 { candidates.append((0, 2)) }
        var lines: [(Int, Int)] = []
        for line in candidates where pairs[line.0].insideViewport && pairs[line.1].insideViewport {
            lines.append(line)
        }
        return lines
    }

    // MARK: Presentation state (feature 544)

    /// This snapshot with `preview` shown (nil: none), as computed from the same play
    /// (``StarlightSurveyorsPreview/of(_:play:)`` or `StarlightSurveyorsExperienceCore.preview(_:)`). Presentation
    /// only: nothing else changes.
    public func previewing(_ preview: StarlightSurveyorsPreview?) -> StarlightSurveyorsSceneSnapshot {
        var copy: StarlightSurveyorsSceneSnapshot = self
        copy.preview = preview
        return copy
    }

    /// This snapshot without a preview (presentation only).
    public func clearingPreview() -> StarlightSurveyorsSceneSnapshot {
        previewing(nil)
    }

    /// This snapshot with the ring of `axis` grabbed (nil: none); presentation only.
    public func grabbing(_ axis: StarlightSurveyorsAxis?) -> StarlightSurveyorsSceneSnapshot {
        var copy: StarlightSurveyorsSceneSnapshot = self
        copy.grabbed = axis
        return copy
    }

    /// This snapshot with `target` inspected (nil, or a target the level lacks, clears the inspection); presentation
    /// only.
    public func inspecting(_ target: StarlightSurveyorsInspection?) -> StarlightSurveyorsSceneSnapshot {
        var copy: StarlightSurveyorsSceneSnapshot = self
        if let value = target, value.exists(in: level) {
            copy.inspected = value
        } else {
            copy.inspected = nil
        }
        return copy
    }

    /// This snapshot seen from `orbit` (clamped); presentation only.
    public func orbiting(_ orbit: StarlightSurveyorsViewOrbit) -> StarlightSurveyorsSceneSnapshot {
        var copy: StarlightSurveyorsSceneSnapshot = self
        copy.orbit = orbit.clamped()
        return copy
    }

    /// This snapshot with the adapter's presentation state: `preview` as given (the adapter computed it from the same
    /// play), the `grabbed` ring, the `inspected` target (one the level lacks: none) and `orbit` (clamped).
    func presenting(preview: StarlightSurveyorsPreview?, grabbed: StarlightSurveyorsAxis?,
                    inspected: StarlightSurveyorsInspection?,
                    orbit: StarlightSurveyorsViewOrbit) -> StarlightSurveyorsSceneSnapshot {
        previewing(preview).grabbing(grabbed).inspecting(inspected).orbiting(orbit)
    }
}
