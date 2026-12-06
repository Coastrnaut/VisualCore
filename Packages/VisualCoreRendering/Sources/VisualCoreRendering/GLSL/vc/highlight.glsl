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
#endif
