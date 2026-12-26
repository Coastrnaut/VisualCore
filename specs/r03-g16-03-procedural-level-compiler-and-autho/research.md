# Research: R03-G16-03 — Color Vaults curriculum

All facts were checked read-only at commit 8501d00bf and on the specify-time exact model of the committed R03-G16-01
rules and R03-G16-02 solver (lead scratchpad `g1603/`, kept in `.autonomy/private/lead-scripts/g1603/`: `compiler.py`,
`probe.py`, `authored.py`, `catalog.py`, `cx.py`, `validate.py`, `untaught.py`, with `probe.json`, `authored.json`,
`catalog.json`, `cx.json`; the rule model is `lead-scripts/g1602/model.py`). Model figures are labelled as model; the
Swift figures are recorded in §Tuning after the probe test runs.

## D1 — No shared lift

- **Decision:** no VisualCore change (spec clarify Q1).
- **Rationale:** every game-free step is committed (R03-G09-03 … R03-G15-03 lifts): repair loop, probe answer, free
  rejection reason, start draw, competitor, filler with `fillOne`, assembly with `joinBands`, acceptance, idea gate,
  twin search (`CurriculumIdeas.firstTwin`), least fingerprint, manifest check, curriculum text, catalog envelope with
  `decodeCatalog`. What a chamber shows is one `HueStep.adding` and one `HueStep.isOnArc` per chamber, the field's own
  formula, so the compiler's `shown` is a few lines over shared math, not a copy of the field.
- **Alternatives:** a shared "observable chamber state" or "separating chamber" helper (game rules); calling
  `ColorVaultsField.hues`/`lit` on a level (impossible before a level exists: a level needs a start that does not
  solve, which is drawn only after the repair).

## D2 — The generator

Every draw through `SeededRandom.int(_:)` in the draw order of spec clarify Q2, the single source of the draw order (not
restated here): the tree, turnable gates, source, filters, clash-free target, twin test, targets, then in the candidate
step the repair offset, n′ and the shared start draw. Model effects (spec grounding): the twin test rejects 5, 7, 28, 61
and 81 drafts per 40, 40, 40, 40 and 20 acceptances; `dark` and `crowded` are rare (crowded 3 in band 2); without a twin
the aimed repair always succeeds where dark targets are allowed (`ambiguous` never occurred).

## D3 — The screen as the repair probe

- **Decision:** the probe of `CurriculumRepair.repaired` first builds the recipe's level ("cv-key", budget 60) at the
  hidden target: it must be refused with `startSolved` (built → `targetFails`; another refusal → `invalidLevel`).
  Then `screen` walks the turnable settings in the solver's entry order (first turnable gate outermost, shifts 0 … 11
  ascending, the target skipped) and returns the first setting whose level is refused with `startSolved`. None →
  `settled`; one → `ambiguous(goal: target shifts, solutions: [its shifts])`, so `CurriculumDraw.competitor` returns
  it.
- **Rationale:** the solver needs a level, and a level needs a start that does not solve; the start is drawn only
  after the repair (clarify Q2). The initializer's last check is exactly `physicalJudge(start) == .solved`, so its
  refusal is the field's own judgement, no second rule. Cost: at most 1,728 settings per call in the standard shapes,
  each one level validation (O(chambers · pinned)) and one judgement (O(chambers²)); the model never needed more than
  3 repair rounds.
- **Held in reserve (equivalent):** one level built at any non-solving setting judges every other full setting with
  `ColorVaultsField.physicalJudge` (the judge reads the given setting, not the level's start), saving one validation
  per setting. It is used only if the probe shows the screen costs more than a few seconds per band; the tests compare
  the screen with the solver's count either way.
- **Alternatives:** the solver as the probe (needs a start first; a second count beside the acceptance solve could
  disagree); a release-mode build (CI and the simulators run debug test builds).
- **Check:** the tests compare `screen == nil` with the solver's `solutionCount == 1` on every catalog level, the
  counterexamples and 40 generated drafts per band.

## D4 — The twin test before the targets

- **Decision:** `CurriculumIdeas.firstTwin` over the turnable settings in the solver's entry order with the key "what
  every inner chamber shows" (hue raw value where lit, 12 where dark; `shown(recipe, setting).dropFirst()`), before any
  target is drawn (`twin`).
- **Rationale:** two settings that show the same thing in every inner chamber cannot be separated by any target
  (clashes too depend only on what is shown); a twin draft spends no target draws (model: `twin` is the main rejection
  of bands 3 … 5). Counterexample 1 (cx-still, hidden target 3) has twin 0.
- **Alternatives:** drawing targets first and leaving twins to the repair (the repair finds no chamber and every such
  draft ends `ambiguous` after its draws).

## D5 — The geometry key

As spec clarify Q3: `CanonicalJSON.leastFingerprint` over 2 images (as drawn and hue-reflected) of the canonical tree,
each node `{"gate": [pinned 0/1, target shift, filter start (0 for width 0), width, target], "inner": [children]}`,
rooted at chamber 0 with `[0, 0, 0, 0, −1]`, hues relative to the source; reflected: shift −δ, start −(a − source) − w +
1, hue target −(t − source), all mod 12; a gate of width 0 keys start 0 in both images after the transform; dark 12 and
none −1 unchanged; children sorted ascending by their `CanonicalJSON.fingerprint`. `leastFingerprint` returns `String?`;
`geometryKey` unwraps it with `?? CanonicalJSON.fingerprint(image 0)` (never nil for 2 images), as Interference
Orchard's. Exact because the rules read hues only through differences (rotation) and the reflection maps every arc onto
the reflected arc; relabelling keeps the tree. The model's key values differ from Swift's (its own text); only the
equalities carry over (100 distinct keys; authored 6 and its four copies share one key).

## D6 — Recompilation in the tests

- **Decision:** each band recompiles in one test case through `compileBand` (five parameterized cases) and one
  generated slot per band through `compileSlot` (the shared `CurriculumBandFiller.fillOne` with the seen set of the
  band's authored levels and the stored generated entries of earlier slots), required equal field by field to the
  stored entry; the full `compile` runs in the probe test's write path.
- **Rationale:** FR-R03G1603-010; the model compiles a band in under a second, so no per-slot split is needed for
  time (unlike R03-G15-03's band 5). `compileSlot` stays public so the slot proof does not copy the filler loop.
- **Alternatives:** per-slot band-5 cases (no time need); copying the filler loop (reuse ruling).

## D7 — Authored recipes

The spec's 10 recipes, found by `g1603/authored.py` with the band's generator from the manifest seed and checked on
the model: unique, certified, the stated moves, a contrast, ideas within the band's and earlier ones. They are written
as fixed recipes after the model's repair rounds, so the authored check runs 0 rounds; the Swift compiler's authored
check (twin, level, repair with 0 rounds, acceptance with moves 1 … 24 and the recipe's own slack, idea, seen) is the
evidence. Model predictions for the tests: work 13, 13, 13, 13, 25, 25, 25, 25, 37, 37; certificates 12, 12, 12, 12,
23, 23, 23, 23, 34, 34; digest lines cv-001 begins `fe5eb271c82c0a18254a` and ends " 3 3", cv-082 ends
" 14 10,7,3,5,7,2,11,11,6,6".

## D8 — Start draw on the ring

The shared `CurriculumDraw.start` with sizes 12 and half widths 6 per turnable gate: an offset in −6 … 6 taken
modulo 12, so the sum of `RingTurns.distance` equals the number of turns of the fewest-turn witness (at distance 6 the
shared ring plan turns +1). Unlike R03-G15-03's power line (research D8 there), no index wraps across a boundary that
changes the distance, so the model's and the Swift's start statistics differ only by the draws.

## D9 — Attempts and the manifest

Attempts 2,000 per level in every band (model at most 5.2 per accepted level, band 5); the lead may lower or raise
them after the probe (§Tuning), never the shapes' ranges (the probe may only narrow them).

## D10 — Stored format and decoder

The R03-G15-03 layout with Color Vaults names (clarify Q4), plus three refusals the earlier decoders left to the
tests: an entry count other than 100, an entry whose index is not its position, an entry whose band is not index / 20
(all `resource`). The digest (clarify Q5) is over the catalog id and `<fingerprint> <moveCount> <target line>` per
entry; it is pinned by the RECORD rule.

## D11 — CI

ColorVaults is in `round03-host-tests` group c (it joined at R03-G16-01). The local group-c mirror took 403 s at
R03-G16-02 (`.autonomy/migration/checks/R03-G16-02.ci-mirror-c.json`), so the new tests are budgeted under 100 s and
a move to group d is likely; the procedure is plan.md's "CI group c" bullet (dated `ci.yml` comment, `ci-mirror-d`,
`ci-mirror-c-r2`), as R03-G15-03 did at 458 s.

## Band table and probe numbers (spec, model)

| Band | Name | Chambers | Turnable | Widths | Targets | Most | Dark | Moves | Slack | Space |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | first-light | 2 | 1 | 0–3 | 1 | 1 | no | 2–5 | 4 | 12 |
| 2 | nested-glass | 3–5 | 1 | 0–3 | 2 | 4 | no | 3–6 | 4 | 12 |
| 3 | twin-gates | 4–7 | 2 | 0–4 | 2 | 5 | yes | 5–9 | 3 | 144 |
| 4 | clash-vaults | 5–9 | 2 | 0–5 | 3 | 6 | yes | 7–12 | 3 | 144 |
| 5 | grand-vault | 7–12 | 3 | 0–6 | 4 | 8 | yes | 10–16 | 2 | 1,728 |

Allowed ideas, cumulative: `hue`, `wrap` | + `nest`, `pinned` | + `pair`, `shade` | + `clash`, `leak` | + `trio`,
`crowd`.

Specify-time probe (model; Python's generator seeded from 0xc716 ^ band; 40 acceptances in bands 1 … 4, 20 in band 5;
duplicates not checked):

| Band | Attempts per accepted level | Main rejections | Moves med/min/max | Repair rounds | Targets after repair |
|---|---|---|---|---|---|
| 1 | 1.2 | twin 5, untaught 5 | 4/2/5 | 0: 40 | 1: 40 |
| 2 | 1.5 | untaught 9, twin 7, crowded 3 | 5/3/6 | 0: 32, 1: 8 | 2: 32, 3: 8 |
| 3 | 1.9 | twin 28, untaught 10 | 7/5/9 | 0: 10, 1: 28, 2: 2 | 2: 10, 3: 28, 4: 2 |
| 4 | 2.7 | twin 61, noCandidate 7, untaught 1 | 10/7/12 | 0: 14, 1: 20, 2: 6 | 3: 14, 4: 20, 5: 6 |
| 5 | 5.2 | twin 81, noCandidate 3 | 12/10/16 | 0: 5, 1: 10, 2: 4, 3: 1 | 4: 5, 5: 10, 6: 4, 7: 1 |

Solver work 13, 25 or 37 nodes (1 + 12 · turnable) and certificates 12, 23 or 34 entries on every accepted level.
Full model compilation (`catalog.py`): 26, 33, 35, 34 and 89 attempts per band; rejections twin 114, untaught 9,
duplicate 2 (band 1), crowded 1, noCandidate 1; 100 distinct keys and fingerprints; generated medians 3.5, 4.5, 7,
10.5, 13; `validate.py` 100 of 100. The model's digest is its own (Python draws), never pinned.

## Tuning

Swift probe of 2026-12-25 (check `probe`, `ColorVaultsProbeTests`, 20 acceptances wanted per band, empty seen set;
repeated inside `host-bootstrap` with the same figures):

| Band | Attempts | Accepted | Rejections | Moves (median) | Repairs median / max | Work median / max | Largest certificate | Seconds |
|---|---|---|---|---|---|---|---|---|
| first-light | 21 | 20 | twin 1 | 2–5 (4.0) | 0 / 0 | 13 / 13 | 12 | 0.02 |
| nested-glass | 42 | 20 | crowded 2, twin 12, untaught 8 | 3–6 (4.0) | 0 / 1 | 13 / 13 | 12 | 0.04 |
| twin-gates | 40 | 20 | twin 13, untaught 7 | 5–9 (7.0) | 0 / 1 | 25 / 25 | 23 | 0.14 |
| clash-vaults | 44 | 20 | noCandidate 1, twin 23 | 7–11 (9.5) | 1 / 2 | 25 / 25 | 23 | 0.14 |
| grand-vault | 68 | 20 | noCandidate 2, twin 46 | 10–16 (13.5) | 1 / 3 | 37 / 49 | 45 | 1.22 |

Every band fills far inside its 2,000 attempts, the move medians rise band by band, and no test case approaches 30 s,
so no shape or attempt limit changed (T-R03G1603-023: nothing to narrow). The full standard compile
(`resource-write`, `VC_WRITE_CURRICULUM=1`) took 1.38 s, wrote 100 entries in 66,954 bytes (under 1 MB) and printed
digest `933083ea729d12b33b6a0353efe9b30479f7d4c5d5dffe13f7ce35da78a03498`. The whole ColorVaults host run with the
bootstrap resource (`host-bootstrap`, curriculum suite skipped) took 6.8 s for 134 tests.

Probe fields (converge, T-R03G1603-038): the probe prints attempts, rejections by reason, moves, repairs, work, the
largest certificate and seconds per band. Targets after repair and the per-stage counts and seconds (twin tests,
screens, solves) that T-R03G1603-008 listed were not printed; no tuning was made, so none of them was needed.

Hosted CI (read 2026-12-25 with `gh run list`/`gh run view`): run 51852624401 on 752f488a5 had every job green except
`round02-host-tests (c)` and `round03-host-tests (a)`, cancelled after 38–42 minutes for runner capacity, not by a
test. Run 51863462747 on f29d1526c, a descendant of every commit of this gate, completed `success` in all 11 jobs;
`round03-host-tests (c)` (this game's group) ran 23:26:56–23:55:12 UTC, 28 min 16 s including the build.
