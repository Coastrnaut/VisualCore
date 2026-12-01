// EntitlementFixtureTests — feature 194 (UA-F08) T-U08-017 (FR-U08-015, FR-U08-016). The test-only entitlement
// fixture: which fake the launch arguments and the scenario environment choose, and that a plain launch outside the
// unit-test host gets the platform store.
#if DEBUG
import Foundation
import VisualCoreExperience
import VisualCoreStore
import XCTest
@testable import VisualCoreApp

@MainActor
final class EntitlementFixtureTests: XCTestCase {
    func testAPlainLaunchUsesThePlatformStore() {
        XCTAssertNil(EntitlementFixture.fake(arguments: [], environment: [:]))
        XCTAssertTrue(StoreSelection.client(arguments: [], environment: [:]) is LiveStoreClient)
    }

    func testTheUnitTestHostGetsAFakeThatOwnsNothing() throws {
        let fake = try XCTUnwrap(EntitlementFixture.fake(arguments: [],
                                                         environment: ["XCTestConfigurationFilePath": "x"]))
        XCTAssertEqual(fake.entitlements, [])
    }

    func testTheEntitlementArgumentChoosesWhatTheFakeOwns() throws {
        let free = try XCTUnwrap(EntitlementFixture.fake(arguments: ["-uitestEntitlement", "free"], environment: [:]))
        XCTAssertEqual(free.entitlements, [])
        let premium = try XCTUnwrap(EntitlementFixture.fake(arguments: ["-uitestEntitlement", "premium"],
                                                            environment: [:]))
        XCTAssertEqual(premium.entitlements, [FakeStoreClient.transaction()])
        let scenario = try XCTUnwrap(EntitlementFixture.fake(arguments: [],
                                                             environment: ["VISUALCORE_AUTORUN_ENTITLEMENT": "premium"]))
        XCTAssertEqual(scenario.entitlements, [FakeStoreClient.transaction()])
    }

    func testTheOutcomeArgumentScriptsBuyAndRestore() throws {
        let cases: [(String, FakeStoreClient.PurchaseScript)] = [("success", .success), ("pending", .pending),
                                                                  ("cancel", .cancel), ("fail", .fail(.unknown)),
                                                                  ("hold", .hold)]
        for (value, script) in cases {
            let fake = try XCTUnwrap(EntitlementFixture.fake(arguments: ["-uitestPurchaseOutcome", value],
                                                             environment: [:]), value)
            XCTAssertEqual(fake.purchaseScript, script, value)
        }
        let restore = try XCTUnwrap(EntitlementFixture.fake(arguments: ["-uitestPurchaseOutcome", "restore"],
                                                            environment: [:]))
        XCTAssertEqual(restore.restorable, [FakeStoreClient.transaction()])
    }

    func testTheRevokedFixtureEndsInRevoked() async throws {
        let fake = try XCTUnwrap(EntitlementFixture.fake(arguments: ["-uitestEntitlement", "revoked"], environment: [:]))
        let controller = PurchaseController(client: fake)
        controller.start()
        for _ in 0..<150 where controller.state != .revoked { try? await Task.sleep(for: .milliseconds(20)) }
        XCTAssertEqual(controller.state, .revoked)
    }
}
#endif
