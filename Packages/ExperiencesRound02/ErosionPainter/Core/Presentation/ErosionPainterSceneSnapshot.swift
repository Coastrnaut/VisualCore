// ErosionPainterSceneSnapshot — feature 523 (R02-G23-03) T-R02G2303-002 (FR-R02G2303-002, 003, 004; clarifications
// Q1–Q4; research R1, R3; data-model.md; contracts/api.md). What the renderer may read: an immutable copy of the
// kernel's state — the level (grid, start heights, floor and ceiling, outlets, ridges with guards, basin, canyon cells
// with target drains and heights, tolerances, editable cells, rain sites and fixed rain); the arrangement; the kernel's
// erosion report of the current arrangement (start heights; per epoch the heights at its start, drains, flow, eroded,
// deposited and exported; final heights and drains; ledger; basin water; first failure); the epochs run n and the shown
// epoch e (0 … n), the fit scale s = 1.9 / max(W, H), the failure, the stage, the actions left, the budget, the level
// number and the presentation time; plus the palette and the three quality tiers. The values drawn at the shown epoch
// are taken from the report's integers, never re-simulated (research R3): e = 0 the start heights (the arrangement
// applied) with no water, e ≥ 1 the heights after epoch e (epoch e + 1's start heights, the final heights for e = n)
// with the drains and flow of epoch e (the final drains for e = n), the deposits summed over epochs 1 … e and the
// ledger (Σ shown heights, the report's reserve, the exported ground summed over epochs 1 … e); a ridge is held when
// its shown height is at least its guard, a canyon cell is on target when its shown drain is its target and its shown
// height is within the depth tolerance, the basin is dry when no basin cell is a pit with flow above 0 in epoch e. The
// renderer never holds the kernel, so no drawing result can change the game (renderer purity). Lives in
// `Core/Presentation/`, outside the kernel's source scans of features 521 and 522 (research R2). Modelled on
// `MyceliumArchitectSceneSnapshot` (feature 513).
//
// Feature 524 (R02-G23-04) T-R02G2304-002 (FR-R02G2304-002, 003, 005, 006, 008, 013, 014; SC-R02G2304-003, 006;
// clarifications Q2, Q3, Q4, Q5; research R3, R4, R5, R7) adds, presentation only: the tool (``ErosionPainterTool``:
// raise, lower, spillway or rain, chosen by four panel buttons); the preview of a press or a cloud drag
// (``ErosionPainterPreview``: the change as kernel actions — one action, or a clear then a rain — and either the
// changed arrangement with the kernel's own report and verdict of it — the kernel's change rule
// `ErosionPainterPlay.changed` applied to each action in turn and `ErosionPainterErosion.report`, never a second
// implementation — or the kernel's first refusal in the order the play gives it: stage, then per action the change
// rule and the budget); the inspected cell; and the view orbit (``ErosionPainterViewOrbit``). Every initialiser leaves
// the tool at raise, no preview, no inspection and the authored orbit, so the drawing of R02-G23-03 is unchanged; none
// of it enters the digest (the snapshot never does) and nothing is saved (snapshot schema 1).
import Foundation
import VisualCoreMath

/// The palette of Erosion Painter, as linear colours 0 … 1 with alpha 1 (sunset vermilion, turquoise rain and violet
/// shadow; clarification Q2).
public enum ErosionPainterPalette {
    /// The sky at the bottom of the backdrop, #1C1030.
    public static let skyLow: Vec4 = rgb(0x1C, 0x10, 0x30)
    /// The sky at the top of the backdrop, #070A1C.
    public static let skyHigh: Vec4 = rgb(0x07, 0x0A, 0x1C)
    /// The soft sunset band of the sky (at most 35 %), #FF5A36.
    public static let sunset: Vec4 = rgb(0xFF, 0x5A, 0x36)
    /// The bedrock plate under the terrain, #1A1424.
    public static let bedrock: Vec4 = rgb(0x1A, 0x14, 0x24)
    /// The mesa strata, vermilion, #E2532D.
    public static let vermilion: Vec4 = rgb(0xE2, 0x53, 0x2D)
    /// The alternate strata band of walls, rims and the skirt, #B8402A.
    public static let vermilionDeep: Vec4 = rgb(0xB8, 0x40, 0x2A)
    /// The violet shadow of low ground and faces turned from the light, #3A2350.
    public static let violetShadow: Vec4 = rgb(0x3A, 0x23, 0x50)
    /// The sediment tint and stipple of deposited ground, #D9A066.
    public static let sediment: Vec4 = rgb(0xD9, 0xA0, 0x66)
    /// A water streak, turquoise, #2EE6D6.
    public static let water: Vec4 = rgb(0x2E, 0xE6, 0xD6)
    /// A pool disc in a pit, #1A9FB0.
    public static let pool: Vec4 = rgb(0x1A, 0x9F, 0xB0)
    /// A falling rain streak, #7FE9F0.
    public static let rain: Vec4 = rgb(0x7F, 0xE9, 0xF0)
    /// A cloud volume, #E8E4F0.
    public static let cloud: Vec4 = rgb(0xE8, 0xE4, 0xF0)
    /// The shaded underside of a cloud, #9A93B8.
    public static let cloudShade: Vec4 = rgb(0x9A, 0x93, 0xB8)
    /// A ridge crest, #F2C9A0.
    public static let ridge: Vec4 = rgb(0xF2, 0xC9, 0xA0)
    /// The flood basin's hatching, #5B3A8C.
    public static let basin: Vec4 = rgb(0x5B, 0x3A, 0x8C)
    /// The canyon outline, chevron and ghost profile, #F5E6D3.
    public static let canyon: Vec4 = rgb(0xF5, 0xE6, 0xD3)
    /// An outlet notch, #FFC857.
    public static let outlet: Vec4 = rgb(0xFF, 0xC8, 0x57)
    /// The gauge plate, #1E1A33.
    public static let gaugePlate: Vec4 = rgb(0x1E, 0x1A, 0x33)
    /// The ledger's ground segment, #E2532D.
    public static let ground: Vec4 = rgb(0xE2, 0x53, 0x2D)
    /// The ledger's reserve segment, #D9A066.
    public static let reserve: Vec4 = rgb(0xD9, 0xA0, 0x66)
    /// The ledger's exported segment, #2EE6D6.
    public static let exported: Vec4 = rgb(0x2E, 0xE6, 0xD6)
    /// The ledger's ticks at the segment boundaries, #E0E6EE.
    public static let tick: Vec4 = rgb(0xE0, 0xE6, 0xEE)
    /// A lit actions bar, #F2A23A.
    public static let actionsLit: Vec4 = rgb(0xF2, 0xA2, 0x3A)
    /// An unlit actions bar, #2A2440.
    public static let actionsUnlit: Vec4 = rgb(0x2A, 0x24, 0x40)
    /// What a failure names, magenta, #FF4FD8 (research R15).
    public static let broken: Vec4 = rgb(0xFF, 0x4F, 0xD8)
    /// The glow shells, #FFF4E8.
    public static let glow: Vec4 = rgb(0xFF, 0xF4, 0xE8)

    /// The palette's main hex values (sky high, vermilion, turquoise water, violet shadow, sky low), as registered in
    /// the catalog.
    public static let hex: [String] = ["#070A1C", "#E2532D", "#2EE6D6", "#3A2350", "#1C1030"]

    /// Every colour of the palette by name with its hex value, in declaration order (26 entries).
    static let all: [(name: String, hex: String, colour: Vec4)] = [
        ("skyLow", "#1C1030", skyLow), ("skyHigh", "#070A1C", skyHigh), ("sunset", "#FF5A36", sunset),
        ("bedrock", "#1A1424", bedrock), ("vermilion", "#E2532D", vermilion),
        ("vermilionDeep", "#B8402A", vermilionDeep), ("violetShadow", "#3A2350", violetShadow),
        ("sediment", "#D9A066", sediment), ("water", "#2EE6D6", water), ("pool", "#1A9FB0", pool),
        ("rain", "#7FE9F0", rain), ("cloud", "#E8E4F0", cloud), ("cloudShade", "#9A93B8", cloudShade),
        ("ridge", "#F2C9A0", ridge), ("basin", "#5B3A8C", basin), ("canyon", "#F5E6D3", canyon),
        ("outlet", "#FFC857", outlet), ("gaugePlate", "#1E1A33", gaugePlate), ("ground", "#E2532D", ground),
        ("reserve", "#D9A066", reserve), ("exported", "#2EE6D6", exported), ("tick", "#E0E6EE", tick),
        ("actionsLit", "#F2A23A", actionsLit), ("actionsUnlit", "#2A2440", actionsUnlit),
        ("broken", "#FF4FD8", broken), ("glow", "#FFF4E8", glow),
    ]

    /// The linear colour of 8-bit components, alpha 1.
    static func rgb(_ r: Int, _ g: Int, _ b: Int) -> Vec4 {
        Vec4(Double(r) / 255, Double(g) / 255, Double(b) / 255, 1)
    }
}

/// A quality tier: what the scene draws beyond the shared content (clarification Q3). The sky, the bedrock, the inner
/// part of every top at its exact height, the element centres, the streak paths and widths, the markers, pips, gauges,
/// actions bars and colours are the same at every tier; only the tessellation of the tops, the bevelled rims, the
/// dashes per streak, the rain streaks, the weather particles and the glow differ.
public struct ErosionPainterTier: Sendable, Equatable, Hashable {
    /// The tier's name, `level-0` … `level-2`.
    public let name: String
    /// The tier's index, 0 (richest) … 2 (the design's "Tier 0, D3-safe").
    public let index: Int
    /// The sub-quads per side of each cell top (4, 2, 1).
    public let subdivisions: Int
    /// The dash factor of a streak: 1 + ⌊dashFactor · F / F_max⌋ dashes (3, 1, 0: one dash).
    public let dashFactor: Int
    /// The falling rain streaks per cloud (6, 4, 2).
    public let rainStreaks: Int
    /// The weather particles (64, 32, 0: none).
    public let particles: Int
    /// The glow shells around the outlet notches, the pools and, on a won level, the canyon outlines (2, 1, 0: no
    /// glow).
    public let glowShells: Int
    /// Whether each top's outer ring forms a bevelled rim meeting each neighbour at the mean height (true, true,
    /// false: vertical walls).
    public let bevelled: Bool

    /// The three tiers, richest first.
    public static let all: [ErosionPainterTier] = [
        ErosionPainterTier(index: 0, subdivisions: 4, dashFactor: 3, rainStreaks: 6, particles: 64, glowShells: 2,
                           bevelled: true),
        ErosionPainterTier(index: 1, subdivisions: 2, dashFactor: 1, rainStreaks: 4, particles: 32, glowShells: 1,
                           bevelled: true),
        ErosionPainterTier(index: 2, subdivisions: 1, dashFactor: 0, rainStreaks: 2, particles: 0, glowShells: 0,
                           bevelled: false),
    ]

    /// A tier of the given values, named `level-<index>`.
    init(index: Int, subdivisions: Int, dashFactor: Int, rainStreaks: Int, particles: Int, glowShells: Int,
         bevelled: Bool) {
        name = "level-\(index)"
        self.index = index
        self.subdivisions = subdivisions
        self.dashFactor = dashFactor
        self.rainStreaks = rainStreaks
        self.particles = particles
        self.glowShells = glowShells
        self.bevelled = bevelled
    }

    /// The tier of `index`, clamped to 0 … 2.
    public static func of(_ index: Int) -> ErosionPainterTier {
        all[min(max(index, 0), all.count - 1)]
    }

    /// The dashes of a streak of flow `flow` when the largest shown flow is `largest` (at least 1):
    /// 1 + ⌊dashFactor · flow / largest⌋, integers only.
    public func dashes(flow: Int, largest: Int) -> Int {
        1 + dashFactor * max(flow, 0) / max(largest, 1)
    }
}

/// The tool of the panel and the gestures (feature 524, clarification Q2): what a tap on a cell the tool acts on
/// sends. Presentation only; never in the digest or the save.
public enum ErosionPainterTool: String, Sendable, CaseIterable {
    /// Raise an editable cell by 1 (`cell.raise`); the default.
    case raise
    /// Lower an editable cell by 1 (`cell.lower`).
    case lower
    /// Dig a spillway into an editable cell, −2 (`cell.spillway`).
    case spillway
    /// Place a cloud (`cell.rain`).
    case rain

    /// The adapter control the tool sends for a cell: `cell.raise`, `cell.lower`, `cell.spillway` or `cell.rain`.
    public var controlID: String {
        switch self {
        case .raise: "cell.raise"
        case .lower: "cell.lower"
        case .spillway: "cell.spillway"
        case .rain: "cell.rain"
        }
    }

    /// Whether the tool changes terrain (raise, lower, spillway), so it acts on editable cells only.
    public var isTerrain: Bool { self != .rain }

    /// The kernel action of this tool on `cell`: `.raise`, `.lower`, `.spillway` or `.rain` of `cell`.
    public func action(_ cell: ErosionPainterCell) -> ErosionPainterAction {
        switch self {
        case .raise: .raise(cell)
        case .lower: .lower(cell)
        case .spillway: .spillway(cell)
        case .rain: .rain(cell)
        }
    }
}

/// The preview of one press or cloud drag (feature 524, clarification Q3, Q4): the change as kernel actions (one
/// action, or a clear then a rain) and what the kernel makes of them — the changed arrangement with the kernel's report
/// of it, or the kernel's first refusal. Presentation only; never in the digest, the snapshot's game state or the
/// kernel.
public struct ErosionPainterPreview: Sendable, Equatable {
    /// What the kernel makes of the actions.
    public enum Outcome: Sendable, Equatable {
        /// The kernel accepts every action: the changed arrangement and the kernel's erosion report of it.
        case accepted(arrangement: ErosionPainterArrangement, report: ErosionPainterReport)
        /// The kernel refuses with this refusal (`.stage`, the change rule's `.action(reason)`, or `.budget`).
        case refused(ErosionPainterError)
    }

    /// The actions previewed, in the order they would be sent (one action, or `.clearRain` then `.rain`).
    public let actions: [ErosionPainterAction]
    /// What the kernel makes of them.
    public let outcome: Outcome

    /// A preview of the given values (unchecked; ``of(_:level:arrangement:stage:actionsLeft:)`` computes one).
    public init(actions: [ErosionPainterAction], outcome: Outcome) {
        self.actions = actions
        self.outcome = outcome
    }

    /// The previewed report; nil when refused.
    public var report: ErosionPainterReport? {
        if case .accepted(_, let report) = outcome { return report }
        return nil
    }

    /// The previewed arrangement; nil when refused.
    public var arrangement: ErosionPainterArrangement? {
        if case .accepted(let arrangement, _) = outcome { return arrangement }
        return nil
    }

    /// The kernel's refusal; nil when accepted.
    public var refusal: ErosionPainterError? {
        if case .refused(let error) = outcome { return error }
        return nil
    }

    /// The predicted verdict: whether running the changed arrangement would win; nil when refused.
    public var wins: Bool? { report?.wins }

    /// The predicted failure of running the changed arrangement (nil when it would win or the change is refused).
    public var failure: ErosionPainterFailure? { report?.failure }

    /// The preview of `actions` from `arrangement` in `level` at `stage` with `actionsLeft` actions left, judged in the
    /// order the play's `apply(_:expecting:)` judges arrangement actions sent one after the other: `.stage` outside
    /// `playing`; then for action k (0, 1, …) the kernel's change rule (`ErosionPainterPlay.changed` on the arrangement
    /// the earlier actions made: a cell off the board or not editable, the ceiling, the reserve, the floor, rain off a
    /// rain site, on an outlet or a cloud, the cloud limit, nothing to clear; `.action("run")` for `.run`), then
    /// `.budget` when no more than k actions are left (so a clear-then-rain pair needs two); then
    /// `ErosionPainterErosion.report` of the arrangement after the last action. No actions previews the arrangement as
    /// it is. Pure; the kernel is not changed.
    public static func of(_ actions: [ErosionPainterAction], level: ErosionPainterLevel,
                          arrangement: ErosionPainterArrangement, stage: ErosionPainterStage,
                          actionsLeft: Int) -> ErosionPainterPreview {
        guard stage == .playing else { return ErosionPainterPreview(actions: actions, outcome: .refused(.stage)) }
        var next: ErosionPainterArrangement = arrangement
        for (index, action) in actions.enumerated() {
            do throws(ErosionPainterError) {
                next = try ErosionPainterPlay.changed(level, next, by: action)
            } catch {
                return ErosionPainterPreview(actions: actions, outcome: .refused(error))
            }
            guard actionsLeft > index else {
                return ErosionPainterPreview(actions: actions, outcome: .refused(.budget))
            }
        }
        let report: ErosionPainterReport = ErosionPainterErosion.report(level, arrangement: next)
        return ErosionPainterPreview(actions: actions, outcome: .accepted(arrangement: next, report: report))
    }
}

/// An immutable copy of what the renderer may read (see the file header).
public struct ErosionPainterSceneSnapshot: Sendable, Equatable {
    /// The side of the square every grid fills (clarification Q1).
    public static let boardSide: Double = 1.9

    /// The level: grid, start heights, floor, ceiling, outlets, ridges, basin, canyon, tolerances, editable cells,
    /// rain sites and fixed rain.
    public let level: ErosionPainterLevel
    /// The arrangement: the summed height edits and the placed clouds.
    public let arrangement: ErosionPainterArrangement
    /// The kernel's erosion report of the arrangement.
    public let report: ErosionPainterReport
    /// The epochs run n (the report's epochs; the failing epoch for a flood or ridge run).
    public let epochsRun: Int
    /// The shown epoch, 0 … ``epochsRun`` (presentation only; never part of the digest).
    public let shownEpoch: Int
    /// The fit scale s = 1.9 / max(W, H).
    public let fitScale: Double
    /// The failure: the play's on a failed play, otherwise the report's prediction (nil when a run would win).
    public let failure: ErosionPainterFailure?
    /// The stage.
    public let stage: ErosionPainterStage
    /// The actions left.
    public let actionsLeft: Int
    /// The action budget.
    public let budget: Int
    /// The level number, 1 … 100.
    public let levelNumber: Int
    /// The presentation time in seconds (never negative or non-finite).
    public let time: Double
    /// The heights drawn at the shown epoch, [row][column]: the start heights (e = 0), epoch e + 1's start heights,
    /// the final heights (e = n).
    public let shownHeights: [[Int]]
    /// The drains drawn at the shown epoch, [row][column]: epoch 1's (e = 0), epoch e's, the final drains (e = n).
    public let shownDrains: [[ErosionPainterDrain]]
    /// The flow drawn at the shown epoch, [row][column]: zeros at e = 0, else epoch e's flow.
    public let shownFlow: [[Int]]
    /// The largest shown flow, at least 1 (F_max of the streak widths and brightness).
    public let largestFlow: Int
    /// The ground deposited on each cell summed over epochs 1 … e, [row][column].
    public let sediment: [[Int]]
    /// The ledger at the shown epoch: ground Σ shown heights, the report's reserve, the exported ground summed over
    /// epochs 1 … e.
    public let shownLedger: ErosionPainterLedger
    /// The tool; raise from every initialiser (feature 524; presentation only; never in the digest).
    public private(set) var tool: ErosionPainterTool = .raise
    /// The previewed press or cloud drag; nil from every initialiser (feature 524; presentation only; never in the
    /// digest).
    public private(set) var preview: ErosionPainterPreview? = nil
    /// The inspected cell; nil from every initialiser (feature 524; presentation only; never in the digest).
    public private(set) var inspected: ErosionPainterCell? = nil
    /// The view orbit; the authored view from every initialiser (feature 524; presentation only; never in the digest).
    public private(set) var orbit: ErosionPainterViewOrbit = .authored

    /// A snapshot of `play` with epoch `shownEpoch` shown (clamped to 0 … the epochs run), at presentation time `time`
    /// (a non-finite or negative time becomes 0). Copies the play's report; never holds the kernel.
    public init(play: ErosionPainterPlay, shownEpoch: Int, levelNumber: Int, time: Double) {
        self.init(level: play.level, arrangement: play.arrangement, report: play.report,
                  failure: play.failure ?? play.report.failure, stage: play.stage, actionsLeft: play.actionsLeft,
                  shownEpoch: shownEpoch, levelNumber: levelNumber, time: time)
    }

    /// A snapshot of `report` of `arrangement` in `level` with the given failure, stage and actions left, unchecked
    /// (presentation variants and tests: failures and stages a play may not reach); `shownEpoch` is clamped to 0 …
    /// the report's epochs and `time` made finite and non-negative.
    init(level: ErosionPainterLevel, arrangement: ErosionPainterArrangement, report: ErosionPainterReport,
         failure: ErosionPainterFailure?, stage: ErosionPainterStage, actionsLeft: Int, shownEpoch: Int,
         levelNumber: Int, time: Double) {
        self.level = level
        self.arrangement = arrangement
        self.report = report
        let epochs: [ErosionPainterEpoch] = report.epochs
        let run: Int = epochs.count
        let shown: Int = min(max(shownEpoch, 0), run)
        epochsRun = run
        self.shownEpoch = shown
        fitScale = Self.fitScale(width: level.width, height: level.height)
        self.failure = failure
        self.stage = stage
        self.actionsLeft = actionsLeft
        budget = level.budget
        self.levelNumber = levelNumber
        self.time = time.isFinite ? max(0, time) : 0

        // The heights: start (e = 0), epoch e + 1's start (0 < e < n), final (e = n).
        let heights: [[Int]]
        if shown == 0 {
            heights = report.startHeights
        } else if shown < run {
            heights = epochs[shown].heights
        } else {
            heights = report.finalHeights
        }
        shownHeights = heights
        // The drains: epoch 1's (e = 0), epoch e's (0 < e < n), final (e = n).
        if shown == 0 {
            shownDrains = epochs.first?.drains ?? report.finalDrains
        } else if shown < run {
            shownDrains = epochs[shown - 1].drains
        } else {
            shownDrains = report.finalDrains
        }
        // The flow, the deposits and the exported ground of epochs 1 … e.
        let zeros: [[Int]] = Self.zeros(like: report.startHeights)
        shownFlow = shown == 0 ? zeros : epochs[shown - 1].flow
        var largest: Int = 1
        for line in shownFlow {
            for value in line where value > largest { largest = value }
        }
        largestFlow = largest
        var deposits: [[Int]] = zeros
        var exported: Int = 0
        for index in 0..<shown {
            let epoch: ErosionPainterEpoch = epochs[index]
            exported += epoch.exported
            for row in deposits.indices where row < epoch.deposited.count {
                for column in deposits[row].indices where column < epoch.deposited[row].count {
                    deposits[row][column] += epoch.deposited[row][column]
                }
            }
        }
        sediment = deposits
        var ground: Int = 0
        for line in heights {
            for value in line { ground += value }
        }
        shownLedger = ErosionPainterLedger(ground: ground, reserve: report.ledger.reserve, exported: exported)
    }

    /// A grid of zeros of the shape of `grid`.
    static func zeros(like grid: [[Int]]) -> [[Int]] {
        var rows: [[Int]] = []
        for line in grid { rows.append([Int](repeating: 0, count: line.count)) }
        return rows
    }

    /// The fit scale s = 1.9 / max(W, H) (W and H at least 1).
    public static func fitScale(width: Int, height: Int) -> Double {
        boardSide / Double(max(width, height, 1))
    }

    /// Whether the play is won (the won stage, or the result shown after a winning run).
    public var isWon: Bool { stage == .won || (stage == .result && failure == nil) }

    /// The shown height of `cell`; nil off the board.
    public func shownHeight(_ cell: ErosionPainterCell) -> Int? {
        guard shownHeights.indices.contains(cell.row), shownHeights[cell.row].indices.contains(cell.column) else {
            return nil
        }
        return shownHeights[cell.row][cell.column]
    }

    /// Whether ridge `ridge` is held at the shown epoch: its shown height is at least its guard (false for a ridge the
    /// level lacks).
    public func isHeld(_ ridge: Int) -> Bool {
        guard level.ridges.indices.contains(ridge) else { return false }
        let marker: ErosionPainterRidge = level.ridges[ridge]
        guard let height = shownHeight(marker.cell) else { return false }
        return height >= marker.guardHeight
    }

    /// Whether canyon cell `canyonCell` is on target at the shown epoch: its shown drain is toward its target drain and
    /// its shown height is within the depth tolerance of its target height (false for a canyon cell the level lacks).
    public func isOnTarget(_ canyonCell: Int) -> Bool {
        guard level.canyon.indices.contains(canyonCell) else { return false }
        let target: ErosionPainterCanyonCell = level.canyon[canyonCell]
        guard let height = shownHeight(target.cell), shownDrains.indices.contains(target.cell.row),
              shownDrains[target.cell.row].indices.contains(target.cell.column) else { return false }
        return shownDrains[target.cell.row][target.cell.column] == .toward(target.drain)
            && abs(height - target.targetHeight) <= level.depthTolerance
    }

    /// Whether the basin is dry at the shown epoch: no basin cell is a pit with flow above 0 in epoch e (always at
    /// e = 0).
    public var isBasinDry: Bool {
        guard shownEpoch > 0, shownEpoch <= report.epochs.count else { return true }
        let epoch: ErosionPainterEpoch = report.epochs[shownEpoch - 1]
        for cell in level.basin {
            guard epoch.drains.indices.contains(cell.row), epoch.drains[cell.row].indices.contains(cell.column),
                  epoch.flow.indices.contains(cell.row), epoch.flow[cell.row].indices.contains(cell.column) else {
                continue
            }
            if epoch.drains[cell.row][cell.column] == .pit && epoch.flow[cell.row][cell.column] > 0 { return false }
        }
        return true
    }

    // MARK: Presentation state (feature 524)

    /// This snapshot with `tool` chosen (presentation only: nothing else changes).
    public func choosing(_ tool: ErosionPainterTool) -> ErosionPainterSceneSnapshot {
        var copy: ErosionPainterSceneSnapshot = self
        copy.tool = tool
        return copy
    }

    /// This snapshot with `actions` previewed: ``preview`` is
    /// ``ErosionPainterPreview/of(_:level:arrangement:stage:actionsLeft:)`` of this snapshot's level, arrangement,
    /// stage and actions left — the kernel's own judgement. Presentation only: nothing else changes.
    public func previewing(_ actions: [ErosionPainterAction]) -> ErosionPainterSceneSnapshot {
        var copy: ErosionPainterSceneSnapshot = self
        copy.preview = ErosionPainterPreview.of(actions, level: level, arrangement: arrangement, stage: stage,
                                                actionsLeft: actionsLeft)
        return copy
    }

    /// This snapshot without a preview (presentation only).
    public func clearingPreview() -> ErosionPainterSceneSnapshot {
        var copy: ErosionPainterSceneSnapshot = self
        copy.preview = nil
        return copy
    }

    /// This snapshot with `cell` inspected (nil, or a cell off the board, clears the inspection); presentation only.
    public func inspecting(_ cell: ErosionPainterCell?) -> ErosionPainterSceneSnapshot {
        var copy: ErosionPainterSceneSnapshot = self
        if let target = cell, level.contains(target) {
            copy.inspected = target
        } else {
            copy.inspected = nil
        }
        return copy
    }

    /// This snapshot seen from `orbit` (clamped); presentation only.
    public func orbiting(_ orbit: ErosionPainterViewOrbit) -> ErosionPainterSceneSnapshot {
        var copy: ErosionPainterSceneSnapshot = self
        copy.orbit = orbit.clamped()
        return copy
    }

    /// This snapshot with the adapter's presentation state: `tool`, `preview` as given (the adapter computed it from
    /// the same play), the inspected `cell` (off the board: none) and `orbit` (clamped).
    func presenting(tool: ErosionPainterTool, preview: ErosionPainterPreview?, inspected cell: ErosionPainterCell?,
                    orbit: ErosionPainterViewOrbit) -> ErosionPainterSceneSnapshot {
        var copy: ErosionPainterSceneSnapshot = choosing(tool).inspecting(cell).orbiting(orbit)
        copy.preview = preview
        return copy
    }
}
