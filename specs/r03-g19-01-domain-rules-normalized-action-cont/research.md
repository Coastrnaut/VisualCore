# Research: R03-G19-01 — Pendulum Timeglass

All facts below were read in committed code on 2026-12-23; numbers come from the independent Python model of the
same day (S7). Decisions follow the spec's decisions 1 … 7 and its five clarifications.

## S1. Two lifts for moving bodies: `ShuttleStep` and `BodyContact`

- **Decision:** add `ShuttleStep` (an integer triangle-wave step between −A and +A) and `BodyContact` (the first
  shared position or swap among bodies on integer positions) to `VisualCoreMath`, each in its own file with its own
  tests, API-baseline lines and README rows.
- **Rationale:** the copy check found neither in VisualCore or the eighteen round-three cores (`grep` for triangle,
  bounce, ping-pong, shuttle, swap and contact in `Packages/VisualCore/Sources` and
  `Packages/ExperiencesRound03/*/Core`:
  the only bounce is `Swarm`'s floating-point wall reflection, the only reflection `Vec2.reflected(about:)`; no core
  steps integer bodies over time). The next game, Time-Lock Labyrinth (R03-G20, round3.md line 21338), has the same
  state model, controls ("Edit events in a short loop to produce a future alignment") and "invalid component
  collisions" failure, so moving integer bodies and their contacts would be copied there (owner ruling 2026-12-03:
  lift what a second game would copy). Both are game-free: a shuttle and a list of positions.
- **Alternatives:** keep both private (rejected: a likely second copy at R03-G20); one combined "track" type with
  pivots and contacts (rejected: pivots and marks are this game's; the two pieces are independent and smaller).

## S2. The run and the judgement

- **Decision:** positions[0] from the level; positions[t + 1] steps every pendulum not held in slot t mod loop with
  `ShuttleStep.stepped()` (slot from `RingTurns.wrapped(t, count: loop)`); the judgement scans ticks 0 … horizon,
  contact first (`BodyContact.first(previous:current:)`), then synchronization inside the window (clarifications 1
  and 2).
- **Rationale:** a fixed-step timeline, state[k + 1] = F(state[k], holds[k]), exactly as the source's state model;
  the run is recomputed in at most 480 steps, so no snapshot or cache is needed (the source's "snapshot every 120
  ticks" is one window: the horizon is at most 120).
- **Alternatives:** store the run in the state (rejected: redundant with the schedule, breaks hashing); allow a
  continuous phase (rejected: no integers).

## S3. Holds repeat with the loop; held direction kept

- **Decision:** a hold acts at every tick of its slot (clarification 3); a held bob keeps offset and direction
  (clarification 4).
- **Rationale:** the model: under first-pass holds the fixture has no solution and counterexample 2 gains 2; "keep
  direction" is the only reading that keeps every bob on its track.

## S4. Constraint form

- **Decision:** variables per free pendulum per slot (0 or 1); constraint 0 a decided pendulum never on its mark in
  the window; constraint 1 no window tick with every decided pendulum on its mark before a contact among them.
- **Rationale:** a pendulum's run depends only on its own holds, so a decided set's positions are final; a contact or
  a missed mark among decided pendulums persists in every completion. The model checked agreement with brute force
  and soundness on every prefix (contract §Constraint form). The `ProductSearch` work counts are read from the first
  host run, not predicted.

## S5. Certification

- **Decision:** `PuzzleLevel` uniqueness `.goal`, maxLength 6 (the budget): one synced schedule among the 4,096
  reachable schedules (all are reachable: every toggle is free and reversible; the farthest is 12 edits away).
- **Rationale:** the fixture's shortest witness is 3 edits, by 6 shortest sequences; `PuzzleValidator` saturates its
  path and solved-state counts at 2, so it reports shortest 3, one solved state and 2 shortest paths (the tests count
  the 6 themselves); its explored count depends on maxLength and is read from the first host run (2,510 schedules lie
  within 6 edits in the model).

## S6. Shared pieces used (read in committed code)

`RingTurns.wrapped(_:count:)`, `StableHash.sha256Hex`, `ReachableDigest.sha256(from:limit:line:successors:)` (nil
once more than `limit` boards are seen, so exactly 4,096 is allowed), `CanonicalJSON`, `CurriculumText.isSlug`,
`SnapshotHistory`, `PuzzleRules`, `PuzzleLevel`, `PuzzleValidator.certify`, `ProductSearch.run`,
`RefutationChecker.verify`, `ReasonCodedError` — the same signatures Wavefront Weaver (R03-G18-01) uses.

## S7. Independent model and pins

`.autonomy/private/lead-scripts/g1901/` (private, never committed): `model.py` (run, contacts, judgement, BFS),
`cons.py` (constraint form), `validate.py`, `pins.py`. Predicted before the first build:

| Pin | Value |
|---|---|
| fingerprint `r03-g19-fx-small` | `77b8c7de9a28d9bce8f18350e67044e06102a00072161d52a148bbb865120e08` |
| fingerprint `r03-g19-cx-swap` | `4e8834b28af2b0d4893351ea798033f171f85f564f294cffa67fced8ee6ff3d4` |
| fingerprint `r03-g19-cx-repeat` | `b92455181b97e6146eb0ec4f70e0048db9f7ca49f8d69f317c55ed819ee435c2` |
| fingerprint `r03-g19-cx-after` | `0c28c0cf691f768b8483e6ff4859ccafffdd434f8c81b35158ea053cb55007fb` |
| fingerprint `r03-g19-solo` | `cbfc62738186e04998382ec4b651ad3bc906e15516d19bf026fe6c333201da96` |
| fingerprint `r03-g19-pair` | `5669a79d40f7a74c779492a36cb5a231ee9a11bde82e5c04ae3add4a08089ea0` |
| fingerprint `r03-g19-locked` | `d29b32c114b684bafbd53100a9f20a6c8bab4dabcf46517a88ae109c5f6cad17` |
| fingerprint `r03-g19-quad` | `d08a7eb79246697b6bc853514310d7efc89d9f8506160435d52b6fb7e9e1359c` |
| fingerprint `r03-g19-wide` | `161a101f0c14cde2a5eea3c6922d3b518aa3fc60063e3f5c66116c8d388e349a` |
| fingerprint `r03-g19-tight` | `20a65183a50a82e09d3c692b7dcc2db9f8d49f8d631040ef41f7b9eef1e66155` |
| readout hash, fixture start | `6a386405239166513b24ba471ab0ecddc1659abd1f26ca31630842d2827602a9` |
| readout hash, fixture solution | `3adfb972f8e119137762fd652ec79c70f4589e871edc9e9874b93f925b831ec8` |
| judgement digest, fixture | `1db60725aafa8b19f51110784557032d18121ef21498058456de79731ed4c41d` |
| judgement digest, `cx-swap` | `f1d7560ce748c4d1755097c341ec84f80925d19267a758b62af0b0b7428581f6` |
| judgement digest, `cx-after` | `01686105f81e737d86a69ea6a7848885178b31da028fc5c0f284e4523b467abd` |

The play chain hash is computed from the action script once the tests define it and pinned after two agreeing host
runs.

## S8. CI

`PendulumTimeglass` joins the round-three host group c filter in `.github/workflows/ci.yml` (group c ends with
`WavefrontWeaver` today); the run is mirrored locally as `ci-mirror`.
