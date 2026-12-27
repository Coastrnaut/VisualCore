# Requirements Quality Checklist: R03-G21-05 — Phase Garden lighting and visual signature

**Purpose**: judge whether the written requirements of the look are complete, clear, consistent and measurable before
the tasks step.
**Created**: 2026-12-26
**Feature**: [spec.md](../spec.md)

**Ownership**: the items are drafted unchecked; the lead sets the boxes at the checklist step. `[x]` means that the text
answers the question. It does not mean that code exists or works. A checked box is never evidence: a task is proved by
its command's exit and log, a replay, a still with its SHA-256 or a simulator result, and later by a device sample. FR-,
SC- and US numbers are those of R03-G21-05.

## Requirement completeness

- [x] CHK001 Does every part kind of the scene (ground, loop, pollen, flower, trail, cursor, verdict) and the backdrop
  have a class, a formula, a cap and a program? [Completeness; Spec §Surface classes, §FR-003; contracts/shaders.md
  §Programs and uniform vectors]
- [x] CHK002 Are all inputs of a frame named (one snapshot or two, level, palette, variety, frame index, eye, both
  accessibility settings), and wall-clock time excluded? [Completeness; Spec §Input schema, §FR-008, §FR-010]
- [x] CHK003 Is every look field given with range, value per tier and place in the encoding, so that the digest can be
  computed from the text? [Completeness; contracts/look.md §Look values, §Canonical encoding]
- [x] CHK004 Do the package edits name every target that gains a product, the scene tests included? [Completeness; Plan
  §Technical Context; Spec §Proposed files]
- [x] CHK005 Does every promised proof have a named test, the replay of the five witnesses and one picture per tier
  included? [Completeness; Spec §Replay, US5 AC1; contracts/shaders.md §Simulator tests]

## Clarity

- [x] CHK006 Is the pointer's motion one formula with direction, centre and loop wrap, so that nobody turns the sphere
  itself? [Clarity; Spec §Clarifications Q2; contracts/motion.md §Step rule; plan ruling R3]
- [x] CHK007 Are G, O and every share of a step formulas in p, with the values at p = 0, 0.6 and 1? [Clarity; Spec
  §Clarifications Q3, §Step shares; data-model §Derived values]
- [x] CHK008 Is a petal's age defined from the trail record and told apart from its number? [Clarity; Spec §Petals,
  §Counterexamples 3; contracts/motion.md §States]
- [x] CHK009 Is the band rule written over one scalar with origin and pitch, and is the scalar named? [Clarity; Spec
  §Reuse (Need on `GhostTrail`); contracts/motion.md §Codes]

## Consistency

- [x] CHK010 Do spec, plan, research, data model and contracts say the same about the pointer: shifted by its centre's
  turn, never turned as a body? [Consistency; Spec US4 AC1, §Edge Cases, §SC-004; research D0, D4; plan decision 3]
- [x] CHK011 Do all documents name the same sizes for the measuring draws: 512 px, and 1,024 px for the glow band of
  pg-041 and pg-081? [Consistency; Spec §SC-005, §GL-still acceptance, §Lessons; plan R4; research D8]
- [x] CHK012 Are the uniform counts of spec, research and contract equal and below 32? [Consistency; Spec §Nonfunctional
  guardrails; research D6; contracts/shaders.md §Programs and uniform vectors]
- [x] CHK013 Do spec and plan use the same row names and the same number of unedited scene files? [Consistency; Spec
  §Exit gates, §Lessons; plan §Run-checks, §Project Structure]
- [x] CHK014 Is one draw order given everywhere (opaque parts, then petals far to near), with the split of a flower into
  three parts? [Consistency; Spec §Draw order; contracts/motion.md §Drawn parts; contracts/shaders.md §Drawing]

## Light and colour

- [x] CHK015 Is every cap a number (0.25 and 0.07) below the soft start 0.275, with the four glowing classes named and
  all others excluded? [Measurability; Spec §Clarifications Q6, §Glow table]
- [x] CHK016 Is the class order true for every normal, or are the pairs named that can meet at the cap? [Consistency;
  Spec §Class luminance order; model g2105]
- [x] CHK017 Is the bloom light bound to both records, code `c` and verdict `synced`, and are the lone, partial, lost
  and unsynced cases excluded by name? [Coverage; Spec §FR-006, §Edge Cases, §Counterexamples 2]
- [x] CHK018 Is the petals' blend complete: opacity, premultiplied after the encode, order within and between heads,
  ties, culling? [Clarity; Spec §FR-005, §Clarifications Q10; contracts/motion.md §Drawn parts]

## Motion and reversibility

- [x] CHK019 Is bit equality of a forward and a backward frame founded on one stored value, and are the drawn frames
  that prove it named? [Measurability; Spec §Clarifications Q1, §SC-004; contracts/motion.md §Present]
- [x] CHK020 Does each part say what is drawn at the ends of a step, at the full ring and after it, with figures that
  agree with G and O? [Consistency; Spec §Model predictions; quickstart step 7]
- [x] CHK021 Are all cuts listed (jump, edit, Reduce Motion, N = 0, unequal snapshots, bad frame) with one result?
  [Completeness; Spec §FR-007, §Edge Cases; contracts/motion.md §Present]

## Measurability

- [x] CHK022 Is the glow-band measurement complete: which test, which row, which sizes and tiers, which masks, what
  memory and what time? [Measurability; Spec §SC-005; plan §Memory budget, row 25; contracts/shaders.md §Simulator
  tests]
- [x] CHK023 Is it defined which pixels belong to a class when every part stands over the bed? [Clarity; Spec US1,
  §SC-002; plan §Tests by name]
- [x] CHK024 Does every filtered test row state its expected number of tests, since a filter that matches nothing also
  exits 0? [Measurability; Plan §Run-checks rows 7, 9 … 12, 23 … 25, 32]
- [x] CHK025 Can the probe row fail its purpose visibly, although the probe itself never fails? [Measurability; Plan row
  7; contracts/motion.md §Expected probe lines]
- [x] CHK026 Does the slow-expression row say what its exit code and a build without recompiling do not show?
  [Measurability; Plan row 30]
- [x] CHK027 Is a look digest other than the predicted one a finding to explain, never a value to pin silently?
  [Clarity; Plan §Run-checks (RECORD rule); research D7]

## Scenarios and refusals

- [x] CHK028 Is each failure mapped to one path and one recorded reason, and does an uncoded part stay dark and still?
  [Coverage; Plan §Swift ↔ GLSL boundary; Spec §Edge Cases; research D10]
- [x] CHK029 Is the refusal order fixed, are at least 12 invalid looks named, and are refusals that cannot fire listed
  with their test? [Measurability; contracts/look.md §Refusals; Spec §FR-011, §SC-007]
- [x] CHK030 Are the rare cases tied to a named level (cascade, two of three open, lost common bloom, wilt, lit hold
  ring)? [Coverage; Spec §Edge Cases, §GL-still acceptance]

## Reuse and API

- [x] CHK031 Can the work proceed by the text in both `GhostTrail` branches: which rows run, which wait, and which task
  ends the wait? [Dependency; Plan §GhostTrail branches; research D2]
- [x] CHK032 Is it decided by a command, at a named moment, who lifts the held share, with the rows of either outcome?
  [Dependency; Plan §Work order, ruling R2; Spec §FR-012]
- [x] CHK033 Are a second blend, cull, sort, easing, ghost weight, band rule or lamp sum forbidden, each with a row that
  looks for it? [Coverage; Spec §Rejection as a duplicate; plan rows 15 … 20]

## Accessibility

- [x] CHK034 Is the flash limit given with window, region and source, and does each sequence name a scene in which
  something changes? [Measurability; Spec §SC-006; contracts/shaders.md §Effects graph and flash budget]
- [x] CHK035 Is Reduce Flashing a measured effect, and does Reduce Motion stop both the step and the beat?
  [Measurability; Spec US4 AC3, §SC-006]
- [x] CHK036 Does every state have a cue without colour, and is the one weak cue (the slot pointer's size) handed to a
  gate? [Coverage; Spec §State cues; plan ruling R8, §Carried forward]
- [x] CHK037 Are cuts, which nothing slows, covered by a duty of the gate that owns the requests, with a number?
  [Coverage; Spec §Assumptions; contracts/shaders.md §Effects graph and flash budget]

## Evidence

- [x] CHK038 Is the first iOS compile required before the push, on the exact commit, and again after every later edit of
  an iOS file? [Coverage; Plan §Work order, §Simulator route; quickstart step 4]
- [x] CHK039 Are the five stills fixed by level, tick, size, tier, beat and folder, with the thing that must be readable
  in each? [Clarity; Spec §GL-still acceptance; quickstart step 6]
- [x] CHK040 Are predictions, simulator results and later device evidence kept apart, with every iOS 26.5 run at
  X-R03-G21 and no asset, network, purchase or advertising code? [Clarity; Spec §Exit gates, §GL-still acceptance; plan
  §Simulator matrix]

## Evaluation (lead, 2026-12-26, under the owner's standing delegation)

Every cited passage was read in the documents with the fixes F1 … F18 in place: 21 items pass as written, 19 after a
fix, none fails. The line numbers were moved with their lines at analyze (2026-12-26).

| Item | Result | Answered by |
|---|---|---|
| CHK001 | pass | `spec.md:519`, `contracts/shaders.md:14` |
| CHK002 | pass | `spec.md:470`, `spec.md:422` |
| CHK003 | pass | `contracts/look.md:11`, `contracts/look.md:46` |
| CHK004 | pass after fix F12 | `plan.md:28`, `spec.md:855` |
| CHK005 | pass after fix F14 | `spec.md:751`, `contracts/shaders.md:235` |
| CHK006 | pass after fix F1 | `contracts/motion.md:44`, `contracts/motion.md:50` |
| CHK007 | pass | `spec.md:543`, `data-model.md:30` |
| CHK008 | pass | `spec.md:553`, `contracts/motion.md:64` |
| CHK009 | pass | `spec.md:112`, `contracts/motion.md:157` |
| CHK010 | pass after fix F1 | `spec.md:304`, `spec.md:355`, `research.md:17` |
| CHK011 | pass after fix F2 | `spec.md:647`, `spec.md:773`, `contracts/shaders.md:232` |
| CHK012 | pass after fix F15 | `spec.md:599`, `contracts/shaders.md:27` |
| CHK013 | pass after fix F11, F16 | `spec.md:830`, `spec.md:741` |
| CHK014 | pass | `spec.md:579`, `contracts/motion.md:171` |
| CHK015 | pass | `spec.md:156`, `spec.md:562` |
| CHK016 | pass after fix F9 | `spec.md:574` |
| CHK017 | pass | `spec.md:404`, `spec.md:791` |
| CHK018 | pass | `spec.md:176`, `spec.md:581` |
| CHK019 | pass | `spec.md:129`, `contracts/motion.md:19` |
| CHK020 | pass after fix F8 | `spec.md:694`, `quickstart.md:40` |
| CHK021 | pass | `contracts/motion.md:23`, `plan.md:190` |
| CHK022 | pass after fix F2 | `plan.md:225`, `contracts/shaders.md:231` |
| CHK023 | pass after fix F10 | `spec.md:631`, `plan.md:406` |
| CHK024 | pass after fix F5 | `plan.md:389`, `plan.md:360`, `contracts/motion.md:194` |
| CHK025 | pass after fix F7 | `contracts/motion.md:196`, `plan.md:355` |
| CHK026 | pass after fix F17 | `plan.md:378` |
| CHK027 | pass | `plan.md:395`, `research.md:75` |
| CHK028 | pass | `plan.md:184`, `research.md:117` |
| CHK029 | pass | `contracts/look.md:195`, `contracts/look.md:204` |
| CHK030 | pass | `spec.md:338`, `spec.md:773` |
| CHK031 | pass after fix F3 | `plan.md:238`, `plan.md:243` |
| CHK032 | pass after fix F4 | `plan.md:276`, `plan.md:290` |
| CHK033 | pass | `spec.md:814`, `plan.md:363` |
| CHK034 | pass after fix F13 | `spec.md:651`, `contracts/shaders.md:219` |
| CHK035 | pass after fix F13 | `spec.md:657`, `spec.md:309` |
| CHK036 | pass | `spec.md:442`, `plan.md:462` |
| CHK037 | pass | `spec.md:865`, `contracts/shaders.md:193` |
| CHK038 | pass after fix F6 | `plan.md:270`, `quickstart.md:21` |
| CHK039 | pass | `spec.md:769`, `quickstart.md:31` |
| CHK040 | pass | `spec.md:834`, `spec.md:781` |

**Rulings on the five questions of this step.** (1) The test keeps asserting a glow band of 0.02; a miss is a failed
attempt on record, and only a dated amendment of SC-R03G2105-005 with the measured value lets the gate go on. (2) The
depth-tested class footprint is written locally and recorded as a lift candidate for VisualCoreScenes. (3) A held-share
lift by this gate is a function on `TickBlend`, fixed first in `contracts/held-share.md`. (4) The contract of
`GhostTrail` is committed (`db2b96377`) and matches both patterns of row 4. (5) `PhaseGardenLook.swift` is not installed
before the lift.
