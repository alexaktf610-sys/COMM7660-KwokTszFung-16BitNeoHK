# COMM7660-KwokTszFung-16BitNeoHK
## Student
- Name: Kwok Tsz Fung
- Student ID: 25496743

## Project
- Media product idea: 16－Bit Neo HK
- Intended audience: Players aged 12 and above
- Research question: among PC titles released 2024-10-09 → 2026-10-09, does a game's setting — cyberpunk mercenary action (Concept A) versus post-apocalyptic scavenger treasure-hunt (Concept B) — associate with player-review engagement, and if so which concept does the evidence favour?

## Submission
- Phase 1 (media analytics and product justification): due Mon 19 Oct 2026
- Phase 2 (working prototype): due Thu 19 Nov 2026
- Instructor collaborator: fffchaobu — invited 7/10/2026, accepted 11/10/2026

## Submitted versions and review routes

**Phase 1**

- **Submitted version (tag):** `phase1-analytics` → commit `f36b8c79e79558d6d5f184ce17b6c44b8bdb1eec` — pushed and frozen
- **Release:** [`phase1-analytics`](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNeoHK/releases/tag/phase1-analytics) — created with the Phase 1 report PDF (113 KB) attached
- **Phase 1 route:** [data and codebook](data/) → [conceptual and statistical model](docs/analysis-model.md) → [principal findings](analysis/outputs/model_results_2026-10-10.md) → [development decision](docs/decision-memo.md)
- **Moodle report:** [`docs/phase1-report.md`](docs/phase1-report.md); the exported Word/PDF copy is attached to the Release

**Phase 2 — not yet submitted** (due Thu 19 Nov 2026)

- **Release / tag:** not yet created
- **Phase 2 route:** working prototype · changes from Phase 1 · tests and CI/CD workflow runs · user-pilot findings · final recommendation <br>_(each link is added as that artifact lands)_

## Phase 1 Project structure
- Working plan: [`docs/phase1-working-plan.md`](docs/phase1-working-plan.md) — Concept A & B, research question, audience, sampling
- Data and codebook: [`data/codebook.md`](data/codebook.md) · [`docs/source-access-manifest.md`](docs/source-access-manifest.md) · raw + clean data in [`data/`](data/)
- Analysis model: [`docs/analysis-model.md`](docs/analysis-model.md) — analytic brief, statistical specification, assumption checks, power, effect-size plan
- Analysis and results: [`analysis/`](analysis/) — main sample (n = 100, balanced 50/50) collected and validated; model executed (β = −1.43, 95% CI [−2.52, −0.34], p = .010) with 4 figures, diagnostics and 5 sensitivity checks in [`analysis/outputs/`](analysis/outputs/)
- Verification: [`docs/verification-matrix.md`](docs/verification-matrix.md) — every claim paired with its artifact, independent check and status
- Agentic Workflow and Validation Statement: [`docs/agentic-workflow-and-validation-statement.md`](docs/agentic-workflow-and-validation-statement.md) — required for all major submissions
- Decision log: [`docs/decision-log.md`](docs/decision-log.md) · Agent execution log: [`logs/agent-execution-log.md`](logs/agent-execution-log.md) · My own decision and verification record: [`records/individual-decision-verification-log.md`](records/individual-decision-verification-log.md)
- Decision memo: [`docs/decision-memo.md`](docs/decision-memo.md) — Concept B selected, Concept A and the delay option rejected, with the uncertainty list
- PRD: [`docs/product-requirements.md`](docs/product-requirements.md) — intended user, journey, ≤3 must-haves, success threshold, guardrail, acceptance criteria, rollback, evidence-to-feature record
- Phase 1 report: [`docs/phase1-report.md`](docs/phase1-report.md) — the 1,143-word submission report (the Moodle copy is generated from this file)

## Project structure
- `docs/` — plan, sources, memo, PRD
- `data/` — permitted raw and clean data
- `analysis/` — Python/R scripts and outputs
- `records/` — the student's own spot-checks and decision/verification log
- `skills/` — agent instructions/skills (`collect-media-data`, `validate-media-data`, `analyze-and-report`), mirrored at `.agents/skills/`, the location the brief documents for Codex
- `logs/` — agent-use and personal-review notes

## Progress log
- 7/10/2026-Invitation sent to fffchaobu (accepted 11/10/2026)
- 8/10/2026-Project structure + AGENTS.md; working plan drafted (Concept A & B)
- 9/10/2026-Pilot v2 (20 titles), codebook, source manifest; 6 PM decisions frozen; clean dataset; supplementary sample (16 titles, 1990-2026)
- 10/10/2026-Added research question, conceptual rationale and literature; working plan frozen; 3 verified academic sources in docs/reference.md; Word round-trip completed
- 10/10/2026-Main sample collected (n=100, balanced 50/50, Decisions 009-011); concept-keyword discovery; analysis model, verification matrix and Agentic Workflow and Validation Statement drafted
- 10/10/2026-Clean dataset + flow counts; field-extraction verification (20/20 on 8 fields); independent double-coding (κ=0.40/0.37, zero A-vs-B confusion) — construct narrowed to setting (Decision 012)
- 11/10/2026-Model executed — β = −1.43, 95% CI [−2.52, −0.34], p = .010; 4 figures, 6-family diagnostics, 5 sensitivity checks; independent re-implementation matched to 3.1e-14. The sensitivities disagree and that is the headline: dropping the top 5% moves p to .115, while the rank test holds at p = .0135
- 11/10/2026-My own spot-check found a real measurement error — Crystalfall stored 0 reviews against 2,166 on its store page. Cause: Steam's score count excludes reviews flagged as off-topic. A sweep found 2 affected rows; correcting both leaves the conclusion intact (β −1.432 → −1.423). Documented in `analysis/outputs/sensitivity_flagged_reviews_2026-10-11.md`
- 11/10/2026-All 15 agent sessions reviewed and signed off — the personal-review requirement is complete
- 11/10/2026-Decision 013 — Decision 007's `legacy_port` flag extended from the pilot to the main sample (5 rows, incl. Shadow President, 1993); metadata only, model unchanged
- 11/10/2026-OpenClaw independent cross-check of `data/raw/` v1 and v2 — every finding verified against the files; pilot v1 committed to the repo so the check is reproducible
- 11/10/2026-Individual decision and verification log written — my record of the decisions, separate from the agent's log (the brief's "AI-use and individual decision/verification logs"); now covers all 15
- 12/10/2026-Slots 7–8 — decision memo (Concept B selected, Decision 014, with the case for Concept A recorded rather than dismissed), PRD (8-step core journey, 3 must-haves, ≥60% relic-conversion threshold, guardrail, 7 pass/fail acceptance criteria, rollback rule, evidence-to-feature record), and writing Phase 1 report.
- 13/10/2026-Slot 8 follow-up — added **Welch's t** on the transformed outcome to the sensitivity set (Decision 015): the course's own designated two-group test, which the project had substituted a rank test for without recording it. It agrees with the primary and is slightly stronger (mean difference 1.522 log units, p = .0066). The primary estimate and all other checks are byte-identical; the report's §3 and §4 were amended accordingly
- 14/10/2026-Full repository audit before the freeze — no secret committed (every credential hit is a variable name or a `os.getenv` call), no commit has ever modified a raw file, the model re-runs byte-identically (only the `date` field differs), and all 27 numbers in the report's §3-§5 trace back to `analysis/outputs/model_results_2026-10-10.json`
- 14/10/2026-Corrected where the `3.11e-14` figure was cited as evidence. It is `verification.max_abs_beta_diff` — the agreement between statsmodels and a hand-rolled normal-equations fit of the same model — and the script recomputes it on every run regardless of the flag, so it never evidenced Decision 013's change being inert. Entry 013, Session 015 and my own log now cite the dataset diff instead (46 → 48 columns, no value changed beyond the five flag notes, re-run returning β = −1.43, p = .010)
- 14/10/2026-Six accuracy errors found by the audit and fixed in the report and this README. Two were substantive: §2 said '18 of 20 titles had at least 90 days of exposure' — a leftover from the 20-title pilot, in a paragraph that says 100 titles were sampled; recomputed from the clean dataset it is 84 of 100. §5 dated the sample to 'October 2025 and October 2026' when the frozen window starts 2024-10-09 and 7 of the 100 titles are 2024 releases. Four were mechanical: 'Post-apocalytic' misspelled twice, 'Base on' → 'Based on', and two stale counts in this README
- 14/10/2026- Finalising Phase 1 report, content checked and matched with `docs/phase1-report.md`. 
- 14/10/2026-My decision and verification record completed — all 15 decisions now carry my own prose; nothing of the agent's remains in `records/`.
- 15/10/2026-Audited the repository against `Assignment_One.pdf` to confirm every Phase 1 requirement is actually met, rather than assumed. Six gaps found; the analytical core was already complete, so all six were submission plumbing
- 15/10/2026-Added the report's **access block** — the brief requires eight fields (project title, name and student identifier, phase, repository address, collaborator username with invitation date and status, submitted release/tag, full commit identifier). The report carried three and never named `fffchaobu`; all eight are now present, in the markdown, the Word document and the exported PDF. Also labelled the §3 table `Table 1` with an italic title, which APA 7 requires and the report lacked
- 15/10/2026-Corrected the PRD's evidence-to-feature record, which still said the post-apocalyptic set shows **×3.9** the median review activity — a value the report and memo had already corrected to ×4.4 (28.5 ÷ 6.5 = 4.385). Three documents now agree
- 15/10/2026-Closed the remaining compliance gaps. The three skills are mirrored at **`.agents/skills/`**, the location the brief documents for Codex, and kept in `skills/` so AGENTS.md references still resolve. All three `SKILL.md` files gained the required name and description metadata as YAML frontmatter (the other named elements — inputs, outputs, steps, checks, stopping conditions — were already present under other headings). The codebook gained **Model Roles** (every variable's part in the model, with the excluded fields named as limitations rather than claimed as controls) and **Multi-label fields and ambiguous cases** (IGDB fields are multi-label; a precedence table for the six fields that can be ambiguous; the 14 collection-time rejections and their reasons). This README gained the **submitted versions and review routes** section the brief requires
- 15/10/2026-Exported the submission report to PDF and attached it to the `phase1-analytics` Release. Recorded the credential-handling fix that made the GitHub REST API reachable from this machine, so the Release could be verified rather than assumed
