// HUDScale.swift — HUD text and touch targets grow with the player's text size (feature R03-F08 T-R03F08-010;
// US5; FR-R03F08-010; SC-R03F08-007; clarification Q4).

/// The scale of a game's HUD text and touch targets for the player's text size.
///
/// Text size is a step relative to the default: 0 is the default, smaller sizes are negative (down to −3) and the
/// largest accessibility size is +8. The mapping from the platform's text sizes to steps lives in VisualCoreUI. The
/// HUD never shrinks below the default, so touch targets never drop under ``minimumTarget``.
public enum HUDScale {
    /// The smallest touch target, in points.
    public static let minimumTarget: Double = 44
    /// The largest factor used when the caller names none.
    public static let defaultMaximum: Double = 1.8

    /// The HUD scale factor for a text-size step: 1.0 for steps ≤ 0, otherwise 1 + 0.1 · step capped at `maximum`.
    ///
    /// - Parameters:
    ///   - step: The text-size step, −3…8.
    ///   - maximum: The cap on the factor, finite and within 1.0…2.0.
    /// - Throws: ``HUDScaleError/maximum(_:)`` for a maximum outside 1.0…2.0 or not finite;
    ///   ``HUDScaleError/step(_:)`` for a step outside −3…8.
    public static func factor(step: Int, maximum: Double = defaultMaximum) throws(HUDScaleError) -> Double {
        guard maximum.isFinite, maximum >= 1.0, maximum <= 2.0 else { throw HUDScaleError.maximum(maximum) }
        guard step >= -3, step <= 8 else { throw HUDScaleError.step(step) }
        if step <= 0 { return 1.0 }
        return min(maximum, 1.0 + 0.1 * Double(step))
    }

    /// The HUD touch target, in points, for a text-size step: max(44, 44 · factor).
    ///
    /// - Parameters:
    ///   - step: The text-size step, −3…8.
    ///   - maximum: The cap on the factor, finite and within 1.0…2.0.
    /// - Throws: The errors of ``factor(step:maximum:)``.
    public static func touchTarget(step: Int, maximum: Double = defaultMaximum) throws(HUDScaleError) -> Double {
        let scale: Double = try factor(step: step, maximum: maximum)
        return max(minimumTarget, minimumTarget * scale)
    }
}

/// A refused HUD scale request.
public enum HUDScaleError: Error, Sendable, Equatable {
    /// The maximum factor was outside 1.0…2.0 or not finite.
    case maximum(Double)
    /// The text-size step was outside −3…8.
    case step(Int)

    /// The stable reason code reported for every refusal.
    public var reasonCode: String {
        switch self {
        case .maximum, .step:
            return "r3-f08.hud"
        }
    }
}
