# Data model: R03-G11-01 — Sinewave Sculptor

## SinewaveSculptorLevel (stored, schema 1)

| Field | Type | Validation (reason code `r3-g11.<code>`) |
|---|---|---|
| version | Int | 1 (`version`) |
| id | String | slug ≤ 32 (`id`) |
| harmonics | [Harmonic] | 1 … 6 (`harmonicCount`); each valid (`frequency`, `amplitude`, `phase`) |
| windows | [Box] | 1 … 8 (`windowCount`); each −512 ≤ lo ≤ hi ≤ 512 on both axes (`window`) |
| voids | [Box] | 0 … 8 (`voidCount`); same bounds (`void`) |
| budget | Int | 1 … 60 (`budget`) |
| certifiedImpossible | Bool | needs an adjustable dial (`impossibleFlag`) |
| (derived) reach | Int | Σ largest allowed amplitude ≤ 16 (`reach`) |
| (derived) settings | Int | product of the adjustable dials' list sizes ≤ 1,000,000 (`settings`) |

- **Harmonic:** `frequency` (−6 … 6, not 0, distinct across harmonics; else `frequency`), `amplitude` (start),
  `allowedAmplitudes` (sorted, distinct, ⊆ 0 … 8, containing the start and at least one value above 0; else
  `amplitude`), `phase` (start), `allowedPhases` (sorted, distinct, ⊆ 0 … 23, containing the start; else `phase`).
  A dial is adjustable when its allowed list has more than one entry.
- **Box:** `xLo`, `xHi`, `yLo`, `yHi` (inclusive). A window or void becomes a `GridBox2` after validation.

14 reason codes: `version`, `id`, `harmonicCount`, `frequency`, `amplitude`, `phase`, `reach`, `windowCount`,
`window`, `voidCount`, `void`, `budget`, `impossibleFlag`, `settings`; and `encoding` for decode-only failures
(unreadable or non-canonical bytes).

## LoopSetting

`amplitudes: [Int]`, `phases: [Int]` (one each per harmonic; fixed dials at their start). Hashable; its canonical line
for digests is `a=<amplitudes joined by ,>;p=<phases joined by ,>`.

## LoopPoint

`x`, `y` (Int). Sample j of a setting: x = Σᵢ aᵢ · C[(fᵢ · j + pᵢ) mod 24], y = Σᵢ aᵢ · C[(fᵢ · j + pᵢ − 6) mod 24].

## LoopReadout

`harmonics` (per harmonic: frequency, amplitude, phase, silent = amplitude 0), `samples` ([LoopPoint], 24),
`windowSamples` ([Int]: the samples used by the first start in sample order that meets every window, empty when none
does), `windowsMet` (the most windows any start meets), `contacts` ([VoidContact]: every (void, edge) whose segment
meets the void, voids in stored order, edges in sample order). Edge j joins sample j and sample (j + 1) mod 24.

## LoopJudgement

`solved` · `missedWindow(window)` · `voidTouched(void, edge)` · `impossible`. The first failure in the order of spec
decision 8 (research S5).

## Play state

`setting`, `moves`, `tick`, `outcome` (`open`, `failedCommit(LoopJudgement)`, `solved`, `impossible`), and the
`SnapshotHistory` of (setting, moves). Transitions:

- dial step (open or after a failed commit): budget check, then the stepped setting, moves + 1, the outcome back to
  `open`; an amplitude step past its list's end is refused (`amplitudeStop`), a phase step wraps; a silent harmonic's
  phase may be turned (clarification 1);
- undo / redo: the snapshot, outcome `open`;
- restart: the start setting, moves 0, undoable (accepted even at the start);
- every accepted dial step and every restart clears the redo stack;
- commit: the judgement; solved and impossible end play (`levelEnded` afterwards).

## Dials and control ids

`LoopDial.amplitude(harmonic: i)` ↔ `harmonic<i>.amplitude`, `LoopDial.phase(harmonic: i)` ↔ `harmonic<i>.phase`;
order: harmonic 0's amplitude, harmonic 0's phase, harmonic 1's amplitude, … Ids are matched exactly in canonical form
(no sign, no leading zero).

## Constraints (prefix form)

Constraint 0: the windows in order. Constraint 1 + v: void v (complete settings only). `certifiedImpossible` is not a
constraint.
