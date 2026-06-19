# /audit-risk-api

Run a structured security audit of a Solana risk-scoring or analytics API against the production-tested checklist and pitfalls in this skill.

## Usage

```
/audit-risk-api <path-to-codebase-or-file>
```

## What It Does

1. Invokes the `risk-auditor` agent against the specified path
2. Cross-references findings against `skill/security-checklist.md` (systematic checklist) and `skill/common-pitfalls.md` (specific documented incidents)
3. Produces a prioritized findings report
4. For each finding, offers to apply the fix directly if the user confirms

## Steps

1. Read all relevant source files in the target path
2. Check input validation: address format validation, shell command construction, chain identifier handling
3. Check dependency injection structure (if NestJS or similar DI framework detected): scan for duplicate provider registration across modules
4. Check threshold logic: identify hard-block thresholds, flag any that appear untested against known-legitimate examples
5. Check reference data files (allowlists, denylists, known-address sets) for placeholder patterns (`'...'`, `'TODO'`, suspiciously short/incomplete-looking addresses)
6. Check pagination logic: identify any loop with a hardcoded iteration cap used for "find first/oldest" style queries; flag if termination condition relies solely on the cap rather than detecting true completion
7. Check for sentinel values (magic numbers like `9999`, `-1`, `null` used to indicate "couldn't compute") and verify each has an accompanying reliability/confidence flag
8. Report findings using the `risk-auditor` agent's output format

## When to Use

Run this after implementing or modifying:
- Address/input validation logic
- Module/service registration (NestJS modules, similar DI patterns)
- Risk scoring thresholds
- Allowlist/denylist reference data
- Wallet/transaction history pagination logic
