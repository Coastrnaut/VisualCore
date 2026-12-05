// SceneMeshBuild — feature R03-G06-04 T-R03G0604-003 (research D10; owner ruling 2026-12-03: reusable logic lives in
// VisualCore). The build-and-validate step of a scene part, lifted from the scene compilers of Harmonic Helix, Ripple
// Clockwork, Prism Symphony, Harmonic Archipelago and Color Alchemy Spires, which had each grown a private `built`
// (and Archipelago and Spires a private `meshed`). A mesh error becomes the game's own `.mesh(part:reason:)` with the
// shared `MeshError.summary`; an invalid closed-mesh report becomes the same case with `MeshReport.firstLine`, so the
// refusal texts of the five copies are kept byte for byte.

/// An error type that can carry a scene part's mesh failure from ``SceneMeshBuild``. The games' scene error enums
/// conform with their existing case `mesh(part: String, reason: String)`, which satisfies the requirement as written.
public protocol SceneMeshFailure: Error {
    /// The part named `part` could not be built or did not validate; `reason` is the one-line cause.
    static func mesh(part: String, reason: String) -> Self
}

/// The shared mesh build of the scene compilers. A namespace; no state.
public enum SceneMeshBuild {
    /// The mesh `make` returns; a `MeshError` it throws becomes `Failure.mesh(part: name, reason: error.summary)`.
    ///
    /// Range: any `name` and closure. Cost: the closure's. Deterministic when `make` is.
    /// - Throws: `Failure.mesh(part: name, reason:)` with the build error's `summary`.
    public static func meshed<Failure: SceneMeshFailure>(_ name: String, as failure: Failure.Type,
                                                         _ make: () throws(MeshError) -> Mesh) throws(Failure) -> Mesh {
        do throws(MeshError) {
            return try make()
        } catch {
            throw Failure.mesh(part: name, reason: error.summary)
        }
    }

    /// ``meshed(_:as:_:)``, then `validate(requireClosed: true)`; an invalid report becomes
    /// `Failure.mesh(part: name, reason: report.firstLine)`.
    ///
    /// Range: any `name` and closure. Cost: the build plus one validation pass. Deterministic when `make` is.
    /// - Throws: `Failure.mesh(part: name, reason:)` with the build error's `summary` or the report's first line.
    public static func closed<Failure: SceneMeshFailure>(_ name: String, as failure: Failure.Type,
                                                         _ make: () throws(MeshError) -> Mesh) throws(Failure) -> Mesh {
        let mesh: Mesh = try meshed(name, as: failure, make)
        let report: MeshReport = mesh.validate(requireClosed: true)
        guard report.isValid else { throw Failure.mesh(part: name, reason: report.firstLine) }
        return mesh
    }
}
