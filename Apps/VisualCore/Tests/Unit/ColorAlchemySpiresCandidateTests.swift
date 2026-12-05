// ColorAlchemySpiresCandidateTests — feature R03-G05-10 T-R03G0510-016 (agent K) (US1; FR-R03G0510-001, 003, 011).
// Color Alchemy Spires (R03-G05) is a candidate of the one app, not an integrated experience: it is the only entry of
// `ExperienceRegistry.candidates` (empty since X-R03-G04 moved Harmonic Archipelago to `all`), with its scenario
// manifest (141 scenarios: 9 standard, `full-playthrough`, `hero`, 80 acceptance, 50 fault), its schema-1 snapshot
// example (`ColorAlchemySpiresExperienceCore.schemaOneMigrationExample()`; the migration check finds nothing missing
// for the schema-2 core) and opening seed 0 (cas-001), and never in `ExperienceRegistry.all`. The bundled catalog
// keeps it unavailable, so without `-vcCandidates` the available count is the catalog's own (54 since X-R03-G04:
// A01–A25, R02-G01 … R02-G25 and R03-G01 … R03-G04) and Color Alchemy Spires is not one of them. With
// `-vcCandidates` it becomes available and registered after `all`; as a premium experience it is then refused without
// the entitlement (the paywall when chosen, nothing built; the session itself answers `.refused(.notEntitled)` as the
// purchase scenario `locked-without-entitlement` expects) and opens with it.
// Modelled on `HarmonicArchipelagoCandidateTests` as written at R03-G04-10 (T-R03G0410-016), `AppModelTests`,
// `EntitlementGateTests` and `ScenarioLaunch.purchase`. Bounded waits only (2 s in 10 ms steps).
import Foundation
import ColorAlchemySpiresScene
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreStore
import XCTest
@testable import VisualCoreApp

/// The app unit tests of Color Alchemy Spires as the premium candidate: registration, catalog and entitlement.
@MainActor
final class ColorAlchemySpiresCandidateTests: XCTestCase {
    /// The catalog id of Color Alchemy Spires.
    private static let rawID = "r03-g05.color-alchemy-spires"
    /// The available experiences of the bundled catalog before X-R03-G05 (since X-R03-G04): A01–A25,
    /// R02-G01 … R02-G25 and R03-G01 … R03-G04. The catalog test below also derives it from the catalog's own flags.
    private static let availableBeforeX = 54
    /// The scenarios of the candidate's manifest: 9 standard, `full-playthrough`, `hero`, 80 acceptance, 50 fault.
    private static let scenarioCount = 141

    private func id() throws -> ExperienceID { try XCTUnwrap(ExperienceID(rawValue: Self.rawID)) }

    private func bundled(_ name: String) throws -> Data {
        try XCTUnwrap(AppEnvironment.bundled(name), "\(name).json missing")
    }

    /// The candidate's registration.
    private func candidate() throws -> ExperienceRegistration {
        let id = try id()
        return try XCTUnwrap(ExperienceRegistry.candidates.first { $0.id == id },
                             "Color Alchemy Spires is a candidate")
    }

    /// The real catalog and registry on `storage`, with `arguments`, through the debug launch (the candidates of
    /// the registry by default), and with `store` as the store.
    private func environment(_ storage: TestStorage, arguments: [String], store: FakeStoreClient) throws
        -> AppEnvironment {
        let base = storage.environment(catalog: try bundled("experiences"), categories: try bundled("categories"),
                                       registry: ExperienceRegistry.all, arguments: arguments)
        var environment = DebugLaunch.environment(base: base)
        environment.storeClient = store
        return environment
    }

    /// The catalog manifest of `environment`.
    private func manifest(_ environment: AppEnvironment) throws -> CatalogManifest {
        let categories = try CategoryList(data: try XCTUnwrap(environment.categoriesData))
        return try CatalogManifest(data: try XCTUnwrap(environment.catalogData), categories: categories)
    }

    /// The entries of the bundled `experiences.json` whose `available` flag is true, read from the raw text.
    private func flaggedAvailable() throws -> Int {
        let object = try JSONSerialization.jsonObject(with: try bundled("experiences"))
        let entries = try XCTUnwrap((object as? [String: Any])?["experiences"] as? [[String: Any]], "entries")
        return entries.filter { ($0["available"] as? Bool) == true }.count
    }

    /// Waits, bounded (2 s in 10 ms steps), until `condition` holds.
    private func waitUntil(_ condition: () -> Bool) async {
        for _ in 0..<200 where !condition() { try? await Task.sleep(for: .milliseconds(10)) }
    }

    // MARK: Registration

    /// FR-R03G0510-003: the only candidate, once, outside `all`, with opening seed 0, the core's controls and a
    /// schema-1 example (the migration check reports nothing missing for the earlier schema 1 of the schema-2 core).
    func testColorAlchemySpiresIsTheOnlyCandidateWithItsExampleAndOutsideAll() async throws {
        let id = try id()
        XCTAssertEqual(ExperienceRegistry.candidates.map(\.id), [id], "the only candidate")
        XCTAssertFalse(ExperienceRegistry.all.map(\.id).contains(id), "not integrated before X-R03-G05")
        let registration = try candidate()
        XCTAssertEqual(registration.openingSeed, 0, "seed 0 opens certified level cas-001")
        XCTAssertEqual(registration.controls.map(\.id), ColorAlchemySpiresExperienceCore.actionIDs)
        XCTAssertEqual(ColorAlchemySpiresExperienceCore.schemaVersion, 2)
        let example = try XCTUnwrap(ColorAlchemySpiresExperienceCore.schemaOneMigrationExample(),
                                    "the schema-1 example")
        XCTAssertEqual(example.version, 1)
        XCTAssertFalse(example.snapshot.isEmpty, "an encoded snapshot")
        XCTAssertEqual(example.expectedDigest.count, 64, "a 64-digit digest")
        let problems = await registration.migrationProblems()
        XCTAssertEqual(problems, [], "every earlier schema has an example that restores to its digest")
    }

    #if DEBUG
    /// The candidate carries its scenario manifest (141 valid scenarios for its own id, a round-three game), so the
    /// verification runner can open it; it is one of the runner's targets.
    func testTheCandidateCarriesAValidScenarioManifest() throws {
        let id = try id()
        let registration = try candidate()
        let manifest = try XCTUnwrap(registration.scenarioManifest, "a scenario manifest")
        XCTAssertEqual(manifest.experience, id)
        XCTAssertEqual(manifest.kind, .game)
        XCTAssertEqual(manifest.round, 3)
        XCTAssertEqual(manifest.scenarios.count, Self.scenarioCount)
        XCTAssertEqual(Set(manifest.scenarios.map(\.name)).count, Self.scenarioCount, "unique names")
        XCTAssertEqual(ScenarioManifestValidator.problems(manifest, controls: registration.controls,
                                                          content: ContentRequirement()), [])
        XCTAssertNotNil(ScenarioLaunch.targets(only: id)[id], "a runner target")
    }
    #endif

    // MARK: Catalog

    /// The bundled catalog keeps Color Alchemy Spires unavailable; without `-vcCandidates` the available count is the
    /// catalog's (54, as its own flags say), the registry is `all` and the launcher shows no Color Alchemy Spires
    /// tile.
    func testWithoutTheCandidatesArgumentTheAvailableCountIsUnchangedAndColorAlchemySpiresIsAbsent() throws {
        let id = try id()
        let storage = try TestStorage(self)
        let environment = try environment(storage, arguments: [], store: FakeStoreClient())
        let manifest = try manifest(environment)
        XCTAssertTrue(manifest.experiences.contains { $0.id == id }, "a catalog id")
        XCTAssertEqual(manifest.experiences.first { $0.id == id }?.tier, .premium)
        XCTAssertEqual(manifest.available.count, Self.availableBeforeX)
        XCTAssertEqual(manifest.available.count, try flaggedAvailable(), "the catalog's own available flags")
        XCTAssertFalse(manifest.available.contains { $0.id == id }, "unavailable before X-R03-G05")
        XCTAssertEqual(environment.registry.map(\.id), ExperienceRegistry.all.map(\.id))
        let model = AppModel(environment: environment)
        XCTAssertFalse(model.shown.contains { $0.id == id }, "no tile")
        XCTAssertEqual(model.shown.count, Self.availableBeforeX)
    }

    /// With `-vcCandidates` the entry becomes available and the candidate is registered after `all`.
    func testTheCandidatesArgumentMakesColorAlchemySpiresAvailableAndRegistered() throws {
        let id = try id()
        let storage = try TestStorage(self)
        let environment = try environment(storage, arguments: [DebugLaunch.candidatesArgument],
                                          store: FakeStoreClient())
        let manifest = try manifest(environment)
        XCTAssertTrue(manifest.available.contains { $0.id == id }, "available with -vcCandidates")
        XCTAssertEqual(manifest.available.count, Self.availableBeforeX + ExperienceRegistry.candidates.count)
        XCTAssertEqual(environment.registry.map(\.id),
                       ExperienceRegistry.all.map(\.id) + ExperienceRegistry.candidates.map(\.id))
        XCTAssertTrue(manifest.registryReport(registered: environment.registry.map(\.id)).isMatch)
        let model = AppModel(environment: environment)
        XCTAssertTrue(model.shown.contains { $0.id == id }, "a tile with -vcCandidates")
    }

    // MARK: Entitlement

    /// FR-R03G0510-011: the session refuses the premium open without the entitlement before anything is built
    /// (`.refused(.notEntitled)`, as `ScenarioLaunch.purchase` checks for `locked-without-entitlement`).
    func testTheSessionRefusesColorAlchemySpiresWithoutTheEntitlementAndBuildsNothing() async throws {
        let id = try id()
        let registration = try candidate()
        let storage = try TestStorage(self)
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
        XCTAssertEqual(built, 0, "nothing is built without the entitlement")
    }

    /// With `-vcCandidates` and a store that owns nothing, choosing Color Alchemy Spires shows the paywall and opens
    /// nothing; the launch argument's open (not chosen) is refused silently.
    func testWithoutTheEntitlementTheModelRefusesColorAlchemySpires() async throws {
        let id = try id()
        let storage = try TestStorage(self)
        let store = FakeStoreClient()
        let model = AppModel(environment: try environment(storage, arguments: [DebugLaunch.candidatesArgument],
                                                          store: store))
        model.startStore()
        await waitUntil { model.purchases.state == .free }
        XCTAssertEqual(model.purchases.state, .free)
        let silent = await model.open(id, chosen: false)
        XCTAssertFalse(silent)
        XCTAssertFalse(model.paywallShown, "the launch argument's open shows no paywall")
        let chosen = await model.open(id)
        XCTAssertFalse(chosen)
        XCTAssertTrue(model.paywallShown, "choosing it shows the paywall")
        XCTAssertNil(model.session.experience, "nothing opened")
        XCTAssertEqual(model.route, .catalog)
    }

    /// With `-vcCandidates` and the premium entitlement Color Alchemy Spires opens in the session and closes again.
    func testWithTheEntitlementColorAlchemySpiresOpens() async throws {
        let id = try id()
        let storage = try TestStorage(self)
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
