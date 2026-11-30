# Data model: R02-G25-04

All entities are presentation only (`Core/Presentation/` or `Experience/`); none enters the kernel, the digest or the
snapshot payload (schema 1).

- `StarlightSurveyorsPickTarget` — fields: empty, star(index, mark), lens(index), ring(axis), pip(index), dial(segment).
  Rules: reverse painter's order (research R2); allowance 12 points; unusable input is empty.
- `StarlightSurveyorsStarMark` — fields: tray, edge, designated, bright, plain, anchor. Rules: which drawn mark of a
  star was picked; every mark inspects its star.
- `StarlightSurveyorsSweep` — fields: centre P (view points), last bearing (or none inside the dead zone), unwrapped
  swept angle. Rules: bearing atan2(−(y − P.y), x − P.x); changes folded into (−180°, 180°]; dead zone 24 points; steps
  = trunc(swept / 15°).
- `StarlightSurveyorsPinch` — fields: start distance d₀, decision (undecided, pinch, orbit). Rules: pinch when d / d₀
  leaves 0.8 … 1.25 before mean travel 16 and d₀ ≥ 10; steps = trunc(ln(d / d₀) / ln 1.25).
- `StarlightSurveyorsGestureController` — fields: state (idle, ringPress, turning, dialPress, pipPress, inspectPress,
  emptyPress, twoFingers, pinching, orbiting, cancelled), target, touch-down snapshot and orbit, start and last points,
  press time, sweep, pinch, the two finger ids and start midpoint, shown preview, last reason, last tap time and place.
  Rules: only event timestamps read; kernel sends only while playing; a second finger cancels a one-finger gesture; a
  third finger is ignored.
- `StarlightSurveyorsGestureAction` — fields: send(adapter control, values), preview([action]), clearPreview,
  grab(axis?), inspect(inspection?), orbit(orbit), resetView, explain(text). Rules: one `send` per single step;
  presentation actions applied through the adapter by the presenter.
- `StarlightSurveyorsViewOrbit` — fields: yaw, pitch. Rules: yaw ±60°, pitch −20° … +35°; camera keeps the authored fov
  and moves the eye back (≥ 5.60) so 543's box keeps ≥ 5 % margin at aspects 0.4 … 2.5; authored = 543's camera bit for
  bit.
- `StarlightSurveyorsPreview` — fields: actions (single steps requested), accepted count, pose, locks, report and
  actions left after the accepted steps, refusal (kernel error) or none. Rules: computed by `apply` on a copy of the
  play, stopping at the first refusal; never in the digest.
- `StarlightSurveyorsInspection` — fields: star(index), lens(index), gimbal(axis), checkpoint(index). Rules: words from
  the level's descriptions at the current pose and locks; follows later actions.
- Snapshot additions — fields: preview, grabbed ring (axis?), inspection, orbit. Rules: presentation only; every
  initialiser leaves none and the authored orbit; schema stays 1.
- Adapter additions — fields: previewed, grabbed, inspected, orbit. Rules: excluded from digest, payload and `==`;
  defaults at opening, `level.next`, reset, restore; an accepted action clears the preview.
- `StarlightSurveyorsRefusalEntry` (Experience, internal) — fields: code (bare `r02-g25.*`), level number. Rules: at
  most 64, oldest dropped; never leaves the device.

## State transitions of the controller (one finger)

- idle, on a touch-down on ring / dial / lock-or-unlock pip / inspect target / empty: ringPress / dialPress / pipPress /
  inspectPress / emptyPress; nothing sent.
- ringPress, on travel ≥ 16 while playing: turning; `grab(axis)`; sweep starts; preview at each change of steps.
- ringPress, on travel ≥ 16 outside playing: `explain(stageReason)` and nothing more for the gesture.
- emptyPress, dialPress, pipPress or inspectPress, on travel ≥ 16: `clearPreview` as needed and, once,
  `explain(emptyDragReason)` while playing or `explain(stageReason)` outside; nothing else.
- any press, on first move at or after 0.5 s, travel < 16: dial / pip: `preview`; inspect target and ring: nothing.
- turning, on ended: accepted steps' `send`s on the releasing snapshot, `clearPreview`, `grab(nil)`; a refusal
  `explain`s.
- tap (travel < 10, < 0.5 s), on ended: lock / unlock / dial steps while playing; `inspect` of any other target; a first
  empty tap: nothing (the inspection stays); a second empty tap within 0.35 s and 22 points: `resetView`.
- any, on second finger: `clearPreview`, `grab(nil)` as needed; twoFingers.
- twoFingers, on ratio leaves band before mean travel 16 (d₀ ≥ 10) / mean travel ≥ 16 or d₀ < 10: pinching (preview zoom
  steps) / orbiting (`orbit`).
- pinching / orbiting, on one of the two lifts: pinch: accepted `send`s while playing, `clearPreview`; then cancelled
  until every finger lifts.
- any, on cancelled phase: `clearPreview`, `grab(nil)` as needed; nothing sent.
