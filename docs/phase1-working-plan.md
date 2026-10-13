# Phase 1 Working Plan

**Status: FROZEN 2026-10-10.** The analysis plan is locked from this date; any post-freeze change is recorded as exploratory in `docs/decision-log.md`.

> **Post-freeze clarification (Decision 012, 2026-10-10).** Concept A and Concept B below are **product concepts** — a setting *and* a play structure. The variable measured, `setting_category`, captures the **setting** half only (the IGDB concept keyword), because that is what the frame can be drawn on. The contrast compares **cyberpunk-set** against **post-apocalyptic-set** titles; gameplay mechanics are not measured and no claim about them is made. See Entry 012 and `analysis-model.md` §3.

**Decision-maker:** Kwok Tsz Fung (student PM). I approve every dataset, model change, and output before it is final.

---

## Research question

Over the last 2 years of PC releases (Oct 2024–Oct 2026), do games built around two very different hooks: Concept A (cyberpunk mercenary action) and Concept B (post-apocalyptic scavenger treasure-hunt), draw different levels of player review activity? And if the numbers diverge, is that about the setting, or specific genre and gameplay mechanics?

This is an association question: whether these narrative/setting choices co-occur with higher engagement, not a claim that a feature causes it.

---

## Conceptual rationale and literature

Player review volume is a central engagement signal: on Steam, review counts rank a title's commercial performance alongside followers and concurrent players (Ma, 2025). If review participation tracks engagement, comparing it across the two archetypes shows which direction attracts a larger, more vocal audience.

Both concepts differ mainly in setting, and the literature suggests setting is where players invest. Cyberpunk worlds engage through identity work: in *Cyberpunk 2077* players negotiate their own sense of self through the protagonist (Viegas, 2025) — supporting Concept A's premise that a cyberpunk Hong Kong identity strand can generate engagement. Post-apocalyptic worlds resonate because ruined settings act as safe spaces for processing present-day anxieties, framed through heroism and hope (Pérez-Latorre, 2019), supporting Concept B's treasure-hunt framing. Both are nonetheless crowded, competitive genres.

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

In a cyberpunk-themed future Hong Kong, a mercenary named Alex steals top-secret hardware from the corporation "ASA TECH" and is hunted across the city. He must deliver it to ASA TECH's rival, "BioUnited" — but when the escape goes wrong, he has to use it to "upgrade" himself, ultimately becoming a monster.

### Target user

Players aged 12 and above.

### User need

Players who enjoy a linear narrative and want a distinctive perspective on a futuristic Hong Kong through classic 16-bit action gameplay — experiencing nostalgia and replaying to find more.

### Core gameplay loop

Alex escapes the building and runs the streets and alleys dodging bullets, fights a group of ASA TECH guards, then reaches a boat and escapes. Losing the full health bar fails the mission.

### Why this concept is different

Most games set in Hong Kong adapt neither a cyberpunk theme nor 16-bit gameplay. Concept A pairs a surreal, nostalgic atmosphere with the reimagined Hong Kong the West tends to fantasise.

---

## Concept B

### Game concept

In a post-apocalyptic future Hong Kong, a scavenger named Alex trades salvaged metal for rations and goods. He finds a relic from the 1980s tied to his long-lost bloodline, ultimately unfolding its secret.

### Target user

All ages.

### User need

Players who enjoy semi-linear, low-pressure exploration of a post-apocalyptic Hong Kong through 16-bit puzzle-solving and parkour — exploring a city-hunt world and replaying to find more secrets and easter eggs.

### Core gameplay loop

Alex walks a ruin until a dead end, where a rusty metal locket lies on the floor. He opens it: an old photo with a faded figure, and names on the back — one of them his own nickname.

### Why this concept is different

No full game sets a treasure-hunt loop in a post-apocalyptic future Hong Kong. *Tomb Raider* and *Uncharted* earned consistent reputations on that loop; importing it into a post-apocalyptic world, with secrets to discover, carries real potential.

---

## Prototype boundary and success criteria

**Prototype boundary (provisional):** one short playable 16-bit level demonstrating the selected concept's core loop end-to-end — move, encounter, resolve, reach an endpoint — with restart. Not a full game.

**Practical success criteria:** the analysis yields an interpretable estimate with a defensible 95% confidence interval for the concept contrast; the selected concept is supported by that estimate, the literature, and stated assumptions; the rejected alternative is explicitly named. A non-significant result still counts — it informs the decision rather than failing the study.

---

## References

Ma, J. (2025). Unveiling success drivers in gaming: A machine learning study across Steam, Twitch, and Metacritic. *International Journal of Computer Games Technology, 2025*, 5776632. https://doi.org/10.1155/ijcg/5776632

Pérez-Latorre, Ó. (2019). Post-apocalyptic games, heroism and the Great Recession. *Game Studies, 19*(3). https://gamestudies.org/1903/articles/perezlatorre

Viegas, A. F. (2025). From player to posthuman: Subjectivity and meaning-making in Cyberpunk 2077. *Games and Culture*. https://doi.org/10.1177/15554120251408707

*(Also collected in `docs/reference.md`.)*
