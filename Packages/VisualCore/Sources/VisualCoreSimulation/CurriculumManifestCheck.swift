// CurriculumManifestCheck — feature R03-G06-03 T-R03G0603-023 (convergence; Principle XIII reuse). The validation
// order of a curriculum manifest, lifted from the six round-three curriculum games that each copied it: the band
// count, then the authored count (bands × authored per band), then the first band whose shape has a problem, then
// the first authored recipe with a problem. The game keeps its own id check (before this one) and its own shape and
// recipe checks, and receives the first problem as its own error type through ``CurriculumManifestFailure``.

/// An error type that can carry the problems of ``CurriculumManifestCheck``. The curriculum games' error enums
/// conform with their existing cases `manifest(String)`, `shape(band:reason:)` and `recipe(index:reason:)`, which
/// satisfy these requirements as written.
public protocol CurriculumManifestFailure: Error {
    /// A manifest field of the wrong size: "shapes" or "authored" from ``CurriculumManifestCheck``.
    static func manifest(_ field: String) -> Self
    /// The first band (0-based) whose shape has a problem, with the game's reason text.
    static func shape(band: Int, reason: String) -> Self
    /// The first authored recipe (0-based, catalog order) with a problem, with the game's reason text.
    static func recipe(index: Int, reason: String) -> Self
}

/// The shared manifest validation of the curriculum games. A namespace; no state.
public enum CurriculumManifestCheck {
    /// Checks, in order: `shapes.count == bandCount`, else `.manifest("shapes")`;
    /// `authored.count == bandCount * authoredPerBand`, else `.manifest("authored")`; then `shapeProblem` of each
    /// shape in band order, the first non-nil reason giving `.shape(band:reason:)`; then `recipeProblem` of each
    /// authored recipe in order, the first non-nil reason giving `.recipe(index:reason:)`. Returns when all pass.
    ///
    /// Deterministic when the closures are. Cost: O(shapes + recipes) closure calls (stops at the first problem).
    /// - Throws: the first problem as `Failure`.
    public static func validate<Shape, Recipe, Failure: CurriculumManifestFailure>(
        shapes: [Shape], authored: [Recipe], bandCount: Int, authoredPerBand: Int, as failure: Failure.Type,
        shapeProblem: (Shape) -> String?, recipeProblem: (Recipe) -> String?
    ) throws(Failure) {
        guard shapes.count == bandCount else { throw Failure.manifest("shapes") }
        guard authored.count == bandCount * authoredPerBand else { throw Failure.manifest("authored") }
        for band in 0..<shapes.count {
            if let reason = shapeProblem(shapes[band]) { throw Failure.shape(band: band, reason: reason) }
        }
        for index in 0..<authored.count {
            if let reason = recipeProblem(authored[index]) { throw Failure.recipe(index: index, reason: reason) }
        }
    }
}
