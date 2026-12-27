// GhostTrail.swift — R03-G20-05 lift (clarify Q1; CLAUDE.md rule 13). The weights of an echo stack: the whole run of a
// body drawn as one echo per tick, fading with the distance from the present and never vanishing. GPU twin
// `vc/ghosttrail.glsl` (VisualCoreRendering).
import Foundation

/// The weights of a stack of echoes, one per tick, around a real-valued present.
///
/// Range: stated per function. Cost: O(1) per call. Deterministic: pure arithmetic, no time and no state.
public enum GhostTrail {
    /// min(1, ghostFloor + (1 − ghostFloor) · fade · opacity), `fade` from `SurfaceShading.ghostFade`.
    ///
    /// Range: `ghostFloor` 0 … 1 and `opacity` ≥ 0 give a value in `ghostFloor` … 1, non-increasing in `age`. An age,
    /// life or curve that the shared fade refuses gives `ghostFloor`. Cost: one power. Deterministic.
    public static func weight(age: Double, life: Double, curve: Double, ghostFloor: Double, opacity: Double) -> Double {
        let fade: Double
        do {
            fade = try SurfaceShading.ghostFade(age: age, life: life, curve: curve)
        } catch {
            fade = 0
        }
        return min(1, ghostFloor + (1 - ghostFloor) * fade * opacity)
    }

    /// max(0, 1 − |tick − present|): 1 on the present, linear to 0 one tick away; the two echoes around a present
    /// between two ticks sum to 1. Range: 0 … 1. Cost: O(1). Deterministic.
    public static func presence(tick: Int, present: Double) -> Double {
        max(0, 1 - abs(Double(tick) - present))
    }

    /// clamp(present − tick, 0, 1): 0 at and after the present, 1 from one tick before it, linear between. Range:
    /// 0 … 1. Cost: O(1). Deterministic.
    public static func past(tick: Int, present: Double) -> Double {
        min(max(present - Double(tick), 0), 1)
    }

    /// The tick of an echo vertex at `coordinate` of a stack whose tick t lies at `origin` + t · `pitch`:
    /// floor((coordinate − origin) ÷ pitch + 0.5).
    ///
    /// Range: any finite coordinate and origin, any finite non-zero pitch of either sign; exact while an echo reaches
    /// less than half a pitch from its centre. The caller owns the scalar: an axis (z, y) or a computed one (a plan
    /// radius). −1 (no tick) when the result is not finite or lies outside Int32. Cost: O(1). Deterministic.
    public static func tick(at coordinate: Double, origin: Double, pitch: Double) -> Int {
        let band: Double = ((coordinate - origin) / pitch + 0.5).rounded(.down)
        return Int32(exactly: band).map { Int($0) } ?? -1
    }
}
