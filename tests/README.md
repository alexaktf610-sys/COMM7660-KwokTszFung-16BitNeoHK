# tests/

Empty on purpose. The Playwright suite lives at [`product/tests/`](../product/tests/) — next to
`package.json`, so `npm test` runs it without a path flag and CI does not need to know about a second
root.

| Spec | What it covers |
|---|---|
| `boot.spec.js` | the build loads, the canvas sizes, no 404 textures |
| `loop.spec.js` | the core loop: take, memory, door, end |
| `gate.spec.js` | the door cannot open without the locket; no soft-lock |
| `bag.spec.js` | `I` opens the bag, the locket appears, the detail pane fills |
| `audio.spec.js` | silent on boot, `M` toggles |
| `compat.spec.js` | hostile storage, four viewports, rejected `play()`, refresh |
| `smoke.spec.js` | the **deployed** build, against `SMOKE_URL` |

```bash
cd product && npm test
```

39 tests: 36 run locally, 3 smoke tests need a deployed URL.
