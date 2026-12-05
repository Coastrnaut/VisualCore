// PuzzleHintSearch+Request — feature R03-G05-10 T-R03G0510-004 (agent C) (FR-R03G0510-012; research R2 P7; analysis
// amendment A2: it takes an `ExperienceActionPort`, so it lives in the host module; contract
// specs/r03-g05-10-implementation-lock-and-device-read/contracts/api.md). The body of `requestHint` that Ripple
// Clockwork's, Prism Symphony's and Harmonic Archipelago's presenters wrote alike:
//
//   1. nothing without a port, or without a latest core, or while watching;
//   2. `hint.next` through the presenter's own send (which clears the message, advances the tutorial, words a refusal
//      and refreshes the guide);
//   3. only when accepted, and only when the latest core (read again: the send redescribed it) has a hint key: the
//      hint sentence of that play and ladder level searched off the main actor, then `shown` on the main actor.
//
// Harmonic Helix keeps its own: its ladder is the presenter's (no `hint.next`) and its key is the play fingerprint.
import VisualCoreExperience

extension PuzzleHintSearch {
    /// Asks for the next hint (steps 1 … 3 of the file header) without naming a core type: `ready` says whether a
    /// hint may be asked now (a latest core exists and is not watching), `send` sends `hint.next` through the
    /// presenter on `port`, and `next` gives, after an accepted send, the key and the off-main search of the hint now
    /// shown (nil when none). Returns the send's answer, or nil when nothing was sent.
    ///
    /// - Parameters:
    ///   - port: the presenter's port; nil sends nothing.
    ///   - ready: whether a hint may be asked now.
    ///   - send: sends `hint.next` on the given port through the presenter's messenger and returns its answer.
    ///   - next: the key and the search of the hint after an accepted send; nil searches nothing.
    ///   - shown: called on the main actor once the hint text is kept (the presenter refreshes its guide).
    ///
    /// Cost: one send plus O(1); the search runs detached. Deterministic apart from when the search finishes.
    @discardableResult
    public func requestNext(port: ExperienceActionPort?, ready: () -> Bool,
                            send: (ExperienceActionPort) -> ActionResult,
                            next: () -> (key: Key, search: @Sendable () -> String)?,
                            shown: @escaping @MainActor () -> Void) -> ActionResult? {
        guard let port, ready() else { return nil }
        let result: ActionResult = send(port)
        guard result.isAccepted, let found = next() else { return result }
        request(key: found.key, search: found.search, shown: shown)
        return result
    }
}

extension PuzzleHintSearch where Key == PuzzleHintKey {
    /// Asks for the next hint of a puzzle core (steps 1 … 3 of the file header): nothing without `port`, without a
    /// core from `core` or while it is watching; else `send` (`hint.next` through the presenter); then, when accepted
    /// and the core read again has a ``PuzzleExperienceCore/hintKey``, `search(play, ladderLevel)` of that core's play
    /// off the main actor, and `shown` once its text is kept. Returns the send's answer, or nil when nothing was sent.
    ///
    /// - Parameters:
    ///   - port: the presenter's port; nil sends nothing.
    ///   - core: the presenter's latest core (read before and after the send).
    ///   - send: sends `hint.next` on the given port through the presenter's messenger and returns its answer.
    ///   - search: the hint sentence of a play at a ladder level (runs detached from the main actor).
    ///   - shown: called on the main actor once the hint text is kept.
    ///
    /// Cost: one send, one hint key; the search runs detached. Deterministic apart from when the search finishes.
    @discardableResult
    public func requestNext<Core: PuzzleExperienceCore>(port: ExperienceActionPort?, core: () -> Core?,
                                                        send: (ExperienceActionPort) -> ActionResult,
                                                        search: @escaping @Sendable (Core.Game.Play, Int) -> String,
                                                        shown: @escaping @MainActor () -> Void) -> ActionResult? {
        requestNext(port: port, ready: { () -> Bool in
            guard let before = core() else { return false }
            return before.watchState == nil
        }, send: send, next: { () -> (key: PuzzleHintKey, search: @Sendable () -> String)? in
            guard let after = core(), let key = after.hintKey else { return nil }
            let play: Core.Game.Play = after.play
            let level: Int = key.level
            return (key: key, search: { () -> String in search(play, level) })
        }, shown: shown)
    }
}
