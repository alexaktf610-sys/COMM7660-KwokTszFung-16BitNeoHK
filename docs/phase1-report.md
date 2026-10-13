# Does a Game's Setting Associate with Its Player-Review Engagement?

### A media-analytics case for the game concept *16-Bit Neo HK*

**Kwok Tsz Fung · Student ID 25496743 · COMM7660 Phase 1 · 12 October 2026**

---

## 1. Research question and concepts

This project asks what new media product to build, for whom, and on what evidence. The product is *16-Bit Neo HK*, a pixel-art game set in a reimagined Hong Kong. Two concepts were specified and compared:

**Concept A — cyberpunk mercenary.** In a cyberpunk future Hong Kong, a mercenary steals top-secret hardware from a corporation, is hunted across the city, and is ultimately altered by the technology he carries. Linear narrative action, aimed at players aged 12 and above.

**Concept B — post-apocalyptic scavenger.** In a post-apocalyptic Hong Kong, a scavenger trades salvaged metal for rations until he finds a relic from the 1980s connected to a bloodline he never knew. Semi-linear exploration, puzzle-solving and parkour, aimed at a broad age range.

The research question is whether a title's world setting is associated with how much player-review engagement it attracts among recent PC releases, and which concept the evidence therefore better supports.

## 2. Method

The sampling frame was every PC game carrying the IGDB concept keyword for either setting — cyberpunk (103) or post-apocalyptic (69) — with a PC release date inside a frozen 24-month window (2024-10-09 → 2026-10-09). Membership keys on the *earliest* PC release date: IGDB stores two per title, an early-access start and a 1.0 release, and filtering on the first global date admitted titles whose Steam exposure had begun years earlier. Games whose original release predates the window but whose PC release falls inside it are retained and flagged `legacy_port` rather than excluded.

From this frame, 100 titles were drawn at a balanced 50/50 split, each validated as a base game (not DLC), unique by application id and normalised title. The outcome is `review_participation`, the Steam review count, read from the public `appreviews` endpoint. A count of zero is treated as a valid observed value: 18 of 20 zero rows had at least 90 days of exposure and the zeros were spread across both groups, so deleting them would have removed real observations and pulled the cyberpunk-set mean upward.

The model is ordinary least squares on `log(1 + reviews)`, with the setting indicator, log days since PC release, and an early-access flag, using HC3 robust standard errors. The specification, diagnostics and sensitivity plan were frozen before estimation in `docs/analysis-model.md`.

## 3. Results

| | cyberpunk-set | post-apocalyptic-set |
|---|---|---|
| Titles | 50 | 50 |
| Median reviews | 6.5 | 28.5 |
| Mean reviews | 183 | 4,874 |
| Zero-review titles | 12 | 9 |

The setting coefficient is **β = −1.43 log units, 95 % CI [−2.52, −0.34], t(96) = −2.57, p = .010**, adjusted R² = .076. Expressed as a ratio, a post-apocalyptic setting is associated with about **×3.9** the median review activity of a cyberpunk one. A rank test, which makes no assumption about the shape of the distribution, agrees: Mann–Whitney U = 893, p = .0135, median difference 22.0 reviews, bootstrap 95 % CI [1.0, 57.0]. **Welch's t on the same transformed outcome**, without the two controls, also agrees and is slightly stronger: mean difference 1.522 log units, 95 % CI [0.436, 2.608], t(87.0) = 2.785, p = .0066. The means differ, and so do the distributions. *(Outputs: `analysis/outputs/model_results_2026-10-10.md`; figures 1–4 in `analysis/outputs/`.)*

Diagnostics were acceptable: no evidence of heteroskedasticity (Breusch–Pagan p = .260); residuals non-normal (Jarque–Bera p = .002), which the sample size accommodates for coefficient inference; maximum Cook's D = 0.193, so no single title drives the fit. The model was independently re-implemented from the normal equations with HC3 standard errors, with no regression library involved; coefficients matched to 3.1 × 10⁻¹⁴ and standard errors to 4.9 × 10⁻¹⁵.

## 4. How much this evidence can carry

Three checks, one of them mine, bound what the result supports.

**The variable measures setting, not concept.** The grouping keys on a setting keyword, while both concepts were defined conjunctively — a setting *and* a play structure. An independent double-coding pass, run in two blinded rounds with the outcome withheld, returned κ = 0.40 and κ = 0.37 — "fair" — but with **zero confusion between the two concepts**. Every disagreement was a title whose setting matched while its gameplay did not: a geopolitics simulator tagged cyberpunk, a three-a-side football game, a diorama builder, a horde shooter. The construct was consequently narrowed to **setting affiliation** and the estimand restated. No claim about gameplay mechanics follows from this variable.

**The mean is carried by the tail.** Dropping the top 5 % of titles moves the coefficient to β = −0.77, CI [−1.74, 0.19], p = .115 — the interval crosses zero. Three titles carry much of the mean gap. The negative-binomial check is marginal (p = .053). What survives is the **rank** result: the typical post-apocalyptic-set title does attract more reviews, even though the average is fragile.

**The study was underpowered on the raw scale.** At n = 50/50 the minimum detectable effect is about ×4.6 on the raw counts at 80 % power, against a decision threshold of ×3 — so on the raw mean, a threshold-sized difference would have gone undetected, and a null would have meant "not detectable here" rather than "no difference". On the log scale, which tames the tail, both the controlled model (p = .010) and the uncontrolled Welch test (p = .0066) detect the difference.

I also spot-checked six sampled rows against the live Steam and IGDB pages. It found a genuine error the automated verification had missed: one title stored as zero reviews displays 2,166, because Steam counts only reviews contributing to the score and excludes those it flags as off-topic activity. Two of the 21 zero rows were affected; correcting both moves β from −1.432 to −1.423 (p .0101 → .0125), so the conclusion holds. Re-fetching from the same endpoint could not have caught it.

## 5. Conclusion and product decision

Within PC titles first released between October 2024 and October 2026, a post-apocalyptic setting is associated with roughly four times the median review activity of a cyberpunk one, and this holds under a rank test that is robust to the heavy tail. The association is real but modest in explanatory power (adjusted R² = .076), fragile to the largest titles, and silent on gameplay, art direction and audience.

On this evidence the project proceeds with **Concept B**, the post-apocalyptic scavenger, and rejects Concept A. The decision is recorded honestly as one the evidence supports weakly rather than decisively: the interval allows the cyberpunk setting to be only ~29 % behind rather than 4× behind, and 26 % of cyberpunk-set titles outperform the median post-apocalyptic one. The project's differentiation claim — a 16-bit reimagined Hong Kong — is shared by both concepts and was not tested by this analysis at all. Phase 2 therefore builds a bounded prototype with a pre-committed success threshold of 60 % relic conversion, so that the assumption the data could not test is tested directly.

## References

Ma, J. (2025). Unveiling success drivers in gaming: A machine learning study across Steam, Twitch, and Metacritic. *International Journal of Computer Games Technology, 2025*, 5776632. https://doi.org/10.1155/ijcg/5776632

Pérez-Latorre, Ó. (2019). Post-apocalyptic games, heroism and the Great Recession. *Game Studies, 19*(3). https://gamestudies.org/1903/articles/perezlatorre

Viegas, A. F. (2025). From player to posthuman: Subjectivity and meaning-making in Cyberpunk 2077. *Games and Culture*. https://doi.org/10.1177/15554120251408707

Welch, B. L. (1947). The generalization of "Student's" problem when several different population variances are involved. *Biometrika, 34*(1–2), 28–35. https://doi.org/10.1093/biomet/34.1-2.28
