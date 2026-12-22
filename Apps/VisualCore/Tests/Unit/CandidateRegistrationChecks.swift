// CandidateRegistrationChecks — feature R03-G09-10 T-R03G0910-015 (agent G) (research R2 D4; contract
// specs/r03-g09-10-implementation-lock-and-device-read/contracts/api.md, section "App test support"). The app unit
// checks every round-three game's `<Game>CandidateTests` repeated word for word (Harmonic Helix, Ripple Clockwork,
// Prism Symphony, Harmonic Archipelago, Color Alchemy Spires, Gradient Locksmith, Bessel Fountain, Phase Prism):
// the registration (once in `ExperienceRegistry.all` or the only candidate, opening seed 0, the core's controls,
// schema 2, the schema-1 example, the migration check), the scenario manifest (DEBUG builds), the bundled catalog
// without and with `-vcCandidates`, the premium refusal without the entitlement (by the session and by the model)
// and the opening with it. A game names itself once in a `Subject`; each of its test methods keeps its name and
// becomes one call here. The assertions and their messages are the eight files' own, word for word, with the
// `.candidate` / `.integrated` branches where the candidate-era and the integrated files differ (Phase Prism's
// candidate-era file, R03-G08-10, is the `.candidate` model). The app test target is the only place code using
// `@testable import VisualCoreApp` can be shared, so this is an app test file, not package API. Bounded waits only
// (2 s in 10 ms steps).
import Foundation
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreStore
import XCTest
@testable import VisualCoreApp

/// The shared app unit checks of a premium round-three game registered as a candidate or integrated: registration,
/// scenario manifest, catalog and entitlement (research R2 D4).
@MainActor
enum CandidateRegistrationChecks {
    /// Where the registry lists the game.
    enum State: Sendable {
        /// Only in `ExperienceRegistry.candidates`, unavailable in the bundled catalog (before its X gate).
        case candidate
        /// Once in `ExperienceRegistry.all`, available in the bundled catalog (since its X gate).
        case integrated
    }

    /// Which refusal without the entitlement a check proves.
    enum Refusal: Sendable {
        /// The session answers `.refused(.notEntitled)` and builds nothing.
        case session
        /// The model refuses silently when not chosen and shows the paywall when chosen; nothing opens.
        case model
    }

    /// The schema-1 example of the game's core, in the form its candidate test reads it.
    enum Example: Sendable {
        /// `schemaOneMigrationExample()`: version 1, an encoded snapshot and a 64-digit expected digest (seven games
        /// and Polar Waveglass).
        case migration(@Sendable () -> MigrationExample?)
        /// `schemaOneExample()`: an `ExperienceSnapshot` of schema 1 for the game's own id (Harmonic Helix).
        case snapshot(@Sendable () -> ExperienceSnapshot?)
    }

    /// One game as its candidate tests name it.
    struct Subject: Sendable {
        /// The catalog id, for example "r03-g08.phase-prism".
        let rawID: String
        /// The display name, in the messages ("Phase Prism is integrated").
        let displayName: String
        /// The game's X gate, in the messages ("available since X-R03-G08").
        let gateCode: String
        /// The core's action ids (`<Game>ExperienceCore.actionIDs`), compared with the registration's controls.
        let actionIDs: [String]
        /// The core's schema version (`<Game>ExperienceCore.schemaVersion`), checked to be 2.
        let schemaVersion: Int
        /// The level opening seed 0 opens, in the messages ("seed 0 opens certified level pp-001").
        let openingLevel: String
        /// The scenarios of the registration's manifest: 9 standard, `full-playthrough`, `hero`, 80 acceptance,
        /// 50 fault.
        let scenarioCount: Int
        /// Candidate or integrated.
        let state: State
        /// Whether the catalog check compares the available count with the bundled catalog's own flags (false for
        /// Harmonic Helix only, whose file has no such check).
        let checksCatalogFlags: Bool
        /// The schema-1 example of the core.
        let example: Example
        /// The digest of the core's fresh preparation at seed 0 with the id as domain, which a `.migration` example
        /// must carry as its expected digest; nil where the file does not check it (six of the eight games and
        /// Harmonic Helix's `.snapshot` example).
        let freshDigest: (@Sendable () async throws -> String)?
    }

    /// The schema every round-three core moved to from payload schema 1.
    private static let currentSchema = 2

    /// The fresh-digest closure of `core`: `prepare(seed: 0)` digested with `rawID` as domain, as Phase Prism's file
    /// computes it.
    nonisolated static func freshDigest<Core: ExperienceCore>(of core: Core.Type, rawID: String)
        -> @Sendable () async throws -> String {
        {
            let fresh = try await Core.prepare(seed: 0)
            var builder = DigestBuilder(domain: rawID)
            try fresh.writeDigest(into: &builder)
            return builder.finish().hex
        }
    }

    // MARK: Shared pieces

    /// The id of `subject`.
    private static func id(_ subject: Subject) throws -> ExperienceID {
        try XCTUnwrap(ExperienceID(rawValue: subject.rawID))
    }

    /// The bundled resource `name`.json.
    private static func bundled(_ name: String) throws -> Data {
        let message = "\(name).json missing"
        return try XCTUnwrap(AppEnvironment.bundled(name), message)
    }

    /// The registration of `subject`: the candidate's, or the integrated one in `all`.
    private static func registration(of subject: Subject) throws -> ExperienceRegistration {
        let id = try id(subject)
        switch subject.state {
        case .candidate:
            let message = "\(subject.displayName) is a candidate"
            return try XCTUnwrap(ExperienceRegistry.candidates.first { $0.id == id }, message)
        case .integrated:
            let message = "\(subject.displayName) is integrated"
            return try XCTUnwrap(ExperienceRegistry.all.first { $0.id == id }, message)
        }
    }

    /// The real catalog and registry on `storage`, with `arguments`, through the debug launch (the candidates of
    /// the registry by default), and with `store` as the store.
    private static func environment(_ storage: TestStorage, arguments: [String], store: FakeStoreClient) throws
        -> AppEnvironment {
        let base = storage.environment(catalog: try bundled("experiences"), categories: try bundled("categories"),
                                       registry: ExperienceRegistry.all, arguments: arguments)
        var environment = DebugLaunch.environment(base: base)
        environment.storeClient = store
        return environment
    }

    /// The catalog manifest of `environment`.
    private static func manifest(_ environment: AppEnvironment) throws -> CatalogManifest {
        let categories = try CategoryList(data: try XCTUnwrap(environment.categoriesData))
        return try CatalogManifest(data: try XCTUnwrap(environment.catalogData), categories: categories)
    }

    /// The entries of the bundled `experiences.json` whose `available` flag is true, read from the raw text.
    private static func flaggedAvailable() throws -> Int {
        let object = try JSONSerialization.jsonObject(with: try bundled("experiences"))
        let message = "entries"
        let entries = try XCTUnwrap((object as? [String: Any])?["experiences"] as? [[String: Any]], message)
        return entries.filter { ($0["available"] as? Bool) == true }.count
    }

    /// Waits, bounded (2 s in 10 ms steps), until `condition` holds.
    private static func waitUntil(_ condition: () -> Bool) async {
        for _ in 0..<200 where !condition() { try? await Task.sleep(for: .milliseconds(10)) }
    }

    // MARK: Registration

    /// `.integrated`: once in `all` and no longer a candidate; `.candidate`: the only candidate and outside `all`.
    /// Then opening seed 0, the core's controls, schema 2, the schema-1 example (with the fresh digest where the
    /// subject names it) and a migration check that reports nothing.
    static func registration(_ subject: Subject, in test: XCTestCase) async throws {
        let id = try id(subject)
        switch subject.state {
        case .candidate:
            let only = "the only candidate"
            XCTAssertEqual(ExperienceRegistry.candidates.map(\.id), [id], only)
            let outside = "not integrated before \(subject.gateCode)"
            XCTAssertFalse(ExperienceRegistry.all.map(\.id).contains(id), outside)
        case .integrated:
            let once = "listed once"
            XCTAssertEqual(ExperienceRegistry.all.filter { $0.id == id }.count, 1, once)
            let notCandidate = "no longer a candidate"
            XCTAssertFalse(ExperienceRegistry.candidates.map(\.id).contains(id), notCandidate)
        }
        let registration = try registration(of: subject)
        let seed = "seed 0 opens certified level \(subject.openingLevel)"
        XCTAssertEqual(registration.openingSeed, 0, seed)
        XCTAssertEqual(registration.controls.map(\.id), subject.actionIDs)
        XCTAssertEqual(subject.schemaVersion, currentSchema)
        let exampleMessage = "the schema-1 example"
        switch subject.example {
        case .migration(let make):
            let example = try XCTUnwrap(make(), exampleMessage)
            XCTAssertEqual(example.version, 1)
            let encoded = "an encoded snapshot"
            XCTAssertFalse(example.snapshot.isEmpty, encoded)
            let digits = "a 64-digit digest"
            XCTAssertEqual(example.expectedDigest.count, 64, digits)
            if let freshDigest = subject.freshDigest {
                let fresh = try await freshDigest()
                let restores = "the example restores to the fresh digest"
                XCTAssertEqual(example.expectedDigest, fresh, restores)
            }
        case .snapshot(let make):
            let example = try XCTUnwrap(make(), exampleMessage)
            XCTAssertEqual(example.schemaVersion, 1)
            XCTAssertEqual(example.experience, id)
        }
        let problems = await registration.migrationProblems()
        let migration = "every earlier schema has an example that restores to its digest"
        XCTAssertEqual(problems, [], migration)
    }

    #if DEBUG
    /// The registration carries its scenario manifest (the subject's count of valid scenarios for its own id, a
    /// round-three game), so the verification runner can open it; it is one of the runner's targets.
    static func scenarioManifest(_ subject: Subject, in test: XCTestCase) throws {
        let id = try id(subject)
        let registration = try registration(of: subject)
        let present = "a scenario manifest"
        let manifest = try XCTUnwrap(registration.scenarioManifest, present)
        XCTAssertEqual(manifest.experience, id)
        XCTAssertEqual(manifest.kind, .game)
        XCTAssertEqual(manifest.round, 3)
        XCTAssertEqual(manifest.scenarios.count, subject.scenarioCount)
        let unique = "unique names"
        XCTAssertEqual(Set(manifest.scenarios.map(\.name)).count, subject.scenarioCount, unique)
        XCTAssertEqual(ScenarioManifestValidator.problems(manifest, controls: registration.controls,
                                                          content: ContentRequirement()), [])
        let target = "a runner target"
        XCTAssertNotNil(ScenarioLaunch.targets(only: id)[id], target)
    }
    #endif

    // MARK: Catalog

    /// Without `-vcCandidates` (`candidatesArgument` false): a premium catalog id; every integrated experience is
    /// available (the catalog's own flags say so where the subject checks them), the subject among them when
    /// integrated and absent as a candidate; the registry is `all` and the launcher shows a tile exactly when
    /// integrated. With `-vcCandidates`: the subject is available, the candidates count on top of `all`, they are
    /// registered after `all`, the catalog matches the registry and the launcher shows the tile.
    static func catalog(_ subject: Subject, candidatesArgument: Bool, in test: XCTestCase) throws {
        let id = try id(subject)
        let storage = try TestStorage(test)
        let arguments = candidatesArgument ? [DebugLaunch.candidatesArgument] : []
        let environment = try environment(storage, arguments: arguments, store: FakeStoreClient())
        let manifest = try manifest(environment)
        let available = ExperienceRegistry.all.count
        if candidatesArgument {
            let availableWith = "available with -vcCandidates"
            XCTAssertTrue(manifest.available.contains { $0.id == id }, availableWith)
            XCTAssertEqual(manifest.available.count, available + ExperienceRegistry.candidates.count)
            XCTAssertEqual(environment.registry.map(\.id),
                           ExperienceRegistry.all.map(\.id) + ExperienceRegistry.candidates.map(\.id))
            XCTAssertTrue(manifest.registryReport(registered: environment.registry.map(\.id)).isMatch)
            let model = AppModel(environment: environment)
            let tile = "a tile with -vcCandidates"
            XCTAssertTrue(model.shown.contains { $0.id == id }, tile)
            return
        }
        let catalogID = "a catalog id"
        XCTAssertTrue(manifest.experiences.contains { $0.id == id }, catalogID)
        XCTAssertEqual(manifest.experiences.first { $0.id == id }?.tier, .premium)
        XCTAssertEqual(manifest.available.count, available)
        if subject.checksCatalogFlags {
            let flags = "the catalog's own available flags"
            XCTAssertEqual(manifest.available.count, try flaggedAvailable(), flags)
        }
        switch subject.state {
        case .candidate:
            let unavailable = "unavailable before \(subject.gateCode)"
            XCTAssertFalse(manifest.available.contains { $0.id == id }, unavailable)
        case .integrated:
            let since = "available since \(subject.gateCode)"
            XCTAssertTrue(manifest.available.contains { $0.id == id }, since)
        }
        XCTAssertEqual(environment.registry.map(\.id), ExperienceRegistry.all.map(\.id))
        let model = AppModel(environment: environment)
        switch subject.state {
        case .candidate:
            let noTile = "no tile"
            XCTAssertFalse(model.shown.contains { $0.id == id }, noTile)
        case .integrated:
            let tile = "a tile"
            XCTAssertTrue(model.shown.contains { $0.id == id }, tile)
        }
        XCTAssertEqual(model.shown.count, available)
    }

    // MARK: Entitlement

    /// `.session`: the session refuses the premium open without the entitlement before anything is built
    /// (`.refused(.notEntitled)`, as `ScenarioLaunch.purchase` checks for `locked-without-entitlement`). `.model`:
    /// with `-vcCandidates` and a store that owns nothing, the launch argument's open (not chosen) is refused
    /// silently and choosing the subject shows the paywall; nothing opens.
    static func refusedWithoutEntitlement(_ subject: Subject, by refusal: Refusal, in test: XCTestCase) async throws {
        switch refusal {
        case .session: try await sessionRefuses(subject, in: test)
        case .model: try await modelRefuses(subject, in: test)
        }
    }

    /// The session's refusal (see ``refusedWithoutEntitlement(_:by:in:)``).
    private static func sessionRefuses(_ subject: Subject, in test: XCTestCase) async throws {
        let id = try id(subject)
        let registration = try registration(of: subject)
        let storage = try TestStorage(test)
        let launch = storage.launch(id)
        var built = 0
        let request = ExperienceOpenRequest(id: id, seed: registration.openingSeed ?? 0, tier: .premium,
                                            entitled: false) {
            built += 1
            return registration.make(launch)
        }
        let session = ExperienceSession()
        let result = await session.open(request)
        session.close()
        XCTAssertEqual(result, .refused(.notEntitled))
        let nothing = "nothing is built without the entitlement"
        XCTAssertEqual(built, 0, nothing)
    }

    /// The model's refusal (see ``refusedWithoutEntitlement(_:by:in:)``).
    private static func modelRefuses(_ subject: Subject, in test: XCTestCase) async throws {
        let id = try id(subject)
        let storage = try TestStorage(test)
        let store = FakeStoreClient()
        let model = AppModel(environment: try environment(storage, arguments: [DebugLaunch.candidatesArgument],
                                                          store: store))
        model.startStore()
        await waitUntil { model.purchases.state == .free }
        XCTAssertEqual(model.purchases.state, .free)
        let silent = await model.open(id, chosen: false)
        XCTAssertFalse(silent)
        let noPaywall = "the launch argument's open shows no paywall"
        XCTAssertFalse(model.paywallShown, noPaywall)
        let chosen = await model.open(id)
        XCTAssertFalse(chosen)
        let paywall = "choosing it shows the paywall"
        XCTAssertTrue(model.paywallShown, paywall)
        let nothing = "nothing opened"
        XCTAssertNil(model.session.experience, nothing)
        XCTAssertEqual(model.route, .catalog)
    }

    /// With `-vcCandidates` and the premium entitlement the subject opens in the session and closes again.
    static func opensWithEntitlement(_ subject: Subject, in test: XCTestCase) async throws {
        let id = try id(subject)
        let storage = try TestStorage(test)
        let store = FakeStoreClient(entitlements: [FakeStoreClient.transaction()])
        let model = AppModel(environment: try environment(storage, arguments: [DebugLaunch.candidatesArgument],
                                                          store: store))
        model.startStore()
        await waitUntil { model.purchases.state.unlocksPremium }
        XCTAssertTrue(model.purchases.state.unlocksPremium)
        let opened = await model.open(id)
        XCTAssertTrue(opened)
        XCTAssertFalse(model.paywallShown)
        XCTAssertEqual(model.route, .experience(id))
        XCTAssertNotNil(model.session.experience)
        model.closeExperience()
        XCTAssertNil(model.session.experience)
        XCTAssertEqual(model.route, .catalog)
    }
}
