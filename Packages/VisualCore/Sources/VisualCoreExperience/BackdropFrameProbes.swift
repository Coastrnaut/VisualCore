// BackdropFrameProbes — feature R03-G04-10 T-R03G0410-002 (agent A) (research R2 L3; contract
// specs/r03-g04-10-implementation-lock-and-device-read/contracts/api.md, section "VisualCoreExperience"). The pair of
// backdrop frame probes a round-three game declares: two corners of the frame, outside the fitted scene, whose colour
// class is the backdrop's (`dark`: the lit drawing clears to black). Lifted from Harmonic Helix (top-left and
// bottom-right), Ripple Clockwork and Prism Symphony (top-left and bottom-left), whose `*FrameProbes` enums repeated
// it: the names `backdrop-<corner>`, the positions 0.02 and 0.98, the probe order and the manifest expectations stay
// byte-identical. `FrameProbe` is part of every build, so this type is too.
import Foundation

/// Two backdrop probes of a frame: the corners, their names, positions and the expected colour class (research R2 L3).
///
/// The presenter's `probes(_:)` returns ``frameProbes`` once the real scene has drawn a frame, and the manifest's
/// `hero` and Graphics scenarios expect ``probes``: the runner compares a manifest probe with the colour class it reads
/// at the presenter's probe of the same name. Cost: O(1) per member. Deterministic.
public struct BackdropFrameProbes: Sendable, Equatable {
    /// A corner of the frame, inset by ``inset`` from both edges; y is measured from the top, as `FrameProbe`'s.
    ///
    /// Cost: O(1).
    public enum Corner: String, CaseIterable, Sendable {
        /// The top-left corner, (0.02, 0.02).
        case topLeft = "top-left"
        /// The top-right corner, (0.98, 0.02).
        case topRight = "top-right"
        /// The bottom-left corner, (0.02, 0.98).
        case bottomLeft = "bottom-left"
        /// The bottom-right corner, (0.98, 0.98).
        case bottomRight = "bottom-right"

        /// The probe name: `backdrop-` and the raw value, for example "backdrop-top-left". Cost: O(1).
        public var name: String { "backdrop-" + rawValue }

        /// The horizontal position: ``BackdropFrameProbes/inset`` on the left, ``BackdropFrameProbes/farEdge`` on the
        /// right. Cost: O(1).
        public var x: Double {
            switch self {
            case .topLeft, .bottomLeft: BackdropFrameProbes.inset
            case .topRight, .bottomRight: BackdropFrameProbes.farEdge
            }
        }

        /// The vertical position from the top: ``BackdropFrameProbes/inset`` at the top,
        /// ``BackdropFrameProbes/farEdge`` at the bottom. Cost: O(1).
        public var y: Double {
            switch self {
            case .topLeft, .topRight: BackdropFrameProbes.inset
            case .bottomLeft, .bottomRight: BackdropFrameProbes.farEdge
            }
        }
    }

    /// The near-edge position of a corner probe: 0.02.
    public static let inset: Double = 0.02
    /// The far-edge position of a corner probe: 0.98 (written as a literal, as the games wrote it).
    public static let farEdge: Double = 0.98

    /// The first probe's corner (the first in ``frameProbes``).
    public let first: Corner
    /// The second probe's corner.
    public let second: Corner
    /// The colour class both probes show.
    public let colorClass: FrameColorClass

    /// A pair of the corners `first` and `second` showing `colorClass` (default `dark`). Two equal corners give one
    /// entry in ``probes`` and two equal entries in ``frameProbes``; no game declares that. Cost: O(1).
    public init(_ first: Corner, _ second: Corner, colorClass: FrameColorClass = .dark) {
        self.first = first
        self.second = second
        self.colorClass = colorClass
    }

    /// The colour class both probes expect, as the raw value a manifest stores, for example "dark". Cost: O(1).
    public var expected: String { colorClass.rawValue }

    /// The probes a scenario expects: probe name → colour class. Cost: O(1).
    public var probes: [String: String] { [first.name: expected, second.name: expected] }

    /// The probes the presenter declares, first then second, at their corners' positions. Cost: O(1).
    public var frameProbes: [FrameProbe] {
        [first, second].compactMap { FrameProbe(name: $0.name, x: $0.x, y: $0.y, expected: expected) }
    }
}
