// PurchaseStoreTests — feature 194 (UA-F08) T-U08-010 and T-U08-012 (US2, US3; FR-U08-001, FR-U08-002, FR-U08-005,
// FR-U08-009, FR-U08-012, FR-U08-013, FR-U08-015; SC-U08-001, SC-U08-003, SC-U08-005). The purchase flows against
// the platform store client in a local StoreKit test session: the bundled `Store.storekit` (one non-consumable),
// cleared transactions and no dialogs. No real purchase, Ask to Buy or sign-in is made. (The name is not
// `StoreTests`: that class tests the preferences store, feature 190.)
import Foundation
import StoreKit
import StoreKitTest
import VisualCoreExperience
import VisualCoreStore
import XCTest
@testable import VisualCoreApp

@MainActor
final class PurchaseStoreTests: XCTestCase {
    private var session: SKTestSession!

    override func setUp() async throws {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "Store", withExtension: "storekit"),
                                "the test bundle carries Store.storekit")
        session = try SKTestSession(contentsOf: url)
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
        session.askToBuyEnabled = false
    }

    override func tearDown() async throws {
        session?.clearTransactions()
        session = nil
    }

    /// Waits, bounded (3 s in 20 ms steps), until `condition` holds.
    private func waitUntil(_ condition: () -> Bool) async {
        for _ in 0..<150 where !condition() { try? await Task.sleep(for: .milliseconds(20)) }
    }

    /// A started controller on the platform store client, once its first answer arrived.
    private func startedController() async -> PurchaseController {
        let controller = PurchaseController(client: LiveStoreClient())
        controller.start()
        await waitUntil { controller.state != .unknown && controller.price != nil }
        return controller
    }

    func testTheConfigurationOffersExactlyTheOnePremiumProductAtItsPrice() async throws {
        let products = try await Product.products(for: [EntitlementPolicy.productID, "dev.visualcore.VisualCore.other"])
        XCTAssertEqual(products.map(\.id), [EntitlementPolicy.productID])
        let product = try XCTUnwrap(products.first)
        XCTAssertEqual(product.type, .nonConsumable)
        XCTAssertEqual(product.price, Decimal(string: "1.99"))
        let controller = await startedController()
        XCTAssertEqual(controller.state, .free)
        XCTAssertTrue(controller.price?.contains("1.99") == true, controller.price ?? "nil")
    }

    func testABuyUnlocksPremium() async throws {
        let controller = await startedController()
        await controller.buy()
        XCTAssertEqual(controller.state, .premium(.purchased))
        XCTAssertTrue(controller.state.unlocksPremium)
    }

    func testACancelledPurchaseUnlocksNothing() async throws {
        let controller = await startedController()
        try await session.setSimulatedError(.generic(.userCancelled), forAPI: .purchase)
        await controller.buy()
        XCTAssertEqual(controller.state, .cancelled)
        XCTAssertFalse(controller.state.unlocksPremium)
    }

    func testAPendingPurchaseUnlocksOnApprovalWithoutATap() async throws {
        session.askToBuyEnabled = true
        let controller = await startedController()
        await controller.buy()
        XCTAssertEqual(controller.state, .pending)
        let pending = try XCTUnwrap(session.allTransactions().first(where: \.pendingAskToBuyConfirmation))
        try session.approveAskToBuyTransaction(identifier: pending.identifier)
        await waitUntil { controller.state.unlocksPremium }
        XCTAssertEqual(controller.state, .premium(.purchased))
    }

    func testAFailedPurchaseNamesItsReason() async throws {
        let controller = await startedController()
        try await session.setSimulatedError(.purchase(.purchaseNotAllowed), forAPI: .purchase)
        await controller.buy()
        XCTAssertEqual(controller.state, .failed(.notAllowed))
    }

    func testAnUnverifiedTransactionNeverUnlocks() async throws {
        let controller = await startedController()
        try await session.setSimulatedError(.verification(.invalidSignature), forAPI: .verification)
        await controller.buy()
        XCTAssertFalse(controller.state.unlocksPremium, "\(controller.state)")
    }

    func testRestoreOnTheButtonFindsThePurchase() async throws {
        _ = try await session.buyProduct(identifier: EntitlementPolicy.productID)
        let controller = PurchaseController(client: LiveStoreClient())
        await controller.restore()
        XCTAssertEqual(controller.state, .restored)
        XCTAssertTrue(controller.state.unlocksPremium)
    }

    func testARefundRevokes() async throws {
        let controller = await startedController()
        await controller.buy()
        XCTAssertTrue(controller.state.unlocksPremium)
        let bought = try XCTUnwrap(session.allTransactions().first)
        try session.refundTransaction(identifier: bought.identifier)
        await waitUntil { controller.state == .revoked }
        XCTAssertEqual(controller.state, .revoked)
    }

    func testAVerifiedPurchaseStillUnlocksWhenTheStoreCannotBeReached() async throws {
        _ = try await session.buyProduct(identifier: EntitlementPolicy.productID)
        try await session.setSimulatedError(.generic(.networkError(URLError(.notConnectedToInternet))),
                                            forAPI: .loadProducts)
        let controller = PurchaseController(client: LiveStoreClient())
        controller.start()
        await waitUntil { controller.state != .unknown }
        XCTAssertEqual(controller.state, .premium(.purchased))
        XCTAssertNil(controller.price, "no price without the store")
    }

    func testWithoutAPurchaseAndUnreachableTheStateIsAnHonestLock() async throws {
        try await session.setSimulatedError(.generic(.networkError(URLError(.notConnectedToInternet))),
                                            forAPI: .loadProducts)
        let controller = PurchaseController(client: LiveStoreClient())
        controller.start()
        await waitUntil { controller.state != .unknown }
        XCTAssertEqual(controller.state, .free)
        XCTAssertNil(controller.price, "the paywall shows its price-unavailable message")
    }

    /// SC-U08-005: after a purchase the app's own defaults hold no entitlement record; StoreKit's own key is the
    /// only purchase-related item, and it is recorded here for the container inventory.
    func testAPurchaseStoresNoUnlockRecordInTheDefaults() async throws {
        let controller = await startedController()
        await controller.buy()
        XCTAssertTrue(controller.state.unlocksPremium)
        let keys = UserDefaults.standard.dictionaryRepresentation().keys
        let pattern = try NSRegularExpression(pattern: "entitle|premium|unlock|purchase", options: .caseInsensitive)
        let found = keys.filter { key in
            key != "SKTransactionUpdatesLastChecked"
                && pattern.firstMatch(in: key, range: NSRange(key.startIndex..., in: key)) != nil
        }
        XCTAssertEqual(found.sorted(), [], "no unlock flag is stored")
    }

    #if DEBUG
    /// SC-U08-005: after a purchase no file in the app's container names an entitlement, premium, unlock or purchase
    /// record (the debug inventory reader lists Documents, Library and tmp).
    func testAPurchaseStoresNoUnlockFileInTheContainer() async throws {
        let controller = await startedController()
        await controller.buy()
        XCTAssertTrue(controller.state.unlocksPremium)
        let files = DebugInventory.files(home: URL(fileURLWithPath: NSHomeDirectory()))
        XCTAssertFalse(files.isEmpty, "the inventory reader sees the container")
        let pattern = try NSRegularExpression(pattern: "entitle|premium|unlock|purchase", options: .caseInsensitive)
        let found = files.filter { pattern.firstMatch(in: $0, range: NSRange($0.startIndex..., in: $0)) != nil }
        XCTAssertEqual(found, [], "no unlock record is stored as a file")
    }
    #endif
}
