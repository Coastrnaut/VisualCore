# Implement log: R03-G04-04

## Implementation amendments (2026-12-04, `/speckit-implement`)

- **I1** (T-002): SwiftPM refuses a target without sources, so the Package.swift edit is built and committed together
  with the first installed sources of each new target, not on its own.
