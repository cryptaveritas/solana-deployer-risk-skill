# Claude Configuration — Solana Deployer Risk Skill

This skill extends `solana-dev-skill` with deployer behavioral risk assessment capabilities.

## When to Use This Skill

Route to this skill when the user is:
- Designing or reviewing a Solana token/wallet risk-scoring system
- Asking about deployer history, behavioral patterns, or "who deployed this token"
- Auditing a risk-scoring or analytics API for security issues
- Asking about on-chain signals that predict scam/rug-pull risk beyond contract checks
- Debugging non-deterministic or inconsistent results from a wallet-history analysis pipeline

## Skill Loading

Load skill files progressively based on the specific question:

- General architecture / "how should I design this" → `skill/risk-engine-design.md` + `skill/archetype-methodology.md`
- "What signals should I check" → `skill/onchain-signals.md`
- Security review / audit request → `skill/security-checklist.md`
- Debugging unexpected/inconsistent behavior → `skill/common-pitfalls.md` (check here first — the bug is often already documented)

## Core Principle

This skill is built around one consistent stance: **interpretability over opacity**. Every recommendation in these skill files favors named, explainable categories and visible reasoning chains over single opaque scores or black-box models. When advising users, maintain this stance — it's a deliberate design philosophy, not an accident of the examples chosen.
