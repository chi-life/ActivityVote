# ActivityVote

A decentralized decision platform for group activity planning and entertainment choices using preference voting and democratic activity funding mechanics on the Stacks blockchain.

## Overview

ActivityVote is a smart contract built with Clarity that enables groups to democratically propose, vote on, and fund activities collectively. The platform combines preference-based voting (1-5 rating system) with crowdfunding mechanics to help communities make decisions and allocate resources for group activities.

## Features

- **Democratic Proposal System**: Create activity proposals with customizable funding goals and durations
- **Preference Voting**: Vote on proposals using a 1-5 preference score to indicate interest level
- **Crowdfunding Mechanics**: Contribute STX tokens to fund approved activities
- **Funding Goal Tracking**: Real-time monitoring of funding progress toward proposal goals
- **Automatic Fund Distribution**: Funds are transferred to proposal creators once goals are met
- **Refund Protection**: Contributors can claim refunds if proposals are cancelled or expire without meeting funding goals
- **Voter History Tracking**: Track participation and contribution history for each voter
- **Proposal Lifecycle Management**: Support for active, expired, executed, and cancelled states

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity v3
- **Token Standard**: STX (native Stacks token)
- **Contract Version**: 1.0.0

### Data Structures

**Proposals**
- Unique proposal ID
- Creator principal
- Title (max 100 characters)
- Description (max 500 characters)
- Funding goal and current funding amount
- Creation and expiration block heights
- Status tracking (active, expired, executed, cancelled)
- Vote counts and preference scores

**Votes**
- Individual voter preferences (1-5 scale)
- Contribution amounts per voter
- Vote timestamp (block height)

**Contributions**
- Tracking of STX contributions per proposal and contributor
- Support for multiple contributions from the same user

**Voter History**
- Total votes cast
- Total STX contributed across all proposals

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment and testing

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ActivityVote
```

2. Navigate to the contract directory:
```bash
cd ActivityVote_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Creating a Proposal

Create a new activity proposal with a funding goal and duration:

```clarity
(contract-call? .ActivityVote create-proposal
  "Beach Volleyball Tournament"
  "Organize a weekend beach volleyball tournament with prizes and food"
  u5000000  ;; 5 STX funding goal (in microSTX)
  u1440     ;; Duration: ~10 days (144 blocks/day)
)
```

### Voting on a Proposal

Vote on a proposal with a preference score (1-5):

```clarity
(contract-call? .ActivityVote vote-on-proposal
  u1            ;; Proposal ID
  u5            ;; Preference score (1=low interest, 5=high interest)
)
```

### Contributing Funds

Contribute STX tokens to help fund a proposal:

```clarity
(contract-call? .ActivityVote contribute-to-proposal
  u1            ;; Proposal ID
  u1000000      ;; 1 STX (in microSTX)
)
```

### Executing a Funded Proposal

Once the funding goal is met, execute the proposal to transfer funds:

```clarity
(contract-call? .ActivityVote execute-proposal
  u1            ;; Proposal ID
)
```

### Cancelling a Proposal

Proposal creators can cancel their active proposals:

```clarity
(contract-call? .ActivityVote cancel-proposal
  u1            ;; Proposal ID
)
```

### Claiming a Refund

Contributors can claim refunds for cancelled or failed proposals:

```clarity
(contract-call? .ActivityVote claim-refund
  u1            ;; Proposal ID
)
```

## Contract Functions Documentation

### Public Functions

#### create-proposal
```clarity
(create-proposal (title (string-ascii 100)) (description (string-ascii 500)) (funding-goal uint) (duration uint))
```
Creates a new activity proposal.

**Parameters:**
- `title`: Proposal title (max 100 characters)
- `description`: Detailed description (max 500 characters)
- `funding-goal`: Target amount in microSTX
- `duration`: Proposal duration in blocks

**Returns:** `(ok proposal-id)` on success

**Errors:**
- `ERR_INSUFFICIENT_FUNDS (u106)`: Funding goal must be greater than 0
- `ERR_PROPOSAL_EXPIRED (u102)`: Duration must be greater than 0

#### vote-on-proposal
```clarity
(vote-on-proposal (proposal-id uint) (preference-score uint))
```
Vote on an active proposal with a preference rating.

**Parameters:**
- `proposal-id`: ID of the proposal to vote on
- `preference-score`: Rating from 1 (low interest) to 5 (high interest)

**Returns:** `(ok true)` on success

**Errors:**
- `ERR_PROPOSAL_NOT_FOUND (u101)`: Proposal doesn't exist
- `ERR_PROPOSAL_NOT_ACTIVE (u103)`: Proposal is not active
- `ERR_PROPOSAL_EXPIRED (u102)`: Proposal has expired
- `ERR_ALREADY_VOTED (u104)`: User has already voted
- `ERR_INVALID_PREFERENCE (u105)`: Score must be 1-5

#### contribute-to-proposal
```clarity
(contribute-to-proposal (proposal-id uint) (amount uint))
```
Contribute STX tokens to fund a proposal.

**Parameters:**
- `proposal-id`: ID of the proposal to fund
- `amount`: Amount in microSTX to contribute

**Returns:** `(ok true)` on success

**Errors:**
- `ERR_PROPOSAL_NOT_FOUND (u101)`: Proposal doesn't exist
- `ERR_PROPOSAL_NOT_ACTIVE (u103)`: Proposal is not active
- `ERR_PROPOSAL_EXPIRED (u102)`: Proposal has expired
- `ERR_INSUFFICIENT_FUNDS (u106)`: Amount must be greater than 0

#### execute-proposal
```clarity
(execute-proposal (proposal-id uint))
```
Execute a proposal that has met its funding goal, transferring funds to the creator.

**Parameters:**
- `proposal-id`: ID of the proposal to execute

**Returns:** `(ok true)` on success

**Errors:**
- `ERR_PROPOSAL_NOT_FOUND (u101)`: Proposal doesn't exist
- `ERR_PROPOSAL_ALREADY_EXECUTED (u108)`: Proposal already executed
- `ERR_FUNDING_GOAL_NOT_MET (u109)`: Funding goal not reached

#### cancel-proposal
```clarity
(cancel-proposal (proposal-id uint))
```
Cancel an active proposal (creator only).

**Parameters:**
- `proposal-id`: ID of the proposal to cancel

**Returns:** `(ok true)` on success

**Errors:**
- `ERR_PROPOSAL_NOT_FOUND (u101)`: Proposal doesn't exist
- `ERR_NOT_AUTHORIZED (u100)`: Only creator can cancel
- `ERR_PROPOSAL_NOT_ACTIVE (u103)`: Proposal is not active

#### claim-refund
```clarity
(claim-refund (proposal-id uint))
```
Claim a refund for contributions to cancelled or failed proposals.

**Parameters:**
- `proposal-id`: ID of the proposal to claim refund from

**Returns:** `(ok refund-amount)` on success

**Errors:**
- `ERR_PROPOSAL_NOT_FOUND (u101)`: Proposal doesn't exist
- `ERR_INSUFFICIENT_FUNDS (u106)`: No contribution found
- `ERR_PROPOSAL_NOT_ACTIVE (u103)`: Refund conditions not met

### Read-Only Functions

#### get-proposal
```clarity
(get-proposal (proposal-id uint))
```
Retrieve complete proposal details.

**Returns:** `(ok (optional proposal-data))`

#### get-vote
```clarity
(get-vote (proposal-id uint) (voter principal))
```
Get vote details for a specific voter on a proposal.

**Returns:** `(ok (optional vote-data))`

#### get-contribution
```clarity
(get-contribution (proposal-id uint) (contributor principal))
```
Get contribution amount for a specific contributor.

**Returns:** `(ok (optional contribution-data))`

#### get-voter-history
```clarity
(get-voter-history (voter principal))
```
Retrieve voting and contribution history for a voter.

**Returns:** `(ok (optional history-data))`

#### get-average-preference
```clarity
(get-average-preference (proposal-id uint))
```
Calculate the average preference score for a proposal.

**Returns:** `(ok average-score)` or `ERR_PROPOSAL_NOT_FOUND`

#### get-funding-progress
```clarity
(get-funding-progress (proposal-id uint))
```
Get funding progress as a percentage (0-100+).

**Returns:** `(ok percentage)` or `ERR_PROPOSAL_NOT_FOUND`

#### is-proposal-active
```clarity
(is-proposal-active (proposal-id uint))
```
Check if a proposal is currently active and accepting votes/contributions.

**Returns:** `(ok boolean)` or `ERR_PROPOSAL_NOT_FOUND`

#### get-proposal-count
```clarity
(get-proposal-count)
```
Get the total number of proposals created.

**Returns:** `(ok count)`

## Deployment Guide

### Local Development (Devnet)

1. Start the local Clarinet console:
```bash
clarinet console
```

2. Deploy and test in the REPL:
```clarity
(contract-call? .ActivityVote create-proposal "Test Activity" "Description" u1000000 u100)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply -p ActivityVote_contract -n testnet
```

3. Verify deployment using Stacks Explorer:
```
https://explorer.stacks.co/?chain=testnet
```

### Mainnet Deployment

1. Review and test thoroughly on testnet

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy to mainnet:
```bash
clarinet deployments apply -p ActivityVote_contract -n mainnet
```

4. Document the deployed contract address for users

## Security Notes

### Smart Contract Security

- **Reentrancy Protection**: Contract uses built-in Clarity safety features that prevent reentrancy attacks
- **Integer Overflow**: Clarity's uint type prevents overflow/underflow vulnerabilities
- **Authorization Checks**: All sensitive operations verify caller permissions
- **State Validation**: Extensive validation ensures proposals are in correct states before operations

### Best Practices

1. **Funding Goals**: Set realistic funding goals based on actual activity costs
2. **Duration Settings**: Choose appropriate durations (recommended: 1440 blocks = ~10 days)
3. **Preference Voting**: Use the full 1-5 scale to provide meaningful feedback
4. **Refund Claims**: Monitor proposal status and claim refunds promptly if eligible
5. **Transaction Verification**: Always verify proposal details before contributing funds

### Known Limitations

- **No Vote Modification**: Votes cannot be changed once cast
- **No Partial Refunds**: Refunds are all-or-nothing per contributor
- **Block Height Dependency**: Proposal expiration depends on block production rate
- **No Multisig Support**: Single creator per proposal
- **Fixed Preference Scale**: 1-5 rating system is hardcoded

### Audit Recommendations

Before production use, consider:
- Third-party smart contract security audit
- Comprehensive unit and integration testing
- Stress testing with various proposal scenarios
- Community review period
- Bug bounty program

## Error Codes Reference

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR_NOT_AUTHORIZED | Caller not authorized for this operation |
| u101 | ERR_PROPOSAL_NOT_FOUND | Proposal ID does not exist |
| u102 | ERR_PROPOSAL_EXPIRED | Proposal has passed expiration block |
| u103 | ERR_PROPOSAL_NOT_ACTIVE | Proposal status is not active |
| u104 | ERR_ALREADY_VOTED | User has already voted on this proposal |
| u105 | ERR_INVALID_PREFERENCE | Preference score must be 1-5 |
| u106 | ERR_INSUFFICIENT_FUNDS | Amount must be greater than zero |
| u107 | ERR_PROPOSAL_NOT_FUNDED | Proposal funding requirements not met |
| u108 | ERR_PROPOSAL_ALREADY_EXECUTED | Proposal has already been executed |
| u109 | ERR_FUNDING_GOAL_NOT_MET | Current funding below required goal |

## Status Constants

| Value | Constant | Description |
|-------|----------|-------------|
| u1 | STATUS_ACTIVE | Proposal is active and accepting votes/funds |
| u2 | STATUS_EXPIRED | Proposal duration has elapsed |
| u3 | STATUS_EXECUTED | Proposal funded and executed successfully |
| u4 | STATUS_CANCELLED | Proposal cancelled by creator |

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write or update tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with a clear description

## License

This project is provided as-is for educational and development purposes. Review and modify according to your needs before production deployment.

## Support

For issues, questions, or contributions:
- Open an issue in the repository
- Review existing documentation and code comments
- Test thoroughly on devnet/testnet before mainnet deployment

## Acknowledgments

Built with Clarity on the Stacks blockchain, leveraging Bitcoin's security for smart contract execution.
