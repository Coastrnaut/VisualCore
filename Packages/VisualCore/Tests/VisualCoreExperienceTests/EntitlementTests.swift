// EntitlementTests — feature 194 T-U08-002 (FR-U08-002, FR-U08-003; data-model.md). Every state and its
// unlocksPremium; only verified, unrevoked transactions of the product count; recomputation from the full set wins.
import Foundation
import Testing
@testable import VisualCoreExperience

@Suite struct EntitlementTests {
    private let product = EntitlementPolicy.productID
    private let revokedAt = Date(timeIntervalSince1970: 1_000)

    private func tx(_ ownership: Ownership = .purchased, product: String? = nil, revoked: Bool = false, verified: Bool = true) -> VerifiedTransaction {
        VerifiedTransaction(productID: product ?? self.product, ownership: ownership, revocationDate: revoked ? revokedAt : nil, isVerified: verified)
    }

    @Test func productIDIsTheSingleNonConsumable() {
        #expect(EntitlementPolicy.productID == "dev.visualcore.VisualCore.premium")
    }

    @Test func unlocksPremiumForEveryState() {
        var cases: [(EntitlementState, Bool)] = []
        cases.append((.unknown, false))
        cases.append((.free, false))
        cases.append((.premium(.purchased), true))
        cases.append((.premium(.familyShared), true))
        cases.append((.purchasing, false))
        cases.append((.pending, false))
        cases.append((.cancelled, false))
        cases.append((.restored, true))
        cases.append((.revoked, false))
        for failure in [PurchaseFailure.network, .notAllowed, .unavailable, .unknown] {
            cases.append((.failed(failure), false))
        }
        for (state, unlocks) in cases {
            #expect(state.unlocksPremium == unlocks, "\(state)")
        }
    }

    @Test func verifiedPurchasedGivesPremiumPurchased() {
        #expect(EntitlementPolicy.state(from: [tx(.purchased)], previous: .unknown) == .premium(.purchased))
    }

    @Test func familySharedGivesPremiumFamilyShared() {
        #expect(EntitlementPolicy.state(from: [tx(.familyShared)], previous: .free) == .premium(.familyShared))
    }

    @Test func unverifiedIsIgnored() {
        #expect(EntitlementPolicy.state(from: [tx(verified: false)], previous: .free) == .free)
        #expect(EntitlementPolicy.state(from: [tx(.familyShared, verified: false)], previous: .unknown) == .free)
    }

    @Test func otherProductIsIgnored() {
        #expect(EntitlementPolicy.state(from: [tx(product: "dev.visualcore.VisualCore.other")], previous: .free) == .free)
    }

    @Test func revokedTransactionIsIgnored() {
        #expect(EntitlementPolicy.state(from: [tx(revoked: true)], previous: .free) == .free)
        #expect(EntitlementPolicy.state(from: [tx(revoked: true)], previous: .premium(.purchased)) == .revoked)
    }

    @Test func premiumThenEmptyGivesRevoked() {
        let unlocked: [EntitlementState] = [.premium(.purchased), .premium(.familyShared), .restored]
        for previous in unlocked {
            #expect(EntitlementPolicy.state(from: [], previous: previous) == .revoked, "\(previous)")
        }
    }

    @Test func freeOrUnknownThenEmptyGivesFree() {
        let locked: [EntitlementState] = [.free, .unknown, .purchasing, .pending, .cancelled, .failed(.network)]
        for previous in locked {
            #expect(EntitlementPolicy.state(from: [], previous: previous) == .free, "\(previous)")
        }
    }

    @Test func revokedThenEmptyStaysRevoked() {
        #expect(EntitlementPolicy.state(from: [], previous: .revoked) == .revoked)
    }

    @Test func revokedThenNewValidGivesPremium() {
        #expect(EntitlementPolicy.state(from: [tx(.purchased)], previous: .revoked) == .premium(.purchased))
        #expect(EntitlementPolicy.state(from: [tx(.familyShared)], previous: .revoked) == .premium(.familyShared))
    }

    @Test func mixedSetPicksPurchased() {
        var set: [VerifiedTransaction] = []
        set.append(tx(.familyShared))
        set.append(tx(.purchased, verified: false))
        set.append(tx(.purchased, product: "dev.visualcore.VisualCore.other"))
        #expect(EntitlementPolicy.state(from: set, previous: .free) == .premium(.familyShared))
        set.append(tx(.purchased, revoked: true))
        #expect(EntitlementPolicy.state(from: set, previous: .free) == .premium(.familyShared))
        set.append(tx(.purchased))
        #expect(EntitlementPolicy.state(from: set, previous: .free) == .premium(.purchased))
        #expect(EntitlementPolicy.state(from: set.reversed(), previous: .free) == .premium(.purchased))
    }

    @Test func recomputationWinsOverEveryPreviousState() {
        var previous: [EntitlementState] = [.unknown, .free, .purchasing, .pending, .cancelled, .restored, .revoked]
        previous.append(.premium(.familyShared))
        for failure in [PurchaseFailure.network, .notAllowed, .unavailable, .unknown] {
            previous.append(.failed(failure))
        }
        for state in previous {
            #expect(EntitlementPolicy.state(from: [tx(.purchased)], previous: state) == .premium(.purchased), "\(state)")
        }
    }
}
