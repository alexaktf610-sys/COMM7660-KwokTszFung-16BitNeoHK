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
│   └── analyze-and-report/SKILL.md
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

## Academic Integrity
This repository is for HKBU COMM7660 coursework. All work must comply with the course academic integrity policy. AI agent output is a tool, not a substitute for personal effort and review.
