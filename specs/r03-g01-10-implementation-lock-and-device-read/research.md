# Research: R03-G01-10 — Harmonic Helix packaging

All items resolved 2026-12-03 from the repository (read-only inspection); no open NEEDS CLARIFICATION.

## R1 Candidate registration, not integration

- **Decision:** link `ExperiencesRound03` into the app target and list Harmonic Helix in
  `ExperienceRegistry.candidates`; X-R03-G01's follow-through moves it to `all` and flips `available`.
- **Rationale:** `verify_experiences.py` (the X gate's driver) opens experiences through their registration and
  scenario manifest; round-two games were candidates from their feature 3 (e.g. commit c07fd6b71). `candidates` is
  empty today, so the path is proven by `AppModelTests.testTheCandidatesArgumentMakesTheCandidatesAvailable…`.
- **Alternatives:** link only at X (the X gate would have no candidate to verify; rejected); integrate now (makes a
  premium experience available before its gate; rejected).

## R2 Presenter as an adapter

- **Decision:** one `HarmonicHelixPresenter` wrapping `HarmonicHelixLitDrawing` (draw), `HarmonicHelixInputView`
  with `HarmonicHelixInteraction` (pointer and panel), `HarmonicHelixGuideView` and `HarmonicHelixLevelListView`
  (wrapped with `UIViewRepresentable` in `makeControls`).
- **Rationale:** these pieces are proven by R03-G01-04 … 09's simulator tests; the presenter only routes. Starlight
  Surveyors' presenter is the model for the shell contract (mirror of the core, summary, probes).
- **Alternatives:** a SwiftUI rewrite of the panel (duplicates R03-G01-06/07; rejected).

## R3 Scenario set and level reach

- **Decision:** 141 scenarios. Acceptance rows S001 … S080 keep their archived condition (load/reset, win, failure,
  undo/redo, …) and title (with the archived level and seed as text) but run on the levels reachable from the fresh
  opening in at most four certified wins (hh-001 … hh-005, row r on level (r − 1) mod 5 + 1, prior levels won by
  their certified witnesses and `play.commit`, then `level.open`). Fault cases F001 … F050 become logic-invariant
  scenarios: the case's level-analog (same rule) at the case's tick count, the mutation's control-level part where one
  exists (a zero turn, an out-of-range or fractional value for "NaN input payload", since JSON carries no NaN, an undo
  past the stack, a locked `level.open` for "level catalog mismatch"), and the expectation that the digest after the
  injection point equals the digest without it, or that the refusal is typed. GL-side mutations (context recreation,
  lost surface, shader variant failure, memory warning, thermal tier switch, rotation) are exercised in
  `HarmonicHelixFaultTests` on the simulator, one test per kind, named by its case ids.
- **Rationale:** `audit_content` counts `acceptance-*` and `fault-*` names against the planning catalog (80, 50).
  Every seed prepares hh-001 (R03-G01-08) and the checked restore refuses a saved locked level, so a seed-chosen
  opening would break completed work; reaching level 50 in a script costs ~49 wins and would push 130 scenarios
  towards the 4 MiB manifest limit. Round two already mapped rows onto its own level formula.
- **Alternatives:** seed-selected opening level (changes R03-G01-08's contract and its restore; rejected); archived
  levels by full unlock chains (manifest size and run time; rejected); host-only acceptance (fails the audit;
  rejected).

### R3a Row and case analogs (analyze A1, 2026-12-03)

Every row and case starts from seed 0, wins the levels before its level by their certified witnesses and
`play.commit`, opens its level with `level.open`, then plays its analog. "Idle ticks" are entries with `steps` > 0
and no action; the digest after them must equal the digest before them (the core has no clock). d is the level's
first dial; w is the level's witness.

| Acceptance condition (rows) | Analog |
|---|---|
| Load/reset (7) | turn d +1, `play.restart`; final digest = the digest right after `level.open` |
| Win (7) | w then `play.commit`; outcome `level-solved` |
| Failure (7) | a play that spends the budget off the witness, then `play.commit`; outcome `level-failed` |
| Undo/redo (7) | turn d +1, `play.undo`, `play.redo`; a divergent turn then `play.redo` refused |
| Gesture (7) | the witness's turns as single steps (`dial.turn` ±1 repeated); same digest as w |
| Graphics (7) | w, `play.commit`; outcome `level-solved`; backdrop probes "dark" (T-025: a probe is a colour class) |
| Performance (6) | the longest legal dial sweep of the level (each dial to its last step and back), idle ticks |
| Privacy (6) | tutorial 0/1, clues 0 … 2; play part unchanged |
| Replay (7) | w, `play.commit`, `watch.start`, `watch.step` × len(w), `watch.stop` |
| Backgrounding (6) | turn d +1, idle ticks; digest unchanged (lifecycle in the standard `suspend-resume`) |
| iOS compatibility (6) | `dial.set` of every dial to its witness step; same final digest as w |
| Accessibility (7) | `settings.clues` 1 then w; digest equals w's with clues on |

| Fault kind (cases) | Manifest analog | Simulator part (`HarmonicHelixFaultTests`) |
|---|---|---|
| EGL context recreation (F001, F026) | turn, idle ticks | teardown + setup mid-level, frame drawn |
| rapid pause/resume (F002, F027) | turn, idle ticks | 20 suspend/resume pairs, no catch-up |
| invalid zero tick (F003, F028) | `dial.turn [d, 0]` refused | — |
| NaN input payload (F004, F029) | `dial.turn [d, 0.5]` refused (no NaN in JSON) | a `.nan` value refused |
| negative parameter (F005, F030) | `dial.set [d, -1]` refused | — |
| excess object count (F006, F031) | `dial.set [6, 0]` (no dial 6) refused | — |
| end-of-level save (F007, F032) | w, `play.commit`, solved | snapshot after commit restores to the same digest |
| graphics thermal tier switch (F008, F033) | turn, idle ticks | tier 0 → 3 → 0 mid-level, digest kept |
| display rotation (F009, F034) | turn, idle ticks | `resize` to swapped size, frame drawn |
| motion reduction (F010, F035) | turn, idle ticks | reduceMotion shell, same digests |
| screen reader focus (F011, F036) | turn, idle ticks | accessibility increment of a dial = `dial.turn` |
| corrupt save checksum (F012, F037) | turn, idle ticks | corrupted snapshot restore → typed failure |
| shader variant compile fail (F013, F038) | turn, idle ticks | broken program → typed failure, Retry works |
| out of memory warning (F014, F039) | turn, idle ticks | `shedCaches`, next frame drawn |
| double tap during drag (F015, F040) | the drag's single `dial.turn` accepted once | pointer: drag + tap → one turn |
| level catalog mismatch (F016, F041) | `level.open [101]` refused, a locked level refused | — |
| unavailable optional feature (F017, F042) | `settings.tutorial 0`, play unchanged | — |
| camera clipping (F018, F043) | turn, idle ticks | extreme framing size, frame non-blank |
| two fingers release simultaneously (F019, F044) | one turn accepted | pointer: two-finger end → no extra turn |
| multiple undo stacks (F020, F045) | `play.undo` past the start refused | — |
| lost GL surface (F021, F046) | turn, idle ticks | resize to 0 × 0 then back, frame drawn |
| disk write interruption (F022, F047) | turn, idle ticks | the previous snapshot restores to its digest |
| restarted process (F023, F048) | turn, idle ticks | snapshot, new shell, restore, same digest |
| keyboard focus handoff (F024, F049) | turn, idle ticks | key command turns the focused dial |
| long procedural scene (F025, F050) | full sweep on hh-005 | 120 frames of hh-005 at tier 0 drawn |

## R4 Schema-1 example

- **Decision:** `schemaOneExample()` encodes the fresh opening as a schema-1 payload (the shape `migrateOneToTwo`
  accepts) and returns an `ExperienceSnapshot` of version 1.
- **Rationale:** the app's X follow-through test restores one example per older schema.

## R5 Package manifest

- **Decision:** `scripts/check_package_manifest.py --experience r03-g01.harmonic-helix [--write]`: `git ls-files`
  under `Packages/ExperiencesRound03/HarmonicHelix/{Core,CoreTests,Scene,SceneTests,Experience,ExperienceTests}` plus
  `scenario-manifest.json`; sha256 of bytes; schema 1; curriculum digest read from the curriculum resource and the
  four shader pins read from `HarmonicHelixGoldenFrameTests.swift`. Exit 1 with `changed|missing|unlisted <path>`.
- **Alternatives:** `scripts/lock_manifest.py` (whole-tree state at HEAD for the app lock); binary hashes
  (toolchain-dependent). Rejected.

## R6 Device rows

- **Decision:** HH-D1 launch and first frame + premium lock; HH-D2 frame time per tier (T-R03G0104-016,
  T-R03G0105-018, T-R03G0109-021); HH-D3 memory per tier, thermal, 30-minute stress on D3 only (T-R03G0105-018,
  T-R03G0109-021); HH-D4 touch and spatial interaction (T-R03G0106-021); HH-D5 tutorial, VoiceOver, Dynamic Type
  (T-R03G0107-021, VoiceOver non-gating); HH-D6 termination and relaunch mid-level (T-R03G0108-019); HH-D7 the full
  playthrough of levels 1–3 and watching a kept solution; HH-D8 reduce motion and reduce flashing. Device scenarios:
  the nine standard ones, `full-playthrough`, `hero`.
- **Rationale:** feature 310 schema; `check_device_rows.py` needs only task discovery under `specs/r03-gNN-0[1-9]-*`.

## R7 UI test

- **Decision:** launch with `-vcCandidates -uitestEntitlement premium`, open Harmonic Helix by its accessibility
  identifier, wait for the first-frame probe, solve hh-001 with panel buttons (dial steppers and Commit), read
  "Solved"; one unit test opens without the entitlement and expects `.refused(.notEntitled)`.
- **Rationale:** taps on buttons, not segmented pickers or timed drags (lesson of R02-G21-09).
