// CrystalQuarrySchemaExamples — feature 539 (R02-G24-09) T-R02G2409-002 (FR-R02G2409-003, SC-R02G2409-002;
// clarification "Which earlier-schema examples are stored"; contracts/api.md; data-model.md). Crystal Quarry's
// snapshot is schema 3 (feature 537), so the app registry's migration check stores one example of each earlier
// schema, built as Erosion Painter's are (`ErosionPainterSchemaExamples.swift`, feature 529): a payload of that schema
// in an envelope of that schema at step 0 with seed 3_539, and the digest its restore through the migration chain
// (1 → 2, feature 535, `migratedToSchemaTwo`; 2 → 3, feature 537, `migratedToSchemaThree`) gives.
//   schema 1: `{level: 1, records}` — a play of certified level 1 with one accepted action other than the certified
//             split: a rotate (`plane.rotate`), which the kernel accepts because level 1's set holds three directions,
//             moving the selection from the level's first plane (vertical plane 2) to the first plane of the next
//             direction (rising plane 3). A rotate spends nothing and never ends the level, so the play is still
//             planning: not committed, not won;
//   schema 2: `{level: 1, mode: {mode: campaign}, progress: {frontier: 2, solved: [level 1 with 3 actions spent, one
//             above its certified count of 2 (the certified plan's split and lift; no select, no commit), with its 2
//             stars]}, records: <a fresh play's>, tutorial: done}` — a won level written before traces existed
//             (restored unverified, without a trace; feature 537's reconciliation keeps such results). A fresh play
//             already holds its begin and tutorial-dismissal records, so those are its records.
// Nothing here reads a clock or a random source.
import Foundation
import VisualCoreExperience

extension CrystalQuarryExperienceCore {
    /// The planning action of the schema-1 example: a rotate (`plane.rotate`), which moves level 1's selection from
    /// vertical plane 2 to rising plane 3 and spends nothing.
    static let schemaOneExampleAction: CrystalQuarryAction = .rotate

    /// The plane the schema-1 example's rotate selects on certified level 1: rising plane 3.
    static let schemaOneExamplePlane: CrystalQuarryPlane = CrystalQuarryPlane(direction: .rising, offset: 3)

    /// The payload of the stored example of schema `version` (1 or 2; see the file header); nil for any other version,
    /// when certified level 1 cannot be generated, when the kernel refuses the schema-1 rotate or when it does not land
    /// on rising plane 3 with the play still planning.
    public static func schemaExamplePayload(version: Int) -> [String: Any]? {
        switch version {
        case 1:
            guard let certified = try? generated(number: 1),
                  certified.solution.actions.first != schemaOneExampleAction,
                  var play = try? freshPlay(of: certified.level) else { return nil }
            do throws(CrystalQuarryError) {
                try play.apply(schemaOneExampleAction, expecting: play.fingerprint)
            } catch {
                return nil
            }
            guard play.stage == .playing, play.selected == schemaOneExamplePlane,
                  let records = schemaExampleJSON(play.records) else { return nil }
            return ["level": 1, "records": records]
        case 2:
            guard let certified = try? generated(number: 1),
                  let mode = schemaExampleJSON(CrystalQuarryMode.campaign),
                  let tutorial = schemaExampleJSON(CrystalQuarryTutorialStep.done) else { return nil }
            guard let fresh = try? freshPlay(of: certified.level),
                  let records = schemaExampleJSON(fresh.records) else { return nil }
            let certifiedCount: Int = certified.solution.moves.count
            let actionsSpent: Int = certifiedCount + 1
            let stars: Int = CrystalQuarryProgress.stars(actionsSpent: actionsSpent, certified: certifiedCount)
            let solved: [[String: Any]] = [["actionsSpent": actionsSpent, "level": 1, "stars": stars]]
            return ["level": 1, "mode": mode, "progress": ["frontier": 2, "solved": solved], "records": records,
                    "tutorial": tutorial]
        default:
            return nil
        }
    }

    /// The stored example of schema `version` for the registry's migration check: ``schemaExamplePayload(version:)`` in
    /// an envelope of that schema at step 0 with seed `seed`, and the digest its restore through ``migrations`` gives.
    /// Nil for another version, or if the encoding, the migration or the restore fails.
    public static func schemaExample(version: Int, seed: UInt64 = 3_539) -> MigrationExample? {
        guard let id = ExperienceID(rawValue: experienceID), let payload = schemaExamplePayload(version: version),
              let data = try? JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys]),
              let upgraded = try? migrations.migrate(payload, from: version),
              let migrated = try? JSONSerialization.data(withJSONObject: upgraded, options: [.sortedKeys]),
              let restored = try? restore(payload: migrated, seed: seed) else { return nil }
        var builder: DigestBuilder = DigestBuilder(domain: id.rawValue)
        guard (try? restored.writeDigest(into: &builder)) != nil else { return nil }
        let digest: StateDigest = builder.finish()
        guard let snapshot = try? ExperienceSnapshot(experience: id, schemaVersion: version, seed: seed, stepIndex: 0,
                                                     digest: digest, payload: data),
              let encoded = try? snapshot.encoded() else { return nil }
        return MigrationExample(version: version, snapshot: encoded, expectedDigest: digest.hex)
    }

    /// The stored schema-1 example; registered since schema 3 (feature 539).
    public static func schemaOneExample(seed: UInt64 = 3_539) -> MigrationExample? {
        schemaExample(version: 1, seed: seed)
    }

    /// The stored schema-2 example; registered since schema 3 (feature 539).
    public static func schemaTwoExample(seed: UInt64 = 3_539) -> MigrationExample? {
        schemaExample(version: 2, seed: seed)
    }

    /// `value` encoded with sorted keys and read back as a JSON object (array, dictionary or string).
    static func schemaExampleJSON<T: Encodable>(_ value: T) -> Any? {
        guard let data = try? payloadEncoder().encode(value) else { return nil }
        return try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
    }
}
