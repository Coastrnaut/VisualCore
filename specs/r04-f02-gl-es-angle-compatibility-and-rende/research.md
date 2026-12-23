# Research: R04-F02 — GL ES / ANGLE compatibility and renderer API audit (Round 4)

## 0. Read-only audit (2026-12-23; signatures verified in the source)

- **R03-F02 tools, reused:**
  - `Round3RendererAuditTests` (`@MainActor final class`, 610 lines). Its internal static helpers are callable from
    another test file in the same target: `draw`, `begin`, `resetState`, `withRetry`, `depthProbe`, `additiveProbe`,
    `halfFloatProbe`, `twoDrawBuffersProbe`, `familyKey`, `sha256`, `frame`, `pixel`, the `vertex`/`fragment`
    sources and `probeValue`.
  - Its family list and decoder are fixed to Round 3: `families`, `round3Families(catalog:)` with the `r03-` prefix.
- **Pin check:** `scripts/check_renderer_pins.py` takes `--pins`, `--audit` and `--root`. Its audit check counts
  `PROBE` lines per runtime against the constant `PROBES_PER_RUNTIME = 14` (Round 3's count).
- **Capability report:** `RenderCapabilities` has no stencil field. The stencil size is read per framebuffer with
  `vcglGetFramebufferAttachmentParameteriv(..., GL_FRAMEBUFFER_ATTACHMENT_STENCIL_SIZE, ...)`.
- **GL entry points loaded by `CVisualCoreGL`:**
  - `vcglRenderbufferStorage`, `vcglFramebufferRenderbuffer` and `vcglFramebufferTexture2D`;
  - `vcglStencilFunc`, `vcglStencilOp` and `vcglStencilMask`;
  - `vcglVertexAttribDivisor`, `vcglDrawArraysInstanced` and `vcglTexImage2D`;
  - the constants `GL_DEPTH24_STENCIL8`, `GL_DEPTH_STENCIL_ATTACHMENT` and `GL_DEPTH_COMPONENT24`.

  All of these are core OpenGL ES 3.0, so no extension is needed.
- **Pins on 2026-12-23:**

  | Pin | Value |
  |---|---|
  | `External/projectm-ios` | `d93edd1…` (unchanged) |
  | ANGLE | `29d1823…` (unchanged) |
  | Xcode | 27.3 (27C47); Round 3's record says 27.2 (27B52) |
  | iOS 27.2 runtime | 24B8117 |
  | iOS 26.5 runtime | 23F77 |
- **Round 4 families** (catalog `family`):

  | Family | Games |
  |---|---|
  | Crystal solids | 7 |
  | Temporal puzzles | 5 |
  | Shadow construction | 5 |
  | Chromatic logic | 3 |
  | Wave optics | 2 |
  | Wave mathematics | 1 |
  | Spatial puzzles | 1 |
  | Acoustic geometry | 1 |

## Decisions

- **D1 — Table generated from the catalog.** `scripts/renderer_requirements_round4.py` writes the 48 entries:
  - It applies the clarified rules by game id.
  - The glow set is decided by the words glow, emiss and bloom in the `design` text.
  - Stencil, instancing and depth texture go by the clarified id lists, each cross-checked against its design word
    (stencil, instanc, shadow map).

  `--check` regenerates the table and compares it with the tracked file. Rejected: a hand-written table, which a
  later catalog edit would silently stale.
- **D2 — A Round 4 test beside Round 3's** (clarification 5). It has its own families and decoder (`r04-`) and the
  feature keys plus `stencilBits`, `instancedDraw` and `depthTexture`. The probes and the frame helpers are Round 3's.
- **D3 — New probes in raw GL** (clarification 2), each on a 64 × 64 target with its own framebuffer:
  - stencil: `GL_DEPTH24_STENCIL8`;
  - instancing: a per-instance offset with divisor 1, 4 instances;
  - depth texture: a `GL_DEPTH_COMPONENT24` texture sampled in a second pass.

  `stencilBits` reports the attachment's stencil size when the probe passes and 0 when it fails. `instancedDraw` and
  `depthTexture` report 1 or 0 (`probeValue`).
- **D4 — Probe count 32 per runtime** (clarification 3). The pin check gains `--probes-per-runtime N`, default 14, so
  the Round 3 audit validates unchanged.
- **D5 — Pin record on the installed toolchain** (clarification 4). The Round 3 record is not edited; its check's Xcode
  difference is logged as `pins-round3` and quoted in the audit.
- **D6 — No framework change.** The framework findings are that there is no stencil-carrying target and no
  depth-texture target. Each is closed by a named fallback: the game feature that first needs it adds the additive
  framework change.

## Pre-mortem (all Round 4 families' visual complexity)

Imagine Round 4 failing on the renderer six months on. Each failure maps to a probe property here, so the audit fails
before a game is written:

| Failure | Probe property that catches it |
|---|---|
| Shadow construction games mask nothing: the offscreen target had no stencil | Stencil outside the mask stays clear |
| Crystal lattices collapse to one cell: no divisor | Instancing: 4 quadrants drawn |
| Echoes of Stone's shadow maps read 0: a depth texture not sampleable on ANGLE/Metal | Depth texture: sampled near depth ≈ 0.25 |
| Wave optics and chromatic glow dark: a missing second draw buffer | Two draw buffers |
| Bloom clamped | Half-float value above 1.5 |

What it cannot catch: device-only limits (tile memory with several attachments, stencil cost on A-series GPUs,
thermal). Those stay with the device campaign after ImplementationLock-100.
