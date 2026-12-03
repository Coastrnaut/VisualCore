# Research: R03-G01-06 — Harmonic Helix touch and spatial interaction

## §0 Audit of the shared pieces (read 2026-12-03; signatures as found in source)

| Piece | Signature used | Finding |
|---|---|---|
| `ScenePicker.pick(touch:viewport:viewProjection:among:touchRadius:)` | `throws(ScenePickError) -> PickResult?` | nearest surface hit along the ray; with no hit, a screen fallback within `touchRadius` (≥ `minimumTouchRadius` = 22) for curve shapes |
| `Pickable(id:shape:)`, `PickShape.tube(CurveSamples, radius:)`, `.mesh(Mesh)` | — | tubes are exact for round joints; meshes are two-sided triangles |
| `PointerEvent(id:phase:location:timestamp:)`, `PointerPhase` began/moved/ended/cancelled | — | the shared event type of every round-two controller |
| `GestureArbiter(_ declarations:)`, `handle(_:) -> [GestureOutcome]`, `tick(now:)`, `cancelAll()` | — | one owner per touch; default thresholds: tap ≤ 10 pt and 0.3 s, double tap 0.3 s and 30 pt, drag from 10 pt, pinch, rotate |
| `OrbitLimits(yaw:pitch:distance:target:authoredYaw:authoredPitch:authoredDistance:fovY:)`, `BoundedOrbit` | `orbit(dYaw:dPitch:)`, `setDistance(_:)`, `reset()`, `isMoved`, `camera` | `camera` keeps the `OrbitCamera` default near and far |
| `CameraGestureMap(yawPerPoint:pitchPerPoint:enabled:)`, `apply(_:kind:to:)` | π/600 per point | maps drag and pinch outcomes onto the orbit |
| `SceneControls`, `ObjectControl(kind: .adjustable, actions:)`, `ControlAction` | `elements(pickables:viewProjection:viewport:)` | one element per control, frames from the pickable's projected bounds |
| `SceneAccessibility.elements(for:in:showsResetView:handler:)`, `containerActions` | iOS | adjustable → increment and decrement; named actions → custom actions; "Reset view" id −1 |
| `HUDScale.touchTarget(step:)` | 44 pt × factor | Dynamic Type scaling |
| `HarmonicHelixSceneCompiler.worldSamples(_:spiral:steps:spinTick:)` (internal), tube radius 0.12 | — | the same samples the spiral tube is built from |
| `HelixSceneFraming.camera(_:)` | yaw 0.6, pitch 0.35, distance 2.2 r, near 0.5 r, far 4 r | the authored view |
| `HarmonicHelixPlay.apply(_:)` | `Result<HarmonicHelixState, ActionRejected>` | turn and set cost 1 move; undo, redo, restart, commit free; `staleTick` for a tick not newer |
| `HarmonicHelixLitDrawing.update(snapshot:)`, `setLook(_:)`, `partBuilds` | — | rebuilds only parts whose mesh changed |

No shared piece needed a change at planning. At implement, the arbiter showed a defect, and it was fixed under
[ADR-0012](../../docs/decisions/ADR-0012-arbiter-reports-every-move.md) (D1, amendment 2).

## Decisions

### D1 — The controller is a state machine on pointer events, with the arbiter inside

- **Decision:** `HarmonicHelixInteraction` takes `PointerEvent`s. It picks once on the first `began`, using the
  touch-down snapshot and camera, and feeds every event to a `GestureArbiter` with these declarations:

  | Declaration | Kind | Priority | Pointers |
  |---|---|---|---|
  | `pinch` | pinch | 4 | 2 |
  | `double` | double tap | 3 | 1 |
  | `tap` | tap | 2 | 1 |
  | `drag` | drag | 1 | 1 |

  The pick result decides what a drag means: a dial drag from a spiral, a camera drag otherwise.
- **Rationale:** it reuses the shared timing and ownership rules and matches the round-two controllers (for example
  Starlit Cartouche).
- **Rejected:** UIKit gesture recognizers in the controller (not host-testable); a private recognizer set (a
  duplicate of the arbiter).
- **Amendment 2 (implement, 2026-12-03):** the host transcripts showed the pending turn one step behind the finger.
  The shared arbiter reported only the first `changed` move of a drag or pinch (its owner stays in `changed`, and
  outcomes were emitted only on a state change). Per the spec's rule for shared pieces, the fix came with a failing
  test and an ADR: [ADR-0012](../../docs/decisions/ADR-0012-arbiter-reports-every-move.md). The arbiter now reports
  every move; the controller is unchanged.

### D2 — Thresholds come from the shared defaults

- **Decision:**
  - drag start 10 pt and double tap 0.3 s, the arbiter's defaults;
  - touch radius 22 pt, the picker's minimum;
  - step travel 24 pt.
  The spec's earlier "slop 12 pt" is corrected to the shared 22 pt (spec amended).
- **Rejected:** per-game recognizer thresholds (a fork of shared timing).

### D3 — Drag direction (clarification 1)

- **Decision:**
  - At touch-down, project the hit point p and p + ẑ, and p + x̂, with the touch-down view-projection to points.
  - The drag direction u is the normalized screen difference of the ẑ pair, unless its length is below 0.25 × the x̂
    pair's length; then u = (1, 0).
  - The pending steps are round((location − downLocation) · u / 24), clamped to ±(steps − 1).
  - For a fallback pick (no surface point), p is the spiral sample nearest to the ray.
- **Rationale:** the braid rises along world z (`z = k · rise`, R03-G01-01), and a phase change rolls each spiral
  along it.

### D4 — Pickables

- **Decision:**
  - spiral s → `.tube(CurveSamples(worldSamples), radius: 0.12)` with id s;
  - ring r → `.mesh` with id 100 + r;
  - volume v → `.mesh` with id 200 + v;
  - start markers are not pickable.
  A degenerate spiral (one distinct point) becomes a `.sphere` of radius 0.12. Rings and volumes take part in the
  depth test only to block what lies behind them.
- **Rationale:** the tube shape is exact for the drawn tube and gives the curve fallback.
- **Rejected:** the spiral mesh (no fallback, and 30× the triangle tests).

### D5 — The pending turn and actions

- **Decision:** one pending (dial, k) at a time.
  - **Turn intents (drag release, Return, accessibility activate):** send `.turn(dial:by:k, tick:)` when k ≠ 0, then
    clear the pending turn.
  - **Pending turn while another dial is chosen:** choosing another dial (tap or Tab) discards the pending turn
    first, without spending a move.
  - **Undo, redo, restart and check:** clear the pending turn, then send their action.
  - **Ticks:** come from the caller (`tick:` parameter on every input).
- **Rationale:** spec FR-009, the same cost for every input method.
- **Rejected:** applying on every arrow press (counterexample 2); applying the pending turn on dial change (a
  surprise move).

### D6 — The camera

- **Decision:** `HelixSceneFraming.orbitLimits(_:)` (new, pure) gives:
  - **Target:** the bounds centre.
  - **Authored view:** yaw 0.6, pitch 0.35, distance 2.2 r.
  - **Yaw:** 0.6 ± π.
  - **Pitch:** −1.2 … 1.2.
  - **Distance:** 1.2 r … 4 r.
  - **Field of view:** π/3.
  `HelixSceneFraming.camera(_:orbit:)` builds the drawing camera from the orbit with near = 0.25 r and far =
  distance + 2 r, so nothing is clipped at any allowed distance. The authored camera stays byte-equal: the R03-G01-04
  and R03-G01-05 stills are unchanged.
- **Rejected:** `BoundedOrbit.camera` as is (its default near and far would clip at 1.2 r).

### D7 — Highlight and preview (clarification 3)

- **Decision:**
  - **Highlight:** a `u_highlight` float uniform per part draw, 1.0 except `highlightRim` (1.3) on the selected
    spiral's tube. It multiplies the spiral emission, rim and core (amendment 1). The twin `HelixShading.shade`
    gains `highlight: Double = 1`, so existing calls are unchanged and the look digest is unchanged.
  - **Preview:** `HarmonicHelixLitDrawing.update(snapshot:)` with the snapshot at steps + pending (a
    `HelixSceneCache` per level, R03-G01-04). Changes are coalesced: the presenter calls update once per frame.
- **Rejected:** see clarification 3.
- **Amendment 1 (implement, 2026-12-03):** the first draft multiplied the rim term only. On the iOS 27.2 simulator
  the spiral-0 mean luminance then rose by 0.034 … 0.035 on hh-001, hh-061 and hh-081, short of SC-007's 0.05,
  because the rim lights only the silhouette of a thin tube. The factor now multiplies the whole emission
  `rim + core · facing`. The same run then measured a rise of 0.108 … 0.121, a hue shift of at most 1.3°, a parity
  grid error of 0/255, and unchanged R03-G01-05 lit tests. At factor 1 the output stays bit-equal, so the look
  digest is unchanged.

### D8 — Keyboard and accessibility mapping (pure)

- **Decision:** `HelixKeyCommand` is a closed enum:
  - `nextDial`, `previousDial`;
  - `pendingUp`, `pendingDown`, `apply`, `clearPending`;
  - `undo`, `redo`, `restart`, `check`;
  - `resetView`.
  A static table maps it to UIKit input strings and modifiers. Accessibility commands use the same enum. The
  `SceneControls` for the dials use ids 0 … dials − 1 (equal to the spiral pickable id of the dial's spiral) and the
  named actions "Undo", "Redo", "Restart", "Check".
- **Rationale:** the touch, keyboard and VoiceOver paths meet in one function, so parity holds by construction and is
  proved by transcripts.

### D9 — Refusals

- **Decision:** the controller never applies actions. It returns them, and the caller applies them and reports
  `ActionRejected` back with `rejected(_:)`. That gives a `HelixFeedback` (cue, announcement text per
  `RejectReason`) and leaves the selection and pending turn as they were before the intent.
- **Rationale:** truth stays in the Core. The transcript harness in tests plays both roles.

### D10 — Transcript fixtures

- **Decision:** the fixtures are JSON test resources in `SceneTests/Fixtures/interaction-transcripts.json` (schema 1,
  sorted keys). Each entry holds:
  - level id;
  - viewport;
  - camera ("authored");
  - events: pointer, key or accessibility, each with its tick;
  - expected actions and final fingerprint.
  The replay digest of R03-G01-02 is computed from the applied action list and pinned per transcript. Synthetic
  timestamps only.

## Amendment 3 (convergence, 2026-12-03): the dial of a spiral

The spec writes d(s) for the dial a drag on spiral s turns but did not define it, and several dials may share one
spiral. The implementation rule is now recorded in data-model.md §"Dial of a spiral, d(s)":

- a drag turns the selected dial on that spiral, else its lowest dial;
- a repeated tap cycles through the spiral's dials;
- a spiral without a dial is empty space;
- accessibility frames are keyed by dial through `dialPickables`.

Rejected:

- one dial per spiral by fiat (the curriculum has shared spirals);
- a drag that turns every dial on the spiral (more than one action per gesture).

## Observation at implement (2026-12-03)

The interaction-27 and interaction-26 runs ran in parallel. Both wrote every still of the experience tests into
`stills-input/<runtime>`, the R03-G01-05 lit stills included. The five lit by-products of the iOS 27.2 run differed
in bytes from the stored `stills-lit/ios27`; the iOS 26.5 ones were identical. The by-products were deleted before
their pixels were measured, so the size of the difference is unknown. Two sequential reruns on iOS 27.2 (the lit
still suite alone, then the whole experience test target) reproduced all five stored lit stills at 0/255 and the
input stills `hh-001-select` and `hh-061-preview` byte for byte. Measure stills from a run whose by-products are
kept, and investigate any repeat before trusting a single parallel run.

