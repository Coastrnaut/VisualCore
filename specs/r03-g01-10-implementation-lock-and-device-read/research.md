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
