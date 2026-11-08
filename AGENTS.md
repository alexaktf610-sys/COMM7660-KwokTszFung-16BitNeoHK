# AGENTS.md — COMM7660 Project Agent Instructions

## Project
- **Student PM:** Kwok Tsz Fung (HKBU COMM)
- **Repository:** COMM7660-KwokTszFung-16BitNeoHK
- **Workspace root:** `/Users/alexkwok/projects/COMM7660-KwokTszFung-16BitNeoHK`

---

## I Am the Sole PM

I (Kwok Tsz Fung) am the student project manager. I personally review and approve every decision, dataset, analysis result, and output. Agent statements are not proof of correctness. I must sign off before any final data collection, analysis model change, or product implementation begins.

---

## Folder Structure

```
COMM7660-KwokTszFung-16BitNeoHK/
├── AGENTS.md           ← this file
├── README.md
├── .gitignore
├── docs/               ← working plan, sources, decision log
├── data/
│   ├── raw/            ← collected data (immutable)
│   ├── clean/          ← validated, cleaned data
│   └── codebook.md     ← variable definitions
├── analysis/
│   ├── scripts/        ← Python/R scripts
│   └── outputs/        ← tables, figures, results
├── skills/                              ← mirrored at .agents/skills/ (Codex location)
│   ├── collect-media-data/SKILL.md
│   ├── validate-media-data/SKILL.md
│   ├── analyze-and-report/SKILL.md
│   ├── build-media-mvp/SKILL.md         ← Phase 2
│   └── test-and-release/SKILL.md        ← Phase 2
├── product/                             ← Phase 2 prototype: Three.js source, assets
│   ├── src/
│   ├── public/assets/
│   ├── tests/                           ← Playwright specs live here, not in /tests
│   └── dist/                            ← build output, gitignored
├── evaluation/                          ← event dictionary, pilot results, revision
├── evidence/                            ← build log; pilot/ holds the forms, never participant data
├── archive/phaser-2d/                   ← the superseded 2D build, kept as comparison evidence
├── tests/                               ← empty; points at product/tests/
└── logs/
    └── agent-execution-log.md
```

---

## Strict Rules

### 1. Permitted Data Only
Use only data sources documented in `docs/source-access-manifest.md` that have been marked `Approved for use: ✅ Yes`. Do not collect data from undocumented sources.

### 2. No Bypassing Controls
Do not bypass paywalls, login gates, anti-bot mechanisms, or rate limits. If a source requires payment or authentication, stop and ask.

### 3. No Credentials or Personal Data in GitHub
Never commit passwords, tokens, API keys, cookies, personal data, or unlicensed assets to this repository. The `.gitignore` blocks common credential patterns, but always double-check before committing.

### 4. Stay Within This Folder
All file operations must occur inside:
```
/Users/alexkwok/projects/COMM7660-KwokTszFung-16BitNeoHK/
```
Never touch files outside this directory without explicit user approval.

### 5. Stop and Ask for Approval Before
- Collecting final production data
- Changing the analysis model
- Starting product implementation or feature work
- Committing large or sensitive files

### 6. Log Every Session
After any session where I use an AI agent, I update `logs/agent-execution-log.md` with what was requested, what was produced, and whether I reviewed and approved the output.

---

## Phase 2 — Prototype Boundaries

### Approved scope

The build is one browser level in Three.js: walk, vault, take the locket with `F`, read the memory,
and leave through a door the memory opens. `docs/product-requirements.md` holds the three must-haves
and AC1–AC7; anything not traceable to one of them is out of scope. The full intended game is in
`docs/vision.md` — sixteen beats, costed at 24.5 working days — and is **not** Phase 2 scope.

### Test commands

```bash
cd product
npm ci                 # install from the lockfile
npm run build          # static build to product/dist
npm test               # 39 Playwright tests — builds first, then serves dist
npx playwright test tests/gate.spec.js          # one spec
SMOKE_URL=https://alexaktf610-sys.github.io/COMM7660-KwokTszFung-16BitNeoHK/ \
  npx playwright test tests/smoke.spec.js       # the deployed build
```

`npm test` rebuilds before serving — a local run that does not build validates the previous bundle,
which fails silently and reports green.

The Godot port — the build the instructor required, and the one that becomes `v0.2` — has its own
commands. **Export first; the suite tests the artifact and does not build it.**

```bash
cd product-godot
npm ci
npx playwright install chromium                 # once per machine
/Applications/Godot.app/Contents/MacOS/Godot --headless --import --path .
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . \
  --export-release "Web" build/web/index.html
npx playwright test                             # 21 tests against build/web
```

Run `--check-only --script <file>` on any new `.gd` file before exporting. A script that fails to
compile produces an export that boots to a grey canvas and does nothing, with no error the build
shows.

### Approval points

I approve, personally, before:

- implementing any beat beyond AC1–AC7
- changing an acceptance criterion or the PRD
- adding a dependency, engine or hosting route
- **tagging a release** — a tag freezes a build the pilot may be playing
- **running a pilot session** — the build must be frozen first
- **changing repository visibility** — it affects the deployment URL participants use
- committing anything derived from a participant

### The frozen build

`v0.1` is at `4f3463c` and participants play **that commit**, not `main`. A defect found during the
pilot is recorded as a finding and fixed in `v0.2`; fixing it in `v0.1` would mean the build that was
tested and the build that ships are different things.

### No participant data in this repository

**Participant data never enters this repository — public or private.** Participant codes only: no
names, no signatures, no recordings, no raw exports. Consent forms, recordings and event JSON stay off
GitHub. Findings go in, people do not.

Visibility is not a substitute for that rule. A private repository can still be made public by
mistake, and a public one is indexed the moment it is pushed.

---

## Academic Integrity
This repository is for HKBU COMM7660 coursework. All work must comply with the course academic integrity policy. AI agent output is a tool, not a substitute for personal effort and review.
