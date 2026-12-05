// SceneMeshText.swift — feature R03-G05-04 T-R03G0504-003 (research D8; owner ruling 2026-12-03: reusable logic lives
// in VisualCore). One-line texts for mesh errors, batch-plan errors and mesh reports, lifted from the Round 3 scene
// compilers, which had each grown a private `describe` copy; scene compilers name a refused part with these lines.
//
// Every property is pure and deterministic: equal values give equal texts.

extension MeshError {
    /// One line describing this error: "mesh budget exceeded: <v> vertices, <i> indices" for `.budget`, the text
    /// itself for `.invalidInput`.
    ///
    /// Range: every case. Cost: O(text length). Deterministic.
    public var summary: String {
        switch self {
        case let .budget(vertices, indices, _):
            return "mesh budget exceeded: \(vertices) vertices, \(indices) indices"
        case let .invalidInput(text):
            return text
        }
    }
}

extension BatchPlanError {
    /// One line describing this error: "invalid budget: <text>", "no budget for <family> tier <t>",
    /// "draw item <i>: <reason>", "renderer cap <c>" or "tier <t> <quantity> <value> above <limit>".
    ///
    /// The family is named by its raw value. Range: every case. Cost: O(text length). Deterministic.
    public var summary: String {
        switch self {
        case let .invalidBudget(text):
            return "invalid budget: \(text)"
        case let .unknownBudget(family, tier):
            return "no budget for \(family.rawValue) tier \(tier)"
        case let .invalidItem(item, reason):
            return "draw item \(item): \(reason)"
        case let .cap(cap):
            return "renderer cap \(cap)"
        case let .overBudget(_, tier, quantity, value, limit):
            return "tier \(tier) \(quantity) \(value) above \(limit)"
        }
    }
}

extension MeshReport {
    /// The first line of `description` (the first problem, or the summary line of a valid report), or
    /// "invalid mesh" when the description has no line.
    ///
    /// Range: every report. Cost: O(description length). Deterministic.
    public var firstLine: String {
        description.split(separator: "\n").first.map(String.init) ?? "invalid mesh"
    }
}
