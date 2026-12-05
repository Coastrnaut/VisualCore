// ColorAlchemySpiresSchemaExample — feature R03-G05-10 (T-R03G0510-009, research R4) (FR-R03G0510-003;
// data-model.md §Candidate registration; contracts/api.md). The stored example of payload schema 1 that the app
// registry's migration check restores: Color Alchemy Spires writes schema 2 (`ColorAlchemySpiresSave`, R03-G05-08),
// so one example of schema 1 is registered. The Spires twin of Harmonic Archipelago's and Prism Symphony's examples,
// written on the shared `SchemaOneExample` (R03-G04-10 L1) from the start.
//
// Schema 1 is the R03-G05-07 progress value alone (`ColorAlchemySpiresSave.migrateOneToTwo`): the example is the
// canonical bytes of `SpireProgress.fresh` (a first-time player's progress: nothing solved, no card seen, tutorial
// step 0, no last level) in an envelope of schema 1 at step 0 with seed 0 (the opening seed). The migration 1 → 2
// turns it into a save of level `last` or "cas-001" (here cas-001, as `last` is null) at its start stacks (0 moves,
// tick 0, `playing`), that progress unchanged, not aided, the standard settings and no kept solutions: exactly the
// state `prepare(seed:)` gives (cas-001 fresh, fresh progress, not aided, standard settings, no kept solutions). The
// envelope's digest is the one the restore through `migrations` and `restore(payload:seed:)` gives, computed by the
// shared `SchemaOneExample` the way the engine computes it, so it equals a fresh preparation's digest (the digest
// covers the level id, the play fingerprint without the last tick, the aided flag, the progress digest and the kept
// solutions, all equal). Nothing here reads a clock or a random source.
import ColorAlchemySpiresCore
import Foundation
import VisualCoreExperience
import VisualCorePersistence

extension ColorAlchemySpiresExperienceCore {
    /// The experience id the examples and the scenario manifest are written for: "r03-g05.color-alchemy-spires".
    static let exampleExperienceID: String = "r03-g05.color-alchemy-spires"

    /// The seed of the schema-1 example's envelope: 0, the opening seed (every seed prepares cas-001).
    public static let schemaOneExampleSeed: UInt64 = 0

    /// The schema-1 payload of the example: the canonical bytes of ``SpireProgress`` `fresh` (a first-time player's
    /// progress: nothing solved, no card seen, tutorial step 0, no last level), the object
    /// `ColorAlchemySpiresSave.migrateOneToTwo(_:)` accepts. Cost: O(1). Deterministic.
    public static var schemaOnePayload: Data { SpireProgress.fresh.encoded() }

    /// The digest the engine computes for a restore of the schema-1 payload (the shared
    /// `SchemaOneExample.restoredDigest`): the payload parsed as one JSON object, migrated through ``migrations`` from
    /// version 1, serialised with sorted keys, restored by ``restore(payload:seed:)`` and digested with `id` as domain.
    /// Nil when any of these steps fails.
    ///
    /// Cost: one migration, one restore and one digest (the catalog is cached per process). Deterministic.
    static func schemaOneRestoredDigest(id: ExperienceID) -> StateDigest? {
        SchemaOneExample.restoredDigest(Self.self, id: id, payload: schemaOnePayload, seed: schemaOneExampleSeed)
    }

    /// The stored example of payload schema 1 (research R4): an `ExperienceSnapshot` of schema version 1 at step 0 with
    /// seed 0 whose payload is ``schemaOnePayload`` and whose digest is the one its restore through ``migrations`` and
    /// ``restore(payload:seed:)`` gives, equal to a fresh `prepare(seed: 0)`'s digest. Nil when the id, the migration,
    /// the restore or the envelope fails (never for the bundled catalog).
    ///
    /// Cost: one migration, one restore, one digest and one envelope check. Deterministic.
    public static func schemaOneExample() -> ExperienceSnapshot? {
        SchemaOneExample.snapshot(Self.self, experienceID: exampleExperienceID, payload: schemaOnePayload,
                                  seed: schemaOneExampleSeed)
    }

    /// The schema-1 example in the form the app registry's migration check stores (`ExperienceRegistration`'s
    /// `examples: [MigrationExample]`): ``schemaOneExample()`` encoded, version 1, with its digest as the expected
    /// digest. Nil when the example or its encoding fails.
    ///
    /// Cost: as ``schemaOneExample()`` plus one encoding. Deterministic.
    public static func schemaOneMigrationExample() -> MigrationExample? {
        SchemaOneExample.migrationExample(Self.self, experienceID: exampleExperienceID, payload: schemaOnePayload,
                                          seed: schemaOneExampleSeed)
    }
}
