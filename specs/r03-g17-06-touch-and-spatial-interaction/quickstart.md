# Quickstart: R03-G17-06 — Photon Orchard touch and spatial interaction

How to check the feature by hand once it is built. The attested commands are in [plan.md](plan.md) §Run-checks. No
result is listed yet: nothing was built when this was written (2026-12-27).

## Host

One command per call, never while another Swift or Xcode run is active.

```bash
swift test --package-path Packages/VisualCore \
  --filter 'PickableSlicesTests|TwistInputSettingsTests|MeshMergedOrFirstTests|TwistControlSessionTests'
swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsInteractionTests
swift test --package-path Packages/ExperiencesRound03 --filter undoDuringASweepSendsNoTurnOnRelease
swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardHighlightTwinTests
swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardInteractionTests
swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardPacingTests
```

The last one needs `DrawnStatePacer` from R03-G18-06.

| Expect | Criterion |
|---|---|
| 16 sweeps, 2 screen drags, 1 sweep after an orbit by π, 3 interrupted sweeps, 1 pinned drag and 9 refusals match the fixture file | SC-001, SC-005 |
| undo during a sweep sends no turn on release in Color Vaults and the eight repaired games (9 tests; corrected at analyze, 2026-12-27) | SC-006 |
| 64 of 64 lattice points on po-001, po-061 and po-081, and the three stacked points | SC-002 |
| 6 camera transcripts keep the limits; reset is exact; the fingerprint never changes | SC-003 |
| keyboard and accessibility give the actions of the 16 sweeps; elements on five levels | SC-004 |
| the interaction digest over all 38 transcripts is the same twice, then pinned | SC-006 |
| highlight rises, the ripe crystals of hue 2 … 6 pinned as exceptions, hue of the added light, strength 0 bit-equal | SC-007 (CPU part) |
| at most 6 drawn changes in any 60 frames; a change of level waits too | SC-008 (host part) |
| Color Vaults' digest `90414106…0c7a29` and Photon Orchard's look digest `a0113e2c…1b044b` unchanged | SC-006 |

## Simulator (iOS 27.2)

Package tests under the Documents folder can hang on file access, so the run uses an export elsewhere.

```bash
mkdir -p <export>
git archive HEAD | tar -x -C <export>
mkdir -p <export>/External/projectm-ios/Build
cp -c -R External/projectm-ios/Build/ANGLEFrameworks <export>/External/projectm-ios/Build/
# plan rows sim-build-27, then sim-27-lit with the stills switch unset
mkdir -p <export>/docs/apps/photon-orchard/stills-input/ios27
export TEST_RUNNER_VC_WRITE_STILLS=<export>/docs/apps/photon-orchard/stills-input/ios27
# plan rows sim-27 and sim-27-pacing
unset TEST_RUNNER_VC_WRITE_STILLS
```

Copy the nine PNGs into the repository before the export is refreshed, because a refresh deletes them.

| Expect | Criterion |
|---|---|
| the same digest and `PROBE` lines as on the host | SC-006 |
| after an orbit the bodies are drawn far to near from the new eye, with no part rebuilt | SC-003 |
| highlighted pixels within 2/255 of the twin, also through a prism body | SC-007 |
| at most 25 active uniform vectors in classes 10 … 13 | SC-007 |
| the five lit stills byte-identical with nothing selected | SC-007 |
| at most 3 flashes per region in 60 frames | SC-008 |

## Stills

| Id | Shows | State |
|---|---|---|
| `po-001-prism`, `po-041-prism`, `po-081-prism` | a selected prism (0, 0, 1) | start setting, gain 0.5 |
| `po-001-fruit`, `po-041-fruit`, `po-081-fruit` | fruit 0 selected | the same |
| `po-001-preview`, `po-041-preview`, `po-081-preview` | a pending +1 of that prism, with the prism selected | the preview setting |

All are drawn at tier 0 with the authored camera at 256 × 256, as the lit stills of R03-G17-05. Look at each: the
selected object must be found at once without reading colour, and `po-001-preview` must show the ripe fruit.

## Looking for faults

| Symptom | Look at |
|---|---|
| a tap beside a prism does nothing | is the ground in the pick list while the eye is above it? |
| a selected prism is painted over a nearer one | was only one body moved to class 11? |
| the turn goes the wrong way after an orbit | is the drawing given the controller's camera? |
| a still differs with nothing selected | did a program text of classes 0 … 8 change? |
| a sweep near the centre turns by left and right | intended when the finger goes down within 8 points |
| a prism turns on release after a key was pressed | does the command begin with `session.endForCommand()` (Ripple Clockwork: `flow.makeInert()`; Harmonic Helix: its own phase to `.inert`)? |
| a tap answers for a pointer that is not where it is drawn | does the input view get the drawn snapshot? |

## Later gates

iOS 26.5 and the still comparison (at most 2/255) run at X-R03-G17. Device checks (touch latency, finger reach,
VoiceOver by hand) are campaign rows and stay disabled until ImplementationLock-100.
