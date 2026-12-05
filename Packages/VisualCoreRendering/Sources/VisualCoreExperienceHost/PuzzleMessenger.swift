// PuzzleMessenger — feature R03-G04-10, convergence task T-R03G0410-032 (FR-R03G0410-012; owner reuse ruling of
// 2026-12-03). The four round-three presenters each sent a panel or canvas action through the port the same way (clear
// the message, send, advance the tutorial on acceptance, show the refusal in words, refresh the guide) and said a
// message the same way (keep it, mirror it, refresh the guide, announce it); this is that once.
import VisualCoreExperience

/// The message line of a puzzle presenter and the way its controls send actions.
///
/// The presenter supplies, once, where a message goes (its status mirror), how the guide is refreshed and how a
/// sentence is announced; ``send(_:_:port:accepted:refusal:)`` and ``say(_:)`` then behave the same for every game.
/// Cost: O(1) plus the action and the callbacks. Deterministic.
@MainActor
public final class PuzzleMessenger {
    /// The message shown now; nil when none.
    public private(set) var message: String?
    /// The port of the last send, held weakly as the presenters held it; nil before the first or once released.
    public private(set) weak var port: ExperienceActionPort?
    /// Called with every new message (nil when cleared): the presenter mirrors it in its panel status.
    private let mirror: @MainActor (String?) -> Void
    /// Refreshes the guide from the latest state.
    private let refresh: @MainActor () -> Void
    /// Announces a sentence to assistive technologies.
    private let announce: @MainActor (String) -> Void

    /// A messenger that mirrors each message with `mirror`, refreshes the guide with `refresh` and announces a said
    /// sentence with `announce`.
    public init(mirror: @escaping @MainActor (String?) -> Void, refresh: @escaping @MainActor () -> Void,
                announce: @escaping @MainActor (String) -> Void) {
        self.mirror = mirror
        self.refresh = refresh
        self.announce = announce
    }

    /// Shows and announces `text` as the message, then refreshes the guide.
    public func say(_ text: String) {
        message = text
        mirror(text)
        refresh()
        announce(text)
    }

    /// Clears the message (mirrored) without refreshing or announcing.
    public func clear() {
        message = nil
        mirror(nil)
    }

    /// Sends `control` with `values` through `port`: clears the message, then on acceptance calls `accepted` with the
    /// control (the presenter advances its tutorial), else says `refusal`'s words when it gives any; refreshes the
    /// guide last and returns the answer.
    @discardableResult
    public func send(_ control: String, _ values: [Double], port: ExperienceActionPort,
                     accepted: (String) -> Void, refusal: (ActionResult) -> String?) -> ActionResult {
        self.port = port
        clear()
        let result: ActionResult = port.send(control, values)
        if result.isAccepted {
            accepted(control)
        } else if let text = refusal(result) {
            say(text)
        }
        refresh()
        return result
    }
}
