# TokenGov

Token-weighted consensus engine for DeFi protocol governance on the Stacks blockchain.

## Overview

TokenGov is a comprehensive governance system built with Clarity smart contracts that enables token-weighted voting for decentralized protocol governance. The system allows token holders to create proposals, vote on governance decisions, and execute approved changes, with voting power proportional to token holdings.

## Features

- **Token-Based Voting**: Voting power is directly proportional to governance token holdings
- **Proposal Management**: Create, vote on, and execute governance proposals
- **Delegation Support**: Delegate voting power to trusted representatives
- **Quorum Requirements**: Configurable quorum thresholds ensure sufficient participation
- **Time-Bound Voting**: Proposals have defined voting periods with start and end blocks
- **Vote Tracking**: Complete transparency with on-chain vote recording
- **Proposal Cancellation**: Proposers and contract owners can cancel active proposals
- **Security Safeguards**: Multiple validation checks prevent double voting and unauthorized actions

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks
- **Language**: Clarity 3.0
- **Contract Version**: 1.0.0

### Governance Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| Proposal Duration | 1440 blocks | Approximately 10 days (assuming 10-minute blocks) |
| Minimum Proposal Threshold | 1000 tokens | Minimum tokens required to create a proposal |
| Quorum Percentage | 20% | Percentage of total supply that must vote for validity |

### Token Specifications

The contract implements a fungible token (`gov-token`) that serves as the governance token. Token balances determine voting power and proposal creation eligibility.

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Unauthorized action attempt |
| u101 | ERR-PROPOSAL-NOT-FOUND | Proposal ID does not exist |
| u102 | ERR-PROPOSAL-EXPIRED | Voting period has ended |
| u103 | ERR-PROPOSAL-NOT-ACTIVE | Proposal is not currently active |
| u104 | ERR-ALREADY-VOTED | User has already voted on this proposal |
| u105 | ERR-INSUFFICIENT-BALANCE | Insufficient token balance |
| u106 | ERR-PROPOSAL-NOT-PASSED | Proposal did not meet passing criteria |
| u107 | ERR-PROPOSAL-ALREADY-EXECUTED | Proposal has already been executed |
| u108 | ERR-INVALID-PROPOSAL | Proposal data is invalid |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- Node.js (v14 or higher)
- Git

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd TokenGov
```

2. Navigate to the contract directory:
```bash
cd TokenGov_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the installation:
```bash
clarinet check
```

## Usage Examples

### Creating a Proposal

To create a new governance proposal, you must hold at least 1000 governance tokens:

```clarity
(contract-call? .TokenGov create-proposal
    "Increase staking rewards"
    "This proposal aims to increase staking rewards from 5% to 7% annually to incentivize more network participation"
)
```

**Returns**: `(ok proposal-id)` where `proposal-id` is a unique identifier for the proposal.

### Voting on a Proposal

Cast your vote on an active proposal:

```clarity
;; Vote in favor
(contract-call? .TokenGov vote u1 true)

;; Vote against
(contract-call? .TokenGov vote u1 false)
```

**Parameters**:
- `proposal-id`: The ID of the proposal
- `support`: `true` to vote for, `false` to vote against

### Delegating Voting Power

Delegate your voting power to another address:

```clarity
(contract-call? .TokenGov delegate 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

Remove delegation:

```clarity
(contract-call? .TokenGov undelegate)
```

### Executing a Proposal

Once a proposal has passed and the voting period has ended:

```clarity
(contract-call? .TokenGov execute-proposal u1)
```

### Transferring Tokens

Transfer governance tokens to another address:

```clarity
(contract-call? .TokenGov transfer u100 tx-sender 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### Token Management

**`mint`**
```clarity
(define-public (mint (amount uint) (recipient principal)))
```
Mints new governance tokens. Only callable by contract owner.

**`transfer`**
```clarity
(define-public (transfer (amount uint) (sender principal) (recipient principal)))
```
Transfers tokens from sender to recipient. Sender must be tx-sender.

#### Delegation

**`delegate`**
```clarity
(define-public (delegate (delegatee principal)))
```
Delegates voting power to another address.

**`undelegate`**
```clarity
(define-public (undelegate))
```
Removes current delegation.

#### Proposal Management

**`create-proposal`**
```clarity
(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500))))
```
Creates a new governance proposal. Requires minimum token threshold.

**`vote`**
```clarity
(define-public (vote (proposal-id uint) (support bool)))
```
Casts a vote on an active proposal. Each address can vote once per proposal.

**`execute-proposal`**
```clarity
(define-public (execute-proposal (proposal-id uint)))
```
Executes a proposal that has passed. Validates quorum and majority requirements.

**`cancel-proposal`**
```clarity
(define-public (cancel-proposal (proposal-id uint)))
```
Cancels a proposal. Only callable by proposer or contract owner.

### Read-Only Functions

**`get-balance`**
```clarity
(define-read-only (get-balance (account principal)))
```
Returns the token balance for an account.

**`get-voting-power`**
```clarity
(define-read-only (get-voting-power (account principal)))
```
Returns the voting power for an account (currently equals balance).

**`get-total-supply`**
```clarity
(define-read-only (get-total-supply))
```
Returns the total supply of governance tokens.

**`get-proposal`**
```clarity
(define-read-only (get-proposal (proposal-id uint)))
```
Returns complete proposal details including votes and status.

**`get-proposal-count`**
```clarity
(define-read-only (get-proposal-count))
```
Returns the total number of proposals created.

**`get-vote`**
```clarity
(define-read-only (get-vote (proposal-id uint) (voter principal)))
```
Returns vote details for a specific voter on a proposal.

**`has-proposal-passed`**
```clarity
(define-read-only (has-proposal-passed (proposal-id uint)))
```
Checks if a proposal has met passing criteria (quorum and majority).

**`is-proposal-active`**
```clarity
(define-read-only (is-proposal-active (proposal-id uint)))
```
Checks if a proposal is currently active and accepting votes.

**`get-delegation`**
```clarity
(define-read-only (get-delegation (delegator principal)))
```
Returns the delegatee address for a delegator, if any.

## Deployment Guide

### Local Development (Devnet)

1. Start the local development environment:
```bash
clarinet integrate
```

2. Deploy the contract:
```bash
clarinet deployments generate --devnet
clarinet deployments apply --devnet
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Generate deployment plan:
```bash
clarinet deployments generate --testnet
```

3. Review the deployment plan and apply:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml` with production parameters

2. Thoroughly test on testnet before mainnet deployment

3. Generate mainnet deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Review carefully and deploy:
```bash
clarinet deployments apply --mainnet
```

**Important**: Ensure you have sufficient STX for transaction fees and that you have thoroughly audited the contract before mainnet deployment.

## Security Notes

### Security Considerations

1. **Double Voting Prevention**: The contract prevents users from voting multiple times on the same proposal through vote tracking.

2. **Authorization Checks**: All state-changing functions include proper authorization checks to prevent unauthorized access.

3. **Proposal Validation**: Proposals are validated for active status, timing, and execution state before allowing votes or execution.

4. **Balance Verification**: Token transfers and voting operations verify sufficient balances before execution.

5. **Immutable Votes**: Once cast, votes cannot be changed, ensuring vote integrity.

### Known Limitations

1. **Delegation Implementation**: The current delegation system tracks delegations but does not yet aggregate voting power from delegators. This feature requires enhancement in future versions.

2. **Execution Logic**: The `execute-proposal` function marks proposals as executed but does not implement actual governance actions. Integration with protocol-specific execution logic is required.

3. **Snapshot Voting**: Voting power is calculated at the time of voting, not at proposal creation. Users could acquire tokens specifically to vote on active proposals.

4. **No Vote Withdrawal**: Once a vote is cast, it cannot be withdrawn or changed.

### Best Practices

- **Proposal Threshold**: The 1000 token threshold prevents spam proposals but should be adjusted based on token distribution and total supply.

- **Quorum Settings**: The 20% quorum ensures meaningful participation. Adjust based on community size and engagement patterns.

- **Voting Duration**: 1440 blocks (approximately 10 days) provides sufficient time for community review and voting.

- **Regular Audits**: Conduct regular security audits, especially before implementing execution logic for critical protocol changes.

- **Multi-Signature**: Consider implementing multi-signature requirements for sensitive operations like minting tokens.

### Audit Recommendations

Before production deployment:

1. Conduct a professional smart contract security audit
2. Perform comprehensive unit and integration testing
3. Run static analysis tools (Clarinet's built-in checker)
4. Test edge cases and failure scenarios
5. Implement timelock mechanisms for critical parameter changes
6. Establish emergency pause functionality for critical issues

## Development

### Running Tests

```bash
clarinet test
```

### Checking Contract

```bash
clarinet check
```

### Console Testing

Start an interactive Clarity console:

```bash
clarinet console
```

Example console commands:
```clarity
;; Mint tokens
(contract-call? .TokenGov mint u10000 tx-sender)

;; Check balance
(contract-call? .TokenGov get-balance tx-sender)

;; Create a proposal
(contract-call? .TokenGov create-proposal "Test Proposal" "This is a test proposal description")
```

## Contributing

Contributions are welcome. Please ensure all changes:

1. Pass existing tests
2. Include new tests for new functionality
3. Follow Clarity best practices
4. Include documentation updates
5. Have been tested on devnet/testnet

## License

[Specify your license here]

## Contact

[Specify contact information or community channels]

## Acknowledgments

Built with Clarity for the Stacks blockchain ecosystem.
