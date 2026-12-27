# Requirements-quality checklist: Aurora Geode scene compiler (R03-G23-04)

**Purpose**: Judge whether the written requirements are complete, clear, consistent and measurable before tasks.
**Created**: 2026-12-26
**Feature**: [spec.md](../spec.md)

**Ownership**: the reviewer sets the boxes. `[x]` means that the text answers the question. It does not mean that code
exists or works. A checked box is never evidence: a task is proved by its command's exit and log, a replay, a still with
its SHA-256 or a simulator result, and later by a device sample. FR-, SC- and US numbers are those of R03-G23-04.

## Requirement completeness

- [x] CHK001 Are all nine part kinds given with order, index, presence rule and number per scene? [Completeness; Spec
  §C2, US1 AC1; data-model §Part contents]
- [x] CHK002 Does every shape have a size, a height and a named shared builder? [Completeness; Spec §C2; research D1]
- [x] CHK003 Is every record line defined, and does the worked example follow from the definition? [Completeness; Spec
  §C7, §Model predictions; contracts/scene.md §3]
- [x] CHK004 Is every input field bounded, with the board rule named? [Completeness; Spec §Input schema, §FR-012]
- [x] CHK005 Does the probe requirement name every promised line, and the right suite for the compile time?
  [Completeness; Spec §FR-010, §SC-008; contracts/scene.md §7]

## Clarity

- [x] CHK006 Is the place of every object fixed by a formula in world axes, the same for every level? [Clarity; Spec
  §C1, §FR-002; research D3]
- [x] CHK007 Is it clear who decides an exit, a spill, an aurora and a verdict, and what the scene may compute itself?
  [Clarity; Spec §C4; plan decision 2]
- [x] CHK008 Is the picture between two settings defined, with the gate that owns it? [Clarity; Spec §C8, Q5]
- [x] CHK009 Is the behaviour of `lightPoint` stated for a point that is not interior? [Clarity; Spec §FR-007;
  contracts/scene.md §1]
- [x] CHK010 Is the loss of the error type in `MeshCache` handled by a written rule? [Clarity; plan §Swift boundary;
  `MeshCache.mesh(for:build:)`]

## Consistency

- [x] CHK011 Do the hit-target table and clarify Q2 name the same view as the chosen one? [Consistency; Spec §Hit
  targets, Q2]
- [x] CHK012 Do spec, contract, plan and research give the same constants, counts and digests? [Consistency; Spec §Model
  predictions; data-model §Volumes; research §Model]
- [x] CHK013 Is every shared type assigned to the module that holds it? [Consistency; plan §Technical Context;
  `BatchPlanner.swift`]
- [x] CHK014 Is the number of public declarations derived from the contract by the counting script's own rule?
  [Consistency; contracts/scene.md §1, §6; plan row 21]
- [x] CHK015 Does "built once per key" agree with a cache that evicts? [Consistency; Spec §FR-010; research D7]

## Geometry and determinism

- [x] CHK016 Are the manifold rules measurable: closed, two triangles per edge, winding, no degenerate triangle?
  [Measurability; Spec §FR-009, US3, §SC-003]
- [x] CHK017 Is it stated where shapes of one part may run into each other, and that all others keep a gap? [Clarity;
  Spec §FR-009; research D9]
- [x] CHK018 Is the crystal defined from the level's own half-planes, with vertex and triangle formulas and a cut limit?
  [Completeness; Spec §C5; research D2]
- [x] CHK019 Do the lanes and the dark frame fit the shortest edge, or is the overhang explained? [Edge case; Spec §C3,
  §Edge Cases]
- [x] CHK020 Is the scene a pure function of (level, setting, tier), with clock, randomness, GPU and variety excluded?
  [Completeness; Spec §FR-001, §Seeds and varieties]
- [x] CHK021 Is it stated which digests hold in every build and which in debug builds only? [Clarity; Spec §Lessons,
  §FR-011; research D10]

## Measurability

- [x] CHK022 Does a command prove that the records digest also holds in a release build? [Measurability; Spec US4 AC1;
  plan row 23]
- [x] CHK023 Can the comparison of the probe log with the model be empty, so that no promised line is printed twice?
  [Measurability; contracts/scene.md §7; quickstart §3]
- [x] CHK024 Is it stated when exit 0 of a filtered test row is not enough? [Measurability; plan §Run-checks]
- [x] CHK025 Is the limit of the coverage measure stated, and what proves that every part is drawn? [Measurability; Spec
  §GL-still acceptance, §SC-006]
- [x] CHK026 Are budgets, rules bound and curriculum maximum given as numbers for each detail row? [Measurability; Spec
  US2, §SC-002; research D6]
- [x] CHK027 Is the compile time read against a number, with a stated result above it, and never asserted by a test?
  [Measurability; Spec §SC-008; plan row 23]

## Scenarios and edge cases

- [x] CHK028 Is the refusal order complete, the same everywhere and equal to `isBoard`? [Coverage; Spec §FR-012;
  contracts/scene.md §4; research D5]
- [x] CHK029 Are a spill, a doubly lit band, dark and stray at once, and four sources each tied to a named scene?
  [Coverage; Spec §Edge Cases, §Counterexamples; plan §Fixtures]
- [x] CHK030 Is the certified-impossible level defined, with the line that differs and the lines that stay physical?
  [Edge case; Spec §Edge Cases, §C7; `impossibleLevelStaysPhysical`]
- [x] CHK031 Are the step-down, the release of GPU copies and a GL failure defined, each with a test? [Coverage; Spec
  US2 AC3, §FR-008, §FR-011; contracts/scene.md §7]

## Reuse and API

- [x] CHK032 Is every shared builder named, and is a helper with a second caller looked for and recorded? [Traceability;
  Spec §C9; research D1; plan R5]
- [x] CHK033 Is "no VisualCore change" proved for every commit of the gate, later fixes included? [Coverage; plan rows
  14 … 16; quickstart §4]
- [x] CHK034 Are the reasons for rejection as a duplicate and the difference to the nearest games written down?
  [Completeness; Spec §Rejection as a duplicate]

## Accessibility of shape and place

- [x] CHK035 Is every state told by shape, count or place: band, lock, number, match, dark, stray, solved? [Coverage;
  Spec §C3, §FR-005, §Replay strategy "Accessibility"]
- [x] CHK036 Is no still or requirement of this gate asked to show a badge that C2 hides, and does a gate own the duty?
  [Consistency; Spec §FR-005, §GL-still acceptance; plan R1; quickstart §6]
- [x] CHK037 Are the small hit distances stated as a finding and handed to the gate that owns touch? [Coverage; Spec
  §Hit targets]

## Evidence

- [x] CHK038 Is it stated which verdict shapes no still shows, and how they are proved? [Coverage; Spec §GL-still
  acceptance; `verdictFollowsThePhysicalJudge`]
- [x] CHK039 Does the slow-expression row say what its exit code and its build do not cover? [Measurability; plan row
  22]
- [x] CHK040 Are host, simulator and later device evidence kept apart, with no shader, asset, purchase, network or ad
  code? [Clarity; Spec §Exit gates, §Nonfunctional guardrails, §Canonical overrides]

## Evaluation (lead, 2026-12-26)

The line numbers are those of the documents with the fixes F1 to F18 in place. 22 items pass as written, 18 pass after a
fix, none fails. F17 (broken line wraps, an unused placeholder) belongs to no item. The lead read every cited passage
and set the boxes.

| Item | Result | Answered by |
|---|---|---|
| CHK001 | pass | `spec.md:102`, `data-model.md:23` |
| CHK002 | pass | `spec.md:104`, `research.md:41` |
| CHK003 | pass | `spec.md:133`, `contracts/scene.md:128` |
| CHK004 | pass | `spec.md:337` |
| CHK005 | pass after fix F7 | `spec.md:322`, `contracts/scene.md:236` |
| CHK006 | pass | `spec.md:90`, `research.md:98` |
| CHK007 | pass | `spec.md:121` |
| CHK008 | pass | `spec.md:140`, `spec.md:169` |
| CHK009 | pass after fix F15 | `contracts/scene.md:69` |
| CHK010 | pass after fix F12 | `plan.md:163` |
| CHK011 | pass after fix F1 | `spec.md:474`, `spec.md:160` |
| CHK012 | pass after fix F14 | `spec.md:387`, `data-model.md:67`, `research.md:26` |
| CHK013 | pass after fix F11 | `plan.md:28` |
| CHK014 | pass | `contracts/scene.md:90`, `plan.md:284` |
| CHK015 | pass after fix F8 | `spec.md:322`, `research.md:143` |
| CHK016 | pass | `spec.md:319`, `spec.md:351` |
| CHK017 | pass after fix F13 | `spec.md:321`, `research.md:192` |
| CHK018 | pass | `spec.md:125`, `research.md:77` |
| CHK019 | pass after fix F18 | `spec.md:117`, `spec.md:280` |
| CHK020 | pass | `spec.md:296`, `spec.md:459` |
| CHK021 | pass | `spec.md:68`, `research.md:209` |
| CHK022 | pass after fix F5 | `spec.md:254`, `plan.md:286` |
| CHK023 | pass after fix F6 | `contracts/scene.md:221`, `quickstart.md:40` |
| CHK024 | pass after fix F9 | `plan.md:314` |
| CHK025 | pass after fix F3 | `spec.md:512`, `contracts/scene.md:225` |
| CHK026 | pass | `spec.md:424`, `research.md:118` |
| CHK027 | pass after fix F7 | `spec.md:383` |
| CHK028 | pass | `spec.md:332`, `contracts/scene.md:149` |
| CHK029 | pass | `spec.md:277`, `spec.md:524`, `plan.md:181` |
| CHK030 | pass | `spec.md:286` |
| CHK031 | pass | `spec.md:328`, `contracts/scene.md:200` |
| CHK032 | pass | `spec.md:148`, `research.md:62` |
| CHK033 | pass after fix F10 | `plan.md:320`, `quickstart.md:55` |
| CHK034 | pass | `spec.md:561` |
| CHK035 | pass | `spec.md:114`, `spec.md:498` |
| CHK036 | pass after fix F2 | `spec.md:516`, `plan.md:355`, `quickstart.md:79` |
| CHK037 | pass | `spec.md:466` |
| CHK038 | pass after fix F4 | `spec.md:516`, `quickstart.md:81` |
| CHK039 | pass after fix F16 | `plan.md:285` |
| CHK040 | pass | `spec.md:605`, `spec.md:353`, `spec.md:39` |
