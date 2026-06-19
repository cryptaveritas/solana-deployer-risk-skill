# Security Checklist for Solana Risk / Analytics APIs

A production-tested checklist, organized by where bugs actually hide in this specific kind of system (risk-scoring APIs that accept addresses as input and call external RPC/HTTP services).

## Input Validation

- [ ] **Validate address format before using it anywhere.** Solana addresses are base58, 32-44 characters: `^[1-9A-HJ-NP-Za-km-z]{32,44}$`. Reject anything else with a 400 before it touches any downstream code.
- [ ] **Never interpolate user input into shell commands.** If your architecture calls an external script via `execSync`/`spawn` (common when bridging a TypeScript service to a separate data-fetching script), pass user input as an argument, never interpolated into the command string. A token address from a request parameter going straight into a template-literal shell command is a textbook shell injection vector.
- [ ] **Reject malformed chain identifiers explicitly**, with a clear list of supported values in the error message. An unsupported value should be a `400 Bad Request`, never an uncaught exception that surfaces as `500`.

## Dependency Injection / Service Architecture (NestJS-specific, but the pattern generalizes)

- [ ] **Audit for duplicate provider registration.** If a service is provided in both a feature module and the root module, you get two independent instances with no error or warning from the framework. For any service holding a resource (a database connection pool, in particular), this silently doubles resource usage under load and can exhaust connection limits.
- [ ] **Verify exported providers aren't re-declared at the consumer.** `imports: [FeatureModule]` plus a duplicate entry in the importing module's own `providers` array is the most common version of this bug.

## Threshold and Scoring Logic

- [ ] **Test scoring thresholds against known-legitimate high-profile examples**, not just known-bad ones. A threshold tuned only against scam tokens will often misfire on legitimate edge cases (see `risk-engine-design.md` for a worked example).
- [ ] **Use strict inequality (`>`) rather than `>=`** for hard-block thresholds unless you've deliberately verified the boundary value is intentional. An off-by-one here either over-blocks or under-blocks at exactly the threshold score.

## Data Integrity in Reference Lists

- [ ] **Audit allowlists/denylists for placeholder values.** A list of known bridge/exchange/scam addresses with entries like `'wormhole...'` or `'binance...'` instead of real addresses will compile, run, and silently provide zero actual protection while looking functionally complete. This is the single most dangerous category of bug in this checklist because it produces no errors, no failed tests, and no visible symptom — only a false sense of security.
- [ ] **Verify reference addresses against an independent source** (block explorer, official documentation) rather than trusting a list inherited from elsewhere without re-verification.

## Pagination and Non-Determinism

- [ ] **Verify pagination loops terminate at true completion, not an arbitrary batch cap.** A loop that pages through transaction history with `if (batch.length < pageSize) break` correctly detects the end of history; a loop with only `for (i = 0; i < MAX_BATCHES; i++)` will silently return incomplete (and run-to-run inconsistent) results for any entity whose history exceeds the cap.
- [ ] **Test for determinism explicitly.** Run the same query against the same input multiple times in a row. If a "find the creator" or "find the first transaction" style query returns different results across runs with no underlying data change, you have a pagination or ordering bug, not a quirky edge case — investigate immediately, this will silently corrupt every result that depends on it.

## Production Middleware (the boring stuff that's still required)

- [ ] Rate limiting per IP/API-key — without it, a single client can exhaust your RPC provider's rate limits for every other consumer.
- [ ] Security headers (`helmet` or equivalent) — adjust CSP settings if you're serving API documentation (Swagger/OpenAPI) from the same process, since strict default CSP will break the docs UI.
- [ ] CORS policy explicitly configured, not left at a permissive default in production.
- [ ] Input validation pipe with `whitelist: true` (or equivalent) so unexpected request body fields are rejected rather than silently ignored or passed through.

## Caching Layer

- [ ] **Cache failures should degrade gracefully, not crash the request.** If your cache backend (Redis, etc.) is temporarily unavailable, the request should fall through to a live computation, not throw. Treat the cache as a pure optimization, never as a dependency the core path requires.
- [ ] **Set a TTL appropriate to how fast the underlying data actually changes.** On-chain state changes continuously; caching for hours produces stale risk assessments. Minutes, not hours, is the right order of magnitude for most on-chain risk data.
