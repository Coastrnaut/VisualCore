// Entitlement — feature 194 T-U08-003 (FR-U08-001 to FR-U08-003; data-model.md; contracts/store-api.md).
// Pure, host-testable entitlement policy: the state is always recomputed from the full current set of transactions.
import Foundation

/// How the player owns the premium unlock.
public enum Ownership: Sendable, Equatable {
    /// Bought with this account.
    case purchased
    /// Shared by a member of the player's family group.
    case familyShared
}

/// One store transaction as the store layer reports it, reduced to the facts the policy reads.
public struct VerifiedTransaction: Sendable, Equatable {
    /// The product identifier of the transaction.
    public let productID: String
    /// Whether the transaction was purchased or family shared.
    public let ownership: Ownership
    /// The date the transaction was refunded or revoked, or `nil` while it stands.
    public let revocationDate: Date?
    /// Whether the store's signature check passed for this transaction.
    public let isVerified: Bool

    /// Creates a transaction value. The policy decides whether it counts; this initializer does not.
    public init(productID: String, ownership: Ownership, revocationDate: Date? = nil, isVerified: Bool) {
        self.productID = productID
        self.ownership = ownership
        self.revocationDate = revocationDate
        self.isVerified = isVerified
    }
}

/// Why a purchase failed.
public enum PurchaseFailure: Sendable, Equatable {
    /// The store could not be reached.
    case network
    /// Purchases are not allowed on this device (for example, by Screen Time).
    case notAllowed
    /// The product is not available in this storefront.
    case unavailable
    /// Any other store error.
    case unknown
}

/// The entitlement state the paywall and the purchase gate read.
public enum EntitlementState: Sendable, Equatable {
    /// Before the store's first answer.
    case unknown
    /// No verified ownership.
    case free
    /// A verified, unrevoked transaction for the premium product.
    case premium(Ownership)
    /// A purchase is in progress.
    case purchasing
    /// The purchase waits for approval (Ask to Buy).
    case pending
    /// The player cancelled the purchase.
    case cancelled
    /// The purchase failed for the given reason.
    case failed(PurchaseFailure)
    /// A restore found the purchase.
    case restored
    /// The purchase was refunded or revoked, or family sharing ended.
    case revoked

    /// Whether this state unlocks the premium experiences: true only for `premium` and `restored`.
    public var unlocksPremium: Bool {
        switch self {
        case .premium, .restored: true
        case .unknown, .free, .purchasing, .pending, .cancelled, .failed, .revoked: false
        }
    }
}

/// The pure rule that turns the current transactions into an entitlement state.
public enum EntitlementPolicy {
    /// The single non-consumable product that unlocks every premium experience.
    public static let productID = "dev.visualcore.VisualCore.premium"

    /// Recomputes the state from the full current set of transactions.
    ///
    /// Only verified, unrevoked transactions of ``productID`` count. Any such transaction gives `premium`, with
    /// `purchased` winning over `familyShared`. Without one, a previous state that unlocked premium (or was already
    /// `revoked`) becomes `revoked`; every other previous state becomes `free`. The current set always wins over the
    /// previous state.
    /// - Parameters:
    ///   - current: Every transaction the store currently reports.
    ///   - previous: The state before this recomputation.
    /// - Returns: The new entitlement state.
    public static func state(from current: [VerifiedTransaction], previous: EntitlementState) -> EntitlementState {
        let valid = current.filter { $0.isVerified && $0.revocationDate == nil && $0.productID == productID }
        if valid.contains(where: { $0.ownership == .purchased }) { return .premium(.purchased) }
        if !valid.isEmpty { return .premium(.familyShared) }
        if previous.unlocksPremium || previous == .revoked { return .revoked }
        return .free
    }
}
