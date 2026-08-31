# Legacy DeepYield — ChainAudits Remediation Candidate

Date: 2026-08-31

Source fix commit:
`0129cb3afa932788e79ad675ec807964a9ea726f`

Frozen source-package commit:
`bfd54118c6acb904efeff78116ec20599c7c0d74`

Original ChainAudits baseline:
`66dc6d80972f91dc4f2078fbbe804e22e42d0ad5`

Chain / compiler: BNB Smart Chain (chain ID 56), Solidity 0.8.24,
`via_ir=true`, optimizer 200 runs. Pre-deployment and not deployed.

## Scope

Review all three flat files as one deliberately separated architecture:

- `DeepYieldShare.reaudit.flat.sol` — ERC-4626 user custody;
- `DeepYieldMain.reaudit.flat.sol` — Pancake V3 LP execution and treasury state;
- `DeepYieldController.reaudit.flat.sol` — authorized administrative dispatch.

The remediation is an intentional pre-deployment API redesign, not a proxy
upgrade. No storage compatibility with the legacy contracts is claimed.

## Remediation summary

- replaced the broken custom Share accounting with OpenZeppelin ERC-4626;
- removed Main's permissionless, non-dischargeable user liability ledger;
- made every Controller mutation owner-only with two-step ownership;
- restricted core-capital egress to an immutable treasury;
- replaced spot-only valuation and zero LP minimums with a 30-minute-or-longer
  TWAP, spot/TWAP coherence, immutable execution-loss ceilings, caller-pinned
  absolute deadlines and non-zero on-chain floors;
- validated observed token deltas for swaps, mint and both close routes;
- added full-precision raw-unit V3 quoting for mixed token decimals;
- replaced unsafe ERC-20 operations with `SafeERC20` and zeroed allowances;
- replaced the PID-zero farming heuristic with an explicit immutable mode;
- removed unbounded Share reset loops and arbitrary owner-selected payouts.

## ChainAudits finding disposition

The uploaded report's Critical liquidity-execution finding, High Controller
authorization finding, and all confirmed Medium/Low/Informational findings are
remediated in this candidate. Several report entries were duplicates of the
same root cause; they are still covered independently in the handoff and tests.

## Author QA

- fail-before on the exact legacy baseline: 0 PASS / 7 FAIL;
- remediation suite: 25 PASS / 0 FAIL / 0 SKIP;
- two 256-run fuzz campaigns;
- format, high/medium lint, diff-check and build: PASS;
- `DeepYieldMain` line coverage: 85.00% under IR-minimum coverage;
- each flat independently compiles with Solidity 0.8.24;
- fresh re-flatten comparison: 3/3 byte-identical.

## Runtime sizes

| Contract | Runtime | EIP-170 margin |
|---|---:|---:|
| `DeepYieldMain` | 17,902 B | 6,674 B |
| `DeepYieldController` | 3,002 B | 21,574 B |
| `ShareContract` | 4,257 B | 20,319 B |

This is an author-side remediation package, not deployment approval.
Independent re-audit and a BSC fork/deployment rehearsal remain mandatory.
Production, deployments, roles, keys, balances and positions were not changed.
