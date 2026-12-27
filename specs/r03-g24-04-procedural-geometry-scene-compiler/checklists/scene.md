# Requirements-quality checklist: Snowflake Foundry scene compiler and six lifts (R03-G24-04)

**Purpose**: test whether the requirements of R03-G24-04 are complete, clear, consistent, measurable and cover the edge
cases, before tasks are written. It does not test an implementation.
**Created**: 2026-12-27
**Feature**: [spec.md](../spec.md)

**Ownership**: drafted by an independent reader who did not write the documents. The lead evaluates each item against
the amended text and sets the boxes. `[x]` means that the text answers the question; it is never evidence of a property.
The lead accepted the findings (F1 … F14), the documents were corrected, and on 2026-12-27 the lead evaluated every item
against the corrected text: 40 of 40 hold.
Evidence is a run-check of plan.md: exact command exit, independent model, still with SHA-256, simulator result bundle,
and signed device samples only after ImplementationLock-100. FR, SC and US numbers are those of this gate. An item that
names a finding failed on the text as first planned.

## Requirement completeness

- [x] CHK001 Are all eleven part kinds given with order, index, presence rule, shape and what they depend on?
  [Completeness; Spec §C2, FR-001, FR-003; contracts/scene.md §3]
- [x] CHK002 Is every value a player must read (cell state, age, dial count, value, lock, tick, verdict) tied to one
  shape, count, height or place? [Completeness; Spec §C3, §C4, §C5, FR-004, FR-005]
- [x] CHK003 Is every record line defined with separator, order, suffix and the end of the text? [Completeness; Spec
  §C9; contracts/scene.md §4]
- [x] CHK004 Does each refusal have a reason, a place in the order and an input that causes it? [Completeness; Spec
  FR-012, SC-007; contracts/scene.md §5]
- [x] CHK005 Is the text of every promised probe line given exactly, so that two writers produce the same 334 lines?
  [Completeness; contracts/scene.md §7; F13]
- [x] CHK006 Are the pieces of every edited file (lift, forwards, manifest, CI, documents) assigned to one writer?
  [Completeness; plan §Project Structure and writers]
- [x] CHK007 Is each open matter for a later gate handed on by name, the camera's reset angles included? [Completeness;
  plan §Hand-over; FR-007; F12]

## Requirement clarity

- [x] CHK008 Are the world axes, the unit and the origin of the layout given in one form, with the height's owner named?
  [Clarity; Spec §C1; contracts/lift.md L5; contracts/scene.md §2; F9]
- [x] CHK009 Is it clear where a rod of the solved frame starts and ends? [Clarity; Spec §C5; contracts/scene.md §3; F2]
- [x] CHK010 Are P and all sizes that follow from it given as formulas with their range? [Clarity; Spec §C1, §C4;
  data-model §Gaps]
- [x] CHK011 Is "age" defined for a cell that thaws and freezes again, and for a seed? [Clarity; Spec §C3, §C6, §Edge
  Cases]
- [x] CHK012 Is "dial k" told apart from part index k − 1 wherever a dial is numbered? [Clarity; Spec Input;
  contracts/scene.md §3]
- [x] CHK013 Are the shown tick, the last tick and the moment of the verdict unambiguous? [Clarity; Spec Q1, Q4, FR-005]

## Requirement consistency

- [x] CHK014 Do the memory figures use the unit in which the shared cache counts? [Conflict; Spec §Model predictions;
  plan R3; data-model §Volumes; F1]
- [x] CHK015 Do the shapes of C5 satisfy the rule that shapes of one part share no position? [Conflict; Spec §C5,
  FR-009; research D8; F2]
- [x] CHK016 Do spec, plan and research give the same times and the same sum for CI group h? [Conflict; Spec §C11; plan
  §CI; research D11; F4]
- [x] CHK017 Does the number of CI groups agree with ci.yml and with R03-G25-04? [Conflict; Spec §C11; plan §CI; F5]
- [x] CHK018 Do the cache's key and the table of dependencies agree on what makes a part new? [Consistency; FR-010;
  data-model §What depends on what; contracts/scene.md §5; F10]
- [x] CHK019 Do the quickstart and the run-checks name the same suites and test numbers? [Consistency; quickstart §Host;
  plan §Run-checks rows 4, 16, 18; F8]
- [x] CHK020 Does the order of the rule checks equal the order of the kernel's `isBoard`? [Consistency; FR-012;
  contracts/scene.md §2]

## Geometry, determinism and memory

- [x] CHK021 Are vertex and triangle counts given per piece and row, so that every scene count can be derived?
  [Measurability; Spec §Model predictions; contracts/scene.md §3]
- [x] CHK022 Is the rules bound shown to fit the budget of every tier, and is step-down still testable? [Coverage; Spec
  FR-008, §Model predictions; contracts/scene.md §7 `stepDownSeam`]
- [x] CHK023 Is the least gap stated for each pair of shapes in one part, over all 26,520 legal moulds where the mould
  matters? [Completeness; data-model §Gaps; FR-009]
- [x] CHK024 Is it stated which digests hold in every build and which in debug builds only? [Clarity; Spec US4, FR-011;
  research D10]
- [x] CHK025 Are clock, random source, GPU state, palette and variety excluded as inputs? [Completeness; Spec FR-001,
  §Seeds and varieties]
- [x] CHK026 Is it stated when an eviction can happen and what must hold afterwards? [Coverage; FR-010; research D6; F1]
- [x] CHK027 Is the typed error kept through the shared cache, whose builder call drops the type? [Gap;
  contracts/scene.md §5; F11]

## Measurability

- [x] CHK028 Is "a pixel differs" defined for the omission check, and "lit" for the coverage check? [Ambiguity; Spec US5
  AC1, AC2; contracts/scene.md §7; F3]
- [x] CHK029 Is each omission bound below what the model counts for that kind in every still? [Measurability; Spec US5
  AC2; contracts/scene.md §7 Omission]
- [x] CHK030 Does every visibility floor name picture size, camera, scenes and the least modelled value? [Measurability;
  contracts/scene.md §7 Visible area]
- [x] CHK031 Does each success criterion have a count, named levels and a run-check? [Measurability; Spec SC-001 …
  SC-008; plan §Run-checks]
- [x] CHK032 Is compile time printed and read, but never asserted or called a device figure? [Measurability; Spec
  SC-008; plan §Technical Context]

## Scenarios and edge cases

- [x] CHK033 Are the empty cases (no studs, no arms, one seed, tick 0) and the largest legal mould covered? [Edge Case;
  Spec §Edge Cases]
- [x] CHK034 Is the certified-impossible level defined for verdict, judgement line and records? [Edge Case; Spec §Edge
  Cases; research D4]
- [x] CHK035 Are context loss, memory warning and a failed GPU build defined without a partial picture? [Coverage; Spec
  FR-011, US5 AC3]
- [x] CHK036 Does each counterexample name level, cells and the wrong picture it must catch? [Coverage; Spec
  §Counterexamples]

## Reuse and public API

- [x] CHK037 Is each lift compared literally with every caller, each difference named with what serves it, and each
  cited line right? [Traceability; contracts/lift.md L1 … L4, L6; F14]
- [x] CHK038 Are range, limits and out-of-range results of each lifted function stated for a caller that is not a game
  of this round? [Gap; contracts/lift.md L3, L6; F6, F7]
- [x] CHK039 Does the form of all six pieces fit their use in R03-G25-04, and is it stated what happens if another gate
  lifts one first? [Dependency; contracts/lift.md; Spec §C10, Q5]

## Accessibility, licensing and evidence

- [x] CHK040 Are dial distances, colour-free states, own code only, untouched entitlement, no advertising and the split
  of simulator and device evidence stated? [Completeness; Spec §Hit targets, §Replay strategy, §Exit gates]

## Findings

Ranked by importance. Line numbers are those of the documents as first planned on 2026-12-27. "Resolved" names where the
amended documents carry the correction.

### F1 — The cache figure counts twice the bytes the cache counts

- **Where**: spec.md:235, :513-516, :648; plan.md:331-333 (R3); research.md:27, :87; data-model.md:61;
  contracts/scene.md:207-208.
- **What is wrong**: the model takes 64 bytes per vertex. `MeshCache.byteSize` counts 32 per vertex and 12 per triangle;
  its own comment says that the `Double` vectors are not what the budget measures. The full replay of sf-085 needs 18.94
  MiB on row 0, 18.92 on row 1, 8.95 and 8.94 on rows 2 and 3, not 34.9 and 16.7. So one row never evicts, as the first
  draft said. All four rows together can: up to 528 entries (sf-100) and 55.75 MiB (sf-085).
- **Correction**: "cannot happen on one row"; the new figures; both counts named. The limit "256 entries or 32 MiB" and
  the eviction test with `partCap` 2 stay. This corrects a fact in ruling R3.
- **Resolved**: spec.md §Amended at plan, §Model predictions, §Reasons; plan.md R3; research.md table, D6;
  data-model.md §Volumes; contracts/scene.md §5.

### F2 — Neighbouring rods of the solved frame share vertices

- **Where**: spec.md:391-392 (FR-009), :643; contracts/scene.md:148; research.md:105.
- **What is wrong**: both rods of a corner run to the same point. Each has a ring of vertices about it, and the rings
  meet in two points, above and below. A rebuild of the frame from the shared builders' rules gives 12 shared positions
  on every row for each of four moulds tried. FR-009 forbids that. The closed check does not report it, because no edge
  is shared, but it welds the vertices.
- **Correction**: the axis of a rod stops 0.05 short of both corners. That is inside the ball, so the picture and all
  counts stay. The same rebuild then shares no position, and the ends of two rods stay 0.0266 apart. The least rod is
  0.775 long.
- **Resolved**: spec.md §C5, FR-009, §Reasons; research D8; data-model §Gaps; contracts/scene.md §3, §7.

### F3 — "Differ" and "lit" are not defined

- **Where**: spec.md:338-344; contracts/scene.md:261-268.
- **What is wrong**: the omission check counts pixels that "differ", with bounds as near as 60 of 86, but gives no
  threshold. "Lit" is defined only in the code.
- **Correction**: differ: any R, G or B byte of the two read-backs of one run is different. Lit: a byte above 8.
- **Resolved**: spec.md US5; contracts/scene.md §7.

### F4 — The estimate for CI group h is not the sum of its parts

- **Where**: plan.md:224, row 24; spec.md:194; research.md:124.
- **What is wrong**: 170 + 51 + 90 … 110 is 311 … 331 s, not 260 … 320 s. The spec gives group h 132 … 150 s, the ledger
  131 s (`R03-G23-04.ci-mirror-h`) and 170 s (`R03-G23-05.ci-mirror-h`).
- **Correction**: the sum and the two recorded times. It is still below 432 s.
- **Resolved**: plan.md §CI, row 24; spec.md §C11; research D11.

### F5 — A "tenth" group would be the ninth

- **Where**: spec.md:195; plan.md:225.
- **What is wrong**: ci.yml has eight groups, a … h. R03-G25-04 already calls its own new group i.
- **Correction**: "a ninth group with the next free letter"; the first gate that needs it takes i.
- **Resolved**: spec.md §C11; plan.md §CI.

### F6 — The limits of `nearest` are not stated

- **Where**: contracts/lift.md:130-165.
- **What is wrong**: missing are the allowed `size`, the result for no mesh, and that depth start 1 drops what lies
  beyond the far plane. `mask` has no depth limit, so "the union equals `mask`" needs a condition.
- **Correction**: the limits, the condition and one more case in `nearestSkipsATriangleBehindTheEye`.
- **Resolved**: contracts/lift.md L6 and its test table.

### F7 — `standsInPlace` can trap

- **Where**: contracts/lift.md:66.
- **What is wrong**: bands · perBand may overflow for a library caller. The contract names no answer.
- **Correction**: false, never a trap; one more case in `everyMisplacementIsRefused`.
- **Resolved**: contracts/lift.md L3 and its test table.

### F8 — The quickstart leaves two lift suites out

- **Where**: quickstart.md:20.
- **What is wrong**: plan row 4 runs five suites; the quickstart runs three and so misses the lifts L1, L3 and L4.
- **Correction**: the filter of row 4, with the 22 new tests expected.
- **Resolved**: quickstart.md §Host.

### F9 — The layout's origin is written in two ways

- **Where**: contracts/lift.md:125; research.md:47; contracts/scene.md:99.
- **What is wrong**: twice the origin has height y, once 0.
- **Correction**: the origin has height 0; each shape adds its own height.
- **Resolved**: contracts/lift.md L5; research D2; contracts/scene.md §2.

### F10 — The clock "does not depend on the row", but its key does

- **Where**: data-model.md:31; contracts/scene.md:200; spec.md:394-395 (FR-010).
- **What is wrong**: a test that expects one clock build over two rows would fail.
- **Correction**: the row is in every key; a clock is built once per row.
- **Resolved**: spec.md FR-010; data-model.md; research D6; contracts/scene.md §5.

### F11 — The cache loses the error type

- **Where**: contracts/scene.md:189-195; plan.md §Boundaries.
- **What is wrong**: `snapshot` throws a typed error, but `MeshCache.mesh(for:build:)` is `rethrows`. The plan of
  R03-G23-04 said how to bridge that; this one does not.
- **Correction**: a plain `catch` that passes the game's error on and turns any other into `.mesh`.
- **Resolved**: contracts/scene.md §5.

### F12 — The shared orbit limits reset to another view

- **Where**: plan.md:320-322 (hand-over 3); spec.md FR-007.
- **What is wrong**: `SphereFraming.orbitLimits` has the authored yaw 0.6 and pitch 0.35. A reset in R03-G24-06 would
  show the view that Q2 rejects.
- **Correction**: hand-over 3 says that this game needs its own reset angles, yaw 0 and pitch 1.0.
- **Resolved**: plan.md §Hand-over 3; spec.md FR-007.

### F13 — Two kinds of probe lines have no text

- **Where**: contracts/scene.md:299, :301.
- **What is wrong**: "`PROBE least …`" and "`cx1 …`" leave the format open, but the log must equal 334 lines.
- **Correction**: the exact lines of the model.
- **Resolved**: contracts/scene.md §7.

### F14 — Two small errors about the callers

- **Where**: spec.md:180, :184; contracts/lift.md:30.
- **What is wrong**: "neither helper" stands for four; the assemble call of Geode Locksmith is at line 624, not 625.
- **Correction**: "none of the four"; 624.
- **Resolved**: spec.md §C10; contracts/lift.md L1.
