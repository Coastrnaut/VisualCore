# Requirements Quality Checklist: R03-G16-06 — Color Vaults touch and spatial interaction

**Purpose**: unit tests for English for the requirements of R03-G16-06, modelled on R03-G09-06's interaction.md and
R03-G16-05's look.md. It covers:

- completeness and UX clarity;
- accessibility;
- depth picking;
- GLSL ES 3.00 portability;
- determinism (no clock, no pseudorandom source);
- memory and performance;
- shared reuse;
- licensing, originality, paid content, privacy and no-ads;
- edge cases and impossible states;
- testing and evidence;
- the plan's open points O1 … O7 and the lead's rulings on them.

**Created**: 2026-12-26
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluates these items under the
owner's standing delegation. Where an item failed, the specification or plan is corrected first, and the item names
the correction (F1 … F20, listed under Notes).

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record (evidence types: exact command exit, independent replay proof, final render still with SHA-256,
source hash, simulator result bundle, and signed device samples only after ImplementationLock-100).

## Completeness

- [x] CHK001 Is the outcome of every gesture stated? [Spec §FR-001 … 005, US1 … US3, Edge Cases; data-model.md
  §State transitions]
  - a tap on a turnable gate, a pinned gate, a room floor, a beacon, a light tube, a clash bar, a blocker and empty
    space; a double tap on empty space;
  - a drag from a turnable gate (half a step, a long sweep, back to 0, drifting over another ring), a pinned gate,
    a room, a clash bar, a blocker and empty space;
  - a pinch, a second finger during a sweep and a system cancel.
- [x] CHK002 Is the full keyboard map given (keys, commands, the gate order 1 … n − 1 with pinned gates included, the
  room order 0 … n − 1, wrapping, the no-selection start and "Select a gate first")? [Spec §FR-007; research D7]
- [x] CHK003 Is every accessibility element specified with its label, value, adjust and custom actions, for turnable
  gates, pinned gates and rooms? FR-008 gave the custom actions only under the turnable-gate bullet, while
  data-model.md gives them to every element. Fixed (F1): FR-008 states Undo, Redo, Restart and Check on every gate
  and room element, pinned gates included. [Spec §FR-008; data-model.md §Accessibility elements]
- [x] CHK004 Is every reading fixed word for word (gate, room, clash), with its state words and the separator? The
  room reading named a parent for the outer vault, which has none, and the ", " join was only in data-model.md.
  Fixed (F3): "inside chamber p" is left out for the outer vault, and FR-004 states the ", " join. [Spec §FR-004;
  data-model.md §Readings; research D10]
- [x] CHK005 Is the refusal table complete for all eight `ActionRejected.Reason` values (levelEnded split into solved
  and impossible) and the blocked drag and adjustment on a pinned gate, with the cue of each? [Spec §FR-009, §Replay,
  invalid actions, UI and limits "Refusal table"; `ColorVaultsPlay.swift` `Reason`, `Cue`]
- [x] CHK006 Are the texts after an accepted turn, undo, redo, restart and commit given for every `VaultJudgement`
  case (solved; unmatched by astray, leaks or clashes; impossible)? [Spec §Replay, invalid actions, UI and limits
  "After an accepted action"]
- [x] CHK007 Are the input settings given with their ranges, defaults and refusal code `r3-g16.input`, and the fixed
  values (camera rate, clamp, ring, cap, drag start, double-tap interval) listed apart from them? [Spec §Input schema;
  data-model.md §VaultInputSettings]
- [x] CHK008 Are the canonical overrides complete: experience R03-G16 in the existing targets, no app target, bundle
  identifier, scheme, listing, presenter or registration; premium entitlement from the shared purchase controller;
  the id namespaces FR-R03G1606-###, SC-R03G1606-###, T-R03G1606-### and the feature directory? [Spec header,
  §Canonical overrides "Packaging"]
- [x] CHK009 Does every SC-001 transcript name a gate that exists on its level with the depth the criterion claims?
  cv-081 has no turnable gate of depth 2 (turnable 1, 6 and 7 at depths 1, 3 and 1, stored curriculum), and the gates
  of the other three gestures were unnamed. Fixed (F4, open point O5 ruled): the +1, long and returned sweeps use
  gate 1 of each level; the −1 sweep uses gate 1 on cv-001 and cv-021, gate 3 (depth 2) on cv-041 and gate 6 (depth 3,
  screen-x fallback) on cv-081. [Spec §SC-001; plan open point O5; research D3, D9]

## UX clarity

- [x] CHK010 Is "+1" defined geometrically (axis −y through the room's centre, radius 1.08 r, clockwise seen from
  above), shown to agree with `hueAngle` and `RingTwist`'s sense, with the screen +x fallback and its conditions?
  [Spec clarification Q1, §FR-003; Plan §Numeric stability "Twist ring", "Sense"; research D3]
- [x] CHK011 Are the drag start (10 points), half a step (12 points at the default 24), the rounding and the clamp ±1
  quantified? [Spec §Input schema; Plan §Numeric stability "Pending count"]
- [x] CHK012 Is the turned gate fixed at touch-down, whatever ring the finger crosses or lifts over? [Spec US1 AS5;
  contracts/interaction.md "`handle` picks only at the first `began`"]
- [x] CHK013 Is the preview defined (`turned` of the shown setting at the drawing's current tier through its
  `VaultSceneCache`), with what is rebuilt, coalescing to one rebuild per frame and the refused-snapshot case? [Spec
  clarification Q5, §FR-003, §Non-functional guardrails "Memory"; research D5; Plan §Fail-closed paths]
- [x] CHK014 Is the selection's lifetime defined (cleared by a tap on empty space, Escape and a level change; kept by
  a clash tap; unaffected by a preview, since gate parts and room codes are fixed per level)? [Spec §FR-006, Edge
  Cases; data-model.md §VaultSelection]
- [x] CHK015 Is each refusal cue given with its duration and its Reduce Motion form (`shakeGate` 0.25 s, `lockGate`
  0.5 s, `flashBudget` 0.5 s)? [Spec §Replay, invalid actions, UI and limits "Invalid actions"]
- [x] CHK016 Is the pinned gate's answer defined for a tap, a drag, a key and an adjustment, including the pointer that
  a turn of the gate around it moved (cv-021)? [Spec US2, clarification Q4, §Counterexamples 2, §FR-007, §FR-008]
- [x] CHK017 Is a sweep on an ended level (solved or impossible) defined: nothing pending, the ended text once per
  gesture? [Spec US5 AS4; Plan §Fail-closed paths]
- [x] CHK018 Do the spec's example readings agree with `HueStep.name` and the reading format? US3 AS1 read "hue 2
  (square, one mark)", but hue 2 is "hue 2 (circle, three marks)" (shape 2 ÷ 3 = 0, marks 2 mod 3 + 1 = 3), used a
  colon in place of ", " and put chamber 3 inside chamber 1. Fixed (F2). [Spec US3 AS1, §FR-004; `HueStep.name`]

## Accessibility

- [x] CHK019 Is keyboard and VoiceOver parity with touch stated as the same actions and the same move costs, through
  one command path? [Spec US4, §FR-007, §FR-008, §FR-010; research D7]
- [x] CHK020 Is colour excluded as the only carrier of state (hue numbers and glyph names, "lit"/"dark",
  "holds"/"astray"/"leaks", clash words)? [Spec §Assumptions, §FR-004; Plan §Pre-mortem]
- [x] CHK021 Are 44-point HUD buttons with Dynamic Type stated, and element frames derived from the parts' own
  vertices and grown to the touch target? [Spec §Replay, invalid actions, UI and limits "UI", §FR-008; Plan
  §Constitution Check VII]
- [x] CHK022 Is every gate and room reachable without touch, including a depth-3 ring smaller than the touch radius
  and a part whose codes failed? [Spec US4, Edge Cases "Which gate", "A part whose codes failed"]

## Depth picking

- [x] CHK023 Is each pickable piece given with its id, its shape and what it names (floors, gates, tubes, beacons and
  clash bars by part code or slice), with the nearest hit in depth and the 22-point fallback over all of them?
  [Spec §FR-002; research D2; data-model.md §VaultControl / VaultPick]
- [x] CHK024 Is the clash-bar pick shape consistent across clarification Q3, FR-002, the reuse list, research D2 and
  the plan? Q3 and FR-002 named a `PickShape.curve` tube, research D2 a triangle slice. Fixed (F5, open point O6
  ruled): a dated amendment under Q3, FR-002 and the reuse list name the b-th equal triangle slice
  (`Mesh.subMesh(triangles:)`). Fixed (F6): O6's stated reason is corrected, since the picker's own thin-shape
  fallback does reach tubes; the slice is chosen because it is the drawn capsule and ranks with every other mesh in
  one fallback. [Spec clarification Q3, §FR-002, §Canonical overrides; research D2; Plan open point O6]
- [x] CHK025 Is counterexample 1's geometry correct? The layout puts a child at z_parent − 0.5 r sin φ, so room 3 of
  cv-081 lies north (−z) of room 2's centre, and room 2's centre is nearer on room 3's south part, not its north part.
  Fixed (F7). [Spec §Counterexamples 1; `ColorVaultsSceneCompiler.layout`; research D2]
- [x] CHK026 Is the tie rule of every nearest choice stated (equal depths, equal fallback screen distances)? Fixed
  (F8): the shared picker's rule (within 1e-9 · max(1, d) equal, then the lower id: floor, gate, tube, beacon, clash
  bar) is stated in the plan. [Plan §Numeric stability "Ties"; `ScenePicker.swift`]
- [x] CHK027 Are the fail-closed picking cases specified (a part whose coding failed, a clash triangle count not
  divisible by the bar count, a snapshot of another level, a refused pick)? [Spec Edge Cases "A part whose codes
  failed"; Plan §Fail-closed paths; research D2]
- [x] CHK028 Does SC-002 name its settings and cover every pick kind it lists? It named no setting, and an 8 × 8
  lattice need not hit a 0.06-wide clash bar. Fixed (F9): start settings, the lattice, plus one point on cv-001's
  start clash bar where the CPU ray test names the bar. [Spec §SC-002; research D0]

## GLSL ES 3.00 portability

- [x] CHK029 Is the highlight restricted to the shared uniforms in variant programs 6 … 8 under `CV_HIGHLIGHT`, GLSL ES
  3.00 without `#version` in the source and with no extension, base programs 0 … 5 byte for byte, and game GLSL
  defining no `vc_` function (`cv-no-vc-copy`)? [Spec §Non-functional guardrails "Portability"; research D6;
  contracts/interaction.md §ColorVaultsExperience; Plan §Run-checks 26]
- [x] CHK030 Is the uniform budget of the variant programs stated and tested? R03-G16-05 asserts at most 44 uniform
  vectors per program; its recorded vault program holds 41, and the three highlight scalars bring the vault variant
  to exactly 44. Fixed (F10): the portability guardrail states the budget per variant class, and
  `ColorVaultsHighlightParityTests` asserts it (`PROBE uniform-vectors`). [Spec §Non-functional guardrails
  "Portability"; Plan §Project Structure, §Run-checks 27; R03-G16-05 tasks T-022]
- [x] CHK031 Are the CPU/GPU parity bound (2/255) and its runtime stated consistently with the plan's single iOS 27.2
  pass? Fixed (F11). [Spec §SC-007, §Non-functional guardrails "Portability"]

## Determinism

- [x] CHK032 Is every clock, random and device-state source excluded from the interaction, with time only from event
  timestamps and caller ticks? [Spec §Non-functional guardrails "Determinism"; Plan §Constraints]
- [x] CHK033 Is the replay digest defined as the Core's existing `ColorVaultsReplay.digest`, combined over the
  fixtures in file order, pinned after two agreeing host runs and equal on the simulator? [Spec §FR-011, §SC-006,
  §Assumptions; research D9; Plan §Run-checks 21 … 23, 27]
- [x] CHK034 Is the fixture format deterministic (schema 1, sorted keys, synthetic timestamps, sweeps expanded by
  intent from the projected pick point)? [research D9]

## Memory and performance

- [x] CHK035 Are the pickable bound (66 against `ScenePicker.maxPickables` 4,096), one pick per touch-down and the
  per-event work bounded, with the bound derived from the rules' limits (12 rooms, 11 gates, 21 walls)? [Spec
  §Non-functional guardrails "Performance", §Limits; Plan §Technical Context; `ColorVaultsLevel` limits]
- [x] CHK036 Is the memory budget quantified with a stated source for each figure? The plan called the 0.3 MB
  pickable estimate "measured by the planning probe", but the probe prints counts, not bytes. Fixed (F12): the plan
  calls it arithmetic from the probe's piece counts. [Spec §Non-functional guardrails "Memory"; Plan §Technical
  Context "Memory budget"; research D0]
- [x] CHK037 Are latency and feel left to devices after ImplementationLock-100, with no simulator timing claimed?
  [Spec §Non-functional guardrails "Performance"]

## Shared reuse

- [x] CHK038 Is every shared piece reused named, the handle kit rejected with a reason, and any change to a shared
  piece gated by a failing test and an ADR? [Spec §Canonical overrides "No new input stack"; research D1]
- [x] CHK039 Is the lift justified by the copy it prevents, with its adopter, its unchanged pins and the pieces not
  lifted, each with a reason, and are the rulings on O1 and O2 recorded? Fixed (F13): the spec's proposed files name
  L1 and the O2 ruling; the plan records both rulings. [Spec §FR-012, §SC-006, §Proposed files; research D8; Plan
  §Open points]
- [x] CHK040 Is the Polar Waveglass adoption described so that its absence check can pass? Row 9 requires the file to
  lack `static func wholePickables`, while the plan replaced only bodies and the contract kept `wholePickables(_:)`
  as a wrapper. Fixed (F14): `PickCache` and `wholePickables(_:)` are removed and `cutPickables(_:)` calls the lift;
  the contract sentence is to be aligned (fixes.md). [Plan §Project Structure, §Run-checks 9;
  contracts/interaction.md §VisualCoreScenes]
- [x] CHK041 Are the conditions for rejecting the feature as a duplicate stated? [Spec §Rejection as a duplicate]

## Licensing, originality, paid content, privacy and no-ads

- [x] CHK042 Are third-party gesture libraries, assets and textures excluded, and the code and shader text written for
  this app? [Spec §Non-functional guardrails "Originality and licensing"; Plan §Constitution Check X]
- [x] CHK043 Is the interaction's identity stated (a turn re-hues a whole nested subtree; a whole gate wheel
  highlighted beside a room's floor and beacon) so it is not a copy of an earlier game's? [research D11; Spec
  §Product meaning]
- [x] CHK044 Is entitlement left untouched, with the premium tier from the shared purchase controller? [Spec
  §Canonical overrides "Packaging"; Plan §Constitution Check XII]
- [x] CHK045 Are recording, logging, network, analytics, ad SDKs and tracking identifiers excluded? [Spec
  §Non-functional guardrails "Paid content, privacy, no ads"; Plan §Constitution Check VIII]

## Edge cases and impossible states

- [x] CHK046 Are these addressed? [Spec §Edge Cases]
  - a second finger during a sweep; a system cancel; a sweep back to the start;
  - the shift wrap 11 + 1 → 0;
  - a turn that moves a whole subtree, pinned pointers included;
  - tubes and bars that appear or vanish in a preview;
  - a dark room's gate;
  - which room, which gate; a part whose codes failed;
  - the backdrop and empty space; a failed commit; a new level;
  - a resize mid-gesture; lit-drawing fallback; a stale tick.
- [x] CHK047 Are the impossible states listed, so that tests can assert them? [Spec §Impossible states]
- [x] CHK048 Is the impossible-play source named, given that the stored curriculum holds no impossible level (the
  R03-G16-01 fixture `r03-g16-cx-clash`, rebuilt in the scene tests)? [Spec §Assumptions, §SC-005]

## Testing and evidence

- [x] CHK049 Is each success criterion measurable with named levels and counts? Rests on F4 (SC-001 gates), F9
  (SC-002 settings) and F11 (runtimes). [Spec §SC-001 … 008]
- [x] CHK050 Is each success criterion tied to a run command and a run-check name? [quickstart.md §Host, §Simulator;
  Plan §Run-checks]
- [x] CHK051 Can the single simulator run prove "the five lit stills unchanged" without disturbing the input stills?
  `ColorVaultsLitStillTests` prints its digests without comparing them to `SHA256SUMS`, and with the write switch set
  it writes cv-001.png … cv-081.png into the input-stills folder. Fixed (F15): row 27 drops that class;
  `ColorVaultsInputTests` asserts the five digests against the committed `stills-lit/ios27/SHA256SUMS` and writes
  nothing for them. [Plan §Simulator route, §Project Structure, §Run-checks 27; quickstart.md §Simulator]
- [x] CHK052 Are the nine input stills named and their contents fixed (which gate, which room, which preview), so the
  copy and `--ids` comparison are exact? Fixed (F16). [Spec §SC-008; Plan §Project Structure, §Simulator route,
  §Run-checks 28]
- [x] CHK053 Are all evidence types named: command exit, independent replay proof, final render stills, source hash,
  simulator result bundle (xcresult) and later signed device samples? Fixed (F17): the exit gates name the result
  bundle. [Spec §Exit gates]
- [x] CHK054 Are device-only items deferred behind `guard-device` in the order D1 → D2 → D3, with D3 never updated from
  iPadOS 26.5 and no simulator figure called a device measurement? Fixed (F18). [Spec §Canonical overrides
  "Device-only items"; Plan §Technical Context "Device automation"]
- [x] CHK055 Is a false green from a Markdown checkbox ruled out? [Spec §Exit gates; this checklist's ownership note]

## The plan's open points

- [x] CHK056 Is the runtime scope consistent between spec and plan (O3)? FR-011, FR-012, SC-001, SC-006, SC-008 and the
  exit gates named both runtimes, the plan runs iOS 27.2 only. Fixed (F11, O3 ruled): iOS 26.5 runs and SC-008's
  cross-runtime comparison are carried to X-R03-G16. [Spec §FR-011, §FR-012, §SC-001, §SC-006 … 008, §Exit gates;
  Plan §Technical Context]
- [x] CHK057 Is the simulator route complete (O4): the ANGLE frameworks cloned into the export, the fallback when the
  run still stalls, and an absolute write-switch path? Fixed (F19). [Plan §Simulator route; quickstart.md §Simulator]
- [x] CHK058 Is the CI placement planned (O7), with both mirrors as run-checks, estimates from recorded runs and no
  collision with other gates that plan a conditional "group f"? Fixed (F20). [Plan §CI groups d and f, §Run-checks
  36, 37, §Order of work 9; `.github/workflows/ci.yml`]
- [x] CHK059 Is every open point O1 … O7 closed with the lead's ruling recorded? Fixed (F13). [Plan §Open points and
  the lead's rulings]

## Notes

- Evaluated by the lead on 2026-12-26: 59 of 59 pass, 37 as written and 22 after fixes F1 … F20 (CHK049 rests on F4, F9
  and F11; CHK056 on F11).
- F1 custom actions on every element; F2 US3 example reading; F3 outer-vault reading and separator; F4 SC-001 gates
  (O5); F5 clash-bar slice, Q3 amended (O6); F6 O6's reason corrected; F7 counterexample 1 direction; F8 tie rule;
  F9 SC-002 settings and clash point; F10 variant uniform budget; F11 iOS 26.5 to X-R03-G16 (O3); F12 memory
  estimate source; F13 rulings recorded (O1, O2, all points); F14 Polar adoption removes `wholePickables`; F15 no
  lit-still writer in the input run; F16 named input stills; F17 result bundle evidence; F18 device order and D3;
  F19 simulator route (O4); F20 Color Vaults to CI group f (O7).
- `/speckit-implement` reads these markers; it does not change them.
