# Requirements-quality checklist: Moire Observatory scene compiler (R03-G22-04)

**Purpose**: Judge whether the written requirements are complete, clear, consistent and measurable before tasks.
**Created**: 2026-12-26
**Feature**: [spec.md](../spec.md)

**Ownership**: the reviewer sets the boxes. `[x]` means that the text answers the question. It does not mean that code
exists or works. A checked box is never evidence: a task is proved by its command's exit and log, a replay, a still with
its SHA-256 or a simulator result, and later by a device sample.

## Requirement completeness

- [x] CHK001 Are all nine part kinds given with order, index, presence condition and content? [Completeness; Spec
  §FR-001, US1 AC1; data-model §Part contents]
- [x] CHK002 Does every shape have a size and place, marked as the spec's number or the plan's choice? [Completeness;
  contracts/scene.md §3; plan R1]
- [x] CHK003 Is every record text defined down to separators, empty lists and the closing lines, with one full example?
  [Completeness; Spec D7, §Model predictions]
- [x] CHK004 Are the later gates' needs (dial centres, bar ends) given as values, and is it said which gate owns touch,
  speech and the look? [Completeness; Spec §FR-011, §Canonical overrides]
- [x] CHK005 Does each clarified decision that changes code have a requirement and a success criterion, the star lift
  included? [Traceability; Spec Q1 to Q5, §FR-013, §SC-009]

## Clarity

- [x] CHK006 Is "one bar per lattice line" defined by grouping, order, ends and the case of one lit point? [Clarity;
  Spec D3, §FR-004]
- [x] CHK007 Is "a crossing that is no star" defined exactly: whole lines or drawn bars, inside which area? [Clarity;
  Spec §Counterexamples 1]
- [x] CHK008 Is it clear which verdict the picture follows on a certified impossible level? [Clarity; Spec US4 AC3,
  §FR-007; data-model]
- [x] CHK009 Is the camera of each use named: square for the stills, with an aspect for the phone distances? [Clarity;
  Spec §FR-011, §GL-still acceptance; contracts/scene.md §8]

## Consistency

- [x] CHK010 Do the spec, plan, contract and model give the same counts, radii, distances and key numbers, without old
  drafting remarks? [Consistency; Spec §Model predictions; research §2]
- [x] CHK011 Do the requirement and the test list agree on which suite prints which probe line? [Consistency; Spec
  §FR-010; contracts/scene.md §8]
- [x] CHK012 Is the refusal order the same in the spec, the contract and the call flow, and equal to `isBoard`'s?
  [Consistency; Spec §FR-012; contracts/scene.md §5; plan §Architecture]
- [x] CHK013 Can agents write while the lead compiles, without breaking the rule against edits during a run?
  [Consistency; plan §Order of work]

## Geometry and determinism

- [x] CHK014 Are the manifold rules stated so that a part passes or fails without judgement, corners of rails and rods
  included? [Measurability; Spec §FR-009, §SC-003; plan R2]
- [x] CHK015 Is it stated, with its reason, that the bounding sphere depends on the level only? [Completeness;
  contracts/scene.md §3; research §3]
- [x] CHK016 Is every truth taken from the one readout, and does the check against a second lattice rule cover the usual
  ways to write one? [Coverage; Spec §Counterexamples 2, §Rejection as a duplicate; plan row 25]
- [x] CHK017 Are clock, seed, random numbers, hash order and the variety record excluded? [Completeness; Spec D8,
  §FR-001, §Nonfunctional guardrails]
- [x] CHK018 Is it said which digests hold in every build and which in debug builds only, and when a pin is written?
  [Clarity; Spec §Lessons, §SC-005; contracts/scene.md §4]

## Measurability, budgets and memory

- [x] CHK019 Are vertices, draw calls and instances bounded per tier, with the step-down and the last refusal defined?
  [Measurability; Spec §FR-008, US2, §SC-002]
- [x] CHK020 Are the memory and cache limits numbers, called arithmetic, and is eviction said to change nothing?
  [Measurability; plan §Memory budget; contracts/scene.md §6]
- [x] CHK021 Is it said what the still coverage can and cannot prove when a bar is thinner than a pixel?
  [Measurability; Spec US5 AC1, §GL-still acceptance]
- [x] CHK022 Is there a requirement with numbers that fails when gratings, stars or marks are missing from a still?
  [Measurability; Spec US5 AC2, §SC-006; research §2]
- [x] CHK023 Is the compile time read against a number, and never asserted? [Measurability; Spec §SC-008; plan row 34]

## Scenarios and edge cases

- [x] CHK024 Are the empty cases defined: no star, no tally, a layer that lights nothing, a line with one point?
  [Edge case; Spec §Edge Cases]
- [x] CHK025 Are crossings that are no star required on all five targets and 16 starts, not on one example? [Coverage;
  Spec §SC-007, §Counterexamples 1; contracts/scene.md §8]
- [x] CHK026 Are forbidden stars and too many strays covered although no witness shows them? [Coverage; Spec §Edge
  Cases, §Counterexamples 3]
- [x] CHK027 Is the time between two settings defined, with what may change on one edit and with Reduce Motion?
  [Completeness; Spec D9, US1 AC3]
- [x] CHK028 Are a GL failure, a memory warning and a lost context each given one safe result and a named test?
  [Coverage; Spec US5 AC3, §Edge Cases; contracts/scene.md §8]

## The star lift and its forwards

- [x] CHK029 Is the shared function given with signature, corner order, refusals and near copies left alone?
  [Completeness; contracts/star-outline.md §1, §4]
- [x] CHK030 Does the text say which pins really hold a star, and what proves the forwards elsewhere? [Measurability;
  contracts/star-outline.md §3]
- [x] CHK031 Is the baseline change of one line proved by a command that shows the change? [Measurability; plan rows 6,
  6a; contracts/star-outline.md §2]
- [x] CHK032 Is the seven-step reference regression split in two chunks, and is the clone of chunk 2 proved to hold the
  lifted sources? [Measurability; Spec §FR-013; plan rows 14 to 15]

## Accessibility by shape, height, count and place

- [x] CHK033 Is each fact tied to a shape, height, count or place, so that colour alone never tells it? [Coverage; Spec
  §FR-007, D4, D5, §Replay "Accessibility"]
- [x] CHK034 Is it stated how much a height shows on a phone, and who gives the offset another cue? [Clarity; Spec
  §Replay "Limits of height as a cue"; plan §Pre-mortem]
- [x] CHK035 Is the 44-point distance required for every legal sky, with screen and view named? [Measurability; Spec
  §FR-011, §SC-008]

## Portability, licensing, paid content, privacy

- [x] CHK036 Is it stated that no GLSL is added and which gate owns the GLSL ES 3.00 work? [Completeness; Spec §Replay
  "Portability", §Canonical overrides; plan §Swift and GLSL boundary]
- [x] CHK037 Are own work, original look, untouched purchase, no advertising and no network stated? [Completeness; Spec
  §Nonfunctional guardrails, §Rejection as a duplicate, §Canonical overrides]

## Evidence

- [x] CHK038 Is it said for each kind of row when exit 0 is not enough and what is read instead? [Measurability; plan
  §Run-checks notes]
- [x] CHK039 Does every success criterion have a named test or row, and is the simulator tied to the committed sources?
  [Traceability; Spec §SC-001 to §SC-009; contracts/scene.md §8; plan row 28a]
- [x] CHK040 Are evidence types kept apart, iOS 26.5 left to X-R03-G22 and devices to the time after the implementation
  lock? [Clarity; Spec §Exit gates, §GL-still acceptance; plan §Simulator route]

## Evaluation (lead, 2026-12-26)

Line numbers are those of the corrected documents. F1 to F12 are the document fixes of this step; the plan's
conditional rows F1 and F2 are something else.

| Item | Result | Answered by |
|---|---|---|
| CHK001 | pass | `spec.md:378`, `data-model.md:30`, `spec.md:267` |
| CHK002 | pass | `contracts/scene.md:151`, `plan.md:410` |
| CHK003 | pass | `spec.md:154`, `spec.md:552` |
| CHK004 | pass | `spec.md:408`, `spec.md:56` |
| CHK005 | pass after fix F1 | `spec.md:419`, `spec.md:485` |
| CHK006 | pass | `spec.md:127`, `spec.md:384` |
| CHK007 | pass after fix F5 | `spec.md:583` |
| CHK008 | pass | `spec.md:326`, `spec.md:394`, `data-model.md:27` |
| CHK009 | pass after fix F9 | `spec.md:408`, `contracts/scene.md:284` |
| CHK010 | pass after fix F8 | `spec.md:489`, `research.md:37` |
| CHK011 | pass after fix F9 | `spec.md:403`, `contracts/scene.md:257` |
| CHK012 | pass | `spec.md:413`, `contracts/scene.md:199`, `plan.md:108` |
| CHK013 | pass after fix F11 | `plan.md:389` |
| CHK014 | pass | `spec.md:400`, `spec.md:470`, `plan.md:413` |
| CHK015 | pass | `contracts/scene.md:187`, `research.md:80` |
| CHK016 | pass after fix F6 | `plan.md:325`, `spec.md:588` |
| CHK017 | pass | `spec.md:378`, `spec.md:164`, `spec.md:442` |
| CHK018 | pass | `spec.md:83`, `spec.md:86`, `spec.md:474` |
| CHK019 | pass | `spec.md:397`, `spec.md:468` |
| CHK020 | pass | `plan.md:193`, `contracts/scene.md:217` |
| CHK021 | pass after fix F4 | `spec.md:640`, `spec.md:342` |
| CHK022 | pass after fix F4 | `spec.md:344`, `spec.md:477`, `research.md:62` |
| CHK023 | pass | `spec.md:482`, `plan.md:336` |
| CHK024 | pass | `spec.md:350`, `contracts/scene.md:292` |
| CHK025 | pass after fix F5 | `spec.md:480`, `contracts/scene.md:281` |
| CHK026 | pass | `spec.md:360`, `spec.md:592` |
| CHK027 | pass | `spec.md:166`, `spec.md:273` |
| CHK028 | pass | `spec.md:346`, `spec.md:370`, `contracts/scene.md:260` |
| CHK029 | pass | `contracts/star-outline.md:6`, `contracts/star-outline.md:58` |
| CHK030 | pass after fix F3 | `contracts/star-outline.md:49` |
| CHK031 | pass after fix F2 | `plan.md:304`, `contracts/star-outline.md:36` |
| CHK032 | pass after fix F1, F2 | `plan.md:313`, `plan.md:315`, `plan.md:261` |
| CHK033 | pass | `spec.md:394`, `spec.md:139`, `spec.md:143` |
| CHK034 | pass after fix F10 | `spec.md:628`, `plan.md:235` |
| CHK035 | pass | `spec.md:408`, `spec.md:482` |
| CHK036 | pass | `spec.md:625`, `plan.md:179` |
| CHK037 | pass | `spec.md:449`, `spec.md:44`, `spec.md:684` |
| CHK038 | pass after fix F7 | `plan.md:361`, `plan.md:366` |
| CHK039 | pass after fix F2, F4 | `contracts/scene.md:253`, `plan.md:330` |
| CHK040 | pass | `spec.md:725`, `spec.md:654`, `plan.md:281` |
