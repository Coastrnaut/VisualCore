# Contract: translucent classes of the shared lit part drawing (lift)

One contract for both gates that need it: R03-G17-05 (Photon Orchard's prism bodies) and R03-G18-05 (Wavefront Weaver's
wave shells, its clarify Q1). This file owns the public contract of `translucentClasses` and of `farToNear`. R03-G17-05
implements first and lifts (branch A) unless its T-001 finds both lines in the API baseline; R03-G18-05 adopts this
contract, `farToNear` included, at its plan step (it has a spec but no plan or contract on 2026-12-26, and its spec
names only the classes). Nothing here names a game type, and the last section holds both branches.

## Definition

A **translucent class** is a program class number named in `LitPartDrawing.translucentClasses`. Its parts are drawn
with premultiplied alpha, depth test on, depth writes off and back faces culled, in the caller's order. Every other
class is opaque and drawn exactly as before. The set is empty by default.

## Shared API

VisualCoreRendering, `LitPartDrawing.swift` (iOS, `@MainActor`), one new property:

```swift
/// The program classes drawn translucent (default none): premultiplied alpha (ONE, ONE_MINUS_SRC_ALPHA), depth test
/// LESS on, depth writes off, back faces culled (counter-clockwise fronts), in the order of `draw`'s `order` and,
/// within a class, in part order: nothing is sorted here. The fragment writes colour times opacity and the opacity.
/// Read every draw; changing it rebuilds nothing. With an empty set `draw` makes the same GL calls as before it
/// existed. Cost: O(1).
public var translucentClasses: Set<Int> = []
```

VisualCoreScenes, new file `SphereFraming+DrawOrder.swift` (pure, host-tested), one new function. Both games sort far to
near; a second private copy would break the reuse rule:

```swift
extension SphereFraming {
    /// The indices of `centres` by falling distance from `eye`, equal distances by rising index: the draw order of
    /// translucent parts. A centre with a non-finite coordinate comes first (drawn under the others).
    /// Cost: O(n log n). Deterministic.
    public static func farToNear(_ centres: [Vec3], eye: Vec3) -> [Int]
}
```

API baseline: exactly two lines, none removed:
`VisualCoreRendering | var | public var translucentClasses: Set<Int>` and
`VisualCoreScenes | func | public static func farToNear(_ centres: [Vec3], eye: Vec3) -> [Int]` (the written form is
what `check_public_api.py --update` prints). No new GLSL file, no new type, no change to `LitPart` or `draw`'s
signature.

## Semantics

1. **Order is the caller's.** Classes follow `order`, parts follow their order in `update(_:)`. A caller may draw opaque
   classes after translucent ones (R03-G18-05's node beads); they are depth tested against the opaque depth only, so a
   bead behind a shell is drawn over it.
2. **Depth mask.** For a translucent part the drawing writes `vcglDepthMask(GL_FALSE)` after the uniforms closure has
   returned (a closure may set the mask itself, as a backdrop does) and `GL_TRUE` after the part's draw. For an opaque
   part it makes no new call, so a closure that switches the mask keeps its meaning.
3. **Blend and culling** are those of `ShaderMeshRenderer.draw(blend: .premultipliedAlpha, cullBackFaces: true,
   depthTest: true)`, which enables them for that draw only. The front face is GL's default (counter-clockwise), so a
   translucent mesh must be wound outward.
4. **Colour space.** A lit fragment is fitted, sRGB-encoded and only then multiplied by its opacity:
   `out = vec4(encode(fit(c)) * a, a)`. The target is RGBA8 without an sRGB format, so the blend is
   `dst' = encode(fit(c)) * a + dst * (1 - a)` in encoded space, and the CPU twin of a composite is that one line. The
   target is cleared opaque, so its alpha stays 1.
5. **No added light.** The weights a and 1 − a sum to 1 and sRGB decoding is convex, so the linear luminance of a
   composite is at most the larger of the body's and the background's. A class capped below the glow threshold stays
   below it over anything that is below it. A fragment must not write more colour than `a` allows (no additive term).
6. **Failure and restoration.** A throw restores the depth mask, depth test, framebuffer and viewport through the
   existing `defer`; nothing is blitted.
7. **Sync.** Reordering parts through `update(_:)` compares meshes and rebuilds no renderer. Callers reorder when the
   eye or the parts change.
8. **What it does not do.** No sorting inside a mesh and no order-independent blending: the caller's parts must be
   separable by a far-to-near order (disjoint convex parts in lattice cells are), and one part shows at most its front
   faces.
   Accepted exception (2026-12-26): Wavefront Weaver's nested and crossing shells are not separable; R03-G18-05 bounds
   the order error at 13.28/255 (its research D11).

## Tests

`Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/LitPartTranslucentTests.swift` (simulator, 64 px quads,
`RenderHost.renderOffscreen`; 8-bit bounds 2/255 unless byte equality is named):

| Test | Asserts |
|---|---|
| `emptySetIsByteEqual` | three opaque parts drawn with the property never touched and with `[]` set give equal bytes, and equal the expected colours of `LitPartDrawingTests` |
| `premultipliedComposite` | opacities 0.3, 0.5 and 1 over three known opaque colours equal the twin line of semantics 4 |
| `twoLayersFarToNear` | two overlapping translucent quads in `farToNear` order equal the twin applied twice; the reversed order differs |
| `depthTestedAgainstOpaque` | a translucent quad behind an opaque one changes no pixel |
| `writesNoDepth` | an opaque quad drawn after a nearer translucent one, in the caller's order, is visible at its full colour |
| `cullsBackFaces` | a clockwise quad draws nothing; the same quad in an opaque class draws |
| `closureCannotEnableDepthWrites` | a uniforms closure that sets the mask true changes nothing |
| `stateRestored` | after a draw and after an injected throw: depth mask on, blend, cull and depth test off, framebuffer bound |
| `reorderRebuildsNothing` | `update` with the parts reversed leaves `partBuilds` unchanged |

`Packages/VisualCore/Tests/VisualCoreScenesTests/FarToNearTests.swift` (host): order of a known lattice from two eyes,
ties by index, empty and single input, a non-finite centre first, equal output on repeated calls.
`LitPartDrawingTests` stays unchanged and passes.

## Existing callers stay as they are

- Ten drawings use `LitPartDrawing` today: Bessel Fountain, Color Alchemy Spires, Color Vaults, Gradient Locksmith,
  Harmonic Archipelago, Harmonic Helix, Phase Prism, Polar Waveglass, Prism Symphony and Standing Wave Garden. None sets
  the property (`callers-no-translucent`), and with an empty set the GL calls are the same (`emptySetIsByteEqual`).
- **Color Vaults proof, on iOS 27.2:** its five stored lit stills redraw byte-equal (`compare_stills.py --limit 0`), its
  parity grids stay within 2/255 and its pinned look digest is unchanged. It is the witness because its backdrop
  switches the depth mask in the uniforms closure, as seven of the ten do:
  the one caller behaviour this lift could disturb.
- The other nine callers' stored stills are redrawn at the next simulator run of each game; no claim is made before
  that.
- The seven-step ProjectM reference regression runs in two chunks, because VisualCoreRendering changes.
- iOS 26.5 runs of `LitPartTranslucentTests` belong to the X gate of the lifting game.

## Branches

Decided at the start of implement by one read: does `docs/api/visualcore-public-api.txt` hold
`public var translucentClasses: Set<Int>` and `public static func farToNear(`? Both: branch B; none: branch A; exactly
one: stop and settle this contract first.

| | Branch A: this gate implements first (lifts) | Branch B: the other gate has lifted (adopts) |
|---|---|---|
| Shared files | edit `LitPartDrawing.swift`; new `SphereFraming+DrawOrder.swift`, `LitPartTranslucentTests.swift`, `FarToNearTests.swift`; edit the API baseline and both package READMEs | none |
| API baseline | +2 lines | +0 lines |
| Run-checks | `far-to-near`, `translucent-27`, `callers-no-translucent`, `readme-translucent`, `api`, Color Vaults' still and parity checks, `reference-1`, `reference-2` | `translucent-present` |
| Owner | one agent drafts the four Swift files; the lead installs, updates the baseline and the READMEs, runs and commits | the lead reads the API and this contract |
| Commit | lift, tests, baseline and READMEs together (in R03-G17-05 one commit with the levelled colour) | none |
| Both | the game names its classes, orders its parts, proves its own composite within 2/255, and defines no blend, cull or sort of its own (`…-no-own-pass`) | the same |

The two gates never hold `LitPartDrawing.swift` at the same time: the lead opens the edit only when no other gate has an
open task on that file. If the adopting gate needs a change to this contract, it changes here, in one commit with the
code.
