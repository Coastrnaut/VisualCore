// ScriptedStore — feature 194 UA-F08 (T-U08-005, FR-U08-004/015/016): `FakeStoreClient`, a scripted store for unit
// tests, UI-test fixtures and scenario runs. The whole file compiles only under DEBUG || VISUALCORE_AUTOMATION; a
// shipping Release build contains no fake symbol (RELEASE_FORBIDDEN in scripts/release_check.py). The file name does
// not repeat the type's name, because the Release binary's debug map keeps every source file name and the scan of
// the Release binary would find it there.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation
import VisualCoreExperience

/// A scripted ``StoreClient``: settable entitlements, a scripted purchase answer, an availability switch, a call
/// counter and manual updates. Thread-safe; every protocol call increments ``callCount``.
public final class FakeStoreClient: StoreClient, @unchecked Sendable {
    /// The scripted answer of ``purchase()``.
    public enum PurchaseScript: Sendable, Equatable {
        /// Adds a verified purchased transaction to the entitlements and returns it.
        case success
        /// Returns ``PurchaseOutcome/pending``; ``FakeStoreClient/approvePending()`` approves it later.
        case pending
        /// Returns ``PurchaseOutcome/cancelled``.
        case cancel
        /// Throws ``StoreClientError/failed(_:)`` with the reason.
        case fail(PurchaseFailure)
        /// Never answers until the calling task is cancelled, then throws `CancellationError`.
        case hold
    }

    private let lock = NSLock()
    private var storedEntitlements: [VerifiedTransaction]
    private var storedCache: [VerifiedTransaction]
    private var storedScript: PurchaseScript
    private var storedAvailable = true
    private var storedHoldsReads = false
    private var storedRestorable: [VerifiedTransaction]?
    private var storedSyncFailure: PurchaseFailure?
    private var storedPrice: String
    private var storedCallCount = 0
    private var nextStreamID = 0
    private var continuations: [Int: AsyncStream<VerifiedTransaction>.Continuation] = [:]

    /// Creates a fake store.
    /// - Parameters:
    ///   - entitlements: the current entitlements (also the initial offline cache).
    ///   - purchaseScript: the answer of ``purchase()``.
    ///   - price: the display price ``displayPrice()`` returns while available.
    public init(entitlements: [VerifiedTransaction] = [], purchaseScript: PurchaseScript = .success,
                price: String = "$1.99") {
        storedEntitlements = entitlements
        storedCache = entitlements
        storedScript = purchaseScript
        storedPrice = price
    }

    /// A transaction for the premium product with the given ownership, revocation and verification.
    public static func transaction(_ ownership: Ownership = .purchased, revoked: Date? = nil,
                                   verified: Bool = true) -> VerifiedTransaction {
        VerifiedTransaction(productID: EntitlementPolicy.productID, ownership: ownership, revocationDate: revoked,
                            isVerified: verified)
    }

    // MARK: - Script

    /// The current entitlements ``currentEntitlements()`` reports while available.
    public var entitlements: [VerifiedTransaction] {
        get { lock.withLock { storedEntitlements } }
        set { lock.withLock { storedEntitlements = newValue } }
    }

    /// The set last reported while available; ``currentEntitlements()`` returns it while unavailable.
    public var cachedEntitlements: [VerifiedTransaction] { lock.withLock { storedCache } }

    /// The answer of the next ``purchase()`` calls.
    public var purchaseScript: PurchaseScript {
        get { lock.withLock { storedScript } }
        set { lock.withLock { storedScript = newValue } }
    }

    /// `false` simulates an unreachable store: ``displayPrice()`` throws `.failed(.unavailable)`,
    /// ``currentEntitlements()`` returns ``cachedEntitlements``, ``purchase()`` and ``sync()`` throw `.failed(.network)`.
    public var available: Bool {
        get { lock.withLock { storedAvailable } }
        set { lock.withLock { storedAvailable = newValue } }
    }

    /// `true` makes ``currentEntitlements()`` never answer until the calling task is cancelled (the `hold` fixture:
    /// the state stays unknown at start). The price is still answered, so a purchase can be started.
    public var holdsReads: Bool {
        get { lock.withLock { storedHoldsReads } }
        set { lock.withLock { storedHoldsReads = newValue } }
    }

    /// When set, a successful ``sync()`` makes this set the current entitlements (the `restore` fixture).
    public var restorable: [VerifiedTransaction]? {
        get { lock.withLock { storedRestorable } }
        set { lock.withLock { storedRestorable = newValue } }
    }

    /// When set, ``sync()`` throws `.failed` with this reason.
    public var syncFailure: PurchaseFailure? {
        get { lock.withLock { storedSyncFailure } }
        set { lock.withLock { storedSyncFailure = newValue } }
    }

    /// The number of protocol calls made so far (``displayPrice()``, ``purchase()``, ``currentEntitlements()``,
    /// ``updates()``, ``sync()``).
    public var callCount: Int { lock.withLock { storedCallCount } }

    /// Pushes a transaction update into every open ``updates()`` stream; it does not change ``entitlements``.
    public func emit(_ transaction: VerifiedTransaction) {
        let open = lock.withLock { Array(continuations.values) }
        for continuation in open {
            continuation.yield(transaction)
        }
    }

    /// Approves a pending purchase: adds a verified purchased transaction to the entitlements and emits it.
    public func approvePending() {
        let transaction = Self.transaction(.purchased)
        lock.withLock { storedEntitlements.append(transaction) }
        emit(transaction)
    }

    // MARK: - StoreClient

    /// The scripted price; throws `.failed(.unavailable)` while unavailable.
    public func displayPrice() async throws -> String {
        let (holds, isAvailable, price) = lock.withLock { () -> (Bool, Bool, String) in
            storedCallCount += 1
            return (false, storedAvailable, storedPrice)
        }
        if holds {
            try await Self.suspendUntilCancelled()
        }
        guard isAvailable else { throw StoreClientError.failed(.unavailable) }
        return price
    }

    /// Answers with ``purchaseScript``.
    public func purchase() async throws -> PurchaseOutcome {
        let (script, isAvailable) = lock.withLock { () -> (PurchaseScript, Bool) in
            storedCallCount += 1
            return (storedScript, storedAvailable)
        }
        guard isAvailable else { throw StoreClientError.failed(.network) }
        switch script {
        case .success:
            let transaction = Self.transaction(.purchased)
            lock.withLock { storedEntitlements.append(transaction) }
            return .success(transaction)
        case .pending:
            return .pending
        case .cancel:
            return .cancelled
        case .fail(let reason):
            throw StoreClientError.failed(reason)
        case .hold:
            try await Self.suspendUntilCancelled()
            throw CancellationError()
        }
    }

    /// ``entitlements`` while available (and refreshes the cache), ``cachedEntitlements`` otherwise.
    public func currentEntitlements() async -> [VerifiedTransaction] {
        let holds = lock.withLock { () -> Bool in
            storedCallCount += 1
            return storedHoldsReads
        }
        if holds {
            try? await Self.suspendUntilCancelled()
        }
        return lock.withLock {
            if storedAvailable {
                storedCache = storedEntitlements
            }
            return storedCache
        }
    }

    /// A new stream that receives every ``emit(_:)`` until it is terminated.
    public func updates() -> AsyncStream<VerifiedTransaction> {
        let (stream, continuation) = AsyncStream.makeStream(of: VerifiedTransaction.self)
        let id = lock.withLock { () -> Int in
            storedCallCount += 1
            let id = nextStreamID
            nextStreamID += 1
            continuations[id] = continuation
            return id
        }
        continuation.onTermination = { [weak self] _ in
            guard let self else { return }
            _ = self.lock.withLock { self.continuations.removeValue(forKey: id) }
        }
        return stream
    }

    /// Applies ``restorable`` unless unavailable (`.failed(.network)`) or ``syncFailure`` is set.
    public func sync() async throws {
        let failure = lock.withLock { () -> PurchaseFailure? in
            storedCallCount += 1
            if !storedAvailable { return .network }
            if let failure = storedSyncFailure { return failure }
            if let restorable = storedRestorable { storedEntitlements = restorable }
            return nil
        }
        if let failure {
            throw StoreClientError.failed(failure)
        }
    }

    /// Sleeps in short steps until the task is cancelled; `Task.sleep` then throws `CancellationError`.
    private static func suspendUntilCancelled() async throws {
        while true {
            try await Task.sleep(for: .milliseconds(20))
        }
    }
}
#endif
