# Audit 2 — DeepYieldVaultB Final Follow-up Re-Audit

Pinned file:
https://github.com/Deepyield-labs/deepyield-vault-audit/blob/7f4e949f103418877146b3acdf0affeec020bf22/audit2/reaudit-bf4159a/flat/DeepYieldVaultB.reaudit.flat.sol

Candidate: source `bf4159aad9f55bcb21cbcb4d796ace113ada7499`, package
`7f4e949f103418877146b3acdf0affeec020bf22`, BNB Smart Chain (chain ID 56),
pre-deployment and not deployed.

Audit ONLY the linked flat file. Review the remediation of the previously reported
2 Critical and 5 High findings: settlement overwrite after a partial claim;
default-admin escalation into guardian authority; missing local Vault snapshot after
canonical Main commitment; hard queue-seat admission and recovery-credit accounting;
deposit/mint gating after the legacy cap changes; pause-only emergency Strategy
migration; and confiscation of a sub-minimum residual holder.

Verify that an initialized settlement is immutable and later claims use the fixed
cycle price without calling a failed Strategy when the complete payout is already
idle. Confirm that a positive Adapter/Main commitment witness with unavailable NAV
starts a bounded zero-value recovery clock but can never fabricate a positive payout.

Review the explicit queue design: one pending seat per owner, absolute
`MIN_REDEEM_SHARES`, no hard seat-count admission boundary, no request-side automatic
commit, and a separate permissionless 5%-of-live-supply commit. Check aggregation,
cancellation, receiver updates, expiry, deferred handles, protocol-credit return,
claimable liabilities, rollback and denial-of-service behavior.

Confirm that emergency migration cannot orphan backing. A nonempty, unresponsive
pinned old source may be abandoned only after a matured admin proposal, guardian
pause and explicit approval, a second full strategy delay, and admin apply. Default
admin must not be able to acquire guardian authority.

Reassess settlement allocation and the execution-loss cap. Only a true full-supply
exit may receive all current assets; every live residual holder must retain its
pro-rata backing, and loss capacity must not grow from a post-snapshot asset increase.

The linked `VaultBDepositLib` logic embedded in the Vault flat is in scope. The
standalone Strategy/Main implementations, live configuration and graph-wide
integration are context and out of scope except where their boundary assumptions are
embedded in the linked Vault flat. Do not perform unpaid component audits or
graph-wide integration work.

For every finding provide exact flat and raw-source locations, preconditions, an
exploit or failure path, severity rationale and a minimal remediation.
