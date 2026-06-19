# Solana Deployer Risk Skill

A Claude Code / Codex skill addon for assessing deployer risk on Solana tokens — behavioral analysis that goes beyond contract-level checks.

> **Extends**: [solana-dev-skill](https://github.com/solana-foundation/solana-dev-skill)

## Overview

Most Solana security tooling checks the *contract*: mint authority, freeze authority, LP lock status, holder concentration. That layer is necessary but incomplete — a token can pass every contract check and still be deployed by a wallet with a documented history of rug pulls.

This skill adds the missing layer: **deployer behavioral risk assessment**. It teaches Claude to reason about *who* deployed a token, not just *what* the contract looks like.

```
┌─────────────────────────────────────────────────────────────────┐
│              solana-deployer-risk-skill (addon)                  │
│                                                                   │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │  Deployer Risk Skills                                    │    │
│  │  ├── Behavioral archetype methodology                    │    │
│  │  ├── On-chain signal extraction patterns                 │    │
│  │  ├── Risk scoring system design                          │    │
│  │  ├── API security checklist (production-tested)          │    │
│  │  └── Common pitfalls in risk-engine implementation       │    │
│  └─────────────────────────────────────────────────────────┘    │
│                              │                                   │
│                              ▼ references                        │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │  solana-dev-skill (core)                                  │   │
│  │  ├── Programs (Anchor, Pinocchio)                          │  │
│  │  ├── Testing (LiteSVM, Mollusk, Surfpool)                  │  │
│  │  └── Security (program + client checklists)                │  │
│  └─────────────────────────────────────────────────────────┘    │
└────────────────────────────────────────────────────────────────┘
```

## What's Included

| Skill File | Description |
|---|---|
| [archetype-methodology.md](archetype-methodology.md) | How to classify deployer behavior into interpretable categories instead of a single opaque score |
| [onchain-signals.md](onchain-signals.md) | Which on-chain signals actually predict deployer risk, and which are noise |
| [risk-engine-design.md](risk-engine-design.md) | How to architect a risk-scoring system: thresholds, signal weighting, explainability |
| [security-checklist.md](security-checklist.md) | Production-tested API security checklist for Solana risk/analytics APIs |
| [common-pitfalls.md](common-pitfalls.md) | Real bugs from a production deployer-risk system — and how to avoid them |

## Why This Skill Exists

Built from running a production deployer-risk classification system on Solana mainnet. Every pattern in this skill was learned by shipping, breaking, and fixing — not from theory. The pitfalls file in particular documents real production incidents: a creator-detection algorithm that returned different results on identical input, a security checklist with placeholder addresses that silently passed tests, a dependency injection bug that would have exhausted database connections under load.

This isn't a wrapper around an existing tool. It's the methodology layer that existing contract-scanners (GoPlus, RugCheck, and similar) explicitly don't cover — they check the contract, not the person who deployed it.

## Installation

### Recommended: Custom Install

```bash
git clone https://github.com/cryptaveritas/solana-deployer-risk-skill
cd solana-deployer-risk-skill
./install-custom.sh
```

The custom installer lets you:
- Choose install location (personal `~/.claude/skills/` or project `./.claude/skills/`)
- Skip core skill if you already have `solana-dev-skill`
- Choose where to place `CLAUDE.md`

### Standard Install (Automation)

```bash
./install.sh        # Interactive with defaults
./install.sh -y     # Non-interactive, all defaults
```

## Usage Examples

### Designing a risk classification system

```
"Help me design a deployer risk scoring system for Solana memecoins"
"What on-chain signals actually predict rug pull risk vs noise?"
"Review my risk engine — am I conflating contract risk with deployer risk?"
```

### Auditing an existing risk/analytics API

```
"Audit this NestJS API for the security pitfalls common in risk-scoring systems"
"Check if my creator-detection algorithm has the pagination bug described in common-pitfalls.md"
```

### Building from scratch

```
"Set up a deployer behavioral classifier — start with the archetype methodology"
"What signals should I extract from a Solana wallet's transaction history?"
```

## Repository Structure

```
solana-deployer-risk-skill/
├── CLAUDE.md                       # Claude configuration
├── README.md                       # This file
├── install.sh                      # Standard installer
├── install-custom.sh               # Custom installer
│
├── skill/
│   ├── SKILL.md                    # This file (entry point)
│   ├── archetype-methodology.md
│   ├── onchain-signals.md
│   ├── risk-engine-design.md
│   ├── security-checklist.md
│   └── common-pitfalls.md
│
├── agents/
│   └── risk-auditor.md             # Specialized review agent
│
└── commands/
    └── audit-risk-api.md           # Workflow command
```

## What This Skill Deliberately Does NOT Include

In the interest of being useful rather than a marketing wrapper:

- **No proprietary scoring weights.** The methodology for *how* to weight signals is here; the specific weight values from any production system are not, because they're tuned to a specific dataset and would mislead if copy-pasted.
- **No wallet database.** This skill teaches you to build your own classification pipeline, not to query someone else's.
- **No black-box ML.** Every pattern here is rule-based and explainable on purpose — interpretability is a design constraint, not an afterthought.

## Related

- [solana-dev-skill](https://github.com/solana-foundation/solana-dev-skill) — Core Solana development skill (required dependency)
- [trailofbits/skills](https://github.com/trailofbits/skills) — Smart contract security skill (complementary — covers contract-level, this covers deployer-level)

## Contributing

Contributions welcome. PRs that add new signal patterns, document new pitfalls, or improve the archetype methodology are especially valued — this is meant to grow with real production experience, not stay static.

1. Fork the repository
2. Create a feature branch: `git checkout -b feat/my-feature`
3. Make your changes
4. Submit a pull request

## License

MIT License — see LICENSE for details.

---

Built from production experience running deployer risk classification on Solana mainnet.
