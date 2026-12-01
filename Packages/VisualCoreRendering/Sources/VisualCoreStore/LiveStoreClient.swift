// LiveStoreClient — feature 194 UA-F08 (T-U08-005, FR-U08-002): the StoreKit 2 store client. It uses only
// Product.products(for:), Product.purchase(), Transaction.currentEntitlements, Transaction.updates and AppStore.sync();
// no other networking API and no defaults, file or keychain writes (FR-U08-005, FR-U08-020).
import Foundation
import StoreKit
import VisualCoreExperience

/// The StoreKit 2 implementation of ``StoreClient`` for the premium product.
public struct LiveStoreClient: StoreClient {
    /// The product identifier this client buys and reports.
    public let productID: String

    /// Creates a client for the premium product; nothing is called until a method is used.
    /// - Parameter productID: the product identifier; defaults to ``EntitlementPolicy/productID``.
    public init(productID: String = EntitlementPolicy.productID) {
        self.productID = productID
    }

    /// The product's localized display price from the store.
    public func displayPrice() async throws -> String {
        try await product().displayPrice
    }

    /// Purchases the product; a verified transaction is finished before it is returned.
    public func purchase() async throws -> PurchaseOutcome {
        let product = try await product()
        let result: Product.PurchaseResult
        do {
            result = try await product.purchase()
        } catch StoreKitError.userCancelled {
            // A cancel the store reports as an error is still a cancel, not a failure.
            return .cancelled
        } catch {
            throw StoreClientError.failed(Self.failure(for: error))
        }
        switch result {
        case .success(let verification):
            return .success(await Self.finishing(verification))
        case .pending:
            return .pending
        case .userCancelled:
            return .cancelled
        @unknown default:
            throw StoreClientError.failed(.unknown)
        }
    }

    /// The current entitlements, verified or not, as value records.
    public func currentEntitlements() async -> [VerifiedTransaction] {
        var transactions: [VerifiedTransaction] = []
        for await verification in Transaction.currentEntitlements {
            transactions.append(Self.record(verification))
        }
        return transactions
    }

    /// Transaction updates as value records; each verified update is finished when it arrives. Iterating starts
    /// immediately, and the underlying listener stops when the stream is terminated.
    public func updates() -> AsyncStream<VerifiedTransaction> {
        AsyncStream { continuation in
            let listener = Task {
                for await verification in Transaction.updates {
                    continuation.yield(await Self.finishing(verification))
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in listener.cancel() }
        }
    }

    /// Restore Purchases: `AppStore.sync()`.
    public func sync() async throws {
        do {
            try await AppStore.sync()
        } catch {
            throw StoreClientError.failed(Self.failure(for: error))
        }
    }

    // MARK: - Mapping

    private func product() async throws -> Product {
        let products: [Product]
        do {
            products = try await Product.products(for: [productID])
        } catch {
            throw StoreClientError.failed(Self.failure(for: error))
        }
        guard let product = products.first(where: { $0.id == productID }) else {
            throw StoreClientError.failed(.unavailable)
        }
        return product
    }

    /// Maps a verification result to a value record and finishes the transaction when it is verified.
    private static func finishing(_ verification: VerificationResult<Transaction>) async -> VerifiedTransaction {
        if case .verified(let transaction) = verification {
            await transaction.finish()
        }
        return record(verification)
    }

    /// Maps a verification result to a value record: verified/unverified becomes `isVerified`.
    static func record(_ verification: VerificationResult<Transaction>) -> VerifiedTransaction {
        let transaction: Transaction
        let isVerified: Bool
        switch verification {
        case .verified(let value):
            transaction = value
            isVerified = true
        case .unverified(let value, _):
            transaction = value
            isVerified = false
        }
        return VerifiedTransaction(productID: transaction.productID,
                                   ownership: transaction.ownershipType == .familyShared ? .familyShared : .purchased,
                                   revocationDate: transaction.revocationDate,
                                   isVerified: isVerified)
    }

    /// Maps a StoreKit error to the reason the paywall presents.
    static func failure(for error: any Error) -> PurchaseFailure {
        if let error = error as? StoreClientError, case .failed(let reason) = error {
            return reason
        }
        if let error = error as? StoreKitError {
            switch error {
            case .networkError:
                return .network
            case .notAvailableInStorefront:
                return .unavailable
            default:
                return .unknown
            }
        }
        if let error = error as? Product.PurchaseError {
            switch error {
            case .productUnavailable:
                return .unavailable
            case .purchaseNotAllowed:
                return .notAllowed
            default:
                return .unknown
            }
        }
        if error is URLError {
            return .network
        }
        return .unknown
    }
}
