# Research: R03-G04-06 — Harmonic Archipelago touch and spatial interaction

Every decision below was checked read-only against the source on 2026-12-04. The spec's clarifications 1–6 stand;
these entries settle the remaining design choices.

## D1. Lifting the applied-count mapping out of Prism Symphony

- **Decision:** `SteppedCommit` (a pure enum in `VisualCoreScenes`) with
  `resolve(current: Int, count: Int, places: Int) -> SteppedCommit.Outcome?`, outcomes `.step(Int)` (k = ±1) and
  `.set(index: Int)` (((current + k) mod places + places) mod places); nil when k = 0, places < 2 or current is
  outside 0 ..< places. k is clamped to ±(places − 1) first.
- **Rationale:** `PrismSymphonyInteraction.commitAction`/`shifted` (R03-G03-06) holds exactly this rule; a second
  game needs it (owner reuse ruling 2026-12-03).
- **Prism proof:** `PrismSymphonyInteraction`'s public surface is unchanged; `commitAction` keeps its signature and
  maps `.step(k)` to `.turn(prism:by: k, tick:)` and `.set(index: j)` to `.set(prism:index: j, tick:)`; the pinned
  interaction digest `7c52574152606742d43407dddfeeec35140de1860ed71b92c6bafae31eb1344d` and all its tests pass
  unchanged.
- **Alternatives:** a per-game copy (rejected: duplicate logic); a closure building the action (rejected: an
  outcome value is simpler to test and `Sendable`); an outcome `.none` case (rejected: nil reads better at the call
  site and Prism already returns an optional).

## D2. Pick targets and ids

- **Decision:** pickables are the snapshot parts as `.mesh(part.mesh)`: island i → id i (0 … 7), membrane b → 100 + b,
  stone part of bridge b → 200 + b, storm → 300. A hit on island i is split by height (clarification 2): crown →
  `.control(ArchipelagoControl(island: i, kind: .phase), twist: crown ring, limit: S − 1)`, rock → `.control(…kind:
  .mode…, twist: nil, limit: n − 1)`. On an island with one adjustable control a crown hit gives the phase control, or
  the mode control when S = 1, and a rock hit gives the mode control, or `.fixedControl` (`.blocked`, cue `lockIsland`)
  when the mode is fixed; an island fixed in both gives `.selectable` (a tap selects and reads, a drag orbits). A
  membrane is `.selectable`; stones and the storm are `.blocker`; nothing is `.empty`. A control of limit 0 on an island
  whose other control is adjustable is still sent as `.control(limit: 0)` so the shared flow reports `.blocked` (cue
  `lockIsland`). The screen fallback is the shared `ScenePicker.nearestProjectedMesh` over island and membrane ids with
  radius ≥ 22; a fallback hit on an island counts as the crown when the crown is adjustable, else the rock.
- **Rationale:** each island part holds rock and crown in one mesh (R03-G04-04), so one pickable per island; the
  split keeps the merged mesh.
- **Alternatives:** separate crown pickables (rejected in clarification 2); per-stone spheres (rejected: the stone
  part already merges a bridge's stones and is drawn so).

## D3. Twist centre and sense

- **Decision:** `RingTwist(centre: world(anchor) + (0, 0.08, 0), axis: (0, 1, 0), radius: 0.42, viewport:,
  viewProjection:, eye:, minimumExtent: touchRadius)`. A nil twist uses screen +x. The sign follows from the shared
  ring (counter-clockwise about +y as seen from the eye side of +y is positive), and a phase step turns the crown
  counter-clockwise about +y (outline map (a, b, c) → (a, c, −b)), so the crown follows the finger from above; from
  below (pitch < 0) the screen sense flips with the ring, and the crown still follows.
- **Alternatives:** screen y travel (rejected: fights the orbit drag); always screen +x (rejected: a crown seen from
  above would not follow the finger).

## D4. Pending count to action

- **Decision:** D1's `SteppedCommit`; for a phase control `places` = S (the island's step count) and current = the
  island's step; for a mode control `places` = n (allowed modes) and current = the mode index. `.step(k)` →
  `.tunePhase(island:by: k)` / `.tuneMode(island:by: k)`; `.set(index: j)` → `.setPhase(island:step: j)` /
  `.setMode(island:index: j)`.
- **Checked:** `HarmonicArchipelagoPlay.apply` wraps both tunes (`wrapped(value + by, count:)` over the allowed
  modes and over S), so a tune by ±1 and the set to the wrapped place reach the same setting; the mapping is exact.

## D5. Preview and selection

- **Decision:** `previewSettings(state)` returns `state.settings` with the pending island's mode index or step at the
  pending place; the caller hands it to the drawing's `update(settings:)` (membrane states recomputed at the pending
  setting; only changed parts rebuilt through the drawing's `ArchipelagoSceneCache`). The selection is a uniform
  `u_select` (0 or `highlightGain`) per part draw; `ArchipelagoShading.linear(…, select:)` adds select · role and
  raises the island, ghost-membrane and stone caps to `ArchipelagoShading.selectionCap` = 0.40; a held
  membrane adds select · role to its uncapped emission. Select 0 is bit-equal to today's output, so the R03-G04-05
  look digest and stills stay as pinned. The name `select` avoids the existing local `highlight` (the specular).
- **Glow note:** the standard glow's soft start is 0.275 (threshold 0.55, knee 0.5), so a selected island at the
  0.40 cap glows slightly; that is intended (the selection reads at a glance) and stays under the R03-G04-05 flash
  rules: one luminance step per selection change, covered by the Reduce Flashing limiter.
- **Alternatives:** clarification 2's rejected ones.

## D6. Keyboard and accessibility

- **Decision:** `ArchipelagoKeyCommand` through `SceneKeyBinding`: nextIsland/previousIsland (Tab/⇧Tab),
  nextBridge/previousBridge (B/⇧B), phaseUp/phaseDown (→/←), modeUp/modeDown (↑/↓), modePlace(d) (1 … 8), apply
  (Return), clearPending (Escape), undo (⌘Z), redo (⇧⌘Z), restart (⌘R), check (Space), resetView (0): 16 kinds in
  23 bindings. Accessibility controls through `ObjectControl`/`SceneControls` with `ControlKind.staticElement` for
  fixed islands and bridges; frames from the part bounds, grown to 44 points. Every path ends in the same commit of
  the flow or the same action builder.
- **Alternatives:** separate per-input builders (rejected: FR-R03G0406-010 parity).

## D7. Refusal texts

- **Decision:** a fixed table: fixedIsland "Island i is fixed: mode m, step s + 1"; budgetExhausted
  `SceneAnnouncements.noMovesLeft`; levelEnded `solved` / `outOfMoves`; nothingToUndo / nothingToRedo the shared
  texts; unknownControl, amount, indexOutOfRange, stepOutOfRange `notPossible`; staleTick silent with cue none. Cues
  from R03-G04-01's `ArchipelagoCue`.

## D8. Transcript fixtures

- **Decision:** schema 1 as Prism's: pointer events located by the test from projected crown centres, rock centres
  and membrane midpoints plus offsets; key and accessibility events by command; expected action lists, final
  fingerprints and replay digests; all 16 transcripts hashed into `PROBE interaction-digest <hex>`, pinned after two
  agreeing host runs.
