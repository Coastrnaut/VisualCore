// MemoryWarningObserver — feature R03-G04-05 T-R03G0405-036 (CLAUDE.md rule 13). The memory-warning observer that
// the lit and geometry drawings of the four round-three games each kept as `observeMemoryWarnings` and a token,
// lifted so every drawing starts and stops it the same way. Public Apple API only.
import Foundation
import UIKit

/// Runs an action on the main actor for every `UIApplication.didReceiveMemoryWarningNotification` posted on
/// `NotificationCenter.default`, between `start(_:)` and `stop()`.
///
/// A drawing starts it in `setup` with `{ [weak self] in self?.releaseGPU() }` and stops it in `teardown`. Starting
/// while already observing keeps the first action (one observer, so one call per warning). Not thread-safe: main
/// actor only. Cost: O(1) per call and per warning.
@MainActor
public final class MemoryWarningObserver {
    private var token: (any NSObjectProtocol)?

    /// Creates a stopped observer.
    public init() {}

    /// True between `start(_:)` and `stop()`.
    public var isObserving: Bool { token != nil }

    /// Starts observing, unless already observing (then the call is ignored and the first action stays). The
    /// action runs on the main queue, once per posted warning. Cost: O(1).
    public func start(_ action: @escaping @MainActor () -> Void) {
        guard token == nil else { return }
        token = NotificationCenter.default.addObserver(
            forName: UIApplication.didReceiveMemoryWarningNotification, object: nil, queue: .main
        ) { _ in
            MainActor.assumeIsolated {
                action()
            }
        }
    }

    /// Stops observing; a stopped observer never runs its action again. Safe to call when stopped. Cost: O(1).
    public func stop() {
        if let token {
            NotificationCenter.default.removeObserver(token)
        }
        token = nil
    }
}
