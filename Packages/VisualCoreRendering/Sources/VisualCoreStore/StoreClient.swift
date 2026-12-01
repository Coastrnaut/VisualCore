// StoreClient — feature 194 UA-F08 (T-U08-005, FR-U08-004): the store protocol the purchase controller talks to.
// The live implementation wraps StoreKit 2; the scripted fake exists only under DEBUG || VISUALCORE_AUTOMATION.
// Contract: specs/194-ua-f08-entitlement-store/contracts/store-api.md.
import Foundation
import VisualCoreExperience

/// The answer of one purchase attempt that did not throw.
public enum PurchaseOutcome: Sendable, Equatable {
    /// The store returned a transaction; it unlocks only if the entitlement policy accepts it (verified, unrevoked).
    case success(VerifiedTransaction)
    /// The purchase waits for approval (Ask to Buy or a required action); the approval arrives as an update.
    case pending
    /// The player cancelled the purchase sheet.
    case cancelled
}

/// A store failure, reduced to the reasons the paywall can present.
public enum StoreClientError: Error, Sendable, Equatable {
    /// The store call failed for the given reason.
    case failed(PurchaseFailure)
}

/// The store as the purchase controller sees it: one non-consumable product, its entitlements and its updates.
///
/// Implementations never persist an unlock flag (FR-U08-005); entitlement is recomputed from
/// ``currentEntitlements()`` at every start and after every update.
public protocol StoreClient: Sendable {
    /// The localized display price of the premium product.
    /// - Throws: ``StoreClientError/failed(_:)`` when the product cannot be loaded.
    func displayPrice() async throws -> String

    /// Starts one purchase of the premium product and waits for its answer.
    /// - Throws: ``StoreClientError/failed(_:)`` when the purchase fails; `CancellationError` when the calling
    ///   task was cancelled.
    func purchase() async throws -> PurchaseOutcome

    /// The current entitlements as the store reports them, verified or not; the policy filters them.
    func currentEntitlements() async -> [VerifiedTransaction]

    /// A stream of transaction updates (approvals, refunds, revocations, family sharing changes) while it is iterated.
    func updates() -> AsyncStream<VerifiedTransaction>

    /// Synchronizes the store's transactions with the account (Restore Purchases); called only on an explicit tap.
    /// - Throws: ``StoreClientError/failed(_:)`` when the synchronization fails.
    func sync() async throws
}
