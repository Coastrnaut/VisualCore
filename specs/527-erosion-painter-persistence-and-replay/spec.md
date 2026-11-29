# Feature Specification: R02-G23-07 — Erosion Painter: persistence and replay

**Feature Branch**: `527-erosion-painter-persistence-and-replay` (spec directory only; work on `main`)

**Created**: 2026-11-28

**Status**: Draft

**Ledger gate**: R02-G23-07 (migration ledger, game feature of experience R02-G23) · ID namespace FR-R02G2307-###,
SC-R02G2307-###, T-R02G2307-###

**Input**: User description: the archived R02-G23-07 `/speckit-specify` prompt (round2.md), verbatim in the invocation:
"Atomic saves, deterministic fixed seeds, migration and reconcilable scores" for Erosion Painter, with the canonical
overrides of ADR-0009 and Auto-Creator.md sections 19 and 21.

Canonical overrides:
- **Feature directory and ids:** `specs/527-erosion-painter-persistence-and-replay`; FR-R02G2307-###,
  SC-R02G2307-###, T-R02G2307-###.
- **Packaging (ADR-0009):** experience R02-G23 (`r02-g23.erosion-painter`, free; a registered candidate since
  R02-G23-03) in `Packages/ExperiencesRound02/ErosionPainter`; saving to disk is the one app's shared saved-state
  store (one atomic state file per experience, unreadable files quarantined, newer schemas refused); this feature
  defines what Erosion Painter puts in it. No app target, bundle identifier, XcodeGen scheme or store listing.
- **Superseded parts of the source prompt:** price, "no IAP", the Round 2 lock, the per-round device campaign and its
  prior-round device prerequisites, the "content count 76" milestone figure (the 100 certified levels of R02-G23-02
  stand) and the paths `Apps/ErosionPainter` and `Packages/GameModules/ErosionPainterCore`; entitlement comes from
  the shared purchase controller (tier free). **Device-only items:** a save surviving a real app termination on hardware
  is a D1–D3 observation after ImplementationLock-100. **Owner-only items:** none.
- **Shared features used:** the saved-state store and migration chain of the experience contract (UA-F05), R02-F14
  (reversible history), R02-F23 (puzzle contract), R02-F24 progression, R02-F26 (accessibility and the shared feedback
  route), and R02-G23-01 … 06 in code.
- **Model:** feature 517 (Mycelium Architect's persistence and replay), adapted to raise, lower, spillway, rain and
  clear actions, the run of the erosion and the shown epoch, keeping its lesson that the saved frontier is restored as saved.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Progress is never lost or corrupted (Priority: P1) 🎯

A player who closes the app mid-level or after winning finds the same level, raised and lowered cells, spillways, clouds,
actions left, mode, stars and open levels when they return; a damaged or interrupted save never loses earlier progress
silently.

**Why this priority**: lost progress is the fastest way to lose a player.

**Independent Test**: any reachable state survives a save and restore exactly (equal digest); a damaged payload is
refused with a named reason and the earlier state stays.

**Acceptance Scenarios**:

1. **Given** a state with progress, a mode and a changed arrangement, **When** it is saved and restored, **Then** the
   restored state has the same digest, progress, mode, tutorial step and sound choice, and shows the epochs run.
2. **Given** a save from schema 1 or schema 2, **When** it is restored, **Then** it migrates without losing progress
   and the sound choice is off.
3. **Given** a payload that is not valid JSON of its schema, **When** it is restored, **Then** it is refused as damaged
   and the opening state is used.

### User Story 2 - Scores that can be checked (Priority: P1)

Every recorded result (least actions spent and stars) carries the winning actions that earned it; on restore each
result is replayed on its certified level and kept only if the replay wins within the recorded actions spent and the
stars match, so an edited save cannot claim scores it did not earn.

**Why this priority**: the source requires reconcilable scores.

**Independent Test**: honest saves restore every result; edited results (stars, actions spent, trace) are dropped and
counted.

**Acceptance Scenarios**:

1. **Given** a campaign win of a level with one undone placement, **When** the state is saved and restored, **Then** the
   result is kept, verified, with a trace that leaves the undone placement out.
2. **Given** a saved result whose stars were raised, **When** it is restored, **Then** it is dropped, the dropped count
   is 1, the other results are kept and the frontier is unchanged.

### User Story 3 - Watch a winning replay (Priority: P2)

A player can watch the best solution they found for any solved level replayed action by action — each raise,
lower, spillway, rain and clear, then the run of the erosion — and scrub the epochs at any step, without changing their
progress.

**Why this priority**: replay makes the saved scores visible and shows how each change steered the water into the
target canyon.

**Independent Test**: replay of a stored trace reproduces the same fingerprints action by action and ends won; play
actions other than stepping, stopping, showing an epoch and the sound setting are refused during replay.

**Acceptance Scenarios**:

1. **Given** a verified result for level k, **When** the player starts its replay and steps to the end, **Then** each
   step's play fingerprint equals the recorded one, the replay ends won and the progress is unchanged.
2. **Given** a replay in progress, **When** the player asks for a placement, **Then** it is refused with
   `r02-g23.replay` and announced as "Stop the replay first."
3. **Given** a level without a verified result, **When** the player starts a replay, **Then** it is refused with
   `r02-g23.no-replay`.

### Edge Cases

- **Interrupted write:** the shared store writes atomically, so either the earlier or the new state is read.
- **Damaged, edited or newer saves:** a damaged payload or a newer schema is refused with a named reason and the opening
  state is used; an edited result is dropped and counted while the rest is kept.
- **Old saves without traces (schema 1 or 2):** results are kept but marked unverified; they still open levels but
  cannot be replayed.
- **Undone actions:** a stored trace holds only the effective arrangement actions of the winning play in order, then the
  run, so replay never needs an undo; the actions spent still count undone actions, so they are at least the actions
  the trace spends.
- **A save taken during a replay:** it restores the replay only when its records are exactly the first actions of that
  level's verified trace; otherwise the payload is refused as damaged and the opening state is used.
- **A replay whose result was dropped on restore:** it returns to campaign at that level, or the frontier when that
  level is not open.
- **Practice wins:** practice records nothing, so reconciliation always replays with the campaign budget.
- **Presentation values** (the shown epoch, the cursor, the tool, previews, the inspected cell, the hint level, the view,
  the eased lights): not saved, so a restored state shows the epochs run and the defaults.
- **Restore work:** at most 100 results, each a replay of at most 64 actions on a certified level generated once per
  process (the first use of a level in a process runs its certifying solver, at most 20,000 arrangements judged; later
  restores in the process reuse it); no other search runs during a restore.
- **Deterministic seeds:** the opening level, the daily level and every certified level come from fixed seeds and dates,
  so the same save replays identically on every device.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R02G2307-001**: The experience state (level, records, progress with traces, mode, tutorial step, sound choice)
  MUST be a versioned snapshot (schema 3) that the shared store saves atomically, restoring to an identical digest.
- **FR-R02G2307-002**: Migration MUST bring schema 1 and schema 2 saves to schema 3 without losing progress; results
  without a trace are kept as unverified.
- **FR-R02G2307-003**: Each campaign or daily win MUST store the winning actions of the best result; on restore every
  result with a trace or marked verified MUST be replayed on its certified level and dropped unless it wins spending at
  most its recorded actions and its stars match the stars rule for those actions; the frontier is restored as saved and
  the number of dropped results MUST be reported.
- **FR-R02G2307-004**: A replay mode MUST play a stored trace action by action from a fresh level without changing
  progress, showing the epochs run after each step and allowing `erosion.show`, and refusing other play actions with a named reason.
- **FR-R02G2307-005**: All randomness MUST derive from fixed seeds or the given calendar date; no clock or random source
  is read by the state.
- **FR-R02G2307-006**: Invalid requests MUST be refused with stable reason codes (`r02-g23.no-replay`,
  `r02-g23.replay-end`, `r02-g23.replay` and the existing codes, `r02-g23.not-whole` among them for the new controls'
  values); existing tests pass apart from the
  named assertions this feature changes; new public names are documented; the reference regression passes.
- **FR-R02G2307-007**: The player's settings MUST persist: the sound choice (the game's only setting of its own) is part
  of the snapshot (not the digest), changed by a settings control and applied when the experience opens; migrated saves
  default it to off.
- **FR-R02G2307-008**: The replay controls (Replay for a level with a verified result, Step, Stop) and the replay
  position MUST appear in the control panel with accessibility labels, values and identifiers; replay refusals and the
  dropped-result count MUST be shown and announced in words through the shared feedback route.
- **FR-R02G2307-009**: The number of dropped results and the reason of a refused restore MUST be kept for diagnostics,
  and refused replay actions MUST be logged by reason code as the presenter logs other refusals.

### Key Entities

- **Result**: level, least actions spent (undone changes included), stars, the winning effective actions (trace:
  arrangement actions, then the run), verified or not.
- **Snapshot schema 3**: level, mode (campaign, practice, daily or replay with its level), progress (results with
  traces), records, sound choice, tutorial step.
- **Replay**: the level, the trace and the position in it (the trace actions applied).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2307-001**: 500 seeded reachable states round-trip through the snapshot with equal digests; the sound choice
  (on and off) survives the round trip and changes no digest.
- **SC-R02G2307-002**: Schema 1 and 2 payloads for 100 seeded states migrate and restore with progress kept and the
  sound choice off.
- **SC-R02G2307-003**: For 200 seeded saves, every honest result survives restore and every edited result (stars,
  actions spent below what the trace spends, a trace step, an illegal, failing, run-less or overlong trace) is dropped
  and counted; the frontier never changes.
- **SC-R02G2307-004**: Every stored trace of the 100 certified levels (won through the adapter with the certified
  actions and the run) replays to a win with the fingerprints of its witness file; replay never changes progress.
- **SC-R02G2307-005**: Existing tests pass apart from the named assertions this feature changes; each new test finishes
  under 10 s on the host (asserted locally only, never on CI); the reference regression passes 7 of 7.
- **SC-R02G2307-006**: Through the experience port on the iOS 27 simulator, a replay reproduces the fingerprints action
  by action and ends won, other actions are refused during replay, the dropped count is announced exactly once, and a
  restored sound choice is applied when the experience opens.
- **SC-R02G2307-007** {device}: after ImplementationLock-100, a save survives a real app termination on D1, D2 and D3.

## Assumptions

- The shared saved-state store (atomic write, quarantine of unreadable files, newer-schema refusal) is reused unchanged.
- Replay controls join the accessible panel of R02-G23-06, with labels and values; announcements of each replay step
  use the shared feedback route.
- Error handling: refusals carry stable reason codes and are shown and announced in words (R02-G23-06); a refused
  restore uses the opening state and is logged. Observability: the number of dropped results and the restore refusal
  reason are kept for diagnostics.
- The stored schema examples of earlier schemas for the app registry come with R02-G23-09.
- All texts original; no network, no accounts.

## Traceability

| Source deliverable | Requirement |
|---|---|
| Atomic saves | FR-R02G2307-001 (shared store) |
| Deterministic fixed seeds | FR-R02G2307-005 |
| Schema migration | FR-R02G2307-002 |
| Reconcilable scores | FR-R02G2307-003 |
| Replay | FR-R02G2307-004 |
| Settings | FR-R02G2307-007 |
| Error handling, no Stage One breakage | FR-R02G2307-006 |
| Accessibility | FR-R02G2307-008 |
| Observability | FR-R02G2307-009 |
| Deterministic tests | SC-R02G2307-001 … 004 |
| Nonfunctional (bounded restore work, timing, regression) | FR-R02G2307-006; SC-R02G2307-005 |

## Negative Requirements / Excluded scope

- No cloud sync, accounts, leaderboards or network; no purchases or ads; no new art, model or shader; no device run
  before ImplementationLock-100; no availability before X-R02-G23.
