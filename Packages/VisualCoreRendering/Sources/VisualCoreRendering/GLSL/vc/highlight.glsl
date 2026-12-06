// vc/highlight.glsl — VisualCore GLSL library: the selection highlight coverage of a fragment (feature R03-G06-06
// T-R03G0606-008 (agent C); research D6, D8 lift L8; contracts/interaction.md §VisualCoreRendering). Lifted from the
// two `want` blocks of Color Alchemy Spires' part `main` (R03-G05-06), so every game that highlights a part, or one
// coded element inside a merged part, shares one rule. The strength s comes from `u_highlight` and the wanted code
// from `u_highlightCode` (HighlightUniforms: −1 the whole part, c the element with vertex code c). With the rounded
// want w = floor(wantCode + 0.5) (Spires' rule), the result is min(s, 1) when s is finite and > 0 and (w < 0, −∞
// included: the whole part; or w == code), else 0; a NaN or +∞ want covers nothing. The CPU twin is
// SelectionHighlight.covered(strength:want:code:) (VisualCoreScenes); GPU parity is exact on a 4 × 4 grid of
// (strength, want, code) (HighlightUniformsTests). Cost: up to four compares, one floor and one min. Deterministic.
// No includes.
// R03-G07-06 T-R03G0706-006 (agent B; research D6, D8 lift L8): `vc_highlightCoveredRange`, the code-range form
// (first code from `u_highlightCode`, last from `u_highlightCodeHigh`; HighlightUniforms.set(_:strength:codes:)) for
// Bessel Fountain's dial highlights. With f = floor(low + 0.5) and l = floor(high + 0.5) it gives min(s, 1) when s
// is finite and > 0 and (f < 0: the whole part; or f ≤ code ≤ l with f and l finite), else 0; with low == high it
// equals `vc_highlightCovered`, which is unchanged. CPU twin: SelectionHighlight.covered(strength:low:high:code:);
// GPU parity is exact on a 4 × 4 × 4 grid (HighlightUniformsTests). Cost: up to seven compares, two floors, one min.
#ifndef VC_HIGHLIGHT_GLSL
#define VC_HIGHLIGHT_GLSL
// The highlight strength 0 … 1 of a fragment whose element code is `code` (any code for an uncoded part):
// min(strength, 1) when strength is finite and > 0 and the fragment is covered (w = floor(wantCode + 0.5) < 0: the
// whole part; otherwise w == code), else 0. A NaN, infinite, zero or negative strength gives 0, and a NaN or +∞ want
// covers nothing, as in the twin.
highp float vc_highlightCovered(highp float strength, highp float wantCode, int code) {
    if (!(strength > 0.0) || !(strength <= 3.4028235e38)) { return 0.0; }
    highp float w = floor(wantCode + 0.5);
    if (w < 0.0) { return min(strength, 1.0); }
    if (!(w <= 3.4028235e38)) { return 0.0; }
    return int(w) == code ? min(strength, 1.0) : 0.0;
}
// The highlight strength 0 … 1 of a fragment whose element code is `code` under a code-range highlight:
// min(strength, 1) when strength is finite and > 0 and the fragment is covered (f = floor(low + 0.5) < 0: the whole
// part; otherwise f ≤ code ≤ l = floor(high + 0.5)), else 0. A NaN or +∞ low or high covers nothing (unless f < 0),
// and l < f covers nothing, as in the twin. The comparison is made in float, so no non-finite value is converted to
// int.
highp float vc_highlightCoveredRange(highp float strength, highp float low, highp float high, int code) {
    if (!(strength > 0.0) || !(strength <= 3.4028235e38)) { return 0.0; }
    highp float f = floor(low + 0.5);
    if (f < 0.0) { return min(strength, 1.0); }
    if (!(f <= 3.4028235e38)) { return 0.0; }
    highp float l = floor(high + 0.5);
    if (!(l <= 3.4028235e38)) { return 0.0; }
    highp float c = float(code);
    return (f <= c && c <= l) ? min(strength, 1.0) : 0.0;
}
#endif
