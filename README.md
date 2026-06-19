# Solana Deployer Risk Skill

A Claude Code / Codex skill addon for assessing **deployer behavioral risk** on Solana tokens — the layer existing contract scanners explicitly don't cover.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

## The Gap This Fills

Tools like GoPlus and RugCheck do excellent work checking the *contract*: mint authority, freeze authority, LP lock, honeypot detection. What they don't do — by their own documentation — is track the *deployer's behavioral history across tokens*. A wallet can pass every contract check on token #47 while having a documented pattern of abandoning tokens #1 through #46.

This skill teaches Claude to reason about that missing layer: who deployed this, what's their history, does the pattern match known risk archetypes.

## Quick Start

```bash
git clone https://github.com/cryptaveritas/solana-deployer-risk-skill
cd solana-deployer-risk-skill
./install-custom.sh
```

Then just ask:
```
"Help me design a deployer risk scoring system for Solana"
"Audit my risk API against the production pitfalls in this skill"
"What on-chain signals actually predict deployer risk?"
```

## What's Inside

| File | Covers |
|---|---|
| `skill/archetype-methodology.md` | Designing interpretable risk categories instead of opaque scores |
| `skill/onchain-signals.md` | Which on-chain signals predict risk, and which are noise |
| `skill/risk-engine-design.md` | Thresholds, signal weighting, explainability, caching |
| `skill/security-checklist.md` | Production-tested checklist for risk/analytics APIs |
| `skill/common-pitfalls.md` | Five real production bugs, root-caused, with generalizable lessons |

## Why You Should Trust This

Every pattern in this skill — including all five pitfalls — comes from running a production deployer-risk classification system on Solana mainnet, not from theory. The pitfalls file documents real incidents: a creator-detection algorithm that returned different results on identical input across consecutive calls, a security allowlist with three placeholder addresses that silently provided zero protection while passing all tests, and a dependency injection bug that would have exhausted database connections under production load.

## What This Skill Does NOT Include

- No proprietary scoring weights — methodology, not magic numbers
- No wallet database — teaches you to build your own pipeline
- No black-box ML — every pattern is rule-based and explainable by design

## Installation Options

### Custom Install (recommended)
```bash
./install-custom.sh
```
Choose install location, skip core skill if already installed, choose `CLAUDE.md` placement.

### Standard Install
```bash
./install.sh -y    # non-interactive, all defaults
```

## License

MIT — see [LICENSE](LICENSE)

## Related

- [solana-dev-skill](https://github.com/solana-foundation/solana-dev-skill) — required core dependency
- [trailofbits/skills](https://github.com/trailofbits/skills) — complementary, covers contract-level security

---

Built from production experience. Contributions documenting new real-world patterns or pitfalls are especially welcome.
