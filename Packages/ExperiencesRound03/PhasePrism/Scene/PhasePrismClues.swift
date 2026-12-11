// PhasePrismClues — feature R03-G08-07 T-R03G0807-014 and T-R03G0807-018 (agent D) (US4, US5; spec
// clarifications 1 and 5; FR-008, FR-010; research D4, D8; plan amendments A1 … A6; contract
// specs/r03-g08-07-onboarding-progression-and-accessib/contracts/guide.md §PhasePrismScene). The colour-independent
// clues of Phase Prism and the game's mapping onto the shared comfort layer (`GuideComfort`, VisualCoreExperience).
//
// Clues (clarification 1, research D4): light beads and source emitters carry their packet's clue (packet 1 circle
// solid, packet 2 triangle stripes, packet 3 square dots); a target ring carries diamond solid while full and diamond
// stripes while not full; a trap cage carries plus dots while dark and plus crosshatch while lit. The seven marks are
// the shared `SurfaceClueMark(shape:pattern:)` (VisualCoreParameters, lift N1, named "<shape>, <pattern>") and
// pairwise distinct. Chambers, the frame and the pointers carry none. Cells in world units: a packet 0.10 (the
// smallest bead's diameter, 2 × 0.05), a ring 0.06 (the band's height, 2 × 0.03), a cage 0.05 (a bar's diameter,
// 2 × 0.025); antialias 0.08 cell units; the linear colour darkened by 1 − 0.45 · coverage.
//
// States: a ring's and a cage's kind come from the scene snapshot's records (`PrismRingRecord.full`,
// `PrismCageRecord.lit`), the same values `PrismStateUniforms` writes, so pattern and colour never disagree.
//
// Comfort (US5, research D8, clarification 5): `shakeDial` → shared `shake`, `lockDial` → `lock` (a 0.25 s wobble),
// `flashBudget` → `flashBudget` on the move counter, `none` → `none`, presented by `GuideCelebration.cue`; under
// Reduce Motion the beat is held at 0. The unlit fallback cannot draw the marks, so with clues on it shows a fixed
// one-line notice ("Crystal marks need the full renderer.").
//
// Nothing here reads time, randomness, GPU state or UIKit.
import PhasePrismCore
import VisualCoreExperience
import VisualCoreParameters
import VisualCoreSimulation

/// The kind of a clued part of Phase Prism: a packet's beads and emitter, a full or dim target ring, a dark or lit
/// trap cage.
///
/// Range: `packet` carries the packet index 0 … 2 (an index outside is clamped by ``PrismClueSet``); the other four
/// cases carry nothing, so seven kinds are drawn. Cost: O(1). Deterministic.
public enum PrismClueKind: Sendable, Equatable, Hashable {
    /// The beads and the emitter of the packet with this index, 0 … 2.
    case packet(Int)
    /// A target ring whose bead is lit at full intensity (the record's `full` flag set).
    case ringFull
    /// A target ring whose bead is below full intensity (the record's `full` flag clear).
    case ringDim
    /// A trap cage no packet lights (the record's `lit` flag clear).
    case cageDark
    /// A trap cage some packet lights (the record's `lit` flag set).
    case cageLit
}

/// The fixed clues of Phase Prism's packets, rings and cages and the constants of their drawing (clarification 1,
/// research D4).
///
/// Cost: O(1) per call except ``ringKinds(snapshot:)`` and ``cageKinds(snapshot:)`` (O(records)). Deterministic:
/// pure functions of their inputs.
public enum PrismClueSet {
    /// The packet clue cell in world units: 0.10, the smallest bead's diameter (2 × 0.05).
    ///
    /// Range: the constant 0.10. Cost: O(1). Deterministic.
    public static let packetCell: Double = 0.10

    /// The ring clue cell in world units: 0.06, the band's height (2 × 0.03).
    ///
    /// Range: the constant 0.06. Cost: O(1). Deterministic.
    public static let ringCell: Double = 0.06

    /// The cage clue cell in world units: 0.05, a bar's diameter (2 × 0.025).
    ///
    /// Range: the constant 0.05. Cost: O(1). Deterministic.
    public static let cageCell: Double = 0.05

    /// The clue antialias width in cell units: 0.08.
    ///
    /// Range: the constant 0.08. Cost: O(1). Deterministic.
    public static let antialias: Double = 0.08

    /// The darkening of covered pixels: c · (1 − 0.45 · coverage) on the linear colour, after the class cap and
    /// before the fit and encode.
    ///
    /// Range: the constant 0.45. Cost: O(1). Deterministic.
    public static let darkening: Double = 0.45

    /// The mark of packet `packet`: 0 circle solid, 1 triangle stripes, 2 square dots; an index below 0 is clamped to
    /// 0 and one above 2 to 2 (a level has at most three packets).
    ///
    /// Range: any Int. Cost: O(1). Deterministic.
    public static func packetMark(_ packet: Int) -> SurfaceClueMark {
        if packet <= 0 { return SurfaceClueMark(shape: .circle, pattern: .solid) }
        if packet == 1 { return SurfaceClueMark(shape: .triangle, pattern: .stripes) }
        return SurfaceClueMark(shape: .square, pattern: .dots)
    }

    /// The mark of `kind`: packets as ``packetMark(_:)``, ringFull diamond solid, ringDim diamond stripes, cageDark
    /// plus dots, cageLit plus crosshatch, each the shared `SurfaceClueMark(shape:pattern:)` named "<shape>, <pattern>"
    /// (for example "diamond, stripes").
    ///
    /// Range: every kind; the seven marks of packets 0 … 2 and the four states are pairwise distinct. Cost: O(1).
    /// Deterministic.
    public static func mark(_ kind: PrismClueKind) -> SurfaceClueMark {
        switch kind {
        case .packet(let packet): packetMark(packet)
        case .ringFull: SurfaceClueMark(shape: .diamond, pattern: .solid)
        case .ringDim: SurfaceClueMark(shape: .diamond, pattern: .stripes)
        case .cageDark: SurfaceClueMark(shape: .plus, pattern: .dots)
        case .cageLit: SurfaceClueMark(shape: .plus, pattern: .crosshatch)
        }
    }

    /// The clue cell of `kind` in world units: ``packetCell`` (0.10) for a packet, ``ringCell`` (0.06) for a ring,
    /// ``cageCell`` (0.05) for a cage.
    ///
    /// Range: every kind; one of 0.10, 0.06, 0.05. Cost: O(1). Deterministic.
    public static func cell(_ kind: PrismClueKind) -> Double {
        switch kind {
        case .packet: packetCell
        case .ringFull, .ringDim: ringCell
        case .cageDark, .cageLit: cageCell
        }
    }

    /// The kind of every target ring of `snapshot` in record order (packet order, then bead order): ringFull exactly
    /// when the record's `full` flag is set, else ringDim.
    ///
    /// Range: one entry per ring record. Cost: O(rings). Deterministic.
    public static func ringKinds(snapshot: PrismSceneSnapshot) -> [PrismClueKind] {
        var kinds: [PrismClueKind] = []
        kinds.reserveCapacity(snapshot.rings.count)
        for record in snapshot.rings {
            kinds.append(record.full ? .ringFull : .ringDim)
        }
        return kinds
    }

    /// The kind of every trap cage of `snapshot` in record order (trap order): cageLit exactly when the record's
    /// `lit` flag is set, else cageDark.
    ///
    /// Range: one entry per cage record (none on a level without a trap). Cost: O(traps). Deterministic.
    public static func cageKinds(snapshot: PrismSceneSnapshot) -> [PrismClueKind] {
        var kinds: [PrismClueKind] = []
        kinds.reserveCapacity(snapshot.cages.count)
        for record in snapshot.cages {
            kinds.append(record.lit ? .cageLit : .cageDark)
        }
        return kinds
    }
}

/// Phase Prism's mapping onto the shared comfort layer (US5, research D8, clarification 5).
///
/// Cost: O(1) per call. Deterministic.
public enum PrismComfortMapping {
    /// The line shown when clues are on but the unlit fallback draws the frame (it cannot draw the marks):
    /// "Crystal marks need the full renderer." (`GuideSentences.marksNeedRenderer("Crystal")`).
    ///
    /// Range: the constant line. Cost: O(1). Deterministic.
    public static let fallbackNotice: String = GuideSentences.marksNeedRenderer("Crystal")

    /// The shared refusal cue of rule-kernel cue `cue`: `shakeDial` → `.shake`, `lockDial` → `.lock`, `flashBudget`
    /// → `.flashBudget`, `none` → `.none`.
    ///
    /// Range: every `PrismCue`. Cost: O(1). Deterministic.
    public static func refusalCue(_ cue: PrismCue) -> GuideRefusalCue {
        switch cue {
        case .shakeDial: .shake
        case .lockDial: .lock
        case .flashBudget: .flashBudget
        case .none: .none
        }
    }

    /// The presentation of rule-kernel cue `cue` under `comfort`: `GuideCelebration.cue` of the shared cue, so
    /// `shakeDial` → `.shake(0.25)` and `lockDial` → `.wobble(0.25)` (each `.none` under Reduce Motion),
    /// `flashBudget` → `.pulse` on the move counter (`.outlinedCounter(1.0)` under Reduce Flashing), `none` →
    /// `.none`.
    ///
    /// Range: every `PrismCue`. Cost: O(1). Deterministic.
    public static func cue(_ cue: PrismCue, comfort: GuideComfort) -> GuideCuePresentation {
        GuideCelebration.cue(refusalCue(cue), comfort: comfort)
    }

    /// The beat the drawing uses: 0 under Reduce Motion (the shimmer and rhythm stand still), `beat` unchanged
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
