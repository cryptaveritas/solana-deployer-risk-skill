# Archetype Methodology: Interpretable Deployer Classification

## The Core Problem

Most risk-scoring systems collapse everything into a single number: "risk score 87." This is fast to build and impossible to act on. A score of 87 tells you *that* something is risky, not *why* — and "why" is what a trader, a launchpad, or a wallet actually needs to make a decision.

The fix is classifying deployers into **named, interpretable archetypes** instead of (or in addition to) a single score. An archetype like `ROTATION_OPERATOR` or `WALLET_FACTORY` carries information a number doesn't: it tells you the *shape* of the risk, which tells you what to check next.

## Why Archetypes Beat Single Scores

| Single Score | Named Archetype |
|---|---|
| "Risk: 87" | "ROTATION_OPERATOR — deployed 40+ tokens through a rotating set of 3 funding wallets" |
| Opaque — no actionable detail | Tells you exactly what pattern was matched |
| Hard to debug false positives | You can inspect which signals fired and dispute them |
| One-size-fits-all threshold | Different archetypes warrant different responses (block vs. flag vs. monitor) |

## Designing Your Own Archetype Set

Don't start with the categories. Start with the **questions a downstream user actually asks**:

- "Has this wallet done this before?" → repeat-offender archetypes
- "Is this one person pretending to be many?" → sybil/factory archetypes
- "Is this a legitimate team with no track record yet?" → neutral/unknown archetypes
- "Is this wallet professionally run (multiple successful projects)?" → low-risk professional archetypes

A reasonable starting set (adapt to your domain — this is illustrative, not gospel):

1. **High-volume repeat deployer** — wallet has created an unusually large number of tokens with short lifespans
2. **Funding rotation pattern** — deployer cycles through multiple funding sources to obscure a single origin
3. **Fresh wallet, no history** — newly funded wallet with zero prior on-chain activity (neutral, not automatically high-risk — most legitimate first-time founders look like this too)
4. **Wallet cluster / factory pattern** — evidence that one entity controls many wallets that look independent
5. **Established professional** — track record of multiple tokens that didn't get abandoned or rugged
6. **Insufficient data** — explicitly model "we don't know yet" as its own category. Forcing a verdict on thin data is worse than admitting uncertainty.

## Confidence Is Not Optional

Every archetype assignment needs a **confidence value**, not just a label. A classification based on 3 data points and one based on 300 should never look the same to a downstream consumer.

```
{
  "archetype": "ROTATION_OPERATOR",
  "confidence": 0.4,      // low — don't hard-block on this alone
  "matched_signals": ["fresh_wallet", "no_visible_funding"]
}
```

Low-confidence high-risk classifications should *flag*, not *block*. Reserve hard blocks for high-confidence matches on multiple independent signals.

## Matched Signals: Show Your Work

Don't just output the archetype — output *which specific signals* triggered it. This does three things:

1. **Debuggability** — when a classification is wrong, you can see exactly which signal misfired
2. **Trust** — a downstream user can evaluate the reasoning, not just accept a verdict
3. **Composability** — different consumers can weight signals differently without you rebuilding the model

```
matched_signals: [
  "tokens_created_500_plus",
  "signatures_3000_plus",
  "no_visible_funding",
  "split_init_pattern"
]
```

Each signal name should be self-explanatory enough that someone unfamiliar with your system can guess roughly what it means.

## Pitfall: Archetype Definitions Drift

If your archetype boundaries aren't precisely defined and tested, they drift as you add data — the same wallet might classify differently across pipeline runs with no code change, just because the underlying distribution shifted. Treat archetype boundary definitions as something that needs explicit versioning, the same way you'd version an API contract or a database schema. Tag every classification with the methodology version that produced it.

## What NOT to Do

- **Don't conflate contract risk with deployer risk.** A deployer with a clean history launching a token with mint authority still enabled is a *contract* risk finding, not a *deployer* risk finding. Keep these signals separate in your output even if you combine them into a final score.
- **Don't let archetype count explode.** More than ~8-10 archetypes usually means you're encoding individual signals as categories instead of finding genuine behavioral clusters. If two archetypes only differ by one signal, they're probably the same archetype.
- **Don't treat "fresh wallet" as automatically high-risk.** Every legitimate first-time founder looks identical to a scammer's fresh wallet at the moment of deployment. This is a real limitation, not a solved problem — be honest about it in your confidence scores rather than papering over it.
