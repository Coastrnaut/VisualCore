// SelectionHighlight — feature R03-G05-06 T-R03G0506-005/006 (agent B; research D8; contract
// specs/r03-g05-06-touch-and-spatial-interaction/contracts/interaction.md). The selection-highlight rule lifted from
// the four copies in Prism Symphony (`PrismSymphonyLitDrawing.setHighlight`), Ripple Clockwork
// (`RippleClockworkLitDrawing.setHighlight(gear:gain:)`), Harmonic Archipelago
// (`HarmonicArchipelagoLitDrawing.setSelection`) and Archipelago's `ArchipelagoShading.selectionCap`, so the next game
// does not copy it: a nil key, a non-finite or a non-positive gain selects nothing; otherwise the key is selected at
// min(gain, 1), and a selected part's luminance cap rises to 0.40. Pure Double arithmetic; no clock, no randomness,
// no UIKit.
//
// R03-G06-06 T-R03G0606-006 (agent B; research D8 lift L8; data-model.md; contract
// specs/r03-g06-06-touch-and-spatial-interaction/contracts/interaction.md): `raisedCap(_:)`, Color Alchemy Spires'
// `ColorAlchemySpiresShaders.highlightCap` (and the max(class cap, 0.40) of `SpireShading.linear`), and
// `covered(strength:want:code:)`, the CPU twin of the two `want` blocks of Spires' part programs (and of
// `vc_highlightCovered` in GLSL/vc/highlight.glsl): a positive strength covers the draw when the wanted code, rounded
// half up as `int(floor(u_highlightCode + 0.5))`, is negative (the whole part) or equals the pixel's code.
//
// R03-G07-06 T-R03G0706-006 (agent B; research D6, D8 lift L8; contract
// specs/r03-g07-06-touch-and-spatial-interaction/contracts/interaction.md): `covered(strength:low:high:code:)`, the
// code-range form for Bessel Fountain's dial highlights (a mode dial covers emitter codes 1 … m, a level dial
// m + 1 … m + |ℓ|) and the CPU twin of `vc_highlightCoveredRange`; with low == high it equals the single-code form.
// The single-code path above is unchanged.

/// The selected key of a scene and the strength its highlight is drawn with.
///
/// Range: `key` nil exactly when `strength` is 0; otherwise `strength` lies in (0, 1]. Cost: O(1) storage.
/// Deterministic.
public struct SelectionHighlight<Key: Equatable & Sendable>: Sendable, Equatable {
    /// The linear luminance cap of a selected part (R03-G04-06 FR-R03G0406-006; Archipelago's `selectionCap`).
    ///
    /// Range: 0.40. Cost: O(1). Deterministic.
    public static var cap: Double { SelectionHighlightCap.value }

    /// The highlight strength a gain gives.
    ///
    /// Range: 0 for a non-finite or non-positive `gain`, otherwise min(gain, 1), so 0 … 1. Cost: O(1).
    /// Deterministic.
    public static func strength(_ gain: Double) -> Double {
        guard gain.isFinite, gain > 0 else { return 0 }
        return min(gain, 1)
    }

    /// The selected key, nil when nothing is selected.
    ///
    /// Range: nil exactly when ``strength`` is 0. Cost: O(1). Deterministic.
    public private(set) var key: Key?

    /// The strength of the highlight of ``key``.
    ///
    /// Range: 0 when ``key`` is nil, otherwise in (0, 1]. Cost: O(1). Deterministic.
    public private(set) var strength: Double

    /// Nothing selected: ``key`` nil and ``strength`` 0 (the unselected picture).
    ///
    /// Range: no inputs. Cost: O(1). Deterministic.
    public init() {
        key = nil
        strength = 0
    }

    /// Selects `key` at ``strength(_:)`` of `gain`; a nil key or a zero strength (non-finite or non-positive gain)
    /// clears the selection (``key`` nil, ``strength`` 0).
    ///
    /// Range: any `gain`; the stored strength is 0 … 1. Cost: O(1). Deterministic.
    public mutating func set(_ key: Key?, gain: Double) {
        let value: Double = Self.strength(gain)
        guard let key, value > 0 else {
            self.key = nil
            strength = 0
            return
        }
        self.key = key
        strength = value
    }

    /// The highlight strength of a part keyed `key`: ``strength`` when it equals the selected ``key``, 0 otherwise.
    ///
    /// Range: 0 … 1. Cost: O(1) plus one `Key` comparison. Deterministic.
    public func strength(for key: Key) -> Double {
        guard let selected = self.key, selected == key else { return 0 }
        return strength
    }

    // MARK: Highlight cap and coverage (R03-G06-06 lift L8)

    /// The luminance cap of a highlighted class whose unhighlighted cap is `cap`: max(cap, ``cap`` 0.40); a NaN cap
    /// gives 0.40 (Swift's `max` would carry the NaN through).
    ///
    /// Range: at least 0.40 (+∞ for +∞). Cost: O(1). Deterministic.
    public static func raisedCap(_ cap: Double) -> Double {
        let lowest: Double = SelectionHighlightCap.value
        guard !cap.isNaN else { return lowest }
        return max(cap, lowest)
    }

    /// The highlight strength a draw applies to a pixel of element code `code`: ``strength(_:)`` of `strength` when
    /// it is above 0 and the wanted code w = ⌊want + 0.5⌋ is negative (the whole part) or equals `code`; 0 otherwise.
    /// The CPU twin of `vc_highlightCovered` (GLSL/vc/highlight.glsl). The comparison is made in `Double`, so no
    /// `want` traps: a NaN want covers nothing, −∞ is the whole part, +∞ matches no code.
    ///
    /// Range: 0 … 1. Cost: O(1). Deterministic.
    public static func covered(strength: Double, want: Double, code: Int) -> Double {
        let value: Double = Self.strength(strength)
        guard value > 0 else { return 0 }
        let wanted: Double = (want + 0.5).rounded(.down)
        guard wanted < 0 || wanted == Double(code) else { return 0 }
        return value
    }

    // MARK: Code-range coverage (R03-G07-06 lift L8)

    /// The highlight strength a draw covering a code range applies to a pixel of element code `code`:
    /// ``strength(_:)`` of `strength` when it is above 0 and, with first = ⌊low + 0.5⌋ and last = ⌊high + 0.5⌋
    /// (rounded half up as ``covered(strength:want:code:)``), first is negative (the whole part) or
    /// first ≤ `code` ≤ last; 0 otherwise. The CPU twin of `vc_highlightCoveredRange` (GLSL/vc/highlight.glsl).
    /// With `low` == `high` it equals ``covered(strength:want:code:)`` for every input. The comparisons are made in
    /// `Double`, so nothing traps: a NaN or +∞ `low` or `high` covers nothing (unless `low` rounds below 0: the whole
    /// part), −∞ `low` is the whole part, and a range with last < first covers nothing.
    ///
    /// Range: 0 … 1. Cost: O(1). Deterministic.
    public static func covered(strength: Double, low: Double, high: Double, code: Int) -> Double {
        let value: Double = Self.strength(strength)
        guard value > 0 else { return 0 }
        let first: Double = (low + 0.5).rounded(.down)
        if first < 0 { return value }
        let last: Double = (high + 0.5).rounded(.down)
        let at: Double = Double(code)
        guard first <= at, at <= last, last < Double.infinity else { return 0 }
        return value
    }
}

/// The non-generic home of ``SelectionHighlight/cap`` (a generic type cannot hold a static stored property).
///
/// Range: one constant. Cost: O(1). Deterministic.
enum SelectionHighlightCap {
    /// The linear luminance cap of a selected part: 0.40.
    static let value: Double = 0.40
}
