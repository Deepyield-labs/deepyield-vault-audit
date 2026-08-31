# Legacy DeepYield BSC fork rehearsal

Date: 2026-08-31

Production source candidate:
`0129cb3afa932788e79ad675ec807964a9ea726f`

Frozen audit-package source commit:
`bfd54118c6acb904efeff78116ec20599c7c0d74`

Fork block: `119140600`

Fork block hash:
`0x149b89c2bc68632dd98f6b5ac62151d118c8eb6678e50afaf502ab7f34e2075e`

Chain: BNB Smart Chain, chain ID 56. No transaction was broadcast.

## Result

`DeepYieldBscForkTest`: **5 PASS / 0 FAIL / 0 SKIP**.

The fixed fork verifies:

- canonical BSC USDT, WBNB, Pancake V3 Factory, 0.01% Pool, NFPM,
  deadline-compatible V3 SwapRouter and MasterChef addresses all have code;
- Factory resolves the exact USDT/WBNB 0.01% pool, including token ordering,
  fee and tick spacing;
- the candidate deploys against those real dependencies and obtains a valid
  30-minute TWAP;
- spot tick `-65350` and TWAP tick `-65344` differ by 6 ticks, inside the
  immutable 200-tick corridor;
- the TWAP quote for 1 WBNB is approximately 688.1957 USDT;
- a real 0.05 WBNB -> USDT router swap returns approximately 34.4241 USDT,
  clears the input and allowance, matches the observed balance delta and
  remains above the on-chain TWAP floor;
- a balanced position can mint and close through the real NFPM in explicit
  no-farm mode;
- a balanced position can transfer to and close through the real MasterChef;
- an unprivileged account cannot dispatch a swap through the Controller after
  the Controller becomes Main owner.

## Reproduce

```bash
RUN_BSC_FORK=true \
BSC_FORK_RPC=<archive-capable-BSC-RPC> \
BSC_FORK_BLOCK=119140600 \
forge test --match-contract DeepYieldBscForkTest -vv
```

The suite is opt-in. Without `RUN_BSC_FORK=true`, its five tests are reported
as explicit skips rather than silently treating missing RPC state as PASS.

## Boundary

This rehearsal exercises the exact production source with live dependency
bytecode and forked state. It does not deploy, configure roles, use keys, move
real balances or authorize production. Independent re-audit remains required.
