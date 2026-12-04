// SchemaOneExample — feature R03-G04-10 T-R03G0410-002 (agent A) (research R2 L1; contract
// specs/r03-g04-10-implementation-lock-and-device-read/contracts/api.md, section "VisualCoreExperience"). The stored
// example of payload schema 1 that the app registry's migration check restores, built the same way for every game
// whose save moved from schema 1 to a later schema. Lifted from Harmonic Helix (R03-G01-10), Ripple Clockwork
// (R03-G02-10) and Prism Symphony (R03-G03-10), whose `*SchemaExample.swift` files repeated it word for word: the
// payload parsed as one JSON object, migrated through the core's `migrations` from version 1, serialised with sorted
// keys, restored by `restore(payload:seed:)` and digested with the experience id as domain; the envelope is schema 1
// at step 0 with the given seed. A game supplies only its id, its schema-1 payload and its seed, so every example and
// expected digest stays byte-identical. Nothing here reads a clock or a random source.
import Foundation
import VisualCorePersistence

/// The stored example of payload schema 1 of an experience core (research R2 L1): an `ExperienceSnapshot` of schema
/// version 1 at step 0 whose digest is the one the engine computes for its restore through the core's `migrations`.
///
/// Fail-closed: every function returns nil instead of an example whose digest the engine would not reproduce.
/// Cost: one migration, one restore, one digest and one envelope check per call. Deterministic.
public enum SchemaOneExample {
    /// The digest the engine computes for a restore of the schema-1 `payload` of `core`: the payload parsed as one
    /// JSON object, migrated through `Core.migrations` from version 1, serialised with sorted keys, restored by
    /// `Core.restore(payload:seed:)` with `seed` and digested with `id` as domain. Nil when any of these steps fails
    /// (the payload is not a JSON object, a migration step is missing or throws, the result is not valid JSON, the
    /// restore throws or the digest cannot be written).
    ///
    /// Cost: one migration, one restore and one digest. Deterministic.
    public static func restoredDigest<Core: ExperienceCore>(_ core: Core.Type, id: ExperienceID, payload: Data,
                                                            seed: UInt64) -> StateDigest? {
        guard let object = (try? JSONSerialization.jsonObject(with: payload)) as? [String: Any],
              let upgraded = try? Core.migrations.migrate(object, from: 1),
              JSONSerialization.isValidJSONObject(upgraded),
              let migrated = try? JSONSerialization.data(withJSONObject: upgraded, options: [.sortedKeys]),
              let restored = try? Core.restore(payload: migrated, seed: seed) else { return nil }
        var builder: DigestBuilder = DigestBuilder(domain: id.rawValue)
        do {
            try restored.writeDigest(into: &builder)
        } catch {
            return nil
        }
        return builder.finish()
    }

    /// The schema-1 example of `core` for the experience `experienceID`: an `ExperienceSnapshot` of schema version 1
    /// at step 0 with `seed` whose payload is `payload` and whose digest is ``restoredDigest(_:id:payload:seed:)``.
    /// Nil when the id is malformed, the digest fails or the envelope is refused.
    ///
    /// Cost: as ``restoredDigest(_:id:payload:seed:)`` plus one envelope check. Deterministic.
    public static func snapshot<Core: ExperienceCore>(_ core: Core.Type, experienceID: String, payload: Data,
                                                      seed: UInt64) -> ExperienceSnapshot? {
        guard let id = ExperienceID(rawValue: experienceID),
              let digest = restoredDigest(core, id: id, payload: payload, seed: seed) else { return nil }
        return try? ExperienceSnapshot(experience: id, schemaVersion: 1, seed: seed, stepIndex: 0, digest: digest,
                                       payload: payload)
    }

    /// The schema-1 example in the form the app registry's migration check stores (`ExperienceRegistration`'s
    /// `examples: [MigrationExample]`): ``snapshot(_:experienceID:payload:seed:)`` encoded, version 1, with its
    /// digest as the expected digest. Nil when the snapshot or its encoding fails.
    ///
    /// Cost: as ``snapshot(_:experienceID:payload:seed:)`` plus one encoding. Deterministic.
    public static func migrationExample<Core: ExperienceCore>(_ core: Core.Type, experienceID: String, payload: Data,
                                                              seed: UInt64) -> MigrationExample? {
        guard let snapshot = snapshot(core, experienceID: experienceID, payload: payload, seed: seed),
              let encoded = try? snapshot.encoded() else { return nil }
        return MigrationExample(version: 1, snapshot: encoded, expectedDigest: snapshot.digest.hex)
    }
}
