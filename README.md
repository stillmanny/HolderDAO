# HolderDAO

A decentralized autonomous organization (DAO) smart contract for managing equity holders and their voting rights on the Stacks blockchain. HolderDAO provides a secure, transparent system for permissioned voting where voting power is proportional to equity shares held.

## Overview

HolderDAO enables organizations to manage equity holders, create proposals, and conduct weighted voting based on share ownership. The contract ensures that only authorized holders can participate in governance while maintaining full transparency of the voting process.

## Features

- **Equity Management**: Add, update, and remove equity holders with specific share allocations
- **Proportional Voting**: Voting power is directly tied to the number of shares held
- **Proposal System**: Create and manage proposals with customizable voting periods
- **Weighted Voting**: Each vote is weighted by the voter's share amount
- **Quorum Requirements**: Proposals require majority participation to pass
- **Vote Finalization**: Automatic determination of proposal outcomes after voting period
- **Access Control**: Owner-only functions for holder management and configuration
- **Vote Tracking**: Prevent double-voting and maintain complete vote history
- **Flexible Configuration**: Adjustable voting periods for different governance needs

## Technical Specifications

**Blockchain**: Stacks
**Language**: Clarity
**Contract Version**: 1.0.0
**Clarity Version**: 3

### Contract Parameters

- **Default Voting Period**: 1440 Bitcoin blocks (~10 days)
- **Quorum Threshold**: 50% of total shares must participate in voting
- **Majority Requirement**: Simple majority (>50%) of votes cast must be in favor

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Only contract owner can perform this action |
| u101 | err-not-holder | Address is not an equity holder |
| u102 | err-already-holder | Address is already registered as a holder |
| u103 | err-proposal-not-found | Proposal ID does not exist |
| u104 | err-voting-closed | Voting period has ended or not started |
| u105 | err-already-voted | User has already voted on this proposal |
| u106 | err-insufficient-votes | Not enough votes to meet quorum |
| u107 | err-proposal-not-passed | Proposal did not receive sufficient support |
| u108 | err-proposal-executed | Proposal has already been finalized |
| u109 | err-invalid-shares | Share amount must be greater than zero |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Git](https://git-scm.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd HolderDAO
```

2. Navigate to the contract directory:
```bash
cd HolderDAO_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run Clarinet check to verify contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Adding Equity Holders

Only the contract owner can add new equity holders. Each holder is assigned a specific number of shares.

```clarity
;; Add a holder with 100 shares
(contract-call? .HolderDAO add-holder 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u100)
```

### Updating Holder Shares

The contract owner can update the number of shares for existing holders.

```clarity
;; Update holder to 150 shares
(contract-call? .HolderDAO update-holder-shares 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u150)
```

### Creating a Proposal

Any equity holder can create a new proposal. Voting begins immediately and continues for the configured voting period.

```clarity
;; Create a proposal
(contract-call? .HolderDAO create-proposal
    "Increase marketing budget"
    "Proposal to allocate additional 50K STX for Q2 marketing campaigns targeting DeFi users")
```

### Voting on a Proposal

Equity holders can vote once per proposal. Their vote is weighted by their share amount.

```clarity
;; Vote in favor of proposal #1
(contract-call? .HolderDAO vote u1 true)

;; Vote against proposal #2
(contract-call? .HolderDAO vote u2 false)
```

### Finalizing a Proposal

After the voting period ends, anyone can finalize the proposal to determine if it passed.

```clarity
;; Finalize proposal #1
(contract-call? .HolderDAO finalize-proposal u1)
```

### Querying Contract State

```clarity
;; Check if an address is a holder
(contract-call? .HolderDAO is-holder 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get holder's share amount
(contract-call? .HolderDAO get-holder-shares 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get proposal details
(contract-call? .HolderDAO get-proposal u1)

;; Get total shares in circulation
(contract-call? .HolderDAO get-total-shares)

;; Get current voting period
(contract-call? .HolderDAO get-voting-period)
```

## Contract Functions Documentation

### Public Functions

#### Owner-Only Functions

**add-holder**
```clarity
(define-public (add-holder (holder principal) (shares uint)))
```
Adds a new equity holder with specified shares. Increases total shares count.
- **Parameters**: `holder` (principal address), `shares` (number of shares)
- **Returns**: `(ok true)` on success
- **Restrictions**: Contract owner only

**update-holder-shares**
```clarity
(define-public (update-holder-shares (holder principal) (new-shares uint)))
```
Updates the share amount for an existing holder. Adjusts total shares accordingly.
- **Parameters**: `holder` (principal address), `new-shares` (new share amount)
- **Returns**: `(ok true)` on success
- **Restrictions**: Contract owner only

**remove-holder**
```clarity
(define-public (remove-holder (holder principal)))
```
Removes an equity holder and their shares from the system.
- **Parameters**: `holder` (principal address to remove)
- **Returns**: `(ok true)` on success
- **Restrictions**: Contract owner only

**set-voting-period**
```clarity
(define-public (set-voting-period (new-period uint)))
```
Updates the voting period duration for future proposals.
- **Parameters**: `new-period` (duration in Bitcoin blocks)
- **Returns**: `(ok true)` on success
- **Restrictions**: Contract owner only

#### Holder Functions

**create-proposal**
```clarity
(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500))))
```
Creates a new proposal that holders can vote on.
- **Parameters**: `title` (max 100 chars), `description` (max 500 chars)
- **Returns**: `(ok proposal-id)` with the new proposal's ID
- **Restrictions**: Equity holders only

**vote**
```clarity
(define-public (vote (proposal-id uint) (vote-for bool)))
```
Casts a vote on an active proposal. Vote weight equals holder's shares.
- **Parameters**: `proposal-id` (ID of proposal), `vote-for` (true for yes, false for no)
- **Returns**: `(ok true)` on success
- **Restrictions**: Equity holders only, one vote per proposal

**finalize-proposal**
```clarity
(define-public (finalize-proposal (proposal-id uint)))
```
Finalizes a proposal after voting period ends. Determines if it passed based on votes and quorum.
- **Parameters**: `proposal-id` (ID of proposal to finalize)
- **Returns**: `(ok true/false)` indicating if proposal passed
- **Restrictions**: Can only be called after voting period ends

### Read-Only Functions

**get-holder-shares**
```clarity
(define-read-only (get-holder-shares (holder principal)))
```
Returns the number of shares held by an address.

**get-voting-power**
```clarity
(define-read-only (get-voting-power (holder principal)))
```
Returns the voting power (shares) of a holder.

**is-holder**
```clarity
(define-read-only (is-holder (address principal)))
```
Checks if an address is registered as an equity holder.

**get-proposal**
```clarity
(define-read-only (get-proposal (proposal-id uint)))
```
Returns complete details of a proposal including votes and status.

**get-vote**
```clarity
(define-read-only (get-vote (proposal-id uint) (voter principal)))
```
Returns vote details for a specific voter on a proposal.

**get-proposal-count**
```clarity
(define-read-only (get-proposal-count))
```
Returns the total number of proposals created.

**get-total-shares**
```clarity
(define-read-only (get-total-shares))
```
Returns the total number of shares across all holders.

**get-voting-period**
```clarity
(define-read-only (get-voting-period))
```
Returns the current voting period duration in blocks.

**get-contract-owner**
```clarity
(define-read-only (get-contract-owner))
```
Returns the contract owner's principal address.

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy and interact with the contract:
```clarity
;; Contract is automatically deployed in console
;; Start adding holders and creating proposals
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply -p testnet
```

3. Verify deployment:
```bash
clarinet deployments check -p testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml` with production parameters

2. Thoroughly test all functionality on testnet first

3. Deploy to mainnet:
```bash
clarinet deployments apply -p mainnet
```

4. Verify the contract on Stacks Explorer

## Security Considerations

### Access Control
- **Owner Privileges**: The contract owner has exclusive rights to add, update, and remove holders. Ensure the owner key is properly secured using hardware wallets or multi-signature schemes.
- **Holder Verification**: All voting functions verify that the caller is a registered equity holder.

### Voting Integrity
- **No Double Voting**: The contract prevents holders from voting multiple times on the same proposal.
- **Immutable Votes**: Once cast, votes cannot be changed or withdrawn.
- **Time-Bound Voting**: Proposals have fixed voting periods that cannot be bypassed.

### Quorum and Majority
- **Quorum Requirement**: Proposals require participation from holders representing more than 50% of total shares.
- **Simple Majority**: Of the votes cast, the majority must be in favor for a proposal to pass.
- **Both Conditions**: A proposal must meet both quorum and majority requirements to pass.

### Best Practices
- **Proposal Review**: Carefully review all proposal details before voting.
- **Voting Period**: Ensure adequate time is set for the voting period (default ~10 days).
- **Share Distribution**: Maintain fair and appropriate distribution of shares among holders.
- **Regular Audits**: Periodically review holder list and share allocations.
- **Finalization**: Remember to finalize proposals after voting periods end.

### Known Limitations
- **No Delegation**: Holders cannot delegate their voting power to others.
- **Fixed Voting**: Vote changes are not allowed once submitted.
- **Owner Centralization**: The contract owner has significant control over holder management.
- **No Proposal Cancellation**: Proposals cannot be cancelled once created.

## Project Structure

```
HolderDAO/
├── HolderDAO_contract/
│   ├── contracts/
│   │   └── HolderDAO.clar          # Main contract file
│   ├── settings/
│   │   ├── Devnet.toml             # Local development settings
│   │   ├── Testnet.toml            # Testnet configuration
│   │   └── Mainnet.toml            # Production settings
│   ├── Clarinet.toml               # Project configuration
│   ├── package.json                # Node dependencies
│   └── tsconfig.json               # TypeScript configuration
└── README.md                        # This file
```

## Development Workflow

1. **Make Changes**: Edit the contract in `contracts/HolderDAO.clar`
2. **Check Syntax**: Run `clarinet check` to verify Clarity syntax
3. **Test Locally**: Use `clarinet console` for interactive testing
4. **Run Tests**: Execute test suite with `clarinet test`
5. **Deploy to Testnet**: Test in live environment before mainnet
6. **Audit**: Conduct security review before production deployment
7. **Deploy to Mainnet**: Final deployment for production use

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Make your changes with clear commit messages
4. Add tests for new functionality
5. Submit a pull request with detailed description

## License

This project is provided as-is for educational and development purposes. Ensure you conduct proper security audits before deploying to production.

## Support

For questions, issues, or feature requests, please open an issue in the repository.

## Acknowledgments

Built with Clarity on the Stacks blockchain, leveraging Bitcoin's security for smart contract execution.
