// PuzzleHintSearch — feature R03-G04-10, convergence task T-R03G0410-031 (FR-R03G0410-012; owner reuse ruling of
// 2026-12-03). The four round-three presenters each kept a hint key, the hint text and a cancellable search that
// computes the hint sentence off the main actor and drops a result whose key is no longer current; this is that
// state machine once. The key is the game's own (`PuzzleHintKey`, or Harmonic Helix's play fingerprint).
import Foundation

/// The hint shown by a puzzle presenter and its search: the key the hint belongs to, its text once found, and the
/// cancellable search off the main actor.
///
/// A new request cancels the previous search; a result arrives only while its key is still current. Cost: O(1) per
/// call plus the caller's search. Deterministic apart from when the search finishes.
@MainActor
public final class PuzzleHintSearch<Key: Equatable & Sendable> {
    /// The key of the hint asked for last; nil when no hint is shown or searched.
    public private(set) var key: Key?
    /// The hint text of the last finished search; nil when no hint is shown. A new request keeps the previous text
    /// until its own search finishes (as the four presenters did).
    public private(set) var text: String?
    /// The running search, cancelled by ``clear()`` and by the next ``request(key:search:shown:)``.
    private var task: Task<Void, Never>?

    /// An empty search: no key, no text.
    public init() {}

    /// Whether a search is running.
    public var isSearching: Bool { task != nil }

    /// Hides the hint and cancels its search.
    public func clear() {
        task?.cancel()
        task = nil
        text = nil
        key = nil
    }

    /// Clears the hint when one is kept and `current` (the key of the shown play now; nil when it has none) differs.
    public func follow(current: Key?) {
        if let key, key != current { clear() }
    }

    /// Searches the hint of `key`: cancels the previous search, runs `search` off the main actor, then, if `key` is
    /// still the current one and the search was not cancelled, keeps its text and calls `shown`. The previous text
    /// stays until then.
    ///
    /// - Parameters:
    ///   - key: the play and ladder level the hint belongs to.
    ///   - search: computes the hint sentence; runs detached from the main actor.
    ///   - shown: called on the main actor once the text is kept (the presenter refreshes its guide).
    public func request(key: Key, search: @escaping @Sendable () -> String,
                        shown: @escaping @MainActor () -> Void) {
        task?.cancel()
        self.key = key
        task = Task { [weak self] in
            let found: String = await Task.detached { search() }.value
            guard let self, !Task.isCancelled, self.key == key else { return }
            self.text = found
            self.task = nil
            shown()
        }
    }

    /// Waits for the running search to finish (tests). Returns at once when none runs.
    public func settle() async {
        await task?.value
    }
}

/// What the guide's acknowledge button does (T-R03G0410-033): hide the idea card shown, else finish the tutorial's
/// last step, else nothing is left to acknowledge.
public enum GuideAcknowledgement: Sendable, Equatable {
    /// The level's idea card is shown and not yet dismissed: dismiss it.
    case dismissCard
    /// The tutorial waits on its last step (3): move it to 4.
    case finishTutorial
    /// Nothing to acknowledge: the presenter says so.
    case nothing

    /// The tutorial step that waits on an acknowledgement.
    public static let lastTutorialStep: Int = 3

    /// The action for a press: `cardShown` (the level has an idea card while the tutorial is on), `cardDismissed`
    /// (it was dismissed already) and the current `tutorialStep`. Cost: O(1). Deterministic.
    public static func decide(cardShown: Bool, cardDismissed: Bool, tutorialStep: Int) -> GuideAcknowledgement {
        if cardShown, !cardDismissed { return .dismissCard }
        if tutorialStep == lastTutorialStep { return .finishTutorial }
        return .nothing
    }
}
