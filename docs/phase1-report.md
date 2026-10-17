**COMM7660 Phase 1 Assignment – Moodle Report**

**Kwok Tsz Fung 25496743**

---

**Access block**

- **Project title:** 16-Bit Neo HK — Phase 1 media analytics and product justification
- **Name and student identifier:** Kwok Tsz Fung · 25496743
- **Phase:** Phase 1
- **Repository address:** https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNeoHK
- **Collaborator:** fffchaobu — invited 7 October 2026, accepted 11 October 2026
- **Submitted release/tag:** `phase1-analytics` (GitHub Release with this report attached)
- **Full commit identifier:** f36b8c79e79558d6d5f184ce17b6c44b8bdb1eec

---

## 1. Research question and Proposed concepts

The product named ‘16-Bit Neo HK’, is a pixel-art game set in a reimagined Hong Kong. Two concepts were proposed and compared:

**Concept A: In a cyberpunk future Hong Kong, a mercenary stole top-secret hardware from a corporation, eventually being hunted across the city. Ultimately, he used the hardware to escape but it altered his physique and mentality. Concept A is a linear narrative action game, targeted at players aged 12 and above.

**Concept B: In a post-apocalyptic Hong Kong, a scavenger trades salvaged metal for rations until he found a relic in a ruin. The relic revealed something that he never knew, unfolding his bloodline secret. Concept B is a semi-linear exploration game, with puzzle-solving and parkour mechanism, targeted at a broad age range of players.

The research question discussed whether games built around two distinctive world-setting between Cyberpunk mercenary action (Concept A) and Post-apocalyptic scavenger treasure-hunt (Concept B) would associate with player-review engagement among recent PC releases. If so, which concept would have better evidence support.

## 2. Method

The sampling frame contained all PC games released within 24-month window (from 2024-10-09 to 2026-10-09), all tagged in IGDB concept keyword for either Cyberpunk (ID 103) or Post-apocalyptic (ID 69). These samples were classified according to their earliest PC release date, because IGDB records two dates per title: early-access start date and a 1.0 release date. Using the first global release date would identify the titles whose Steam made available years prior from the research window. These titles were retained and flagged `legacy_port` rather than excluded.

From this frame, 100 titles were sampled in a balanced 50 “Cyberpunk” set / 50 “Post-apocalyptic” set, each validated as a base game instead of DLC, with their unique application ID and normalized title. The dependent variable `review_participation` measures the Steam review count from their public `appreviews` endpoint. A review count of 0 was treated as a valid observation. 84 of 100 titles had at least 90 days of exposure and the 0s appeared in both groups. Therefore, excluding them would result in removing real observation and pulled Cyberpunk set’s mean upward.

The model used ordinary least squares (OLS) on `log(1 + reviews)` as dependent variable, including setting indicator, log days since PC release, and an early-access flag. HC3 robust standard errors were used to address potential heteroscedasticity. The model specification, diagnostic checks and sensitivity plan were frozen before estimation in `docs/analysis-model.md`.


## 3. Findings

**Table 1**

*Descriptive review activity by setting category*

| | cyberpunk-set | post-apocalyptic-set |
|---|---|---|
| Titles | 50 | 50 |
| Median reviews | 6.5 | 28.5 |
| Mean reviews | 183 | 4,874 |
| Zero-review titles | 12 | 9 |

The setting factors including β = −1.43 log units, 95 % CI [−2.52, −0.34], t(96) = −2.57, p = .010, and adjusted R² = .076. In `model_results_2026-10-10.md`, the standard error of β can be discovered as 0.557 log units, indicates the estimated variability of coefficient of 100 titles were sampled. The 95% confidence interval [−2.52, −0.34] translated to a ratio of ×0.08 to ×0.71. Although the interval consistently indicates lower review for ‘Cyberpunk’ games, its width limited how precisely the size of this difference can be read. The ratio indicated that ‘Post-apocalyptic’ games would attract x4.4 median review than ‘Cyberpunk’ games. HERMES suggested using The Mann-Whitney rank test to support the difference between two groups (U = 893, p = 0.0135), with a median difference of 22.0 reviews and a bootstrap 95% CI [1.0, 57.0]. Applying Welch’s T-test resulted in same transformed outcome: the mean difference was 1.522 log units (95% CI [0.436, 2.608], t(87.0) = 2.785, p = .0066) (Welch, 1947). Both results showed means and distributions differ. (Outputs: `analysis/outputs/model_results_2026-10-10.md`; figures 1–4 in `analysis/outputs/`.)

The diagnostics were acceptable. The Breusch-Pagan test found no heteroscedasticity (p = 0.260) while residuals were non-normal (Jarque-Bera, p = 0.002). HC3 robust standard errors and sample size support coefficient inference. The maximum Cook’s distance was 0.193, which suggested no single title drives the fit. The model was independently reproduced using normal equations with HC3 standard errors, without relying on regression library. The coefficients matched to 3.1 × 10⁻¹⁴ and standard errors to 4.9 × 10⁻¹⁵.

## 4. Limitations, Robustness, and Interpretation

Three checks define the scope of the findings.

First, the measure captures setting instead of concept. Titles were grouped by setting keywords, while both concepts were initially defined by a setting and gameplay structure. A blinded double-coding pass found fair agreement, returned κ = 0.40 and κ = 0.37, with zero confusion between two concepts. Disagreements involved titles with matching setting but different gameplay, such as a geopolitics simulator tagged cyberpunk, a three-a-side football game, a diorama builder, a horde shooter, etc. The construct narrowed down to setting affiliation and estimand restated. Hence, no claim about gameplay mechanics followed from this variable.

Second, the mean finding is sensitive to a small number of highly reviewed titles. Removing the top 5% of titles dropped the coefficient to β = -0.77 (95% CI [−1.74, 0.19], p = .115), hence the interval included zero. Three titles comprised much of the mean gap, and the negative-binomial check was marginal (p = 0.53). However, the rank-based result remained, the typical ‘Post-apocalyptic’ set title attracts more reviews, despite the average is fragile.
Third, the study was underpowered for the effect observed. With n = 50/50, the minimum detectable effect is about x4.6 at 80% power, in which this against a decision threshold of x3. The observed median ratio of x4.4 sits below this level. The rank test detected it, while the mean-based test did not have the power to. Therefore a ‘null’ result would have meant “not detectable” instead of “no difference”

A manual check of 6 sampled titles against the live Steam and IGDB pages was conducted, there is a measurement error missed by the automated validation pass. One title recorded as having 0 reviews showed 2,166 reviews on live Steam. However, after investigation, Steam classified them as “off-topic” and excluded these reviews from review-score counts. Resulting in 2 of 21 zero rows were affected, correcting both moves β from −1.432 to −1.423 and p from 0.0101 to 0.0125, conclusion is unaffected. 

## 5. Conclusion and Product decision

Among PC titles first released between October 2024 and October 2026, “Post-apocalyptic” setting is associated with around x4 the median review activity of “Cyberpunk” setting. The rank-based test supported this difference despite the heavily biased distribution. However, the model had limited explanatory power (adjusted R² = .076), fragile to the largest titles, and did not establish any appeal of gameplay mechanics, art style or audiences.

Based on the evidence, Concept B would be the suitable choice for the project. Concept B showed promising evidence over Concept A. The interval allows the “Cyberpunk” setting to have only around 29% lower review activity, and 26% of “Cyberpunk” titles exceeded the median for “Post-apocalyptic” titles. Both concepts shared the proposed differentiator – a 16-bit reimagined Hong Kong – which the analysis did not test. Phase 2 will continue in developing a bounded prototype with a pre-committed success threshold of 60% relic conversion, in order to test this assumption directly.


## References

Ma, J. (2025). Unveiling success drivers in gaming: A machine learning study across Steam, Twitch, and Metacritic. *International Journal of Computer Games Technology, 2025*, 5776632. https://doi.org/10.1155/ijcg/5776632

Pérez-Latorre, Ó. (2019). Post-apocalyptic games, heroism and the Great Recession. *Game Studies, 19*(3). https://gamestudies.org/1903/articles/perezlatorre

Viegas, A. F. (2025). From player to posthuman: Subjectivity and meaning-making in Cyberpunk 2077. *Games and Culture*. https://doi.org/10.1177/15554120251408707

Welch, B. L. (1947). The generalization of "Student's" problem when several different population variances are involved. *Biometrika, 34*(1–2), 28–35. https://doi.org/10.1093/biomet/34.1-2.28
