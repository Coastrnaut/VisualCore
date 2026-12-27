// TwistInputSettings — feature R03-G17-06 T-R03G1706-006 (contract
// specs/r03-g17-06-touch-and-spatial-interaction/contracts/shared.md §L3). The three tunable values that each twist
// game declared for itself, first lifted from Color Vaults (R03-G16-06: `VaultInputSettings`, `VaultInputError`). The
// type parameter is a tag: it carries the game's reason code and is never stored, so size and equality stay those of
// three numbers. Pure value code: no clock, no randomness, no UIKit.

/// The game a set of twist input settings belongs to: it gives only the reason code of a refused setting.
///
/// Range: conformers are empty enums, never instantiated. Cost: O(1). Deterministic.
public protocol TwistInputGame: Sendable {
    /// The stable reason code of a refused setting, for example "r3-g17.input". Range: fixed. Cost: O(1).
    static var inputReasonCode: String { get }
}

/// Why a twist input setting was refused. Every case carries the game's reason code.
///
/// Range: one case naming the setting and the value found. Cost: O(1). Deterministic.
public enum TwistInputError<Game: TwistInputGame>: Error, Sendable, Equatable {
    /// The setting `name` ("stepTravel", "touchRadius" or "highlightGain") is not finite or outside its range.
    case setting(name: String, value: Double)

    /// The stable reason code of every case: ``TwistInputGame/inputReasonCode``. Range: fixed. Cost: O(1).
    public var reasonCode: String { Game.inputReasonCode }
}

/// The three tunable values of a twist interaction: step travel, touch radius and highlight gain.
///
/// Range: the shared `SceneInputRanges` (8 … 64 points, 22 … 44 points, 0.0 … 1.0); every value finite. Cost: O(1).
/// Deterministic.
public struct TwistInputSettings<Game: TwistInputGame>: Sendable, Equatable {
    /// The standard settings: step travel 24 points, touch radius 22 points, highlight gain 0.5. Range: fixed. Cost:
    /// O(1). Deterministic.
    public static var standard: TwistInputSettings<Game> {
        TwistInputSettings<Game>(unchecked: 24, touchRadius: 22, highlightGain: 0.5)
    }

    /// Sweep travel per step, points of arc round the ring or of screen x. Range: 8 … 64. Cost: O(1).
    public let stepTravel: Double
    /// The picker's reach beyond a surface, points. Range: 22 … 44. Cost: O(1).
    public let touchRadius: Double
    /// The emission added to the selected object, as a factor of its role colour. Range: 0.0 … 1.0. Cost: O(1).
    public let highlightGain: Double

    /// Validated settings through `SceneInputRanges.firstRefusal`, in the order stepTravel, touchRadius,
    /// highlightGain.
    ///
    /// Range: see the type. Cost: O(1). Deterministic.
    /// - Throws: ``TwistInputError/setting(name:value:)`` for the first value not finite or outside its range.
    public init(stepTravel: Double, touchRadius: Double,
                highlightGain: Double) throws(TwistInputError<Game>) {
        let refused: (name: String, value: Double)? = SceneInputRanges.firstRefusal([
            (name: "stepTravel", value: stepTravel, range: SceneInputRanges.stepTravel),
            (name: "touchRadius", value: touchRadius, range: SceneInputRanges.touchRadius),
            (name: "highlightGain", value: highlightGain, range: SceneInputRanges.highlightGain),
        ])
        if let refused { throw .setting(name: refused.name, value: refused.value) }
        self.init(unchecked: stepTravel, touchRadius: touchRadius, highlightGain: highlightGain)
    }

    /// Settings without checks, for constants known to be in range.
    private init(unchecked stepTravel: Double, touchRadius: Double, highlightGain: Double) {
        self.stepTravel = stepTravel
        self.touchRadius = touchRadius
        self.highlightGain = highlightGain
    }
}
