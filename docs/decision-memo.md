# Decision Memo — 16-Bit Neo HK

**To:** Kwok Tsz Fung (student PM) · **Date:** 12 October 2026
**Decision:** which concept to build in Phase 2

## Recommendation

**Build Concept B — the post-apocalyptic scavenger.** Reject Concept A (cyberpunk mercenary). Reject delaying or running a smaller test in place of a choice.

## Why B

A title's **setting affiliation** is associated with how much review activity it attracts among recent PC releases. On the frozen sample (n = 100, balanced 50/50, PC titles first released 2024-10-09 → 2026-10-09):

| | cyberpunk-set (A) | post-apocalyptic-set (B) |
|---|---|---|
| Median reviews | 6.5 | **28.5** |
| Mean reviews | 183 | **4,874** |
| Zero-review titles | 12 of 50 | 9 of 50 |

The adjusted estimate is **β = −1.43, 95 % CI [−2.52, −0.34], p = .010** (`analysis/outputs/model_results_2026-10-10.md`) — roughly **×3.9** the median review activity for a post-apocalyptic setting. The rank test, which does not depend on the tail's shape, agrees: **U = 893, p = .0135**, median difference 22.0, bootstrap CI [1.0, 57.0].

This fits the literature I collected. Pérez-Latorre (2019) finds the ruins-and-enclaves frame has resonated across a decade of post-apocalyptic bestsellers; Viegas (2025) finds the cyberpunk player–avatar relationship richer but more demanding. A low-pressure exploration loop aimed at a broad age range fits that evidence base better than a linear action loop aimed at 12+.

**Differentiation is unaffected by the choice.** Both concepts are 16-bit pixel art in a reimagined Hong Kong — the genuinely distinctive element, and shared. The competitor scan finds post-apocalyptic Hong Kong settings and treasure-hunt loops in the market separately, never combined. **Feasibility and resources are also equal:** one developer, no budget, a six-week Phase 2 window, a bounded prototype rather than a finished game.

## Why not A

Concept A is not weaker on craft or differentiation. It is weaker on **demand evidence** — but the strength of that result belongs on the record, not just its direction:

- **The interval is wide.** As a ratio, ×0.24 with a 95 % CI of **×0.08 to ×0.71** — so cyberpunk-set titles could be only ~**29 %** behind, not 4× behind.
- **26 % of cyberpunk-set titles beat the median post-apocalyptic-set title** (13 of 50 above 28.5 reviews). A is a lower-median category, not a losing one.
- **A clears thresholds at about half B's rate, not at zero:** ≥100 reviews 16 % vs 32 %; ≥1,000 reviews 6 % vs 20 %. Its best titles reached 3,557 and 2,377 reviews.
- **The study was never powered to see this effect.** The observed median ratio (×4.4) is below the ×4.6 minimum detectable effect at 80 % power; the rank test catches it, the mean-based test could not. The outliers sensitivity crosses zero (p = .115).

**So the evidence mildly disfavours A's setting and says nothing about A's concept.** The variable is a setting tag (Decision 012): it carries no information about A's linear mercenary loop, its pixel art, its Hong Kong execution, or its audience. None of what makes A a product was tested.

B is chosen because the project's one quantitative estimate points to it, because B's all-ages low-pressure loop fits the wider evidence better, and because **the cost of being wrong is asymmetric** — if B underperforms, the setting choice was still the evidence-based one; if A underperforms, the decision cannot be defended from the data at all.

## Why not delay

Delaying would not sharpen anything: this is a population association, not a pilot result. And **Phase 2 is already the bounded prototype** — the small test is the plan, not an alternative to it. Spending Phase 2 prototyping a still-unchosen concept would waste the window. The right response to weak evidence is a pre-committed threshold, which the PRD now sets (≥60 % relic conversion).

## Uncertainty and what the data cannot say

1. **Setting, not concept.** The Scavenger loop — the relic, the treasure-hunt, the bloodline thread — is **untested**. The claim is *the post-apocalyptic setting is the better-supported bet*, not *this loop is better*.
2. **The mean is tail-driven.** Dropping the top 5 % moves β to −0.77, CI [−1.74, 0.19], p = .115; three titles carry much of the mean gap. Only the **rank** result survives.
3. **Association, not cause.** Adjusted R² = .076 — setting explains a small share of variation, and settings correlate with budget and marketing.
4. **Power.** At n = 50/50 the minimum detectable effect is ~×4.6; a threshold-sized difference of ×3 was undetectable.

**Cost of being wrong:** one Phase 2 prototype cycle, recoverable by tag rollback (see PRD §9).

**Linked artifacts:** `docs/analysis-model.md` · `analysis/outputs/model_results_2026-10-10.md` · figures 1–4 · `docs/reference.md` · `docs/decision-log.md` Entries 009–014.

**References**

Pérez-Latorre, Ó. (2019). Post-apocalyptic games, heroism and the Great Recession. *Game Studies, 19*(3). https://gamestudies.org/1903/articles/perezlatorre

Viegas, A. F. (2025). From player to posthuman: Subjectivity and meaning-making in Cyberpunk 2077. *Games and Culture*. https://doi.org/10.1177/15554120251408707
