# MissionChain

A decentralized collective charity coordination platform built on the Stacks blockchain, enabling transparent mission prioritization and contribution distribution with escrow-locked capital release mechanics.

## Overview

MissionChain is a smart contract platform that revolutionizes charitable giving by providing transparent fund management, community-driven mission prioritization, and milestone-based fund releases. All contributions are held in escrow until specific milestones are completed, ensuring accountability and transparency in charitable operations.

## Features

### Core Functionality

- **Mission Creation**: Create charitable missions with defined goals and funding targets
- **Escrow-Based Contributions**: All donations are automatically locked in escrow for security
- **Community Voting**: Transparent mission prioritization through weighted voting system
- **Milestone-Based Releases**: Funds released incrementally as milestones are achieved
- **Refund Mechanism**: Contributors can request refunds for closed missions with remaining escrow funds
- **Transparent Tracking**: Complete visibility of contributions, votes, and fund distributions

### Key Benefits

- **Accountability**: Milestone-based fund release ensures mission creators deliver on promises
- **Transparency**: All transactions and votes are recorded on-chain
- **Security**: Escrow system protects contributor funds until proper conditions are met
- **Community Governance**: Democratic mission prioritization through voting
- **Flexibility**: Mission creators can define custom milestones and funding requirements

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Language**: Clarity (Version 3)
- **Epoch**: Latest

### Smart Contract Architecture

#### Data Structures

**Missions**
```clarity
{
  creator: principal,
  title: (string-ascii 100),
  description: (string-ascii 500),
  target-amount: uint,
  raised-amount: uint,
  status: (string-ascii 20),
  created-at: uint,
  vote-count: uint
}
```

**Milestones**
```clarity
{
  mission-id: uint,
  description: (string-ascii 200),
  amount: uint,
  completed: bool,
  approved-by: uint
}
```

**Contributions**
```clarity
{
  contributor: principal,
  mission-id: uint,
  amount: uint
}
```

**Votes**
```clarity
{
  voter: principal,
  mission-id: uint,
  weight: uint
}
```

**Escrow Balances**
```clarity
{
  mission-id: uint,
  balance: uint
}
```

#### Error Codes

| Code | Description |
|------|-------------|
| u100 | Owner only operation |
| u101 | Mission or milestone not found |
| u102 | Already exists |
| u103 | Unauthorized operation |
| u104 | Insufficient funds |
| u105 | Mission closed |
| u106 | Mission not funded |
| u107 | Invalid amount |
| u108 | Already voted |
| u109 | Milestone incomplete |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0 or higher
- [Node.js](https://nodejs.org/) v18 or higher (for testing)
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd MissionChain
```

2. Navigate to the contract directory:
```bash
cd MissionChain_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

5. Run tests:
```bash
npm test
```

## Usage Examples

### Creating a Mission

```clarity
(contract-call? .MissionChain create-mission
  "Clean Ocean Initiative"
  "Remove plastic waste from coastal areas in 10 cities"
  u100000000)  ;; 100 STX target
```

### Contributing to a Mission

```clarity
(contract-call? .MissionChain contribute
  u1           ;; mission-id
  u10000000)   ;; 10 STX contribution
```

### Voting for Mission Prioritization

```clarity
(contract-call? .MissionChain vote-mission
  u1    ;; mission-id
  u5)   ;; vote weight
```

### Creating a Milestone

```clarity
(contract-call? .MissionChain create-milestone
  u1                                        ;; mission-id
  "Complete Phase 1: Beach cleanup setup"
  u25000000)                                ;; 25 STX release amount
```

### Completing a Milestone and Releasing Funds

```clarity
(contract-call? .MissionChain complete-milestone
  u1)  ;; milestone-id
```

### Requesting a Refund

```clarity
(contract-call? .MissionChain request-refund
  u1)  ;; mission-id
```

### Closing a Mission

```clarity
(contract-call? .MissionChain close-mission
  u1)  ;; mission-id
```

## Contract Functions Documentation

### Public Functions

#### create-mission
Creates a new charitable mission.

**Parameters:**
- `title` (string-ascii 100): Mission title
- `description` (string-ascii 500): Detailed mission description
- `target-amount` (uint): Fundraising goal in microSTX

**Returns:** `(response uint uint)` - Mission ID on success

**Access:** Any user

---

#### contribute
Make a contribution to a mission. Funds are automatically transferred to escrow.

**Parameters:**
- `mission-id` (uint): Target mission identifier
- `amount` (uint): Contribution amount in microSTX

**Returns:** `(response bool uint)`

**Requirements:**
- Mission must be active
- Amount must be greater than zero
- Sufficient STX balance in caller's wallet

**Access:** Any user

---

#### vote-mission
Vote for mission prioritization with weighted votes.

**Parameters:**
- `mission-id` (uint): Mission to vote for
- `weight` (uint): Vote weight

**Returns:** `(response bool uint)`

**Requirements:**
- Mission must be active
- User must not have already voted for this mission
- Weight must be greater than zero

**Access:** Any user (one vote per mission)

---

#### create-milestone
Create a milestone for capital release tracking.

**Parameters:**
- `mission-id` (uint): Associated mission
- `description` (string-ascii 200): Milestone description
- `amount` (uint): Amount to release upon completion in microSTX

**Returns:** `(response uint uint)` - Milestone ID on success

**Requirements:**
- Caller must be mission creator
- Amount must be greater than zero

**Access:** Mission creator only

---

#### complete-milestone
Mark a milestone as complete and release funds from escrow.

**Parameters:**
- `milestone-id` (uint): Milestone identifier

**Returns:** `(response bool uint)`

**Requirements:**
- Caller must be mission creator
- Milestone must not already be completed
- Sufficient funds in escrow
- Releases funds to mission creator automatically

**Access:** Mission creator only

---

#### close-mission
Close a mission, preventing further contributions.

**Parameters:**
- `mission-id` (uint): Mission to close

**Returns:** `(response bool uint)`

**Requirements:**
- Caller must be mission creator
- Mission must be currently active

**Access:** Mission creator only

---

#### request-refund
Request a refund for contributions to a closed mission.

**Parameters:**
- `mission-id` (uint): Mission identifier

**Returns:** `(response bool uint)`

**Requirements:**
- Mission must be closed
- Caller must have contributed to the mission
- Sufficient funds must remain in escrow
- Automatically transfers refund to contributor

**Access:** Contributors only

---

### Read-Only Functions

#### get-mission
Retrieve mission details.

**Parameters:**
- `mission-id` (uint): Mission identifier

**Returns:** `(response (optional mission-data) uint)`

---

#### get-milestone
Retrieve milestone details.

**Parameters:**
- `milestone-id` (uint): Milestone identifier

**Returns:** `(response (optional milestone-data) uint)`

---

#### get-contribution
Get contribution amount for a specific contributor and mission.

**Parameters:**
- `contributor` (principal): Contributor address
- `mission-id` (uint): Mission identifier

**Returns:** `(response (optional {amount: uint}) uint)`

---

#### get-escrow-balance
Get current escrow balance for a mission.

**Parameters:**
- `mission-id` (uint): Mission identifier

**Returns:** `(response (optional {balance: uint}) uint)`

---

#### get-vote
Retrieve vote information for a specific voter and mission.

**Parameters:**
- `voter` (principal): Voter address
- `mission-id` (uint): Mission identifier

**Returns:** `(response (optional {weight: uint}) uint)`

---

#### get-mission-count
Get total number of missions created.

**Returns:** `(response uint uint)`

---

#### get-milestone-count
Get total number of milestones created.

**Returns:** `(response uint uint)`

---

## Development

### Project Structure

```
MissionChain/
├── README.md
└── MissionChain_contract/
    ├── Clarinet.toml
    ├── package.json
    ├── vitest.config.js
    ├── contracts/
    │   └── MissionChain.clar
    ├── tests/
    │   └── MissionChain.test.ts
    └── settings/
        ├── Devnet.toml
        ├── Testnet.toml
        └── Mainnet.toml
```

### Running Tests

Execute the test suite:
```bash
npm test
```

Run tests with coverage and cost reports:
```bash
npm run test:report
```

Watch mode for continuous testing:
```bash
npm run test:watch
```

### Local Development

Start a local Clarinet console:
```bash
clarinet console
```

Check contract for errors:
```bash
clarinet check
```

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

3. Verify deployment:
```bash
clarinet deployments check --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml` with production parameters

2. Ensure thorough testing on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

4. Verify the contract on the Stacks Explorer

### Post-Deployment

After deployment, you will receive a contract principal address in the format:
```
<deployer-address>.MissionChain
```

Save this address for interacting with your deployed contract.

## Security Considerations

### Contract Security Features

- **Escrow Protection**: All contributions are held in the contract until milestones are completed or refunds are requested
- **Access Control**: Critical functions like milestone completion and mission closure are restricted to mission creators
- **Validation Checks**: All inputs are validated before state changes
- **Atomic Operations**: All fund transfers use Clarity's built-in transfer functions
- **No External Dependencies**: Contract is self-contained with no external contract calls

### Best Practices for Users

1. **Mission Creators**
   - Define clear, achievable milestones
   - Set realistic funding targets
   - Provide regular updates to contributors
   - Complete milestones promptly to maintain trust

2. **Contributors**
   - Review mission details carefully before contributing
   - Monitor milestone progress
   - Vote to prioritize missions you support
   - Request refunds for failed or closed missions when appropriate

3. **Voters**
   - Evaluate missions based on feasibility and impact
   - Participate in prioritization to guide community focus
   - Note: Each address can only vote once per mission

### Known Limitations

- Milestones are self-reported by mission creators (no automated verification)
- Vote weights are not tied to contribution amounts
- No dispute resolution mechanism built into the contract
- Refunds can only be requested after mission is closed
- Mission creators control milestone completion

### Audit Status

This contract has not undergone a formal security audit. Users should:
- Test thoroughly on testnet before using on mainnet
- Start with small amounts to validate functionality
- Consider obtaining a professional audit before production use with significant funds

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/improvement`)
3. Write tests for new functionality
4. Ensure all tests pass (`npm test`)
5. Submit a pull request with a clear description of changes

## License

This project is provided as-is for educational and development purposes. Review the license file for specific terms.

## Support

For questions, issues, or feature requests:
- Open an issue in the repository
- Review existing documentation and tests
- Check Stacks and Clarity documentation for blockchain-specific questions

## Resources

- [Clarity Language Documentation](https://docs.stacks.co/clarity/)
- [Stacks Blockchain Documentation](https://docs.stacks.co/)
- [Clarinet Documentation](https://github.com/hirosystems/clarinet)
- [Hiro Platform](https://www.hiro.so/)

---

Built with Clarity on Stacks Blockchain
