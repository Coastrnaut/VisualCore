# Requirements Quality Checklist: R03-G19-05 — Pendulum Timeglass lighting and post-processing

**Purpose**: unit tests for English for the requirements of R03-G19-05, modelled on R03-G16-05's look.md. It covers
the classes and colours, colour-free cues, luminance caps, glow and flash safety, Reduce Motion, GPU and CPU parity,
the reversible transition and the `TickBlend` lift, fail-closed drawing, budgets, determinism and pins, shared lifts,
stills, naming, licensing, privacy and the plan's open points.
**Created**: 2026-12-26
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The items were drafted unchecked; the
lead evaluated them at the checklist step. Where a draft check failed, the text was corrected first and the item names
the correction (F1 … F19, listed under Notes).

A checked box is never evidence of a property. Each property is proven by its command in quickstart.md and its
run-check record; simulator results are never device evidence.

## Requirement completeness

- [x] CHK001 Does every part kind of the scene (ground, frame, window, dial, marks, pendulum, echoes, cursor, verdict)
  have a class, a program and an uncoded behaviour, so no part is left to the implementer? [Spec §FR-002, §Classes;
  contracts/shaders.md §Programs]
- [x] CHK002 Are the inputs of a frame listed completely (records, level, look, palette, variety, present, beat,
  Reduce Motion, Reduce Flashing), with no clock among them? [Spec §FR-006, §FR-007; contracts/look.md §Guarantees]
- [x] CHK003 Is the side of an echo defined for every τ, not only at rest? Fixed (F1): the sand weight clamp(τ − t, 0,
  1) is in clarification 5, FR-004 and §Classes, and the resting present takes the glass tint. [Spec §Clarifications;
  Plan A1]
- [x] CHK004 Is it defined where the travelling pulse runs? Fixed (F2): its amplitude is pulseAmplitude · sand weight,
  so the future does not pulse. [Spec §FR-004, §Classes; Plan A2]
- [x] CHK005 Is the film's thickness defined over the bob? Fixed (F5): by height, 240, 360 and 480 nm at y 0.40, 0.62
  and 0.84, clamped, with a host check. [Spec §Classes, §SC-009; Plan A5]

## Class and colour clarity

- [x] CHK006 Is each class a formula with named numbers rather than an adjective, and does each number appear once in
  the look table or the constants line? [Spec §Classes, §Input schema; data-model.md §TimeglassLook values]
- [x] CHK007 Are echo and bob colours tied to the pendulum's palette stop, with the stop's order fixed and the unknown
  palette defined (nocturne)? [Spec §Input schema; contracts/look.md `TimeglassPalette`]
- [x] CHK008 Is "dark disc ringed by light" true for all four badges? Fixed (F10): only for the circle; on the
  triangle, square and diamond the disc (radius 0.24) lies between lit corners. [Spec §Clarifications Q4; quickstart
  7]
- [x] CHK009 Are the rings described where the scene draws them? Fixed (F10): around the three glowing echoes of the
  synced tick, not on the badges. [quickstart 7; PendulumTimeglassSceneCompiler.swift]
- [x] CHK010 Is the contact frame's place right? Fixed (F9): the bobs meet at its x, in front of it; the frame stands
  among the echoes. [Spec §Edge Cases, §Clarifications Q6, §Counterexamples; quickstart 8]
- [x] CHK011 Is the held stack of pt-001 described as compiled? Fixed (F14): a sphere at tick 0, then ten boxes. [Spec
  §Edge Cases; quickstart 7]

## Colour-free cues

- [x] CHK012 Is there a cue without hue for every state: held (box, tall sector), locked (cube), on mark (level), slot
  in use (gain and pointer), synced (rings), contact (frame shape)? [Spec §Limits (Accessibility)]
- [x] CHK013 Are past and future distinguishable without hue, given that both share one weight curve? Fixed (F10):
  past echoes stand on the viewer's side of the cursor rail, future ones behind it; the tint comes second. [Spec
  §FR-004, §Limits (Accessibility)]
- [x] CHK014 Is red reserved for the contact verdict, and is the case after synchronisation (pt-049, tick 8) excluded
  by a record prefix instead of a position? [Spec §FR-005, §SC-008; contracts/look.md `verdict`]
- [x] CHK015 Is the fading worded as the cap allows? Fixed (F16): "never brighter with distance", because the cap 0.25
  hides the first ticks' weights for many colours. [Spec §Product meaning, §FR-004]

## Luminance caps

- [x] CHK016 Are all caps given as numbers (0.25; bed 0.07; shadow 0.02) with their order against each other and the
  glow threshold? [Spec §Classes, §SC-005]
- [x] CHK017 Is the exemption of the shadows from "above the backdrop" explicit? [Spec §SC-002, M5]
- [x] CHK018 Can the class order be measured at the size named, and can it fail? Fixed (F7): it is measured at 512 ×
  512 px, and an ordered class skipped in every scene that holds it fails. [Spec §SC-002; Plan §Run-checks 28]
- [x] CHK019 Is the glowing range 0.55 … 0.96 stated for rest only, with the lower values at half presence stated
  separately? [Spec §SC-005, §Model predictions]

## Glow and flash safety

- [x] CHK020 Is the glow band's threshold reachable at the size named? Fixed (F7): at 256 px the estimated gain is
  0.0063 … 0.0168, below 0.02; the requirement now names 512 px (estimated 0.0218 … 0.0373). Open until GL measures
  pt-081. [Spec §SC-005; research D10]
- [x] CHK021 Is it stated that a miss raises the measuring size, never lowers the threshold or tunes a look number?
  [research D10; Plan §Implementation decisions]
- [x] CHK022 Is the soft start above every capped class (0.275 against 0.25), so only the three emitting classes glow?
  [Spec §Input schema; data-model.md]
- [x] CHK023 Does the flash criterion name a scene in which something can flash? Fixed (F15): pt-033's target, ticks 2
  and 3, with the largest region change printed and at least 0.1. [Spec §SC-006; research D7]
- [x] CHK024 Is the flash limit a number with its window and region (3 per 60 frames, 8 × 8), and is its source named?
  [Spec §SC-006]

## Reduced motion and photosensitivity

- [x] CHK025 Is Reduce Motion defined for all three motions: transition (cut), pulse and breath (beat 0)? [Spec
  §FR-006, §FR-007; contracts/look.md]
- [x] CHK026 Is a fast sequence of cuts covered, since a cut has no transition to slow it? Fixed (F15): carried
  forward to R03-G19-06 as at least 10 frames between two cuts. [Spec §Assumptions; Plan §Implementation decisions]
- [x] CHK027 Is Reduce Flashing defined by its effect (half intensity, limiter pass) and tested, also at tier 3, where
  there is no glow? [Spec §FR-007, §SC-006]
- [x] CHK028 Are system accessibility audits left to the device campaign? [Plan §Constitution Check VII; CLAUDE.md
  rule 7]

## GPU and CPU parity

- [x] CHK029 Do the 20 parity grids add up (15 surface classes and 5 backdrops), each with size and tolerance? [Spec
  §SC-001; Plan §Run-checks 26]
- [x] CHK030 Is vertex deformation compared separately, in pixels, over a stated set of τ? [Spec §FR-008, §SC-001]
- [x] CHK031 Can `pt-no-lamp-copy` pass with the formulas as specified? Fixed (F11): the brass sum matched the
  forbidden pattern; it now goes through the shared lamp with specular 0, same values. [Spec §Classes; Plan
  §Run-checks 21]
- [x] CHK032 Are the zero normal and the smallest luminance (0.239) covered on both sides by the same guard? [Plan
  §Numeric stability; research D5]

## Reversible motion and TickBlend

- [x] CHK033 Is reversibility a bit equality with its counts (64,030 pairs, 0 mismatches) and is the rejected form's
  failure recorded? [Spec §SC-004; research D1]
- [x] CHK034 Does the rod keep its radius at both ends of a step under the formula as written? Fixed (F4): with the
  clamped weight ring vertices were at 0.0179 … 0.0342; without the clamp every vertex keeps its undeformed distance
  (0.03 on the side rings) within 3e-16. A host check is specified.
  [Spec §Clarifications 2, §FR-006, §SC-004; contracts/shaders.md]
- [x] CHK035 Does one form hold everywhere for the direction of a step? Fixed (F19): `TimeglassPresent` no longer
  lists a direction, as `TickBlend` keeps none. And are both ends of a step defined to use the resting snapshot of
  that tick? [Plan §Architecture and data flow; contracts/tick-blend.md]
- [x] CHK036 Is the camera required to stay fixed during a step, with a test and an action if it does not? Bounds are
  constant on the model copy for all 100 levels. [research D4; Plan §Host tests]
- [x] CHK037 Is it explained why pt-058 is checked at N = 18 when its own pace gives 17? [Spec §Edge Cases, M7]

## Fail-closed drawing

- [x] CHK038 Is each failure mapped to one path and one reason? [Plan §Swift ↔ GLSL boundary; Spec §FR-011]
- [x] CHK039 Is the uncoded case right for parts without a count uniform? Fixed (F13): L = −1 for the dial, coded flag
  0 for the pendulum. [Spec §Edge Cases; contracts/shaders.md]
- [x] CHK040 Is the refusal order fixed, so that "the first failure named" is testable? [research D8; Spec §SC-007]

## Uniform and precision budgets

- [x] CHK041 Do spec, plan and contract give the same uniform counts? Fixed (F6): at most 19 of 32 (dial 19, echoes
  18, pendulum 16, marks 15, verdict 14, machinery and cursor 10, backdrop 5). [Spec §Nonfunctional guardrails]
- [x] CHK042 Is `highp` required in both stages, with the band rule's margin (0.26 of a tick) stated? [Plan §Numeric
  stability]
- [x] CHK043 Are memory (about 57 MB) and "no buffer change per transition frame" stated, and is GPU time left to
  devices? [Plan §Memory budget; Spec §SC-008]

## Determinism and pins

- [x] CHK044 Does the encoding contract give the predicted digest? Fixed (F16): the lines already end in a line feed
  and are concatenated; a second separator would change the digest. [contracts/look.md `encoded()`; Plan §RECORD rule]
- [x] CHK045 Is a digest that differs from the model a finding to explain, never a value to pin? [Plan §RECORD rule]
- [x] CHK046 Are all checks with the fixed base commit re-based together? Fixed (F12): rows 1, 19, 20 and 31. [Plan
  §Order of work]
- [x] CHK047 Are the platforms of this gate the same in every requirement? Fixed (F3): host and iOS 27.2 here; every
  iOS 26.5 result at X-R03-G19. [Spec §FR-008, §FR-010, §FR-011, §SC-001, §SC-004, §SC-007, §SC-008; Plan O3]

## Shared lifts and adoption

- [x] CHK048 Is the lift limited to `TickBlend`, with its API delta (8 lines) and the copy search that found no other
  user? [Spec §Clarifications Q1; research D0]
- [x] CHK049 Is `LitShading.levelled` (R03-G17-05) named, with a rule for the landing order and a check? Fixed (F12)
  and settled at analyze: that lift lands first, rows 21 and 44 check it, an inline form needs a recorded amendment.
  [Spec §FR-012; Plan §Behaviour with the neighbouring lifts]
- [x] CHK050 Is it stated what happens to row 24 when another gate edits the rendering sources in between? Fixed
  (F12): it is re-based on that commit. [Plan §Run-checks 24]

## Stills and evidence

- [x] CHK051 Does any still show what lies ahead of the cursor? Fixed (F8): the five stored ones rest on their horizon
  and hold no future echo; pt-058 and pt-093 must be measured for it. [Spec §SC-002, §SC-008; quickstart 8]
- [x] CHK052 Does row 27 compare the flat stills with stored evidence? Fixed (F17): `PendulumTimeglassStillTests` only
  prints digests; the five must equal the stored `SHA256SUMS`. [Plan §Run-checks 27]
- [x] CHK053 Can one suite overwrite another's PNGs? Fixed (F17): both suites use the same switch and file names; the
  switch is unset for rows 26 and 27 and row 28 runs alone. [Plan §Simulator route]
- [x] CHK054 Is the stored still defined as the final render with glow, apart from the measuring draws? Fixed (F3).
  [Spec §FR-011; research D10]

## Naming, licensing, originality, privacy and no advertising

- [x] CHK055 Is every type prefixed for its game, and is no type named after a denied ProjectM word?
  [contracts/look.md; Plan §Constitution Check II]
- [x] CHK056 Is all visual content code of this repository, with no asset, tracking symbol, advertising or network
  use? [Spec §Limits (Originality; Paid content); Plan §Constitution Check VIII, X, XII]

## Open points

- [x] CHK057 Does each open point have a ruling or an owner and a moment (O1 stall route, O2 lift order, O5 deforming
  stage, O6 CI group)? [Plan §Open points]
- [x] CHK058 Are the results that only GL can give (parity, 0.5 px, glow band, flashes, leaks) marked as unproven
  until implement? [checklists/requirements.md; Spec §Model predictions]

## Notes

- 58 items: 31 drafted as adequate as written, 27 after fixes; all evaluated (below).
- F1 sand weight (A1); F2 pulse side (A2); F3 iOS 26.5 at X-R03-G19 (A3), final render named; F4 rod gain without
  clamp (A4); F5 film by height (A5); F6 uniform counts (O4); F7 measuring size 512 px; F8 future echoes; F9 contact
  frame's place; F10 badges and rings; F11 brass through the shared lamp; F12 `levelled` and re-basing; F13 uncoded
  dial and pendulum; F14 pt-001's stack; F15 flash scene and cut rate; F16 fading words and encoding; F17 flat stills;
  F18 requirements.md numbers; F19 no stored direction.
- Open results at implement: CHK020 (GL value of pt-081), CHK057 (O1, O5, O6), CHK058. CHK049's order was ruled at
  analyze (2026-12-26).
- Evaluated by the lead on 2026-12-26 under the owner's standing delegation: 58 of 58 items pass as requirements after
  F1 … F19. Accepted: F4 (the rod's width gain without the clamp; the ruled check of radius 0.03 decides), F7 (class
  order and glow band measured on unstored 512-pixel draws), F15 (R03-G19-06 keeps at least 10 frames between two cuts
  under Reduce Motion). CHK020, CHK057 and CHK058 state their open results plainly: they are settled by measurement at
  implement, not by text.
- Cross-gate note: R03-G21-04 forwarded Pendulum Timeglass's two bead loops in `PendulumTimeglassSceneCompiler.swift`
  (`0579eafa2`, five digests unchanged). Rows 1, 19, 20 and 31 take that commit as their base.
