# Requirements Quality Checklist: Procedural surface, ribbon and shape compiler improvements (R04-F04)

**Purpose**: Test the written requirements of the Round 4 geometry audit and its four lifts (L1 frame placement, L2
polytope edges, L3 tick ribbon, L4 loft) for completeness, clarity, consistency and measurability before tasks are
generated.
**Created**: 2026-12-26
**Feature**: [spec.md](../spec.md) · [plan.md](../plan.md)

`[x]` means the reviewer (the lead, under the owner's standing delegation) judged the requirement written well enough;
it does not mean anything is implemented. Where an item failed, the document was corrected first and the item names the
correction (F1 … F27, listed under Notes).

## Audit completeness and the two-caller rule

- [x] CHK001 Are the count and scope of needs fixed (58 needs, 25 games, 8 families), with a verdict class for each
  (19 covered, 17 composition, 12 gap, 1 pending, 9 portrayal; sum 58)? [Completeness, Spec §Audit summary,
  FR-R04F04-012, SC-R04F04-007]
- [x] CHK002 Does each lift name its Round 4 callers, two or more (L1 13 games, L2 8, L3 5, L4 5)? [Completeness, Spec
  §The four proposed lifts; `model/audit_round4_geometry.py` `lift_callers`]
- [x] CHK003 Is the condition that rejects each lift as a duplicate stated, with the audit's finding for all four?
  [Completeness, Spec §Rejection as a duplicate]
- [x] CHK004 Are the rejected alternatives named with a reason (a `Mat4` transform, a CPU SDF polygonizer, an apex
  loop, averaged loft normals, two vertex pairs per rest)? [Clarity, Spec §Clarifications Q1 … Q4, §Rejection as a
  duplicate]
- [x] CHK005 Can the audit check fail? The probe always exited 0, did not know the lifts and never read the audit
  document. Fixed (F15): it compares each `file:line`, knows the 8 new declarations and exits 1 on a miss.
  [Measurability, Spec §SC-R04F04-007; Plan §Evidence 33]
- [x] CHK006 Is every new or changed file listed with one owner, the pin tests, the build-time tests, the ribbon check
  and the PNG folder included? Fixed (F8, F18). [Completeness, Spec §Proposed files; Plan §Source Code]

## Geometry clarity: L1 frame placement

- [x] CHK007 Are the position and normal formulas given with their evaluation order, and are texture coordinates and
  indices stated as unchanged? [Clarity, Spec §FR-R04F04-001]
- [x] CHK008 Is "unchanged" for the identity frame defined so that a test can assert it? "Bit-equal" was false for a −0
  component. Fixed (F7): equal by `==` and by digest. [Clarity, Spec §FR-R04F04-001, §Edge Cases L1]
- [x] CHK009 Is the frame tolerance a number (1e-9 on squared lengths and on dot products), handedness included, and is
  it shown that every frame of `Mesh.orthonormalFrame` passes? [Clarity, Spec §FR-R04F04-002; research G2]
- [x] CHK010 Is the accepted range of `aligned`'s direction stated (lengths 1e-150 … 1e150), with the refusal outside?
  Fixed (F4). [Clarity, Spec §FR-R04F04-002, §Input schema]
- [x] CHK011 Does the requirement for `Mesh.capsule` keep every input's result, very short capsules included? "Forwards
  to L1" could be read as the checked `framed`, which refuses capsules about 1e-160 long. Fixed (F3). [Consistency,
  Spec §FR-R04F04-011, Q2; research G3]

## Geometry clarity: L2 polytope edges

- [x] CHK012 Are the point order (x, then y, then z, exact), the conversion and the edge order defined? [Clarity, Spec
  §FR-R04F04-003, -004, §Assumptions]
- [x] CHK013 Is the invariant of `PolytopeEdge` the same everywhere? The spec said first < second, the contract first ≤
  second with a = b allowed. Fixed (F9, O4). [Consistency, Spec §FR-R04F04-004, §Key Entities; data-model.md §New type]
- [x] CHK014 Are all refusals of the subset form listed? The existing `edgeTubes` also refuses coincident end points;
  neither spec nor contract said so. Fixed (F10), with a sliver fixture. [Completeness, Spec §FR-R04F04-005;
  contracts/l2-polytope-edges.md §Refusals 6]
- [x] CHK015 Are the degenerate polytopes covered (empty, point, segment, flat polygon) with the points and edges each
  must give? [Coverage, Spec §Edge Cases L2]

## Geometry clarity: L3 tick ribbon

- [x] CHK016 Is a run defined by the drop rule `CurveSamples` uses (against the kept position, per component, 1e-9 ×
  (1 + extent)), shared and not copied? [Clarity, Spec §FR-R04F04-006; contracts/l3-tick-ribbon.md §Behaviour]
- [x] CHK017 Is texture v defined exactly (last tick of the run ÷ (T − 1)), with the start, the end and the choice of
  the departure tick justified? [Clarity, Spec §FR-R04F04-006, Q3, §Counterexamples 1]
- [x] CHK018 Is a bad width inside a rest refused although no vertex uses it? Fixed (F5). [Completeness, Spec
  §FR-R04F04-007; contracts/l3-tick-ribbon.md §Refusals 4]
- [x] CHK019 Is the full mesh digest stated instead of "recorded from the first run"? Fixed (F6). [Measurability, Spec
  §SC-R04F04-003; research G5]

## Geometry clarity: L4 loft

- [x] CHK020 Are vertex order, triangle order, flat normal, u, v and the exact 1 at the last quad's end defined?
  [Clarity, Spec §FR-R04F04-008]
- [x] CHK021 Does the refusal catch a collapsed upper loop? The first wording checked only the normal, which has length
  1 there, so the pyramid of Q4 was accepted. Fixed (F1). [Consistency, Spec §FR-R04F04-009, Q4; research G7]
- [x] CHK022 Is a lower loop whose length overflows refused? Finite points could give u = ∞ ÷ ∞. Fixed (F1, F11).
  [Coverage, Spec §FR-R04F04-009; contracts/l4-loft.md §Refusals 5]
- [x] CHK023 Is it stated which way the wall faces, that it has no caps, which normal a quad that is not flat carries,
  and that `Mesh.validate` is stricter than the zero-area check? Fixed (F11). [Clarity, contracts/l4-loft.md
  §Behaviour, §Refusals]

## Numeric stability and determinism

- [x] CHK024 Are the operations limited to those IEEE 754 rounds correctly in the builders, and is the use of `sin` and
  `cos` in the called tubes and capsules stated? [Determinism, Plan §Numeric stability]
- [x] CHK025 Is the assumption about fused multiply-add stated and checked for the host, with the pins as the guard on
  the simulators? [Assumption, Spec §Assumptions; research G9]
- [x] CHK026 Is every hash defined by an exact byte layout, −0 included? The spec announced two further layouts and
  listed three. Fixed (F23). [Clarity, Spec §Replay; data-model.md §Hashed layouts]
- [x] CHK027 Do the digests in spec and contracts equal the output of the two models (`06aa1fcd…c35a7702`,
  `3b73b78d…98f1671`)? [Consistency, Spec §SC-R04F04-001 … 004; quickstart.md §Models]
- [x] CHK028 Are randomness, clocks and global state excluded? [Determinism, Spec §FR-R04F04-010, §Nonfunctional
  guardrails]

## Pins, forwarding and API compatibility

- [x] CHK029 Are the capsule pins recorded on the unchanged source, one per helper axis, and committed before the edit?
  [Completeness, Spec §FR-R04F04-011, Q2; contracts/l1-frame-placement.md §Tests; Plan §Order of work 1]
- [x] CHK030 Is it provable that no pin was edited to pass? The capsule pin file was to be edited later, and no row
  looked at the core pins. Fixed (F18): the build times have their own file and `pins-core` compares four pin files
  with the pin commit. [Measurability, Plan §Evidence 22]
- [x] CHK031 Do the compared line ranges hold mesh digests? Pendulum Timeglass's lines 68 … 72 are level fingerprints,
  which no geometry change can move. Fixed (F18): that row is replaced; seven ranges of five scene digests remain.
  [Consistency, Plan §Evidence 20 … 27]
- [x] CHK032 Are the seven capsule callers and the callers of `CurveSamples` outside VisualCore (Aurora Loom, Harmonic
  Helix, and since analyze the picking of Ripple Clockwork and Harmonic Helix) covered by a pin run? [Coverage, Plan
  §Evidence 5, 19, 28, 49]
- [x] CHK033 Is the API change measurable (+11 lines, none removed, 0 undocumented), and is no existing declaration
  changed? [Measurability, Spec §SC-R04F04-006; Plan §Evidence 15 … 17; research G12]

## Refusals and edge cases

- [x] CHK034 Are at least 18 refusal cases required (L1 6, L2 3, L3 4, L4 5), each with its typed error and no partial
  mesh? [Measurability, Spec §SC-R04F04-005; contracts §Refusals]
- [x] CHK035 Are clamping, wrapping and fallback excluded, and the difference from the older clamped `sides` stated?
  [Clarity, Spec §Replay "Response to invalid input"]
- [x] CHK036 Is the behaviour for overflow in L1 stated? It was silent. Fixed (F7, F25): the result is not scanned and
  `Mesh.validate` reports it. [Coverage, Spec §Edge Cases L1; contracts/l1-frame-placement.md §Behaviour]
- [x] CHK037 Are impossible states listed, those refused apart from those excluded by construction? [Completeness, Spec
  §Input schema]

## Memory and performance

- [x] CHK038 Is the budget rule true for every lift? "Before anything is built" did not hold for L3, which groups ticks
  first, nor for L1, which takes no budget. Fixed (F25). [Consistency, Spec §Nonfunctional guardrails; Plan §Memory
  budget]
- [x] CHK039 Are the costs and the working memory of each lift bounded? The cost of L2 left out the edge sort and the
  tubes. Fixed (F25). [Performance, Spec §Nonfunctional guardrails; data-model.md §Internal working state]
- [x] CHK040 Are times measured and printed but never asserted, and frame time left to the device campaign?
  [Performance, Plan §Performance Goals; Spec §Device-only items]

## Stills

- [x] CHK041 Is the camera fixed in the spec (yaw −0.6, pitch 0.35, distance 3.0 × the bounds radius, 60°)? With the
  shared framing three of five correct stills would miss the 4-pixel limit. Fixed (F2). [Measurability, Spec
  §SC-R04F04-008; research G8]
- [x] CHK042 Do the checks compare each still with the CPU mask of the front-facing triangles (drawn ≥ 0.95, stray ≤
  0.02), not only its centre? Fixed (F2). [Measurability, Spec §SC-R04F04-008; Plan §Stills]
- [x] CHK043 Are the parts and colours of the five stills fixed, so that a shaded face counts as lit and the composed
  joint is described as it will look? Fixed (F22). [Clarity, Plan §Stills]
- [x] CHK044 Can the copy check compare a file with itself? A second export holds the committed PNGs, so a run that
  wrote nothing would pass. Fixed (F21): the folder is deleted first, and the log must say "over 5 stills".
  [Measurability, Plan §Simulator route 3 … 5, §Evidence 32]
- [x] CHK045 Is the place of the PNGs the same in spec and plan? Fixed (F2, F14, O3). [Consistency, Spec
  §SC-R04F04-008, §Exit gates; Plan §Open points O3]

## Coordination, documentation and scope

- [x] CHK046 Is the pending bead lift named as ruled (`Mesh.beads(at:shapes:)` with `BeadShape`), and is
  `SpokeLayout.point` referenced without being built? Fixed (F12). [Dependency, Spec §Pending round-three lifts; Plan
  §Two writers]
- [x] CHK047 Can `audit-names` pass while the audit names a pending lift? The checker refuses a backticked name missing
  from the baseline. Fixed (F16). [Consistency, Plan §Two writers 5, §Evidence 34]
- [x] CHK048 Is the order between this gate's lift window and the two round-three gates fixed? Fixed (F26, O6).
  [Dependency, Plan §Two writers 2 … 4]
- [x] CHK049 Does the documented-API row look at the new type? Scanning VisualCoreScenes skips types it declares. Fixed
  (F17). [Measurability, Plan §Evidence 18]
- [x] CHK050 Are the documents to update named (audit, VisualCore README, testing document, feature map, repository
  README), and range, exactness and cost required in every `///` comment? [Completeness, Spec §FR-R04F04-010, -012]
- [x] CHK051 Are originality, licensing, privacy, no advertising, paid content, GLSL portability and accessibility
  covered, the last two as not applicable with a reason? Fixed (F24). [Coverage, Spec §Nonfunctional guardrails, §Edge
  Cases]

## Testing, evidence and open points

- [x] CHK052 Is each success criterion tied to a named run-check, 50 in all (45 before analyze),
  with relative paths only? Fixed (F27): the quickstart's result names and its missing iOS 26.5 command match the plan.
  [Measurability, Plan §Evidence; quickstart.md]
- [x] CHK053 Is a run of 0 tests or an unread digest excluded as a pass? Fixed (F19, F20): one named suite per file, no
  filter on free test functions, and the tick quotes the test count and the model's last line. [Evidence, Plan
  §Evidence]
- [x] CHK054 Are the runtimes the same in spec and plan (iOS 27.2 and one iOS 26.5 package run, no app test)? The exit
  gates asked for the whole package on both simulators. Fixed (F13, O2). [Consistency, Spec §Exit gates; Plan
  §Simulator matrix]
- [x] CHK055 Are all evidence types named, device samples deferred to after ImplementationLock-100, and a ticked box
  ruled out as evidence? Fixed (F24). [Evidence, Spec §Exit gates]
- [x] CHK056 Is every amendment A1 … A8 in the spec, and every open point O1 … O6 closed with its ruling? Fixed (F1 …
  F9, F26). [Consistency, Plan §Spec amendments, §Open points]

## Notes

- F1 collapsed loop (A1); F2 camera and mask (A2); F3 capsule loop (A3); F4 direction range (A4); F5 widths in a rest
  (A5); F6 L3 digest (A6); F7 identity frame (A7); F8 proposed files (A8); F9 `PolytopeEdge` order (O4); F10 coincident
  end points; F11 loft limits; F12 bead name; F13 runtimes (O2); F14 PNG folder in the exit gates (O3); F15 audit
  probe; F16 pending names; F17 documented API; F18 pin proof; F19 filter of row 6; F20 tick rule; F21 stills folder;
  F22 still parts; F23 three layouts; F24 guardrails and evidence types; F25 budget and cost wording; F26 rulings
  recorded; F27 quickstart.
- A ticked item is not evidence; the exit gates and run-checks are.
- Evaluated by the lead on 2026-12-26 under the owner's standing delegation: 56 of 56 items pass after F1 … F27. The
  refusals beyond A1 … A8 are accepted (CHK014 coincident end points, CHK022 loop length). The `--audit` option, the
  `MeshScreenHit` mention and the equal simulator digests are proven at implement, not here.
