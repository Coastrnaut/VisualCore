// BesselFountainSchemaExample — feature R03-G07-10 (T-R03G0710-007, research R4) (FR-R03G0710-003; spec
// Clarifications Q4; data-model.md §Candidate registration; contracts/api.md). The stored example of payload schema 1
// that the app registry's migration check restores: Bessel Fountain writes schema 2 (`BesselFountainSave`,
// R03-G07-08), so one example of schema 1 is registered. The Fountain twin of Gradient Locksmith's example, written on
// the shared `SchemaOneExample` (R03-G04-10 L1).
//
// Schema 1 is the R03-G07-07 progress value alone (`BesselFountainSave.migrateOneToTwo`): the example is the
// canonical bytes of `FountainProgress.fresh` (a first-time player's progress: nothing solved, no card seen, tutorial
// step 0, no last level) in an envelope of schema 1 at step 0 with seed 0 (the opening seed). The migration 1 → 2
// turns it into a save of level `last` or "bf-001" (here bf-001, as `last` is null) at its start setting (0 moves,
// tick 0, `playing`), that progress unchanged, not aided, the standard settings and no kept solutions: exactly the
// state `prepare(seed:)` gives. The envelope's digest is the one the restore through `migrations` and
// `restore(payload:seed:)` gives, computed by the shared `SchemaOneExample` the way the engine computes it, so it
// equals a fresh preparation's digest (the digest covers the level id, the play fingerprint without the last tick,
// the aided flag, the progress digest and the kept solutions, all equal). Nothing here reads a clock or a random
// source.
//
// The core adopts the shared `SchemaOneExampling` (R03-G06-10 lift S4): it supplies the id, the seed and the payload,
// and the protocol's defaults give `schemaOneRestoredDigest(id:)`, `schemaOneExample()` and
// `schemaOneMigrationExample()`.
import Foundation
import BesselFountainCore
import VisualCoreExperience
import VisualCorePersistence

extension BesselFountainExperienceCore: SchemaOneExampling {
    /// The experience id the examples and the scenario manifest are written for: "r03-g07.bessel-fountain".
    /// Cost: O(1).
    public static let exampleExperienceID: String = "r03-g07.bessel-fountain"

    /// The seed of the schema-1 example's envelope: 0, the opening seed (every seed prepares bf-001). Cost: O(1).
    public static let schemaOneExampleSeed: UInt64 = 0

    /// The schema-1 payload of the example: the canonical bytes of ``FountainProgress`` `fresh` (a first-time
    /// player's progress: nothing solved, no card seen, tutorial step 0, no last level), the object
    /// `BesselFountainSave.migrateOneToTwo(_:)` accepts. Cost: O(1). Deterministic.
    public static var schemaOnePayload: Data { FountainProgress.fresh.encoded() }
}
