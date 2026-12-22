// GoldenDrawingChecks.swift — feature R03-G09-09 T-R03G0909-007 (agent H) (research D11, lift R2): the drawing's
// own checks of one golden frame, lifted from the identical `drawingProblems(_:_:)` bodies of Phase Prism's, Bessel
// Fountain's and Gradient Locksmith's GoldenFrameTests (Phase Prism 138-151) and Color Alchemy Spires' (whose body has
// no celebration check: its state passes `celebrationFactor` nil). Harmonic Archipelago keeps its own body. The game
// reads its drawing into a `GoldenDrawingState`; the texts and their order are byte-equal to the copies. Additive:
// no existing signature or behaviour changes. Test-only. No Testing import: the helper returns the problem texts and
// the caller records them. Pure: no clock, no random source, no file access.
import Foundation
import VisualCoreExperience

/// What a game's lit drawing reports after it was set up for one golden frame: the values the golden-frame test
/// checks against the frame (see `GoldenFrameSuite.drawingProblems(label:frame:state:)`).
public struct GoldenDrawingState: Sendable, Equatable {
    /// The reason the drawing refused its scene, or nil when the scene was accepted.
    public var sceneReason: String?
    /// The reason a part is not coded, or nil when every part is coded.
    public var codeReason: String?
    /// The beat (animation tick) the drawing is at.
    public var beat: Int
    /// The quality tier of the drawing's look.
    public var tier: Int
    /// Whether the clues are drawn.
    public var cluesOn: Bool
    /// Whether a part is highlighted.
    public var highlighted: Bool
    /// The drawing's celebration factor, or nil when the game does not check it (Color Alchemy Spires).
    public var celebrationFactor: Double?
    /// Whether a camera overrides the framing camera.
    public var hasCamera: Bool

    /// A state of the given values; values are not checked. Cost: O(1).
    public init(sceneReason: String?, codeReason: String?, beat: Int, tier: Int, cluesOn: Bool, highlighted: Bool,
                celebrationFactor: Double?, hasCamera: Bool) {
        self.sceneReason = sceneReason
        self.codeReason = codeReason
        self.beat = beat
        self.tier = tier
        self.cluesOn = cluesOn
        self.highlighted = highlighted
        self.celebrationFactor = celebrationFactor
        self.hasCamera = hasCamera
    }
}

extension GoldenFrameSuite {
    /// The drawing's own problems for `frame`, each prefixed "<label>: ", in this order and only when it applies:
    /// "scene <sceneReason>", "<codeReason>", "beat <beat>, not <frame.tick>", "look tier <tier>" (tier not
    /// `frame.tier`), "the clues are on", "a part is highlighted", "celebration factor <f>, not 1" (only when
    /// `celebrationFactor` is non-nil and not 1; `<f>` is Swift's description of the Double, for example "1.5"),
    /// "a camera overrides the framing". A clean state gives `[]`.
    ///
    /// Cost: O(1) checks and at most eight strings. Deterministic.
    public static func drawingProblems(label: String, frame: GoldenFrame, state: GoldenDrawingState) -> [String] {
        var problems: [String] = []
        if let reason = state.sceneReason { problems.append("\(label): scene \(reason)") }
        if let reason = state.codeReason { problems.append("\(label): \(reason)") }
        if state.beat != frame.tick { problems.append("\(label): beat \(state.beat), not \(frame.tick)") }
        if state.tier != frame.tier { problems.append("\(label): look tier \(state.tier)") }
        if state.cluesOn { problems.append("\(label): the clues are on") }
        if state.highlighted { problems.append("\(label): a part is highlighted") }
        if let factor = state.celebrationFactor, factor != 1 {
            problems.append("\(label): celebration factor \(factor), not 1")
        }
        if state.hasCamera { problems.append("\(label): a camera overrides the framing") }
        return problems
    }
}
