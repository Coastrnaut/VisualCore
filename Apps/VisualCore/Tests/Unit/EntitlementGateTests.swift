// EntitlementGateTests — feature 194 (UA-F08) T-U08-006 (US1; FR-U08-006 to FR-U08-008, FR-U08-011, FR-U08-014;
// SC-U08-002, SC-U08-004, SC-U08-007). Gate 1 of the app model with the scripted fake store: a premium experience
// without the entitlement shows the paywall when chosen and is refused silently on a restored route and by the
// launch argument; with the entitlement it opens; a revocation closes it to the catalog; free experiences open with
// the store unavailable and never ask it; nothing asks the store before `startStore()`.
import Foundation
import VisualCoreExperience
import VisualCoreStore
import XCTest
@testable import VisualCoreApp

@MainActor
final class EntitlementGateTests: XCTestCase {
    private func fixtureModel(_ storage: TestStorage, store: FakeStoreClient,
                              arguments: [String] = []) -> AppModel {
        var environment = storage.environment(catalog: DebugLaunch.fixtureCatalogData,
                                              categories: DebugLaunch.fixtureCategoriesData,
                                              registry: DebugLaunch.fixtureRegistry, arguments: arguments)
        environment.storeClient = store
        return AppModel(environment: environment)
    }

    private func premiumID() throws -> ExperienceID { try XCTUnwrap(DebugLaunch.fixturePremiumID) }

    /// Waits, bounded (2 s in 10 ms steps), until `condition` holds.
    private func waitUntil(_ condition: () -> Bool) async {
        for _ in 0..<200 where !condition() { try? await Task.sleep(for: .milliseconds(10)) }
    }

    func testNothingAsksTheStoreBeforeStartStore() throws {
        let store = FakeStoreClient()
        let model = fixtureModel(try TestStorage(self), store: store)
        XCTAssertEqual(model.purchases.state, .unknown)
        XCTAssertEqual(store.callCount, 0, "building the model and the launcher makes no store call")
        _ = model.launcher
        XCTAssertEqual(store.callCount, 0)
    }

    func testAChosenPremiumExperienceWithoutEntitlementShowsThePaywallAndOpensNothing() async throws {
        let store = FakeStoreClient()
        let model = fixtureModel(try TestStorage(self), store: store)
        model.startStore()
        await waitUntil { model.purchases.state == .free }
        let opened = await model.open(try premiumID())
        XCTAssertFalse(opened)
        XCTAssertTrue(model.paywallShown)
        XCTAssertNil(model.session.experience)
        XCTAssertEqual(model.route, .catalog)
        model.dismissPaywall()
        XCTAssertFalse(model.paywallShown)
    }

    func testARestoredPremiumRouteWithoutEntitlementIsRefusedWithoutAPaywall() async throws {
        let storage = try TestStorage(self)
        let id = try premiumID()
        var preferences = ShellPreferences()
        preferences.lastRoute = .experience(id)
        preferences.welcomeSeen = true
        PreferencesStore(defaults: storage.defaults).save(preferences)
        let model = fixtureModel(storage, store: FakeStoreClient())
        model.startStore()
        await model.restoreRoute()
        XCTAssertNil(model.session.experience)
        XCTAssertFalse(model.paywallShown, "the paywall appears only when the player chooses a premium experience")
        XCTAssertEqual(model.route, .catalog)
    }

    func testThePremiumOpenArgumentWithoutEntitlementIsRefused() async throws {
        let id = try premiumID()
        let model = fixtureModel(try TestStorage(self), store: FakeStoreClient())
        model.startStore()
        await waitUntil { model.purchases.state == .free }
        let opened = await model.open(id, chosen: false)
        XCTAssertFalse(opened)
        XCTAssertFalse(model.paywallShown)
        XCTAssertNil(model.session.experience)
    }

    func testAPremiumExperienceOpensWithEntitlementAndARevocationClosesItToTheCatalog() async throws {
        let store = FakeStoreClient(entitlements: [FakeStoreClient.transaction()])
        let model = fixtureModel(try TestStorage(self), store: store)
        model.startStore()
        await waitUntil { model.purchases.state.unlocksPremium }
        let id = try premiumID()
        let opened = await model.open(id)
        XCTAssertTrue(opened)
        XCTAssertEqual(model.route, .experience(id))
        XCTAssertNotNil(model.session.experience)
        store.entitlements = []
        store.emit(FakeStoreClient.transaction(revoked: Date()))
        await waitUntil { model.route == .catalog }
        XCTAssertEqual(model.purchases.state, .revoked)
        XCTAssertEqual(model.route, .catalog, "a revocation closes the premium experience")
        XCTAssertNil(model.session.experience)
    }

    func testFreeExperiencesOpenWithTheStoreUnavailableAndNeverAskIt() async throws {
        let store = FakeStoreClient()
        store.available = false
        let model = fixtureModel(try TestStorage(self), store: store)
        let free = model.shown.filter { $0.tier == .free }.map(\.id)
        XCTAssertFalse(free.isEmpty)
        for id in free {
            let opened = await model.open(id)
            XCTAssertTrue(opened, "\(id)")
            model.closeExperience()
        }
        XCTAssertEqual(store.callCount, 0, "a free experience never asks the store")
    }

    /// SC-U08-004: every one of the 50 registered free experiences of the shipped registry opens with the store
    /// unavailable, and the store is asked 0 times.
    func testAllFiftyRegisteredFreeExperiencesOpenWithTheStoreUnavailable() async throws {
        let storage = try TestStorage(self)
        let store = FakeStoreClient()
        store.available = false
        var environment = storage.environment(catalog: AppEnvironment.bundled("experiences"),
                                              categories: AppEnvironment.bundled("categories"),
                                              registry: ExperienceRegistry.all)
        environment.storeClient = store
        let model = AppModel(environment: environment)
        let free = model.shown.filter { $0.tier == .free }.map(\.id)
        XCTAssertEqual(free.count, 50)
        for id in free {
            let opened = await model.open(id)
            XCTAssertTrue(opened, "\(id)")
            model.closeExperience()
        }
        XCTAssertEqual(store.callCount, 0)
    }
}
