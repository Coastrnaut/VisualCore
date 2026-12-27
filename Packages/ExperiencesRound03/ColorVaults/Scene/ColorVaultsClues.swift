// ColorVaultsClues — feature R03-G16-07 T-R03G1607-017, 024 (agent A) (FR-R03G1607-008, 010; SC-R03G1607-005, 006; US4,
// US5; research D4 … D7; plan rulings R2, R3, R5; data-model.md §Scene values; contracts/scene.md). The
// colour-independent marks of Color Vaults and the game's mapping onto the shared comfort layer (`GuideComfort`).
//
// Marks: the floor of a lit room carries the shared `HueGlyphClue` of the hue it shows and a hue beacon that of the hue
// it wants, so a hue target holds exactly when its lit room and its beacon carry equal marks. A dark floor has none.
// A star beacon carries star solid while its room is dark and star crosshatch while it leaks; no hue mark is a star.
// Gates, tubes, clash bars and the backdrop carry none.
//
// Place: the shared clue cell has its corners at whole multiples of the cell, so the point is measured from the room's
// centre and moved by half a cell; a mark then lies in the middle of the room and of its beacon. z is mirrored because
// the shared glyph's "up" is +z on an upward face while the beacon outlines' north is −z.
//
// Comfort: `shakeGate` → `shake`, `lockGate` → `lock`, `flashBudget` → `flashBudget`, `none` → `none`, presented by
// `GuideCelebration.cue`; the beat is held at 0 under Reduce Motion; the unlit fallback cannot draw the marks, so with
// marks on it shows a fixed notice.
//
// Pure functions of their inputs; no clock, no random source, no GL, no UIKit.
import ColorVaultsCore
import VisualCoreExperience
import VisualCoreMath
import VisualCoreParameters
import VisualCoreSimulation

/// What a mark of Color Vaults says: a hue, a star whose room is dark or a star whose room leaks.
///
/// Range: 12 hues and two stars. Cost: O(1). Deterministic.
public enum VaultClueKind: Sendable, Equatable, Hashable {
    /// The hue a lit floor shows or a hue beacon wants.
    case hue(HueStep)
    /// A star beacon whose room is dark, as it wants.
    case starDark
    /// A star beacon whose room is lit.
    case starLeaks
}

/// The marks of Color Vaults' floors and beacons, their place and the constants of their drawing.
///
/// Range: see each member. Cost: O(1) per member. Deterministic.
public enum VaultClueSet {
    /// The clue cell as a share of the room's radius: 0.5. Range: fixed. Cost: O(1). Deterministic.
    public static let cellShare: Double = 0.5

    /// The soft-edge half width of a mark, in cell units: 0.08. Range: fixed. Cost: O(1). Deterministic.
    public static let antialias: Double = 0.08

    /// The darkening of covered pixels: the linear colour is multiplied by 1 − 0.45 · coverage after the class cap and
    /// the highlight and before the fit and encode. Range: fixed. Cost: O(1). Deterministic.
    public static let darkening: Double = 0.45

    /// The mark of `kind`: for a hue the shape and pattern of the shared `HueGlyphClue` (solid, stripes or dots for
    /// one, two or three marks in the hue's name), for `starDark` star solid, for `starLeaks` star crosshatch.
    ///
    /// Range: 14 pairwise distinct marks. Cost: O(1). Deterministic.
    public static func mark(_ kind: VaultClueKind) -> SurfaceClueMark {
        switch kind {
        case .hue(let step):
            let clue: HueGlyphClue = HueGlyphClue(step: step)
            return SurfaceClueMark(shape: clue.shape, pattern: clue.pattern)
        case .starDark:
            return SurfaceClueMark(shape: .star, pattern: .solid)
        case .starLeaks:
            return SurfaceClueMark(shape: .star, pattern: .crosshatch)
        }
    }

    /// The mark kind of a chamber's floor: the hue it shows while it is lit, nil while it is dark.
    ///
    /// Range: any chamber, the outer vault included. Cost: O(1). Deterministic.
    public static func floorKind(_ chamber: VaultChamberReadout) -> VaultClueKind? {
        chamber.isLit ? .hue(chamber.hue) : nil
    }

    /// The mark kind of a chamber's beacon: the hue a hue target wants, held or not; for a dark target `starLeaks`
    /// while the chamber is lit, else `starDark`; nil without a target (no beacon).
    ///
    /// Range: any chamber. Cost: O(1). Deterministic.
    public static func beaconKind(_ chamber: VaultChamberReadout) -> VaultClueKind? {
        switch chamber.target {
        case .none: nil
        case .hue(let wanted): .hue(wanted)
        case .dark: chamber.isLit ? .starLeaks : .starDark
        }
    }

    /// The point at which a mark is sampled for world point `position` of a floor or beacon at `centre` in a room of
    /// `radius`: (p.x − c.x, p.y − c.y, c.z − p.z) + ``cellShare`` · radius ÷ 2 in each axis (see the file header). The
    /// cell of that sample is ``cellShare`` · radius.
    ///
    /// Range: any values (unchecked; values that are not finite pass through). Cost: O(1). Deterministic.
    public static func cluePoint(_ position: SIMD3<Double>, centre: SIMD3<Double>, radius: Double) -> SIMD3<Double> {
        let shift: Double = cellShare * radius / 2
        return SIMD3<Double>(position.x - centre.x + shift, position.y - centre.y + shift,
                             centre.z - position.z + shift)
    }

    /// The centre of a room's beacon prism in world units: (x, top + 0.40 · radius, z), the lift being the scene
    /// compiler's own constant.
    ///
    /// Range: any room of `ColorVaultsSceneCompiler.layout(_:)`, with or without a target. Cost: O(1). Deterministic.
    public static func beaconCentre(_ room: VaultRoom) -> SIMD3<Double> {
        SIMD3<Double>(room.x, room.top + ColorVaultsSceneCompiler.glyphLift * room.radius, room.z)
    }
}

/// Color Vaults' mapping onto the shared comfort layer (FR-R03G1607-010).
///
/// Range: see each member. Cost: O(1) per call. Deterministic.
public enum VaultComfortMapping {
    /// The line shown when marks are on but the unlit fallback, which cannot draw them, draws the frame: "Hue marks
    /// need the full renderer." (`GuideSentences.marksNeedRenderer("Hue")`).
    ///
    /// Range: fixed text. Cost: O(1). Deterministic.
    public static let fallbackNotice: String = GuideSentences.marksNeedRenderer("Hue")

    /// The shared refusal cue of the rules' `cue`: `shakeGate` → `.shake`, `lockGate` → `.lock`, `flashBudget` →
    /// `.flashBudget`, `none` → `.none`.
    ///
    /// Range: every cue. Cost: O(1). Deterministic.
    public static func refusalCue(_ cue: ActionRejected.Cue) -> GuideRefusalCue {
        switch cue {
        case .shakeGate: .shake
        case .lockGate: .lock
        case .flashBudget: .flashBudget
        case .none: .none
        }
    }

    /// The presentation of the rules' `cue` under `comfort` (`GuideCelebration.cue`): a 0.25 s shake or wobble, none
    /// under Reduce Motion; a pulse of the move counter, or its outline for 1 s under Reduce Flashing.
    ///
    /// Range: every cue. Cost: O(1). Deterministic.
    public static func cue(_ cue: ActionRejected.Cue, comfort: GuideComfort) -> GuideCuePresentation {
        GuideCelebration.cue(refusalCue(cue), comfort: comfort)
    }

    /// The beat the drawing uses (`GuideComfort.heldBeat`): 0 under Reduce Motion, so the light tubes' travelling pulse
    /// stands still, else `beat`.
    ///
    /// Range: any integer. Cost: O(1). Deterministic.
    public static func beat(_ beat: Int, comfort: GuideComfort) -> Int {
        comfort.heldBeat(beat)
    }

    /// The note the guide panel shows: ``fallbackNotice`` when marks are on and the unlit fallback is active, else nil.
    ///
    /// Range: the fixed line or nil. Cost: O(1). Deterministic.
    public static func notice(cluesOn: Bool, fallbackActive: Bool) -> String? {
        GuideSentences.clueNotice(fallbackNotice, cluesOn: cluesOn, fallbackActive: fallbackActive)
    }

    /// ``notice(cluesOn:fallbackActive:)`` with the marks resolved by `comfort` (`GuideComfort.clueNotice`).
    ///
    /// Range: the fixed line or nil. Cost: O(1). Deterministic.
    public static func notice(comfort: GuideComfort, fallbackActive: Bool) -> String? {
        comfort.clueNotice(fallbackNotice, fallbackActive: fallbackActive)
    }
}
