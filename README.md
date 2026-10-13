# COMM7660-KwokTszFung-16BitNeoHK
## Student
- Name: Kwok Tsz Fung
- Student ID: 25496743

## Project
- Media product idea: 16－Bit Neo HK
- Intended audience: Players aged 12 and above
- Research question: Among recent AAA and indie games, would pixel-art games set in a reimagined Cyberpunk Hong Kong associate with higher player-review participation?

## Submission
- Phase 1 (media analytics and product justification): due Mon 19 Oct 2026
- Phase 2 (working prototype): due Thu 19 Nov 2026
- Instructor collaborator: fffchaobu — invited 7/10/2026, accepted 11/10/2026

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
- Phase 1 report: [`docs/phase1-report.md`](docs/phase1-report.md) — the 1,130-word submission report (the Moodle copy is generated from this file)

## Project structure
- `docs/` — plan, sources, memo, PRD
- `data/` — permitted raw and clean data
- `analysis/` — Python/R scripts and outputs
- `records/` — the student's own spot-checks and decision/verification log
- `skills/` — your OpenClaw agent instructions/skills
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
- 11/10/2026-Individual decision and verification log written — my record of the 12 decisions, separate from the agent's log (the brief's "AI-use and individual decision/verification logs")
- 12/10/2026-Slots 7–8 — decision memo (Concept B selected, Decision 014, with the case for Concept A recorded rather than dismissed), PRD (8-step core journey, 3 must-haves, ≥60% relic-conversion threshold, guardrail, 7 pass/fail acceptance criteria, rollback rule, evidence-to-feature record), and the 1,130-word Phase 1 report in APA 7

- 13/10/2026-Slot 8 follow-up — added **Welch's t** on the transformed outcome to the sensitivity set (Decision 015): the course's own designated two-group test, which the project had substituted a rank test for without recording it. It agrees with the primary and is slightly stronger (mean difference 1.522 log units, p = .0066). The primary estimate and all other checks are byte-identical; the report's §3 and §4 were amended accordingly

Next (before Mon 19 Oct 2026): freeze the repository, tag `phase1-analytics` and create the GitHub Release with the report attached.
