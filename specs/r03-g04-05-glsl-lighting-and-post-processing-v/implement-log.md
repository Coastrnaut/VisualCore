# Implement log: R03-G04-05

Amendments found while implementing, each applied to the documents named.

- **I1 (2026-12-04, T-004/T-005):** research D2 gave `maxStep` as core · 2π (wave ÷ length + rhythm) ÷ P "for a
  position change of at most one length per period". At a fixed position both phases move 1 ÷ P per beat whatever
  the length and |sin a − sin b| ≤ |a − b|, so the bound is |core| · 2π (|wave| + |rhythm|) ÷ P; the length version is
  smaller than the real change for length > 1 and the test would fail. Agent B's draft uses the correct bound (the
  same as Prism Symphony's `voiceGain` documentation); research D2 and T-004 are corrected.
- **I2 (2026-12-04, T-010/T-011):** research D4 capped the whole island colour at 0.26 after adding rock shade; a
  lit rock and crown then both reach the cap and "crown brighter than rock under the same normal" fails. The island is
  now capLuminance(role · base + spec, 0.26) · (rockShade + (1 − rockShade) · flag): the cap applies to the crown and
  the rock is 0.30 of it, so the crown is brighter and both stay ≤ 0.26. Swift twin and GLSL agree (`look-parity`);
  research D4 and plan §Implementation decisions are corrected.
- **I3 (2026-12-04, T-014/T-015):** the strip layout verified in the R03-G04-04 source: body ring i is vertices
  i · (n + 1) … i · (n + 1) + n; with caps the start cap (centre and n ring vertices) follows at m · (n + 1), the end
  cap at (m + 1) · (n + 1); total (m + 2) · (n + 1), not (M + 1 + 2) · (sides + 1) as plan §Analysis amendments
  feared. `membrane` takes a part or a mesh with its bridge index (`membrane(_:bridge:values:sides:)`), so the refusal
  names the bridge; data-model.md updated.
- **I4 (2026-12-04, T-009/T-021):** the encoding has a shading-constants line between the header and the tier lines
  (the caps, albedos, ghost colour, rock shade and storm rim colour are part of the look), so `encoded()` has 6
  lines (7 pieces with the final empty one); data-model.md updated. Digest
  5671f2b773a24f08751967f1987ac8e03a5047caa624d9263f9984729c27eb18, equal in host-look-2, host-look-3 and
  host-look-pin and in the iOS 27.2 parity run.
- **I5 (2026-12-04, T-010):** tolerances: luminance caps are asserted within 1e-9 (the fit and encode round); ghost
  monotonicity in v is asserted on luminance only (a channel may fall while the grey mix rises); the twin's sky
  ambient uses the light's +z up while the world is y-up, matching `LitShading`.
