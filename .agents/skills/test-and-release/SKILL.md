---
name: test-and-release
description: Run the automated checks, deploy the build to the review environment, smoke test the deployed version and cut a numbered release. Use before every numbered prototype release.
---

# SKILL.md — Test and Release

**Version:** 1.0 — 2026-10-30

## Purpose
Take an approved build from `main` to a **numbered, deployed, smoke-tested release** — with the
evidence of each check preserved, including the one that failed.

The assignment requires CI **plus an executed automated deployment** to a review environment. A
workflow file that has never run is not delivery.

---

## Inputs

- `product/` — the build to release
- `product/tests/` — the suite that must pass
- `.github/workflows/deploy.yml` — the pipeline
- `evidence/` — where run links and smoke-test notes are recorded

---

## Outputs

- A green CI run on the exact commit being released
- A deployed URL serving that commit
- A smoke test performed **on the deployed version**, not locally
- A numbered tag (`v0.1`, `v0.2`) and a GitHub Release
- `evidence/release-log.md` row per release: commit, workflow run URL, deployed URL, smoke result
- One recorded **blocked-defect run** — a check that failed, and the fix that made it pass
- One recorded **restoration** — an earlier release redeployed and confirmed working

---

## Procedure

1. **Branch.** Never release from an unmerged change.
2. **Open a pull request.** The pipeline runs on it.
3. **Read the run.** Open Actions, check each job, the test counts and the logs. Confirm the tested
   commit is the commit you intend to release.
4. **Record a blocked-defect run once per phase** — break something harmless on a branch, capture
   the failing run, fix it, capture the pass. Keep both URLs.
5. **Merge** only when every required check is green.
6. **Deploy** — automatic on `main`; deployment must depend on the checks passing.
7. **Smoke test the deployed URL** — open it, complete the core loop, note the result. A local
   pass is not a deployed pass.
8. **Tag and release** — `v0.1` / `v0.2`, with release notes naming the commit.
9. **Restore test** — redeploy the previous tag, confirm it still runs, redeploy the current one.
10. **Record** everything in `evidence/release-log.md`.

---

## Checks

- Every required check is green on the released commit
- The deployed version serves the same commit that was tagged
- The smoke test was performed on the deployed URL
- No credentials, tokens or keys in the workflow or the logs
- A failing check actually blocks deployment — verified, not assumed
- The previous numbered release is still retrievable and runnable
- The release is **not** a draft and **not** marked pre-release

---

## Scripts

- `.github/workflows/deploy.yml` — test → build → deploy
- `product/package.json` — `npm run build`
- `product/tests/` — the suite CI runs

---

## Stop and ask before

- Publishing a release that skipped a check
- Changing the deployment destination
- Making the repository public to enable hosting
- Deleting or weakening a test to obtain a green run
- Force-pushing over a tagged commit

## What does not count as delivery
- A workflow file committed but never run
- A deploy job that was skipped
- A screenshot of an agent's browser session
- An agent's statement that tests passed, without a run link
