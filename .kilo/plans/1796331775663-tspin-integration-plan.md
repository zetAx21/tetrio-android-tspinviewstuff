# T-Spin PoC Plan

## Goal
Determine whether TETR.IO exposes board state to injected JS in our RN WebView, and whether original solver can run in-page.

## Key Findings
- Original solver core is pure JS (`solver-worker`) operating on 10x20 board bitmasks; WASM is secondary and ABI undocumented. Reuse `solver-worker` instead of WASM.
- Extension overlay only consumes snapshots; no direct Chrome APIs in content solver.
- TETR.IO board is canvas-based; DOM likely does not expose board.

## PoC (no production edits yet)
1. Add temporary diagnostic injection (approved later) to enumerate `window` keys and canvas elements.
2. Attempt to read TETR.IO game board from known globals if present; sanitize to 10x20 bitmask.
3. If accessible, inject `solver-worker` logic and compute recommendation.
4. Render result in console/RN bridge; no touch-control changes.

## If board unavailable
Stop. Do not substitute screenshot recognition. Evaluate Android screen capture only after user approval.

## Validation
- `npm run lint`, `npx tsc --noEmit`.
- Manual WebView console check.

## Risks
- Game internals obfuscated.
- Solver input format must match extension's board representation.