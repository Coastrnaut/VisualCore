// SchemaOneExamplingTests — feature R03-G06-10 T-R03G0610-005 (agent D) (research R2 S4; analysis A3;
// FR-R03G0610-012; contract specs/r03-g06-10-implementation-lock-and-device-read/contracts/api.md): a core that names
// its experience id, schema-1 payload and seed gets the three functions the round-three games' `*SchemaExample.swift`
// files forwarded by hand, each equal to the shared `SchemaOneExample` call with those values; the migration example
// passes the registry's migration check and restores to the fresh digest; a malformed id gives nil examples while
// the restored digest (which takes the id as a value) is still written. Seed 0, no clock.
import Foundation
import Testing
import VisualCoreExperience
import VisualCorePersistence

/// A core of schema 2 whose schema-1 payload lacks the label: the step 1 → 2 adds `"label": "fresh"`.
private struct ExamplingCore: SchemaOneExampling, Codable, Equatable {
    var count = 0
    var label = "fresh"

    static let exampleExperienceID: String = "r03-g99.exampling-test"
    static let schemaOneExampleSeed: UInt64 = 0
    static var schemaOnePayload: Data { Data(#"{"count":0}"#.utf8) }

    static var migrations: MigrationChain {
        MigrationChain(currentVersion: 2, steps: [1: { old in
            var new: [String: Any] = old
            new["label"] = "fresh"
            return new
        }])
    }
    static var controls: [ExperienceControl] { [] }
    static func prepare(seed: UInt64) async throws -> ExamplingCore { ExamplingCore() }
    mutating func update(step: Int) {}
    mutating func apply(_ action: ExperienceAction) -> ActionResult { .rejected(.unknownControl(action.control)) }
    mutating func reset() { self = ExamplingCore() }
    func writeDigest(into builder: inout DigestBuilder) throws(DigestError) {
        builder.add(count)
        builder.add(label)
    }
}

/// The same core under a malformed experience id.
private struct MisnamedCore: SchemaOneExampling, Codable, Equatable {
    var count = 0
    static let exampleExperienceID: String = "Not An Id"
    static let schemaOneExampleSeed: UInt64 = 0
    static var schemaOnePayload: Data { Data(#"{"count":0}"#.utf8) }
    static var migrations: MigrationChain { MigrationChain(currentVersion: 1) }
    static var controls: [ExperienceControl] { [] }
    static func prepare(seed: UInt64) async throws -> MisnamedCore { MisnamedCore() }
    mutating func update(step: Int) {}
    mutating func apply(_ action: ExperienceAction) -> ActionResult { .rejected(.unknownControl(action.control)) }
    mutating func reset() { self = MisnamedCore() }
    func writeDigest(into builder: inout DigestBuilder) throws(DigestError) { builder.add(count) }
}

@Suite struct SchemaOneExamplingTests {
    @Test func theDefaultsEqualTheSharedCallsTheGamesForwarded() throws {
        let id = try #require(ExperienceID(rawValue: ExamplingCore.exampleExperienceID))
        let payload = ExamplingCore.schemaOnePayload
        let restored = ExamplingCore.schemaOneRestoredDigest(id: id)
        #expect(restored != nil)
        #expect(restored == SchemaOneExample.restoredDigest(ExamplingCore.self, id: id, payload: payload, seed: 0))
        let snapshot = ExamplingCore.schemaOneExample()
        #expect(snapshot != nil)
        #expect(snapshot == SchemaOneExample.snapshot(ExamplingCore.self,
                                                      experienceID: ExamplingCore.exampleExperienceID,
                                                      payload: payload, seed: 0))
        let example = ExamplingCore.schemaOneMigrationExample()
        #expect(example != nil)
        #expect(example == SchemaOneExample.migrationExample(ExamplingCore.self,
                                                             experienceID: ExamplingCore.exampleExperienceID,
                                                             payload: payload, seed: 0))
    }

    @Test func theMigrationExampleRestoresToTheFreshDigestAndPassesTheCheck() async throws {
        let id = try #require(ExperienceID(rawValue: ExamplingCore.exampleExperienceID))
        let example = try #require(ExamplingCore.schemaOneMigrationExample())
        #expect(example.version == 1)
        var fresh = DigestBuilder(domain: id.rawValue)
        try ExamplingCore().writeDigest(into: &fresh)
        #expect(example.expectedDigest == fresh.finish().hex)
        let snapshot = try #require(ExamplingCore.schemaOneExample())
        #expect(snapshot.schemaVersion == 1)
        #expect(snapshot.seed == 0)
        #expect(snapshot.stepIndex == 0)
        #expect(snapshot.experience == id)
        #expect(snapshot.digest == ExamplingCore.schemaOneRestoredDigest(id: id))
        let problems = await SnapshotMigrationCheck.problems(for: ExamplingCore.self, id: id, examples: [example])
        #expect(problems.isEmpty)
    }

    @Test func aMalformedIdGivesNoExample() throws {
        #expect(MisnamedCore.schemaOneExample() == nil)
        #expect(MisnamedCore.schemaOneMigrationExample() == nil)
        let other = try #require(ExperienceID(rawValue: "r03-g99.exampling-test"))
        #expect(MisnamedCore.schemaOneRestoredDigest(id: other) != nil)
    }
}
