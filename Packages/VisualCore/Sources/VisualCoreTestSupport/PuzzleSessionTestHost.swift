// PuzzleSessionTestHost.swift — feature R03-G06-06 T-R03G0606-044 (agent H): the presenter part of the round-three
// games' session-test hosts, lifted from Color Alchemy Spires', Harmonic Archipelago's, Prism Symphony's, Harmonic
// Helix's and Ripple Clockwork's `…SessionHost` so no game keeps a sixth copy:
//   drain        every output of the input view not yet drained, in order: its feedback presented, then its play
//                actions applied; then the view and the panel are updated (`sync`);
//   apply        one play action sent to the core at its own tick; accepted: the refusal text cleared, the tutorial
//                advanced, the tick moved on; refused: the game reports the typed refusal (cue, announcement);
//   act          a control that is not a play action (level, watching, settings) sent through the game's tick rule;
//                accepted clears the refusal text; then `sync`;
//   checkpoint   `SessionCheckpoint(name:core:frame:accessibility:)` from the core digest, the frame digest and the
//                accessibility text, its PROBE line (`SessionCheckpoint.probe(code:)` with the last result code)
//                logged;
//   controlID    the control id of an object element's identifier "scene-object-<id>".
// What differed between the copies is a requirement, so every game's ticks, result codes, cues, status texts and
// PROBE lines are byte-identical: how a result reaches the core (Spires and Archipelago through `CoreDriver`, the
// others through their own core and next tick), how the tick moves after an accepted play action
// (`max(driver.tick, move.tick)` or the play's last tick + 1), how an output's feedback is presented (`[Feedback]` or
// the whole output) and how a refusal is turned into feedback (`rejected(_:)`, `rejected(_.reason)`, `.feedback`).
// Independent of `PuzzleSessionHosting` (Harmonic Helix's core is not a puzzle core): a host conforming to both gets
// its `act` and `checkpoint` witnesses from here. Platform-neutral and UIKit-free (the element identifier is passed
// as a string). Main actor only. No clock, no random source, no file access.
// R03-G09-09 T-R03G0909-005 (agent H) (research D11, lift R1): `moves(fromOutput:)`, the play actions of the
// recorded outputs from an index on, for Phase Prism, Bessel Fountain, Gradient Locksmith, Color Alchemy Spires,
// Harmonic Archipelago and Prism Symphony (their `actions(of:from:)`). Additive: existing declarations unchanged.
import Foundation
import VisualCoreExperience

/// A round-three game's session-test host as the shared presenter defaults drive it: the input view's recorded
/// outputs, the play-action mapping, the game's tick rule, its refusal presentation and its checkpoint values. The
/// game's host conforms with one-line members; `drain`, `apply`, `act` and `checkpoint` come from the extension.
@MainActor
public protocol PuzzleSessionTestHosting: AnyObject {
    /// The input view's play action (for example a turn, a place or a commit at a tick).
    associatedtype Move
    /// The input view's output: feedback and play actions.
    associatedtype Output

    /// The result code of the last action applied ("accepted" before the first).
    var lastCode: String { get set }
    /// The refusal (or spoken) text shown until the next accepted action, or nil.
    var refusalText: String? { get set }
    /// How many of `recordedOutputs` have been drained.
    var drainedOutputs: Int { get set }
    /// Every output the input view has sent, in order.
    var recordedOutputs: [Output] { get }

    /// The engine's action for a play action of the input view.
    static func experienceAction(_ move: Move) -> ExperienceAction
    /// The play actions of `output`, in order.
    func moves(of output: Output) -> [Move]
    /// Presents the feedback of `output` (records its cues, takes its announcement as the refusal text).
    func presentFeedback(of output: Output)
    /// Sends `action` to the core and returns its result (no tick bookkeeping).
    func applyToCore(_ action: ExperienceAction) -> ActionResult
    /// Moves the host's tick on after the accepted play action `move` (the game's rule).
    func advanceTick(after move: Move)
    /// Advances the tutorial step after the accepted play action `move`.
    func advanceTutorial(after move: Move)
    /// Reports the refusal of `move` the core just gave: the same play refuses it with the typed reason, which the
    /// interaction turns into feedback that is presented. Nothing when the play accepts it or there is no
    /// interaction.
    func reportRefusal(of move: Move)
    /// Sends the control `control` with `values` at the game's next tick (the game's rule) and returns the result.
    func sendControl(_ control: String, _ values: [Double]) -> ActionResult
    /// Hands the view the current snapshot, play state and next tick, and refreshes the panel.
    func sync() throws

    /// The state digest of the core as the engine computes it (builder domain the experience id).
    func coreDigest() throws -> String
    /// The SHA-256 hex of the lit frame of what the player sees now; `label` names the checkpoint in issues.
    func frameDigest(_ label: String) throws -> String
    /// The status line's text and the object elements' labels and values, "status: <text> | <label>: <value>…".
    func accessibilityValue() -> String
    /// Logs one PROBE line (default: `print`).
    func logProbe(_ line: String)
}

@MainActor
extension PuzzleSessionTestHosting {
    /// The identifier prefix of the input views' object elements: "scene-object-".
    nonisolated public static var objectElementPrefix: String { "scene-object-" }

    /// The control id in `identifier` "<prefix><id>", or nil when `identifier` is nil, lacks `prefix` or the rest is
    /// not a whole number. Cost: O(identifier length).
    nonisolated public static func controlID(identifier: String?, prefix: String = "scene-object-") -> Int? {
        guard let identifier, identifier.hasPrefix(prefix) else { return nil }
        return Int(identifier.dropFirst(prefix.count))
    }

    /// Prints `line` (the copies' PROBE output). Cost: one write to standard output.
    public func logProbe(_ line: String) {
        print(line)
    }

    /// Delivers every output not yet drained, in order (its feedback first, then each play action through `apply`),
    /// then `sync`s. Cost: one `apply` per play action and one `sync`.
    /// - Throws: `sync`'s error.
    public func drain() throws {
        while drainedOutputs < recordedOutputs.count {
            let output: Output = recordedOutputs[drainedOutputs]
            drainedOutputs += 1
            presentFeedback(of: output)
            for move in moves(of: output) { _ = apply(move) }
        }
        try sync()
    }

    /// Applies the play action `move` at its own tick. Accepted: the refusal text is cleared, the tutorial advanced
    /// and the tick moved on (in that order); refused: `reportRefusal(of:)`. The result code becomes `lastCode`.
    /// Does not `sync`. Cost: one core `apply` (two plays' `apply` on a refusal).
    @discardableResult
    public func apply(_ move: Move) -> ActionResult {
        let result: ActionResult = applyToCore(Self.experienceAction(move))
        lastCode = result.code
        if result.isAccepted {
            refusalText = nil
            advanceTutorial(after: move)
            advanceTick(after: move)
            return result
        }
        reportRefusal(of: move)
        return result
    }

    /// Sends the control `control` with `values` (`sendControl`), records the result code, clears the refusal text
    /// when accepted and `sync`s. Cost: one core `apply` and one `sync`.
    /// - Throws: `sync`'s error.
    @discardableResult
    public func act(_ control: String, _ values: [Double] = []) throws -> ActionResult {
        let result: ActionResult = sendControl(control, values)
        lastCode = result.code
        if result.isAccepted { refusalText = nil }
        try sync()
        return result
    }

    /// The checkpoint `name` of the current state (core digest, then frame digest, then accessibility text) after
    /// logging its PROBE line with `lastCode`. Cost: one digest, one frame and one accessibility read.
    /// - Throws: `coreDigest`'s or `frameDigest`'s error (nothing is logged then).
    public func checkpoint(_ name: String) throws -> SessionCheckpoint {
        let checkpoint: SessionCheckpoint = SessionCheckpoint(name: name, core: try coreDigest(),
                                                              frame: try frameDigest(name),
                                                              accessibility: accessibilityValue())
        logProbe(checkpoint.probe(code: lastCode))
        return checkpoint
    }
}

@MainActor
extension PuzzleSessionTestHosting {
    /// The play actions of every recorded output from index `start` on, in output order, each output's actions
    /// through the host's own `moves(of:)` (the games' `actions(of:from:)`). A negative `start` counts from 0; a
    /// `start` at or past the end of `recordedOutputs` gives `[]`. Never traps. Drains nothing and changes no state.
    ///
    /// Cost: one `moves(of:)` call per output read; linear in the outputs read and the moves returned.
    /// Deterministic when `moves(of:)` is.
    public func moves(fromOutput start: Int) -> [Move] {
        let outputs: [Output] = recordedOutputs
        var result: [Move] = []
        var index: Int = max(start, 0)
        while index < outputs.count {
            result.append(contentsOf: moves(of: outputs[index]))
            index += 1
        }
        return result
    }
}
