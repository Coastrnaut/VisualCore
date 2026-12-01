// PurchaseControllerTests — feature 194 UA-F08 (T-U08-004, FR-U08-002/004/009/010/014, SC-U08-003/007): with the
// scripted FakeStoreClient, every purchase, restore, refund and family-sharing path lands in its state, Buy and Restore
// are refused while busy, and the controller makes no store call before start(). Waits are bounded (2 s).
import Foundation
import XCTest
import VisualCoreExperience
@testable import VisualCoreStore

@MainActor
final class PurchaseControllerTests: XCTestCase {
    private typealias Fake = FakeStoreClient

    /// Polls the condition in 10 ms steps for at most `timeout`; returns whether it became true.
    private func eventually(_ timeout: Duration = .seconds(2), _ condition: () -> Bool) async -> Bool {
        let clock = ContinuousClock()
        let deadline = clock.now + timeout
        while !condition() {
            if clock.now >= deadline { return false }
            try? await Task.sleep(for: .milliseconds(10))
        }
        return true
    }

    /// A started controller whose first read has landed (state no longer `.unknown`).
    private func started(_ fake: Fake) async -> PurchaseController {
        let controller = PurchaseController(client: fake)
        controller.start()
        let settled = await eventually { controller.state != .unknown && controller.price != nil }
        XCTAssertTrue(settled, "start never settled: \(controller.state)")
        return controller
    }

    func testInitMakesNoStoreCall() {
        let fake = Fake(entitlements: [Fake.transaction()])
        let controller = PurchaseController(client: fake)
        XCTAssertEqual(fake.callCount, 0)
        XCTAssertEqual(controller.state, .unknown)
        XCTAssertNil(controller.price)
        XCTAssertFalse(controller.isBusy)
    }

    func testStartIsIdempotentAndReadsOnce() async {
        let fake = Fake()
        let controller = await started(fake)
        controller.start()
        controller.start()
        try? await Task.sleep(for: .milliseconds(50))
        XCTAssertEqual(controller.state, .free)
        XCTAssertEqual(controller.price, "$1.99")
        XCTAssertEqual(fake.callCount, 3, "updates, current entitlements and price, once each")
    }

    func testStartReadsEntitlementsThenFollowsUpdates() async {
        let fake = Fake()
        let controller = await started(fake)
        XCTAssertEqual(controller.state, .free)
        let transaction = Fake.transaction()
        fake.entitlements = [transaction]
        fake.emit(transaction)
        let unlocked = await eventually { controller.state == .premium(.purchased) }
        XCTAssertTrue(unlocked, "\(controller.state)")
    }

    func testStartWithFamilySharedEntitlement() async {
        let controller = await started(Fake(entitlements: [Fake.transaction(.familyShared)]))
        XCTAssertEqual(controller.state, .premium(.familyShared))
        XCTAssertTrue(controller.state.unlocksPremium)
    }

    func testUnverifiedEntitlementNeverUnlocks() async {
        let controller = await started(Fake(entitlements: [Fake.transaction(verified: false)]))
        XCTAssertEqual(controller.state, .free)
    }

    func testUnavailableStoreLeavesPriceNilAndKeepsCachedOwnership() async {
        let fake = Fake(entitlements: [Fake.transaction()])
        fake.available = false
        let controller = PurchaseController(client: fake)
        controller.start()
        let settled = await eventually { controller.state != .unknown }
        XCTAssertTrue(settled)
        XCTAssertEqual(controller.state, .premium(.purchased), "offline keeps a verified entitlement")
        try? await Task.sleep(for: .milliseconds(50))
        XCTAssertNil(controller.price)
    }

    func testBuySuccessUnlocks() async {
        let fake = Fake()
        let controller = await started(fake)
        await controller.buy()
        XCTAssertEqual(controller.state, .premium(.purchased))
        XCTAssertFalse(controller.isBusy)
    }

    func testBuyPendingThenApprovalUnlocks() async {
        let fake = Fake(purchaseScript: .pending)
        let controller = await started(fake)
        await controller.buy()
        XCTAssertEqual(controller.state, .pending)
        XCTAssertFalse(controller.state.unlocksPremium)
        fake.approvePending()
        let unlocked = await eventually { controller.state == .premium(.purchased) }
        XCTAssertTrue(unlocked, "\(controller.state)")
    }

    func testBuyCancelled() async {
        let controller = await started(Fake(purchaseScript: .cancel))
        await controller.buy()
        XCTAssertEqual(controller.state, .cancelled)
    }

    func testEachFailureReason() async {
        let reasons: [PurchaseFailure] = [.network, .notAllowed, .unavailable, .unknown]
        for reason in reasons {
            let controller = await started(Fake(purchaseScript: .fail(reason)))
            await controller.buy()
            XCTAssertEqual(controller.state, .failed(reason))
            XCTAssertFalse(controller.isBusy)
        }
    }

    func testRestoreFindsPurchase() async {
        let fake = Fake()
        let controller = await started(fake)
        fake.restorable = [Fake.transaction()]
        await controller.restore()
        XCTAssertEqual(controller.state, .restored)
        XCTAssertTrue(controller.state.unlocksPremium)
    }

    func testRestoreFailure() async {
        let fake = Fake()
        let controller = await started(fake)
        fake.syncFailure = .network
        await controller.restore()
        XCTAssertEqual(controller.state, .failed(.network))
    }

    func testRefundAndFamilyShareLossRevoke() async {
        let ownerships: [Ownership] = [.purchased, .familyShared]
        for ownership in ownerships {
            let fake = Fake(entitlements: [Fake.transaction(ownership)])
            let controller = await started(fake)
            XCTAssertEqual(controller.state, .premium(ownership))
            fake.entitlements = []
            fake.emit(Fake.transaction(ownership, revoked: Date(timeIntervalSince1970: 1_000)))
            let revoked = await eventually { controller.state == .revoked }
            XCTAssertTrue(revoked, "\(ownership): \(controller.state)")
        }
    }

    func testBuyAndRestoreRefusedWhileBusy() async {
        let fake = Fake(purchaseScript: .hold)
        fake.restorable = [Fake.transaction()]
        let controller = await started(fake)
        let purchase = Task { await controller.buy() }
        let busy = await eventually { controller.isBusy && controller.state == .purchasing }
        XCTAssertTrue(busy)
        let calls = fake.callCount
        await controller.buy()
        await controller.restore()
        XCTAssertEqual(fake.callCount, calls, "no store call while busy")
        XCTAssertEqual(controller.state, .purchasing)
        purchase.cancel()
        await purchase.value
        XCTAssertFalse(controller.isBusy)
        XCTAssertEqual(controller.state, .free)
    }

    func testHeldReadsKeepStateUnknown() async {
        let fake = Fake()
        fake.holdsReads = true
        let controller = PurchaseController(client: fake)
        controller.start()
        let priced = await eventually { controller.price != nil }
        XCTAssertTrue(priced, "held entitlement reads do not hide the price")
        XCTAssertEqual(controller.state, .unknown)
    }
}
