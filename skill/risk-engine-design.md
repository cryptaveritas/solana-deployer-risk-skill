# Risk Engine Design: Thresholds, Weighting, and Explainability

## Start From the Action, Not the Score

Before designing the scoring math, decide what *actions* the system needs to support. A typical set:

- **Hard block** — refuse to interact with this token/wallet at all (used by trading bots pre-trade)
- **Warn** — surface a visible risk indicator but allow the action to proceed
- **Flag for review** — silent logging for later human or automated review, no user-facing friction
- **Monitor** — add to a watchlist for future activity, no current action

Design your score thresholds around these actions, not the other way around. A common mistake is picking a threshold (e.g. "score >= 65 = high risk") arbitrarily and only later checking what that threshold actually blocks in practice. Validate threshold choices against real, known-good and known-bad examples before shipping — see the worked example below.

## Worked Example: A Threshold That Looked Right and Wasn't

A risk engine used `score >= 65` as its hard-block threshold. USDC — issued by Circle, one of the most scrutinized stablecoins in the industry — scored 80 and got hard-blocked, because Circle deliberately keeps mint and freeze authority active for regulatory compliance reasons. The engine was correctly detecting "mint authority enabled" as a contract-level risk signal; it was incorrectly treating that signal as disqualifying in isolation, without considering that some categories of legitimate token (stablecoins, in particular) have valid reasons for that configuration.

The fix wasn't just raising the number — it was recognizing that a single contract-level signal should rarely hard-block on its own. Hard blocks should require either an extremely high-confidence single signal (a known scam address, for instance) or multiple independent signals agreeing.

**Lesson: before shipping a threshold, run it against a handful of known-legitimate high-profile tokens. If any of them get blocked, your threshold or your signal weighting is wrong — not the test case.**

## Weighting Signals: Additive vs. Multiplicative

Two common approaches:

**Additive (simplest, most explainable):**
```
score = base + sum(signal_weights for each triggered signal)
```
Easy to reason about, easy to explain ("here's exactly which signals added how many points"), but can produce false negatives when many individually-weak signals should compound more than addition allows.

**Multiplicative / Bayesian-style:**
More accurately models "many weak signals together are stronger evidence than their sum," but is significantly harder to explain to a downstream consumer ("why is this 87 and not 75?"). Reserve this for systems where explainability is explicitly not a requirement.

**Recommendation: start additive.** It's debuggable, and you can audit exactly why any given score was produced by reading the signal list. Move to a more sophisticated model only once you have enough labeled data to validate that the more complex model is actually more accurate, not just more impressive-looking.

## Separate Contract Risk From Deployer Risk in Your Output

Even if your final score combines both, expose them separately in the response payload:

```
{
  score: 70,
  risk_class: "HIGH",
  signals: {
    // contract-level
    mint_authority: true,
    freeze_authority: true,
    lp_locked: false,
    // deployer-level (separate namespace)
  },
  deployer_profile: {
    archetype: "WALLET_FACTORY",
    confidence: 0.95,
    matched_signals: [...]
  }
}
```

This matters because a downstream consumer (a trading bot, a launchpad's screening flow) might legitimately want to weight these differently than you did, or might want to display them as separate risk dimensions rather than one number. Don't force your weighting decision onto every consumer by collapsing the distinction before it leaves your API.

## Cross-Reference External Signal Sources — Disagreement Is Information

If you have access to other risk tools' output (contract scanners, graph-based insider-network detectors), don't just average their score with yours. **Surface disagreement explicitly.** If your behavioral classifier flags a deployer as high-risk but a contract scanner says the token is clean, that disagreement is itself a meaningful signal — it usually means the risk is in the deployer's history, not in this specific token's code, which is exactly the gap deployer-risk analysis is meant to fill.

```
{
  external_signals: {
    contract_scanner: { risk_level: "safe" },
    graph_analyzer: { risk_level: "danger", reason: "high holder concentration" }
  }
}
```

Don't silently resolve this disagreement into a single blended number without telling the consumer it happened.

## Performance: Cache Aggressively, But Cache the Right Thing

On-chain risk computation typically requires multiple RPC calls (account info, transaction history pagination, holder analysis) and can take seconds. Cache the *computed result* per token/wallet with a short TTL (minutes, not hours — on-chain state changes), not the raw RPC responses. A 5-minute cache turns a 10-15 second cold computation into a sub-second response for repeat queries, which matters enormously for any consumer doing repeated checks (a trading bot polling the same token, for instance).

Make cache hits visible in the response (`_cached: true`) during development — it's the fastest way to verify your caching layer is actually being hit rather than silently bypassed.
