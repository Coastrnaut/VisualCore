# Requirements Quality Checklist: R03-G09-10 — Polar Waveglass packaging and implementation lock readiness

**Purpose**: unit tests for the requirements of R03-G09-10, modelled on R03-G08-10's packaging.md. Covers
completeness, UX clarity, accessibility, GLSL 3 portability, pseudorandom determinism, memory, performance, licensing,
originality, paid content, privacy, no-ads, reuse, and testing and evidence (the archived checklist prompt's list).

**Created**: 2026-12-22
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-22 under the owner's standing delegation. Where an item failed, the specification was corrected first, and
the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record; each item names the evidence type its requirement demands.

## Completeness

- [x] CHK001 Are the contract's five elements (target integration, automation-only build, manifests, artifact hashing,
  no fabricated device success) each covered by a story and a requirement? [Completeness, Spec US1–US5;
  FR-R03G0910-001 … 012] Evidence: `run-check` exits of the app, host, package and device-row steps.
- [x] CHK002 Is every new file named with its owner, the lifts D1 … D5 and the adopting files of Phase Prism and the
  eight earlier games included? [Completeness, Spec "New files" (corrected); plan "Project Structure", "Agent
  split"] Evidence: source hash (package manifests), API baseline diff.
- [x] CHK003 Is every edited file named, `Packages/ExperiencesRound03/Package.swift` (`VisualCoreExperienceHost`, iOS
  only), the app model test and the real-catalog registrations list included? [Completeness, Spec "New files" edits;
  Clarifications Q5; Assumptions] Evidence: `run-check` of the `Package.swift` build.
- [x] CHK004 Does the spec define the candidate's lifecycle (candidate now, integrated at X-R03-G09, never both)?
  [Completeness, Spec FR-R03G0910-003; Impossible states; Counterexample 1] Evidence: simulator xcresult of the app
  unit test.
- [x] CHK005 Are all fields of the registration entry specified, with the summary's 300-character limit and the
  catalog build filling the empty catalog fields? [Completeness, Spec FR-R03G0910-006] Evidence: exact exit of
  `build_catalog.py --check` and CatalogSearchTests.
- [x] CHK006 Are the scenario set's members and count stated so that the X gate's content audit is met (9 + 2 + 80 +
  50 = 141)? [Completeness, Spec FR-R03G0910-005; SC-R03G0910-002; Limits] Evidence: independent replay proof.
- [x] CHK007 Are the six open device tasks named and each mapped to a row PW-D1 … PW-D8? [Completeness, Spec
  Assumptions; Clarifications Q4; FR-R03G0910-009] Evidence: exact exit of the device-row check.
- [x] CHK008 Is the schema-1 snapshot example specified (fresh `PolarProgress`, restoring to the fresh preparation's
  digest, registered as `schemaOneMigrationExample()`) so the X follow-through cannot fail on schema 2 > 1?
  [Completeness, Spec FR-R03G0910-003; Clarifications Q3] Evidence: host test exit; simulator xcresult of AppModelTests.

## Clarity

- [x] CHK009 Is "XcodeGen target integration" given one reading (link three products, register a candidate; no
  target, bundle identifier or scheme)? [Clarity, Spec Canonical overrides; FR-R03G0910-001] Evidence: app build exit.
- [x] CHK010 Is "automation-only signed build" given one reading, with signing left to the owner as
  BLOCKED_OWNER_ACTION? [Clarity, Spec Canonical overrides] Evidence: none on simulator; later signed device samples.
- [x] CHK011 Are the package manifest's inputs and its three difference kinds defined exactly (six target folders, the
  scenario manifest, the curriculum digest, the 19 names of the `pins` table)? [Clarity, Spec FR-R03G0910-007, 008;
  Clarifications Q4] Evidence: source hash; exact exit of `check_package_manifest.py`.
- [x] CHK012 Is GLSL 3 portability addressed (no new or changed shader; the 19 pinned expanded sources, two vertex
  stages and 17 fragment programs, hashed; a pin mismatch failing the package check)? [GLSL 3 portability, Spec
  Guardrails; Canonical overrides "Identity"] Evidence: source hash; golden-frame pin test exit.
- [x] CHK013 Is pseudorandom determinism stated measurably (no random source or clock; every scenario from seed 0
  replayed twice to the same digests; every timing in engine steps)? [Determinism, Spec Guardrails; SC-R03G0910-002;
  Replay strategy; Clarifications Q2] Evidence: independent replay proof.
- [x] CHK014 Are the labels of earlier lifts unambiguous (R03-G09-09's lifts R1, R2 told apart from research.md's
  sections R1, R2; the D labels told apart from the device labels D1 … D3)? [Clarity, Spec Prior completions
  (corrected); FR-R03G0910-012] Evidence: none (text).
- [x] CHK015 Is the open-ended Failure analog's end stated exactly per reachable level (pair choice, alternation count,
  accepted commit with no outcome, `r03-g09.budgetExhausted`)? [Clarity, Spec Clarifications Q2; Edge Cases "A failed
  Check"] Evidence: independent replay proof; D2 check exit.

## Consistency

- [x] CHK016 Is the candidate path the same as R03-G01-10's … R03-G08-10's, so the X gate's runner needs no change?
  [Consistency, Spec Canonical overrides; US2] Evidence: exact exit of `verify_experiences.py` dry run.
- [x] CHK017 Do the device scenarios and the manifest scenarios (141) stay distinct and consistent (every scenario a
  row names exists in the manifest)? [Consistency, Spec US4 scenario 1; SC-R03G0910-005] Evidence: device-row check
  exit.
- [x] CHK018 Is the input schema the same as the core's declared controls (14 controls; `polar.petals`,
  `polar.amplitude`, `polar.twist` each lens 0 … 3, direction −1 … 1)? [Consistency, Spec Input schema;
  Assumptions] Evidence: manifest test exit.
- [x] CHK019 Are the refusal reasons and their order the core's own (`levelEnded`, `staleTick`, `unknownControl`,
  `badDirection`, `fixedDial`, `budgetExhausted`, `nothingToUndo`, `nothingToRedo`, the session's `r03-g09.` codes)?
  [Consistency, Spec Input schema; Clarifications facts] Evidence: independent replay proof (`rejection`).
- [x] CHK020 Does the app model test's synthetic candidate stay unregistered once Polar Waveglass is a real candidate
  (moved to `r03-g10.standing-wave-garden`)? [Consistency, Spec Edge Cases; Clarifications Q5; "New files" edits]
  Evidence: simulator xcresult of AppModelTests.

## Reuse (owner ruling 2026-12-03)

- [x] CHK021 Does FR-R03G0910-012 admit the lifts that cannot live in a package (D4 `CandidateRegistrationChecks`,
  D5 `PuzzlePanelUI` need `@testable import VisualCoreApp` and XCUITest), as app-test-target helpers shared by all
  nine games, with the reason? [Reuse, Spec FR-R03G0910-012 (corrected); Assumptions (corrected)] Evidence: app unit
  and UI chunk exits.
- [x] CHK022 Is D1 named (`ScenarioScript.failOpenOnFirstUnsolvedPair`) with Phase Prism's scenario manifest
  byte-identical after its adoption, and the seven other games named as non-adopters with the reason?
  [Reuse, Spec Clarifications Q1 (corrected); Edge Cases (corrected)] Evidence: `git diff --exit-code` after
  regeneration.
- [x] CHK023 Is Phase Prism's adoption of D2 and D3 stated with its test names and issue texts unchanged? [Reuse, Spec
  Clarifications Q1 (corrected); FR-R03G0910-012 (corrected)] Evidence: host test exit, test listing.
- [x] CHK024 Is the eight earlier games' adoption of D4 and D5 stated with their test methods, names and counts
  unchanged, and is it measurable? [Reuse, Spec FR-R03G0910-012 (corrected); SC-R03G0910-006 (corrected)] Evidence:
  `xcodebuild_app.py` test listing; app unit and UI chunk exits.
- [x] CHK025 Is the eight earlier games' unchanged output stated measurably (0 bytes differ in their scenario
  manifests; same probes; package manifests differing only in adopted sources)? [Reuse, Spec SC-R03G0910-006]
  Evidence: regeneration diff; source hash.
- [x] CHK026 Is what stays per game (moves, injections, drawings, views, words, entry point, press plans, the pair
  choice and code of the Failure analog) stated, so the lifts have a boundary? [Reuse, Spec Clarifications Q1
  (corrected); Key Entities (corrected)] Evidence: none (text).
- [x] CHK027 Is the API-baseline duty scoped to package declarations (D1 … D3), with `///` docs on every new shared
  declaration? [Reuse, Spec FR-R03G0910-012 (corrected)] Evidence: exact exit of the API baseline and documented-API
  checks.
- [x] CHK028 Is the analog's use of the lifts consistent with the rejected alternatives (D1, never
  `failOnFirstUnsolvedPair` or `spendAndFail`, which need `level-failed`)? [Reuse, Spec Clarifications Q2; Edge
  Cases] Evidence: independent replay proof.

## UX and accessibility

- [x] CHK029 Are the panel's controls listed (lens and dial picker, step buttons, budget, the shared tail) and
  required to be reachable by touch alone, labelled and text-scalable, never a segmented picker? [UX, Spec UI
  behavior] Evidence: simulator xcresult of the UI test; final render screenshot.
- [x] CHK030 Is the refusal of an invalid action described for the user (text and cue shown, no success cue)? [UX,
  Spec Response to an invalid action] Evidence: presenter test exit.
- [x] CHK031 Is the spoken summary's content specified (level, lenses and dials, gates, shards, crests, moves,
  outcome)? [Accessibility, Spec FR-R03G0910-004; US1 scenario 1] Evidence: simulator xcresult.
- [x] CHK032 Is VoiceOver, Dynamic Type and Differentiate Without Color on devices covered by rows, the manual one
  non-gating? [Accessibility, Spec Clarifications Q4 PW-D4, PW-D5, PW-D8] Evidence: later signed device samples.

## Licensing, originality, paid content, privacy, no ads

- [x] CHK033 Is originality required for every added file (no third-party code, font, image, sound or data)?
  [Licensing, Originality, Spec Guardrails] Evidence: source hash.
- [x] CHK034 Is premium access decided only by the shared entitlement gate at USD 1.99, with no store code in the
  experience? [Paid content, Spec Money override; FR-R03G0910-011; Clarifications Q3] Evidence: simulator xcresult of
  the lock tests.
- [x] CHK035 Are network use, ads, tracking and tracking symbol names excluded explicitly? [Privacy, No-ads, Spec
  Guardrails; Money override] Evidence: app-build dependency and tracking audit exit.
- [x] CHK036 Is the candidate's absence from builds without candidates stated measurably (available count
  unchanged)? [Paid content, Spec US1 scenario 3; SC-R03G0910-001; Counterexample 1] Evidence: simulator xcresult.

## Memory and performance

- [x] CHK037 Is a memory bound stated (12 cycles, growth under 2 MiB; isolated footprint within 16 MB; save within
  65,536 bytes) with zero live GL objects after teardown and memory warning? [Memory, Spec FR-R03G0910-004;
  SC-R03G0910-003; Guardrails] Evidence: simulator xcresult on both runtimes.
- [x] CHK038 Is the fallback path specified (lit drawing → geometry drawing, digest unchanged, no probes) with a test
  that forces it? [Performance, Spec Edge Cases; Clarifications Q4] Evidence: presenter test exit.
- [x] CHK039 Is shader compilation placed in preparation, not the first interactive frame? [Performance, Spec
  Guardrails (E-01)] Evidence: presenter test exit.
- [x] CHK040 Are hardware frame-time and thermal claims deferred to device rows rather than asserted from the
  simulator, the largest scene (pw-095) named? [Performance, Spec FR-R03G0910-009; Clarifications Q4; Limits]
  Evidence: later signed device samples.

## Testing and evidence

- [x] CHK041 Does every SC name a count or a pass/fail outcome a command can produce? [Testing, Spec SC-R03G0910-001 …
  008] Evidence: `run-check` exits.
- [x] CHK042 Are the evidence types listed (command exit, independent replay, renderer screenshot, source hash,
  simulator result bundle, signed device samples later)? [Evidence, Spec Guardrails; Code-only art acceptance]
  Evidence: none (text).
- [x] CHK043 Is a false green from a Markdown checkbox ruled out (ticks need reproduced proof)? [Evidence, Spec Exit
  gates; this file's ownership note] Evidence: none (text).
- [x] CHK044 Are the exit gates listed as run-check attestations, the API baseline, the `Package.swift` build and the
  eight D4 and D5 adopters' app tests included, with the X gate and device gates excluded? [Evidence, Spec Exit gates
  (corrected); SC-R03G0910-008] Evidence: `run-check` records.

## Notes

- Evaluated 2026-12-22 by the lead under the owner's delegation. Corrections before ticking:
  - FR-R03G0910-012 required lifts "into the shared packages or scripts", but D4 `CandidateRegistrationChecks` and D5
    `PuzzlePanelUI` live in the app's unit and UI test targets (they need `@testable import VisualCoreApp` and
    XCUITest); it now admits one app-test-target helper shared by all nine games, names the adoptions (Phase Prism
    D1 … D3, all eight D4 and D5) and scopes the API baseline to D1 … D3 (CHK021, CHK024, CHK027). Assumptions now
    record D2 … D5 as found by the copy check and give the reason D4, D5 are not in a package (CHK021).
  - Clarifications Q1 named the Failure-analog lift only as "lifted into `ScenarioScript`"; it now names D1
    `failOpenOnFirstUnsolvedPair`, its "left open" input, Phase Prism's byte-identical manifest, the seven
    non-adopters, and D2 … D5 with their adopters (CHK022, CHK023, CHK026). The Failure edge case names D1.
  - SC-R03G0910-006 now requires the eight games' app candidate and UI tests on D4 and D5 to keep their names and
    counts and pass (CHK024); the exit gates name those adopters' app tests (CHK044).
  - Key Entities "Shared presenter pieces" and "New files" "shared" named the lifts conditionally; they now name D1 …
    D5 with their modules or targets and the adopting files (CHK002, CHK026).
  - Prior completions now tell R03-G09-09's lifts R1, R2 from research.md's sections R1, R2, and Clarifications Q1
    says the lift labels D1 … D5 are research.md R2's, not the devices D1, D2, D3 (CHK014).
- `/speckit-implement` reads this file's state; it does not change the markers.
