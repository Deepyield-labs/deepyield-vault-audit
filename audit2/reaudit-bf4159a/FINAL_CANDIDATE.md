# Vault B — Final Redemption Remediation Candidate bf4159a

Date: 2026-08-23

Source / production remediation commit:
`bf4159aad9f55bcb21cbcb4d796ace113ada7499`

Audited parent:
`f4ff567689150d52a8e9b18cd05dc95a31931e0d`

Chain / compiler: BNB Smart Chain (chain ID 56), Solidity 0.8.24,
`evm_version=cancun`, `via_ir=true`, optimizer 200 runs. Pre-deployment and not
deployed.

## Scope

This package contains the complete changed production scope and its canonical
boundary context:

- `DeepYieldVaultB`;
- linked `VaultBDepositLib`;
- source-identical `DedicatedVaultStrategyAdapterV2` boundary context.

The Vault flat embeds the linked library source. The standalone library flat
makes the deployed link target explicit. Main, Strategy Adapter, Venue, guards,
execution adapters, deploy wiring, keeper and production state are unchanged.

## Critical / High Remediation Summary

The candidate addresses the two Critical and five High mechanisms reported
against `f4ff567`:

- an initialized or partially claimed settlement cannot be overwritten by
  `forceSettleStuckCycle`;
- default admin cannot acquire `GUARDIAN_ROLE`, which is self-administered;
- a positive canonical Main commitment with unavailable NAV starts the local
  recovery clock with a zero valuation marker, never a fabricated idle-only
  payout basis;
- queue admission has no hard seat-count boundary and no request-side automatic
  external commit; commitment is an explicit permissionless action after the
  aggregate reaches 5% of live supply;
- expired zero-value recovery earmarks protocol credit back to treasury before
  returning every request's complete escrowed shares;
- deposit/mint admission no longer depends on the legacy queue-count cap;
- abandonment of a nonempty, unresponsive old Strategy source requires a
  matured admin proposal, guardian pause and explicit approval, followed by a
  second full strategy delay;
- a sub-minimum residual holder is never swept into the exiting batch; only a
  true full-supply exit receives all current assets;
- the execution-loss cap basis uses the lower of snapshot and current assets.

## QA

- Final directed Critical/High matrix: 166 PASS / 0 FAIL / 2 fork SKIP.
- Expanded Vault B matrix: 1,294 PASS / 0 FAIL / 9 fork/RPC SKIP, 78 suites.
- Full repository regression: **1,908 PASS / 0 FAIL / 13 fork/RPC SKIP**,
  121 suites.
- Changed-source format, high/medium lint and diff-check: PASS.
- Vault semantic storage layout: identical to `f4ff567` across 43/43 rows.
- Existing Vault external function signatures: unchanged; the sole added
  selector is `approveEmergencyStrategyMigration()`.
- Main source: byte-for-byte identical to `f4ff567`.
- Vault runtime links only `VaultBDepositLib`; no new linked target exists.

The skips are not represented as fork PASS.

## Runtime Sizes

| Contract | Runtime | EIP-170 margin |
|---|---:|---:|
| `DeepYieldVaultB` | 22,390 B | 2,186 B |
| `DedicatedVaultMainV2` | 22,567 B | 2,009 B |
| `DedicatedVaultStrategyAdapterV2` | 13,063 B | 11,513 B |
| `VaultBDepositLib` | 11,246 B | 13,330 B |

Vault and Main retain the mandatory 2,000-byte engineering margin. Main remains
tight and must not receive another inline change without first recovering size.

## Explicit Residuals

- The 5% commitment threshold follows live supply. Commitment is permissionless,
  but release operations should monitor and submit it after the threshold is met.
- Queue fan-out is economically bounded by one pending seat per owner and the
  absolute `MIN_REDEEM_SHARES`; the legacy count fields are telemetry only.
- Guardian recovery intentionally has no default-admin escalation shortcut.
  Multiple independent guardians are a release prerequisite.
- Archive-fork tests remain a deployment gate.
- Independent re-audit of this exact frozen flat is required. Author QA cannot
  guarantee that an external reviewer will find no new issue.

## Release Boundary

Production, deployment, roles, keys, balances, positions, keeper, prior public
audit branches and prior packages were not changed. This package is review input,
not release approval.
