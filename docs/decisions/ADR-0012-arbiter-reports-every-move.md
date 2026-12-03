# ADR-0012 — The gesture arbiter reports every move of an active continuous gesture

**Date:** 2026-12-03 · **Status:** accepted (gate `R03-G01-06`, research D1 amendment 2 of
[specs/r03-g01-06-touch-and-spatial-interaction/research.md](../../specs/r03-g01-06-touch-and-spatial-interaction/research.md),
decided by the lead under the owner's standing delegation)

This ADR records a fix to a shared piece of VisualCore. It is not evidence that any experience is complete.

## Context

`GestureArbiter` (feature R02-F26, `Packages/VisualCore/Sources/VisualCoreScenes/GestureArbiter.swift`) gives each
touch to one owning recognizer. Its contract says that a continuous owner (drag, pinch, rotate) emits `began`,
`changed` and `ended`. The arbiter compared each recognizer's state before and after an event and emitted an
outcome only when the owner's state changed.

A drag or pinch recognizer stays in `changed` from its second move on. The comparison therefore reported only the
first move after `began`. Every later move was dropped until `ended`, which carries the final values.

R03-G01-06 found the defect. The Harmonic Helix dial drag shows a pending turn while the finger moves, and its host
transcripts showed the preview stuck one step behind the finger. Camera drags through `CameraGestureMap` had the same
fault: the orbit froze after the second move and jumped at release. Every existing arbiter test used at most two
moves after `began`, so none caught it.

## Decision

1. **Every move is reported.** When a `moved` pointer event leaves the active owner in `changed`, the arbiter emits
   `changed` with the recognizer's current values (drag `[x, y, dx, dy]`, pinch `[scale]`, rotate `[angle]`). This
   holds even when the state was already `changed`.
2. **Ticks do not repeat outcomes.** `tick(now:)` and other events that are not moves still emit only on a state
   change. A tick never repeats a `changed`.
3. **No API change.** The public surface is unchanged (`scripts/check_public_api.py` passes against the baseline).
   Only the outcome stream gains the `changed` outcomes the contract already promised.
4. **Failing test first.** Three tests in `GestureArbiterTests` cover the fix:
   - `arbiterReportsEveryMoveOfAnActiveDrag`;
   - `arbiterReportsEveryMoveOfAnActivePinch`;
   - `arbiterTickDoesNotRepeatChanged`.
   The first two failed before the fix (run-check `R03-G01-06.arbiter-red`, exit 1) and pass after it.

## Consequences

- Consumers receive more `changed` outcomes. Every consumer applies outcomes as cumulative values (translation from
  touch-down, scale from the pinch start): `CameraGestureMap` keeps the previous value per gesture and applies only
  the change. A repeated outcome therefore moves nothing twice, and the end state of every gesture is unchanged.
- The whole VisualCore host suite was rerun (run-check `R03-G01-06.visualcore-host`). The arbiter users of
  ExperiencesCreative ran their gesture tests on the iOS 27.2 simulator (run-check
  `R03-G01-06.creative-gestures-27`). The ProjectM reference regression runs in two chunks at the gate, as rule 13
  of CLAUDE.md requires for every VisualCore change.
- Rejected alternative: a workaround inside Harmonic Helix that would synthesize `changed` outcomes from raw pointer
  events. It would duplicate the recognizers' arithmetic, which the R03-G01-06 spec rejects as a duplicate, and it
  would leave every other consumer with the frozen camera.
