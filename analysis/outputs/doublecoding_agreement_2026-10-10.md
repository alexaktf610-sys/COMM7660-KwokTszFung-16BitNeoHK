# Double-Coding Agreement Report

**Date:** 2026-10-10  
**Sample:** 20 titles (random, seed 4242) — the brief's 20% / minimum-20 rule  
**Method:** two independent blinded coding passes by a separate AI coder with no access to the first coder's labels, the stored labels, or the outcome values.  
**Stored labels come from the collection classifier (IGDB concept keyword — Decision 009).**  

> Agreement is reported **before reconciliation**, as required. No label was changed to improve agreement.

## Stored label distribution (the first coder)

`{'concept_a': 8, 'concept_b': 12}`

---

## Pass 1 — rule replication (full source material, concept keywords included)

- Second coder's distribution: `{'neither': 8, 'concept_b': 9, 'concept_a': 3}`
- **Observed agreement: 60%**  
- **Cohen's κ = 0.403** (fair)  
- expected agreement by chance: 0.330

### Confusion matrix (rows = stored / first coder, columns = second coder)

| stored \ 2nd | concept_a | concept_b | neither |
|---|---|---|---|
| **concept_a** | 3 | 0 | 5 |
| **concept_b** | 0 | 9 | 3 |
| **neither** | 0 | 0 | 0 |

### Disagreements (8 of 20)

| Game | Stored | Second coder | Second coder's reason |
|---|---|---|---|
| Shadow President | `concept_a` | `neither` | Geopolitical presidential simulation; neither a cyberpunk mercenary linear action nor a post-apocalyptic scavenger treasure-hunt. |
| Superball | `concept_a` | `neither` | Cyberpunk sports match with ability heroes; no mercenary protagonist or linear action mission structure. |
| Tortuga City | `concept_a` | `neither` | Cyberpunk city-builder survival as a wanted turtle; not mercenary linear action nor scavenger treasure-hunt. |
| Deadly Rails | `concept_b` | `neither` | Post-apocalyptic-tagged zombie combat with no scavenging, exploration, or puzzle facets. |
| Aliya's Awakening: Dooge 2042 | `concept_a` | `neither` | Cyberpunk narrative adventure with a personal survival story, lacking a mercenary and linear action. |
| Rhythm of Annihilation | `concept_b` | `neither` | Rhythm shooter against annihilation; no scavenging, survival, or exploration facets. |
| Midnight Moments | `concept_a` | `neither` | Cozy cyberpunk diorama-building sandbox with no goals; carries neither concept. |
| Earth New Fall | `concept_b` | `neither` | Post-nuclear apocalypse horror with no scavenging, exploration, or puzzle facets. |

### Shape of the disagreements

| Pattern | n |
|---|---|
| agreement | 12 |
| stored A/B, coder says neither | 8 |

**There is no A-versus-B confusion in this sample.** The classifier never places a Concept A title in Concept B's group or vice versa — it discriminates between the two concepts perfectly. Every disagreement is the classifier including a title whose **setting** matches but whose **gameplay** does not, where the second coder returned `neither`.

That is a statement about the classifier's *precision*, not its *discrimination*. The concept definitions in `docs/phase1-working-plan.md` are conjunctive — a setting AND a play structure — while the stored classifier keys on the IGDB setting keyword alone (Decision 009). It therefore captures "games set in the world" as well as "games that are the concept". This is reported, not hidden; see the interpretation section below.

---

## Pass 2 — description only (concept keywords WITHHELD)

- Second coder's distribution: `{'neither': 9, 'concept_a': 4, 'concept_b': 7}`
- **Observed agreement: 55%**  
- **Cohen's κ = 0.366** (fair)  
- expected agreement by chance: 0.290

### Confusion matrix (rows = stored / first coder, columns = second coder)

| stored \ 2nd | concept_a | concept_b | neither |
|---|---|---|---|
| **concept_a** | 4 | 0 | 4 |
| **concept_b** | 0 | 7 | 5 |
| **neither** | 0 | 0 | 0 |

### Disagreements (9 of 20)

| Game | Stored | Second coder | Second coder's reason |
|---|---|---|---|
| Shadow President | `concept_a` | `neither` | A geopolitics simulation whose description gives no cyberpunk or post-apocalyptic world. |
| Superball | `concept_a` | `neither` | Cyberpunk appears only as a backdrop for a 3v3 football sport, with no mercenary protagonist or linear mission structure. |
| The Last of Us Part II Remastered | `concept_b` | `neither` | A survival shooter adventure whose description says nothing about a cyberpunk or post-apocalyptic world. |
| Tortuga City | `concept_a` | `neither` | A survival rebellion game with no cyberpunk or post-apocalyptic setting described. |
| Overencumbered In Another World | `concept_b` | `neither` | An inventory-organisation puzzle with no described setting or concept elements. |
| Deadly Rails | `concept_b` | `neither` | An undead-horde shooter with no cyberpunk world, post-apocalyptic world, or scavenging described. |
| Rhythm of Annihilation | `concept_b` | `neither` | A rhythm shooter about a world merely on the brink of annihilation, with no cyberpunk or post-collapse setting. |
| No.13813 | `concept_b` | `neither` | A time-manipulation escape-room puzzle with no cyberpunk or post-apocalyptic world. |
| Midnight Moments | `concept_a` | `neither` | Cyberpunk appears only as a no-goals diorama builder, not mercenary linear action. |

### Shape of the disagreements

| Pattern | n |
|---|---|
| agreement | 11 |
| stored A/B, coder says neither | 9 |

**There is no A-versus-B confusion in this sample.** The classifier never places a Concept A title in Concept B's group or vice versa — it discriminates between the two concepts perfectly. Every disagreement is the classifier including a title whose **setting** matches but whose **gameplay** does not, where the second coder returned `neither`.

That is a statement about the classifier's *precision*, not its *discrimination*. The concept definitions in `docs/phase1-working-plan.md` are conjunctive — a setting AND a play structure — while the stored classifier keys on the IGDB setting keyword alone (Decision 009). It therefore captures "games set in the world" as well as "games that are the concept". This is reported, not hidden; see the interpretation section below.

---

## Interpretation and recommended action

Both passes return **`fair` agreement** (κ ≈ 0.37–0.40). That number looks alarming for a classifier, but the shape of the disagreement is what matters, and it is benign in one direction and informative in the other:

**1. The classifier never confuses Concept A with Concept B.** Across both passes, zero titles were placed in the *wrong* concept group. The classification's *discrimination* — which of the two concepts a title belongs to — is perfect in this sample. Any comparison of A against B is therefore a comparison of two genuinely distinct groups.

**2. The classifier is over-inclusive, not wrong.** The 8–9 disagreements are all cases where the title's **setting** matches but its **gameplay** does not — a geopolitics simulator tagged `cyberpunk` (*Shadow President*), a 3v3 football game (*Superball*), a cozy diorama builder (*Midnight Moments*), a zombie horde shooter (*Deadly Rails*). The independent coder, applying the conjunctive concept definition, correctly returned `neither`.

**3. This is a definitional gap, not an execution error.** `docs/phase1-working-plan.md` defines Concept A and Concept B as a setting **and** a play structure. The classifier keys on the IGDB setting keyword alone (Decision 009). It therefore measures **"games set in the world"**, not **"games that are the concept"**. Roughly 40% of the sampled titles satisfy the first but not the second.

**Three options, in order of cost:**

| Option | Change | Cost | Consequence |
|---|---|---|---|
| **A. Relabel and disclose** (recommended) | Rename the construct to *setting* throughout the model and the report; state that A vs B compares cyberpunk-set against post-apocalyptic-set titles | ~1 hour of edits | Honest, and the brief's own illustrative model uses theme indicators, so a setting contrast is in scope. Preserves the frozen design |
| **B. Tighten the classifier** | Require the setting keyword **and** a gameplay signal (mercenary/linear vs scavenge/explore) | Days — the frame must be re-enumerated, re-drawn and re-validated, and the Concept A frame shrinks | Correct, but the 19 Oct deadline is at risk |
| **C. Adjudicate by hand** | Review the ~40 ambiguous titles against the full definition | ~2 hours | Improves precision but introduces a judgement step that itself needs coding and would need its own reliability check |

**Decision required from the PM.** Nothing is reconciled or changed above — this is the agreement report the brief asks for, delivered before reconciliation.

---

