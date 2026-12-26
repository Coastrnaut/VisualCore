# Requirements Quality Checklist: R03-G17-05 — Photon Orchard lighting and post-processing

**Purpose**: unit tests for English for the requirements of R03-G17-05, modelled on R03-G16-05's look.md and
R03-G16-06's interaction.md. It covers completeness, visual clarity, colour-free cues, GLSL ES 3.00 portability,
CPU/GPU parity, determinism, performance and memory, reduced flashing and Reduce Motion, shared reuse and the levelled
lift, licensing, originality, paid content, privacy and no-ads, edge and impossible states, testing and evidence, and
the plan's open points O1 … O9.
**Created**: 2026-12-26
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` will mean the reviewer judged the requirement text adequate. Every item is unchecked in this draft;
the lead evaluates them. Where an item failed while drafting, the corrected documents are part of the draft and the item
names the correction (F1 … F15, listed under Notes).

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record (evidence types: exact command exit, independent replay proof, final render still with SHA-256,
source hash, simulator result bundle, and signed device samples only after ImplementationLock-100).

## Completeness

- [x] CHK001 Is every one of the 14 surface classes and the backdrop given a formula, a cap or "uncapped", and the state
  that selects it? [Spec §Input schema "Classes", §FR-003 … 005; research D3]
- [x] CHK002 Is every look field given with its range, proposed value, tier variation and refusal order? The `filmIndex`
  range 1.0 … 2.5 exceeded the shared thin film's 1.2 … 2.0, where the CPU term refuses and the GLSL clamps, so an
  accepted look could split the twins. Fixed (F5). [Spec §Input schema; research D9; contracts/look.md]
- [x] CHK003 Is the source of every state uniform named as a record field, with no state traced or judged by the look?
  [Spec clarification Q2, §FR-006; research D2; data-model.md `OrchardStateUniforms`]
- [x] CHK004 Is the outcome of each beam end (fruit, leaf, emitter, out, loop) stated, reversals with no bend included?
  [Spec §FR-003, US3 AC2, §Edge Cases; research D4]
- [x] CHK005 Are the four tiers complete (film, pulse, rhythm, glow) and the parts that never change named?
  [Spec tier table, §FR-009, US5 AC1; research D7]
- [x] CHK006 Are the canonical overrides complete: experience R03-G17 in existing targets, no app target, bundle
  identifier, scheme, listing or registration, and the FR-R03G1705, SC-R03G1705 and T-R03G1705 ids? [Spec header,
  §Canonical overrides]

## Visual clarity

- [x] CHK007 Does the plan's summary describe the same picture as the specification? It said lanterns of steel "emit
  their hue" and prisms "glow when a beam enters"; the spec caps both at 0.20 and lets neither glow. Fixed (F3).
  [Plan §Summary; Spec clarification Q4, §FR-005]
- [x] CHK008 Can the brightness order pass for the ground? Its visible top faces +y, which the key light never reaches:
  about 0.004 against a backdrop mean of 0.011 … 0.015, so "every part brighter than the backdrop" could not pass.
  Fixed (F7): the ground is exempt and its mean printed. [Spec US1 AC1, §SC-002; research D3]
- [x] CHK009 Is the claim that the player sees the hue change inside a prism true with opaque bodies? Only 119 of 504
  elbow pixels stayed visible. Fixed (F15): bodies are translucent at opacity 0.50, with a measurable minimum of elbow
  pixels, luminance and hue contrast, a composite bound, a draw order and a stated fallback. [Spec US2 AC4, AC5,
  §SC-001, §SC-002, §Edge Cases; research D15; contracts/translucent.md]
- [x] CHK010 Is "equal fruits blaze equally" quantified (emissive luminance fruitCore · fruitGlow within 1e-9 for all 12
  hues)? [Spec US1 AC3; research D3, D5]
- [x] CHK011 Is the white fit of a ripe crystal stated truthfully? "The fit never turns it white" held only without the
  specular; the glint exceeds 1. Fixed (F10). [Spec §Model predictions, §Lessons; Plan §Numeric stability]
- [x] CHK012 Is the solved blaze tied to exactly one condition, the judgement text "solved"? [Spec §FR-004, US3 AC1;
  research D5]
- [x] CHK013 Is the sweep defined exactly (constant on legs, forward by δ, unreduced step, δ = 0 and δ = 11 cases)?
  [Spec clarification Q3, US2 AC2, §Edge Cases; research D4]

## Colour-free cues and accessibility

- [x] CHK014 Do ripe, bruised and dark fruits differ in brightness and in crown shape, not only in colour? [Spec
  §Accessibility, clarification Q4; Plan §Constitution Check VII]
- [x] CHK015 Is the warning red's closeness to wheel hues 0 and 11 acknowledged and a second signal required?
  [Spec §Accessibility]
- [x] CHK016 Is a lost beam recognisable without colour, with the fade, its start and its cap quantified? [Spec clarify
  Q3, US3 AC2; research D4]
- [x] CHK017 Is the missing colour-free clue of a prism's shift assigned to a named later feature? [Spec clarify Q4,
  §Accessibility]
- [x] CHK018 Are pinned and turnable pointers told apart by shape as well as brightness? [Spec §FR-005, §Edge Cases]

## GLSL ES 3.00 portability

- [x] CHK019 Is the uniform budget numeric per program, with its counting rule and its GLSL ES minimum? [Spec
  §Nonfunctional guardrails "Portability"; Plan §Technical Context; research D6]
- [x] CHK020 Are the `#version` line, the include guards and the bundling of the new `vc/level.glsl` specified?
  [contracts/level.md §GLSL; Plan §Technical Context]
- [x] CHK021 Is the include list to be extended described correctly? The research said it lists 22 of the 24 bundled
  files; it lists all 24, as its bundling test requires. Fixed (F4). [research §0; contracts/level.md]
- [x] CHK022 Is every GLSL division, `pow` and normalisation that could meet zero given a guard? [Plan §Numeric
  stability; Spec §Edge Cases]
- [x] CHK023 Is the outcome of a shader build failure defined, with the reason recorded? [Spec §FR-010, §Edge Cases;
  Plan §Fail-closed paths]

## CPU/GPU parity

- [x] CHK024 Is the parity bound (2/255 per 8-bit channel), the grid size and the grid count (14 classes + 5 palettes =
  19) the same in every document? [Spec §FR-008, §SC-001; Plan run-check 29; contracts/look.md §Guarantees]
- [x] CHK025 Is the domain in which `levelled` and `vc_litLevelled` agree documented (Y ≥ 1e-3), with the guards' known
  difference? [contracts/level.md; Plan O5; research D0]
- [x] CHK026 Do the parity inputs include fractional hue steps, film heights, lost tails and zero vectors? [Spec US1
  AC2;
  Plan §Numeric stability "Twin vs GPU"]
- [x] CHK027 Is one owner named for every constant shared by the twin and the GLSL? [Spec §Input schema "Constants";
  research D3; contracts/look.md `OrchardShading`]

## Determinism

- [x] CHK028 Is the beat the only animation input, an integer from the frame index, with wall-clock time, randomness and
  noise excluded? [Spec §FR-003, §Nonfunctional guardrails "Determinism"]
- [x] CHK029 Is the look digest's encoding given line by line, and the pin rule (two agreeing host runs, reset on any
  change) unambiguous? [Spec "Canonical encoding"; research D9; Plan "RECORD rule"]
- [x] CHK030 Is a replay's picture tied to committed evidence (the witness turns reach the target still's digest)?
  [Spec §Replay; Plan §Host SwiftPM commands "Replay proof"]
- [x] CHK031 Is drawing forbidden to change the play state, with a fingerprint check? [Spec §FR-010, US5 AC3]

## Performance and memory

- [x] CHK032 Is the memory budget itemised at a named view size, with the coded copies' maximum (375,168 bytes)? [Spec
  §Nonfunctional guardrails "Memory"; Plan §Technical Context]
- [x] CHK033 Is the rebuild work of a turn bounded (only changed parts recoded; knots and states as uniforms)? [Spec
  §Nonfunctional guardrails "Cost"; data-model.md §State transitions]
- [x] CHK034 Is new host test time bounded (30 s) and the CI group limit given with the action past it (432 s, 459 s)?
  [Spec "Test time"; research D11; Plan §CI group a timing plan]
- [x] CHK035 Is no simulator figure called a device measurement, and device work held behind `guard-device`? [Spec
  §SC-008, "Device-only items"; quickstart.md]

## Reduced flashing and Reduce Motion

- [x] CHK036 Is the flash limit measurable (3 flashes per 8 × 8 region in any 60-frame window, one 240-frame period at
  128 × 128)? [Spec US4 AC2, §SC-006]
- [x] CHK037 Is Reduce Flashing quantified (half intensity plus the shared flash limit)? [Spec §FR-009, US4 AC3;
  research D7]
- [x] CHK038 Is Reduce Motion's result testable (beat 0, two different frame indices byte-equal)? [Spec US4 AC3,
  §SC-006]
- [x] CHK039 Is every capped class kept below the glow's soft start (0.25 against 0.275)? [Spec §FR-011; research D3]

## Shared reuse and the lift

- [x] CHK040 Is every reused piece named with its file, and any game copy ruled out by a check? [Spec §Reuse; Plan
  run-checks 12, 22, 23]
- [x] CHK041 Are the conditions for Color Vaults' GLSL adoption and its revert exact? Its ten stills could not all be
  redrawn without iOS 26.5. Fixed (F1): five here, five at X-R03-G17, the same revert in both. [Spec clarify Q1;
  research D10; contracts/level.md §Adoption]
- [x] CHK042 Can the baseline checks still pass after R03-G16-06 has changed Color Vaults first (O3)? `baseline`,
  `cv-stills-untouched` and the fixed API count 6,551 could not. Fixed (F11). [Plan run-checks 1, 3, 11, 28]
- [x] CHK043 Are the lift's obligations complete: `///` docs, tests, a baseline of exactly one more line (three with the
  translucent lift, branch A), both package READMEs and the seven-step reference regression? [Spec §FR-012, §SC-008;
  Plan §Order of work 2]

## Licensing, originality, paid content, privacy and no-ads

- [x] CHK044 Is all art required to be code over the shared library, with no asset, font, texture or third-party
  shader? [Spec §Originality and licensing; Plan §Constitution Check X]
- [x] CHK045 Is the look's identity separated from Color Vaults' in checkable terms? [Spec §Rejection as a duplicate]
- [x] CHK046 Are network, purchase, tracking and advertising code excluded and entitlement left to the shared purchase
  controller? [Spec §Canonical overrides "Packaging", §Paid content; Plan §Constitution Check VIII, XII]

## Edge and impossible states

- [x] CHK047 Is the picture of a beam whose knots fail safe? "No sweep and no fade" drew it at full core to its end,
  a listed impossible state, and the throwing initialiser refused every other state with it. Fixed (F6): that beam
  alone is drawn as a lost one. [Spec §Edge Cases, §Impossible states; Plan §Fail-closed paths; contracts/look.md]
- [x] CHK048 Is the picture of a part whose codes fail free of a false glow, with a numeric bound? [Spec §Edge Cases;
  Plan §Fail-closed paths]
- [x] CHK049 Are context loss, resize, a memory warning and an over-quota glow graph each given an outcome? [Spec §Edge
  Cases, §FR-010; Plan §Context lifecycle]
- [x] CHK050 Is each impossible state phrased so that a test can assert its absence, and each refusal that cannot fire
  given an owning test? [Spec §Impossible states, §Lessons "Reasons that cannot fire"]

## Testing and evidence

- [x] CHK051 Are class masks defined where parts overlap, and can no required class be skipped silently? The masks have
  no depth and the rule was unstated. Fixed (F9). [Spec §SC-002; Plan §Host SwiftPM commands, simulator matrix]
- [x] CHK052 Does a stored digest get compared later, not only printed? Fixed (F12): a run without the write switch
  asserts the committed `SHA256SUMS`, and says "absent" when there is none. [Spec §FR-012; Plan §Host SwiftPM
  commands, simulator matrix]
- [x] CHK053 Can a still run overwrite the flat stills of R03-G17-04? [research D8; Plan run-checks 30, 32]
- [x] CHK054 Does `stills-copied-27` prove the sums as well as the copy? The script skips a missing `SHA256SUMS`
  silently. Fixed (F1): the sums are written first and the ok line is required. [Plan run-check 31; quickstart.md 9]
- [x] CHK055 Does each quickstart step expect only lines its suite prints? Step 3 expected `PROBE codes` and `PROBE
  knots` from a probe that cannot print them. Fixed (F13). [quickstart.md 3, 4; Plan §Host SwiftPM commands]
- [x] CHK056 Is every success criterion tied to a run-check, and is a green Markdown checkbox ruled out as evidence?
  [Spec §Success Criteria, §Exit gates; Plan §Run-checks; this checklist's ownership note]
- [x] CHK057 Is the CI read consistent with the owner's ruling of 2026-12-26 that it may be deferred if stated? Fixed
  (F14). [Plan run-check 43]

## The plan's open points

- [x] CHK058 Is the runtime scope the same in every document (O4), with the X-R03-G17 share and the one exception, the
  reference regression's iOS 26 steps, stated? Fixed (F1). [Spec §SC-001, §SC-007, §SC-008, §Exit gates; Plan
  §Constitution Check, O4; quickstart.md]
- [x] CHK059 Are the rulings on O1 … O8 recorded where the plan and research act on them? Fixed (F2). [Plan §Open
  points; research D0, D10, D13]
- [x] CHK060 Is every open point ruled? O9 (opaque prism bodies hide the sweep) was found while drafting. Fixed (F15):
  ruled on 2026-12-26, translucent, with both lift branches written. [Plan O9, rows T1 … T6; contracts/translucent.md
  §Branches]

## Notes

- Draft for the lead's evaluation: 60 items, none checked. No item is expected to stay open: CHK009 and CHK060 are fixed
  by F15.
- F1 iOS 26.5 to X-R03-G17 and 44 run-checks (O4); F2 rulings O1 … O8 recorded; F3 plan summary matches the spec; F4
  include list count; F5 `filmIndex` range; F6 fail-closed knots (O8); F7 ground exempt from the backdrop order; F8
  visible share of the sweep stated, O9 added; F9 mask rule and required classes; F10 specular glint; F11 baselines
  and API count after R03-G16-06; F12 later redraws compared with `SHA256SUMS`; F13 quickstart probe lines; F14 CI read;
  F15 translucent prism glass (O9), 49 run-checks on branch A, 46 on branch B.
- `/speckit-implement` reads these markers; it does not change them.
- Evaluated by the lead on 2026-12-26 under the owner's standing delegation: 60 of 60 items pass after fixes F1 … F15.
  Ruled with F15: the shared far-to-near sort is part of the lift (rule 13, both games need it); proof for existing
  callers is that a drawing without translucent classes issues the same calls as before, shown by the shared tests, by
  Color Vaults' stills, parity and digest, and by the reference regression; the other games' stills run at their next
  simulator pass. The software-raster numbers are predictions; the simulator stills decide.
