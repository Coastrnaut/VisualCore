// StarlightSurveyorsSchemaExamples — feature 549 (R02-G25-09) T-R02G2509-002 (FR-R02G2509-003, SC-R02G2509-002;
// clarification "Which earlier-schema examples are stored"; contracts/api.md; data-model.md). Starlight Surveyors'
// snapshot is schema 3 (feature 547), so the app registry's migration check stores one example of each earlier
// schema, built as Crystal Quarry's are (`CrystalQuarrySchemaExamples.swift`, feature 539): a payload of that schema
// in an envelope of that schema at step 0 with seed 3_549, and the digest its restore through the migration chain
// (1 → 2, feature 545, `migratedToSchemaTwo`; 2 → 3, feature 547, `migratedToSchemaThree`) gives.
//   schema 1: `{level: 1, records}` — a fresh play of certified level 1 with one accepted action outside the
//             certified plan: a turn of gimbal x down (`turn (x, −1)`, `gimbal.turn [0, −1]`), which the kernel
//             accepts because x is turnable on level 1; x wraps modulo 72 (47 → 46 steps) and 1 of 9 actions is
//             spent. A turn never ends the level, so the play is still playing: not committed, not won;
//   schema 2: `{level: 1, mode: {mode: campaign}, progress: {frontier: 2, solved: [level 1 with 4 actions spent, one
//             above its certified length of 3 (`StarlightSurveyorsProgress.certifiedLength(solution.moves)`: the
//             certified plan's turns and zooms, locks excluded), with its 2 stars]}, records: <a fresh play's>,
//             tutorial: done}` — a won level written before traces existed (restored unverified, without a trace;
//             feature 547's reconciliation keeps such results). A fresh play already holds its begin and
//             tutorial-dismissal records, so those are its records.
// Nothing here reads a clock or a random source.
import Foundation
import VisualCoreExperience

extension StarlightSurveyorsExperienceCore {
    /// The action of the schema-1 example: a turn of gimbal x down (`gimbal.turn [0, −1]`), which spends one action.
    static let schemaOneExampleAction: StarlightSurveyorsAction = .turn(.x, .down)

    /// The x angle in steps the schema-1 example's turn reaches on certified level 1: 46 (from the start's 47).
    static let schemaOneExampleX: Int = 46

    /// The payload of the stored example of schema `version` (1 or 2; see the file header); nil for any other version,
    /// when certified level 1 cannot be generated, when the turn is the certified first move, when the kernel refuses
    /// the schema-1 turn or when it does not land on x 46 with one action spent and the play still playing.
    public static func schemaExamplePayload(version: Int) -> [String: Any]? {
        switch version {
        case 1:
            guard let certified = try? generated(number: 1),
                  certified.solution.moves.first != StarlightSurveyorsMove.turn(.x, .down),
                  var play = try? freshPlay(of: certified.level) else { return nil }
            do throws(StarlightSurveyorsError) {
                try play.apply(schemaOneExampleAction, expecting: play.fingerprint)
            } catch {
                return nil
            }
            guard play.stage == .playing, play.pose.x == schemaOneExampleX, play.actionsSpent == 1,
                  let records = schemaExampleJSON(play.records) else { return nil }
            return ["level": 1, "records": records]
        case 2:
            guard let certified = try? generated(number: 1),
                  let mode = schemaExampleJSON(StarlightSurveyorsMode.campaign),
                  let tutorial = schemaExampleJSON(StarlightSurveyorsTutorialStep.done) else { return nil }
            guard let fresh = try? freshPlay(of: certified.level),
                  let records = schemaExampleJSON(fresh.records) else { return nil }
            let certifiedLength: Int = StarlightSurveyorsProgress.certifiedLength(certified.solution.moves)
            let actionsSpent: Int = certifiedLength + 1
            let stars: Int = StarlightSurveyorsProgress.stars(actionsSpent: actionsSpent, certified: certifiedLength)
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
    public static func schemaExample(version: Int, seed: UInt64 = 3_549) -> MigrationExample? {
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

    /// The stored schema-1 example; registered since schema 3 (feature 549).
    public static func schemaOneExample(seed: UInt64 = 3_549) -> MigrationExample? {
        schemaExample(version: 1, seed: seed)
    }

    /// The stored schema-2 example; registered since schema 3 (feature 549).
    public static func schemaTwoExample(seed: UInt64 = 3_549) -> MigrationExample? {
        schemaExample(version: 2, seed: seed)
    }

    /// `value` encoded with sorted keys and read back as a JSON object (array, dictionary or string).
    static func schemaExampleJSON<T: Encodable>(_ value: T) -> Any? {
        guard let data = try? payloadEncoder().encode(value) else { return nil }
        return try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
    }
}
