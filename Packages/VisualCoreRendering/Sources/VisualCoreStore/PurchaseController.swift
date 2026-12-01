// PurchaseController — feature 194 UA-F08 (T-U08-005, FR-U08-002/004/009/010/014): the observable entitlement state of
// the app. Creating it makes no store call; start() (after the first frame) reads the current entitlements once and
// then follows the updates, recomputing from the full current set through EntitlementPolicy after each one.
import Foundation
import Observation
import VisualCoreExperience

/// The app's purchase and entitlement state over a ``StoreClient``.
///
/// The state is never persisted: it starts as `.unknown`, is derived from the store's current entitlements by
/// `EntitlementPolicy`, and is recomputed after every transaction update, purchase and restore.
@MainActor
@Observable
public final class PurchaseController {
    /// The current entitlement state; `.unknown` until the store's first answer after ``start()``.
    public private(set) var state: EntitlementState = .unknown

    /// The store's display price of the premium product; `nil` until it is read or when it could not be read.
    public private(set) var price: String?

    /// `true` while a purchase or a restore is in progress; Buy and Restore are refused meanwhile.
    public private(set) var isBusy = false

    private let client: any StoreClient
    private let listener = ListenerTask()
    @ObservationIgnored private var started = false

    /// Creates a controller over a store client. No client call is made until ``start()``.
    /// - Parameter client: the live store, or the scripted fake in tests and fixtures.
    public init(client: any StoreClient) {
        self.client = client
    }

    deinit {
        listener.cancel()
    }

    /// Starts the single listener task (idempotent): it subscribes to updates, reads the price on its own and the
    /// current entitlements, then recomputes the state from the current entitlements after every update. Call it after the first
    /// frame so store lookups never block the launcher (FR-U08-014).
    public func start() {
        guard !started else { return }
        started = true
        let client = self.client
        listener.set(Task { [weak self] in
            // Subscribe first so an update that arrives during the reads is not lost.
            let updates = client.updates()
            // The price is read on its own, so that a slow entitlement read never hides it and a slow price lookup
            // never holds back the state.
            let priceTask = Task { [weak self] in
                if let price = try? await client.displayPrice() { self?.price = price }
            }
            defer { priceTask.cancel() }
            let current = await client.currentEntitlements()
            self?.apply(current)
            for await _ in updates {
                guard let self else { return }
                await self.refreshFromUpdate()
            }
        })
    }

    /// Buys the premium product. Refused while a purchase or restore is in progress. The state becomes `.purchasing`,
    /// then premium on success (recomputed through the policy), `.pending`, `.cancelled` or `.failed(reason)`.
    public func buy() async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        let prior = state
        state = .purchasing
        do {
            switch try await client.purchase() {
            case .success(let transaction):
                let current = await client.currentEntitlements()
                apply(current + [transaction])
            case .pending:
                state = .pending
            case .cancelled:
                state = .cancelled
            }
        } catch is CancellationError {
            state = prior
        } catch {
            state = .failed(Self.reason(for: error))
        }
    }

    /// Restore Purchases (only on an explicit tap, FR-U08-010). Refused while a purchase or restore is in progress.
    /// Synchronizes the store, recomputes the state, and reports `.restored` when the purchase was found;
    /// a failed synchronization becomes `.failed(reason)`.
    public func restore() async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        let prior = state
        do {
            try await client.sync()
            apply(await client.currentEntitlements())
            if state.unlocksPremium {
                state = .restored
            }
        } catch is CancellationError {
            state = prior
        } catch {
            state = .failed(Self.reason(for: error))
        }
    }

    // MARK: - Private

    private func apply(_ current: [VerifiedTransaction]) {
        state = EntitlementPolicy.state(from: current, previous: state)
    }

    /// Recomputes from the full current set after an update; a purchase or restore in progress applies its own result.
    private func refreshFromUpdate() async {
        let current = await client.currentEntitlements()
        guard !isBusy else { return }
        apply(current)
    }

    private static func reason(for error: any Error) -> PurchaseFailure {
        if let error = error as? StoreClientError, case .failed(let reason) = error {
            return reason
        }
        return .unknown
    }
}

/// Holds the controller's listener task so the nonisolated `deinit` can cancel it.
private final class ListenerTask: @unchecked Sendable {
    private let lock = NSLock()
    private var task: Task<Void, Never>?

    func set(_ task: Task<Void, Never>) {
        lock.withLock { self.task = task }
    }

    func cancel() {
        lock.withLock {
            task?.cancel()
            task = nil
        }
    }
}
