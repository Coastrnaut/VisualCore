// StarlightSurveyorsError — feature 541 (R02-G25-01) T-R02G2501-002 (FR-R02G2501-006, 009, 011; clarification Q4).
// The refusals of Starlight Surveyors' rule kernel, each with a stable reason code `r02-g25.*` that the experience logs
// with the level id and the action. Modelled on `CrystalQuarryError` (feature 531). Feature 542 (R02-G25-02)
// T-R02G2502-002 adds `generation(Int)` and `witness(String)` (clarification Q5; research R1: no play refusal is
// added).

/// A refusal of a Starlight Surveyors level, action or event.
public enum StarlightSurveyorsError: Error, Equatable, Sendable {
    /// A level value is outside its range or breaks a level rule; the payload names it.
    case level(String)
    /// An action is refused: a gimbal that cannot be turned ("axis"), y beyond ±17 ("range"), a zoom past either end
    /// of the list ("zoom"), a lock with every checkpoint locked ("lock"), an unlock with none locked ("unlock"), or
    /// nothing to undo or redo; the payload names it.
    case action(String)
    /// A turn or zoom was asked for with no action left (lock, unlock and commit are still allowed).
    case budget
    /// An action or event is not allowed in the current life stage.
    case stage
    /// An action named a previous fingerprint that is not the current one.
    case stale
    /// A stored level has a schema newer than ``StarlightSurveyorsLevel/schema``; the payload is that schema.
    case newerSchema(Int)
    /// A stored level or trace is damaged or breaks a rule; the payload describes the damage.
    case malformed(String)
    /// No candidate of a manifest entry qualified within the candidate bound; the payload is the level number
    /// (feature 542).
    case generation(Int)
    /// A witness no longer replays or differs from its recomputation; the payload names the first part that differs
    /// (feature 542).
    case witness(String)

    /// The stable reason code, `r02-g25.<kebab-case>`.
    public var reasonCode: String {
        switch self {
        case .level: "r02-g25.level"
        case .action: "r02-g25.action"
        case .budget: "r02-g25.budget"
        case .stage: "r02-g25.stage"
        case .stale: "r02-g25.stale"
        case .newerSchema: "r02-g25.newer-schema"
        case .malformed: "r02-g25.malformed"
        case .generation: "r02-g25.generation"
        case .witness: "r02-g25.witness"
        }
    }
}
