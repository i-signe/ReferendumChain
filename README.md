# ReferendumChain

A decentralized voting system for public ballot measures and constitutional amendments built on the Stacks blockchain using Clarity smart contracts.

## Overview

ReferendumChain is a transparent, secure, and verifiable digital voting mechanism that enables communities to participate in democratic decision-making processes on the blockchain. The system supports both public ballot measures and constitutional amendments, providing a tamper-proof record of all votes and ensuring the integrity of the voting process.

## Features

### Core Voting Capabilities
- **Dual Proposal Types**: Support for both ballot measures and constitutional amendments
- **Weighted Voting**: Configurable voting weights for registered voters
- **Three Vote Options**: Voters can vote For, Against, or Abstain on any proposal
- **Flexible Voting Periods**: Customizable start and end blocks for each proposal
- **Execution Delays**: Built-in delay periods between vote completion and proposal execution

### Security & Governance
- **Voter Registration System**: Optional permissioned voting with admin-controlled voter registration
- **Proposal Validation**: Comprehensive validation of proposal parameters and voting periods
- **Vote Finalization**: Secure finalization process after voting period ends
- **Ownership Management**: Transferable contract ownership for governance transitions
- **Duplicate Vote Prevention**: Each voter can only vote once per proposal

### Transparency Features
- **On-chain Vote Recording**: All votes permanently recorded on the blockchain
- **Real-time Vote Tracking**: Track voting progress with for/against/abstain counters
- **Public Verification**: Anyone can verify voting results and proposal status
- **Comprehensive Queries**: Read-only functions for accessing proposal and vote data

## Technical Specifications

### Smart Contract Details
- **Blockchain**: Stacks
- **Language**: Clarity v2
- **Epoch**: 2.5
- **Contract Name**: ReferendumChain

### Key Parameters
- **Minimum Votes**: Configurable minimum vote threshold for proposal validity
- **Approval Threshold**: Adjustable percentage required for proposal passage (in basis points)
- **Maximum Voting Period**: 100,800 blocks (~2 weeks at 10-minute block times)
- **Vote Weight**: Default weight of 1, customizable per voter

### Error Codes
- `ERR-NOT-AUTHORIZED (u100)`: Unauthorized access attempt
- `ERR-ALREADY-VOTED (u101)`: Duplicate vote attempt
- `ERR-PROPOSAL-NOT-FOUND (u102)`: Invalid proposal ID
- `ERR-VOTING-ENDED (u103)`: Voting period has concluded
- `ERR-VOTING-NOT-STARTED (u104)`: Voting period hasn't begun
- `ERR-INVALID-PROPOSAL (u105)`: Invalid proposal parameters
- `ERR-PROPOSAL-ALREADY-EXISTS (u106)`: Duplicate proposal
- `ERR-INVALID-VOTE-TYPE (u107)`: Invalid vote type submitted
- `ERR-PROPOSAL-NOT-ACTIVE (u108)`: Proposal is not in active state
- `ERR-INVALID-DURATION (u109)`: Invalid voting duration
- `ERR-ALREADY-EXECUTED (u110)`: Proposal already executed

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v16.0.0 or higher
- [Git](https://git-scm.com/)

### Setup Instructions

1. Clone the repository:
```bash
git clone https://github.com/yourusername/ReferendumChain.git
cd ReferendumChain
```

2. Install dependencies:
```bash
cd ReferendumChain_contract
npm install
```

3. Run tests:
```bash
clarinet test
```

4. Check contract syntax:
```bash
clarinet check
```

## Usage Examples

### Initialize the Contract

```clarity
;; Initialize with minimum 10 votes required and 50% approval threshold
(contract-call? .ReferendumChain initialize u10 u5000)
```

### Register a Voter

```clarity
;; Register a voter with standard weight (1)
(contract-call? .ReferendumChain register-voter 'ST1VOTER... u1)

;; Register a voter with higher weight (3)
(contract-call? .ReferendumChain register-voter 'ST2VOTER... u3)
```

### Create a Proposal

```clarity
;; Create a ballot measure proposal
(contract-call? .ReferendumChain create-proposal
    "Increase Community Fund Allocation"
    u"Proposal to increase community development fund from 10% to 15% of treasury"
    u1  ;; TYPE-BALLOT-MEASURE
    u100  ;; Start at block 100
    u1000  ;; End at block 1000
    u50  ;; 50 block execution delay
)

;; Create a constitutional amendment
(contract-call? .ReferendumChain create-proposal
    "Amendment: Reduce Quorum Requirements"
    u"Proposal to reduce quorum from 50% to 30% for standard proposals"
    u2  ;; TYPE-CONSTITUTIONAL-AMENDMENT
    u200  ;; Start at block 200
    u2000  ;; End at block 2000
    u100  ;; 100 block execution delay
)
```

### Cast a Vote

```clarity
;; Vote FOR a proposal
(contract-call? .ReferendumChain cast-vote u1 u1)  ;; proposal-id: 1, VOTE-FOR

;; Vote AGAINST a proposal
(contract-call? .ReferendumChain cast-vote u1 u2)  ;; proposal-id: 1, VOTE-AGAINST

;; ABSTAIN from voting
(contract-call? .ReferendumChain cast-vote u1 u3)  ;; proposal-id: 1, VOTE-ABSTAIN
```

### Finalize and Execute

```clarity
;; Finalize voting after end block
(contract-call? .ReferendumChain finalize-proposal u1)

;; Execute proposal after execution delay
(contract-call? .ReferendumChain execute-proposal u1)
```

## Contract Functions Documentation

### Public Functions

#### `initialize`
Initializes the contract with voting parameters.
- **Parameters**:
  - `min-votes` (uint): Minimum votes required for validity
  - `threshold` (uint): Approval threshold in basis points (0-10000)
- **Access**: Contract owner only

#### `register-voter`
Registers a new voter with specified voting weight.
- **Parameters**:
  - `voter` (principal): Address to register
  - `weight` (uint): Voting weight (minimum 1)
- **Access**: Contract owner only

#### `create-proposal`
Creates a new voting proposal.
- **Parameters**:
  - `title` (string-ascii 256): Proposal title
  - `description` (string-utf8 2048): Detailed description
  - `proposal-type` (uint): 1 for ballot measure, 2 for constitutional amendment
  - `start-block` (uint): Block when voting begins
  - `end-block` (uint): Block when voting ends
  - `execution-delay` (uint): Blocks to wait before execution
- **Returns**: Proposal ID

#### `cast-vote`
Records a vote on an active proposal.
- **Parameters**:
  - `proposal-id` (uint): ID of the proposal
  - `vote-type` (uint): 1 (for), 2 (against), or 3 (abstain)
- **Access**: Registered voters only

#### `finalize-proposal`
Marks a proposal as ended after voting period.
- **Parameters**:
  - `proposal-id` (uint): ID of the proposal

#### `execute-proposal`
Executes a passed proposal after delay period.
- **Parameters**:
  - `proposal-id` (uint): ID of the proposal

#### `cancel-proposal`
Cancels a proposal before voting starts.
- **Parameters**:
  - `proposal-id` (uint): ID of the proposal
- **Access**: Proposer or contract owner

#### `transfer-ownership`
Transfers contract ownership to a new address.
- **Parameters**:
  - `new-owner` (principal): New owner address
- **Access**: Current owner only

### Read-Only Functions

#### `get-proposal`
Returns complete proposal details.
- **Parameters**: `proposal-id` (uint)
- **Returns**: Proposal map or none

#### `get-vote`
Returns a specific voter's vote details.
- **Parameters**:
  - `proposal-id` (uint)
  - `voter` (principal)
- **Returns**: Vote record or none

#### `has-proposal-passed`
Checks if a proposal has met passing criteria.
- **Parameters**: `proposal-id` (uint)
- **Returns**: Boolean

#### `is-voter-registered`
Checks voter registration status.
- **Parameters**: `voter` (principal)
- **Returns**: Boolean

#### `get-proposal-count`
Returns total number of proposals created.
- **Returns**: uint

#### `get-voting-parameters`
Returns current contract configuration.
- **Returns**: Map with minimum-votes, approval-threshold, and contract-owner

#### `get-voting-results`
Returns comprehensive voting results for a proposal.
- **Parameters**: `proposal-id` (uint)
- **Returns**: Map with vote counts, pass status, and current status

## Deployment Guide

### Local Development (Devnet)

1. Start local Stacks node:
```bash
clarinet integrate
```

2. Deploy contract:
```bash
clarinet deploy --manifest-path=./Clarinet.toml
```

### Testnet Deployment

1. Configure testnet settings:
```bash
cd ReferendumChain_contract
# Edit settings/Testnet.toml with your wallet configuration
```

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Initialize the contract:
```bash
# Use Stacks CLI or web wallet to call initialize function
stx call_contract_func <contract-address> ReferendumChain initialize u10 u5000
```

### Mainnet Deployment

1. Configure mainnet settings:
```bash
cd ReferendumChain_contract
# Edit settings/Mainnet.toml with production wallet
```

2. Audit checklist:
- [ ] Contract code reviewed by security team
- [ ] Test coverage > 90%
- [ ] Gas optimization completed
- [ ] Emergency procedures documented
- [ ] Multi-sig wallet configured for ownership

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Post-deployment:
- Initialize contract with production parameters
- Transfer ownership to multi-sig wallet
- Register initial voter set
- Monitor first proposals closely

## Security Notes

### Best Practices
1. **Voter Registration**: Keep voter registration permissioned in production environments to prevent Sybil attacks
2. **Proposal Validation**: Always validate proposal parameters before creation
3. **Execution Delays**: Use appropriate execution delays for high-impact proposals
4. **Weight Distribution**: Carefully consider vote weight distribution to maintain fairness

### Security Considerations
- **Double Voting Prevention**: Contract enforces one vote per address per proposal
- **Time-bound Voting**: Proposals have defined start and end blocks to prevent manipulation
- **Immutable Records**: All votes are permanently recorded on-chain
- **Access Controls**: Administrative functions restricted to contract owner
- **Parameter Bounds**: Voting duration limited to prevent indefinite proposals

### Audit Recommendations
1. Conduct formal security audit before mainnet deployment
2. Implement time-locks for critical parameter changes
3. Consider implementing emergency pause functionality
4. Add event emission for better off-chain monitoring
5. Implement proposal categorization for different approval thresholds

### Known Limitations
- No vote delegation mechanism (by design for simplicity)
- No vote changing after submission (ensures integrity)
- Execution is binary (pass/fail) without partial implementation
- Gas costs may be significant for proposals with many voters

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/your-feature`)
3. Commit changes (`git commit -am 'Add your feature'`)
4. Push to branch (`git push origin feature/your-feature`)
5. Create a Pull Request

### Development Guidelines
- Write comprehensive tests for new features
- Update documentation for API changes
- Follow existing code style and conventions
- Ensure all tests pass before submitting PR

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions, issues, or feature requests:
- Open an issue on GitHub
- Contact the development team
- Join our community Discord

## Roadmap

### Phase 1 (Current)
- [x] Core voting mechanism
- [x] Voter registration
- [x] Proposal management
- [ ] Comprehensive test suite

### Phase 2
- [ ] Vote delegation system
- [ ] Quadratic voting option
- [ ] Multi-signature proposals
- [ ] Emergency pause mechanism

### Phase 3
- [ ] Cross-chain voting support
- [ ] ZK-proof private voting
- [ ] Proposal templates
- [ ] Automated execution hooks

## Acknowledgments

Built on the Stacks blockchain, leveraging the security and transparency of Bitcoin through the Proof of Transfer consensus mechanism.