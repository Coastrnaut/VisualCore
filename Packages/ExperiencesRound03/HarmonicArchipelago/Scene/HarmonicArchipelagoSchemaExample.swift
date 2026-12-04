// HarmonicArchipelagoSchemaExample — feature R03-G04-10 (T-R03G0410-009, T-R03G0410-019, research R3/R3a/R4)
// (data-model.md §Candidate registration; contracts/api.md). The stored example of payload schema 1 that the app
// registry's migration check restores: Harmonic Archipelago writes schema 2 (`HarmonicArchipelagoSave`, R03-G04-08),
// so one example of schema 1 is registered. The Archipelago twin of Prism Symphony's schema example (R03-G03-10).
//
// Schema 1 is the R03-G04-07 progress value alone (`HarmonicArchipelagoSave.migrateOneToTwo`): the example is the
// canonical bytes of `ArchipelagoProgress.fresh` (a first-time player's progress: nothing solved, no card seen,
// tutorial step 0, no last level) in an envelope of schema 1 at step 0 with seed 0 (the opening seed). The migration
// 1 → 2 turns it into a save of level `last` or "ha-001" (here ha-001, as `last` is null) at its start (start
// settings, 0 moves, tick 0, `playing`), that progress unchanged, not aided, the standard settings and no kept
// solutions: exactly the state `prepare(seed:)` gives (ha-001 fresh, fresh progress, not aided, standard settings, no
// kept solutions). The envelope's digest is the one the restore through `migrations` and `restore(payload:seed:)`
// gives, computed here the way the engine computes it (the payload parsed as a JSON object, migrated, serialised with
// sorted keys, restored, digested with the experience id as domain), so it equals a fresh preparation's digest (the
// digest covers the level id, the play fingerprint without the last tick, the aided flag, the progress digest and the
// kept solutions, all equal). Nothing here reads a clock or a random source.
import Foundation
import HarmonicArchipelagoCore
import VisualCoreExperience
import VisualCorePersistence

extension HarmonicArchipelagoExperienceCore {
    /// The experience id the examples and the scenario manifest are written for: "r03-g04.harmonic-archipelago".
    static let exampleExperienceID: String = "r03-g04.harmonic-archipelago"

    /// The seed of the schema-1 example's envelope: 0, the opening seed (every seed prepares ha-001).
    public static let schemaOneExampleSeed: UInt64 = 0

    /// The schema-1 payload of the example: the canonical bytes of ``ArchipelagoProgress`` `fresh` (a first-time
    /// player's progress: nothing solved, no card seen, tutorial step 0, no last level), the object
    /// ``HarmonicArchipelagoSave/migrateOneToTwo(_:)`` accepts. Cost: O(1). Deterministic.
    public static var schemaOnePayload: Data { ArchipelagoProgress.fresh.encoded() }

    /// The digest the engine computes for a restore of the schema-1 payload: the payload parsed as one JSON object,
    /// migrated through ``migrations`` from version 1, serialised with sorted keys, restored by
    /// ``restore(payload:seed:)`` and digested with `id` as domain. Nil when any of these steps fails.
    ///
    /// Cost: one migration, one restore and one digest (the catalog is cached per process). Deterministic.
    static func schemaOneRestoredDigest(id: ExperienceID) -> StateDigest? {
        guard let object = (try? JSONSerialization.jsonObject(with: schemaOnePayload)) as? [String: Any],
              let upgraded = try? migrations.migrate(object, from: 1),
              JSONSerialization.isValidJSONObject(upgraded),
              let migrated = try? JSONSerialization.data(withJSONObject: upgraded, options: [.sortedKeys]),
              let restored = try? restore(payload: migrated, seed: schemaOneExampleSeed) else { return nil }
        var builder: DigestBuilder = DigestBuilder(domain: id.rawValue)
        do {
            try restored.writeDigest(into: &builder)
        } catch {
            return nil
        }
        return builder.finish()
    }

    /// The stored example of payload schema 1 (research R4): an `ExperienceSnapshot` of schema version 1 at step 0
    /// with seed 0 whose payload is ``schemaOnePayload`` and whose digest is the one its restore through
    /// ``migrations`` and ``restore(payload:seed:)`` gives, equal to a fresh `prepare(seed: 0)`'s digest. Nil when the
    /// id, the migration, the restore or the envelope fails (never for the bundled catalog).
    ///
    /// Cost: one migration, one restore, one digest and one envelope check. Deterministic.
    public static func schemaOneExample() -> ExperienceSnapshot? {
        guard let id = ExperienceID(rawValue: exampleExperienceID),
              let digest = schemaOneRestoredDigest(id: id) else { return nil }
        return try? ExperienceSnapshot(experience: id, schemaVersion: 1, seed: schemaOneExampleSeed, stepIndex: 0,
                                       digest: digest, payload: schemaOnePayload)
    }

    /// The schema-1 example in the form the app registry's migration check stores (`ExperienceRegistration`'s
    /// `examples: [MigrationExample]`): ``schemaOneExample()`` encoded, version 1, with its digest as the expected
    /// digest. Nil when the example or its encoding fails.
    ///
    /// Cost: as ``schemaOneExample()`` plus one encoding. Deterministic.
    public static func schemaOneMigrationExample() -> MigrationExample? {
        guard let snapshot = schemaOneExample(), let encoded = try? snapshot.encoded() else { return nil }
        return MigrationExample(version: 1, snapshot: encoded, expectedDigest: snapshot.digest.hex)
    }
}
