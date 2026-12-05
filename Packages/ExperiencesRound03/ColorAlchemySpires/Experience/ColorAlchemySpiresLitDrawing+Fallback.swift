// ColorAlchemySpiresLitDrawing+Fallback — feature R03-G05-10 (T-R03G0510-012, FR-R03G0510-004, research R7 and R9;
// contract specs/r03-g05-10-implementation-lock-and-device-read/contracts/api.md). The lit drawing as the shared
// `LitEffectSlot`'s `LitFallbackReporting`: it already has `fallbackReason` (set when a program, buffer or draw fails
// or the setup seam is on; the Lambert drawing then draws) and `releaseGPU()` (every lit, retired and fallback GPU
// object, rebuilt from the CPU state on the next frame), both on the main actor, so the conformance adds no member.
#if os(iOS)
import VisualCoreRendering

/// The lit drawing reports its fallback and sheds its GPU objects through the shared slot (no new member).
///
/// Cost: none added; the members' own costs (O(1) and O(parts)). Deterministic.
extension ColorAlchemySpiresLitDrawing: LitFallbackReporting {}
#endif
