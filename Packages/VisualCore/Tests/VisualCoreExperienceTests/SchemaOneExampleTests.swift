// SchemaOneExampleTests — feature R03-G04-10 T-R03G0410-002 (agent A) (research R2 L1; contract
// specs/r03-g04-10-implementation-lock-and-device-read/contracts/api.md): the shared schema-1 example of a core whose
// save moved from schema 1 to 2 restores to the digest of a fresh preparation, equals the example built by the path
// the three round-three games wrote by hand (JSON → migrate → sorted keys → restore → digest with the id as domain),
// passes the registry's migration check, and is nil for a malformed id, a payload that is no JSON object or a chain
// without the step 1 → 2. Seed 0, no clock.
import Foundation
import Testing
import VisualCoreExperience
import VisualCorePersistence

/// A core of schema 2 whose schema-1 payload lacks the label: the step 1 → 2 adds `"label": "fresh"`.
private struct LedgerCore: ExperienceCore, Codable, Equatable {
    var count = 0
    var label = "fresh"

    static var migrations: MigrationChain {
        MigrationChain(currentVersion: 2, steps: [1: { old in
            var new: [String: Any] = old
            new["label"] = "fresh"
            return new
        }])
    }
    static var controls: [ExperienceControl] { [] }
    static func prepare(seed: UInt64) async throws -> LedgerCore { LedgerCore() }
    mutating func update(step: Int) {}
    mutating func apply(_ action: ExperienceAction) -> ActionResult { .rejected(.unknownControl(action.control)) }
    mutating func reset() { self = LedgerCore() }
    func writeDigest(into builder: inout DigestBuilder) throws(DigestError) {
        builder.add(count)
        builder.add(label)
    }
}

/// The same core with a chain that misses the step 1 → 2.
private struct StepLessCore: ExperienceCore, Codable, Equatable {
    var count = 0
    var label = "fresh"
    static var migrations: MigrationChain { MigrationChain(currentVersion: 2) }
    static var controls: [ExperienceControl] { [] }
    static func prepare(seed: UInt64) async throws -> StepLessCore { StepLessCore() }
    mutating func update(step: Int) {}
    mutating func apply(_ action: ExperienceAction) -> ActionResult { .rejected(.unknownControl(action.control)) }
    mutating func reset() { self = StepLessCore() }
    func writeDigest(into builder: inout DigestBuilder) throws(DigestError) { builder.add(count) }
}

@Suite struct SchemaOneExampleTests {
    private static let experienceID = "r03-g99.schema-test"
    private static let payload = Data(#"{"count":0}"#.utf8)

    /// The example built exactly as the three games' `*SchemaExample.swift` files build it.
    private static func handWritten(id: ExperienceID) -> MigrationExample? {
        guard let object = (try? JSONSerialization.jsonObject(with: payload)) as? [String: Any],
              let upgraded = try? LedgerCore.migrations.migrate(object, from: 1),
              JSONSerialization.isValidJSONObject(upgraded),
              let migrated = try? JSONSerialization.data(withJSONObject: upgraded, options: [.sortedKeys]),
              let restored = try? LedgerCore.restore(payload: migrated, seed: 0) else { return nil }
        var builder: DigestBuilder = DigestBuilder(domain: id.rawValue)
        guard (try? restored.writeDigest(into: &builder)) != nil else { return nil }
        let digest = builder.finish()
        guard let snapshot = try? ExperienceSnapshot(experience: id, schemaVersion: 1, seed: 0, stepIndex: 0,
                                                     digest: digest, payload: payload),
              let encoded = try? snapshot.encoded() else { return nil }
        return MigrationExample(version: 1, snapshot: encoded, expectedDigest: snapshot.digest.hex)
    }

    @Test func theExampleRestoresToTheFreshDigest() async throws {
        let id = try #require(ExperienceID(rawValue: Self.experienceID))
        let example = try #require(SchemaOneExample.migrationExample(LedgerCore.self, experienceID: Self.experienceID,
                                                                     payload: Self.payload, seed: 0))
        #expect(example.version == 1)
        var fresh = DigestBuilder(domain: id.rawValue)
        try LedgerCore().writeDigest(into: &fresh)
        #expect(example.expectedDigest == fresh.finish().hex)
        let snapshot = try ExperienceSnapshot(data: example.snapshot)
        #expect(snapshot.schemaVersion == 1)
        #expect(snapshot.seed == 0)
        #expect(snapshot.stepIndex == 0)
        #expect(snapshot.experience == id)
        let problems = await SnapshotMigrationCheck.problems(for: LedgerCore.self, id: id, examples: [example])
        #expect(problems.isEmpty)
    }

    @Test func theExampleEqualsTheGamesHandWrittenPath() throws {
        let id = try #require(ExperienceID(rawValue: Self.experienceID))
        let shared = SchemaOneExample.migrationExample(LedgerCore.self, experienceID: Self.experienceID,
                                                       payload: Self.payload, seed: 0)
        #expect(shared != nil)
        #expect(shared == Self.handWritten(id: id))
        let snapshot = SchemaOneExample.snapshot(LedgerCore.self, experienceID: Self.experienceID,
                                                 payload: Self.payload, seed: 0)
        #expect(snapshot?.digest == SchemaOneExample.restoredDigest(LedgerCore.self, id: id, payload: Self.payload,
                                                                    seed: 0))
    }

    @Test func aMalformedIdABadPayloadOrAMissingStepGivesNil() {
        #expect(SchemaOneExample.migrationExample(LedgerCore.self, experienceID: "Not An Id", payload: Self.payload,
                                                  seed: 0) == nil)
        #expect(SchemaOneExample.migrationExample(LedgerCore.self, experienceID: Self.experienceID,
                                                  payload: Data("[1]".utf8), seed: 0) == nil)
        #expect(SchemaOneExample.migrationExample(LedgerCore.self, experienceID: Self.experienceID,
                                                  payload: Data(#"{"count":"x"}"#.utf8), seed: 0) == nil)
        #expect(SchemaOneExample.migrationExample(StepLessCore.self, experienceID: Self.experienceID,
                                                  payload: Self.payload, seed: 0) == nil)
    }
}
