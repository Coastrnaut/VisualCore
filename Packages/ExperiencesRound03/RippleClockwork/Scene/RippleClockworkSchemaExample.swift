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
import Foundation
import RippleClockworkCore
import VisualCoreExperience
import VisualCorePersistence

extension RippleClockworkExperienceCore {
    /// The experience id the examples and the scenario manifest are written for: "r03-g02.ripple-clockwork".
    static let exampleExperienceID: String = "r03-g02.ripple-clockwork"

    /// The seed of the schema-1 example's envelope: 0, the opening seed (every seed prepares rc-001).
    public static let schemaOneExampleSeed: UInt64 = 0

    /// The schema-1 payload of the example: the canonical bytes of ``ClockProgress`` `fresh` (a first-time player's
    /// progress: nothing solved, no card seen, tutorial step 0, no last level). Cost: O(1). Deterministic.
    public static var schemaOnePayload: Data { ClockProgress.fresh.encoded() }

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

    /// The stored example of payload schema 1 (research R4): an `ExperienceSnapshot` of schema version 1 at step 0 with
    /// seed 0 whose payload is ``schemaOnePayload`` and whose digest is the one its restore through ``migrations`` and
    /// ``restore(payload:seed:)`` gives, equal to a fresh `prepare(seed: 0)`'s digest. Nil when the id, the migration,
    /// the restore or the envelope fails (never for the bundled catalog).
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
