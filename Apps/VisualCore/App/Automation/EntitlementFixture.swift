// EntitlementFixture — feature 194 T-U08-017 (FR-U08-015, FR-U08-016; data-model "Entitlement fixture"). The
// test-only entitlement override. The whole file exists only in builds for testing or automation; a Release build
// has no fixture, so its arguments and environment key have no effect there (the Release scan proves it).
//
//   -uitestEntitlement free|premium|revoked              what the fake store owns at start
//   -uitestPurchaseOutcome success|pending|cancel|fail|restore|hold
//                                                        how the fake answers Buy and Restore (hold: never)
//   VISUALCORE_AUTORUN_ENTITLEMENT=free|premium          the entitlement of a scenario run
//
// The unit-test host (`XCTestConfigurationFilePath` set) gets a fake that owns nothing, so no unit test touches
// the platform store.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation
import VisualCoreExperience
import VisualCoreStore

/// The parsed entitlement fixture of a launch.
enum EntitlementFixture {
    /// The launch argument of the starting entitlement.
    static let entitlementArgument = "-uitestEntitlement"
    /// The launch argument of the scripted purchase outcome.
    static let outcomeArgument = "-uitestPurchaseOutcome"
    /// The environment key of a scenario run's entitlement.
    static let scenarioKey = "VISUALCORE_AUTORUN_ENTITLEMENT"

    /// The starting entitlement of the fake.
    enum Start: String {
        case free, premium, revoked
    }

    /// The fake for this launch, or nil when no fixture applies (the platform store is used).
    static func fake(arguments: [String], environment: [String: String]) -> FakeStoreClient? {
        let start = value(after: entitlementArgument, in: arguments).flatMap(Start.init(rawValue:))
            ?? environment[scenarioKey].flatMap(Start.init(rawValue:))
        let outcome = value(after: outcomeArgument, in: arguments)
        let testHost = environment["XCTestConfigurationFilePath"] != nil
        guard start != nil || outcome != nil || testHost else { return nil }
        let fake = FakeStoreClient()
        switch start ?? .free {
        case .free:
            break
        case .premium:
            fake.entitlements = [FakeStoreClient.transaction()]
        case .revoked:
            fake.entitlements = [FakeStoreClient.transaction()]
            revokeAfterStart(fake)
        }
        switch outcome {
        case "pending": fake.purchaseScript = .pending
        case "cancel": fake.purchaseScript = .cancel
        case "fail": fake.purchaseScript = .fail(.unknown)
        case "restore": fake.restorable = [FakeStoreClient.transaction()]
        case "hold":
            fake.purchaseScript = .hold
            fake.holdsReads = true
        default: break
        }
        return fake
    }

    /// The value after `flag` in `arguments`, or nil.
    private static func value(after flag: String, in arguments: [String]) -> String? {
        guard let index = arguments.firstIndex(of: flag), arguments.indices.contains(index + 1) else { return nil }
        return arguments[index + 1]
    }

    /// Ends the fake's ownership once the controller read it, as a refund does: the state becomes revoked.
    private static func revokeAfterStart(_ fake: FakeStoreClient) {
        Task.detached {
            // Bounded: the controller reads the entitlements once at start; 50 checks of 20 ms at most.
            for _ in 0..<50 where fake.callCount == 0 {
                try? await Task.sleep(for: .milliseconds(20))
            }
            try? await Task.sleep(for: .milliseconds(100))
            fake.entitlements = []
            fake.emit(FakeStoreClient.transaction(revoked: Date()))
        }
    }
}
#endif
