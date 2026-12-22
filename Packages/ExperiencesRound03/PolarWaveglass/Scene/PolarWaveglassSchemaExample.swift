// PolarWaveglassSchemaExample — feature R03-G09-10 T-R03G0910-020 (agent D) (FR-R03G0910-002, FR-R03G0910-003; spec
// Clarifications Q3; research R4; data-model.md; contracts/api.md). The stored example of payload schema 1 that the
// app registry's migration check restores: Polar Waveglass writes schema 2 (`PolarWaveglassSave`, R03-G09-08), so one
// example of schema 1 is registered. The Waveglass twin of Phase Prism's example (R03-G08-10), written on the shared
// `SchemaOneExampling`.
//
// Schema 1 is the R03-G09-07 progress value alone (`PolarWaveglassSave.migrateOneToTwo`): the example is the canonical
// bytes of `PolarProgress.fresh` (a first-time player's progress: nothing solved, no card seen, tutorial step 0, no
// last level) in an envelope of schema 1 at step 0 with seed 0 (the opening seed). The migration 1 → 2 turns it into
// a save of level `last` or "pw-001" (here pw-001, as `last` is null) at its start setting (0 moves, tick `null`,
// `open`), that progress unchanged, not aided, the standard settings and no kept solutions: exactly the state
// `prepare(seed:)` gives. The envelope's digest is the one the restore through `migrations` and
// `restore(payload:seed:)` gives, computed by the shared `SchemaOneExample` the way the engine computes it, so it
// equals a fresh preparation's digest (the digest covers the level id, the play fingerprint without the last tick,
// the aided flag, the progress digest and the kept solutions, all equal). Nothing here reads a clock or a random
// source.
//
// The core adopts the shared `SchemaOneExampling` (R03-G06-10 lift S4): it supplies the id, the seed and the payload,
// and the protocol's defaults give `schemaOneRestoredDigest(id:)`, `schemaOneExample()` and
// `schemaOneMigrationExample()`.
import Foundation
import PolarWaveglassCore
import VisualCoreExperience
import VisualCorePersistence

extension PolarWaveglassExperienceCore: SchemaOneExampling {
    /// The experience id the examples and the scenario manifest are written for: "r03-g09.polar-waveglass".
    /// Cost: O(1).
    public static let exampleExperienceID: String = "r03-g09.polar-waveglass"

    /// The seed of the schema-1 example's envelope: 0, the opening seed (every seed prepares pw-001). Cost: O(1).
    public static let schemaOneExampleSeed: UInt64 = 0

    /// The schema-1 payload of the example: the canonical bytes of ``PolarProgress`` `fresh` (a first-time
    /// player's progress: nothing solved, no card seen, tutorial step 0, no last level), the object
    /// `PolarWaveglassSave.migrateOneToTwo(_:)` accepts. Cost: O(1). Deterministic.
    public static var schemaOnePayload: Data { PolarProgress.fresh.encoded() }
}
