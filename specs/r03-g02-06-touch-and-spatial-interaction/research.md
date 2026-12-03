# Research: R03-G02-06 — Ripple Clockwork touch and spatial interaction

## §0 Audit (read 2026-12-03; signatures as found in source)

| Piece | Signature used | Finding |
|---|---|---|
| `ScenePicker.pick(touch:viewport:viewProjection:among:touchRadius:)` | `throws(ScenePickError) -> PickResult?` | nearest surface hit; screen fallback within `touchRadius` (≥ 22) for curve shapes |
| `PickShape` | `.sphere`, `.box`, `.capsule`, `.tube(CurveSamples, radius:)`, `.ribbon`, `.polytope`, `.mesh`, `.instances` | rings as closed tubes, nodes as spheres, volumes as capsules, the path as a tube, the particle as a sphere |
| `PointerEvent`, `GestureArbiter`, `BoundedOrbit`, `OrbitLimits`, `CameraGestureMap` | as audited in R03-G01-06 research §0 | the arbiter reports every move since ADR-0012 |
| `SceneControls`, `ObjectControl`, `ControlAction`; `SceneAccessibility.elements(for:in:showsResetView:handler:)`; `HUDScale` | as audited in R03-G01-06 | reused unchanged |
| `RippleClockworkSceneCompiler.ringShape` (internal) | closed tube along (A cos θ, A sin θ, V sin θ) ÷ 1,024, radius min(0.004 R, 0.1 A ÷ 1,024) | the ring plane normal is normalize(0, −V, A); the ring is moved to the gear centre at a tick |
| `ClockSceneCache.snapshot(settings:tick:…)` | rebuilds the path only on a changed setting or detail row | the preview cost bound |
| `ClockSceneFraming.camera(_:)` | yaw 0.6, pitch 0.35, distance 2.2 r, near 0.5 r, far 4 r | byte-identical to `HelixSceneFraming.camera(_:)` |
| `RippleClockworkPlay.apply(_:)` | `Result<RippleClockworkState, ActionRejected>` | turn, set, shift cost 1; undo, redo, restart free; commit checks; `staleTick` for a tick not newer |
| `RejectReason` | `unknownControl`, `stepOutOfRange`, `ratioOutOfRange`, `invalidAmount`, `budgetExhausted`, `levelEnded`, `staleTick`, `nothingToUndo`, `nothingToRedo` | 9 reasons → SC-005's 9 cases |
| Helix pieces that both games need | `HarmonicHelixInteraction.pendingTurn` (private), `HarmonicHelixPicking.dragDirection`, `HelixKeyModifiers`, `HelixKeyBinding` arrow and escape constants, `announcement` texts, `HelixSceneFraming.orbitLimits` / `camera(_:orbit:)`, the input view's touch-id allocation and `UIKeyCommand` building | lifted (D1) |

No shared piece needs a behavioural change; the lift moves code without changing its results.

## Decisions

### D1 — The shared cut (clarification 2)

- **Decision:** new shared declarations (contract in [contracts/interaction.md](contracts/interaction.md)):
  - `SteppedDrag.steps(travel:stepTravel:limit:)`: round(travel ÷ stepTravel) half away from zero, clamped to
    ±limit, 0 for non-finite input or limit < 1;
  - `ScreenAxis.direction(of:at:viewport:viewProjection:reference:foreshortening:)`: Helix's drag direction with the
    axis and reference vectors as parameters;
  - `RingTwist` with `init?(centre:axis:radius:viewport:viewProjection:eye:minimumExtent:)` and
    `travel(at:delta:)`: the signed tangential travel of a finger move around a projected ring;
  - `SceneKeyModifiers`, `SceneKeyBinding<Command>`, `SceneKeyInput` constants and `command(in:input:modifiers:)`;
  - `SceneAnnouncements`: "No moves left — undo or restart", "Nothing to undo", "Nothing to redo", "That move is not
    possible", and the two level-ended texts;
  - `SphereFraming`: `authoredCamera`, `orbitLimits`, `camera(orbit:radius:)` for a bounding sphere;
  - iOS: `ScenePointerIDs`, `SceneKeyCommands`, `SceneAccessibility.grownFrame(_:minimum:)`.
- **Helix adoption:** `HelixKeyModifiers` becomes `public typealias HelixKeyModifiers = SceneKeyModifiers`;
  `HelixKeyBinding` keeps its table, built from shared constants; `dragDirection`, `pendingTurn`, the texts, the
  framing and the view's helpers forward to the kit. The Helix transcript digest, look digest and still hashes must
  stay equal (SC-006).
- **Rejected:** a generic dial-game controller (every game's pick targets, previews and actions differ); copying
  Helix's files (owner ruling 2026-12-03).

### D2 — Thresholds come from the shared defaults

Drag start 10 pt and double tap 0.3 s (arbiter defaults); touch radius 22 pt (picker minimum); step travel 24 pt of
arc. No per-game recognizer thresholds.

### D3 — Ring twist (clarification 1)

- **Decision:** at touch-down on gear g, `RingTwist` is built from the gear centre at the touch-down tick
  (`RippleClockworkField.position(effectiveGears(level, settings)[0 ..< g], tick:)` ÷ 1,024, the same function the
  compiler moves ring g with), the axis
  n = normalize(0, −V, A), the ring radius A ÷ 1,024 and the camera eye. Its screen centre c is the projected centre;
  its extent is the largest distance from c of the projected points centre ± radius · u and centre ± radius · w (u, w
  orthonormal in the ring plane); its sense is sign(n · (eye − centre)). For each moved event with finger p and delta
  Δp, travel += sense · Δp · t̂ with t̂ = perp(p − c) ÷ |p − c| and perp(x, y) = (y, −x) (anticlockwise on a y-down
  screen). When |p − c| < 22 pt, the extent is under 22 pt, the sense is 0, or the centre is behind the camera, the
  twist is nil and the travel is the x component of the total offset. The arbiter's drag outcome supplies the deltas
  (every move since ADR-0012).
- **Rejected:** see clarification 1.

### D4 — Pickables

- Ids: rings 0 … gears − 1 (closed tubes over the compiled ring samples moved to the centre, radius = the compiled
  tube radius), nodes 100 + i (spheres), volumes 200 + i (capsules), the path 300 (tube over its world samples), the
  particle 400 (sphere). The ripple sheet is not a pickable.
- A ring whose gear has no dial and no selector still blocks; a drag from it orbits.
- `target(at:…)` returns `ClockPickTarget` `.gear(Int)`, `.blocker(ClockPartKind, Int)` or `.empty`, plus the hit
  point.

### D5 — Pending turn, shift and actions

- A twist previews `ClockPendingTurn(dial:steps:)` for the gear's dial; release sends `.turn(dial:by:tick:)` when
  steps ≠ 0. Choosing another gear discards a pending turn without a move.
- Faster and Slower (↑, ↓, custom actions, HUD buttons through the presenter later) send `.shift(selector:by: ±1)`
  immediately; a pending turn on the same gear is kept.
- `previewSettings(_ state:)` gives the state's settings with the pending turn applied modulo steps.

### D6 — The camera

`ClockSceneFraming.orbitLimits(_:)` and `camera(_:orbit:)` forward to `SphereFraming` with the bounds sphere: yaw
0.6 ± π, pitch −1.2 … 1.2, distance 1.2 r … 4 r, authored (0.6, 0.35, 2.2 r), π/3, near 0.25 r, far distance + 2 r.
`ClockSceneFraming.camera(_:)` stays byte-equal, so the R03-G02-04 and R03-G02-05 stills are unchanged.

### D7 — Highlight and preview (clarification 3)

- `ClockShading.shade(…, highlight: Double = 0)`: for the ring class only, c += highlight · role before the cap, and
  the cap is `ClockLook.highlightLuminanceCap` (0.40) when highlight > 0, else 0.25. At highlight 0 the output is
  bit-equal, so the look digest is unchanged. The GLSL gains `uniform float u_highlight;` with the same terms.
- The preview is `update(snapshot:)` with the `ClockSceneCache` snapshot at `previewSettings`.

### D8 — Keyboard and accessibility mapping (pure)

- `ClockKeyCommand`: `nextGear`, `previousGear`, `pendingUp`, `pendingDown`, `apply`, `clearPending`, `faster`,
  `slower`, `undo`, `redo`, `restart`, `check`, `resetView` (13), bound by a `SceneKeyBinding<ClockKeyCommand>` table.
- Controllable gears (a dial, a selector or both) in gear order are the Tab order and the accessibility elements
  (ids = gear index = ring pickable id). Increment and decrement: pending ±1 on dial gears, shift ±1 on
  selector-only gears.

### D9 — Refusals

The controller never applies actions; the caller reports `ActionRejected` with `rejected(_:action:state:)`, which
returns the cue (with the gear of the action) and the text: `budgetExhausted`, `nothingToUndo`, `nothingToRedo`,
`levelEnded` from `SceneAnnouncements`; `unknownControl`, `stepOutOfRange`, `invalidAmount` → "That move is not
possible"; `ratioOutOfRange` → "No faster ratio" or "No slower ratio" by the shift's sign; `staleTick` → none.

### D10 — Transcript fixtures

As R03-G01-06 D10: `SceneTests/Fixtures/interaction-transcripts.json`, schema 1, sorted keys, level id, viewport,
camera, events (pointer offsets relative to a projected ring sample, key and accessibility commands, each with its
tick), expected actions, final fingerprint and replay digest; synthetic timestamps only. The combined digest of all
transcripts is printed as `PROBE interaction-digest <hex>` and pinned.

## Amendment log (analyze, 2026-12-03)

1. **Gear colour.** `ClockColorRole` has one shared `gear` role, so the accessibility label names the gear's controls,
   not a colour (spec FR-008, data model, T-016).
2. **What moves.** Rings never spin: ring i is translated to `position(gears 0 … i − 1, tick)`, and a dial step moves
   the rider (ring i + 1 or the particle) along ring i. The twist sense follows the phase direction (x uses the
   cosine phase, y the sine phase), so an anticlockwise finger seen from +n gives +steps (spec edge case,
   counterexample 3, assumptions; research D3).
3. **Caps.** The R03-G02-01 limits are 8 gears, 12 nodes and 16 volumes, and one path cycle has at most 512 ticks;
   the pick cap is 38 pickables and the path tube ≤ 512 samples (spec clarification 5 and guardrails, plan, checklist
   CHK020). The curriculum uses at most 4 gears, 2 nodes and 4 volumes.
4. **Helix stills.** Unchanged Helix stills are proven by `PROBE input-still` hashes equal to the committed PNGs
   (T-024).

Stale assumptions to verify before implement: the shared arbiter still reports every move (ADR-0012); the
`ClockSceneCache` path rebuild count per changed setting (R03-G02-04 D4); the lit drawing's per-part uniform path
(`setLookUniforms(partClass:)`, R03-G02-05) accepts one more float without a program rebuild.

Unique mechanic and shader signature: the epicyclic phase twist (a dial step slides the rider along its ring) and
the R03-G02-05 ring thin film plus ripple-sheet spectrum, with the selected ring's highlight as one uniform.

## Amendment log (implement, 2026-12-03)

1. **Highlight hue measure (D7, SC-007).** Per pixel, the ring's hue swings with the thin film and the white specular
   (up to 72° from the gear role on the 32 × 32 twin grid with or without the highlight), so SC-007 measures the mean
   colour: at gain 0.5 the mean highlighted ring lies 5.6° from the gear role hue (the unselected ring 20.0°), the
   mean encoded luminance rises by 0.131 (tiers 0–2) and 0.156 (tier 3), and the peak stays at the 0.40 cap
   (`PROBE ring-highlight`, host run host-framing). The spec now says "within 15° of its role hue" (FR-006's wording).
2. **Shadowed name.** `ClockShading.linearColor` already had a local `highlight` (the specular term); the new
   parameter is bound as `highlight selection`, so callers still write `highlight:`.
3. **Hue in the presented still (SC-007).** Through the glow and the ripple-sheet blend the unselected ring 0 lies
   42.0° (rc-001), 50.6° (rc-042) and 42.2° (rc-081) from the gear role hue; with the highlight it lies 17.3°, 18.8°
   and 17.0°, and its encoded luminance rises by 0.139, 0.139 and 0.134 (`PROBE input-highlight`, simulator run
   interaction-27c). The 15° role bound therefore stays with the shading twin (amendment 1), and the still asserts
   that the highlight moves the ring's hue towards the role hue; the spec's SC-007 says so.
4. **Shared helpers lifted during implement (owner ruling 2026-12-03).** Besides the contract's kit, VisualCoreScenes
   gained `SceneElement.grown(minimum:viewport:)`, `GestureDeclaration.sceneDefaults`, `CameraGestureMap.standard`,
   `CameraGestureMap.kind(ofDeclaration:)` and `PickShape.curve(_:closed:radius:)`; VisualCoreUI gained
   `SceneTextSize` (it now depends on VisualCoreExperience for `HUDScale`). Ripple's picking reads the compiler's
   `ringPath(_:segments:)` and `ringTubeRadius(_:reach:)`, which the ring mesh also uses (bit-equal).
5. **Transcripts against the source (T-009 … T-020).** A ring seen exactly edge-on still projects to a segment about
   168 pt long, so its twist is nil through the zero sense, not through the 22-pt extent (the extent rule catches small
   rings); a finger nearer than 22 pt to the projected centre adds no travel (`RingTwist.travel` returns 0) and the
   transcripts keep it at least 40 pt away. Seen from behind, the sense flips, so the same screen motion turns the dial
   the opposite way and the rider still follows the finger. rc-042's and rc-081's selectors start at their last ratio,
   so the shift transcripts press Slower first where Faster would be refused. rc-042's only volume projects right of a
   390-pt viewport at the authored camera, so the volume-drag transcript uses rc-081 (first visible volume from the
   requested index). Pinned combined digest `354cec8a…b06b` (runs host-interaction-4 and host-interaction-pin agree).
6. **Helix adoption evidence (T-024).** `HelixKeyModifiers` is a typealias of `SceneKeyModifiers` (raw values equal);
   `HelixKeyBinding` keeps its public table and gains `sceneTable`; the gestures, camera map, stepped drag, drag
   direction, curve picks, framing, pointer ids, key commands, text size and grown frames come from the kit. The
   pinned interaction digest `8e33f2c0…7ead` and the look digest are unchanged (host-helix, 92 tests) and the input
   stills equal the committed PNGs on both runtimes. One whole-target run of HarmonicHelixExperienceTests fails with
   `.readback` with or without the adoption (helix-27-before): the presenter and fault suites must run in a process of
   their own, as `scripts/harmonic_helix_regression.py` already does since R03-G01-10, so the evidence is that tool's
   sim27 and sim26 parts.

