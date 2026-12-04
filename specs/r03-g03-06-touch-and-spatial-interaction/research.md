# Research: R03-G03-06 — Prism Symphony touch and spatial interaction

Every decision below was checked read-only against the source on 2026-12-04. The spec's clarifications 1–8 stand;
these entries settle the remaining design choices.

## D1. Lifting the twist flow out of Ripple Clockwork

- **Decision:** `TwistControlGesture<Control: Hashable & Sendable>` in `VisualCoreScenes` holds the phase machine
  that is today private to `RippleClockworkInteraction` (`Phase` idle, gearPress, twisting, press, cameraDrag, pinch,
  explaining, inert; `process`, `processDrag`, `advance`, the pointer list and the arbiter). The game supplies a
  `TwistTarget<Control>` at touch-down and an `ended: Bool` per event, and reads a `TwistGestureOutput<Control>`.
  The camera map, orbit and arbiter live inside the flow; the game reads `orbit` and may reset it.
- **Rationale:** the two games share every branch of the machine; only the pick, the action built from a commit,
  the texts and the preview differ. The owner's reuse ruling of 2026-12-03 asks that a helper a second game would
  copy is lifted.
- **Ripple proof:** Ripple keeps `RippleClockworkInteraction`'s public surface (init, `camera`, `previewSettings`,
  `handle`, `select`, `time`, `cancel`, `rejected`, `selection`, `pending`, `orbit`); its pinned interaction digest
  `354cec8a26c1629a4d6a01a942921669d3d3e877cdcc5dac8ed5a781ea34b06b` and all its tests must pass unchanged.
- **Alternatives:** copy the machine (rejected: duplicate logic); a protocol with hooks the game implements
  (rejected: state and ordering still per game, harder to pin); a stored target callback (rejected: a stored closure
  makes the flow non-`Equatable` and non-`Sendable`; the contract's `target` is a non-escaping argument, called once
  per touch-down and never kept).

## D2. Pick targets and ids

- **Decision:** pickables are the scene parts as `.mesh(part.mesh)`: prism p → id p (0 … 23), ring j → 100 + j,
  voice v → 200 + v, links → 300. The target is `.prism(p)` for an adjustable prism, `.fixedPrism(p)`, `.ring(j)`,
  `.blocker(kind)` for voices and links, `.empty`. The screen fallback (`ScenePicker.pick(touch:…)`, radius ≥ 22)
  applies to every pickable.
- **Rationale:** each prism part already holds every occurrence and bridge of its prism (R03-G03-03), so a mesh hit
  names the prism directly and shared prisms twist together.
- **Alternatives:** per-occurrence capsules (rejected: shared prisms would need a mapping, glass edges would differ
  from the drawn polygon); `.instances` (rejected: the parts are not instanced).

## D3. Twist centre and sense

- **Decision:** the occurrence touched is the `PrismSceneLayout.centres` entry of prism p nearest (in world distance)
  to the pick point; the twist is `RingTwist(centre: that centre, axis: (1, 0, 0), radius: the prism's circumradius,
  viewport:, viewProjection:, eye:, minimumExtent: touchRadius)`. A nil twist, or a touch-down within the touch radius
  of its centre, uses screen +x.
- **Rationale:** the setting turns the n-gon about +x, so the polygon follows the finger only for travel around that
  axis; the axis points mostly across the screen at the authored yaw 0.6, so many occurrences are near end-on and the
  fallback matters (pre-mortem).
- **Alternatives:** always screen +x (rejected: a twist would not follow the polygon when seen end-on-ish but not
  fully); screen y (rejected: fights the orbit drag).

## D4. Pending count to action

- **Decision:** clarification 1; the flow's `SteppedDrag.steps(travel:stepTravel:limit: n − 1)`; the commit builds
  `.turn(prism:by:tick:)` for k = ±1, otherwise `.set(prism:index: ((i + k) mod n + n) mod n, tick:)`.
- **Alternatives:** clarification 1's rejected ones.

## D5. Preview and highlight

- **Decision:** `previewSettings(state)` returns `state.settings` with prism p at the pending index; the caller
  compiles it through `PrismSceneCache.snapshot(settings:tier:budget:)` (one prism part rebuilt or reused). The
  highlight is a uniform `u_highlight` (0 or `highlightGain`) set per part draw; `PrismShading.shade(…, highlight:)`
  adds highlight · role emission and raises the cap to `PrismLook.highlightLuminanceCap` = 0.40; highlight 0 is
  bit-equal to today's output, so the R03-G03-05 look digest and stills stay as pinned.
- **Alternatives:** clarification 3's rejected ones.

## D6. Keyboard and accessibility

- **Decision:** `PrismKeyCommand` (14 kinds, 22 bindings) through `SceneKeyBinding`; digits 1 … 9 map to `.place(d)`, refused
  with no text for d > n. Accessibility controls through `ObjectControl`/`SceneControls`; frames from
  `SceneControls.elements(pickables:viewProjection:viewport:)` grown by `SceneElement.grown(minimum: 44, …)`.
  Every path ends in the same `commit(k)` of the flow or the same action builder.
- **Alternatives:** separate per-input action builders (rejected: FR-R03G0306-010 parity).

## D7. Refusal texts

- **Decision:** a fixed table: fixedPrism "Prism p is fixed: transfer +δ" (US5 AC2); budgetExhausted
  `SceneAnnouncements.noMovesLeft`; levelEnded `solved` / `outOfMoves`; nothingToUndo / nothingToRedo the shared
  texts; unknownControl, indexOutOfRange, invalidAmount `notPossible`; staleTick silent with cue
  none. Cues from R03-G03-01's `RejectCue`.

## D8. Transcript fixtures

- **Decision:** schema 1 as Ripple's: pointer events located by the test from projected occurrence centres plus
  offsets, key and accessibility events by command; expected action lists, final fingerprints and replay digests;
  all transcripts hashed into `PROBE interaction-digest <hex>`, pinned after two agreeing host runs.
