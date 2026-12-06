// BesselFountainClues — feature R03-G07-07 T-R03G0707-014 and T-R03G0707-018 (agent D) (US4, US5; spec
// clarifications 1, 2, 5; research D4, D8; plan amendments 1 … 5; contract
// specs/r03-g07-07-onboarding-progression-and-accessib/contracts/guide.md §BesselFountainScene). The
// colour-independent clues of Bessel Fountain and the game's mapping onto the shared comfort layer (`GuideComfort`,
// VisualCoreExperience).
//
// Clues (clarification 1, research D4): a crown carries circle solid while reached, triangle stripes while too low
// (the triangle points up: raise the water) and square stripes while too high (a cap: lower it); a lid slab carries
// ring dots while clear and plus crosshatch while touched. The five marks are the shared `SurfaceClueMark`
// (VisualCoreParameters) and pairwise distinct; no lid mark equals a crown mark. The water, emitters, pump tiles and
// rim carry none. Cells in world units: a crown 0.10 (the sleeve's width, 2 × 0.05), a slab 0.15 (its top face is at
// least 0.20 wide); antialias 0.08 cell units; the linear colour darkened by 1 − 0.45 · coverage.
//
// States (clarification 2): judged at the drawn setting, so a clue changes on the same frame as the glow. A crown's
// side is the Core's `FountainCrownSide` (reached exactly when the judgement passes it, too low when its ring's height
// is below `low`, too high when above `high`; an unreadable setting gives every crown the too-low side). A slab is
// touched exactly when the R03-G07-05 `FountainStateUniforms.lids` flag of that slab is set (a lid it covers is in the
// judgement's `lidContacts`), so pattern and colour never disagree.
//
// Comfort (US5, research D8, clarification 5): `shakeSlot` → shared `shake`, `lockSlot` → `lock`, `flashBudget` →
// `flashBudget` on the move counter, `flashPump` → `flashBudget` on the pump readout ("Pump n of P"), `none` → `none`,
// presented by `GuideCelebration.cue`; under Reduce Motion the beat is held at 0. The unlit fallback cannot draw crown
// marks, so with clues on it shows a fixed one-line notice.
//
// Nothing here reads time, randomness, GPU state or UIKit.
import BesselFountainCore
import VisualCoreExperience
import VisualCoreParameters
import VisualCoreSimulation

/// The state a clued part of Bessel Fountain portrays: a crown reached, too low or too high, a lid slab clear or
/// touched.
///
/// Range: exactly five cases. Cost: O(1). Deterministic.
public enum FountainClueState: Sendable, Equatable, CaseIterable {
    /// A crown whose ring's height lies inside its window (the judgement passes it).
    case crownReached
    /// A crown whose ring's height lies below its window (or any crown at an unreadable setting).
    case crownBelow
    /// A crown whose ring's height lies above its window.
    case crownAbove
    /// A lid slab no covered lid of which the water touches.
    case lidClear
    /// A lid slab a covered lid of which the water touches.
    case lidTouched
}

/// The fixed clues of Bessel Fountain's crowns and lid slabs and the constants of their drawing (clarifications 1 and
/// 2, research D4).
///
/// Cost: O(1) per call except ``crownStates(level:setting:)`` and ``slabStates(level:setting:)`` (see there).
/// Deterministic: pure functions of their inputs.
public enum FountainClueSet {
    /// The crown clue cell in world units: 0.10, the sleeve's width (2 × the half width 0.05).
    ///
    /// Range: the constant 0.10. Cost: O(1). Deterministic.
    public static let crownCell: Double = 0.10

    /// The lid slab clue cell in world units: 0.15 (a slab's top face is at least 0.20 wide).
    ///
    /// Range: the constant 0.15. Cost: O(1). Deterministic.
    public static let slabCell: Double = 0.15

    /// The clue antialias width in cell units: 0.08.
    ///
    /// Range: the constant 0.08. Cost: O(1). Deterministic.
    public static let antialias: Double = 0.08

    /// The darkening of covered pixels: c · (1 − 0.45 · coverage) on the linear colour, before clamp and encode.
    ///
    /// Range: the constant 0.45. Cost: O(1). Deterministic.
    public static let darkening: Double = 0.45

    /// The mark of `state`: crownReached circle solid, crownBelow triangle stripes, crownAbove square stripes,
    /// lidClear ring dots, lidTouched plus crosshatch, each named "<shape>, <pattern>" (the pattern word is
    /// `CluePattern.spokenName`), for example "triangle, stripes".
    ///
    /// Range: every state; the five marks are pairwise distinct. Cost: O(1). Deterministic.
    public static func mark(_ state: FountainClueState) -> SurfaceClueMark {
        let shape: ClueShape
        let shapeName: String
        let pattern: CluePattern
        switch state {
        case .crownReached:
            shape = .circle
            shapeName = "circle"
            pattern = .solid
        case .crownBelow:
            shape = .triangle
            shapeName = "triangle"
            pattern = .stripes
        case .crownAbove:
            shape = .square
            shapeName = "square"
            pattern = .stripes
        case .lidClear:
            shape = .ring
            shapeName = "ring"
            pattern = .dots
        case .lidTouched:
            shape = .plus
            shapeName = "plus"
            pattern = .crosshatch
        }
        return SurfaceClueMark(shape: shape, pattern: pattern, name: shapeName + ", " + pattern.spokenName)
    }

    /// The clue state of one crown side: reached → crownReached, below → crownBelow, above → crownAbove.
    ///
    /// Range: every side (the distance is ignored). Cost: O(1). Deterministic.
    public static func state(_ side: FountainCrownSide) -> FountainClueState {
        switch side {
        case .reached: .crownReached
        case .below: .crownBelow
        case .above: .crownAbove
        }
    }

    /// The clue state of every crown of `level` in level order at the drawn `setting`: the Core's
    /// `FountainCrownSide.sides(level:setting:)` mapped by ``state(_:)`` (reached exactly when
    /// `BesselFountainBasin.judge` passes the crown; below when its ring's height is under `low`, or at an unreadable
    /// setting; above when over `high`).
    ///
    /// Range: one entry per crown (0 … 17). Cost: one judgement, O(slots · R + crowns + lids · R). Deterministic.
    public static func crownStates(level: BesselFountainLevel, setting: FountainSetting) -> [FountainClueState] {
        let sides: [FountainCrownSide] = FountainCrownSide.sides(level: level, setting: setting)
        var states: [FountainClueState] = []
        states.reserveCapacity(sides.count)
        for side in sides {
            states.append(state(side))
        }
        return states
    }

    /// The clue state of every drawn lid slab (`BesselFountainSceneCompiler.lidSlabs(level.lids)` in order) at the
    /// drawn `setting`: lidTouched exactly when the R03-G07-05 `FountainStateUniforms(level:setting:).lids` flag of
    /// that slab is set (a lid it covers is in the judgement's `lidContacts`), else lidClear.
    ///
    /// Range: one entry per slab (0 … 8). Cost: one judgement plus O(lids³) for the slabs. Deterministic.
    public static func slabStates(level: BesselFountainLevel, setting: FountainSetting) -> [FountainClueState] {
        let slabs: Int = BesselFountainSceneCompiler.lidSlabs(level.lids).count
        let flags: [Float] = FountainStateUniforms(level: level, setting: setting).lids
        var states: [FountainClueState] = []
        states.reserveCapacity(slabs)
        for slab in 0..<slabs {
            let touched: Bool = slab < flags.count && flags[slab] != 0
            states.append(touched ? .lidTouched : .lidClear)
        }
        return states
    }
}

/// The crown-side uniform of the clue variant of the crowns program (`float u_crownSide[17]`): per crown in level
/// order 0 when reached, 1 when too low, 2 when too high; 0 beyond the crowns.
///
/// Range: exactly 17 floats, each 0, 1 or 2. Cost: computed once per setting change, one judgement. Deterministic.
public struct FountainClueUniforms: Sendable, Equatable {
    /// The uniform's name in the crowns clue program: "u_crownSide".
    public static let crownSideUniform: String = "u_crownSide"

    /// The number of crown entries: 17, the most crowns of a level (`FountainStateUniforms.crownSlots`).
    public static let crownCount: Int = FountainStateUniforms.crownSlots

    /// Per crown in level order 0 (reached), 1 (too low) or 2 (too high); 0 beyond the crowns; exactly 17 entries.
    public let crownSide: [Float]

    /// The uniform of `level` at the drawn `setting`, from ``FountainClueSet/crownStates(level:setting:)``.
    ///
    /// Range: any setting (an unreadable one gives 1 for every crown). Cost: one judgement, O(slots · R + crowns +
    /// lids · R). Deterministic; never traps for a checked level.
    public init(level: BesselFountainLevel, setting: FountainSetting) {
        var sides: [Float] = Array(repeating: 0, count: FountainClueUniforms.crownCount)
        let states: [FountainClueState] = FountainClueSet.crownStates(level: level, setting: setting)
        for (crown, state) in states.enumerated() where crown < FountainClueUniforms.crownCount {
            switch state {
            case .crownBelow: sides[crown] = 1
            case .crownAbove: sides[crown] = 2
            case .crownReached, .lidClear, .lidTouched: sides[crown] = 0
            }
        }
        self.crownSide = sides
    }
}

/// The HUD element a Bessel Fountain refusal cue is presented on (clarification 5): the move counter for a spent
/// budget, the pump readout ("Pump n of P") for a level step over the pump.
///
/// Range: exactly two cases. Cost: O(1). Deterministic.
public enum FountainCueTarget: Sendable, Equatable, CaseIterable {
    /// The pump readout of the HUD ("Pump n of P").
    case pumpReadout
    /// The move counter of the HUD.
    case moveCounter
}

/// Bessel Fountain's mapping onto the shared comfort layer (US5, research D8, clarification 5).
///
/// Cost: O(1) per call. Deterministic.
public enum FountainComfortMapping {
    /// The line shown when clues are on but the unlit fallback draws the frame (it cannot draw crown marks):
    /// "Crown marks need the full renderer." (`GuideSentences.marksNeedRenderer("Crown")`).
    ///
    /// Range: the constant line. Cost: O(1). Deterministic.
    public static let fallbackNotice: String = GuideSentences.marksNeedRenderer("Crown")

    /// The shared refusal cue of rule-kernel cue `cue`: `shakeSlot` → `.shake`, `lockSlot` → `.lock`, `flashPump`
    /// and `flashBudget` → `.flashBudget`, `none` → `.none`.
    ///
    /// Range: every `FountainCue`. Cost: O(1). Deterministic.
    public static func refusalCue(_ cue: FountainCue) -> GuideRefusalCue {
        switch cue {
        case .shakeSlot: .shake
        case .lockSlot: .lock
        case .flashPump: .flashBudget
        case .flashBudget: .flashBudget
        case .none: .none
        }
    }

    /// The HUD element the presentation of `cue` applies to: `.pumpReadout` for `flashPump`, `.moveCounter` for
    /// `flashBudget`, nil otherwise (the shake and the lock are drawn on the touched slot; `none` shows nothing).
    ///
    /// Range: every `FountainCue`. Cost: O(1). Deterministic.
    public static func target(_ cue: FountainCue) -> FountainCueTarget? {
        switch cue {
        case .flashPump: .pumpReadout
        case .flashBudget: .moveCounter
        case .shakeSlot, .lockSlot, .none: nil
        }
    }

    /// The presentation of rule-kernel cue `cue` under `comfort`: `GuideCelebration.cue` of the shared cue, so
    /// `shakeSlot` → `.shake(0.25)` and `lockSlot` → `.wobble(0.25)` (each `.none` under Reduce Motion),
    /// `flashPump` and `flashBudget` → `.pulse` (`.outlinedCounter(1.0)` under Reduce Flashing) on ``target(_:)``,
    /// `none` → `.none`.
    ///
    /// Range: every `FountainCue`. Cost: O(1). Deterministic.
    public static func cue(_ cue: FountainCue, comfort: GuideComfort) -> GuideCuePresentation {
        GuideCelebration.cue(refusalCue(cue), comfort: comfort)
    }

    /// The beat the drawing uses: 0 under Reduce Motion (the ripple and rhythm stand still), `beat` unchanged
    /// otherwise (`comfort.heldBeat`).
    ///
    /// Range: any Int passes through; 0 under Reduce Motion. Cost: O(1). Deterministic.
    public static func beat(_ beat: Int, comfort: GuideComfort) -> Int {
        comfort.heldBeat(beat)
    }

    /// The note the guide panel shows: ``fallbackNotice`` when clues are on and the unlit fallback is active, else
    /// nil (`GuideSentences.clueNotice`).
    ///
    /// Range: the fixed line or nil. Cost: O(1). Deterministic.
    public static func notice(cluesOn: Bool, fallbackActive: Bool) -> String? {
        GuideSentences.clueNotice(fallbackNotice, cluesOn: cluesOn, fallbackActive: fallbackActive)
    }

    /// ``notice(cluesOn:fallbackActive:)`` with clues resolved by `comfort` (`GuideComfort.clueNotice`).
    ///
    /// Range: the fixed line or nil. Cost: O(1). Deterministic.
    public static func notice(comfort: GuideComfort, fallbackActive: Bool) -> String? {
        comfort.clueNotice(fallbackNotice, fallbackActive: fallbackActive)
    }
}
