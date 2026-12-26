# Requirements Quality Checklist: R03-G20-04 — Time-Lock Labyrinth scene compiler

**Purpose**: unit tests for English for the requirements of R03-G20-04, modelled on R03-G18-04's scene checklist and
R03-G16-06's interaction.md. It covers:

- completeness of the parts, records and files;
- geometry clarity;
- colour-free cues and accessibility;
- determinism and pins;
- detail rows and vertex budgets;
- caching, memory and performance;
- fail-closed cases;
- shared lifts, adoption and naming;
- GLSL ES 3.00 portability;
- licensing, originality, paid content, privacy and no ads;
- edge cases and impossible states;
- testing and evidence;
- the plan's open points O1 … O6.

**Created**: 2026-12-26
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluates these items under the
owner's standing delegation. Where an item failed while this list was drafted, the document was corrected first and the
item names the correction (F1 … F22, listed under Notes).

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record (evidence types: exact command exit, independent replay proof, final render still with SHA-256, source
hash, simulator result bundle, and signed device samples only after ImplementationLock-100).

## Completeness

- [x] CHK001 Are the eleven part kinds given with their order, index, presence condition and counts (10 … 21 parts over
  the curriculum, 25 at most)? [Spec §US1 AS1, §FR-001, clarification Q2]
- [x] CHK002 Is the part order the same in every document? Research D2 interleaved door and dial per gate, while the
  spec, the model and its records digest put all doors before all dials. Fixed (F9). [Spec §FR-001, §Model predictions;
  research D2; data-model.md §3]
- [x] CHK003 Is every shape of every part given with its size, height, keys and shared builder, the same in the spec and
  the contract? [Spec clarification Q2; contracts/scene.md §3 part table]
- [x] CHK004 Is every record's integer text defined once? The data model's lines (corridors, door, traveler, sentinel,
  swap) contradicted clarification 5 and the model. Fixed (F7). [Spec clarification Q5; data-model.md §3]
- [x] CHK005 Does the example (`r03-g20-fx-small`'s solution at tick 15, records digest `7ee528a0…`) follow from that
  definition? Rests on F7. [Spec §Model predictions]
- [x] CHK006 Are the shown tick and the focus tick defined for an escaped, caught, stranded and certified-impossible
  run? [Spec clarify Q2, §Input schema; research D4; contracts/scene.md §3 `focusTick`]
- [x] CHK007 Is every input field bounded, with the board rule named? [Spec §Input schema; data-model.md §1]
- [x] CHK008 Is every new or edited file listed with one owner, the same in the spec and the plan? Fixed (F4, F20): five
  PNGs in this gate, the fixtures file added to the spec, four new targets. [Spec §Proposed files; Plan §Project
  Structure, §Parallel work and ownership; research D1]
- [x] CHK009 Are the canonical overrides complete: experience R03-G20 in the existing package, no app target, bundle
  identifier, scheme, listing, presenter or registration; the premium entitlement from the shared purchase controller;
  the id namespaces and the feature directory? [Spec header, §Canonical overrides "Packaging"]

## Geometry clarity

- [x] CHK010 Is the layout fixed by formula for every level (cell centres, tick t at y 1.60 + 0.25 t, bed margin 0.40)?
  [Spec §FR-002, clarification Q1]
- [x] CHK011 Are the present (y ≤ 1.22) and the time stack (from y 1.60) separated by number, with the reason for the
  pitch? [Spec clarification Q1]
- [x] CHK012 Are the gaps between shapes merged into one part quantified, with interpenetration allowed only between
  parts? [Spec clarification Q2 "Shapes merged"; research D2; Plan §Numeric stability]
- [x] CHK013 Is the door's orientation defined for every gate index (across the step into it, index ≥ 1)? [Spec
  clarification Q2 "door k"; research D2]
- [x] CHK014 Are the manifold rules measurable (closed after the weld, two triangles per edge, consistent winding,
  outward faces, no degenerate triangle)? [Spec §FR-009, §US3 AS1, §SC-003]
- [x] CHK015 Are the bounds stated (lowest y 0, highest 1.70 + 0.25 H, still radii 3.7523 … 6.3190) with the shared
  framing camera? [Spec §Model predictions "Bounds", §GL-still acceptance; research §Scratch compile]

## Colour-free cues and accessibility

- [x] CHK016 Is colour excluded as the only carrier of a sentinel's identity, a locked gate, an open door, a waited
  tick, an open slot, an escape and a contact, each with its named shape, height or count? [Spec clarification Q2
  "Rejected", §Replay "Accessibility"]
- [x] CHK017 Is a waited tick told from a moved one by shape and by the right slot ((t − 1) mod L)? [Spec §FR-005,
  §Counterexamples 1]
- [x] CHK018 Are touch, VoiceOver, text and Reduce Motion stated as out of scope with the gate that owns each? [Spec
  §Replay "UI behaviour", "Accessibility"]

## Determinism and pins

- [x] CHK019 Is the compiler a pure function of (level, patterns, tick, tier), with clock, randomness, GPU state and
  UIKit excluded? [Spec §FR-001, §Nonfunctional guardrails]
- [x] CHK020 Are hash-seed and completion-order effects excluded, and is a colliding cache key impossible? [Spec
  §Nonfunctional guardrails "No pseudorandom generator"; data-model.md §4]
- [x] CHK021 Is every position, wait, slot and verdict read from one readout and `physicalJudge`, with no rule repeated
  in the scene? [Spec §FR-007, §US4 AS3]
- [x] CHK022 Are the model's predictions traceable: 16 committed facts reproduced first, prediction digest `60725005…`,
  derived digest `32a7a4cd…`, records digest `5cf6284c…`? The documents named a `model/` folder that does not exist.
  Fixed (F11). [Spec §Model predictions; research §Model rerun; quickstart.md §Models]
- [x] CHK023 Is the RECORD rule complete (two agreeing exit-0 host runs, then the pins, `host-scene-r2`, `pin-set`, no
  pin per platform)? [Spec §Lessons "Pins and probes"; Plan §Run-checks 15 … 18]

## Detail rows and vertex budgets

- [x] CHK024 Are the four detail rows and the four budgets given as numbers with their source? [Spec clarification Q4,
  §US2 AS1; research D5; `BatchPlanner.swift` :118–121]
- [x] CHK025 Is the rules bound a legal level and stated per row (37,003 / 30,191 / 27,604 / 23,000 vertices; five of
  six gates locked)? [Spec clarification Q4, §Model predictions, §Reasons that cannot fire]
- [x] CHK026 Is the step-down defined (next row, recorded, nothing dropped, `.budget` past the last row) with test
  budgets and their expected rows (11,000 → row 2 with 10,516; 7,000 → refused at 7,748)? [Spec §FR-008, §US2 AS3]
- [x] CHK027 Is "every row strictly fewer vertices" stated for all 800 scenes, with the row sums? [Spec §SC-001,
  §SC-002]

## Caching, memory and performance

- [x] CHK028 Is each part's rebuild rule stated with the measured step counts (362 toggles: dial 362, path 285, verdict
  244, traveler 122, door 109, others 0)? [Spec §FR-010, §US1 AS3; data-model.md §4]
- [x] CHK029 Is the cache large enough for a witness replay on four rows (180 keys of 256; 13,835,520 bytes of 32 MiB)?
  [Spec §Nonfunctional guardrails "Bounded work"; research D6]
- [x] CHK030 Is memory given by arithmetic with bytes per vertex and index, and never called a measurement? The plan
  gave the upload size as `MeshCache.byteSize`. Fixed (F6): 1,654,112 bytes by the cache's measure, 1,358,088 uploaded.
  [Spec §Replay "Memory"; Plan §Technical Context]
- [x] CHK031 Is GPU ownership defined: one context generation, release on memory warning, teardown and loss, rebuild
  from the CPU snapshot? [Spec §FR-011, §Nonfunctional guardrails "GL context ownership"; Plan §Context lifecycle]
- [x] CHK032 Does the 50 ms compile criterion say who compares the value, and is its estimate sound? Fixed (F13): the
  tick compares and records a finding; about 19 ms, scaled from pt-093's 6,726 vertices, not 17,912. [Spec §SC-008;
  Plan §Run-checks 27; research D11]

## Fail-closed cases

- [x] CHK033 Is the refusal order complete and the same everywhere (tier, tick, "gates", "gate <k>", "locked <k>"), with
  the code `r3-g20.scene` and nothing built before the checks pass? [Spec §FR-012; research D7]
- [x] CHK034 Can the proposed error type be used with the shared build and row plan? They require
  `mesh(part:reason:)` and `budget(tier:vertices:)`; the documents had `mesh(MeshError)` and a bare `budget`. Fixed
  (F8). [data-model.md §2; contracts/scene.md §3; research D7]
- [x] CHK035 Is every reason that cannot fire listed with its argument and an asserting test? [Spec §Reasons that cannot
  fire]
- [x] CHK036 Is a GL failure defined (reason reported, nothing partial drawn, state untouched), with a named test? The
  contract had none. Fixed (F14): `failureDrawsNothingPartial` and its seams. [Spec §US5 AS2, §FR-011;
  contracts/scene.md §4, §6]

## Shared lifts, adoption and naming

- [x] CHK037 Is the shared builder's contract the same in this gate and R03-G21-04 for either install order (name,
  signature, refusals, vertex and index order, tests, badge)? Fixed (F1). [contracts/beads.md; Spec clarification Q6,
  clarify Q4]
- [x] CHK038 Is it stated that both games' echo stacks are expressible with it at equal counts and bytes? Fixed (F1):
  800 path parts and 1,904 Pendulum Timeglass parts equal in a scratch build. [research §Scratch compile]
- [x] CHK039 Is Pendulum Timeglass's adoption provable: both loops forward, pins unedited, 281 declarations? Fixed (F3).
  [Spec clarification Q6; Plan §Run-checks 8 … 11]
- [x] CHK040 Is the API baseline change predicted per branch (A +4 / −0 to 6,555; B none) with the sorted positions?
  Fixed (F2, O6). [Spec §Lessons "API baseline"; Plan §Run-checks 6]
- [x] CHK041 Is every new public declaration listed, so that the count is predicted? The contract listed the compiler
  and the cache only. Fixed (F10): 58 in the scene, 292 = 223 + 58 + 11. [Spec §Lessons "Documented declarations";
  contracts/scene.md §3, §4; Plan §Run-checks 25]
- [x] CHK042 Do the type names carry one prefix, and do the part-kind words of the records and the README come from the
  type's raw values? [Spec §Lessons "README facts"; contracts/scene.md §3]
- [x] CHK043 Does every shape that another game already builds go through a shared function? The dial pointer repeats
  Pendulum Timeglass's expression, which R03-G21-04 lifts as `SpokeLayout.point`; branch A lifts it too. Fixed
  (F21, O6 ruled). [Plan open point O6; research D10b; Spec §Rejection as a duplicate]

## GLSL ES 3.00 portability

- [x] CHK044 Is it stated that this gate adds no GLSL, uniform or attribute, with the shared program's use and 32-bit
  indices, and that R03-G20-05 owns the look's GLSL ES 3.00 work? [Spec §Replay "Portability", §Canonical overrides]

## Licensing, originality, paid content, privacy and no ads

- [x] CHK045 Is every mesh generated from the level's numbers and the repository's code, with no asset, font, texture or
  third-party code? [Spec §Nonfunctional guardrails, §Replay "Originality and licensing"]
- [x] CHK046 Is the picture's identity told apart from Pendulum Timeglass's although the builders are shared? [Spec
  §Rejection as a duplicate "Identity"; Plan §Game identity]
- [x] CHK047 Is entitlement untouched, and are network, purchase, tracking and advertising code excluded? [Spec
  §Canonical overrides "Packaging", §Replay "Paid content, privacy, no ads"]
- [x] CHK048 Is the plan checked against the constitution's own principles I … XIII with II-a? The table used
  CLAUDE.md's rule names. Fixed (F12). [Plan §Constitution Check]

## Edge cases and impossible states

- [x] CHK049 Do the edge cases name real levels and fixtures (wait, swap, contact in the hold, contact after the hold,
  certified impossible, 121 ticks) with their numbers? [Spec §Edge Cases, §Counterexamples 1 … 3]
- [x] CHK050 Are the impossible states listed so that tests can assert them, among them escape rings on a caught run and
  a panel that disagrees with its slot? [Spec §Impossible states]

## Testing and evidence

- [x] CHK051 Is a named test given for each success criterion and each refusal reason? Fixed (F14): `refusals` names all
  five reasons. [Spec §SC-001 … 008; contracts/scene.md §6]
- [x] CHK052 Are the expected test counts derived from the contract? Fixed (F15): `host-shared` 8, `host-scene` 36 in 2
  suites, `host-scene-r2` 37 in 3, three still tests. [Plan §Host SwiftPM commands; contracts/scene.md §6]
- [x] CHK053 Are stills written once and compared by a command that can pass? `--dir` fails with one runtime, and
  nothing tied the printed hashes to `SHA256SUMS`. Fixed (F5). [Plan §Run-checks 22 … 24, §Simulator route;
  quickstart.md]
- [x] CHK054 Is the runtime scope the same everywhere? Fixed (F4): iOS 27.2 here; every iOS 26.5 run of this game and
  the comparison at X-R03-G20; the two iOS 26 steps of the reference regression stay. [Spec §FR-011, §SC-005, 006, 008,
  §Exit gates; Plan §Run-checks]
- [x] CHK055 Do the run-check rows and counts agree after renumbering (43 rows; 50 run-checks on branch A, 31 on branch
  B, 1 conditional), with no unresolved suite name? Fixed (F18, F19). [Plan §Run-checks; Spec §Exit gates]
- [x] CHK056 Are all evidence types named, device samples deferred until ImplementationLock-100, simulator frames never
  called device evidence, and a false green from a Markdown checkbox ruled out? [Spec §Exit gates "Evidence types",
  §Assumptions; this checklist's ownership note]

## The plan's open points

- [x] CHK057 Are O1 … O5 recorded as ruled with their effect in the text? Fixed (F19). [Plan §Open points and the lead's
  rulings]
- [x] CHK058 Is the simulator route settled and written as steps, with the frameworks APFS-cloned and the real path kept
  out of the documents? Fixed (F16). [Plan §Simulator route; research D8]
- [x] CHK059 Is the CI move planned without a letter collision, with both group checks after it? Fixed (F17). [Spec
  clarify Q1; Plan §Run-checks 28 … 31, 43; research D9]

## Notes

- Drafted 2026-12-26 for the lead's evaluation: 59 items, none ticked. Expected: 58 pass (35 as written, 23 with or
  resting on a fix); CHK043 passes with the ruling on O6.
- F1 `Mesh.beads` and its contract; F2 API +2; F3 both Pendulum Timeglass loops; F4 iOS 26.5 to X-R03-G20; F5 one still
  writer, `stills-copy-equal`; F6 GPU bytes; F7 records text; F8 error cases; F9 part order; F10 public declarations
  listed; F11 model folder; F12 constitution table; F13 compile-time estimate and criterion; F14 failure and refusal
  tests; F15 test counts; F16 simulator route; F17 CI letter; F18 `host-shared` common, rows renumbered; F19 exit gates
  and rulings; F20 small corrections; F21 dial pointer (O6); F22 requirements.md notes.
- **Analyze (2026-12-26):** the items stand as evaluated; the branch they left open is settled. R03-G21-04 lifted
  `Mesh.beads` and `SpokeLayout` (`f622e65c3`) and this gate adopts them. For CHK037 … CHK040, CHK043, CHK052, CHK055
  and CHK059 read: no API change here, `host-shared` 11 tests, 31 run-checks and one conditional row, next CI letter g.
- `/speckit-implement` reads these markers; it does not change them.
- Evaluated by the lead on 2026-12-26 under the owner's standing delegation: 59 of 59 items pass. O6 is ruled (lift
  `SpokeLayout` with the beads on branch A). The two iOS 26 steps inside `reference-2` stay, since rule 13 asks for all
  seven reference steps.
