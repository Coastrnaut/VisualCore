// SelectionHighlight — feature R03-G05-06 T-R03G0506-005/006 (agent B; research D8; contract
// specs/r03-g05-06-touch-and-spatial-interaction/contracts/interaction.md). The selection-highlight rule lifted from
// the four copies in Prism Symphony (`PrismSymphonyLitDrawing.setHighlight`), Ripple Clockwork
// (`RippleClockworkLitDrawing.setHighlight(gear:gain:)`), Harmonic Archipelago
// (`HarmonicArchipelagoLitDrawing.setSelection`) and Archipelago's `ArchipelagoShading.selectionCap`, so the next game
// does not copy it: a nil key, a non-finite or a non-positive gain selects nothing; otherwise the key is selected at
// min(gain, 1), and a selected part's luminance cap rises to 0.40. Pure Double arithmetic; no clock, no randomness,
// no UIKit.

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
}

/// The non-generic home of ``SelectionHighlight/cap`` (a generic type cannot hold a static stored property).
///
/// Range: one constant. Cost: O(1). Deterministic.
enum SelectionHighlightCap {
    /// The linear luminance cap of a selected part: 0.40.
    static let value: Double = 0.40
}
