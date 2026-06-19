# On-Chain Signals: What Actually Predicts Deployer Risk

## Signal Categories

Deployer risk signals fall into roughly four categories. Most teams over-invest in the first and under-invest in the other three.

### 1. Contract-level signals (the table stakes)

These are checked by every existing tool (GoPlus, RugCheck, etc.) — don't reinvent this layer, consume it via API where possible.

- Mint authority status (enabled/disabled)
- Freeze authority status
- LP lock / burn status
- Holder concentration (top 1 / top 3 / top 10 percentage)

**Signal value: high, but commoditized.** Every serious actor in this space already checks these. They're necessary, not differentiating.

### 2. Deployer history signals (where the real differentiation lives)

This is the layer most tooling skips because it requires tracking a *wallet* across *many* tokens over time, not just analyzing one token in isolation.

- **Total tokens created** by this deployer address
- **Token lifespan pattern** — do this deployer's tokens typically survive, or get abandoned within hours?
- **Funding source** — where did the deployer wallet get its initial SOL? Fresh wallet with no history, funded from a known exchange, or funded from another wallet with its own history?
- **Funding rotation** — does the same underlying entity cycle through multiple "fresh" funding wallets to look like different deployers?

These signals require pagination through a wallet's transaction history. The single most common implementation bug here is **non-deterministic creator detection**: pagination logic that hits an arbitrary batch limit and returns different "first transaction" results across runs, because it never actually reaches genesis. Always verify your pagination terminates at *true* genesis (a signature count below your page size), never at an arbitrary batch cap. See `common-pitfalls.md` for a real-world example of this bug.

### 3. Behavioral / timing signals

Patterns in *how* a token launch unfolds, not just static facts about the contract.

- **Bundle / Block-0 concentration** — what percentage of early buyers are bundled into the deployment transaction itself or the immediately following block? High concentration here indicates coordinated insider buying, not organic demand.
- **Burner wallet farming** — are a large fraction of early holders wallets with no prior transaction history and no activity after the initial buy? This pattern indicates fabricated holder counts.
- **Insider funding clusters** — do multiple "independent" early holders trace back to the same funding wallet? (Requires checking the *funder* of each top holder, not just the holder itself.)
- **Identical-amount sniping** — multiple wallets buying suspiciously identical amounts in the same block, indicating bot coordination rather than organic interest.

### 4. Network / cluster signals

- **Wallet factory detection** — evidence that one entity controls many wallets that present as independent deployers (similar creation timing, similar funding patterns, similar token templates).
- **Known service exclusion** — before flagging shared funding as suspicious, exclude known exchange hot wallets and bridge addresses. Without this exclusion list, you'll generate false positives on every token whose early buyers happen to fund through the same CEX withdrawal address — which is extremely common and not suspicious on its own.

## Signal Reliability Is Not Uniform — Model It Explicitly

Not every signal can always be computed reliably. RPC pagination can hit limits before reaching genesis. External APIs (DEX liquidity data, for instance) can be temporarily unavailable. A signal computed from incomplete data is not the same as a signal computed from complete data, even if the resulting value looks identical.

Attach a `reliable: boolean` (or confidence float) to each signal computation, not just to the final archetype. This lets your risk engine downweight or omit unreliable signals instead of treating a default/fallback value as a real finding.

```
{
  tokenAgeHours: 9999,        // sentinel value
  tokenAgeReliable: false,    // <- this is what tells you 9999 is "unknown," not "ancient"
}
```

Without the reliability flag, a sentinel value like 9999 silently gets treated as a real, extreme data point by anything downstream — which is exactly backwards.

## Signals That Look Useful But Usually Aren't

- **Total transaction count alone**, without distinguishing transaction *type*. A wallet with 3,000 signatures from routine token transfers looks identical, by this metric alone, to a wallet with 3,000 signatures from launching 750 tokens. Always pair volume signals with a breakdown of what the transactions actually were.
- **Wallet age alone.** An old wallet that's been dormant for two years and just became active again carries different risk than an old wallet with continuous activity. Raw age without an activity-density signal is close to noise.
- **Social signals as a primary input.** Twitter follower counts, Telegram member counts, and similar off-chain metrics are trivially manipulable and shouldn't carry meaningful weight in an on-chain risk engine. They're acceptable as a tertiary tiebreaker, never as a primary signal.
