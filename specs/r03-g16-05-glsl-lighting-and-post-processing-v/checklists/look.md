# Requirements Quality Checklist: R03-G16-05 — Color Vaults lighting and post-processing

**Purpose**: unit tests for English for the requirements of R03-G16-05, modelled on R03-G09-05's look.md. It covers
the lamp lift and its CPU-twin-only adoption by Polar Waveglass, pools and the tube sweep, part codes and uniforms,
GLSL ES 3.00 portability, glow and flash safety, tiers, the look digest, parity, stills, the R03-G10-05 dependency,
CI group d, accessibility, the product guardrails, the evidence types and the plan's open points.
**Created**: 2026-12-26
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead's delegate evaluated these items
on 2026-12-26 under the owner's standing delegation. Where an item failed, the specification, plan or research was
corrected first, and the item names the correction (F1 … F17, listed under Notes).

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record (evidence types: exact command exit, independent replay proof, final render still with SHA-256,
source hash, simulator result bundle, and signed device samples only after ImplementationLock-100).

## Lamp lift and Polar Waveglass adoption

- [x] CHK001 Are the lifted term, its operation order, its two new files and the API delta (+1 declaration line,
  6,513 → 6,514) specified, with the reason for the lift (33 inline sites in six games)? [Spec §Clarifications Q4,
  Q6, §FR-015; Plan §Summary; contracts/lamp.md; research D0]
- [x] CHK002 Is the bit-for-bit claim of the CPU-twin adoption justified (same operations in the same order, no
  floating-point contraction in Swift) and tied to a test (`LitLampTests.matchesTheFormula`, `==` per channel)?
  [Plan §Numeric stability; research D10; contracts/lamp.md §Tests]
- [x] CHK003 Is the reason that Polar Waveglass's GLSL keeps its own lines stated with the evidence it protects (the
  19 expanded-shader pins of R03-G09-09, manifest lines 343 … 363, rule 10)? [Spec Q6; research D10]
- [x] CHK004 Are the ten pin-hold checks named with argv and expected result, and does `pw-no-lamp-copy`'s pattern
  match all seven sites (each written `albedo * lit + SIMD3<Double>(repeating:`, read in source)? [Plan §Polar
  Waveglass adoption path, §Run-checks 14 … 23]
- [x] CHK005 Do `pw-stills-27` and `pw-stills-26` compare exactly the five lit stills, given that the same `pw-sim`
  run also selects `PolarWaveglassGoldenFrameTests`, which write `golden-<key>.png` into the same folder and make
  `compare_stills.py` without `--ids` exit 2 on unequal file names? Fixed (F1): both argvs name
  `--ids pw-001 pw-021 pw-041 pw-061 pw-081`, and the plan states why. [Plan §Run-checks 19, 20, §Simulator matrix]
- [x] CHK006 Is `pw-revert` complete: does it also restore the manifest that `manifest-pw-write` refreshed before a
  later check (`pw-shader-pins`) can fail? Fixed (F2): the revert restores `Packages/ExperiencesRound03/PolarWaveglass`
  and `docs/apps/polar-waveglass` from `efdc13929` (no history rewrite) and its diff check covers both; research D10
  states that the lift itself stays. [Plan §Conditional checks; research D10]
- [x] CHK007 Is the lift's documentation complete, including the VisualCoreRendering README's include section, which
  documents `vc/lighting.glsl` and its siblings? Fixed (F16): the plan's structure, ownership and order of work name
  `Packages/VisualCoreRendering/README.md` beside the VisualCore README. [Plan §Project Structure, §Order of work 7]
- [x] CHK008 Is it stated which games do not adopt (Color Alchemy Spires, Gradient Locksmith, Bessel Fountain, Phase
  Prism, Standing Wave Garden) and why (sealed stills and pins, rule 10)? [Spec Q6; Plan §Summary; research D0]

## Hue-normalised pools and the tube sweep

- [x] CHK009 Is the pool unambiguous: (h ÷ Y(h)) · poolLevel · poolGlow · w(q), w the shared `RadialGradient` with
  poolRadius and poolFalloff, integer room hues only, with bounds (0.224 … 0.336 unsolved before the 0.25 cap,
  0.56 … 0.84 solved, ≤ 0.96 with glass)? [Spec §FR-003, Q7, §Input schema; research D5]
- [x] CHK010 Is the effect of the shared fit on a solved pool centre stated correctly, given that h ÷ Y(h) reaches
  2.36 per channel and a channel can exceed 1 while luminance stays below 1? Fixed (F9): the plan now says the fit
  never turns a pool white but mixes an over-range channel towards its grey at equal luminance (hue angle kept,
  some chroma lost at the centre), identically in twin and GPU. [Plan §Numeric stability]
- [x] CHK011 Is the rejection of raw-hue pools quantified (spread 1.722285 > 1.6) and the per-hue gain table
  rejected with a reason? [Spec Q7; research D5]
- [x] CHK012 Is the tube sweep defined: step hue_parent + δ · s, s = uv.y with caps re-marked to exactly 0 and 1,
  constant colour for δ = 0, step ≤ 22 below two turns, a linear RGB blend rejected? [Spec §FR-005, Q8, §Edge Cases;
  Plan §Numeric stability; research D4]
- [x] CHK013 Is "the tube ends at the child's hue" measurable, given that `HueWheel.linear(step:)` at a step of 12 or
  more is not bit-equal to the wrapped step? Fixed (F8): US3 AC1 and SC-003 require the integer step
  (hue_p + δ) mod 12 to equal the child's record hue exactly and the colour to match `linear(wrapping:)` within
  1e-9 per linear channel. [Spec US3 AC1, §SC-003]
- [x] CHK014 Is the pulse driven only by the integer beat (frame index modulo 60 … 720), held at 0 under Reduce
  Motion, with its trough and crest stated against the glow threshold? [Spec §FR-005, §Model predictions; research D4]

## Part codes and uniforms

- [x] CHK015 Are the code runs of every coded part given with exact vertex counts per detail row, and do the largest
  codes (vault 11, gate 12, lights 10, targets 5) stay below the scale 16? [Spec Q1; research D1; Plan §Numeric
  stability]
- [x] CHK016 Is the shading class of a part whose codes cannot be built defined so that it never glows falsely? Code 0
  everywhere would read target 0's `holds` or chamber 0's solved pool for every vertex. Fixed (F11): the uncoded
  part's kind count (`u_counts`) is written as 0, so every vertex takes the non-emitting case (floorDark, tube at core
  0 capped at 0.25, beaconDim of hue 0; a gate reads tile 0, non-emitting), and `useSnapshotForTesting` asserts
  luminance ≤ 0.25. [Spec §Edge Cases; Plan §Swift ↔ GLSL boundary]
- [x] CHK017 Are the state uniforms derived from the snapshot's records and judgement only, with the filter arc taken
  on the CPU by `HueStep.isOnArc`, and is a turn a uniform change, not a mesh rebuild? [Spec Q2, §FR-007; research D2]
- [x] CHK018 Is the budget of at most 44 uniform vectors measurable, with a counting rule and a test? Fixed (F3): the
  spec defines the count (active uniforms of `ShaderProgram.uniforms`, array size times matrix columns, without the
  vertex-only `u_mvp`), and `ColorVaultsLookParityTests` asserts ≤ 44 per program on both runtimes
  (`PROBE uniform-vectors`). [Spec §Nonfunctional guardrails "Portability"; Plan §Technical Context, §Run-checks 33]
- [x] CHK019 Are the uniform arrays bounded by the rules maxima (12 rooms, 11 tubes, 11 targets, 12 tiles) and padded
  by the shared `UniformArrayPadding.padded`? [Spec §Limits; data-model.md §VaultStateUniforms]

## GLSL ES 3.00 portability on ANGLE

- [x] CHK020 Are the language level (GLSL ES 3.00 through the shared include expansion), the extension limit (R03-F02),
  highp twin comparison and the rule that game GLSL defines only `cv_` functions (`cv-no-vc-copy`) stated? [Spec
  §Nonfunctional guardrails; Plan §Technical Context, §Swift ↔ GLSL boundary, §Run-checks 32]
- [x] CHK021 Is the `ShaderBundleTests` include-list edit specified (one line `vc/lamp.glsl`, lead-owned) with the
  reason (the bundled set is compared with the list; every include compiles alone and twice together, so the guard
  `VC_LAMP_GLSL` is required)? [Spec §Proposed files; Plan §Project Structure; contracts/lamp.md]
- [x] CHK022 Are compile and draw failures specified (flat fallback with `fallbackReason`, an unknown program class
  refused by name through `#error`)? [Spec §Edge Cases, §FR-012; Plan §Swift ↔ GLSL boundary]

## Safe glow and flash limits

- [x] CHK023 Is every glow threshold consistent: soft start 0.55 · (1 − 0.5) = 0.275 above the largest cap 0.25,
  glowing classes reaching 0.55 at stated conditions, intensity ≤ 1.5 and not scaled by any variety? [Spec §FR-006,
  §FR-010, §SC-004, §Model predictions; research D7]
- [x] CHK024 Is the flash rule quantified (≤ 3 flashes per 8 × 8 region in any 60-frame window, change ≥ 0.1, darker
  state < 0.8, shared `FlashCounter`, one beat period of 240 frames at 128 × 128) and Reduce Flashing defined (half
  intensity plus the shared flash-limit pass)? [Spec US4 AC2, AC3, §SC-006; research D7]
- [x] CHK025 Is the tier-3 glow-band requirement measurable? "The band is unchanged" conflicted with research D7's
  "changes by < 0.005". Fixed (F14): SC-005 states "changes by less than 0.005". [Spec §SC-005; research D7]
- [x] CHK026 Are the glow band (+0.02 over 4 px outside the emitters) and the dark backdrop (< 5 % beyond 16 px)
  stated with their populations (5 of 5 tier-0 target stills)? [Spec US4 AC1, §SC-005, §FR-008]

## Tiers and FrameTimeGovernor

- [x] CHK027 Is the tier table complete (film share, pulse, rhythm, glow per tier), with tier 3 free of glow, pulse
  and film, the fields equal on every tier named, and the tier → scene detail row link stated? [Spec §FR-011, US5
  AC1, §Input schema; data-model.md §State transitions]
- [x] CHK028 Is the tier source the shared `FrameTimeGovernor` unchanged, with its budget assumption (16.7 ms) and the
  `qualityTiers` declaration carried to R03-G16-06 … 10 (research D14)? [Spec US5 AC2, §Assumptions; research D14]

## Look digest under the RECORD rule

- [x] CHK029 Is the canonical encoding complete (header "cv-look 1", constants in order, per-tier field order,
  backdrops in palette order, the shared glow fields or "none"), so the digest can be reproduced? [Spec §Input schema
  "Canonical encoding"; research D9]
- [x] CHK030 Is the RECORD rule defined where the run-checks use it (pin literal "RECORD", two exit-0 runs on one
  tree with equal `PROBE cv-look-digest`, the pin suite failing while "RECORD", a reset after any change to the
  table)? Fixed (F6): plan §Project Structure now states the rule. [Plan §Project Structure, §Run-checks 26 … 28]
- [x] CHK031 Is digest equality on 3 platforms tied to named checks (`host-look-pin`, `sim-27`, `sim-26`)? [Spec
  §SC-007; Plan §Run-checks]
- [x] CHK032 Are the refusal order, the reason code `r3-g16.look` and at least 10 tested invalid looks (13 planned)
  specified, each naming its field? [Spec §FR-013, §SC-007; research D9]
- [x] CHK033 Is an out-of-range variety value in a curriculum entry handled consistently? FR-013 says it is refused,
  while data-model's `init(entry:)` silently gives `.neutral`. Fixed (F13): a spec edge case states that the drawing
  uses the neutral variety and the throwing initialiser names the refusal; none occurs in the stored curriculum (the
  variety sweep test). [Spec §Edge Cases, §FR-013; data-model.md §VaultVariety]

## Parity within 2/255

- [x] CHK034 Is the parity population consistent? SC-001 named 12 classes and "the backdrop", while plan and
  quickstart count 17 grids. Fixed (F7): SC-001 and the plan state 12 surface cases plus the backdrop in each of the
  5 palettes (17 grids) on 2 of 2 runtimes. [Spec §SC-001, §FR-009; Plan §Technical Context]
- [x] CHK035 Are the twin's precision (Double against highp float), the zero-vector cells and the shared zero guards
  stated? [Plan §Numeric stability; Spec §Edge Cases]

## Stills on sim-27.2 and sim-26.5

- [x] CHK036 Are the still levels, settings, tier, beat, size, palettes, folder, `SHA256SUMS` and the cross-runtime
  bound of 2/255 specified, with runtimes chosen as `sim-27.2` and `sim-26.5`? [Spec Q5, US5 AC3, §SC-008; research
  D8]
- [x] CHK037 Is the lit-still suite selected alone for the write runs, because the flat still suite writes the same
  `cv-0X1.png` names, and are R03-G16-04's flat stills proven unchanged (`g1604-stills-unchanged`)? [Plan §Simulator
  matrix, §Run-checks 35, 36, 39; research D8; quickstart 6]
- [x] CHK038 Can the simulator test process resolve the write switch? A relative folder does not resolve outside the
  repository. Fixed (F5): the plan states that `TEST_RUNNER_VC_WRITE_STILLS` holds the folder's absolute path,
  exported in the shell for that run only, never in an argv (the R03-G16-04 practice). [Plan §Simulator matrix]
- [x] CHK039 Is the way the `SHA256SUMS` step is wrapped defined: `shasum -a 256` of the five names inside each folder,
  by hand (a redirection cannot be a run-check argv), verified by `stills-compare-sums`, whose script fails when a
  listed digest differs? [Plan §Order of work 5, §Run-checks 37, 38; quickstart 6]
- [x] CHK040 Is it stated whether a stored still is the final render or a pre-glow draw? SC-002 measures before the
  glow. Fixed (F4): FR-014 and the plan state that the stored still is the final render (backdrop, parts, tier-0
  glow) and that SC-002 is measured on a second, pre-glow draw of the same frame. [Spec §FR-014; Plan §Simulator
  matrix]

## R03-G10-05 dependency and CI group d

- [x] CHK041 Is the read-only use of `LitProgramTable.swift` and `vc/glassfilm.glsl` specified, with blob hashes
  recorded (`fe047d1a…`, `4f70b7c9…`, equal to the index today), the baseline check `r1005-pieces`, its re-read
  `r1005-pieces-r2` and the rule for a change made by R03-G10-05 (adopted at install, named in the tick)? [Spec Q9;
  research D13; Plan §Run-checks 2]
- [x] CHK042 Is CI group d's timing bounded: baseline 396.3 s, new test time ≤ 30 s (predicted 5 … 12 s), the mirror
  alone after install, a warning at 432 … 459 s, group e above 459 s (never b or c), the ci.yml window after
  R03-G17-04? [Spec Q10, §Nonfunctional guardrails; Plan §CI group d timing plan; research D11]

## Accessibility of colour states

- [x] CHK043 Does every state differ by more than hue (brightness, tile height, pointer shape, glow, glyph marks), and
  are Reduce Motion (beat 0, frames byte-equal) and Reduce Flashing stated? [Spec §Accessibility, US4 AC3, §SC-006;
  Plan §Pre-mortem]
- [x] CHK044 Is the warning red separated from wheel hues 0 and 11 by something other than colour? The red lies close
  to hue 0 and both are capped at 0.25. Fixed (F12): §Accessibility states that red appears only on a dark target's
  star or a clash bar, never on a hue glyph, and §Impossible states adds "the warn class on a hue target's glyph".
  [Spec §Accessibility, §Impossible states; R03-G16-04 `beaconOutline`]
- [x] CHK045 Is red ruled out for a blocked gate, with the counterexample that motivates it (cv-081 blocks gates 2, 5
  and 8 at its solution)? [Spec Q3, §Counterexamples 1, §Edge Cases]

## No ads, privacy, licensing, paid content, originality

- [x] CHK046 Are no advertising, no network or tracking, original code-only visuals (no asset, texture, font or
  third-party shader) and the premium tier through the shared purchase controller (untouched here) stated? [Spec
  §Canonical overrides, §Originality and licensing, §Paid content; Plan §Constitution Check VIII, X, XII]

## Evidence types

- [x] CHK047 Are all evidence types named: exact command exit, independent replay proof, final render still,
  source hash, simulator result bundle, and signed device samples only after ImplementationLock-100? Fixed (F4, F17):
  the final-render wording and the replay check close the two missing parts. [Spec §Exit gates; Plan §Simulator
  matrix]
- [x] CHK048 Is the spec's replay evidence ("the five still witnesses replayed to their target stills' digests")
  assigned to a test? Fixed (F17): `ColorVaultsLitStillTests` replays each witness through `ColorVaultsReplay`,
  asserts the stored target is reached and that the still's PNG digest equals the stored-target still's
  (`PROBE replay-still`). [Spec §Replay; Plan §Simulator matrix, §Run-checks 35]
- [x] CHK049 Are device-only items (frame time, thermal behaviour, memory, look on D1 → D2 → D3) deferred behind
  `guard-device`, with D3 never updated from iPadOS 26.5 and no simulator figure called a device measurement?
  [Spec §Canonical overrides, §SC-008; Plan §Technical Context; quickstart]

## The plan's open points

- [x] CHK050 Are the probe-tuned values bounded? Research D3 allowed caps to be tuned, which contradicts the caps that
  FR-003, FR-004 and FR-006 require. Fixed (F10): caps and the glow threshold are never tuned; tuned fields stay
  inside their §Input schema ranges. [Research D3; Spec §FR-003, §FR-004, §FR-006]
- [x] CHK051 Is every open point closed with an owner: probe-tuned values (CHK050, plan §Implementation decisions),
  the class of uncoded parts (CHK016), the `SHA256SUMS` wrapping (CHK039) and the `qualityTiers` declaration
  (research D14, for tasks)? [Plan §Implementation decisions; research D3, D14]
- [x] CHK052 Do plan and research cite only documents that exist? Both cited a `CHANGES.md` that is not in the spec
  directory. Fixed (F15): those references now name research D0 and D10 and the spec's clarify Q6. [Plan header,
  §Summary; research D0, D10]

## Notes

- 52 items: 34 passed as written, 18 passed after fixes F1 … F17 (CHK047 rests on F4 and F17).
- F1 `pw-stills` `--ids`; F2 `pw-revert` restores the manifest; F3 uniform-vector counting rule and test; F4 final
  render stills; F5 absolute write-switch path; F6 RECORD rule; F7 17 parity grids; F8 tube end-hue tolerance; F9
  fit wording for solved pools; F10 caps never tuned; F11 uncoded parts non-emitting; F12 warning red never on a hue
  glyph; F13 out-of-range entry variety; F14 tier-3 band < 0.005; F15 dangling `CHANGES.md`; F16 VisualCoreRendering
  README; F17 replay-still test.
- `/speckit-implement` reads these markers; it does not change them.
