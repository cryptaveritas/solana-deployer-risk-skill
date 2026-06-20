# Common Pitfalls: Real Bugs From a Production Deployer-Risk System

These are documented incidents from running a deployer-risk classification system on Solana mainnet — not hypothetical examples. Each one passed code review and initial testing before being caught.

## Pitfall 1: Non-Deterministic Creator Detection

**Symptom:** Three consecutive requests for the same token returned three different "deployer" addresses.

**Root cause:** The algorithm paginated a token's transaction history backward to find the genesis transaction, using a hard cap on the number of pagination batches:

```javascript
const MAX_BATCHES = 3;
for (let i = 0; i < MAX_BATCHES; i++) {
  const sigs = await rpc('getSignaturesForAddress', [mint, { limit: 1000, before: lastSig }]);
  if (sigs.length < 1000) break; // reached genesis
  lastSig = sigs[sigs.length - 1].signature;
}
```

For tokens with more than 3,000 transactions, the loop exited at the batch cap, not at genesis. The "oldest transaction in the batch we happened to stop at" was reported as the creation transaction — and which batch the loop stopped at depended on the pagination state, which is not guaranteed stable across separate API calls.

**Fix:** Raise the batch cap to a value appropriate for the actual domain (10,000+ transactions covers the overwhelming majority of memecoin-scale tokens), and treat the cap as a safety valve, not the expected termination condition. For domains where transaction counts can be arbitrarily large, replace the batch cap entirely with a timeout-based termination and an explicit `reliable: false` flag on results that hit the timeout rather than reaching true genesis.

**Generalizable lesson:** Any algorithm that "looks for the first/oldest X" via reverse pagination needs an explicit, tested answer to "what happens when there are more than N pages." A hardcoded small batch limit is almost always a placeholder that was never revisited after initial development against small test cases.

## Pitfall 2: The Allowlist That Wasn't

**Symptom:** Funding-pattern analysis (designed to exclude legitimate exchange/bridge funding from suspicious-cluster detection) was silently doing nothing for 3 of 4 reference addresses.

**Root cause:**
```javascript
const BRIDGE_ADDRESSES = new Set([
  'BLZRi6frs4X4DNLw56waFf6jNav84j6bKrikoZejset5', // real address
  'debridge...',  // placeholder, never replaced
  'worm...',      // placeholder, never replaced
  'binance...',   // placeholder, never replaced
]);
```

The code compiled, ran, and produced plausible-looking output. No test caught it, because no test asserted against a real Wormhole/Binance funding pattern — the tests that existed used the one real address in the list.

**Fix:** Replace every placeholder with a verified real address from an independent source (block explorer or official documentation). More importantly: **add a test that specifically exercises each entry in any security-relevant allowlist/denylist**, asserting the expected behavior against real on-chain data for that specific address. A list with no per-entry test coverage will silently rot.

**Generalizable lesson:** Security-relevant reference data (allowlists, denylists, known-address sets) needs the same test rigor as logic code. "The function that consumes the list works" is not the same claim as "every entry in the list is correct," and only testing the former lets the latter silently fail.

## Pitfall 3: Duplicate Service Registration Under Load

**Symptom:** No symptom in development or light testing — this one was caught by code review, not by observed failure, which is itself the lesson.

**Root cause:**
```typescript
// feature.module.ts
@Module({
  providers: [DatabaseService],
  exports: [DatabaseService],
})
export class FeatureModule {}

// app.module.ts
@Module({
  imports: [FeatureModule],
  providers: [DatabaseService], // duplicate — creates a second instance
})
export class AppModule {}
```

`DatabaseService` held a PostgreSQL connection pool. The duplicate registration meant two independent pools were created, silently doubling the effective connection count under any load — with no error, warning, or test failure, because both instances functioned correctly in isolation.

**Fix:** Remove the duplicate from the consuming module; rely solely on the exported provider from the feature module.

**Generalizable lesson:** Dependency injection frameworks generally do not warn about duplicate registration of a service across modules — they just create independent instances. For any service holding a pooled or rate-limited external resource, this is a latent capacity bug that will only manifest under production load, by which point it's a 3am incident rather than a code review comment.

## Pitfall 4: Threshold False Positive on a High-Profile Legitimate Token

**Symptom:** USDC scored 80 and was hard-blocked by a `score >= 65` threshold.

**Root cause:** Circle (USDC's issuer) deliberately keeps mint and freeze authority active on USDC for regulatory compliance reasons. A risk engine correctly detected "mint authority enabled" as a contract-level signal and added points for it — but the threshold treated that single signal as disqualifying on its own, without accounting for legitimate reasons a token might keep those authorities active.

**Fix:** Raised the threshold and, more importantly, restructured the logic so single contract-level signals rarely hard-block alone — hard blocks require either a known-bad address match or multiple independent signals agreeing.

**Generalizable lesson:** Before shipping any threshold in a risk system, run it against a small set of known-legitimate high-profile examples in your domain, not just known-bad ones. If a clearly legitimate, well-known entity gets blocked, the threshold (or the underlying signal logic) is wrong — adjust it before adjusting your assumptions about the test case.

## Pitfall 5: Sentinel Values Treated as Real Data

**Symptom:** Tokens for which "age" couldn't be reliably computed (because pagination hit a limit before reaching genesis) reported an age of 9999 hours — and downstream logic treated 9999 as a real, very-old-token signal, when it actually meant "unknown."

**Root cause:** The sentinel value used to represent "couldn't compute this" was numerically indistinguishable from a real (if implausible) value, and no `reliable` flag accompanied it through the pipeline.

**Fix:** Attach an explicit reliability flag to every signal that can fail to compute, and have downstream logic check the flag before using the value — never infer reliability from the magnitude of the value itself.

**Generalizable lesson:** Any time a computation has a failure mode that returns a fallback/sentinel value rather than throwing, that sentinel needs an explicit accompanying flag. "The number looks unusual" is not a reliable way to detect "the number is a fallback," especially once a few signals start composing into a single score.

## Pitfall 6: Correlated Signals Double-Counted as Independent

**Symptom:** A regulated stablecoin issuer's token scored as HIGH risk purely from holding mint and freeze authority — even after fixing Pitfall 4's threshold issue, the underlying score itself remained inflated.

**Root cause:** Mint authority active and freeze authority active were each scored as independent risk signals (+20 each). But these two facts are not independent — both stem from the same underlying condition: the issuer retained administrative control over the token. Treating correlated signals as if they were statistically independent double-counts a single underlying fact, inflating the score beyond what the actual risk picture warrants.

```javascript
// Before: treats two correlated facts as independent evidence
if (mintAuthorityActive) score += 20;
if (freezeAuthorityActive) score += 20;
// A regulated issuer retaining both authorities for the same compliance
// reason gets +40 -- as if two separate risk factors were found.
```

**Fix:** Two complementary approaches, in order of effort:

1. **Known-issuer allowlist.** Verify the actual mint/freeze authority *address* (not just whether it's set) against a list of known legitimate issuers, sourced from direct on-chain queries — never from third-party articles (see Pitfall 2: verify against an independent, primary source). A regulated issuer's authority address is public and stable; checking it costs one RPC call and one Set lookup.

```javascript
const KNOWN_ISSUER_AUTHORITIES = new Set([
  'BJE5MMbqXjVwjAF7oxwPYXnTXDyspzZyt4vwenNw5ruG', // USDC mint authority
  // verified via getAccountInfo RPC call, not a blog post
]);
if (mintAuthorityActive && !KNOWN_ISSUER_AUTHORITIES.has(mintAuthorityAddress)) {
  score += 20;
}
```

2. **Correlation-aware weighting** (deeper fix, for the general case beyond any allowlist). When two signals are known to be correlated rather than independent, the second signal should contribute less than the first, not an equal additional penalty — reflecting that it's mostly confirming the same underlying fact rather than adding new information.

**Generalizable lesson:** Before adding two signals together as if independent, ask whether they could share a common cause. "Mint authority active" and "freeze authority active" share a cause (issuer retained control). "Fresh wallet" and "no prior transaction history" share a cause (new wallet). Stacking correlated signals as independent additions is a subtle but common scoring bug — it passes every unit test (each signal individually computes correctly) while still producing an inflated, double-counted final score.
