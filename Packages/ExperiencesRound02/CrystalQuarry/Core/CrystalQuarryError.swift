// CrystalQuarryError — feature 531 (R02-G24-01) T-R02G2401-002 (FR-R02G2401-006, 009, 011; clarification Q4). The
// refusals of Crystal Quarry's rule kernel, each with a stable reason code `r02-g24.*` that the experience logs with
// the level id and the action. Modelled on `ErosionPainterError` (feature 521) and `MyceliumArchitectError`
// (feature 511). Feature 532 (R02-G24-02) T-R02G2402-002 adds `generation(Int)` and `witness(String)` (clarification
// Q5).

/// A refusal of a Crystal Quarry level, action or event.
public enum CrystalQuarryError: Error, Equatable, Sendable {
    /// A level value is outside its range or breaks a level rule; the payload names it.
    case level(String)
    /// An action is refused: a cell off the lattice, a plane not in the cleavage set, a bedrock or lifted piece, a
    /// split with an empty side, a repeated split or lift, nothing to remove, undo or redo; the payload names it.
    case action(String)
    /// A planning action (split or lift) was asked for with no action left (committing is still allowed).
    case budget
    /// An action or event is not allowed in the current life stage.
    case stage
    /// An action named a previous fingerprint that is not the current one.
    case stale
    /// A stored level has a schema newer than ``CrystalQuarryLevel/schema``; the payload is that schema.
    case newerSchema(Int)
    /// A stored level or trace is damaged or breaks a rule; the payload describes the damage.
    case malformed(String)
    /// No candidate of a manifest entry qualified within the candidate bound; the payload is the level number
    /// (feature 532).
    case generation(Int)
    /// A witness no longer replays, its chunks no longer match its seeds or it disagrees with the level; the payload
    /// names the mismatch (feature 532).
    case witness(String)

    /// The stable reason code, `r02-g24.<kebab-case>`.
    public var reasonCode: String {
        switch self {
        case .level: "r02-g24.level"
        case .action: "r02-g24.action"
        case .budget: "r02-g24.budget"
        case .stage: "r02-g24.stage"
        case .stale: "r02-g24.stale"
        case .newerSchema: "r02-g24.newer-schema"
        case .malformed: "r02-g24.malformed"
        case .generation: "r02-g24.generation"
        case .witness: "r02-g24.witness"
        }
    }
}
