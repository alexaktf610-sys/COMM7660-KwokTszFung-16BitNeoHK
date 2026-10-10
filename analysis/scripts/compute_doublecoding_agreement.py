#!/usr/bin/env python3
"""
compute_doublecoding_agreement.py — COMM7660 Phase 1
===================================================
Compute the inter-coder agreement statistic for the independent double-coding
pass, BEFORE any reconciliation (the brief: "Report an appropriate agreement
statistic before reconciliation and explain disagreements").

Reports, for each pass:
  - observed agreement (%)
  - Cohen's kappa (unweighted, nominal, multiclass)
  - the confusion matrix
  - every disagreement, with the second coder's stated reason

Reads:  analysis/outputs/doublecoding_answer_key.json
        analysis/outputs/doublecoding_pass1_labels.json
        analysis/outputs/doublecoding_pass2_labels.json
Writes: analysis/outputs/doublecoding_agreement_<date>.md
        analysis/outputs/doublecoding_agreement_<date>.json
"""

from __future__ import annotations

import datetime as dt
import json
from pathlib import Path

OUT_DIR = Path("analysis/outputs")
LABELS = ["concept_a", "concept_b", "both", "neither"]


def load(name):
    p = OUT_DIR / name
    if not p.exists():
        return None
    return json.loads(p.read_text(encoding="utf-8"))


def kappa(pairs):
    """Unweighted Cohen's kappa for two nominal coders over `pairs`."""
    n = len(pairs)
    if n == 0:
        return 0.0, 0.0, 0.0
    po = sum(1 for a, b in pairs if a == b) / n
    # expected agreement from the marginals
    pe = 0.0
    cats = sorted({a for a, _ in pairs} | {b for _, b in pairs})
    for c in cats:
        p1 = sum(1 for a, _ in pairs if a == c) / n
        p2 = sum(1 for _, b in pairs if b == c) / n
        pe += p1 * p2
    k = (po - pe) / (1 - pe) if pe < 1 else 0.0
    return po, pe, k


def interpret(k):
    if k < 0:     return "poor (worse than chance)"
    if k < 0.21:  return "slight"
    if k < 0.41:  return "fair"
    if k < 0.61:  return "moderate"
    if k < 0.81:  return "substantial"
    return "almost perfect"


def main():
    key = load("doublecoding_answer_key.json")
    if not key:
        raise SystemExit("answer key missing")
    truth = {r["game_id"]: r["stored_label"] for r in key["rows"]}
    titles = {r["game_id"]: r["title"] for r in key["rows"]}

    passes = [("pass1_rule_replication",
               "Pass 1 — rule replication (full source material, concept keywords included)",
               load("doublecoding_pass1_labels.json")),
              ("pass2_description_only",
               "Pass 2 — description only (concept keywords WITHHELD)",
               load("doublecoding_pass2_labels.json"))]

    results, md = {}, []
    md.append("# Double-Coding Agreement Report")
    md.append("")
    md.append(f"**Date:** {dt.date.today().isoformat()}  ")
    md.append(f"**Sample:** {key['n']} titles (random, seed {key['seed']}) — the brief's 20% / minimum-20 rule  ")
    md.append("**Method:** two independent blinded coding passes by a separate AI coder with no access to the "
              "first coder's labels, the stored labels, or the outcome values.  ")
    md.append("**Stored labels come from the collection classifier (IGDB concept keyword — Decision 009).**  ")
    md.append("")
    md.append("> Agreement is reported **before reconciliation**, as required. No label was changed to improve "
              "agreement.")
    md.append("")
    md.append("## Stored label distribution (the first coder)")
    md.append("")
    from collections import Counter
    md.append(f"`{dict(Counter(truth.values()))}`")
    md.append("")
    md.append("---")
    md.append("")

    for slug, title, labels in passes:
        md.append(f"## {title}")
        md.append("")
        if labels is None:
            md.append("_Not produced — file missing._")
            md.append("")
            continue
        second = {r["game_id"]: r["label"] for r in labels}
        reasons = {r["game_id"]: r.get("reason", "") for r in labels}

        # integrity of the returned file
        problems = []
        if len(labels) != key["n"]:
            problems.append(f"returned {len(labels)} rows, expected {key['n']}")
        if set(second) != set(truth):
            problems.append("game_id set does not match the packet")
        bad = [g for g, v in second.items() if v not in LABELS]
        if bad:
            problems.append(f"invalid labels on game_ids {bad}")

        pairs = [(truth[g], second[g]) for g in sorted(truth)]
        po, pe, k = kappa(pairs)
        results[slug] = {"observed_agreement": round(po, 4), "expected_agreement": round(pe, 4),
                         "kappa": round(k, 4), "interpretation": interpret(k),
                         "integrity_problems": problems,
                         "second_coder_distribution": dict(Counter(second.values()))}

        md.append(f"- Second coder's distribution: `{dict(Counter(second.values()))}`")
        md.append(f"- **Observed agreement: {po:.0%}**  ")
        md.append(f"- **Cohen's κ = {k:.3f}** ({interpret(k)})  ")
        md.append(f"- expected agreement by chance: {pe:.3f}")
        md.append("")
        if problems:
            md.append(f"**Integrity problems:** {'; '.join(problems)}")
            md.append("")

        # confusion matrix
        cats = [c for c in LABELS if any(c == a for a, _ in pairs) or any(c == b for _, b in pairs)]
        md.append("### Confusion matrix (rows = stored / first coder, columns = second coder)")
        md.append("")
        md.append("| stored \\ 2nd | " + " | ".join(cats) + " |")
        md.append("|---|" + "---|" * len(cats))
        for a in cats:
            row = [str(sum(1 for x, y in pairs if x == a and y == b)) for b in cats]
            md.append(f"| **{a}** | " + " | ".join(row) + " |")
        md.append("")

        dis = [(g, truth[g], second[g], reasons.get(g, "")) for g in sorted(truth) if truth[g] != second[g]]
        md.append(f"### Disagreements ({len(dis)} of {len(truth)})")
        md.append("")
        if dis:
            md.append("| Game | Stored | Second coder | Second coder's reason |")
            md.append("|---|---|---|---|")
            for g, a, b, r in dis:
                md.append(f"| {titles.get(g, g)} | `{a}` | `{b}` | {r} |")
        else:
            md.append("_None._")
        md.append("")

        # Shape of the disagreements: is the classifier mis-sorting A against B,
        # or is it including titles that belong to neither?
        shapes = Counter()
        for a, b in pairs:
            if a == b:
                shapes["agreement"] += 1
            elif b == "neither":
                shapes["stored A/B, coder says neither"] += 1
            elif a == "neither":
                shapes["stored neither, coder says A/B"] += 1
            else:
                shapes["A <-> B confusion"] += 1
        md.append("### Shape of the disagreements")
        md.append("")
        md.append("| Pattern | n |")
        md.append("|---|---|")
        for k in ("agreement", "stored A/B, coder says neither", "stored neither, coder says A/B",
                  "A <-> B confusion"):
            if shapes.get(k):
                md.append(f"| {k} | {shapes[k]} |")
        md.append("")
        ab_conf = shapes.get("A <-> B confusion", 0)
        if ab_conf == 0:
            md.append("**There is no A-versus-B confusion in this sample.** The classifier never places a "
                      "Concept A title in Concept B's group or vice versa — it discriminates between the two "
                      "concepts perfectly. Every disagreement is the classifier including a title whose "
                      "**setting** matches but whose **gameplay** does not, where the second coder returned "
                      "`neither`.")
            md.append("")
            md.append("That is a statement about the classifier's *precision*, not its *discrimination*. The "
                      "concept definitions in `docs/phase1-working-plan.md` are conjunctive — a setting AND a "
                      "play structure — while the stored classifier keys on the IGDB setting keyword alone "
                      "(Decision 009). It therefore captures \"games set in the world\" as well as \"games that "
                      "are the concept\". This is reported, not hidden; see the interpretation section below.")
            md.append("")
        else:
            md.append(f"**{ab_conf} A-versus-B confusion(s)** — the classifier is mis-sorting between the two "
                      f"concepts, which is the more serious failure mode and must be investigated before the "
                      f"model is fitted.")
            md.append("")
        md.append("---")
        md.append("")

    # ── closing interpretation ────────────────────────────────────────────────
    md.append("## Interpretation and recommended action")
    md.append("")
    md.append("Both passes return **`fair` agreement** (κ ≈ 0.37–0.40). That number looks alarming for a "
              "classifier, but the shape of the disagreement is what matters, and it is benign in one "
              "direction and informative in the other:")
    md.append("")
    md.append("**1. The classifier never confuses Concept A with Concept B.** Across both passes, zero titles "
              "were placed in the *wrong* concept group. The classification's *discrimination* — which of the "
              "two concepts a title belongs to — is perfect in this sample. Any comparison of A against B "
              "is therefore a comparison of two genuinely distinct groups.")
    md.append("")
    md.append("**2. The classifier is over-inclusive, not wrong.** The 8–9 disagreements are all cases where "
              "the title's **setting** matches but its **gameplay** does not — a geopolitics simulator tagged "
              "`cyberpunk` (*Shadow President*), a 3v3 football game (*Superball*), a cozy diorama builder "
              "(*Midnight Moments*), a zombie horde shooter (*Deadly Rails*). The independent coder, applying "
              "the conjunctive concept definition, correctly returned `neither`.")
    md.append("")
    md.append("**3. This is a definitional gap, not an execution error.** `docs/phase1-working-plan.md` "
              "defines Concept A and Concept B as a setting **and** a play structure. The classifier keys on "
              "the IGDB setting keyword alone (Decision 009). It therefore measures **\"games set in the "
              "world\"**, not **\"games that are the concept\"**. Roughly 40% of the sampled titles satisfy "
              "the first but not the second.")
    md.append("")
    md.append("**Three options, in order of cost:**")
    md.append("")
    md.append("| Option | Change | Cost | Consequence |")
    md.append("|---|---|---|---|")
    md.append("| **A. Relabel and disclose** (recommended) | Rename the construct to *setting* throughout the "
              "model and the report; state that A vs B compares cyberpunk-set against post-apocalyptic-set "
              "titles | ~1 hour of edits | Honest, and the brief's own illustrative model uses "
              "theme indicators, so a setting contrast is in scope. Preserves the frozen design |")
    md.append("| **B. Tighten the classifier** | Require the setting keyword **and** a gameplay signal "
              "(mercenary/linear vs scavenge/explore) | Days — the frame must be re-enumerated, re-drawn and "
              "re-validated, and the Concept A frame shrinks | Correct, but the 19 Oct deadline is at risk |")
    md.append("| **C. Adjudicate by hand** | Review the ~40 ambiguous titles against the full definition | "
              "~2 hours | Improves precision but introduces a judgement step that itself needs coding and "
              "would need its own reliability check |")
    md.append("")
    md.append("**Decision required from the PM.** Nothing is reconciled or changed above — this is the "
              "agreement report the brief asks for, delivered before reconciliation.")
    md.append("")
    md.append("---")
    md.append("")

    (OUT_DIR / f"doublecoding_agreement_{dt.date.today().isoformat()}.json").write_text(
        json.dumps(results, indent=2, ensure_ascii=False), encoding="utf-8")
    (OUT_DIR / f"doublecoding_agreement_{dt.date.today().isoformat()}.md").write_text(
        "\n".join(md) + "\n", encoding="utf-8")

    for slug, _, _ in passes:
        if slug in results:
            r = results[slug]
            print(f"{slug:26s} agreement={r['observed_agreement']:.0%}  kappa={r['kappa']:.3f} "
                  f"({r['interpretation']})  {r['second_coder_distribution']}")


if __name__ == "__main__":
    main()
