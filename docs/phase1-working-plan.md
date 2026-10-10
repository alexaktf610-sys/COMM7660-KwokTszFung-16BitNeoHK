# Phase 1 Working Plan

**Status: FROZEN 2026-10-10.** The analysis plan is locked from this date. Any post-freeze change is recorded as exploratory in `docs/decision-log.md`.

> **Post-freeze clarification (Decision 012, 2026-10-10).** Concept A and Concept B as described below are **product concepts** — a setting *and* a play structure. The variable actually measured in the analysis, `setting_category`, captures the **setting** half only (the IGDB concept keyword), because that is what the sampling frame can be drawn on. The analytic contrast compares **cyberpunk-set** against **post-apocalyptic-set** titles; gameplay mechanics are not measured and no claim about them is made. See `docs/decision-log.md` Entry 012 and `docs/analysis-model.md` §3.

**Decision-maker:** Kwok Tsz Fung (student PM). I approve every dataset, model change, and output before it is final.

---

## Research question

Over the last 2 years of PC releases (Oct 2024–Oct 2026), do games built around two very different hooks: Concept A (cyberpunk mercenary action) and Concept B (post-apocalyptic scavenger treasure-hunt), would draw different levels of player review activity? And if the numbers diverge, is that about the setting, or specific genre and gameplay mechanics?

This is an association question, as a student PM, I'm examining whether these narrative/setting choices co-occur with higher engagement, not claiming a feature causes it.

---

## Conceptual rationale and literature

Player review volume can be a center engagement signal. On Steam, review counts rank a title's commercial performance, followers and concurrent-player counts (Ma, 2025). If the review participation tracks how engaged a player is, then comparing the participation across the 2 concept archetypes, would be a fair way to analyze which direction attracts a larger, more vocal audience.

Both concepts mostly differ from world and narrative setting, and the literature suggested is where players would invest in. Cyberpunk worlds are described as engaging players through identity work, in Cyberpunk 2077 players continuously negotiate their own sense of self through the protagonist (Viegas, 2025), in which it supports Concept A's premise that a cyberpunk Hong Kong identity strand can generate engagement. Post-apocalyptic worlds, by contrast, are shown to resonate because ruined world settings act as safe spaces for processing present-day anxieties, framed through heroism and hope (Pérez-Latorre, 2019), supporting Concept B's scavenger treasure-hunt framing.

Together these give a mechanism-level reason to expect both concepts to attract different audiences, while also warning that both are crowded, competitive genres.

---

## Investigation design (summary)

Full specification: `docs/existing-games-comparison-plan.md`.

| Element | Value |
|---|---|
| Population | PC games on Steam |
| Sampling frame | IGDB API (discovery) → Steam public endpoints (outcomes) |
| Period | released 2024-10-09 → 2026-10-09 (24 months) |
| Unit of analysis | one game |
| Outcome | `review_participation` (Steam total review count) |
| Predictors | concept category, `world_setting`, `game_structure`, `main_gameplay`, `primary_genre`, release age |
| Sample | pilot n = 20 (complete); analysis target n = 100 |
| Provisional model | `log(1 + review_participation) = β₀ + β₁·concept + β₂·release_age + ε` |
| Source permissions | IGDB (free non-commercial, Twitch OAuth) + public Steam JSON endpoints — see `docs/source-access-manifest.md` |

---

## Concept A

### Game concept

In a cyberpunk themed future Hong Kong, a mercenary called Alex is fighting his way to become a wealthy and famous individual. In one night, he stole a top secret hardware from a top-tier corporation called "ASA TECH", attracting multiple parties to chase him down. Alex's objective is to deliver this software to "BioUnited", "ASA TECH"'s main rivalry. During the escape, something went wrong and Alex has to use this hardware to "upgrade" himself, but ultimately become a monster.

### Target user

Players aged 12 and above

### User need

Players who enjoy a linear narrative and desire an unique perspective to explore a futuristic Hong Kong, through classic 16-bit action gameplay. So that players can experience a nostalgia agency and replay the game to discover more fun.

### Core gameplay loop

Start from Alex stole the hardware and escaped the building. Alex will need to run through streets and alleys while dodging bullets. In one turn, he runs into a group of ASA TECH guard, he needs to fight them. After knocking down all guards, Alex gets on a sailing boat and finally escaped. Losing all health bar will mean failure of the mission.

### Why this concept is different

Most existing games that set in Hong Kong are not adapting Cyberpunk theme, and not in 16-bit style of gameplay. Concept A combines a surreal and nostalgic atmosphere that could bring out the reimagined Hong Kong that western world always fantasise.

---

## Concept B

### Game concept

In a post-apocalypse themed future Hong Kong, a scavenger named Alex is savaging metal parts in exchange for ration and trade goods. One day, he found a old relic from 1980s, this relic seems to be related to him and his long lost bloodline memory. Ultimately unfolding all secret of his bloodline.

### Target user

All ages

### User need

Players who enjoy a semi-linear gameplay with low-pressure way to explore a post-apocalypse Hong Kong, through classic 16-bit puzzle-solving and parkour mechanics. So that players can explore a reimagined Hong Kong city-hunt world, and eventually replaying the game to discover more secrets and easter eggs.

### Core gameplay loop

Start from Alex walking around a ruin, turning lefts and rights until a dead-end. There is a rusty metal locket lying on the floor, Alex picked it up and opened it. A old photo is shown but the person figure is faded. There are names on the back of the photo, one name in particular is Alex's nickname.

### Why this concept is different

Although there are some parts of existing game features a similar perspective of Concept B, there are no full game that set in a post-apocalypse themed future Hong Kong and using treasure hunt style gameplay at the same time. Games like Tomb Raider and Uncharted have gained a consistence good reputation because of its treasure hunt style gameplay, if importing this style into a post-apocalypse world and allowing players to discover secrets and easter eggs, it could have the potential to become successful.

---

## Prototype boundary and success criteria

**Prototype boundary (provisional):** one short playable 16-bit level that demonstrates the selected concept's core loop end-to-end — move, encounter, resolve, reach an endpoint — with restart. Not a full game.

**Practical success criteria:** the analysis yields an interpretable estimate with a defensible 95% confidence interval for the concept contrast; the selected concept is supported by that estimate, the literature, and stated assumptions; the rejected alternative is explicitly named. A non-significant result still counts — it informs the decision rather than failing the study.

---

## References

Ma, J. (2025). Unveiling success drivers in gaming: A machine learning study across Steam, Twitch, and Metacritic. *International Journal of Computer Games Technology, 2025*, 5776632. https://doi.org/10.1155/ijcg/5776632

Pérez-Latorre, Ó. (2019). Post-apocalyptic games, heroism and the Great Recession. *Game Studies, 19*(3). https://gamestudies.org/1903/articles/perezlatorre

Viegas, A. F. (2025). From player to posthuman: Subjectivity and meaning-making in Cyberpunk 2077. *Games and Culture*. https://doi.org/10.1177/15554120251408707

*(Also collected in `docs/reference.md`.)*
