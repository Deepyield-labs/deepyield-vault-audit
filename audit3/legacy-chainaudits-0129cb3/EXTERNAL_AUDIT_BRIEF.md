# Audit 3 — Legacy DeepYield v2.1.1 Complete Remediation Re-Audit

Date: 2026-08-31

Canonical release: `v2.1.1`

Release page:
https://github.com/Deepyield-labs/deepyield-vault-audit/releases/tag/v2.1.1

Pinned files:

- DeepYieldMain:
  https://github.com/Deepyield-labs/deepyield-vault-audit/blob/v2.1.1/audit3/legacy-chainaudits-0129cb3/flat/DeepYieldMain.reaudit.flat.sol
- DeepYieldController:
  https://github.com/Deepyield-labs/deepyield-vault-audit/blob/v2.1.1/audit3/legacy-chainaudits-0129cb3/flat/DeepYieldController.reaudit.flat.sol
- DeepYieldShare:
  https://github.com/Deepyield-labs/deepyield-vault-audit/blob/v2.1.1/audit3/legacy-chainaudits-0129cb3/flat/DeepYieldShare.reaudit.flat.sol

The release-tag URLs above and the SHA-256 values below jointly identify the
review scope. The same flats are downloadable as GitHub Release assets.

Candidate: source `0129cb3afa932788e79ad675ec807964a9ea726f`, frozen
source package `bfd54118c6acb904efeff78116ec20599c7c0d74`, public flat package
`c38afe7e890c3ced0e85f07ecbc1b0c5d407bba9`, BNB Smart Chain (chain ID
56), pre-deployment and not deployed.

SHA-256:

- DeepYieldMain: `f70fb0838fa1fe807b0801ce3266c2e762059cbcbe64550303c8e7b923a90b9a`
- DeepYieldController: `81d1a76736bb6a4fa738fc0145ba150fbc502565d1fe30b60b48dc082d0dc2aa`
- DeepYieldShare: `6228e92bac7626ebccbbfc94f593fe221b00063acf71584a11aeccb31d6b1d58`

Pinned BSC fork evidence (5 PASS / 0 FAIL / 0 SKIP at block `119140600`):
https://github.com/Deepyield-labs/deepyield-vault-audit/blob/v2.1.1/audit3/legacy-chainaudits-0129cb3/BSC_FORK_EVIDENCE.md

Audit ONLY these three exact pinned flat files as one separated custody,
execution and administration design. Do not substitute the old ChainAudits
upload, Vault B V2, another branch, or another paid task's contracts.

Independently verify the remediation of the previously reported Critical
liquidity-execution issue, High unrestricted Controller entrypoint, and all
confirmed Medium and Low findings. Review:

- ERC-4626 deposits, minting, withdrawals, redemption, conversion rounding,
  donation behavior and user-controlled custody;
- removal of the legacy Main depositor-liability ledger and separation between
  user custody and owner-funded LP execution;
- authorization of every Controller mutation, two-step ownership and disabled
  renunciation;
- immutable-treasury egress and recovery restrictions for core assets and the
  canonical NFPM NFT;
- canonical Factory/Pool/fee/token binding and mixed-decimal V3 quote math;
- TWAP availability and rounding, spot/TWAP deviation checks, execution-loss
  floors, caller-supplied bounds, absolute deadlines and price limits;
- swap, exact-output rebalance, mint, NFPM close and MasterChef close paths,
  including one-sided liquidity, observed balance deltas, allowance reset,
  mint-parameter validation, harvest failure and rollback behavior;
- explicit farm-mode configuration, ownership transitions, denial-of-service
  paths and any remaining privileged or arbitrary-recipient operation.

Pay particular attention to whether any caller can weaken the immutable
TWAP-derived floor; whether a manipulated spot can influence sizing despite the
coherence check; whether raw V3 ratios remain correct for 6/18 and 18/18 token
pairs and both token orderings; whether a reported router/NFPM/MasterChef return
can diverge from observed balances; and whether an unsupported-token or NFT
recovery route can move user/core capital.

For every Critical, High or Medium finding provide exact flat locations,
preconditions, an exploit or failure path, severity rationale and minimal
remediation. Report Low and Informational issues separately. Do not perform
unpaid Vault B, keeper, deployment, frontend or graph-wide integration work.
