# Transparent Charity Payouts

Transparent Charity Payouts is a Stacks smart-contract project that holds earmarked donations in a pool and releases them only when verifiable impact milestones are reported.

## Overview

- Donors deposit STX into a donation pool for specific projects.
- Each project defines milestones that must be achieved before funds are released.
- An independent impact oracle publishes attestations on-chain when milestones are met.
- Once a valid attestation exists, the contract unlocks and pays out funds to the project recipient.

The goal is to make philanthropic payouts transparent, rules-based, and tied to measurable outcomes rather than trust alone.

## Components

### 1. Donation Pool Contract

The `donation-pool` contract:

- Registers projects with a recipient principal and funding goal.
- Accepts donations earmarked to a specific project.
- Tracks total donated and total already paid out for each project.
- Allows donors to withdraw any unallocated balance they deposited (if not yet sent to a project).
- Releases funds to a project recipient when the corresponding impact oracle attestation exists.

### 2. Impact Oracle Contract

The `impact-oracle` contract:

The `impact-oracle` contract:

- Registers a fixed oracle operator who can submit attestations.
- Allows the oracle operator to record impact events for projects (e.g. milestone numbers, brief descriptions).
- Exposes read-only functions so off-chain clients can verify which milestones have been attested.

This contract does not make any cross-contract calls. The donation pool can read oracle state off-chain, or systems can treat attestation events as signals.

## Design Notes

- All balances are tracked in micro-STX (`uint`) values.
- Identifiers for projects and milestones are simple unsigned integers.
- Access control is kept simple: a single contract deployer/owner or oracle operator.
- The implementation focuses on clarity and auditability rather than gas optimizations.

## Development

This project uses [Clarinet](https://docs.hiro.so/clarinet) for local development and testing.

### Requirements

- Node.js and npm
- Clarinet CLI
- Git and GitHub CLI (gh)

### Setup

```bash
clarinet check
```

This command will type-check and analyze all contracts in the `contracts/` directory.

## License

This project is provided as-is, for educational and demonstration purposes. Review and audit thoroughly before using in production.
