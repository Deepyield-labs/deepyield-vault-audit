# Legacy DeepYield Audit 3 — Release v2.1.1

Date: 2026-08-31

This is the canonical external re-audit release for the remediated legacy
DeepYield contracts. It replaces informal file-copy names as the reviewer-facing
version identifier.

## Identity

- Release tag: `v2.1.1`
- Production source fix: `0129cb3afa932788e79ad675ec807964a9ea726f`
- Frozen source package: `bfd54118c6acb904efeff78116ec20599c7c0d74`
- Public v2.1.1 flat package: `50868180a83660f46fe803661b965a11e32a2077`
- BSC fork-test successor: `fc45f8edf6eca40383a530c01860648704c0cd04`
- Original audited baseline: `66dc6d80972f91dc4f2078fbbe804e22e42d0ad5`

The fork-test successor changes only test and evidence files. The three
production flats are byte-identical to source package `bfd5411`.

The earlier untagged `audit2/legacy-chainaudits-0129cb3` publication is
superseded. Auditors must use only `v2.1.1/audit3/legacy-chainaudits-0129cb3`.

## Audit scope

Review these three files together:

- `flat/DeepYieldMain.reaudit.flat.sol`
- `flat/DeepYieldController.reaudit.flat.sol`
- `flat/DeepYieldShare.reaudit.flat.sol`

SHA-256:

```text
f70fb0838fa1fe807b0801ce3266c2e762059cbcbe64550303c8e7b923a90b9a  flat/DeepYieldMain.reaudit.flat.sol
81d1a76736bb6a4fa738fc0145ba150fbc502565d1fe30b60b48dc082d0dc2aa  flat/DeepYieldController.reaudit.flat.sol
6228e92bac7626ebccbbfc94f593fe221b00063acf71584a11aeccb31d6b1d58  flat/DeepYieldShare.reaudit.flat.sol
```

The detailed scope is in `EXTERNAL_AUDIT_BRIEF.md`. Fixed-block BSC fork
evidence is in `BSC_FORK_EVIDENCE.md`.

## Status

- Author remediation QA: PASS.
- BSC fork rehearsal: 5 PASS / 0 FAIL / 0 SKIP at block `119140600`.
- Independent Audit 3: required.
- Deployment: NO-GO until independent review acceptance.
- Production and deployed state: unchanged.

The `v2.1.1` tag is not an indication that these contracts were deployed. It
identifies the exact pre-deployment audit release.
