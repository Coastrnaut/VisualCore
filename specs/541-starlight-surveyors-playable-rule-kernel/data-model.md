# Data model: R02-G25-01

All values are integers (`Int`, 64-bit) or exact reduced fractions of them; stars, lenses, checkpoints and pairs are
0-based in code and numbered from 1 in words; S = 16384; angles are whole steps of 5°; zoom settings are quarters q
(factor q/4).

## Entities

- **`StarlightSurveyorsAxis`** — 0 x (inner), 1 y (middle), 2 z (outer); ordered by raw value.
- **`StarlightSurveyorsStep`** — −1 (down) or +1 (up); the direction of a turn or a zoom.
- **`StarlightSurveyorsPose`** — x 0 … 71, y −17 … 17, z 0 … 71, zoom q ∈ {4, 5, 6, 8, 10, 12, 16}; turning x or z
  wraps modulo 72; y never wraps.
- **`StarlightSurveyorsStar`** — x, y, z (−1024 … 1024 each, not all zero), kind (plain 0, designated 1, bright 2).
- **`StarlightSurveyorsLens`** — x (Lx), y (Ly) −256 … 256, radius r 4 … 128; |Lx| + r ≤ 256 and |Ly| + r ≤ 256
  (wholly inside the viewport); lenses distinct.
- **`StarlightSurveyorsPair`** — star, lens (indices): a designated star must reach that lens at that checkpoint.
- **`StarlightSurveyorsFraction`** — numerator, denominator (> 0, reduced, gcd 1); exact positions, overshoots,
  residuals and errors; ordered by cross multiplication.
- **`StarlightSurveyorsCamera`** — x (right), y (up), z (forward, the depth d): c = Rᵀ·w rounded once by S.
- **`StarlightSurveyorsEdge`** — right, left, top, bottom (x edge before y edge).
- **`StarlightSurveyorsPairReport`** — checkpoint, pair index, star, lens, camera, projected (d > near), inside
  viewport, edge and overshoot when outside (else nil), position u and v (fractions, nil when not projected), N,
  limit (d·r)², residual N/(256·d)², error max(0, N − (d·r)²)/(256·d)², inside lens; N, residual and error are 0 and
  inside lens false when not projected.
- **`StarlightSurveyorsGlare`** — checkpoint, star (bright), lens, N, limit (d·r)², residual.
- **`StarlightSurveyorsCheckpointReport`** — checkpoint index, pose, locked (false for the preview), pairs (level
  order), glare (every bright star inside a lens of this checkpoint's pairs, by star then pair order).
- **`StarlightSurveyorsReport`** (alignment report) — checkpoints (one per locked checkpoint, in lock order), preview
  (the current pose against checkpoint `locks.count`, nil when all are locked), failure (the first failure the commit
  would name), wins; exact; computed after every action; the preview never decides the failure or the outcome.
- **`StarlightSurveyorsFailure`** — `depth(checkpoint, star, depth, near)` and `edge(checkpoint, star, edge,
  overshoot)` (code `viewport`), `aperture(checkpoint, star, lens, residual, allowed)` (code `aperture`, allowed =
  r²/256²), `glare(checkpoint, star, lens, residual, allowed)` (code `glare`), `unfinished(checkpoint, locked, total)`
  (code `unfinished`, checkpoint = the first not locked).
- **`StarlightSurveyorsLevel`** — id (slug), seed (UInt64), difficulty 1 … 5, stars (2 … 24; 1 … 8 designated,
  0 … 4 bright; level order), lenses (1 … 8, level order), near 1 … 256, zooms (1 … 7, ascending, distinct, from the
  seven quarters), zoom (starting, listed), start (x, y, z in range), turnable (1 … 3 distinct axes, ascending),
  checkpoints (1 … 6, each 1 … 4 pairs), budget 1 … 24, tutorial, fingerprint; refused `r02-g25.level` per research
  R12; schema 1; sorted-key JSON.
- **`StarlightSurveyorsAction`** — `turn(axis, step)`, `zoom(step)`, `lock`, `unlock`, `commit`; turn and zoom spend
  1 action; the others spend none; commit ends the level.
- **`StarlightSurveyorsStage`** — loading, tutorial, playing, paused, won, failed, result.
- **`StarlightSurveyorsPlay`** — level, stage, pose, locks (poses, lock order), actions spent, report, failure,
  records, undo and redo stacks; fingerprint per research R11.
- **`StarlightSurveyorsRecord`** — schema (1), level seed, index, kind (turn, zoom, lock, unlock, commit, undo, redo,
  begin, dismissTutorial, pause, resume, showResult), action, previous and next fingerprints; a replayed chain must
  start at the initial fingerprint and link every next to the following previous.
- **`StarlightSurveyorsMove`** — `turn(axis, step)`, `zoom(step)`, `lock`: the puzzle's moves.
- **`StarlightSurveyorsPuzzle.Position`** — pose, locks, actions spent; moves in the order of research R15; goal: every
  checkpoint locked and the judge wins.

## The law of one projection (spec clarifications Q1, Q2)

1. Table: t = the 19 literals of research R3; sin a = t[a] (a ≤ 18), t[36 − a] (≤ 36), −t[a − 36] (≤ 54),
   −t[72 − a] (else), for a mod 72; cos a = sin(a + 18).
2. Basis: Rx, Ry, Rz on the table (research R4); P = Rz·Ry·Rx exactly at scale S³; R = round(P, S²).
3. Camera: c_j = round(Σᵢ Rᵢⱼ·wᵢ, S); d = c_z. round(n, D) = sign(n)·⌊(|n| + D/2)/D⌋.
4. Projected ⟺ d > near. Then u = q·c_x/(4d), v = q·c_y/(4d); inside the viewport ⟺ q·|c_x| ≤ 4d ∧ q·|c_y| ≤ 4d.
5. Lens (Lx, Ly, r): N = (64·q·c_x − d·Lx)² + (64·q·c_y − d·Ly)²; inside ⟺ N ≤ (d·r)²; residual N/(256·d)²; error
   max(0, N − (d·r)²)/(256·d)².

## The law of one commit (spec clarification Q3)

1. For k = 0 … locks.count − 1, at pose locks[k], for each pair (s, l) of checkpoint k in level order: not projected →
   `depth(k, s, d, near)`; q·|c_x| > 4d → `edge(k, s, right if c_x > 0 else left, (q·|c_x| − 4d)/(4d))`; else
   q·|c_y| > 4d → `edge(k, s, top if c_y > 0 else bottom, (q·|c_y| − 4d)/(4d))`; N > (d·r)² →
   `aperture(k, s, l, N/(256d)², r²/256²)`.
2. Then for each bright star b ascending, for each pair (s, l) of checkpoint k in order: b projected and inside lens l →
   `glare(k, b, l, residual, r²/256²)`.
3. After the locked checkpoints: locks.count < checkpoints.count → `unfinished(locks.count, locks.count,
   checkpoints.count)`; otherwise won.

## Validation rules (actions)

Checked in this order, each refusal leaving the play unchanged:
1. `.stage` — the stage is not `playing`.
2. `.stale` — the expected previous fingerprint differs from the play's fingerprint.
3. `.action` — turn of an axis not turnable ("axis") or of y beyond ±17 ("range"); zoom past either end of the list
   ("zoom"); lock with every checkpoint locked ("lock"); unlock with none locked ("unlock").
4. `.budget` — turn or zoom with no action left. `lock`, `unlock` and `commit` never check the budget; `commit` is
   checked by stage and fingerprint only.

## State transitions

```text
loading --begin--> tutorial (level.tutorial)  |  loading --begin--> playing (no tutorial)
tutorial --dismissTutorial--> playing
playing --pause--> paused --resume--> playing
playing --turn|zoom--> playing (1 action spent, report recomputed)
playing --lock|unlock--> playing (nothing spent, report recomputed)
playing --commit--> won | failed
failed --undo--> playing (the pose and locks before the commit)
won | failed --showResult--> result
playing --undo/redo--> playing (exact earlier/later state, actions spent included)
```

A won level is final (undo refused `.stage`); every action and event not listed is refused `.stage`; undo or redo with
nothing to undo or redo is refused `.action`; a new action clears the redo stack; a redo after undoing a failed commit
commits again to the same failure.

## Stored form (schema 1)

Sorted-key JSON with the top-level keys `budget`, `checkpoints`, `difficulty`, `fingerprint`, `id`, `lenses`, `near`,
`schema` (1), `seed`, `start`, `stars`, `turnable`, `tutorial`, `zoom`, `zooms` (research R13): stars as
`[x, y, z, kind]`, lenses as `[Lx, Ly, r]`, checkpoints as lists of `[star, lens]`, start as `[x, y, z]`, all in level
order; turnable ascending. The fingerprint is `StableHash.sha256Hex` of the same JSON without whitespace and without
the fingerprint key. Decode order: broken JSON → `malformed`; schema > 1 → `newer-schema`; schema below 1, a missing
field or a tuple of the wrong length → `malformed`; a value the initializer refuses → `level`; a fingerprint mismatch →
`malformed`. A later schema migrates schema 1 forward (FR-R02G2501-009); none exists yet.
