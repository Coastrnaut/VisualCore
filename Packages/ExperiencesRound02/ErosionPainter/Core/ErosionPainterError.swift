// ErosionPainterError — feature 521 (R02-G23-01) T-R02G2301-002 (FR-R02G2301-007, 010, 012; clarifications Q4,
// Q5). The refusals of Erosion Painter's rule kernel, each with a stable reason code `r02-g23.*` that the experience
// logs with the level id and the action. Modelled on `MyceliumArchitectError` (feature 511). Feature 522 (R02-G23-02)
// T-R02G2302-002 adds `generation(Int)` and `witness(String)` (clarification Q5).

/// A refusal of an Erosion Painter level, action or event.
public enum ErosionPainterError: Error, Equatable, Sendable {
    /// A level value is outside its range or breaks a level rule; the payload names it.
    case level(String)
    /// An action is refused: a cell off the board, locked or not editable, a height limit, no reserve, a cloud count
    /// at its limit, a cell already rained on, no placed cloud to clear, nothing to undo or redo; the payload names it.
    case action(String)
    /// An arrangement action was asked for with no action left (running is still allowed).
    case budget
    /// An action or event is not allowed in the current life stage.
    case stage
    /// An action named a previous fingerprint that is not the current one.
    case stale
    /// A stored level has a schema newer than ``ErosionPainterLevel/schema``; the payload is that schema.
    case newerSchema(Int)
    /// A stored level or trace is damaged or breaks a rule; the payload describes the damage.
    case malformed(String)
    /// No candidate of a manifest entry qualified within the candidate bound; the payload is the level number
    /// (feature 522).
    case generation(Int)
    /// A witness no longer replays, its ledger does not balance or it disagrees with the level; the payload names
    /// the mismatch (feature 522).
    case witness(String)

    /// The stable reason code, `r02-g23.<kebab-case>`.
    public var reasonCode: String {
        switch self {
        case .level: "r02-g23.level"
        case .action: "r02-g23.action"
        case .budget: "r02-g23.budget"
        case .stage: "r02-g23.stage"
        case .stale: "r02-g23.stale"
        case .newerSchema: "r02-g23.newer-schema"
        case .malformed: "r02-g23.malformed"
        case .generation: "r02-g23.generation"
        case .witness: "r02-g23.witness"
        }
    }
}
