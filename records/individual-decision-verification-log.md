# Individual Decision and Verification Log

**Student:** Kwok Tsz Fung (25496743)  ·  **Project:** 16-Bit Neo HK, COMM7660 Phase 1
**Started:** 11 October 2026

- **My decision** — what I chose and why
- **How I verified it** — what I personally opened, checked, or recomputed. 
- **What I'd say if asked** — Q&A preparation

---

## Decision 001 — Population cutoff frozen at 2026-10-09
*The decision:* a 24-month window, 2024-10-09 → 2026-10-09.

- **My decision:** As stated in 'Assignment_One.pdf', I need to set a 24-month window for analysis. I have started my project on 2026-10-07, after evaluating and refining phase1-working-plan.md on 2026-10-08, I have started to collect data through Steam and Twitch between this window by using HERMES agent. After verifying all data collected by HERMES agent is correct, I chose to freeze it.
- **How I verified it:** The window appears in `docs/phase1-working-plan.md` and 'Assignment_One.pdf' ;confirm it matches `CUTOFF_START`/`CUTOFF_END` in `analysis/scripts/collect_pilot_data.py`. Cross-checked the data collected by HERMES agent with OpenClaw, verified all data are correct after 4 tryouts.
- **What I'd say if asked:** I used multiple game setting elements to ask HERMES agent collecting related data, like game genre, world setting, released date, players count, players review, etc. I copied the data collected by HERMES and pasted it onto OpenClaw, asked OpenClaw to cross-check data using the same elements through Steam's and Twitch's live database.

---

## Decision 002 — Analysis sample is 100 titles
*The decision:* n = 100; the 20-title pilot was a feasibility check, not the analysis sample.

- **My decision:** I used n=100 as 'Assignment_One.pdf for analysis sample, then I used 20-title pilot as main comparison for my concepts
- **How I verified it:** I asked HERMES agent to count the rows in `data/clean/main_clean.json`, set limitation to 100. I asked HERMES agent to choose 20-title from this 100 samples, as well as adding 4 titles, including Cyberpunk 2077, The Hong Kong Massacre, Uncharted 4 and Tomb Raider 2012, as main comparison for my concepts. 
- **What I'd say if asked:** As my Concepts A and B are set in two distinctive world setting, I used Cyberpunk 2077 and The Hong Kong Massacre as comparison for Concept A; Uncharted 4 and Tomb Raider 2012 for Concept B. I have played these 4 games respectively, and from my experience, these 4 games matched to the image I have in mind.

---

## Decision 003 — Primary outcome is Steam review count
*The decision:* `review_participation` = Steam `total_reviews` via the public `appreviews` JSON endpoint.

- **My decision:** As my research question is related to player's acceptance to 'Cyberpunk' and 'Post-apocalyptic' world setting, players review is crucial in showing their interest for engaging into the game. Hence, Steam review count can show a general examination to how good or bad towards the game.
- **How I verified it:** I opened a Steam review through the review section on Steam and from its JSON URL marked in worksheet, I found `total_reviews` and comparing to the data collected by HERMES agent. 
- **What I'd say if asked:** I searched the allocated titles that collected by HERMES agent on Steam, found the review count and evaluated if the title is suitable for data collection. Elements I considered including total players count, players review, players online time spend, etc.

---

## Decision 004 — Zero reviews treated as missing  ⚠️ *SUPERSEDED by Decision 011*
*The decision:* `total_reviews = 0` → `null`, as if unmeasured.

- **My decision:** My first consideration was to treat a review count of 0 as missing instead of a true 0. My concern was that a 0 could reflect three different situations: a game nobody reviewed, a recent released game that has not accumulated reviews yet, and console ports (PlayStation/XBOX/Nintendo Switch) with no Steam activity. Hence, counting it as a true 0 would pull the outcome distribution downward. I reversed the decision the next day (2026-10-10), hence not the original rule.
- **How I verified it:** Before accepting the reversal, I had broken the 0-review rows down in two ways. First, exposure: 18 of the 20 zero rows in that draw had been on sale for at least 90 days, with a median of 347 days. This indicates that they were not “too new to have reviews”, which contradicted to my original rule. Second, balance: the 0s were split almost evenly between the two group (11 Concept A / 9 Concept B). Then in final sampling, there are 21 zero rows (12 A / 9 B — 24% vs 18%). That imbalance was what settled it for me. Removing those rows does not just remove noise but it removes observations from both groups. And because the 0s sit at the bottom of the distribution, removing them would push Concept A’s mean upward. 
- **What I'd say if asked:** I set 0s to missing to avoid mixing "no engagement" with "no data yet". Checking the exposure times showed that fear was unfounded — those titles had been on sale for months. Keeping them costs nothing; deleting them would have biased my own result.

---

## Decision 005 — Classifier: tag rule primary  ⚠️ *SUPERSEDED by Decision 009*
*The decision:* a tag-rule classifier primary, with `world_setting` (IGDB theme IDs 39/40) as a sensitivity check.

- **My decision:** I had to pick what games from the pilot to sort into Concept A or B. Two options existed: a word-matching rule over game text, or IGDB's theme field. I chose the first one as the theme field returned to "other" for 19 of 20 pilot titles, resulting failure of forming two comparable groups. I kept the theme field as a supplementary check. I reversed it on the next day (2026-10-10), created Decision 009 to replace both.
- **How I verified it:** I investigated what could each method actually produce on the 20 pilot titles. The result showed that the theme rule labeled 19 of 20 as "other", only 1 game has labeled correctly; the text rule labeled 3 for Concept A, 4 for Concept B, 11 for both concepts and 2 for neither. This helped me to decide using the text rule option. 
- **What I'd say if asked:** The theme field read the wrong IGDB field, I found out that the IDs that HERMES used to scrape are Warfare and Party, instead of Cyberpunk and Post-Apocalyptic, which never held the concept. And the text rule marked 60% of the result into "both", it was acceptable but not ideal. Hence, I applied Decision 009 to fix it by using the IGDB keyword directly, making the final split is 50/50.

---

## Decision 006 — "Indie" is a soft criterion
*The decision:* Indie recorded as a characteristic, not used as a hard filter. *Amended by Decision 009.*

- **My decision:** HERMES agent found out that “Indie” recorded as a characteristic instead of a world-setting or genre keyword on Steam. I decided to exclude it from my original prompt for data collection, ran with HERMES agent to adjust keywords for successfully collecting allocated data.
- **How I verified it:** I cross-checked with Steam, Twitch and the database that collected through OpenClaw. Confirming “Indie” does not match with my concepts for a successful data collection, in which this would create error in comparing between collected database and my concepts.
- **What I'd say if asked:** Most of the result in the keyword catalog that marked “indie” in the first database collected by HERMES showed “ERROR”, which means no data had successfully collected for this keyword. I asked HERMES what is the problem, and turns out “indie” is counted as a characteristic instead of a keyword, HERMES suggested me to replace with “Cyberpunk” and “Post-apocalyptic”, which the data has successfully collected for after correction. 

---

## Decision 007 — Happy Wheels included with a `legacy_port` flag
*The decision:* a 2010 title showing a 2026 Steam date is kept and flagged, not excluded.

- **My decision:** Happy Wheels appeared in the pilot because its Steam re-release date fell inside my 2024–2026 window. I chose to keep it and label it a 'legacy port' because removing it would have deleted a record that genuinely matched my rule — and would have hidden the fact that my filter was matching any release date, not the original one.
- **How I verified it:** Although Happy Wheels was originally released in 2010, I found that it was re-released on Steam in 2026. This re-released version has a matching app id, so I checked that the flag was set on the record rather than the row being silently excluded.
- **What I'd say if asked:** As mentioned, Happy Wheels was released at 2010 for PC port, but it was re-released in 2026 for Steam port. Hence I chose to keep it in the database.

---

## Decision 008 — Separate supplementary sample (16 titles, 1990–2026)
*The decision:* a supplementary sample across indie/AA/AAA, excluded from the main A-vs-B inference.

- **My decision:**  The 10-20 pilot titles were not enough to back my concepts, it left Concept A with only 2 usable games. However, widening the main window would break the 24-month window rule, hence I picked 16 samples as a supplementary to support my concepts and reinforce the database. This is a separate 16-title sample spanning 1990–2026 across indie/AA/AAA that out of the main comparison. It is context for the discussion, not evidence in the statistics. 
- **How I verified it:** I froze the main analysis before commencing data collection for these supplementary 16 titles. I asked HERMES agent to collect data by using the same criteria for these 16 titles, cross-checked with OpenClaw and verified data are correct, and will not affect main analysis.
- **What I'd say if asked:** The reason of creating this supplementary sample is that, the main analysis was weak in terms of using the database to compare with Concept A, so that I need supplementary data to support the comparison.

---

## Decision 009 — Discovery switched to the concept keyword
*The decision:* `genres = Indie (32)` → `keywords = (cyberpunk 103, post-apocalyptic 69)`, with the concept keyword as the primary classifier.

- **My decision:** Trace back to Decision 006, HERMES suggested these 2 keywords would be more suitable and will be able to collect true data from Steam and Twitch. Hence I decided to replace “Indie” with these 2 keywords. 
- **How I verified it:** The pilot had only 1 of 20 titles carrying “Indie” tag that has successfully collected data (first try of data collection); After changing to “Cyberpunk” and ”Post-apocalyptic” tags, the second try has successfully collected 16 out of 20 titles.
- **What I'd say if asked:** Although “indie” is an existing keyword on Steam website, the keyword only used as game genre instead of a tag related to world setting. This is the reason that HERMES cannot successfully collect related data for the database. In contrast, “Cyberpunk” and “Post-apocalyptic” are related to world setting, hence the keywords can be found and used for data collection.

---

## Decision 010 — Window membership uses the earliest PC date
*The decision:* membership is set by the minimum PC `release_dates` entry, not `first_release_date`.

- **My decision:** I accepted the change because a title's reviews accrue from the day its Steam page opens, so using the 1.0 date would compare a 4-year-old title against a 2-week-old one.
- **How I verified it:** I opened Glitchpunk and Cyber Knights in IGDB myself and saw the two PC dates. I checked that all 100 rows then had a PC date inside 2024-10-09 → 2026-10-09.
- **What I'd say if asked:** the frame is defined by Steam exposure, not by release announcements — which is why the first draw of 100 was thrown away.

---

## Decision 011 — A review count of 0 is a valid measurement
*The decision:* amends Decision 004 — zeros are kept as real values.

- **My decision:** Trace back to Decision 004, my original rule was to treat a 0 review count as a missing data. However, I understood that deleting 0s would result in a biased database, so I decided to reverse it and keep 0 as a real measurement.
- **How I verified it:** As mentioned in Decision 004, removing 0s would make my database biased. Hence I kept it. I found out that keeping the 0s would allow the result to range from 0 upward, and using log(1 + review_participation) is the specification that can accommodate them.
- **What I'd say if asked:** Initially, I treated 0s as missing data in order to avoid confusing “no engagement” with “no data”. However, the exposure times showed that this concern was unfounded. Keeping the zeros carries no cost, whereas deleting them would have biased the very comparison I was trying to make.


---

## Decision 012 — The construct is setting, not concept
*The decision:* `concept_category` measures the title's **setting affiliation**; the estimand is restated as a setting contrast.

- **My decision:** The code revealed that my classifier sorts games by their setting instead of the full concept, in which the concepts I drafted would require a gameplay structure, that a keyword can't be detected. I chose to narrow the construct to setting and rename the elements rather than spend the extensive time to redo the frame. So the comparison is a setting contrast.
- **How I verified it:** I read analysis/outputs/doublecoding_agreement_2026-10-10.md and confirmed "Concept A vs Concept B" created confusion row was 0 in both coding passes. I found out that the disagreements were lying in "setting matches, gameplay doesn't", not "wrong concept". I also checked and understood the reason behind "κ = 0.40": raw agreement was 60%, and the shortfall is the classifier never returning "neither".
- **What I'd say if asked:** κ = 0.40 sits at the top of the "fair" band, and I know exactly why. My classifier keys on a setting keyword so it can never say "neither", while the independent coder applying the full concept definition said it 8 times out of 20. There was zero A vs B confusion. The statistic measures precision, not discrimination. That's why I narrowed the construct to setting instead of abandoning the comparison.

---

## Decision 013 — `legacy_port` extended to the main sample
*The decision:* Decision 007's `legacy_port` flag applied to the whole sample, not just the pilot; five titles flagged.

- **My decision:** I extended Decision 007's `legacy_port` flag from the pilot to the whole sample. Created it for one pilot record but did not apply it to where it was needed.
- **How I verified it:** I compared these sample rows' original release date to the window, discovered 5 titles whose original release date predated while their PC release falls inside. For example, Shadow President released at 1993 for MS-DOS originally, got ported onto Steam at 2025. I verified the model was unchanged: the clean dataset diffed 46 → 48 columns with no value altered beyond the five flag notes, and the re-run returned β = −1.43, p = .010 — the same estimates. (The 3.1e-14 in the verification table is a different fact — the two model implementations agreeing — and would read the same whether or not the flag existed.)
- **What I'd say if asked:** The flag is true metadata, not an exclusion. These titles still stand within the window by the rule, only issue is that a 1993 game should not be read as a new release, even with a re-release to Steam at 2025.

---

## Decision 014 — Concept B selected
*The decision:* build the post-apocalyptic scavenger; reject Concept A and the delay option.

- **My decision:** I chose Concept B and rejected Concept A. Measurement estimated that Concept B would product confident points to the Post-apocalyptic setting, while Concept A would be weaker in comparison.
- **How I verified it:** I ran through the estimation before accepting it: β = −1.43 with a 95 % CI of [−2.52, −0.34], as a ratio reaches x0.71, A would be ~29% behind instead of 4x. I checked that 26% of Cyberpunk set titles beat B's median, meaning the median ratio x4.4 would sit below x4.5 minimum detectable effect. This finding results in Concept B came out stronger than Concept A.
- **What I'd say if asked:** The evidence supported the setting half of the concept weakly, and tells me nothing about either gameplay loop. I chose Concept B because this is where the evidence leans and the cost of failure is lower.

---

## Decision 015 — Welch's t added to the sensitivity set
*The decision:* add the two-group test the course itself designates, after finding the project had substituted Mann–Whitney for it without recording the substitution.
- **My decision:** I added Welch's T to the sensitivity set after finding the project used Mann-Whitney test. As the course required me to use Welch's T test, I implemented both tests to solidarize each other.
- **How I verified it:** I asked HERMES to search through all course materials, turns out Mann-Whitney test is not mentioned at all, but Welch's T test is mentioned in Week 4's pdf, therefore I knew it is essential to my project. Welch's T on the log outcome returns p = 0.0066, slightly strong than Mann-Whitney test ran by HERMES.
- **What I'd say if asked:** I have included the Mann-Whitney test ran by HERMES because the data are valid, and support my concepts. I added Welch's T test because the results return slightly stronger, thus I implemented both tests to solidarize each other.

---

## Verification of the agent's work that I performed myself

Beyond the fifteen decisions, record here any check I ran that the agent did not or could not run.

### Spot-check of the main sample (Session 010, 11 Oct 2026)
- **What I did:** opened 6 sampled rows against the live Steam and IGDB pages (`records/spotcheck_session010.md`)
- **What I found:** Crystalfall was stored with 0 reviews while its store page shows 2,166. The agent's own field verification had scored 20/20 because it re-fetched from the same API that produced the error.
- **What followed:** the cause was found (Steam excludes off-topic-flagged reviews from the score count), a sensitivity check confirmed the conclusion held (β −1.432 → −1.423, p .0101 → .0125), and the codebook was corrected.
- **Why it matters:** This might bring confusion why the negative reviews of 2166 were not counted. This is not about negative reviews, but instead it related to the cause that Steam's score count excluded these reviews and flagged as off-topic, not threshold on review sentiment.
- **What I'd say if asked:** As mentioned, Steam flagged these reviews as off-topic, so HERMES counted the review count as 0. I doubled checked it through Steam URL and confirmed these reviews are not fully related to the game itself.

---

## Declaration

I made the decisions above and performed the checks described. I can explain each one, including the two that were later reversed.

- All 15 agent sessions reviewed and signed off — the personal-review requirement is complete.
- This record is my own, kept separate from the agent's log in `logs/agent-execution-log.md`.
- My decision and verification record is complete — all 15 decisions carry my own prose; nothing of the agent's remains in `records/`.

**Signed:** Kwok Tsz Fung  **Date:** 2026-10-17
