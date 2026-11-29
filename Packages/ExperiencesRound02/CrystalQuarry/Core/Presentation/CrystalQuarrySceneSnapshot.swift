// CrystalQuarrySceneSnapshot — feature 533 (R02-G24-03) T-R02G2403-002 (FR-R02G2403-002, 003, 004; clarifications
// Q1–Q4; research R1, R3, R11; data-model.md; contracts/api.md). What the renderer may read: an immutable copy of the
// kernel's state — the level (lattice W × H, seeds, bedrock seeds, planes in ascending order, nodes with kinds, seams
// with critical flags, energy, budget); the play state (stage, plan with splits and lifts, selected plane, actions
// left); the kernel's commit report of the current plan (chunks and pieces [row][column], piece names, steps with cost,
// energy before and crossed seams, energy spent and left, lifted and supported pieces, support graph, exposed nodes and
// seams, first failure); the view state: the fit scale s = min(1.9 / W, 1.5 / H), the failure, the budget, the level
// number, the lift fraction f (0 … 1) and the presentation time; plus the palette and the three quality tiers. While
// playing the report is the predicted commit report of the plan (drawn as a ghost); after the commit it is the same
// report, with the pieces parted and the lifted pieces risen to 0.45 · f. Every drawn value is the report's integers,
// never re-judged (research R3): a target is filled when it is in `exposedNodes`, a seam bright when it is in
// `exposedSeams`, a pip filled when its piece is in `supported`; the fracture edges are the unit edges between two
// pieces of one chunk, the chunk edges the unit edges between two chunks, the largest chunk the one with most cells
// (ties to the lowest index). The renderer never holds the kernel, so no drawing result can change the game (renderer
// purity). Lives in `Core/Presentation/`, outside the kernel's source scans of features 531 and 532 (research R2).
// Modelled on `ErosionPainterSceneSnapshot` (feature 523).
//
// Feature 534 (R02-G24-04) T-R02G2404-002 (FR-R02G2404-002, 004, 005, 006, 008, 013, 014; SC-R02G2404-003, 006;
// clarifications Q2–Q4; research R6, R7, R9) adds, presentation only: the preview of a stroke, a piece press or a panel
// request (``CrystalQuarryPreview``: the kernel actions — a split with the select it needs, or a lift or an unlift —
// and what the kernel's own play makes of them applied in turn to a copy of the play with `CrystalQuarryPlay.apply`,
// never a second implementation: the changed plan's commit report and verdict with the split's record, or the first
// refusal); the inspected cell; and the view orbit (``CrystalQuarryViewOrbit``). Every initialiser leaves no preview,
// no inspection and the authored orbit, so the drawing of R02-G24-03 is unchanged; none of it enters the digest (the
// snapshot never does) and nothing is saved (snapshot schema 1).
import Foundation
import VisualCoreMath

/// The palette of Crystal Quarry, as linear colours 0 … 1 with alpha 1 (slate obsidian, emerald and molten rose;
/// clarification Q2).
public enum CrystalQuarryPalette {
    /// The quarry at the bottom of the backdrop, #141821.
    public static let quarryLow: Vec4 = rgb(0x14, 0x18, 0x21)
    /// The quarry at the top of the backdrop, #05070B.
    public static let quarryHigh: Vec4 = rgb(0x05, 0x07, 0x0B)
    /// The quarry floor plate, #1B1D22.
    public static let floor: Vec4 = rgb(0x1B, 0x1D, 0x22)
    /// The quarry floor's edge, #2A2D33.
    public static let floorEdge: Vec4 = rgb(0x2A, 0x2D, 0x33)
    /// The slate of every piece's faces, #2B2F36.
    public static let slate: Vec4 = rgb(0x2B, 0x2F, 0x36)
    /// The deep slate the per-chunk hash mixes toward, #16181D.
    public static let slateDeep: Vec4 = rgb(0x16, 0x18, 0x1D)
    /// The obsidian sheen of faces and bevels turned toward the key light, #6E7A8C.
    public static let obsidianSheen: Vec4 = rgb(0x6E, 0x7A, 0x8C)
    /// The bedrock chunks, hatched, #3A3630.
    public static let bedrock: Vec4 = rgb(0x3A, 0x36, 0x30)
    /// The chunk-edge lines on every boundary between chunks, #0A0B0E.
    public static let chunkEdge: Vec4 = rgb(0x0A, 0x0B, 0x0E)
    /// The jagged fracture lines between pieces of one chunk, #FFB347.
    public static let fracture: Vec4 = rgb(0xFF, 0xB3, 0x47)
    /// The glowing seam ribbons, #8FF5D2.
    public static let seam: Vec4 = rgb(0x8F, 0xF5, 0xD2)
    /// A target gem, emerald, #2BD98B.
    public static let emerald: Vec4 = rgb(0x2B, 0xD9, 0x8B)
    /// A target gem's facets, #0F7A4E.
    public static let emeraldDeep: Vec4 = rgb(0x0F, 0x7A, 0x4E)
    /// A critical gem and a critical seam's core line, molten rose, #FF4F7B.
    public static let moltenRose: Vec4 = rgb(0xFF, 0x4F, 0x7B)
    /// A plain gem, #9FB4C8.
    public static let plainGem: Vec4 = rgb(0x9F, 0xB4, 0xC8)
    /// A cleavage plane's dashed line, #7F8FA6.
    public static let planeLine: Vec4 = rgb(0x7F, 0x8F, 0xA6)
    /// The selected plane's solid line, #E8F1FF.
    public static let selectedPlane: Vec4 = rgb(0xE8, 0xF1, 0xFF)
    /// A lifted piece's outline (dashed before the commit, solid after), #D7E3F4.
    public static let liftOutline: Vec4 = rgb(0xD7, 0xE3, 0xF4)
    /// The gauge plate, #1A1E26.
    public static let gaugePlate: Vec4 = rgb(0x1A, 0x1E, 0x26)
    /// The energy bar's spent segment, #4A3A2E.
    public static let energySpent: Vec4 = rgb(0x4A, 0x3A, 0x2E)
    /// The energy bar's left segment, #FFB347.
    public static let energyLeft: Vec4 = rgb(0xFF, 0xB3, 0x47)
    /// The energy bar's ticks, #E0E6EE.
    public static let tick: Vec4 = rgb(0xE0, 0xE6, 0xEE)
    /// A pip (filled or hollow), #2BD98B.
    public static let pip: Vec4 = rgb(0x2B, 0xD9, 0x8B)
    /// A lit actions bar, #E8C26A.
    public static let actionsLit: Vec4 = rgb(0xE8, 0xC2, 0x6A)
    /// An unlit actions bar, #2A2E38.
    public static let actionsUnlit: Vec4 = rgb(0x2A, 0x2E, 0x38)
    /// What a failure names, violet magenta, #C34CFF (research R15: feature 523's #FF4FD8 lies too close to molten
    /// rose).
    public static let broken: Vec4 = rgb(0xC3, 0x4C, 0xFF)
    /// The glow shells and the won blaze, #FFF1E0.
    public static let glow: Vec4 = rgb(0xFF, 0xF1, 0xE0)

    /// The palette's main hex values (quarry high, slate, emerald, molten rose, quarry low), as registered in the
    /// catalog.
    public static let hex: [String] = ["#05070B", "#2B2F36", "#2BD98B", "#FF4F7B", "#141821"]

    /// Every colour of the palette by name with its hex value, in the order of clarification Q2 (27 entries).
    static let all: [(name: String, hex: String, colour: Vec4)] = [
        ("quarryLow", "#141821", quarryLow), ("quarryHigh", "#05070B", quarryHigh), ("floor", "#1B1D22", floor),
        ("floorEdge", "#2A2D33", floorEdge), ("slate", "#2B2F36", slate), ("slateDeep", "#16181D", slateDeep),
        ("obsidianSheen", "#6E7A8C", obsidianSheen), ("bedrock", "#3A3630", bedrock),
        ("chunkEdge", "#0A0B0E", chunkEdge), ("fracture", "#FFB347", fracture), ("seam", "#8FF5D2", seam),
        ("emerald", "#2BD98B", emerald), ("emeraldDeep", "#0F7A4E", emeraldDeep),
        ("moltenRose", "#FF4F7B", moltenRose), ("plainGem", "#9FB4C8", plainGem),
        ("planeLine", "#7F8FA6", planeLine), ("selectedPlane", "#E8F1FF", selectedPlane),
        ("liftOutline", "#D7E3F4", liftOutline), ("gaugePlate", "#1A1E26", gaugePlate),
        ("energySpent", "#4A3A2E", energySpent), ("energyLeft", "#FFB347", energyLeft), ("tick", "#E0E6EE", tick),
        ("pip", "#2BD98B", pip), ("actionsLit", "#E8C26A", actionsLit), ("actionsUnlit", "#2A2E38", actionsUnlit),
        ("broken", "#C34CFF", broken), ("glow", "#FFF1E0", glow),
    ]

    /// The linear colour of 8-bit components, alpha 1.
    static func rgb(_ r: Int, _ g: Int, _ b: Int) -> Vec4 {
        Vec4(Double(r) / 255, Double(g) / 255, Double(b) / 255, 1)
    }
}

/// A quality tier: what the scene draws beyond the shared content (clarification Q3). The backdrop, the floor, every
/// piece's front face inside its bevel, the node centres, seam paths, plane lines, fracture lines, lift heights, pips,
/// gauges, actions bars and colours are the same at every tier; only the bevels, the sparkle, the dust and the glow
/// differ.
public struct CrystalQuarryTier: Sendable, Equatable, Hashable {
    /// The tier's name, `level-0` … `level-2`.
    public let name: String
    /// The tier's index, 0 (richest) … 2 (the design's "Tier 0, D3-safe").
    public let index: Int
    /// The bevel segments on every piece's front and top edges (3, 1, 0: square edges).
    public let bevelSegments: Int
    /// The sparkle points on exposed gems and seams (48, 24, 0: none).
    public let sparkle: Int
    /// The dust particles in the fracture grooves and below lifted pieces (64, 32, 0: none).
    public let dust: Int
    /// The glow shells around gems, exposed seams and committed fractures (2, 1, 0: no glow).
    public let glowShells: Int

    /// The bevel width as a fraction of the fit scale s at the bevelled tiers (research R5).
    public static let bevelShare: Double = 0.06

    /// The three tiers, richest first.
    public static let all: [CrystalQuarryTier] = [
        CrystalQuarryTier(index: 0, bevelSegments: 3, sparkle: 48, dust: 64, glowShells: 2),
        CrystalQuarryTier(index: 1, bevelSegments: 1, sparkle: 24, dust: 32, glowShells: 1),
        CrystalQuarryTier(index: 2, bevelSegments: 0, sparkle: 0, dust: 0, glowShells: 0),
    ]

    /// A tier of the given values, named `level-<index>`.
    init(index: Int, bevelSegments: Int, sparkle: Int, dust: Int, glowShells: Int) {
        name = "level-\(index)"
        self.index = index
        self.bevelSegments = bevelSegments
        self.sparkle = sparkle
        self.dust = dust
        self.glowShells = glowShells
    }

    /// The tier of `index`, clamped to 0 … 2.
    public static func of(_ index: Int) -> CrystalQuarryTier {
        all[min(max(index, 0), all.count - 1)]
    }

    /// Whether the pieces' edges are bevelled (true, true, false: square edges).
    public var isBevelled: Bool { bevelSegments > 0 }

    /// The bevel width at fit scale `scale`: 0.06 · s at the bevelled tiers, 0 at `level-2`.
    public func bevelWidth(scale: Double) -> Double {
        isBevelled ? Self.bevelShare * scale : 0
    }
}

/// A unit edge between two neighbouring lattice cells, `a` before `b` in (row, column) order: `b` lies east or south
/// of `a`.
public struct CrystalQuarryEdge: Sendable, Hashable {
    /// The first cell (the west or north one).
    public let a: CrystalQuarryCell
    /// The second cell (the east or south one).
    public let b: CrystalQuarryCell

    /// The edge between the neighbouring cells `p` and `q`, in either order.
    public init(_ p: CrystalQuarryCell, _ q: CrystalQuarryCell) {
        if q < p {
            a = q
            b = p
        } else {
            a = p
            b = q
        }
    }

    /// The edge between the neighbouring cells `a` and `b`, ordered as ``init(_:_:)`` orders them.
    public init(a: CrystalQuarryCell, b: CrystalQuarryCell) {
        self.init(a, b)
    }

    /// Whether the edge is vertical on the front face (between a cell and its east neighbour).
    public var isVertical: Bool { a.row == b.row }
}

/// The preview of one stroke, piece press or panel request (feature 534, clarifications Q2, Q3): the kernel actions
/// (a split with the select it needs, or a lift or an unlift) and what the kernel's own play makes of them applied in
/// turn to a copy of the play — the changed plan's commit report (its verdict and failure) with the split's record —
/// or the first refusal. Presentation only; never in the digest, the snapshot's game state or the kernel.
public struct CrystalQuarryPreview: Sendable, Equatable {
    /// The actions previewed, in the order they would be sent (`select` before `split` when the plane changes).
    public let actions: [CrystalQuarryAction]
    /// The kernel's commit report of the plan after every action (its verdict and predicted failure), or the first
    /// refusal (`.stage` outside playing, `.action(reason)`, `.budget`).
    public let outcome: Result<CrystalQuarryReport, CrystalQuarryError>
    /// The record of the last split among the actions (cost, energy before, crossed seams): the changed report's last
    /// step; nil without a split or when refused.
    public let step: CrystalQuarryStep?

    /// A preview of the given values (unchecked; ``of(_:play:)`` computes one).
    public init(actions: [CrystalQuarryAction], outcome: Result<CrystalQuarryReport, CrystalQuarryError>,
                step: CrystalQuarryStep?) {
        self.actions = actions
        self.outcome = outcome
        self.step = step
    }

    /// The previewed report; nil when refused.
    public var report: CrystalQuarryReport? {
        if case .success(let report) = outcome { return report }
        return nil
    }

    /// The kernel's refusal; nil when accepted.
    public var refusal: CrystalQuarryError? {
        if case .failure(let error) = outcome { return error }
        return nil
    }

    /// Whether the kernel accepts every action.
    public var isAccepted: Bool { refusal == nil }

    /// The predicted verdict: whether committing the changed plan would win; nil when refused.
    public var wins: Bool? { report?.wins }

    /// The predicted failure of committing the changed plan (nil when it would win or the change is refused).
    public var failure: CrystalQuarryFailure? { report?.failure }

    /// The split the actions plan (the piece name and the plane, as recorded); nil without one or when refused.
    public var split: CrystalQuarrySplit? { step?.split }

    /// The preview of `actions` on `play`: each applied in turn to a copy of the play with the kernel's own
    /// `apply(_:expecting:)` (the copy's fingerprint expected, so `.stale` cannot arise); the first refusal, or the
    /// copy's report with the record of the last split (`report.steps.last` after it). No actions previews the
    /// current report. Pure: `play` is not changed.
    public static func of(_ actions: [CrystalQuarryAction], play: CrystalQuarryPlay) -> CrystalQuarryPreview {
        var copy: CrystalQuarryPlay = play
        var step: CrystalQuarryStep? = nil
        for action in actions {
            do throws(CrystalQuarryError) {
                try copy.apply(action, expecting: copy.fingerprint)
            } catch {
                return CrystalQuarryPreview(actions: actions, outcome: .failure(error), step: nil)
            }
            if case .split = action { step = copy.report.steps.last }
        }
        return CrystalQuarryPreview(actions: actions, outcome: .success(copy.report), step: step)
    }
}

/// An immutable copy of what the renderer may read (see the file header).
public struct CrystalQuarrySceneSnapshot: Sendable, Equatable {
    /// The widest extent of the slab, x −0.95 … 0.95 (clarification Q1).
    public static let slabWidth: Double = 1.9
    /// The tallest extent of the slab, z 0.1 … 1.6 (clarification Q1).
    public static let slabHeight: Double = 1.5

    /// The level: lattice, seeds, bedrock, nodes, seams, planes, energy and budget.
    public let level: CrystalQuarryLevel
    /// The stage.
    public let stage: CrystalQuarryStage
    /// The plan: the splits in plan order and the lifts.
    public let plan: CrystalQuarryPlan
    /// The selected cleavage plane.
    public let selected: CrystalQuarryPlane
    /// The kernel's commit report of the plan (the predicted one while playing).
    public let report: CrystalQuarryReport
    /// The failure: the play's on a failed play, otherwise the report's prediction (nil when a commit would win). The
    /// renderer marks it broken only in stage `failed` (clarification Q3).
    public let failure: CrystalQuarryFailure?
    /// The fit scale s = min(1.9 / W, 1.5 / H).
    public let fitScale: Double
    /// The actions left.
    public let actionsLeft: Int
    /// The action budget.
    public let budget: Int
    /// The level number, 1 … 100.
    public let levelNumber: Int
    /// The lift fraction f, 0 … 1 (presentation only; never part of the digest; research R11).
    public let liftFraction: Double
    /// The presentation time in seconds (never negative or non-finite).
    public let time: Double
    /// The previewed actions with the kernel's judgement; nil from every initialiser (feature 534; presentation only;
    /// never in the digest).
    public private(set) var preview: CrystalQuarryPreview? = nil
    /// The inspected cell; nil from every initialiser (feature 534; presentation only; never in the digest).
    public private(set) var inspected: CrystalQuarryCell? = nil
    /// The view orbit; the authored view from every initialiser (feature 534; presentation only; never in the digest).
    public private(set) var orbit: CrystalQuarryViewOrbit = .authored

    /// A snapshot of `play` with lift fraction `liftFraction` (clamped to 0 … 1; non-finite becomes 0), at
    /// presentation time `time` (a non-finite or negative time becomes 0). Copies the play's report; never holds the
    /// kernel.
    public init(play: CrystalQuarryPlay, liftFraction: Double, levelNumber: Int, time: Double) {
        self.init(level: play.level, stage: play.stage, plan: play.plan, selected: play.selected,
                  report: play.report, failure: play.failure ?? play.report.failure, actionsLeft: play.actionsLeft,
                  liftFraction: liftFraction, levelNumber: levelNumber, time: time)
    }

    /// A snapshot of `report` of `plan` in `level` with the given stage, selection, failure and actions left, unchecked
    /// (presentation variants and tests: failures and stages a play may not reach); `liftFraction` is clamped to
    /// 0 … 1 and `time` made finite and non-negative.
    init(level: CrystalQuarryLevel, stage: CrystalQuarryStage, plan: CrystalQuarryPlan, selected: CrystalQuarryPlane,
         report: CrystalQuarryReport, failure: CrystalQuarryFailure?, actionsLeft: Int, liftFraction: Double,
         levelNumber: Int, time: Double) {
        self.level = level
        self.stage = stage
        self.plan = plan
        self.selected = selected
        self.report = report
        self.failure = failure
        fitScale = Self.fitScale(width: level.width, height: level.height)
        self.actionsLeft = actionsLeft
        budget = level.budget
        self.levelNumber = levelNumber
        self.liftFraction = liftFraction.isFinite ? min(max(liftFraction, 0), 1) : 0
        self.time = time.isFinite ? max(0, time) : 0
    }

    /// The fit scale s = min(1.9 / W, 1.5 / H) (W and H at least 1).
    public static func fitScale(width: Int, height: Int) -> Double {
        min(slabWidth / Double(max(width, 1)), slabHeight / Double(max(height, 1)))
    }

    /// Whether the play is won (the won stage, or the result shown after a winning commit).
    public var isWon: Bool { stage == .won || (stage == .result && failure == nil) }

    /// Whether the plan is committed: stage `won`, `failed` or `result`.
    public var isCommitted: Bool { stage == .won || stage == .failed || stage == .result }

    /// Whether `cell` is on the lattice.
    func contains(_ cell: CrystalQuarryCell) -> Bool {
        report.pieces.indices.contains(cell.row) && report.pieces[cell.row].indices.contains(cell.column)
    }

    /// The report's piece name holding `cell`; `cell` itself off the lattice.
    public func pieceOf(_ cell: CrystalQuarryCell) -> CrystalQuarryCell {
        guard contains(cell) else { return cell }
        return report.pieces[cell.row][cell.column]
    }

    /// Whether piece `piece` (a piece name) is in the report's `lifted`.
    public func isLifted(_ piece: CrystalQuarryCell) -> Bool { report.lifted.contains(piece) }

    /// Whether piece `piece` (a piece name) is in the report's `supported`.
    public func isSupported(_ piece: CrystalQuarryCell) -> Bool { report.supported.contains(piece) }

    /// Whether node `node` is in the report's `exposedNodes`.
    public func isExposed(node: Int) -> Bool { report.exposedNodes.contains(node) }

    /// Whether seam `seam` is in the report's `exposedSeams`.
    public func isExposed(seam: Int) -> Bool { report.exposedSeams.contains(seam) }

    /// The chunk with most cells, ties to the lowest index (0 for an empty lattice).
    public var largestChunk: Int {
        var counts: [Int] = [Int](repeating: 0, count: max(level.seeds.count, 1))
        for line in report.chunks {
            for chunk in line where counts.indices.contains(chunk) { counts[chunk] += 1 }
        }
        var best: Int = 0
        for index in counts.indices where counts[index] > counts[best] { best = index }
        return best
    }

    /// The unit edges of the lattice, each once: for every cell in (row, column) order its east, then its south
    /// neighbour when on the lattice.
    func unitEdges() -> [CrystalQuarryEdge] {
        var edges: [CrystalQuarryEdge] = []
        for row in 0..<report.pieces.count {
            for column in 0..<report.pieces[row].count {
                let cell: CrystalQuarryCell = CrystalQuarryCell(column: column, row: row)
                let east: CrystalQuarryCell = CrystalQuarryCell(column: column + 1, row: row)
                let south: CrystalQuarryCell = CrystalQuarryCell(column: column, row: row + 1)
                if contains(east) { edges.append(CrystalQuarryEdge(cell, east)) }
                if contains(south) { edges.append(CrystalQuarryEdge(cell, south)) }
            }
        }
        return edges
    }

    /// The chunk of `cell` (on the lattice).
    func chunk(_ cell: CrystalQuarryCell) -> Int { report.chunks[cell.row][cell.column] }

    /// The unit edges between two pieces of one chunk (the fracture lines), in (row, column) order of their first
    /// cell, east before south.
    public var fractureEdges: [CrystalQuarryEdge] {
        var edges: [CrystalQuarryEdge] = []
        for edge in unitEdges() where chunk(edge.a) == chunk(edge.b) && pieceOf(edge.a) != pieceOf(edge.b) {
            edges.append(edge)
        }
        return edges
    }

    /// The unit edges between two chunks (the chunk-edge lines), in (row, column) order of their first cell, east
    /// before south.
    public var chunkEdges: [CrystalQuarryEdge] {
        var edges: [CrystalQuarryEdge] = []
        for edge in unitEdges() where chunk(edge.a) != chunk(edge.b) { edges.append(edge) }
        return edges
    }

    // MARK: Presentation state (feature 534)

    /// This snapshot with `preview` shown (nil: none), as computed from the same play
    /// (``CrystalQuarryPreview/of(_:play:)`` or `CrystalQuarryExperienceCore.preview(_:)`). Presentation only: nothing
    /// else changes.
    public func previewing(_ preview: CrystalQuarryPreview?) -> CrystalQuarrySceneSnapshot {
        var copy: CrystalQuarrySceneSnapshot = self
        copy.preview = preview
        return copy
    }

    /// This snapshot without a preview (presentation only).
    public func clearingPreview() -> CrystalQuarrySceneSnapshot {
        previewing(nil)
    }

    /// This snapshot with `cell` inspected (nil, or a cell off the lattice, clears the inspection); presentation only.
    public func inspecting(_ cell: CrystalQuarryCell?) -> CrystalQuarrySceneSnapshot {
        var copy: CrystalQuarrySceneSnapshot = self
        if let target = cell, contains(target) {
            copy.inspected = target
        } else {
            copy.inspected = nil
        }
        return copy
    }

    /// This snapshot seen from `orbit` (clamped); presentation only.
    public func orbiting(_ orbit: CrystalQuarryViewOrbit) -> CrystalQuarrySceneSnapshot {
        var copy: CrystalQuarrySceneSnapshot = self
        copy.orbit = orbit.clamped()
        return copy
    }

    /// This snapshot with the adapter's presentation state: `preview` as given (the adapter computed it from the same
    /// play), the inspected `cell` (off the lattice: none) and `orbit` (clamped).
    func presenting(preview: CrystalQuarryPreview?, inspected cell: CrystalQuarryCell?,
                    orbit: CrystalQuarryViewOrbit) -> CrystalQuarrySceneSnapshot {
        previewing(preview).inspecting(cell).orbiting(orbit)
    }
}
