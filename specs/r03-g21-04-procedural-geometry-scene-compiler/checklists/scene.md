# Requirements Quality Checklist: R03-G21-04 — Phase Garden scene compiler

**Purpose**: unit tests for English for the requirements of R03-G21-04, modelled on R03-G18-04's scene checklist and
R03-G16-06's interaction.md. It covers:

- completeness of the parts, records and files;
- geometry clarity;
- colour-free cues and accessibility;
- determinism, pseudorandom independence and pins;
- detail rows and vertex budgets;
- caching, memory and performance;
- fail-closed cases;
- shared lifts and adoption, naming;
- GLSL ES 3.00 portability;
- licensing, originality, paid content, privacy and no ads;
- edge cases and impossible states;
- testing and evidence;
- the plan's open points O1 … O8.

**Created**: 2026-12-26
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluates these items under the
owner's standing delegation. Where an item failed while this list was drafted, the document was corrected first and the
item names the correction (F1 … F25, listed under Notes).

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record (evidence types: exact command exit, independent replay proof, final render still with SHA-256, source
hash, simulator result bundle, and signed device samples only after ImplementationLock-100).

## Completeness

- [x] CHK001 Are the seven part kinds given with their order, index, presence condition and counts (7 … 11 parts over
  the curriculum, 13 at most)? [Spec §US1 AS1, §FR-001, clarification Q2; data-model.md §Part contents]
- [x] CHK002 Is every shape of every part given with its size, height and shared builder, the same in the spec and in
  research D2? Rests on F10 for the tick and hold rings. [Spec clarification Q2; research D2]
- [x] CHK003 Is every record's integer text defined, with the two closing lines and the digest header, and does the
  example (`r03-g21-fx-small` at `020202`, tick 8) follow from the definition? [Spec clarification Q5, §Model
  predictions; contracts/scene.md §4]
- [x] CHK004 Do the part-kind names in the records and the digest come from the type itself? The contract gave
  `BloomPartKind` integer raw values, while the records, the digest and the README rule use the words. Fixed (F12):
  `String` raw values, scene order `allCases`. [Spec §Lessons "README facts"; contracts/scene.md §3, §4]
- [x] CHK005 Is the shown tick an input with its range, and is the focus tick defined for a synced, a wilted, an
  unsynced and a certified-impossible level (physical judgement)? [Spec clarify Q3, §Input schema; contracts/scene.md
  §3 `focusTick`; research D4]
- [x] CHK006 Is every input field bounded, with the board rule named for the loop? [Spec §Input schema; research D5]
- [x] CHK007 Is every new or edited file listed with one owner, the same in the spec and the plan (five PNGs in this
  gate)? Rests on F8. [Spec §Proposed files; Plan §Project Structure]
- [x] CHK008 Are the canonical overrides complete: experience R03-G21 in the existing package, no app target, bundle
  identifier, scheme, listing, presenter or registration; the premium entitlement from the shared purchase controller;
  the id namespaces and the feature directory? [Spec header, §Canonical overrides "Packaging"]

## Geometry clarity

- [x] CHK009 Is the polar layout fixed by formula (ray 2π k ÷ n, head radius 1.60, ρ_t = 2.40 + 0.40 t, y = 0.24 +
  0.06 · phase, bed radius ρ_H + 0.60) for every level? [Spec §FR-002, clarification Q1; research D1]
- [x] CHK010 Does the plan's description of the picture agree with that layout? §Game identity said the trails spiral
  outward; clarification Q1 rejects a spiral and lays each trail on one ray. Fixed (F21). [Spec clarification Q1; Plan
  §Game identity]
- [x] CHK011 Does the tick ring stay visible at the shown tick? At a sync tick, which is the focus tick of every target
  and still, the ring (±0.03, top 0.13) lay wholly inside the sync ring (±0.20, top 0.16), and at the end of a hold its
  walls coincided with the hold ring's. Fixed (F10): the tick ring's top is 0.19 and the hold ring is ±0.05. No count
  changes. [Spec §FR-007, clarification Q2; research D2]
- [x] CHK012 Does the tick ring cross every trail at its tick, and does the sync ring lie under every bloom bead, on
  every detail row? With 18 and 8 segments on rows 1 and 3 some flower rays met a ring edge, up to 7 % inside the
  corner radius. Fixed (F25, O8 accepted 2026-12-26): ring segments 24, 24, 12, 12, and a host test requires a corner
  on every ray for 2, 3 and 4 flowers on all four rows. [Spec §FR-007, §US2 AS2, clarification Q4; Plan open point O8;
  contracts/scene.md §8 `ringsHaveACornerOnEveryRay`]
- [x] CHK013 Are the gaps between shapes merged into one part quantified, with interpenetration allowed only where
  stated? [Spec clarification Q2 "Shapes merged"; research D2 `PROBE gaps`]
- [x] CHK014 Are the manifold rules measurable (closed after the weld, two triangles per edge, consistent winding,
  outward faces, no degenerate triangle)? [Spec §FR-009, §US3 AS1, §SC-003]
- [x] CHK015 Are the bounds stated (lowest y 0, highest 1.690 over the curriculum and 2.77 under the rules, bounding
  radii 4.237 … 9.438) with the shared framing camera? [Spec §Model predictions "Bounds"; research D1, D8]

## Colour-free cues and accessibility

- [x] CHK016 Is colour excluded as the only carrier of a flower's identity, a gust, a locked slot, a common bloom, a
  lone bloom, a spent pip, a sync and a wilt, each with its named shape, height or count? [Spec clarification Q2
  "Rejected", §FR-004 … 007, §Replay "Accessibility"]
- [x] CHK017 Are the colour roles and their values the same in the spec, contract, data model and plan? The spec gives
  seven colours, one per part kind; the contract had nine roles (one, `gust`, for no part) and the plan named hues per
  flower and separate sync and wilt colours. Fixed (F11): seven roles, the spec's colours; the hues are R03-G21-05's.
  [Spec §GL-still acceptance "Colour roles"; contracts/scene.md §3; Plan §Game identity]
- [x] CHK018 Are touch, VoiceOver, text and Reduce Motion stated as out of scope with the gate that owns each? [Spec
  §Replay "UI behaviour", "Accessibility"]

## Determinism and pins

- [x] CHK019 Is the compiler a pure function of (level, loop, tick, tier), with clock, randomness, GPU state, UIKit and
  the variety record excluded? [Spec §FR-001, §Nonfunctional guardrails]
- [x] CHK020 Are hash-seed and completion-order effects excluded, and is a colliding cache key impossible? [Spec
  §Nonfunctional guardrails "No pseudorandom generator"; research D7]
- [x] CHK021 Is every phase, bloom, lone count and verdict read from one readout, with no rule repeated in the scene?
  [Spec §FR-007, §US4 AS3; research D4]
- [x] CHK022 Are the model's predictions traceable: 29 committed facts reproduced first, prediction digest `5b3fc9eb…`,
  records digest `271add8b…`, counts digest `ee693283…`? Fixed (F21): the spec no longer says that the plan has still to
  reproduce the catalog digest and the fingerprints. [Spec §Model predictions; research §Model reproduction, D3]
- [x] CHK023 Is the RECORD rule complete (two agreeing exit-0 host runs, then the pins, `host-scene-r2`, `pin-set`, no
  pin per platform)? [Spec §Lessons "Pins and probes"; research D11; Plan §Run-checks 15 … 18]
- [x] CHK024 Is the numeric tolerance stated (positions within 1e-9, digests bit for bit)? [research D10; Plan §Numeric
  stability]

## Detail rows and vertex budgets

- [x] CHK025 Are the four detail rows and the four budgets given as numbers with their source? [Spec clarification Q4,
  §US2 AS1; research D6; `BatchPlanner.swift` `round3`]
- [x] CHK026 Do the spec's vertex counts equal the model's? A plain box bead has 24 vertices, not 20. Fixed (F2,
  amendment A2): row sums 1,201,391 / 941,759 / 680,367 / 529,455, pg-096 9,887, pg-018 2,682 and the scene table.
  [Spec §SC-001, §Model predictions, §Edge Cases; research D6]
- [x] CHK027 Is the rules bound legal and stated per row? It locked all eight slots, which a level refuses. Fixed (F1,
  amendment A1): 39,426 / 34,658 / 26,839 / 23,975 vertices with their triangles. [Spec clarification Q4, §Reasons that
  cannot fire; research D6]
- [x] CHK028 Is the step-down defined (next row, recorded, nothing dropped, `.budget` past the last row) with a test
  budget and its expected rows? [Spec §FR-008, §US2 AS3; research D6 "Step-down seam"]
- [x] CHK029 Is "every row strictly fewer vertices" stated and true for all 800 scenes? [Spec §SC-002; research D6]

## Caching, memory and performance

- [x] CHK030 Is each part's rebuild rule stated, with the measured step counts (311 edits: loop 311, flower 307, trail
  311, verdict 193, others 0)? [Spec §FR-010, §US1 AS3; research D7]
- [x] CHK031 Do the key counts agree between spec and model? Fixed (F3, amendment A3): 985 trail keys, 2,245 keys per
  row, at most 38 per level. [Spec §SC-005, §Model predictions "Witness cache"; research D7]
- [x] CHK032 Is the capacity enough for a witness replay on four rows, and is the intern table's reset defined so that
  no stored mesh can answer for another record? Fixed (F4, amendment A4, O2): 256 entries for 152; table and cache are
  cleared together before the next text is interned. [Spec §Nonfunctional guardrails "Bounded work"; research D7]
- [x] CHK033 Is memory given by arithmetic with bytes per vertex and index, and never called a measurement? [Spec
  §Replay "Memory"; research D12; `MeshCache.swift` `byteSize`]
- [x] CHK034 Is GPU ownership defined: one context generation, release on memory warning, teardown and loss, rebuild
  from the CPU snapshot? [Spec §FR-011, §Nonfunctional guardrails "GL context ownership"; Plan §Context lifecycle]
- [x] CHK035 Does the 50 ms compile criterion say who compares the value? It was printed only. Fixed (F23): the tick
  reads it against 50 ms and records a finding above it; no test asserts a wall-clock time. [Spec §SC-008; Plan
  §Run-checks 28]

## Fail-closed cases

- [x] CHK036 Is the refusal order complete and the same everywhere (tier, tick, "slots", "slot <s>", "locked <s>"), with
  the code `r3-g21.scene` and nothing built before the checks pass? [Spec §FR-012; research D5; contracts/scene.md §5]
- [x] CHK037 Can the proposed error type be used with the shared build and row plan? They need `SceneBudgetFailure` and
  `mesh(part:reason:)`; the contract had neither. Fixed (F13). [contracts/scene.md §3, §5; Plan §Swift boundary;
  `SceneMeshBuild.swift`, `SceneRowPlan.swift`]
- [x] CHK038 Is every reason that cannot fire listed with its argument and an asserting test? Rests on F1 and F4. [Spec
  §Reasons that cannot fire; research D13]
- [x] CHK039 Is a GL failure defined (reason reported, only black drawn, state untouched), with a named test? The
  contract named only the stills test. Fixed (F15): `releaseAndRebuild` and `failureDrawsNothingPartial`. [Spec §US5
  AS2, §FR-011; contracts/scene.md §8]

## Shared lifts, adoption and naming

- [x] CHK040 Is each lift given with its signature, behaviour, refusals and baseline lines (+4 / −0), and are the reused
  builders named with a reason for not copying them? [contracts/beads.md; contracts/spoke-layout.md; research D0]
- [x] CHK041 Is the bead builder's name settled between this gate and R03-G20-04 for either install order? Fixed (F19,
  O1 ruled): `Mesh.beads(at:shapes:)` with `BeadShape`. [Spec clarify Q1; Plan open point O1, §Order of work 2]
- [x] CHK042 Is Pendulum Timeglass's adoption provable: pins unedited, two call sites, 281 declarations? `pt-forwards`
  exits 0 for one site as well, and its pattern would have counted doc comments. Fixed (F17): pattern `try Mesh.beads(`,
  printed count 2. [Plan §Run-checks 8 … 11; contracts/scene.md §2]
- [x] CHK043 Does the check against private spoke and glyph math cover the whole scene target? It read one file, while
  the plan claimed no `try!` in the target. Fixed (F17): three files, all three names printed. [Plan §Run-checks 20,
  §Swift boundary; research D0]
- [x] CHK044 Are the public type names free and prefixed `Bloom…`, clear of Standing Wave Garden's `Garden…` scene
  types? Fixed (F7, amendment A7): stated in the spec. [Spec §Key Entities; research D0 "Copy check"]
- [x] CHK045 Is the predicted public declaration count derived from the contract? The plan said 283 and about 72 new
  lines, the contract about 61; the listed lines give 68 in the scene. Fixed (F14): 291 = 212 + 68 + 11, confirmed by
  the contract compile. [Spec §Lessons "Documented declarations"; Plan §Run-checks 26; contracts/scene.md §3]
- [x] CHK046 Are the conditions for rejecting the feature as a duplicate stated? [Spec §Rejection as a duplicate]

## GLSL ES 3.00 portability

- [x] CHK047 Is it stated that this gate adds no GLSL, uniform or attribute, with the shared program's use and 32-bit
  indices, and that R03-G21-05 owns the look's GLSL ES 3.00 work? [Spec §Replay "Portability", §Canonical overrides]

## Licensing, originality, paid content, privacy and no ads

- [x] CHK048 Is every mesh generated from the level's numbers and the repository's code, with no asset, font, texture or
  third-party code? [Spec §Nonfunctional guardrails, §Replay "Originality and licensing"]
- [x] CHK049 Is the picture's identity told apart from Pendulum Timeglass's and Time-Lock Labyrinth's? [Spec §Rejection
  as a duplicate "Identity"; Plan §Game identity]
- [x] CHK050 Is entitlement untouched, and are network, purchase, tracking and advertising code excluded? [Spec
  §Canonical overrides "Packaging", §Replay "Paid content, privacy, no ads"; Plan §Constitution Check VIII, XII]

## Edge cases and impossible states

- [x] CHK051 Do the edge cases name real levels and loops that show them? pg-022's loop after its first edit is `2332`;
  `2312` is its target. Fixed (F6, amendment A6). [Spec §Edge Cases, §Counterexamples 1 … 3]
- [x] CHK052 Are the impossible states listed so that tests can assert them, among them a cursor off its tick and a
  verdict other than the physical judge's? [Spec §Impossible states]

## Testing and evidence

- [x] CHK053 Is a named test given for each success criterion? The contract had none for the 24-loop replay, the
  unchanged play state, the focus tick, the layout and the rebuilt fixtures' fingerprints. Fixed (F15). [Spec §SC-001 …
  008; contracts/scene.md §8]
- [x] CHK054 Can every run-check run as written? The plan and quickstart gave the gate and name as positional arguments,
  which `migration_ledger.py run-check` refuses. Fixed (F9): `--gate` and `--name`. [Plan §Run-checks; quickstart.md]
- [x] CHK055 Are stills written once and compared? The write folder was exported before the scene runs too, and nothing
  compared the printed hashes with `SHA256SUMS`. Fixed (F16): only `stills-27-x` writes; its five hashes equal those of
  `sim-27-x` and of `SHA256SUMS`. [Plan §Simulator route, §Run-checks 23 … 25; quickstart.md §5]
- [x] CHK056 Do the time estimates agree? `host-scene` was 200 … 320 s in the plan and 100 … 170 s in research D9. Fixed
  (F20). It is also stated that `build-experience` compiles an empty target on macOS (F24). [Plan §Host SwiftPM
  commands, §Run-checks 22; research D9, D14]
- [x] CHK057 Are all evidence types named, device samples deferred until ImplementationLock-100, simulator frames never
  called device evidence, and a false green from a Markdown checkbox ruled out? [Spec §Exit gates "Evidence types",
  §Assumptions; this checklist's ownership note]

## The plan's open points

- [x] CHK058 Is the runtime scope the same in the spec, plan and quickstart (O5)? Fixed (F8): iOS 27.2 here; every iOS
  26.5 run of this game and the comparison between the runtimes at X-R03-G21; no Pendulum Timeglass simulator run; the
  two iOS 26 steps of the reference regression stay. [Spec §FR-011, §SC-005, 006, 008, §Exit gates; Plan open point O5]
- [x] CHK059 Are the simulator route and the contract compile settled (O3, O6)? Fixed (F5, F19, amendment A5): the
  spec's exit gates name the export; the scene contract is compiled there before agents draft. [Spec §Exit gates,
  §Lessons "Contract compile first"; Plan §Simulator route, §Order of work 4]
- [x] CHK060 Is the CI move planned without a letter collision (O4)? Fixed (F18): measure group c first, then group e,
  then the next free letter, f being taken by R03-G16-06. [Spec clarify Q4; Plan open point O4, §Run-checks 21, F1 … F3]

## Notes

- Drafted 2026-12-26 for the lead's evaluation: 60 items, none ticked. Expected: all 60 pass (31 as written, 29 with or
  resting on a fix); none is expected to stay open.
- F1 rules bound with 7 locked slots (A1); F2 vertex counts (A2); F3 key counts (A3); F4 cache 256 and reset (A4, O2);
  F5 export route in the exit gates (A5); F6 pg-022's loop (A6); F7 type prefix (A7); F8 iOS 26.5 to X-R03-G21 (O5), 47
  run-checks; F9 run-check arguments; F10 tick ring above the verdict rings; F11 seven colour roles; F12 `String` part
  kinds; F13 error conformance; F14 public count 291; F15 missing tests named; F16 one still writer, hashes compared;
  F17 grep criteria; F18 CI letter (O4); F19 rulings O1, O3, O6, O7; F20 host estimate; F21 wording; F22 ring segments
  recorded as plan O8; F23 compile-time criterion; F24 `build-experience`'s meaning; F25 ring segments 24, 24, 12, 12
  (O8, accepted) with every count of rows 1 and 3.
- `/speckit-implement` reads these markers; it does not change them.
- Evaluated by the lead on 2026-12-26 under the owner's standing delegation: 60 of 60 items pass after F1 … F25. The
  model was rerun (prediction digest `5b3fc9eb…`), and the locked-slot rule and `SceneBudgetFailure` were read in the
  source. The ring corners are proven by arithmetic here and by `ringsHaveACornerOnEveryRay` at implement.
