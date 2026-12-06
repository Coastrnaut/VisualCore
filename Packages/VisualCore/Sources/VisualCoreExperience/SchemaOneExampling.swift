// SchemaOneExampling — feature R03-G06-10 T-R03G0610-005 (agent D) (research R2 S4; analysis A3; FR-R03G0610-012;
// contract specs/r03-g06-10-implementation-lock-and-device-read/contracts/api.md, section "VisualCoreExperience").
// The three forwarders every round-three game's `*SchemaExample.swift` repeated word for word (Harmonic Helix,
// Ripple Clockwork, Prism Symphony, Harmonic Archipelago, Color Alchemy Spires): `schemaOneRestoredDigest(id:)`,
// `schemaOneExample()` and `schemaOneMigrationExample()`, each a call of the shared `SchemaOneExample` with the
// game's experience id, schema-1 payload and seed. A game supplies those three values (its own
// `exampleExperienceID`, made public by the adoption, and its existing public `schemaOneExampleSeed` and
// `schemaOnePayload`) and gets the three functions from the extension below, with the same calls, so every example
// and expected digest stays byte-identical. Nothing here reads a clock or a random source.
import Foundation
import VisualCorePersistence

/// An experience core whose save moved from payload schema 1 to a later schema and that stores a schema-1 example
/// for the app registry's migration check (research R2 S4): it names its experience id, its schema-1 payload and the
/// seed of the example's envelope, and gets ``schemaOneRestoredDigest(id:)``, ``schemaOneExample()`` and
/// ``schemaOneMigrationExample()`` from ``SchemaOneExample``.
///
/// Cost: O(1) per requirement. Deterministic.
public protocol SchemaOneExampling: ExperienceCore {
    /// The experience id the example (and the game's scenario manifest) is written for, for example
    /// "r03-g01.harmonic-helix".
    static var exampleExperienceID: String { get }

    /// The seed of the schema-1 example's envelope (every round-three game uses 0, its opening seed).
    static var schemaOneExampleSeed: UInt64 { get }

    /// The schema-1 payload of the example (every round-three game: the canonical bytes of its fresh progress).
    static var schemaOnePayload: Data { get }
}

extension SchemaOneExampling {
    /// The digest the engine computes for a restore of ``schemaOnePayload`` with ``schemaOneExampleSeed``: the
    /// payload parsed as one JSON object, migrated through `migrations` from version 1, serialised with sorted keys,
    /// restored by `restore(payload:seed:)` and digested with `id` as domain
    /// (``SchemaOneExample/restoredDigest(_:id:payload:seed:)``). Nil when any of these steps fails.
    ///
    /// Cost: one migration, one restore and one digest. Deterministic.
    public static func schemaOneRestoredDigest(id: ExperienceID) -> StateDigest? {
        SchemaOneExample.restoredDigest(Self.self, id: id, payload: schemaOnePayload, seed: schemaOneExampleSeed)
    }

    /// The stored example of payload schema 1: an `ExperienceSnapshot` of schema version 1 at step 0 with
    /// ``schemaOneExampleSeed`` whose payload is ``schemaOnePayload`` and whose digest is the one its restore through
    /// `migrations` and `restore(payload:seed:)` gives (``SchemaOneExample/snapshot(_:experienceID:payload:seed:)``
    /// for ``exampleExperienceID``). Nil when the id, the migration, the restore or the envelope fails.
    ///
    /// Cost: one migration, one restore, one digest and one envelope check. Deterministic.
    public static func schemaOneExample() -> ExperienceSnapshot? {
        SchemaOneExample.snapshot(Self.self, experienceID: exampleExperienceID, payload: schemaOnePayload,
                                  seed: schemaOneExampleSeed)
    }

    /// The schema-1 example in the form the app registry's migration check stores (`ExperienceRegistration`'s
    /// `examples: [MigrationExample]`): ``schemaOneExample()`` encoded, version 1, with its digest as the expected
    /// digest (``SchemaOneExample/migrationExample(_:experienceID:payload:seed:)``). Nil when the example or its
    /// encoding fails.
    ///
    /// Cost: as ``schemaOneExample()`` plus one encoding. Deterministic.
    public static func schemaOneMigrationExample() -> MigrationExample? {
        SchemaOneExample.migrationExample(Self.self, experienceID: exampleExperienceID, payload: schemaOnePayload,
                                          seed: schemaOneExampleSeed)
    }
}
