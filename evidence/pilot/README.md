# Pilot materials

Source for the two forms the pilot runs on. Both render to a single A4 page from HTML, which is why
they are here as source rather than as binaries: the layout is reproducible and editable.

| File | Renders to |
|---|---|
| `consent-form.html` | `~/Desktop/COMM7660 Pilot Consent Form 25496743.pdf` |
| `observation-sheet.html` | `~/Desktop/COMM7660 Pilot Observation Sheet.pdf` |

Render with Chromium:

```bash
"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
  --headless --disable-gpu --no-pdf-header-footer \
  --print-to-pdf="out.pdf" "file://$PWD/evidence/pilot/consent-form.html"
```

**Nothing in this folder contains participant data.** Consent forms, recordings and event exports
stay outside the repository: the repo is public, and a participant's signature is not evidence the
marker needs.

The event export schema is in [`docs/event-dictionary.md`](../../docs/event-dictionary.md).
