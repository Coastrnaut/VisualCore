// PolarWaveglassClues — feature R03-G09-07 T-R03G0907-014 and T-R03G0907-018 (agent D) (US4, US5; spec
// clarifications 1 and 5; FR-008, FR-010; research D4, D8; contract
// specs/r03-g09-07-onboarding-progression-and-accessib/contracts/guide.md §PolarWaveglassScene). The
// colour-independent clues of Polar Waveglass and the game's mapping onto the shared comfort layer (`GuideComfort`,
// VisualCoreExperience).
//
// Clues (clarification 1, research D4): the shape names the kind and the pattern the state. A crest bead carries
// circle solid while held, circle stripes while misplaced and circle crosshatch while stray; a gate post carries
// diamond solid while it holds and diamond stripes while it does not; a shard band carries hexagon dots while clear
// and hexagon crosshatch while crossed. The seven marks are the shared `SurfaceClueMark(shape:pattern:)`
// (VisualCoreParameters, named "<shape>, <pattern>") and pairwise distinct. The frame, disk, rim tube, lens parts and
// backdrop carry none. Cells in world units: a bead 0.16 (a bead's diameter, 2 × 0.08), a gate 0.07 (a post's
// diameter, 2 × 0.035), a shard 0.06 (the smallest band width, 2 × 0.03); antialias 0.08 cell units; the linear colour
// darkened by 1 − 0.45 · coverage.
//
// States: a bead's kind comes from `WaveglassStateUniforms(snapshot:level:).beads` (0 held, 1 misplaced, 2 stray), a
// gate's from `PolarGateRecord.holds` and a shard's from `PolarShardRecord.crossed`, the same values the state
// uniforms write, so pattern and colour never disagree.
//
// Comfort (US5, research D8, clarification 5): `shakeDial` → shared `shake`, `lockDial` → `lock` (a 0.25 s wobble),
// `flashBudget` → `flashBudget` on the move counter, `none` → `none`, presented by `GuideCelebration.cue`; under
// Reduce Motion the beat is held at 0. The unlit fallback cannot draw the marks, so with clues on it shows a fixed
// one-line notice ("Iris marks need the full renderer.").
//
// Nothing here reads time, randomness, GPU state or UIKit.
import PolarWaveglassCore
import VisualCoreExperience
import VisualCoreParameters
import VisualCoreSimulation

/// The kind of a clued part of Polar Waveglass: a held, misplaced or stray crest bead, a holding or open gate post, a
/// clear or crossed shard band.
///
/// Range: the seven cases. Cost: O(1). Deterministic.
public enum PolarClueKind: Sendable, Equatable, Hashable {
    /// A crest bead whose gate holds (bead state 0).
    case beadHeld
    /// A crest bead on a gate's spoke whose gate does not hold (bead state 1).
    case beadMisplaced
    /// A crest bead on no gate's spoke (bead state 2).
    case beadStray
    /// A gate post whose record's `holds` flag is set.
    case gateHolds
    /// A gate post whose record's `holds` flag is clear.
    case gateOpen
    /// A shard band whose record's `crossed` flag is clear.
    case shardClear
    /// A shard band whose record's `crossed` flag is set.
    case shardCrossed
}

/// The fixed clues of Polar Waveglass's beads, gates and shards and the constants of their drawing (clarification 1,
/// research D4).
///
/// Cost: O(1) per call except ``beadKinds(snapshot:level:)`` (O(24 + crests · gates + gates + shards + lenses)),
/// ``gateKinds(snapshot:)`` and ``shardKinds(snapshot:)`` (O(records)). Deterministic: pure functions of their inputs.
public enum PolarClueSet {
    /// The bead clue cell in world units: 0.16, a bead's diameter (2 × 0.08).
    ///
    /// Range: the constant 0.16. Cost: O(1). Deterministic.
    public static let beadCell: Double = 0.16

    /// The gate clue cell in world units: 0.07, a post's diameter (2 × 0.035).
    ///
    /// Range: the constant 0.07. Cost: O(1). Deterministic.
    public static let gateCell: Double = 0.07

    /// The shard clue cell in world units: 0.06, the smallest band width (2 × 0.03).
    ///
    /// Range: the constant 0.06. Cost: O(1). Deterministic.
    public static let shardCell: Double = 0.06

    /// The clue antialias width in cell units: 0.08.
    ///
    /// Range: the constant 0.08. Cost: O(1). Deterministic.
    public static let antialias: Double = 0.08

    /// The darkening of covered pixels: c · (1 − 0.45 · coverage) on the linear colour, after the class cap and
    /// before the fit and encode.
    ///
    /// Range: the constant 0.45. Cost: O(1). Deterministic.
    public static let darkening: Double = 0.45

    /// The mark of `kind`: beadHeld circle solid, beadMisplaced circle stripes, beadStray circle crosshatch,
    /// gateHolds diamond solid, gateOpen diamond stripes, shardClear hexagon dots, shardCrossed hexagon crosshatch,
    /// each the shared `SurfaceClueMark(shape:pattern:)` named "<shape>, <pattern>" (for example "hexagon, dots").
    ///
    /// Range: every kind; the seven marks are pairwise distinct. Cost: O(1). Deterministic.
    public static func mark(_ kind: PolarClueKind) -> SurfaceClueMark {
        switch kind {
        case .beadHeld: SurfaceClueMark(shape: .circle, pattern: .solid)
        case .beadMisplaced: SurfaceClueMark(shape: .circle, pattern: .stripes)
        case .beadStray: SurfaceClueMark(shape: .circle, pattern: .crosshatch)
        case .gateHolds: SurfaceClueMark(shape: .diamond, pattern: .solid)
        case .gateOpen: SurfaceClueMark(shape: .diamond, pattern: .stripes)
        case .shardClear: SurfaceClueMark(shape: .hexagon, pattern: .dots)
        case .shardCrossed: SurfaceClueMark(shape: .hexagon, pattern: .crosshatch)
        }
    }

    /// The clue cell of `kind` in world units: ``beadCell`` (0.16) for a bead, ``gateCell`` (0.07) for a gate,
    /// ``shardCell`` (0.06) for a shard.
    ///
    /// Range: every kind; one of 0.16, 0.07, 0.06. Cost: O(1). Deterministic.
    public static func cell(_ kind: PolarClueKind) -> Double {
        switch kind {
        case .beadHeld, .beadMisplaced, .beadStray: beadCell
        case .gateHolds, .gateOpen: gateCell
        case .shardClear, .shardCrossed: shardCell
        }
    }

    /// The kind of a bead state as `WaveglassStateUniforms` writes it: 0 beadHeld, 1 beadMisplaced, 2 beadStray; a
    /// value below 0.5 is held, below 1.5 misplaced, otherwise stray (non-finite values are stray).
    ///
    /// Range: any Float. Cost: O(1). Deterministic. Internal (the contract lists no such function).
    static func beadKind(state: Float) -> PolarClueKind {
        if state < 0.5 { return .beadHeld }
        if state < 1.5 { return .beadMisplaced }
        return .beadStray
    }

    /// The kind of every crest bead of `snapshot` in ascending spoke order (`snapshot.rim.crests`), from
    /// `WaveglassStateUniforms(snapshot:level:).beads`: one per crest, at most 12 (the coded beads).
    ///
    /// - Parameters:
    ///   - snapshot: A snapshot compiled from `level`.
    ///   - level: The level the snapshot was compiled from.
    /// - Returns: min(crests, 12) kinds. Cost: O(24 + crests · gates + gates + shards + lenses). Deterministic.
    public static func beadKinds(snapshot: PolarSceneSnapshot, level: PolarWaveglassLevel) -> [PolarClueKind] {
        let uniforms: WaveglassStateUniforms = WaveglassStateUniforms(snapshot: snapshot, level: level)
        var kinds: [PolarClueKind] = []
        kinds.reserveCapacity(uniforms.crestCount)
        for index in 0..<uniforms.crestCount {
            kinds.append(beadKind(state: uniforms.beads[index]))
        }
        return kinds
    }

    /// The kind of every gate post of `snapshot` in record order (level order): gateHolds exactly when the record's
    /// `holds` flag is set, else gateOpen.
    ///
    /// Range: one entry per gate record. Cost: O(gates). Deterministic.
    public static func gateKinds(snapshot: PolarSceneSnapshot) -> [PolarClueKind] {
        var kinds: [PolarClueKind] = []
        kinds.reserveCapacity(snapshot.gates.count)
        for record in snapshot.gates {
            kinds.append(record.holds ? .gateHolds : .gateOpen)
        }
        return kinds
    }

    /// The kind of every shard band of `snapshot` in record order (level order): shardCrossed exactly when the
    /// record's `crossed` flag is set, else shardClear.
    ///
    /// Range: one entry per shard record (none on a level without shards). Cost: O(shards). Deterministic.
    public static func shardKinds(snapshot: PolarSceneSnapshot) -> [PolarClueKind] {
        var kinds: [PolarClueKind] = []
        kinds.reserveCapacity(snapshot.shards.count)
        for record in snapshot.shards {
            kinds.append(record.crossed ? .shardCrossed : .shardClear)
        }
        return kinds
    }
}

/// Polar Waveglass's mapping onto the shared comfort layer (US5, research D8, clarification 5).
///
/// Cost: O(1) per call. Deterministic.
public enum PolarComfortMapping {
    /// The line shown when clues are on but the unlit fallback draws the frame (it cannot draw the marks):
    /// "Iris marks need the full renderer." (`GuideSentences.marksNeedRenderer("Iris")`).
    ///
    /// Range: the constant line. Cost: O(1). Deterministic.
    public static let fallbackNotice: String = GuideSentences.marksNeedRenderer("Iris")

    /// The shared refusal cue of rule-kernel cue `cue`: `shakeDial` → `.shake`, `lockDial` → `.lock`, `flashBudget`
    /// → `.flashBudget`, `none` → `.none`.
    ///
    /// Range: every `ActionRejected.Cue`. Cost: O(1). Deterministic.
    public static func refusalCue(_ cue: ActionRejected.Cue) -> GuideRefusalCue {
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
    /// Range: every `ActionRejected.Cue`. Cost: O(1). Deterministic.
    public static func cue(_ cue: ActionRejected.Cue, comfort: GuideComfort) -> GuideCuePresentation {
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
