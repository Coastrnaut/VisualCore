// PuzzleMessenger+Moves — feature R03-G06-10 T-R03G0610-003 (agent B) (FR-R03G0610-012; research R2 Q4; analysis
// amendment A2: `ExperienceActionPort` is a final class of this module, so the move loop lives here). The move loop
// of `deliver(_:from:)` that Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago and Color Alchemy
// Spires wrote the same way:
//
//   for move in output.actions {
//       guard let port else { break }
//       let sent = Self.control(for: move)
//       let result: ActionResult = send(sent.control, sent.values, port: port, explainPlayRefusal: false)
//       if !result.isAccepted, let feedback = rejection(result, move: move, source: source) { present(…) }
//   }
//
// The port is read again before every move (the presenters' weak `port`), a missing port ends the loop, and the
// refusal hook is called only for a refused move. No clock, no random source.
import VisualCoreExperience

extension PuzzleMessenger {
    /// Sends `moves` in order through the port `port` reads: each move's control and values (`control`) are sent with
    /// `send`, and a move whose answer is not accepted is handed to `refused` with that answer. The port is read
    /// before every move; when it is nil the remaining moves are not sent.
    ///
    /// - Parameters:
    ///   - moves: the interaction's actions, in order.
    ///   - port: the presenter's port, read before each move (an autoclosure over its weak `port`).
    ///   - control: the control and values of a move (the game's `control(for:)`).
    ///   - send: the presenter's send of a control with values through a port (its `send(_:_:port:…)` with the play
    ///     refusal left to the interaction).
    ///   - refused: the presenter's reaction to a refused move (its `rejection` and `present`).
    ///
    /// Cost: O(moves) plus the callbacks. Deterministic.
    public static func sendMoves<Move>(_ moves: [Move], port: @autoclosure () -> ExperienceActionPort?,
                                       control: (Move) -> (control: String, values: [Double]),
                                       send: (String, [Double], ExperienceActionPort) -> ActionResult,
                                       refused: (ActionResult, Move) -> Void) {
        for move in moves {
            guard let held = port() else { break }
            let sent: (control: String, values: [Double]) = control(move)
            let result: ActionResult = send(sent.control, sent.values, held)
            if !result.isAccepted { refused(result, move) }
        }
    }
}
