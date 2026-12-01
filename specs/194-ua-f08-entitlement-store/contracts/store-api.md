# Contract: VisualCoreStore and the entitlement policy (UA-F08)

```swift
// VisualCoreExperience (pure)
public enum Ownership: Sendable, Equatable { case purchased, familyShared }
public struct VerifiedTransaction: Sendable, Equatable {
    public let productID: String; public let ownership: Ownership
    public let revocationDate: Date?; public let isVerified: Bool
}
public enum PurchaseFailure: Sendable, Equatable { case network, notAllowed, unavailable, unknown }
public enum EntitlementState: Sendable, Equatable {
    case unknown, free, premium(Ownership), purchasing, pending, cancelled, failed(PurchaseFailure), restored, revoked
    public var unlocksPremium: Bool { get }
}
public enum EntitlementPolicy {
    public static let productID = "dev.visualcore.VisualCore.premium"
    public static func state(from current: [VerifiedTransaction], previous: EntitlementState) -> EntitlementState
}

// VisualCoreStore (iOS, StoreKit 2)
public protocol StoreClient: Sendable {
    func displayPrice() async throws -> String
    func purchase() async throws -> PurchaseOutcome          // success(VerifiedTransaction) | pending | cancelled
    func currentEntitlements() async -> [VerifiedTransaction]
    func updates() -> AsyncStream<VerifiedTransaction>
    func sync() async throws                                   // AppStore.sync()
}
public struct LiveStoreClient: StoreClient { public init() }
public final class FakeStoreClient: StoreClient { ... }        // DEBUG || VISUALCORE_AUTOMATION only
@MainActor @Observable public final class PurchaseController {
    public private(set) var state: EntitlementState
    public private(set) var price: String?
    public init(client: any StoreClient)
    public func start()                                        // after the first frame; reads then listens
    public func buy() async
    public func restore() async
}

// VisualCoreExperienceHost
ExperienceOpenRequest.tier: ExperienceTier        // default .free
ExperienceOpenRequest.entitled: Bool              // default false
SessionOpenResult.refused(.notEntitled)           // premium request without entitlement; nothing prepared
```
