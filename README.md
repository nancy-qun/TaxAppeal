# TaxAppeal

TaxAppeal is a decentralized citizen voting platform built on the Stacks blockchain that enables property owners to submit assessment appeals and participate in tax policy decisions through a transparent, democratic process.

## Overview

This smart contract provides a comprehensive system for municipal tax governance, allowing property owners to challenge assessments and enabling registered voters to participate in tax policy decisions. The platform ensures transparency, accountability, and democratic participation in local tax administration.

## Features

### Property Assessment Appeals
- Submit appeals for property tax assessments with detailed reasoning
- Community voting on assessment appeals
- Transparent tracking of appeal status and voting results
- Administrative review and final status updates

### Tax Policy Proposals
- Submit proposals for tax policy changes (rates, exemptions, assessment methods)
- Time-limited voting periods for democratic decision-making
- Automatic proposal finalization based on voting results
- Minimum vote thresholds for proposal validity

### Voter Registration & Management
- Self-registration system for eligible voters
- Vote tracking and participation history
- Active voter status management
- Protection against duplicate voting

### Transparency & Governance
- Public read-only functions for all data queries
- Immutable voting records on the blockchain
- Clear status tracking for all appeals and proposals
- Owner-controlled administrative functions

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 2
- **Epoch**: 2.5

### Contract Architecture

The contract implements five main data structures:
- `appeals`: Property assessment appeals with voting data
- `proposals`: Tax policy proposals with time-limited voting
- `registered-voters`: Voter registration and activity tracking
- `appeal-votes`: Individual votes on appeals
- `proposal-votes`: Individual votes on proposals

### Key Constants
- Voting period: 144 blocks (~24 hours with 10-minute blocks)
- Error codes: 100-106 for various failure conditions
- Contract owner: Set at deployment time

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) for local development
- Node.js and npm for testing
- Stacks Wallet for interaction

### Setup
1. Clone the repository:
```bash
git clone <repository-url>
cd TaxAppeal
```

2. Install dependencies:
```bash
cd TaxAppeal_contract
npm install
```

3. Run tests:
```bash
npm test
```

4. Deploy locally:
```bash
clarinet integrate
```

## Usage Examples

### Voter Registration
```clarity
;; Register as a voter
(contract-call? .TaxAppeal register-voter)
```

### Submit Assessment Appeal
```clarity
;; Submit an appeal for property assessment
(contract-call? .TaxAppeal submit-appeal
  "123 Main Street, Anytown"  ;; property address
  u150000                     ;; current assessment
  u120000                     ;; proposed assessment
  "Property comparable sales show lower market value")
```

### Submit Tax Policy Proposal
```clarity
;; Submit a tax policy proposal
(contract-call? .TaxAppeal submit-proposal
  "Reduce Senior Citizen Tax Rate"           ;; title
  "Proposal to reduce tax rate by 25% for residents over 65"  ;; description
  "exemption"                                ;; proposal type
  u50)                                       ;; minimum votes required
```

### Vote on Appeals and Proposals
```clarity
;; Vote on an appeal (true = support, false = oppose)
(contract-call? .TaxAppeal vote-on-appeal u1 true)

;; Vote on a proposal
(contract-call? .TaxAppeal vote-on-proposal u1 false)
```

### Query Contract State
```clarity
;; Get appeal details
(contract-call? .TaxAppeal get-appeal u1)

;; Get proposal details
(contract-call? .TaxAppeal get-proposal u1)

;; Check voter registration
(contract-call? .TaxAppeal get-voter 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### Voter Management
- `register-voter()`: Register as an eligible voter
  - Returns: `(response bool uint)`
  - Errors: `u103` if already registered

#### Appeal Management
- `submit-appeal(property-address, current-assessment, proposed-assessment, reason)`: Submit property assessment appeal
  - Parameters: address (string), current value (uint), proposed value (uint), reasoning (string)
  - Returns: `(response uint uint)` with appeal ID
  - Errors: `u104` for invalid input

- `vote-on-appeal(appeal-id, support)`: Vote on an assessment appeal
  - Parameters: appeal ID (uint), support vote (bool)
  - Returns: `(response bool uint)`
  - Errors: `u102` if unauthorized, `u106` if already voted

- `update-appeal-status(appeal-id, new-status)`: Admin function to update appeal status
  - Parameters: appeal ID (uint), status (string)
  - Returns: `(response bool uint)`
  - Errors: `u100` if not owner, `u101` if appeal not found

#### Proposal Management
- `submit-proposal(title, description, proposal-type, min-votes-required)`: Submit tax policy proposal
  - Parameters: title (string), description (string), type (string), minimum votes (uint)
  - Returns: `(response uint uint)` with proposal ID
  - Errors: `u104` for invalid input

- `vote-on-proposal(proposal-id, support)`: Vote on tax policy proposal
  - Parameters: proposal ID (uint), support vote (bool)
  - Returns: `(response bool uint)`
  - Errors: `u102` if unauthorized, `u105` if voting closed

- `finalize-proposal(proposal-id)`: Finalize proposal after voting period ends
  - Parameters: proposal ID (uint)
  - Returns: `(response (string-ascii 20) uint)` with final status
  - Errors: `u101` if not found, `u105` if voting still active

### Read-Only Functions
- `get-appeal(appeal-id)`: Retrieve appeal details
- `get-proposal(proposal-id)`: Retrieve proposal details
- `get-voter(voter)`: Retrieve voter registration info
- `has-voted-on-appeal(appeal-id, voter)`: Check if voter participated in appeal
- `has-voted-on-proposal(proposal-id, voter)`: Check if voter participated in proposal
- `get-next-appeal-id()`: Get next appeal ID counter
- `get-next-proposal-id()`: Get next proposal ID counter
- `get-voting-period()`: Get current voting period setting
- `is-proposal-active(proposal-id)`: Check if proposal voting is still open

## Deployment Guide

### Testnet Deployment
1. Configure your Stacks wallet for testnet
2. Update `settings/Testnet.toml` with your deployment address
3. Deploy using Clarinet:
```bash
clarinet deployments generate --devnet
clarinet deployments apply -p deployments/testnet.yaml
```

### Mainnet Deployment
1. Configure production settings in `settings/Mainnet.toml`
2. Ensure sufficient STX tokens for deployment
3. Deploy with proper security reviews:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply -p deployments/mainnet.yaml
```

## Security Considerations

### Access Controls
- Only registered voters can participate in voting
- Only contract owner can update appeal statuses
- Voters cannot vote multiple times on the same item
- Proposals have time-limited voting windows

### Data Integrity
- All votes are immutable once cast
- Appeal and proposal data cannot be modified after creation
- Voter registration is permanent and trackable
- Status changes are logged with block height timestamps

### Potential Risks
- **Sybil Attacks**: Consider implementing additional voter verification mechanisms
- **Vote Buying**: Monitor for coordinated voting patterns
- **Centralization**: Contract owner has administrative privileges
- **Gas Costs**: Large-scale voting may incur significant transaction fees

### Recommended Practices
- Implement off-chain voter verification before registration
- Consider multi-signature requirements for administrative functions
- Regular audits of voting patterns and contract usage
- Backup governance mechanisms for contract upgrades

## Testing

The contract includes comprehensive test coverage using Vitest and Clarinet SDK:

```bash
# Run all tests
npm test

# Run tests with coverage report
npm run test:report

# Watch mode for development
npm run test:watch
```

Test coverage includes:
- Voter registration workflows
- Appeal submission and voting
- Proposal creation and voting
- Administrative functions
- Error condition handling
- Edge cases and security scenarios

## Contributing

1. Fork the repository
2. Create a feature branch
3. Add comprehensive tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with detailed description

## License

This project is licensed under the ISC License.

## Support

For questions, issues, or contributions, please open an issue in the project repository or contact the development team.