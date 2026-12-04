// HarmonicHelixCandidateTests — feature R03-G01-10 T-R03G0110-013 (agent G) (US1; FR-R03G0110-003, 011; research
// R1, R7), updated at X-R03-G01's follow-through (2026-12-03). Harmonic Helix (R03-G01) was a candidate from
// R03-G01-10 until X-R03-G01 and is now integrated: it is listed once in `ExperienceRegistry.all` with its scenario
// manifest (141 scenarios), its schema-1 snapshot example (the migration check finds nothing missing) and opening seed
// 0, and no longer in `ExperienceRegistry.candidates`; the bundled catalog makes it available, so every integrated
// experience (51 at X-R03-G01) is available without `-vcCandidates`. As a premium experience it is refused without
// the entitlement (the paywall when chosen, nothing built; the session itself answers `.refused(.notEntitled)` as the
// purchase scenario `locked-without-entitlement` expects) and opens with it.
// Modelled on `AppModelTests.testTheCandidatesArgumentMakesTheCandidatesAvailableAndRegistersThem`,
// `EntitlementGateTests` and `ScenarioLaunch.purchase`. Bounded waits only (2 s in 10 ms steps).
import Foundation
import HarmonicHelixScene
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreStore
import XCTest
@testable import VisualCoreApp

@MainActor
final class HarmonicHelixCandidateTests: XCTestCase {
    /// The catalog id of Harmonic Helix.
    private static let rawID = "r03-g01.harmonic-helix"
    /// The available experiences of the bundled catalog: every integrated one (51 at X-R03-G01, 52 at X-R03-G02,
    /// when this fixed count broke; `AppModelTests` pins the number).
    private static var available: Int { ExperienceRegistry.all.count }
    /// The scenarios of the candidate's manifest: 9 standard, `full-playthrough`, `hero`, 80 acceptance, 50 fault.
    private static let scenarioCount = 141

    private func id() throws -> ExperienceID { try XCTUnwrap(ExperienceID(rawValue: Self.rawID)) }

    private func bundled(_ name: String) throws -> Data {
        try XCTUnwrap(AppEnvironment.bundled(name), "\(name).json missing")
    }

    /// The integrated registration.
    private func candidate() throws -> ExperienceRegistration {
        let id = try id()
        return try XCTUnwrap(ExperienceRegistry.all.first { $0.id == id }, "Harmonic Helix is integrated")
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

    /// Waits, bounded (2 s in 10 ms steps), until `condition` holds.
    private func waitUntil(_ condition: () -> Bool) async {
        for _ in 0..<200 where !condition() { try? await Task.sleep(for: .milliseconds(10)) }
    }

    // MARK: Registration

    /// X-R03-G01: integrated, once in `all`, no longer a candidate, with opening seed 0, the core's 12 controls and a
    /// schema-1 example (the migration check reports nothing missing for the earlier schema 1 of the schema-2 core).
    func testHarmonicHelixIsIntegratedWithItsExampleAndNotACandidate() async throws {
        let id = try id()
        XCTAssertEqual(ExperienceRegistry.all.filter { $0.id == id }.count, 1, "listed once")
        XCTAssertFalse(ExperienceRegistry.candidates.map(\.id).contains(id), "no longer a candidate")
        let registration = try candidate()
        XCTAssertEqual(registration.openingSeed, 0, "seed 0 opens certified level hh-001")
        XCTAssertEqual(registration.controls.map(\.id), HarmonicHelixExperienceCore.actionIDs)
        XCTAssertEqual(HarmonicHelixExperienceCore.schemaVersion, 2)
        let example = try XCTUnwrap(HarmonicHelixExperienceCore.schemaOneExample(), "the schema-1 example")
        XCTAssertEqual(example.schemaVersion, 1)
        XCTAssertEqual(example.experience, id)
        let problems = await registration.migrationProblems()
        XCTAssertEqual(problems, [], "every earlier schema has an example that restores to its digest")
    }

    #if DEBUG
    /// The registration carries its scenario manifest (141 valid scenarios for its own id, a round-three game), so the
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

    /// X-R03-G01: the bundled catalog makes Harmonic Helix available; without `-vcCandidates` every integrated
    /// experience is available, the registry is `all` and the launcher shows the Harmonic Helix tile.
    func testWithoutTheCandidatesArgumentTheIntegratedAreAvailableWithHarmonicHelix() throws {
        let id = try id()
        let storage = try TestStorage(self)
        let environment = try environment(storage, arguments: [], store: FakeStoreClient())
        let manifest = try manifest(environment)
        XCTAssertTrue(manifest.experiences.contains { $0.id == id }, "a catalog id")
        XCTAssertEqual(manifest.experiences.first { $0.id == id }?.tier, .premium)
        XCTAssertEqual(manifest.available.count, Self.available)
        XCTAssertTrue(manifest.available.contains { $0.id == id }, "available since X-R03-G01")
        XCTAssertEqual(environment.registry.map(\.id), ExperienceRegistry.all.map(\.id))
        let model = AppModel(environment: environment)
        XCTAssertTrue(model.shown.contains { $0.id == id }, "a tile")
        XCTAssertEqual(model.shown.count, Self.available)
    }

    /// With `-vcCandidates` (no candidates left) Harmonic Helix stays available and registered once.
    func testTheCandidatesArgumentKeepsHarmonicHelixAvailableAndRegistered() throws {
        let id = try id()
        let storage = try TestStorage(self)
        let environment = try environment(storage, arguments: [DebugLaunch.candidatesArgument],
                                          store: FakeStoreClient())
        let manifest = try manifest(environment)
        XCTAssertTrue(manifest.available.contains { $0.id == id }, "available with -vcCandidates")
        XCTAssertEqual(manifest.available.count, Self.available + ExperienceRegistry.candidates.count)
        XCTAssertEqual(environment.registry.map(\.id),
                       ExperienceRegistry.all.map(\.id) + ExperienceRegistry.candidates.map(\.id))
        XCTAssertTrue(manifest.registryReport(registered: environment.registry.map(\.id)).isMatch)
        let model = AppModel(environment: environment)
        XCTAssertTrue(model.shown.contains { $0.id == id }, "a tile with -vcCandidates")
    }

    // MARK: Entitlement

    /// FR-R03G0110-011, research R7: the session refuses the premium open without the entitlement before anything is
    /// built (`.refused(.notEntitled)`, as `ScenarioLaunch.purchase` checks for `locked-without-entitlement`).
    func testTheSessionRefusesHarmonicHelixWithoutTheEntitlementAndBuildsNothing() async throws {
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

    /// With `-vcCandidates` and a store that owns nothing, choosing Harmonic Helix shows the paywall and opens
    /// nothing; the launch argument's open (not chosen) is refused silently.
    func testWithoutTheEntitlementTheModelRefusesHarmonicHelix() async throws {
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

    /// With `-vcCandidates` and the premium entitlement Harmonic Helix opens in the session and closes again.
    func testWithTheEntitlementHarmonicHelixOpens() async throws {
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
