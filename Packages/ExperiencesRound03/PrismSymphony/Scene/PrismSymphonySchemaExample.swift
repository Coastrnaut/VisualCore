// PrismSymphonySchemaExample — feature R03-G03-10 T-R03G0310-006 (agent D) (FR-R03G0310-003; SC-R03G0310-001;
// research R4; data-model.md §Candidate registration; contracts/api.md). The stored example of payload schema 1 that
// the app registry's migration check restores: Prism Symphony writes schema 2 (`PrismSymphonySave`, R03-G03-08), so
// one example of schema 1 is registered. The Prism twin of Ripple Clockwork's schema example (R03-G02-10).
//
// Schema 1 is the R03-G03-07 progress value alone (`PrismSymphonySave.migrateOneToTwo`): the example is the
// canonical bytes of `PrismProgress.fresh` (a first-time player's progress: nothing solved, no card seen, tutorial
// step 0, no last level) in an envelope of schema 1 at step 0 with seed 0 (the opening seed). The migration 1 → 2
// turns it into a save of level `last` or "ps-001" (here ps-001, as `last` is null) at its start (start settings,
// 0 moves, tick 0, `playing`), that progress unchanged, not aided, the standard settings and no kept solutions:
// exactly the state `prepare(seed:)` gives (ps-001 fresh, fresh progress, not aided, standard settings, no kept
// solutions). The envelope's digest is the one the restore through `migrations` and `restore(payload:seed:)` gives,
// computed here the way the engine computes it (the payload parsed as a JSON object, migrated, serialised with sorted
// keys, restored, digested with the experience id as domain), so it equals a fresh preparation's digest (the digest
// covers the level id, the play fingerprint without the last tick, the aided flag, the progress digest and the kept
// solutions, all equal). Nothing here reads a clock or a random source.
// R03-G04-10 (T-R03G0410-007): adopts the shared lifts — the restore, envelope and migration example are the shared
// `SchemaOneExample` (research R2 L1) over this game's id, payload and seed, so every example and digest is unchanged.
// R03-G06-10 (T-R03G0610-007): adopts the lift S4 `SchemaOneExampling` (the three forwarders are its defaults).
import Foundation
import PrismSymphonyCore
import VisualCoreExperience
import VisualCorePersistence

/// The core stores its schema-1 example through the shared `SchemaOneExampling` (R03-G06-10 S4): it supplies the id,
/// the seed and the payload; `schemaOneRestoredDigest(id:)`, `schemaOneExample()` and `schemaOneMigrationExample()`
/// are the protocol's defaults, with the same calls of the shared `SchemaOneExample`.
extension PrismSymphonyExperienceCore: SchemaOneExampling {
    /// The experience id the examples and the scenario manifest are written for: "r03-g03.prism-symphony".
    public static let exampleExperienceID: String = "r03-g03.prism-symphony"

    /// The seed of the schema-1 example's envelope: 0, the opening seed (every seed prepares ps-001).
    public static let schemaOneExampleSeed: UInt64 = 0

    /// The schema-1 payload of the example: the canonical bytes of ``PrismProgress`` `fresh` (a first-time player's
    /// progress: nothing solved, no card seen, tutorial step 0, no last level), the object
    /// ``PrismSymphonySave/migrateOneToTwo(_:)`` accepts. Cost: O(1). Deterministic.
    public static var schemaOnePayload: Data { PrismProgress.fresh.encoded() }
}
