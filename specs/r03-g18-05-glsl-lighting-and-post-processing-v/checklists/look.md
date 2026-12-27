# Requirements Quality Checklist: R03-G18-05 — Wavefront Weaver lighting and post-processing

**Purpose**: unit tests for English for the requirements of R03-G18-05, modelled on R03-G19-05's look.md. It covers
classes and colours, colour-free cues, luminance caps, translucency and draw order, glow and flash safety, Reduce
Motion, GPU and CPU parity, fail-closed drawing, budgets, determinism and pins, the adopted lift, stills,
naming, licensing and privacy.
**Created**: 2026-12-26
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The items are drafted unchecked; the lead
evaluates them at the checklist step. Where a draft check failed, the text was corrected first and the item names the
correction (F1 … F13, listed with F14 and F15 under Notes).

A checked box is never evidence of a property. Each property is proven by its command in quickstart.md and its
run-check record; simulator results are never device evidence.

## Requirement completeness

- [x] CHK001 Does every part kind of the scene (ground, rocks, marks, source body, oscillator, hand, shells, nodes,
  backdrop) have a class, a program and an uncoded case, so that nothing is left to the implementer? [Completeness; Spec
  §Classes, §Edge Cases; data-model §Class selection; contracts/shaders.md §Programs]
- [x] CHK002 Are all inputs of a frame named (records, level cells, palette, variety, tier, beat, Reduce Motion, Reduce
  Flashing, camera), with no clock among them? [Completeness; Spec §Input schema, §FR-006, §Assumptions;
  contracts/look.md `WavefrontWeaverLitDrawing`]
- [x] CHK003 Is it stated where every shader state comes from, including the places of targets and forbidden cells,
  which the records do not hold? Fixed (F1): the cells come from the level of the same fingerprint, the states from the
  records; "records only" was wrong. [Completeness; Spec §Clarifications Q2 (A8), §FR-007, US3 AC1; research D2]
- [x] CHK004 Are the gains g_chase, g_pulse and g_rhythm in the class formulas defined? Fixed (F2): each points to its
  FR and says which of them carries the rhythm. [Completeness; Spec §Classes, §FR-003, §FR-005; contracts/look.md
  `pulseGain`, `chaseGain`, `beadGain`]
- [x] CHK005 Is the rules maximum covered although no curriculum level reaches it (four sources, the `impossible`
  judgement)? Fixed (F3): the plan names a host test for the fourth hue and for a contour that never ignites. [Coverage;
  Spec §Edge Cases; plan §Tests]

## Class and colour clarity

- [x] CHK006 Is each of the 15 classes a formula with named numbers instead of an adjective, and does every number have
  one owner? [Clarity; Spec §Classes, §Input schema; contracts/look.md `WeaveShading`]
- [x] CHK007 Is the block body's share a named, encoded constant in the class table, the constants list and the encoding
  (A2)? [Consistency; Spec §Classes, §Input schema, §Canonical encoding, §FR-005; contracts/look.md `blockTint`]
- [x] CHK008 Does the text say that a shell shows the value of every cell it cuts, not only of its crest cells, with the
  measured share (A7)? [Clarity; Spec §Edge Cases, §FR-003; research D3]
- [x] CHK009 Are the conditions of "at least as bright and as opaque with rising v" complete? Fixed (F4): same source,
  normal, view, radius code and beat, since the pulse differs between radii. [Measurability; Spec US2 AC2; research D4]

## Colour-free cues

- [x] CHK010 Can every state be told without hue (node or none, lit or dark target, quiet or burning frame, movable or
  anchored source, turnable or locked dial)? [Coverage; Spec §Limits (Accessibility)]
- [x] CHK011 Is the red reserved for the fault, and is no source hue near it? [Consistency; Spec §Limits
  (Accessibility), §FR-004, §FR-005]

## Luminance caps

- [x] CHK012 Are all caps numbers (0.25, 0.20, 0.07), each below the glow soft start 0.275, with the classes that have
  no cap named? [Measurability; Spec §Classes, §Model predictions; research D4]
- [x] CHK013 Do the caps and the class order agree with the model, the bed included (A6)? [Consistency; Spec US1 AC1,
  §SC-002; research D13]
- [x] CHK014 Can the class order fail? Fixed (F5): it is measured on 512-px draws, the bed's mean is printed and above
  0, and an ordered class skipped in a scene that holds it fails. [Measurability; Spec §SC-002 (A5, A6); plan §Tests,
  row 20]

## Translucency and draw order

- [x] CHK015 Do spec, plan, data model and contracts give one draw order: backdrop, ground, source, shells, marks, nodes
  (A1)? [Consistency; Spec §Clarifications Q3 (clarify), §FR-002; plan §Decisions 1; data-model; contracts]
- [x] CHK016 Is "never veiled" a test that a wrong order cannot pass? Fixed (F6): the pixels of every bead, ring and
  frame, not of one sample, equal byte for byte the frame without shells. [Measurability; Spec US1 AC3, §SC-002; plan
  §Tests, §Pre-mortem]
- [x] CHK017 Is the blend defined in full (premultiplied, after fit and encoding, depth test on, depth writes off, back
  faces culled, order with ties)? [Clarity; Spec §FR-002, §Classes; contracts/shaders.md §Terms, §Frame]
- [x] CHK018 Is the known error of ordering whole parts instead of triangles stated with its bound? Fixed (F7): at most
  13.28/255 is in the assumptions, not only in research. [Edge case; Spec §Assumptions; research D11;
  contracts/shaders.md §Adoption]

## Glow and flash safety

- [x] CHK019 Are the band width, gain, size and far limit of the glow numbers, with the predicted least gain, and is a
  miss explained instead of lowering the threshold (A5)? [Measurability; Spec §SC-005, US4 AC1; research D10]
- [x] CHK020 Does the flash criterion name a scene in which something can flash? Fixed (F8): ww-001's target, with the
  largest and most strongly breathing beads; the largest region change is printed, and the limit names window, region
  and source. [Measurability; Spec §SC-006, US4 AC2; research D12; plan §Tests]
- [x] CHK021 Are state changes that ignite or extinguish the rings covered, since no beat slows them? Fixed (F9):
  carried forward to R03-G18-06 as at least 10 frames between two drawn state changes, so at most 3 flashes fall in 60
  frames. [Coverage; Spec §Edge Cases, §Assumptions; research D12]

## Motion and Reduce Motion

- [x] CHK022 Are both positions of the travelling gain the corrected ones everywhere (chase + 1/4, pulse over 6; A3,
  A4), with the old answers still readable and `pulseLength` in one unit (six shells)? [Consistency; Spec
  §Clarifications Q4, §FR-003, §FR-005; contracts]
- [x] CHK023 Is Reduce Motion defined for all three motions (pulse, chase, breathing), and Reduce Flashing by a measured
  effect? Fixed (F8): the band's gain is 0.3 … 0.7 of the full one. [Completeness; Spec §FR-006, §FR-009, §SC-006]

## GPU and CPU parity

- [x] CHK024 Do the 20 grids add up (15 classes and 5 backdrops), with size, tolerance, alpha and the platform of this
  gate? [Measurability; Spec §SC-001, §FR-008; plan §Tests, row 18]
- [x] CHK025 Do spec, plan, research and contract give the same uniform layout and counts (limit 32)? Fixed (F10): no
  `u_woven` and no world centre for shells; "about 48" is gone. [Consistency; Spec §Clarifications Q2 (A7),
  §Nonfunctional guardrails; research D6; contracts/shaders.md §Programs, §Uniforms]
- [x] CHK026 Is the cell lookup one formula for twin and GLSL, with rounding, clamp and boundary case? [Clarity; Spec
  §Clarifications Q2, §Edge Cases; contracts/shaders.md §Terms]

## Fail-closed drawing

- [x] CHK027 Is each failure mapped to one path and one recorded reason? [Completeness; Plan §Fail-closed paths; Spec
  §FR-010, §FR-011]
- [x] CHK028 Is "the first failure named" testable, and are refusals that cannot fire marked so? Fixed (F11): FR-011
  names the order of research D14 and lists the amplitude sum and the shell opacity as guards. [Measurability; Spec
  §FR-011, §Lessons; research D14]
- [x] CHK029 Does a part without valid codes stay free of false glow, and does one refused part leave the others coded?
  [Edge case; Spec §Edge Cases; contracts/shaders.md §Uniforms]

## Budgets

- [x] CHK030 Are memory, test time, vertex counts and the effect quota numbers, and is GPU time left to devices?
  [Measurability; Spec §Nonfunctional guardrails, §Edge Cases, §SC-008; plan §Technical Context]
- [x] CHK031 Is CI group c named with its five games, its last mirror and what that still held, the limits 432 s and 459
  s and the next free letter h (A7)? [Consistency; Spec §Nonfunctional guardrails; plan §CI group effect, row 27;
  quickstart 9]

## Determinism and pins

- [x] CHK032 Does the encoding text give the predicted digest? Fixed (F12): field counts, line feeds and the digest
  `c5a4dbeff2524a5c…` stand beside the order of the fields. [Measurability; Spec §Canonical encoding; contracts/look.md
  `encoding`; research D7]
- [x] CHK033 Is a digest other than the predicted one a finding to explain before it is pinned? [Clarity; Spec §Model
  predictions; plan §Run-checks (RECORD rule)]
- [x] CHK034 Are the platforms of this gate the same in every requirement: host and iOS 27.2 here, every iOS 26.5 result
  at X-R03-G18 (A7)? [Consistency; Spec US5, §FR-008, §FR-009, §FR-012, §SC-001, §SC-007, §SC-008; plan; quickstart]

## Shared pieces and adoption

- [x] CHK035 Is the lift adopted, not made here, with its two API lines, its owner, the gate that blocks the install and
  an API delta of 0 (A7)? [Dependency; Spec §Clarifications Q1 (clarify), §FR-002, §SC-008; plan rows 4, 5 and 24;
  contracts/shaders.md §Adoption]
- [x] CHK036 Is a private blend, cull or sort, or a copy of another game's look, excluded by a rule with a check?
  [Coverage; Spec §Rejection as a duplicate; plan rows 14 … 16]

## Stills and evidence

- [x] CHK037 Are stored and measuring draws kept apart (256 px stored, 512 px not stored; A5), with levels, states,
  tier, beat and folder? [Clarity; Spec §GL-still acceptance, §FR-012, §Clarifications Q5]
- [x] CHK038 Does each promised proof have a check? Fixed (F13): the three counterexamples and the replay of the five
  witnesses are named host tests; the flat suite only prints digests, so its five are compared with the stored sums; the
  safety suite is in the file list. [Traceability; Spec §Counterexamples, §Replay, §Proposed files; plan §Tests, row 19;
  quickstart 6]

## Naming, licensing, originality, privacy and open results

- [x] CHK039 Is every type prefixed for its game, all content code of this repository, and is there no asset, network,
  tracking, purchase or advertising code? [Coverage; Spec §Limits (Originality; Paid content); plan §Constitution Check
  VIII, X, XII; contracts/look.md]
- [x] CHK040 Are results that only GL can give (parity, blend, glow band, flashes, leaks) marked as unproven until
  implement, and simulator results never called device evidence? [Clarity; Research header; contracts/shaders.md; Spec
  §GL-still acceptance, §Exit gates]

## Notes

- 40 items: 26 answered by the text once the rulings A1 … A7 were written in, 14 after a further fix. The boxes wait for
  the lead; the place that answers each item is in the evaluation handed over with this draft.
- F1 mark cells from the level (A8); F2 the three gains defined; F3 fourth source and `impossible` tested; F4 conditions
  of the rising shell; F5 a class order that can fail; F6 every mark and bead pixel compared; F7 blend error bound; F8
  flash scene and measured Reduce Flashing; F9 at least 10 frames between state changes; F10 uniform layout; F11
  refusal order and guards; F12 encoding counts and digest; F13 counterexamples, replay, flat digests and the safety
  suite.
- F14: Package.swift lines and the package products of the test targets in the spec now follow the plan; the model's
  luminance bounds stand beside the drafting figures. F15: requirements.md named two simulator runtimes, three
  platforms, 17 edge cases and a lift made here; corrected, no box changed.
- Beyond the rulings and for the lead to confirm: F1 (A8), F8's scene and F9's 10 frames, a duty for R03-G18-06.
- Open results at implement: the digest, parity, blend, glow band, flashes and leaks are predictions until measured.
- Evaluated 2026-12-26 by the lead under the owner's standing delegation: 40 of 40 yes, 14 of them after the fixes
  above.
  Also ruled yes: A8; ww-001's target as the flash scene (a largest region change below 0.1 is explained in the
  evidence);
  the 10-frame duty of R03-G18-06. An `[x]` judges the text, not the code.
