# Simulator tests held: Developer Tools access is off on the Mac (2026-12-22)

**Status: `BLOCKED_OWNER_ACTION`** (recorded 2026-12-22 during R03-G10-01). Re-enabling it needs the Mac's
administrator password, so the agent does not do it (CLAUDE.md rule 6). Host tests, documents, ledger and Spec Kit
steps go on. Every simulator test waits, which includes the second chunk of the reference regression.

## What was observed

- The last simulator test check that passed finished at 19:35 UTC (`R03-G09-10.app-ui-adopters-linked`). Every simulator
  test since then fails without running a single test. That is seven attempts, on both runtimes and in two packages:
  `R03-G10-01.core-27`, `math-27`, `core-26`, `math-26` and `math-27-2`. The last of them ran on a simulator that had
  been booted beforehand and that launches apps normally.
- In every failed run, xcodebuild reports `The test runner timed out while preparing to run tests.` after about 340 s.
- The `testmanagerd.log` in the result bundle's diagnostics shows the cause. One second after the test process starts,
  `Requesting authorization for pid …` gets the reply `result:error`.
- `DevToolsSecurity -status` prints `Developer mode is currently disabled.` The user account is already a member of the
  `_developer` group.
- Disk space (455 GB free), the simulator services and the new code are not the cause. The VisualCore package, which
  has no new test code apart from 8 `IntervalModesTests`, fails in exactly the same way. All 65 new tests and those 8
  pass on the host.

## Owner step (BLOCKED_OWNER_ACTION)

1. In Terminal on the Mac, run `sudo DevToolsSecurity -enable` and enter the administrator password. Alternatively,
   open Xcode and accept its "Enable Developer Mode" prompt the next time a test runs there.
2. Check: `DevToolsSecurity -status` prints `Developer mode is currently enabled.`

## After the owner step

The agent checks `DevToolsSecurity -status` before each simulator run. Once it reports enabled, the agent reruns the
held checks under new names (`core-27-2`, `math-27-3`, `core-26-2`, `math-26-2`, `reference-2`) and ticks the tasks
that wait on them. The failed attempts stay in the evidence, as every failed attempt does.
