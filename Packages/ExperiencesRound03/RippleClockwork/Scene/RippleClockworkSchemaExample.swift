// RippleClockworkSchemaExample — feature R03-G02-10 T-R03G0210-007 (agent E) (FR-R03G0210-003; SC-R03G0210-002;
// research R4; data-model.md §Candidate registration; contracts/api.md). The stored example of payload schema 1 that
// the app registry's migration check restores: Ripple Clockwork writes schema 2 (`RippleClockworkSave`, R03-G02-08),
// so one example of schema 1 is registered. The Ripple twin of Harmonic Helix's schema example.
//
// Schema 1 is the R03-G02-07 progress value alone (`RippleClockworkSave.migrateOneToTwo`): the example is the
// canonical bytes of `ClockProgress.fresh` (a first-time player's progress: nothing solved, no card seen, tutorial
// step 0, no last level) in an envelope of schema 1 at step 0 with seed 0 (the opening seed). The migration 1 → 2
// turns it into a save of level `last` or "rc-001" (here rc-001, as `last` is null) at its start, that progress
// unchanged, not aided, the standard settings and no kept solutions: exactly the state `prepare(seed:)` gives (rc-001
// fresh, fresh progress, not aided, standard settings, no kept solutions). The envelope's digest is the one the
// restore through `migrations` and `restore(payload:seed:)` gives, computed here the way the engine computes it (the
// payload parsed as a JSON object, migrated, serialised with sorted keys, restored, digested with the experience id
// as domain), so it equals a fresh preparation's digest. Nothing here reads a clock or a random source.
// R03-G04-10 (T-R03G0410-007): adopts the shared lifts L1: the digest, the snapshot and the migration example are
// built by `SchemaOneExample` (VisualCoreExperience) from the id, payload and seed below, byte-identical.
// R03-G06-10 (T-R03G0610-007): adopts lift S4: the core conforms to `SchemaOneExampling`, whose defaults give
// `schemaOneRestoredDigest(id:)`, `schemaOneExample()` and `schemaOneMigrationExample()` with the same calls.
import Foundation
import RippleClockworkCore
import VisualCoreExperience
import VisualCorePersistence

extension RippleClockworkExperienceCore: SchemaOneExampling {
    /// The experience id the examples and the scenario manifest are written for: "r03-g02.ripple-clockwork".
    /// Cost: O(1).
    public static let exampleExperienceID: String = "r03-g02.ripple-clockwork"

    /// The seed of the schema-1 example's envelope: 0, the opening seed (every seed prepares rc-001).
    public static let schemaOneExampleSeed: UInt64 = 0

    /// The schema-1 payload of the example: the canonical bytes of ``ClockProgress`` `fresh` (a first-time player's
    /// progress: nothing solved, no card seen, tutorial step 0, no last level). Cost: O(1). Deterministic.
    public static var schemaOnePayload: Data { ClockProgress.fresh.encoded() }
}
