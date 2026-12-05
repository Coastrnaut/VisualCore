// HarmonicArchipelagoClues — feature R03-G04-07 T-R03G0407-014 and T-R03G0407-018 (agent E) (FR-R03G0407-008, 010;
// SC-R03G0407-005, 006; US4, US5; spec clarifications 1, 3; edge case "Clue on the unlit fallback"; research D4, D8;
// plan A5; contract specs/r03-g04-07-onboarding-progression-and-accessib/contracts/guide.md
// §HarmonicArchipelagoScene). The colour-independent clues of Harmonic Archipelago and the game's mapping onto the
// shared comfort layer (`GuideComfort`, VisualCoreExperience).
//
// Clues (clarification 1, research D4): bridge b (0-based) takes the shape [circle, triangle, square, diamond,
// star][b]; its membrane is solid while the bridge holds and striped while it is unsafe, judged at the drawn setting
// (clarification 3) by the same `ArchipelagoMembraneStates` the R03-G04-05 drawing uses for held or ghost, so pattern
// and colour never disagree; its stone part carries the same shape dotted; the one storm part carries plus,
// crosshatched (a pattern no membrane or stone uses); islands carry none. Drawn with the shared `SurfaceClue`
// (VisualCoreParameters) as a darkening c · (1 − 0.45 · coverage) of the linear colour, antialias 0.08 cell units.
//
// Cells (world units, from scene geometry): a membrane the strip width 0.30
// (`HarmonicArchipelagoSceneCompiler.stripWidth`); a stone part 0.5 × the smallest stone radius of its bridge; the
// storm part 0.5 × the smallest capsule radius of the level (radii ÷ 16,384, the compiler's unit).
//
// Part indices (plan A5, checked in source): the scene compiles a stone part only for a bridge with stones, in bridge
// order, and its `ArchipelagoScenePart.index` (and the lit drawing's key) is the bridge index; the one storm part has
// index 0. So `clue(kind: .stones, index:)` takes the part's own index, the bridge, and gives nil for a bridge without
// stones. (Every bridge of the 100 curriculum levels has stones, so there the bridge index equals the stone part's
// position in bridge order.)
//
// Comfort (US5, research D8): `shakeIsland` → shared `shake`, `lockIsland` → `lock`, `flashBudget` → `flashBudget`,
// `none` → `none`, presented by `GuideCelebration.cue`; under Reduce Motion the drawn beat (and so the membrane tick)
// is held at 0. The unlit fallback cannot draw bridge marks, so with clues on it shows a fixed one-line notice.
//
// Nothing here reads time, randomness, GPU state or UIKit.
import HarmonicArchipelagoCore
import VisualCoreExperience
import VisualCoreParameters
import VisualCoreSimulation

/// The colour-independent clue of one part: a shared clue shape and pattern and the spoken name.
///
/// Range: any shape, pattern and name (the game's values come from ``ArchipelagoClueSet``). Cost: O(1).
/// Deterministic.
public struct ArchipelagoClue: Sendable, Equatable {
    /// The shape drawn in each clue cell.
    public let shape: ClueShape
    /// The fill pattern of the shape.
    public let pattern: CluePattern
    /// The spoken name "<shape>, <pattern>", for example "circle, solid", "triangle, stripes", "square, dots" or
    /// "plus, crosshatch".
    public let name: String

    /// A clue of the given values, unchecked (``ArchipelagoClueSet`` gives the game's). Cost: O(1). Deterministic.
    public init(shape: ClueShape, pattern: CluePattern, name: String) {
        self.shape = shape
        self.pattern = pattern
        self.name = name
    }
}

/// The fixed clues of Harmonic Archipelago's parts and the constants of their drawing (clarifications 1 and 3,
/// research D4).
///
/// Cost: O(1) per call except ``clue(kind:index:level:settings:)`` (see there). Deterministic: pure functions of their
/// inputs.
public enum ArchipelagoClueSet {
    /// The darkening of covered pixels: c · (1 − 0.45 · coverage) on the linear colour, before clamp and encode.
    ///
    /// Range: the constant 0.45. Cost: O(1). Deterministic.
    public static let darkening: Double = 0.45

    /// The clue antialias width in cell units: 0.08.
    ///
    /// Range: the constant 0.08. Cost: O(1). Deterministic.
    public static let antialias: Double = 0.08

    /// The shape of bridge b (0-based): circle, triangle, square, diamond, star (the catalog has at most 5 bridges).
    ///
    /// Range: exactly 5 distinct shapes. Cost: O(1). Deterministic.
    public static let bridgeShapes: [ClueShape] = [.circle, .triangle, .square, .diamond, .star]

    /// The spoken names of ``bridgeShapes``, index for index.
    static let bridgeShapeNames: [String] = ["circle", "triangle", "square", "diamond", "star"]

    /// The membrane clue cell in world units: the strip width 0.30 (`HarmonicArchipelagoSceneCompiler.stripWidth`).
    ///
    /// Range: the constant 0.30. Cost: O(1). Deterministic.
    public static let membraneCell: Double = HarmonicArchipelagoSceneCompiler.stripWidth

    /// The stone cell as a fraction of the smallest stone radius of the bridge: 0.5.
    ///
    /// Range: the constant 0.5. Cost: O(1). Deterministic.
    public static let stoneCellFraction: Double = 0.5

    /// The storm cell as a fraction of the smallest capsule radius of the level: 0.5.
    ///
    /// Range: the constant 0.5. Cost: O(1). Deterministic.
    public static let stormCellFraction: Double = 0.5

    /// The clue of every storm volume: plus, crosshatched, "plus, crosshatch".
    ///
    /// Range: the constant clue. Cost: O(1). Deterministic.
    public static let storm: ArchipelagoClue = ArchipelagoClue(shape: .plus, pattern: .crosshatch,
                                                               name: "plus, crosshatch")

    /// The spoken name of `pattern`: "solid", "stripes", "dots" or "crosshatch". Cost: O(1). Deterministic.
    static func patternName(_ pattern: CluePattern) -> String {
        switch pattern {
        case .solid: "solid"
        case .stripes: "stripes"
        case .dots: "dots"
        case .crosshatch: "crosshatch"
        }
    }

    /// The clue of bridge `bridge` (0 … 4) with `pattern`: ``bridgeShapes``[bridge] and the name
    /// "<shape>, <pattern>"; nil for any other bridge index.
    ///
    /// Range: any index and pattern. Cost: O(1). Deterministic.
    public static func bridge(_ bridge: Int, pattern: CluePattern) -> ArchipelagoClue? {
        guard bridge >= 0, bridge < bridgeShapes.count else { return nil }
        return ArchipelagoClue(shape: bridgeShapes[bridge], pattern: pattern,
                               name: bridgeShapeNames[bridge] + ", " + patternName(pattern))
    }

    /// The clue of the membrane of bridge `bridge` in verdict `holds`: the bridge's shape, solid when it holds,
    /// stripes when unsafe; nil for a bridge index outside 0 … 4.
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    public static func membrane(bridge: Int, holds: Bool) -> ArchipelagoClue? {
        Self.bridge(bridge, pattern: holds ? .solid : .stripes)
    }

    /// The clue of the stone part of bridge `bridge`: the bridge's shape, dotted; nil outside 0 … 4.
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    public static func stones(bridge: Int) -> ArchipelagoClue? {
        Self.bridge(bridge, pattern: .dots)
    }

    /// The clue and its cell (world units) of scene part `kind` number `index` of `level` drawn at `settings`, the
    /// one lookup used by the GL drawing and the tests (`index` is the part's own `ArchipelagoScenePart.index`):
    /// - `.membrane` b: ``membrane(bridge:holds:)`` with holds = `ArchipelagoMembraneStates(level:settings:).held[b]`
    ///   (the R03-G04-05 held or ghost verdict), cell ``membraneCell``;
    /// - `.stones` b (a bridge with stones): ``stones(bridge:)``, cell 0.5 × the bridge's smallest stone radius ÷
    ///   16,384;
    /// - `.storm` 0 (a level with volumes): ``storm``, cell 0.5 × the level's smallest capsule radius ÷ 16,384;
    /// - nil for an island, an index outside its kind, a bridge without stones, a storm index other than 0, a level
    ///   without volumes and a bridge index beyond the 5 shapes.
    ///
    /// Range: any kind, index and setting (a setting of the wrong count reads as the field reads it). Cost: O(1) for
    /// islands; O(bridges + bridges²) field verdicts for membranes (computed per call; a caller drawing every
    /// membrane should cache `ArchipelagoMembraneStates` once per setting and use ``membrane(bridge:holds:)``);
    /// O(stones) for stones; O(volumes) for the storm. Deterministic.
    public static func clue(kind: ArchipelagoPartKind, index: Int, level: HarmonicArchipelagoLevel,
                            settings: ArchipelagoSettings) -> (clue: ArchipelagoClue, cell: Double)? {
        switch kind {
        case .island:
            return nil
        case .membrane:
            guard index >= 0, index < level.bridges.count else { return nil }
            let held: [Bool] = ArchipelagoMembraneStates(level: level, settings: settings).held
            guard index < held.count, let found = membrane(bridge: index, holds: held[index]) else { return nil }
            return (found, membraneCell)
        case .stones:
            guard index >= 0, index < level.bridges.count, let found = stones(bridge: index) else { return nil }
            var smallest: Int? = nil
            for stone in level.stones where stone.bridge == index {
                smallest = min(smallest ?? stone.radius, stone.radius)
            }
            guard let smallest else { return nil }
            return (found, stoneCellFraction * Double(smallest) / HarmonicArchipelagoSceneCompiler.unit)
        case .storm:
            guard index == 0 else { return nil }
            var smallest: Int? = nil
            for volume in level.volumes {
                smallest = min(smallest ?? volume.radius, volume.radius)
            }
            guard let smallest else { return nil }
            return (storm, stormCellFraction * Double(smallest) / HarmonicArchipelagoSceneCompiler.unit)
        }
    }
}

/// Harmonic Archipelago's mapping onto the shared comfort layer (US5, research D8).
///
/// Cost: O(1) per call. Deterministic.
public enum ArchipelagoComfortMapping {
    /// The line shown when clues are on but the unlit fallback draws the frame (it cannot draw bridge marks):
    /// "Bridge marks need the full renderer." (edge case "Clue on the unlit fallback").
    ///
    /// Range: the constant line. Cost: O(1). Deterministic.
    public static let fallbackNotice: String = GuideSentences.marksNeedRenderer("Bridge")

    /// The shared refusal cue of rule-kernel cue `cue`: `shakeIsland` → `.shake`, `lockIsland` → `.lock`,
    /// `flashBudget` → `.flashBudget`, `none` → `.none`. Cost: O(1). Deterministic.
    static func refusalCue(_ cue: ArchipelagoCue) -> GuideRefusalCue {
        switch cue {
        case .shakeIsland: .shake
        case .lockIsland: .lock
        case .flashBudget: .flashBudget
        case .none: .none
        }
    }

    /// The presentation of rule-kernel cue `cue` under `comfort`: `GuideCelebration.cue` of the shared cue, so
    /// `shakeIsland` → `.shake(0.25)` and `lockIsland` → `.wobble(0.25)` (each `.none` under Reduce Motion),
    /// `flashBudget` → `.pulse` (`.outlinedCounter(1.0)` under Reduce Flashing), `none` → `.none`.
    ///
    /// Range: every `ArchipelagoCue`. Cost: O(1). Deterministic.
    public static func cue(_ cue: ArchipelagoCue, comfort: GuideComfort) -> GuideCuePresentation {
        GuideCelebration.cue(refusalCue(cue), comfort: comfort)
    }

    /// The beat the drawing uses: 0 under Reduce Motion (so the membrane tick `ArchipelagoLook.tick(beat:)` is 0 and
    /// the shimmer and rhythm stand still, as `HarmonicArchipelagoLitDrawing.setReduceMotion(true)` draws), `beat`
    /// unchanged otherwise.
    ///
    /// Range: any Int passes through; 0 under Reduce Motion. Cost: O(1). Deterministic.
    public static func beat(_ beat: Int, comfort: GuideComfort) -> Int {
        comfort.heldBeat(beat)
    }

    /// The note the guide panel shows: ``fallbackNotice`` when clues are on and the unlit fallback is active, else
    /// nil.
    ///
    /// Range: the fixed line or nil. Cost: O(1). Deterministic.
    public static func notice(cluesOn: Bool, fallbackActive: Bool) -> String? {
        GuideSentences.clueNotice(fallbackNotice, cluesOn: cluesOn, fallbackActive: fallbackActive)
    }

    /// ``notice(cluesOn:fallbackActive:)`` with clues resolved by `comfort` (the Prism form).
    ///
    /// Range: the fixed line or nil. Cost: O(1). Deterministic.
    public static func notice(comfort: GuideComfort, fallbackActive: Bool) -> String? {
        comfort.clueNotice(fallbackNotice, fallbackActive: fallbackActive)
    }
}
