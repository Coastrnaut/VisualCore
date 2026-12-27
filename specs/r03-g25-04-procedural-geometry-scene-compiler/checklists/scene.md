# Requirements-quality checklist: Geode Locksmith scene compiler (R03-G25-04)

**Purpose**: Judge whether the written requirements are complete, clear, consistent and measurable before tasks.
**Created**: 2026-12-27
**Feature**: [spec.md](../spec.md)

**Ownership**: the lead sets the boxes. `[x]` means that the text answers the question. It does not mean that code
exists or works. A checked box is never evidence: a task is proved by its command's exit and log, a replay, a still with
its SHA-256 or a simulator result, and later by a device sample. FR-, SC- and US numbers are those of R03-G25-04.
C and Q are the spec's clarifications, R the lead's rulings, F the findings below.

The lead accepted the findings
(F1 … F16), the documents were corrected, and on 2026-12-27 the lead evaluated every item against the corrected text:
40 of 40 hold.

Corrected at tasks, 2026-12-27: K1 changed the byte count per vertex and so the SHA-256 of `probe.txt` that the findings
below call the stated one; the new value stands in contracts/scene.md §8. The items hold unchanged.

## Requirement completeness

- [x] CHK001 Are all eight part kinds given with order, index, presence rule and number per scene (9 … 12)?
  [Completeness; Spec §C2, US1 AC1; data-model §Parts]
- [x] CHK002 Does every piece have a size, a height range, a named shared builder and a vertex and triangle count?
  [Completeness; Spec §C2; contracts/scene.md §2.2, §2.5]
- [x] CHK003 Is every record line defined, and does the worked example follow from the definition? [Completeness; Spec
  §C7, §Model predictions; contracts/scene.md §3]
- [x] CHK004 Is every input field bounded, with the board rule named? [Completeness; Spec §Input schema, §FR-012;
  `isBoard`]
- [x] CHK005 Does each functional requirement have a named test, the camera, the sphere and the poses included?
  [Traceability; Spec §FR-001 … §FR-012; contracts/scene.md §7]

## Clarity

- [x] CHK006 Is the place of every cell, stud, cut and druse crystal fixed by a formula in world axes, the same for
  every level? [Clarity; Spec §C1; contracts/scene.md §2.3 … §2.5]
- [x] CHK007 Is it clear who decides which crystal stands, and what the scene may compute itself? [Clarity; Spec §C4,
  §FR-004; research D1]
- [x] CHK008 Is the picture between two settings defined, with the owning gate and a height at which a turning ring
  clears its neighbours? [Clarity; Spec §C8; plan §Risks handed to later gates]
- [x] CHK009 Is the loss of the error type in `MeshCache` handled by a written rule? [Clarity; contracts/scene.md §5]
- [x] CHK010 Is it stated which stored values the compiler does not read, and why it cannot? [Clarity; Spec §Seeds and
  varieties, §FR-001]

## Consistency

- [x] CHK011 Do spec, plan, research, data model and contract give the same constants, counts, sums and digests?
  [Consistency; Spec §Model predictions; research §Figures computed again; data-model §Limits]
- [x] CHK012 Is the number of cuts the same in the requirement, the test and the pre-mortem? [Consistency; Spec §FR-005;
  contracts/scene.md §7; plan §Pre-mortem]
- [x] CHK013 Do plan and contract pass the same meshes to the readability raster? [Consistency; plan §Readability;
  contracts/scene.md §7]
- [x] CHK014 Do the names of the six lifted pieces equal those of R03-G24-04's contract? [Consistency; Spec §C9;
  contracts/scene.md §6; research §Interface]
- [x] CHK015 Is the number of public declarations derived from the contract by the counting script's own rule?
  [Consistency; plan §Technical Context; contracts/scene.md §1]

## Geometry and determinism

- [x] CHK016 Are the manifold rules measurable: closed, two triangles per edge, winding, no degenerate triangle, no
  shared position? [Measurability; Spec §FR-009, US3, §SC-003]
- [x] CHK017 Is it stated where pieces of one part may run into each other, and that all others keep a gap? [Clarity;
  Spec §FR-009]
- [x] CHK018 Are the crystals defined in integers, with every half-space, the cut limit and the number of faces?
  [Completeness; Spec §C5; contracts/scene.md §2.2]
- [x] CHK019 Is a least gap given and tested for ridge and end triangles against every seat, crystal and mark, at every
  cut? [Coverage; Spec §FR-005, §Model predictions; contracts/scene.md §7]
- [x] CHK020 Is the scene a pure function of (level, setting, tier), with clock, pseudorandom numbers, GPU state and
  dictionary order excluded? [Completeness; Spec §FR-001, §Nonfunctional guardrails]
- [x] CHK021 Is it stated which digests hold in every build and which in debug builds only? [Clarity; Spec §Lessons,
  US4 AC1, §FR-011]

## Memory and performance

- [x] CHK022 Are budget, rules bound and curriculum maximum given as numbers for each detail row? [Measurability; Spec
  US2, §SC-002; research §The rows against the tier budgets]
- [x] CHK023 Are both limits of the cache, entries and bytes, set against the largest keyed part and the largest level?
  [Completeness; Spec §FR-010; contracts/scene.md §5]
- [x] CHK024 Is the compile time read against a number, with a stated result above it, and never asserted by a test?
  [Measurability; Spec §SC-008; plan row 22]

## Measurability

- [x] CHK025 Does every shape that tells a rule element have a visible-pixel floor, the kept side of the cut included?
  [Measurability; Spec §C3, §SC-006; plan §Readability]
- [x] CHK026 Is it shown for each of the four rows that the readability floors hold? [Coverage; Spec §Model predictions,
  §SC-006; plan R2]
- [x] CHK027 Can the comparison of the probe log with the model be empty, so that no promised line is printed twice?
  [Measurability; Spec §FR-010; contracts/scene.md §7, §8; quickstart §4]
- [x] CHK028 Is it stated when exit 0 of a filtered test row is not enough, with the number of tests to read?
  [Measurability; plan §Run-checks]
- [x] CHK029 Does the row for the lift fail to be read as passed when a piece is missing? [Measurability; plan row 3;
  quickstart §2]
- [x] CHK030 Is the limit of the coverage measure stated, and does the second measure define a differing pixel?
  [Measurability; Spec §GL-still acceptance]

## Scenarios and edge cases

- [x] CHK031 Is the refusal order complete and equal to `isBoard`, and can the 550 settings be enumerated from the text?
  [Coverage; Spec §FR-012; contracts/scene.md §4]
- [x] CHK032 Are an empty key, a stub on a wanted cell, missing and excess at once, the cut at ±R and a full geode of 36
  cells each tied to a test? [Coverage; Spec §Edge Cases, §Counterexamples; contracts/scene.md §7]
- [x] CHK033 Is the certified-impossible level defined, with the line that differs and the lines that stay physical?
  [Edge case; Spec §Edge Cases, §C7; contracts/scene.md §3]
- [x] CHK034 Are the step-down, the release of GPU copies and a GL failure defined, each with a test? [Coverage; Spec
  US2 AC3, US5 AC3, §FR-008, §FR-011]

## UX clarity and accessibility

- [x] CHK035 Is every state told by shape, height or place, and is the weakest mark named with the gate that owns the
  remedy? [Coverage; Spec §C3, §Model predictions; plan §Risks handed to later gates]
- [x] CHK036 Are the small touch distances stated as a finding and handed to the gate that owns touch? [Coverage; Spec
  §Hit targets for R03-G25-06]

## Reuse, licensing and product limits

- [x] CHK037 Is every shared builder named, and is "no VisualCore change" proved for every commit of the gate, later
  fixes included? [Traceability; Spec §C9, Q2; plan rows 14 … 16]
- [x] CHK038 Are new shader code (so also any GLSL ES 3.0 portability question), bought or generated art, network,
  tracking, advertising and purchase code excluded in words that a search can check? [Clarity; Spec §Canonical
  overrides, §Nonfunctional guardrails, §Replay strategy]
- [x] CHK039 Are the reasons for rejection as a duplicate and the difference to the nearest games written down?
  [Completeness; Spec §Rejection as a duplicate]

## Evidence

- [x] CHK040 Are host, simulator and later device evidence kept apart, each with its command, hash or log? [Clarity;
  Spec §Exit gates, §GL-still acceptance; plan §Simulator route]

## Findings (independent reader, 2026-12-27)

Line numbers are those of the documents before the corrections. The model was run again: `plan_run.py` ends with
`RESULT all checks passed`, and `probe.txt` has 341 lines and the stated SHA-256. All other counts, sums, budget shares
and digests that were recomputed agree with the text. The findings are ranked by importance.

- **F1 The probe comparison cannot succeed.** `contracts/scene.md:419` lets one test print lines 1 … 8 and the other all
  341, so `probe-r2` prints 349, and `quickstart.md:51` compares the first 341 of them. Eight lines would differ, and
  `head` would hide any line too many. Correction: in phase 2 the first test prints only differences, the suite is
  serialized and the whole log is compared. Resolved: contract §7, quickstart §4, plan row 10, FR-R03G2504-010. (CHK027)
- **F2 The kept side of the cut has no readable floor.** `spec.md:133` tells the kept side by the end triangles alone,
  but `spec.md:424` and `plan.md:197` give them no floor. The table names only both together (122 and 78 px), so one
  hidden triangle would not show. Model: the smaller one has at least 61 px for R = 2 and 36 for R = 3. Correction: a
  floor of 28 for each, a fifth below, as for the fault mark. Resolved: SC-R03G2504-006, §Model predictions, plan
  §Readability, contract §7. (CHK025)
- **F3 The least gap is not the least.** `spec.md:354` asks for a gap to every seat, crystal and mark, but
  `spec.md:484` and `contracts/scene.md:425` leave out the end triangles (except to the ridge) and all crystals. An end
  triangle comes within 0.005 of a seat seen from above, less than every listed gap. A block without bevels comes within
  0.020 of its seat; `spec.md:153` gives only the pointed crystal. Correction: all values stated and tested; shapes and
  the probe line are unchanged. Resolved: FR-R03G2504-005, C5, §Model predictions, contract §7, research. (CHK019)
- **F4 The row for the lift is met in part by old code.** `plan.md:283` looks for `func nearest(` and `func images(of`,
  which HEAD already holds (RayIntersection.swift:120, ScenePicker.swift:375, Symmetry.swift:46 and :158).
  `quickstart.md:25` looks for one of six pieces. Correction: `func nearest(_ meshes` and `func images(of cells`, which
  match nothing today; the quickstart uses all seven patterns. Resolved: plan row 3, quickstart §2. (CHK029)
- **F5 Plan and contract differ on the raster's input.** `plan.md:208` passes only the rim of the geode part;
  `contracts/scene.md:430` passes the parts, in which floor, core plate, rim and crust are one mesh. Correction: the rim
  is cut out by its range, and that range is given. Resolved: contract §7, plan §Readability. (CHK013)
- **F6 There are 72 cuts, not 30.** `contracts/scene.md:417` and `plan.md:228` say 30 cuts for both sizes. 6 · (2R + 1)
  gives 30 for R = 2 and 42 for R = 3. A test of 30 would leave out one of the two sizes. Resolved:
  FR-R03G2504-005, contract §7, plan §Pre-mortem. (CHK012)
- **F7 No row says how many tests must run.** `quickstart.md:47` asks to read the number, but no document gives it.
  Counted from contract §7: probe 1, then 2; host-scene 26; with the pin set 27; still tests 4; `host-core` 191 as last
  recorded. Resolved: plan §Run-checks, quickstart §2 and §4. (CHK028)
- **F8 "All tiers" is claimed, two are measured.** `plan.md:338` says the floor holds on all tiers; `spec.md:423`
  measures tiers 0 and 3. The model was run for rows 1 and 2: row 2 equals row 3, and row 1 has 115, 64, 65, 88, 35,
  136, 36 and 8 px. All floors hold. Resolved: §Model predictions, plan §Readability, research. (CHK026)
- **F9 The 550 settings cannot be rebuilt from the text.** `spec.md:550` and `contracts/scene.md:376` give the counts
  only. Correction: the list, 11 · 34 + 4 · 44 = 550. Resolved: contract §4. (CHK031)
- **F10 Camera, sphere and poses have no named test.** `spec.md:345`, `spec.md:358` and `spec.md:342` require them;
  `contracts/scene.md:417` names none, and "inside the sphere" has no tolerance although crust vertices lie on it.
  Correction: two existing tests take them over, with 1e-9. Resolved: contract §7, FR-R03G2504-002. (CHK005)
- **F11 The second still measure is open to reading.** `spec.md:568` does not say when two pixels differ, nor that the
  camera stays. Resolved: §GL-still acceptance. (CHK030)
- **F12 Two rows can pass without proving anything.** `plan.md:294` covers one commit, not a later fix. `plan.md:297`
  builds incrementally and reports nothing for a file it does not compile. Resolved: plan §Run-checks, quickstart §5.
  (CHK037)
- **F13 The floor does not run under the rim.** `spec.md:365` says so, but both start at y −0.16 and the floor's
  circumradius A + 0.20 ends inside the rim (A + 0.05 … A + 0.45). Resolved: FR-R03G2504-009. (CHK017)
- **F14 Two levels cannot differ in variety.** `spec.md:531` says so, but the variety values are not fields of
  `GeodeLocksmithLevel`. The rule holds because the input lacks them. Resolved: §Seeds and varieties. (CHK010)
- **F15 The byte limit of the cache is not discussed.** `spec.md:392` names 32 MiB, `spec.md:368` only 256 entries. 256
  of the largest keyed part need 30.6 of 33.6 million bytes, so the entry limit acts first. Resolved: contract §5.
  (CHK023)
- **F16 One time has two values.** `spec.md:195` gives 336 s and `research.md:144` 337 s for the same check, which took
  336.5 s. Resolved: Q3, research D9. (CHK011)
