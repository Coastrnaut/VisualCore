// HarmonicHelixSchemaExample — feature R03-G01-10 T-R03G0110-002 (agent A) (FR-R03G0110-003; SC-R03G0110-002;
// research R4; data-model.md §Candidate registration; contracts/api.md). The stored example of payload schema 1 that
// the app registry's migration check restores: Harmonic Helix writes schema 2 (`HelixSave`, R03-G01-08), so one
// example of schema 1 is registered.
//
// Schema 1 is the R03-G01-07 progress value alone (`HelixSave.migrateOneToTwo`): the example is the canonical bytes of
// `HelixProgress.fresh` — {"cards":[],"last":null,"schema":1,"solved":[],"tutorialStep":0,"unaided":[]} — in an
// envelope of schema 1 at step 0 with seed 0 (the opening seed). The migration 1 → 2 turns it into a save of level
// `last` or "hh-001" (here hh-001, as `last` is null) at its start, that progress unchanged, the standard settings and
// no kept solutions: exactly the state `prepare(seed:)` gives (hh-001 fresh, fresh progress, standard settings, no
// kept solutions). The envelope's digest is the one the restore through `migrations` and `restore(payload:seed:)`
// gives, computed here the way the engine computes it (the payload parsed as a JSON object, migrated, serialised with
// sorted keys, restored, digested with the experience id as domain), so it equals a fresh preparation's digest.
// Nothing here reads a clock or a random source.
// R03-G04-10 (T-R03G0410-007): adopts the shared lift L1. The three bodies forward to `SchemaOneExample`
// (VisualCoreExperience), which performs the same migration, restore, digest and envelope steps, so the example and its
// expected digest are byte-identical.
// R03-G06-10 (T-R03G0610-007): the core adopts the shared `SchemaOneExampling` (lift S4): it supplies the id (now
// public), the seed and the payload, and the protocol's defaults give `schemaOneRestoredDigest(id:)`,
// `schemaOneExample()` and `schemaOneMigrationExample()` with the same `SchemaOneExample` calls, so the example and
// its expected digest stay byte-identical.
import Foundation
import HarmonicHelixCore
import VisualCoreExperience
import VisualCorePersistence

extension HarmonicHelixExperienceCore: SchemaOneExampling {
    /// The experience id the examples and the scenario manifest are written for: "r03-g01.harmonic-helix".
    public static let exampleExperienceID: String = "r03-g01.harmonic-helix"

    /// The seed of the schema-1 example's envelope: 0, the opening seed (every seed prepares hh-001).
    public static let schemaOneExampleSeed: UInt64 = 0

    /// The schema-1 payload of the example: the canonical bytes of ``HelixProgress/fresh`` (a first-time player's
    /// progress: nothing solved, no card seen, tutorial step 0, no last level). Cost: O(1). Deterministic.
    public static var schemaOnePayload: Data { HelixProgress.fresh.encoded() }
}
