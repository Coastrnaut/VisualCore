# Tasks: R03-G04-03 — Harmonic Archipelago: procedural level compiler and authored curriculum

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/curriculum.md](contracts/curriculum.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G04-03 --name <check> -- <command>`, with
  relative paths only.
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove.
- **Ownership (no overlaps):**
  - The lead owns `Package.swift`, the three curricula's forwards (adoption), `HarmonicArchipelagoProbeTests.swift`,
    the generated resource, tuning of `ArchipelagoCurriculumManifest.standard`'s numbers after the first compile, the
    API baseline, the package manifests, the READMEs, the documents, every run, pin, tick and commit.
  - Agent A drafts `CurriculumText.swift` and `CurriculumTextTests.swift` in a scratchpad copy.
  - Agent B drafts `HarmonicArchipelagoCompiler.swift` and `HarmonicArchipelagoCompilerTests.swift` in a scratchpad
    copy.
  - Agent C drafts `HarmonicArchipelagoCurriculum.swift` (types, standard manifest, 10 authored recipes, encoding,
    digest, load) and `HarmonicArchipelagoCurriculumTests.swift` in a scratchpad copy, against the compiler contract.
- **Fixtures:** recipes in code; the standard seed; a small test-only manifest for refusals and exhaustion. Every
  random draw comes from `SeededRandom` with a derived seed. No placeholder levels. Pins follow the "RECORD" rule.
- **Paths:** `Sim` is `Packages/VisualCore/Sources/VisualCoreSimulation`; `SimTests` is
  `Packages/VisualCore/Tests/VisualCoreSimulationTests`; `Core` is
  `Packages/ExperiencesRound03/HarmonicArchipelago/Core`; `Tests` is
  `Packages/ExperiencesRound03/HarmonicArchipelago/CoreTests`.
- **Test time:** each test class under 30 s on the host (measured, not asserted on CI).
- **Device and owner items:** none ([device] and [owner] tags are not used; no device assertion exists for this pure
  logic feature).

## Phase 1: Setup

- [X] T-R03G0403-001 Baseline: VisualCore, `docs/api` and the R03-G04-01/02 Harmonic Archipelago files are unchanged
  since R03-G04-02's record (`git diff --exit-code --stat 75e5729d8` over `Packages/VisualCore/Sources`, `docs/api`
  and `Core`); record it as `--name baseline`. Re-read research §0. — Verified 2026-12-04: baseline exit 0: no change since the R03-G04-02 record (75e5729d8)
  in Packages/VisualCore/Sources, docs/api or HarmonicArchipelago/Core; research §0 re-read
- [X] T-R03G0403-002 (lead) Probe (research D6): write `Tests/HarmonicArchipelagoProbeTests.swift` with one fixed,
  hand-built band-5-shaped level (6 islands, 4 tuned of 3 modes and 4 steps, 5 bridges of 16 segments, 2 stones per
  bridge on the target's walkway, 2 volumes, clearance u/8, drift 16) whose solve gives a verdict other than
  `undecided` within 1,000,000 work, printing `PROBE band5-solve-seconds <s>` and `PROBE band5-work <n>` (no
  wall-clock assertion). Evidence: `--name probe` (`--filter HarmonicArchipelagoProbeTests`). When one solve exceeds
  0.2 s, band 5 uses 8 segments per bridge in the spec table, research D2 and the standard manifest. — Verified 2026-12-04: probe-r3 exit 0: band-5 level of 20,736 settings solved in 0.57 s (16 segments, 121 work) and
  0.33 s (8 segments, 136 work) on the host; above 0.2 s, so band 5 uses 8 segments (spec table, research D6)

## Phase 2: Foundational — shared curriculum text (US5, blocks the curriculum)

- [X] T-R03G0403-003 [P] [US5] Write tests first in `SimTests/CurriculumTextTests.swift` (agent A): `isSlug` accepts
  "a", "ha-001", a 64-character slug at maxLength 64 and refuses "", 65 characters, "A", "a_b", "é"; `seedHex(0)` is
  16 zeros, `seedHex(UInt64.max)` 16 "f"s; `seed(hex:)` reads those back and refuses 15 or 17 characters and non-hex
  text, with the same answers as `UInt64(_, radix: 16)` on 16-character inputs (including a leading "+", as the earlier
  games do today); `joined([])` is "", `joined([3, -1, 20])` "3,-1,20"; `catalogDigest(id: "x", lines: ["a b"])`
  equals `StableHash.sha256Hex` of "x\na b\n" and the empty-lines digest that of "x\n". — Verified 2026-12-04: host-sim exit 0: CurriculumTextTests 10 tests (slug, seed hex, parsing equal to UInt64(radix: 16)
  with a leading "+", joined, digest text and a pinned literal)
- [X] T-R03G0403-004 [US5] Write `Sim/CurriculumText.swift` (agent A) exactly per the contract and research D1, with
  `///` docs (range, cost, determinism). Evidence: `--name host-sim` (`--filter CurriculumTextTests`). — Verified 2026-12-04: host-sim exit 0: CurriculumText.swift per contract and research D1, documented
- [X] T-R03G0403-005 (lead) API baseline (`python3 scripts/check_public_api.py --update`, then `--name api`); the
  VisualCore README VisualCoreSimulation row and a paragraph on the curriculum text; `check_documented_api.py` on `Sim`. — Verified 2026-12-04: api exit 0: baseline +6 lines, only CurriculumText's declarations; VisualCore README row and
  paragraph; check_documented_api on VisualCoreSimulation PASS
- [X] T-R03G0403-006 (lead) [US5] Adoptions: `HarmonicHelixCurriculum`, `RippleClockworkCurriculum` and
  `PrismSymphonyCurriculum` forward `isSlug`, `hex`, `joined` (where present), seed parsing and the digest text to
  `CurriculumText`; public API, resources and pins unchanged; `check_package_manifest.py --experience <id> --write` for
  r03-g01.harmonic-helix, r03-g02.ripple-clockwork and r03-g03.prism-symphony. Evidence: `--name host-adopt`
  (`--filter "HarmonicHelixCoreTests|RippleClockworkCoreTests|PrismSymphonyCoreTests"`; the per-band byte-equality and
  pinned digest tests pass unchanged). — Verified 2026-12-04: host-adopt exit 0: Helix 122, Prism 171 and Ripple 156 tests pass with their per-band byte
  equality and pinned digests unchanged after forwarding isSlug, hex, joined, seed parsing and the digest text to
  CurriculumText; three package manifests rewritten (PASS)
- [X] T-R03G0403-007 (lead) `Package.swift`: `HarmonicArchipelagoCore` gains
  `resources: [.copy("Resources/HarmonicArchipelagoCurriculum.json")]`. Until the first compile the file holds `{}` in
  the working tree only; this task is committed and ticked together with T-R03G0403-013, which replaces the file. — Verified 2026-12-04: Package.swift copies Resources/HarmonicArchipelagoCurriculum.json; the resource holds the compiled catalog (host-core-r2 exit 0)

## Phase 3: User Stories 1 and 3 — a complete catalog of unique, fair levels (P1) 🎯

- [X] T-R03G0403-008 [P] [US1] [US3] Write tests first in `Tests/HarmonicArchipelagoCompilerTests.swift` (agent B):
  - **Construction.** For at least 6 fixed recipes, `level(from:id:budget:)` gives the recipe's islands, bridges,
    stones, volumes, clearance and drift exactly, and the target setting is judged solved.
  - **Generation.** For each of the 5 standard shapes, 20 seeded `generate` draws give recipes inside the shape
    (islands, tree bridges, tuned count with mode and step counts, stones per bridge, volumes, clearance, overtones,
    drift, segments, anchors within the plane) whose phase offsets keep the residue 1,024 … 7,168 modulo 8,192, whose
    target is judged solved over all 7 ticks and whose start tune distance lies in the shape's tune range; the same
    seed gives the same recipe.
  - **Repair.** A fixed ambiguous recipe (a mirror pair of settings on base-line stones) becomes unique after at most
    `maxRepairs` added stones or volumes within the 6-per-bridge, 24-stone and 16-volume limits; one that stays
    ambiguous is rejected `ambiguous`.
  - **Acceptance.** Fixed levels give each reason: `targetFails`, `trivial`, `unsolvable`, `ambiguous`, `outOfBand`,
    `overBudget`, `noContrast`, and an accepted one whose certificate re-checks to 1; on accepted levels with at most
    4,096 settings an in-test brute force with the public judge agrees.
  - **Geometry key and ideas.** The key is equal for two levels differing only in id and starts and different when a
    stone moves; `ideas(_:witness:)` follows the data model's idea-use rules. — Verified 2026-12-04: host-core and host-core-r2 exit 0: HarmonicArchipelagoCompilerTests 14 tests pass (tuneBack fixture stone order corrected)
- [X] T-R03G0403-009 [US1] [US3] Write `Core/HarmonicArchipelagoCompiler.swift` (agent B) per the contract and research
  D2, D3, D8: rejection keys exactly `noCandidate`, `invalidLevel`, `targetFails`, `trivial`, `unsolvable`,
  `undecided`, `uncertified`, `ambiguous`, `outOfBand`, `overBudget`, `noContrast`, `unverified`, `duplicate`;
  generated levels through `CurriculumBandFiller.fill`; `compileBand` uses global level indices so `compile` equals
  its 5 bands; a geometry key repeated across bands throws `exhausted` with `["duplicate": 1]`. Evidence:
  `--name host-core`. — Verified 2026-12-04: host-core exit 0: compiler with the 13 rejection keys, CurriculumBandFiller fill, global indices; host-core-r2 exit 0

## Phase 4: User Stories 2, 4 and 5 — the same catalog everywhere, teaching order, refusals (P1, P2)

- [X] T-R03G0403-010 [P] [US2] [US4] [US5] Write tests first in `Tests/HarmonicArchipelagoCurriculumTests.swift`
  (agent C), compiling each band of the standard manifest once per process (a shared static per band) and printing
  `PROBE curriculum-compile-seconds <s>` (no wall-clock assertion):
  - **Catalog (SC-R03G0403-001, 003).** 100 entries, 20 per band in band order, ids `ha-001` … `ha-100`; every
    witness verifies with `HarmonicArchipelagoReplay.verify` and tuneCount ≤ budget; 0 duplicate fingerprints and
    geometry keys.
  - **Uniqueness (SC-R03G0403-002).** On all 100 loaded levels the solver's certificate re-checks to 1 with
    `HarmonicArchipelagoReplay.verifyCertificate`; on bands 1–4 an in-test brute force with the public judge and
    `PuzzleValidator.certify` agree.
  - **Digest and resource (SC-R03G0403-004).** The digest equals a pinned constant ("RECORD" until two host runs
    agree, printing `PROBE curriculum-digest <value>`); per band (5 test cases) the fresh band's entries encode equal
    to the resource's; when `VC_WRITE_CURRICULUM` is set, the test writes the fresh full catalog instead of comparing;
    the stored rejection totals equal the sum of the fresh per-band counts; a changed seed changes a generated level
    and not the authored ones.
  - **Teaching (SC-R03G0403-005).** The first 2 entries of each band are the authored recipes in order with their
    idea and note ("note 1 … 80 characters"); no entry uses an idea before its introduction (data model).
  - **Progression (SC-R03G0403-006).** Generated tunes non-decreasing within each band; band medians strictly rising.
  - **Variety (FR-R03G0403-011).** Every entry's palette and variety equal `LevelVarietyPlanner.plan` for the level
    seeds.
  - **Refusals (SC-R03G0403-007).** At least 6 with `r3-g04.curriculum`: shape ranges, failing authored recipes, an
    id that is not a slug, a note of 81 characters, a decoded schema 2, a tampered digest; one test manifest whose band
    has 1 attempt fails with `.exhausted` naming the band and rejection counts. Seeds 0 and `UInt64.max` are accepted. — Verified 2026-12-04: host-core-r2 exit 0: HarmonicArchipelagoCurriculumTests 24 tests (100 certified levels, 80 brute force plus certify) pass
- [X] T-R03G0403-011 [US2] [US4] [US5] Write `Core/HarmonicArchipelagoCurriculum.swift` (agent C): the types of the
  data model ("5 shapes, 10 recipes, slug id", "note 1 … 80 characters", "attempts 1 … 10,000; tunes within 1 … 30;
  slack 0 … 10"), `ArchipelagoCurriculumManifest.standard` (id `harmonic-archipelago`, a fixed 64-bit seed, the band
  table of clarification 2, 10 authored recipes per clarification 3), JSON per research D5, the digest of
  clarification 4 through `CurriculumText.catalogDigest`, `decode` with schema and digest checks, `load()` from
  `Bundle.module`. — Verified 2026-12-04: host-core-r2 exit 0: curriculum types, standard manifest (seed 4841524d41524348, 10 authored recipes), load() from Bundle.module

## Phase 5: Tuning, resource, pins

- [X] T-R03G0403-012 (lead) Run the full compile; where a band is exhausted, a test class exceeds 30 s or the medians
  do not rise, tune only the standard manifest's numbers or authored recipes (never the checks), recording each change
  in research.md §Tuning and the spec table. Evidence: the rejection totals and `PROBE curriculum-compile-seconds`. — Verified 2026-12-04: no manifest change (162 rejections, medians 2, 3, 5, 6, 7); brute force and certify made cheaper, class 121 s to 25-30 s (research Tuning)
- [X] T-R03G0403-013 (lead) Generate the resource with `VC_WRITE_CURRICULUM`, run the host tests twice, pin the digest,
  and run `--name host-core-r2` (all pass, byte equality holds). — Verified 2026-12-04: two VC_WRITE_CURRICULUM runs byte-identical (192,339 bytes); digest 552e690d...80b2 pinned; host-core-r2 exit 0, 128 tests

## Phase 6: Platforms, CI, regression and close

- [X] T-R03G0403-014 Run `--name core-27` and `--name core-26` (Harmonic Archipelago core on iOS 27.2 and 26.5; the
  loaded digest equals the pin), `--name sim-27` and `--name sim-26` (VisualCoreSimulationTests) and `--name adopt-27`
  (the three earlier cores on iOS 27.2) (SC-R03G0403-004, 008). — Verified 2026-12-04: core-27 and core-26 exit 0 (Harmonic Archipelago core, 128 tests each, pinned digest test passes on iOS 27.2 and 26.5); sim-27 and sim-26 exit 0 (516 tests each); adopt-27-r2 exit 0 (Helix 122, Ripple 156, Prism 171)
- [X] T-R03G0403-015 (lead) Run the CI host commands locally: `--name ci-local -- swift test --package-path
  Packages/ExperiencesRound03` and `--name baseline-host -- swift test --package-path Packages/VisualCore`;
  `--name documented-api` over `Core` and `Sim`; `--name manifest-helix`, `manifest-ripple`, `manifest-prism`
  (`check_package_manifest.py --experience <id>`). — Verified 2026-12-04: ci-local exit 0 (ExperiencesRound03 host tests, Harmonic Archipelago 128 in 29.6 s); baseline-host exit 0 (VisualCore 521 tests); documented-api-2 exit 0; manifest-helix, manifest-ripple and manifest-prism exit 0
- [X] T-R03G0403-016 Run the reference regression in two chunks: `--name reference-1` and `--name reference-2`. — Verified 2026-12-04: reference-1 exit 0 (3/3 steps) and reference-2 exit 0 (4/4 steps)
- [X] T-R03G0403-017 Docs: `docs/automatedtesting.md` (the shared curriculum text, the probe, the Harmonic
  Archipelago curriculum resource) and the README R03-G04 row; then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-04: automatedtesting.md R03-G04-03 entry and date, README R03-G04 row and package table; docs exit 0 (513 dossiers, 0 problems)
- [X] T-R03G0403-018 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-04: script-tests exit 0, run alone (ledger tree unchanged)
- [X] T-R03G0403-019 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then the catalog
  check, seal and record. — Verified 2026-12-04: /speckit-converge found 0 gaps over FR-R03G0403-001...012 and SC-R03G0403-001...008 (tasks unchanged, nothing appended); catalog check, seal and record follow

## Dependencies

- T-001 → T-002 (probe may change the band-5 shape) → T-008 … T-011 (agents B and C draft against the settled table).
- T-003 → T-004 → T-005, T-006; T-004 → T-011 (the curriculum uses `CurriculumText`).
- T-009 and T-011 → T-007 → T-012 → T-013 → T-014 … T-019.

## Parallel execution

- Agents A, B and C draft T-003/004, T-008/009 and T-010/011 at the same time in scratchpad copies (disjoint files);
  the lead runs T-001 and T-002 meanwhile and installs A, then B with C.

## Implementation strategy

MVP: US1 and US3 (a compiled, proven catalog) once T-009 and T-011 pass `host-core`; then the stored resource and pins
(US2), the teaching and refusal checks (US4, US5) and the close.
