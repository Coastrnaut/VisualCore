# Quickstart: R03-G18-06 — Wavefront Weaver interaction

A validation guide. Contracts: [contracts/](contracts/interaction.md). The attested argvs are in [plan.md](plan.md)
§Run-checks. No result is recorded here yet; the implementation adds measured values.

Placeholders: `<scratch>` the session's scratch folder, `<export>` this gate's export in it, `<clone>` the session's
clone of the working tree, `<base>` the commit the gate starts from.

Before every build or test: `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing. Each test
command is its own call, never with a trailing `&`.

## Host

```bash
swift test --package-path Packages/VisualCore --filter DrawnStatePacerTests
swift test --package-path Packages/VisualCore --filter CarrySessionTests
swift test --package-path Packages/ExperiencesRound03 --filter ColorAlchemySpires
swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverReachTests
swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverInteractionTests
swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverHighlightTwinTests
swift test --package-path Packages/ExperiencesRound03 \
  --filter 'WavefrontWeaverLookTests|WavefrontWeaverSceneTests|WavefrontWeaverPinSetTests'
```

What must hold:

| Suite | Criterion |
|---|---|
| `DrawnStatePacerTests` | 600 frames: gaps ≥ 10, ≤ 6 changes in 60 frames, last wanted state drawn (SC-006) |
| `CarrySessionTests` | the cases of contracts/shared.md |
| Spires suites | every test; digest `3fdf6019…341ffc` |
| `WavefrontWeaverReachTests` | every source of the 515 states touchable at 390 × 844; straight and turned drags right on three views; 64 of 64 points on ww-001, ww-061, ww-081 (SC-002) |
| `WavefrontWeaverInteractionTests` | 41 transcripts (research D9): 22 of SC-001, 6 camera (SC-004), 13 refusals (SC-005); 100 solutions by keys, 415 steps and 100 checks, 8 intents three ways, elements of 100 starts (SC-003) |
| `WavefrontWeaverHighlightTwinTests` | bit-equal at 0; mean rise per role ≥ 0.05, hue within 15°, grey roles ≤ 0.10 saturation (SC-007, host part) |
| look, scene and pin suites | the digests of R03-G18-04 and R03-G18-05 unchanged |

Time plan for the new Wavefront Weaver tests (estimates, 30 s together): interaction 13 s, reach 10 s, picking 4 s, twin
3 s. Read the suites' own times from the first run.

Pinning: `pinnedInteractionDigest` starts as "RECORD". Two runs must print the same `PROBE ww-interaction-digest`; the
lead writes it; the third run asserts it. The digest covers actions, not meshes, so it holds in every build type. Mesh
and scene digests are compared in debug builds only.

## Simulator (iOS 27.2, one pass)

After the commit of sources and tests:

```bash
mkdir -p <export>
git archive HEAD | tar -x -C <export>
mkdir -p <export>/External/projectm-ios/Build
cp -c -R External/projectm-ios/Build/ANGLEFrameworks <export>/External/projectm-ios/Build/
python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 \
  --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing
python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 \
  --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing \
  WavefrontWeaverExperienceTests/WavefrontWeaverLookParityTests \
  WavefrontWeaverExperienceTests/WavefrontWeaverLitSafetyTests --result-name r03g1806-sim-27-lit-x
mkdir -p <export>/docs/apps/wavefront-weaver/stills-input/ios27
export TEST_RUNNER_VC_WRITE_STILLS=<export>/docs/apps/wavefront-weaver/stills-input/ios27
python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 \
  --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing \
  WavefrontWeaverSceneTests/WavefrontWeaverInteractionTests \
  WavefrontWeaverExperienceTests/WavefrontWeaverInputTests \
  WavefrontWeaverExperienceTests/WavefrontWeaverHighlightParityTests \
  ColorAlchemySpiresExperienceTests/ColorAlchemySpiresInputTests --result-name r03g1806-sim-27-x
unset TEST_RUNNER_VC_WRITE_STILLS
```

The export lies outside the repository, because simulator tests block in `open()` when they start under the documents
folder. The switch must be an absolute path and stays in the shell, never in an attested argv. Clear it afterwards. The
first test run (row 44) needs it unset; the Spires suite of the second one writes its own `cas-…` stills into the same
folder of the export, and those are not copied. (Corrected at tasks, 2026-12-27.)

What must hold:
- the parity and safety suites of R03-G18-05 pass on the edited shaders and drawing (22 tests), and Spires' three input
  tests pass on the adopted and repaired session;
- the interaction digest equals the host's;
- touches, keys and elements reach the controller; beat, Reduce Motion and Reduce Flashing reach the drawing on the next
  frame, also while a state waits;
- a fallback started before or after an orbit draws with the controller's camera; with none set it draws the R03-G18-04
  picture;
- the rendered scrub between the start of ww-058 and its step +x: 240 frames at 128 × 128, at most 3 flashes in any 60
  frames by `FlashCounter`, with both Reduce settings on and off;
- highlight within 2/255 of its twin; no pixel outside the selected part changes before the glow; uniform vectors 15 and
  28 predicted, at most 32;
- the five lit frames with nothing selected and no camera set have the digests in
  `docs/apps/wavefront-weaver/stills-lit/ios27/SHA256SUMS`;
- nine stills: `ww-001`, `ww-061`, `ww-081`, each `-selection`, `-pending`, `-mark`, with the parts that SC-008 names.

Then copy exactly these nine files into the repository, write their `SHA256SUMS` with `shasum -a 256`, and run rows 28
to 30.

## By hand, in the simulator or later on a device

1. ww-021: drag the source left; the shells answer before the finger lifts; lift; one step is spent.
2. Drag it left three cells: still one step. Drag and come back: nothing. Drag, press ⌘Z, then lift: only the undo.
3. ww-026: drag the ball, then the ring.
4. ww-081: orbit from empty space, pinch, double tap; the first view returns.
5. Play ww-001 with the keys only: Tab, comma or full stop, Space.

## Carried forward

- X-R03-G18: the same three Wavefront Weaver classes on iOS 26.5 and the nine stills within 2/255 of iOS 27.
- Device campaign after ImplementationLock-100: latency, feel, VoiceOver, hardware keyboard.
