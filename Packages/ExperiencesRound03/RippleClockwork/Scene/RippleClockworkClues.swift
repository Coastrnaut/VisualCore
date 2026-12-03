// RippleClockworkClues — feature R03-G02-07 T-R03G0207-018 and T-R03G0207-023 (agent F) (FR-R03G0207-008, 009,
// 010; SC-R03G0207-005; US4, US5; spec clarifications 1, 4, 8; research D5, D9; contract
// specs/r03-g02-07-onboarding-progression-and-accessib/contracts/guide.md §Ripple Clockwork). The colour-independent
// clues of Ripple Clockwork and the game's mapping onto the shared comfort layer (`GuideComfort`,
// VisualCoreExperience).
//
// Clues (clarification 1, research D5): node order 0 … 3 → circle, triangle, square, hexagon, all solid (the corner
// count grows with the order: 0, 3, 4, 6); every capsule → plus, crosshatched (a pattern no node uses); the gear driven
// by dial d = 0 … 2 → diamond, star, ring, all striped. No clue on the path, the particle, the sheet or a gear without
// a dial. Drawn with the shared `SurfaceClue` (VisualCoreParameters) as a darkening c · (1 − 0.45 · coverage) of the
// linear colour, antialias 0.08 cell units.
//
// Cells (clarification 8), fixed per part from scene geometry, in world units (1 world unit = 1,024 grid units, the
// conversion of `RippleClockworkSceneCompiler`: a node sphere and a capsule have radius r ÷ 1,024): a node 0.5 × its
// radius, a capsule 0.5 × its radius, a gear ring 2 × its tube radius `ringTubeRadius(gear, reach:)` =
// min(0.004 R, 0.1 · A ÷ 1,024). So every node and capsule spans at least 4 cells across its diameter, and every ring
// at least 2π ÷ 0.2 ≈ 31 cells around its orbit.
//
// Unlit fallback (edge case "Clue on the unlit fallback", research D5): with clues on, nodes are drawn at relative
// luminance 0.55, dial-driven gears 0.30 and capsules 0.12; other parts keep their colour.
//
// Comfort (US5, research D9): `shakeDial` → shared `shake`, `lockGear` → `lock`, `flashBudget` → `flashBudget`,
// `none` → `none`, presented by `GuideCelebration.cue`; the cycle preview steps 16 ticks under Reduce Motion, else 1.
// Pure arithmetic and table lookups; no clock, no random source, no device read, no heap allocation per call.
import Foundation
import RippleClockworkCore
import VisualCoreExperience
import VisualCoreParameters

/// The colour-independent clue of one part: a shared clue shape and pattern and the spoken shape name.
///
/// Range: any shape, pattern and name (the game's values come from ``ClockClueSet``). Cost: O(1). Deterministic.
public struct ClockClue: Sendable, Equatable {
    /// The shape drawn in each clue cell.
    public let shape: ClueShape
    /// The fill pattern of the shape.
    public let pattern: CluePattern
    /// The spoken shape name used in accessibility labels: "circle", "triangle", "square", "hexagon" (nodes),
    /// "crosses" (capsules), "diamonds", "stars", "rings" (dial gears).
    public let name: String

    /// A clue of the given values, unchecked (``ClockClueSet`` gives the game's). Cost: O(1).
    public init(shape: ClueShape, pattern: CluePattern, name: String) {
        self.shape = shape
        self.pattern = pattern
        self.name = name
    }
}

/// The fixed clues of Ripple Clockwork's parts and the constants of their drawing (clarifications 1 and 8, research
/// D5).
///
/// Cost: O(1) per call except ``clue(kind:index:level:)`` on a gear (O(dials) for the dial lookup and O(gears) for
/// the reach). Deterministic: pure functions of their inputs.
public enum ClockClueSet {
    /// The darkening of covered pixels: c · (1 − 0.45 · coverage) on the linear colour.
    public static let darkening: Double = 0.45
    /// The clue antialias width in cell units: 0.08.
    public static let antialias: Double = 0.08
    /// The node cell as a fraction of the node radius: 0.5.
    public static let nodeCellFraction: Double = 0.5
    /// The capsule cell as a fraction of the capsule radius: 0.5.
    public static let capsuleCellFraction: Double = 0.5
    /// The gear cell as a multiple of the ring tube radius: 2.
    public static let ringCellFactor: Double = 2

    /// The node clues by order 0 … 3: circle, triangle, square, hexagon, all solid.
    static let nodeClues: [ClockClue] = [
        ClockClue(shape: .circle, pattern: .solid, name: "circle"),
        ClockClue(shape: .triangle, pattern: .solid, name: "triangle"),
        ClockClue(shape: .square, pattern: .solid, name: "square"),
        ClockClue(shape: .hexagon, pattern: .solid, name: "hexagon"),
    ]
    /// The dial-gear clues by dial 0 … 2: diamond, star, ring, all striped.
    static let gearClues: [ClockClue] = [
        ClockClue(shape: .diamond, pattern: .stripes, name: "diamonds"),
        ClockClue(shape: .star, pattern: .stripes, name: "stars"),
        ClockClue(shape: .ring, pattern: .stripes, name: "rings"),
    ]

    /// The clue of every capsule: plus, crosshatched, "crosses".
    public static let capsule: ClockClue = ClockClue(shape: .plus, pattern: .crosshatch, name: "crosses")

    /// The clue of the node of order `order` (0 … 3), or nil for any other order (a level has at most 4 nodes in the
    /// catalog). Cost: O(1). Deterministic.
    public static func node(order: Int) -> ClockClue? {
        order >= 0 && order < nodeClues.count ? nodeClues[order] : nil
    }

    /// The clue of the gear driven by dial `dial` (0 … 2), or nil for any other dial index (a level has at most 3
    /// dials in the catalog). Cost: O(1). Deterministic.
    public static func gear(dial: Int) -> ClockClue? {
        dial >= 0 && dial < gearClues.count ? gearClues[dial] : nil
    }

    /// The clue cell of a node of radius `nodeRadius` world units: 0.5 × the radius.
    ///
    /// Range: any finite radius > 0 gives a positive cell. Cost: O(1). Deterministic.
    public static func cell(nodeRadius: Double) -> Double {
        nodeCellFraction * nodeRadius
    }

    /// The clue cell of a capsule of radius `capsuleRadius` world units: 0.5 × the radius.
    ///
    /// Range: any finite radius > 0 gives a positive cell. Cost: O(1). Deterministic.
    public static func cell(capsuleRadius: Double) -> Double {
        capsuleCellFraction * capsuleRadius
    }

    /// The clue cell of a gear ring of tube radius `ringTubeRadius` world units: 2 × the tube radius.
    ///
    /// Range: any finite radius > 0 gives a positive cell. Cost: O(1). Deterministic.
    public static func cell(ringTubeRadius: Double) -> Double {
        ringCellFactor * ringTubeRadius
    }

    /// The index of the dial that drives gear `gear` of `level`, or nil when no dial drives it (the first such dial;
    /// the level allows at most one per gear). Cost: O(dials). Deterministic.
    public static func dialIndex(gear: Int, level: RippleClockworkLevel) -> Int? {
        for (index, dial) in level.dials.enumerated() where dial.gear == gear { return index }
        return nil
    }

    /// The clue and its cell (world units) of scene part `kind` number `index` of `level`, the one lookup used by the
    /// GL drawing and the tests:
    /// - `.node`: the clue of the node's `order` (``node(order:)``), cell 0.5 × radius ÷ 1,024;
    /// - `.volume`: ``capsule``, cell 0.5 × radius ÷ 1,024;
    /// - `.gear`: the clue of the dial d whose `gear` equals `index` (``gear(dial:)``), cell
    ///   2 × `RippleClockworkSceneCompiler.ringTubeRadius(gear, reach: reach(level))`;
    /// - nil for a gear without a dial, the path, the particle, an index outside its kind and an order or dial
    ///   index without a clue.
    ///
    /// Range: any kind and index. Cost: O(1) for nodes and volumes; O(dials + gears) for gears. Deterministic.
    public static func clue(kind: ClockPartKind, index: Int,
                            level: RippleClockworkLevel) -> (clue: ClockClue, cell: Double)? {
        switch kind {
        case .node:
            guard index >= 0, index < level.nodes.count else { return nil }
            let entry: ClockNode = level.nodes[index]
            guard let found = Self.node(order: entry.order) else { return nil }
            let radius: Double = Double(entry.radius) / RippleClockworkSceneCompiler.gridPerWorld
            return (found, Self.cell(nodeRadius: radius))
        case .volume:
            guard index >= 0, index < level.volumes.count else { return nil }
            let radius: Double = Double(level.volumes[index].radius) / RippleClockworkSceneCompiler.gridPerWorld
            return (Self.capsule, Self.cell(capsuleRadius: radius))
        case .gear:
            guard index >= 0, index < level.gears.count,
                  let dial = Self.dialIndex(gear: index, level: level),
                  let found = Self.gear(dial: dial) else { return nil }
            let reach: Double = RippleClockworkSceneCompiler.reach(level)
            let tube: Double = RippleClockworkSceneCompiler.ringTubeRadius(level.gears[index], reach: reach)
            return (found, Self.cell(ringTubeRadius: tube))
        case .path, .particle:
            return nil
        }
    }

    /// The relative luminance the unlit fallback draws part kind `kind` at when clues are on: node 0.55, gear 0.30
    /// (meant for dial-driven gears; see ``fallbackLuminance(kind:index:level:)``), volume 0.12; nil for the path
    /// and the particle (they keep their colour). Cost: O(1). Deterministic.
    public static func fallbackLuminance(_ kind: ClockPartKind) -> Double? {
        switch kind {
        case .node: 0.55
        case .gear: 0.30
        case .volume: 0.12
        case .path, .particle: nil
        }
    }

    /// The fallback luminance of part `kind` number `index` of `level`: ``fallbackLuminance(_:)`` for a part that
    /// carries a clue (``clue(kind:index:level:)`` is not nil), else nil (a gear without a dial, an index outside its
    /// kind, the path, the particle).
    ///
    /// Range: any kind and index. Cost: as ``clue(kind:index:level:)``. Deterministic.
    public static func fallbackLuminance(kind: ClockPartKind, index: Int, level: RippleClockworkLevel) -> Double? {
        Self.clue(kind: kind, index: index, level: level) == nil ? nil : Self.fallbackLuminance(kind)
    }
}

/// Ripple Clockwork's mapping onto the shared comfort layer (US5, research D9).
///
/// Cost: O(1) per call. Deterministic.
public enum ClockComfortMapping {
    /// The cycle-preview tick step under Reduce Motion: 16.
    public static let reducedPreviewStep: Int = 16

    /// The shared refusal cue of rule-kernel cue `cue`: `shakeDial` → `.shake`, `lockGear` → `.lock`,
    /// `flashBudget` → `.flashBudget`, `none` → `.none`. Cost: O(1). Deterministic.
    public static func refusalCue(_ cue: RejectCue) -> GuideRefusalCue {
        switch cue {
        case .shakeDial: .shake
        case .lockGear: .lock
        case .flashBudget: .flashBudget
        case .none: .none
        }
    }

    /// The presentation of rule-kernel cue `cue` under `comfort`: `GuideCelebration.cue(refusalCue(cue), comfort:)`,
    /// so `shakeDial` → `.shake(0.25)` and `lockGear` → `.wobble(0.25)` (each `.none` under Reduce Motion),
    /// `flashBudget` → `.pulse` (`.outlinedCounter(1.0)` under Reduce Flashing), `none` → `.none`.
    ///
    /// Cost: O(1). Deterministic.
    public static func cue(_ cue: RejectCue, comfort: GuideComfort) -> GuideCuePresentation {
        GuideCelebration.cue(refusalCue(cue), comfort: comfort)
    }

    /// The number of ticks the drawn cycle preview advances per step: 16 under Reduce Motion, else 1. The preview's
    /// tick is gameplay and keeps advancing; only its drawing is stepped.
    ///
    /// Range: 1 or 16. Cost: O(1). Deterministic.
    public static func previewStepTicks(comfort: GuideComfort) -> Int {
        comfort.reduceMotion ? reducedPreviewStep : 1
    }
}
