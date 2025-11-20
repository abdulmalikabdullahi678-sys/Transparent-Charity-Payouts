# Transparent charity payout contracts

This pull request introduces two Clarity smart contracts that together model transparent, impact-based charity payouts.

## Donation pool

- Registers projects with a recipient principal, goal amount, and open/closed flag.
- Accepts STX donations earmarked to a project and tracks total funds per project.
- Maintains per-donor balances so contributors can withdraw unallocated amounts.
- Allows the contract owner to release funds from a project to its recipient when off-chain impact has been verified.
- Exposes read-only helpers for project metadata, aggregate pool totals, and donor balances.

## Impact oracle

- Defines an oracle operator who is allowed to record impact attestations.
- Stores per-project, per-milestone records with operator address, description, and timestamp.
- Provides read-only access to individual attestations and the total count of records.

## Notes

- No cross-contract calls or trait implementations are used.
- All balances are represented in micro-STX using `uint`.
- Access control is deliberately simple: the pool is governed by the contract owner, and attestations are gated by the oracle operator.
