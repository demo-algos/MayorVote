# MayorVote

On-chain voting contract facilitating mayoral campaign coordination and referendum participation through transparent ballot mechanics and weighted stakeholder voting.

## Overview

MayorVote is a decentralized voting platform built on the Stacks blockchain using Clarity smart contracts. It enables transparent, verifiable mayoral elections with support for weighted voting mechanisms, allowing stakeholders to have proportional influence based on their designated voting power.

## Features

- **Decentralized Election Management**: Create and manage multiple concurrent elections on-chain
- **Candidate Registration**: Open registration system for candidates to submit their platforms
- **Weighted Voting System**: Support for stakeholder-based voting with customizable weights
- **Transparent Vote Tracking**: All votes recorded immutably on the blockchain
- **Time-Bound Elections**: Block height-based election periods with defined start and end times
- **Vote Integrity**: One vote per address per election with duplicate prevention
- **Election Lifecycle Management**: Creator-controlled election activation and termination
- **Comprehensive Read Functions**: Query election data, candidate information, and vote counts

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity 3.0
- **Contract Version**: 1.0.0
- **Epoch**: Latest

### Data Structures

#### Elections
- Election ID (auto-incrementing)
- Title (max 100 characters)
- Description (max 500 characters)
- Start block height
- End block height
- Active status
- Total vote count
- Creator principal

#### Candidates
- Candidate ID (per election)
- Name (max 50 characters)
- Platform description (max 200 characters)
- Vote count (number of voters)
- Vote weight (cumulative weighted votes)

#### Votes
- Voter principal
- Selected candidate ID
- Vote weight applied
- Block height of vote

#### Stakeholder Weights
- Configurable voting power per address
- Default weight: 1
- Set by election creator

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime and development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment and interaction

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd MayorVote
```

2. Navigate to the contract directory:
```bash
cd MayorVote_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Creating an Election

```clarity
;; Create a new election that runs for 1440 blocks (approximately 10 days)
(contract-call? .MayorVote create-election
  "2024 Mayoral Election"
  "Official election for city mayor position with focus on urban development and public services"
  u1440)

;; Returns: (ok u1) - the new election ID
```

### Registering a Candidate

```clarity
;; Register as a candidate in election #1
(contract-call? .MayorVote register-candidate
  u1
  "Jane Smith"
  "Platform focused on sustainable infrastructure, education reform, and economic development for local businesses")

;; Returns: (ok u1) - the candidate ID
```

### Setting Stakeholder Weights

```clarity
;; Election creator assigns voting weight to stakeholders
;; Give address ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM weight of 5
(contract-call? .MayorVote set-stakeholder-weight
  u1
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  u5)

;; Returns: (ok true)
```

### Casting a Vote

```clarity
;; Vote for candidate #1 in election #1
(contract-call? .MayorVote cast-vote u1 u1)

;; Returns: (ok true)
;; The vote weight is automatically applied based on stakeholder settings
```

### Querying Election Data

```clarity
;; Get election details
(contract-call? .MayorVote get-election u1)

;; Get candidate information
(contract-call? .MayorVote get-candidate u1 u1)

;; Check if address has voted
(contract-call? .MayorVote has-voted u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Check if election is open for voting
(contract-call? .MayorVote is-election-open u1)
```

### Ending an Election

```clarity
;; Only the election creator can end the election
(contract-call? .MayorVote end-election u1)

;; Returns: (ok true)
```

## Contract Functions Documentation

### Public Functions

#### `create-election`
Creates a new election with specified parameters.

**Parameters:**
- `title` (string-ascii 100): Election title
- `description` (string-ascii 500): Election description
- `duration-blocks` (uint): Number of blocks the election will run

**Returns:** `(ok uint)` - The new election ID

**Errors:**
- `err-not-found (u101)`: Invalid duration (must be > 0)

---

#### `register-candidate`
Registers a new candidate for an existing election.

**Parameters:**
- `election-id` (uint): Target election ID
- `name` (string-ascii 50): Candidate name
- `platform` (string-ascii 200): Candidate platform description

**Returns:** `(ok uint)` - The new candidate ID

**Errors:**
- `err-not-found (u101)`: Election not found
- `err-election-not-active (u103)`: Election is not active
- `err-election-ended (u104)`: Election voting period has ended

---

#### `set-stakeholder-weight`
Assigns voting weight to a stakeholder (creator only).

**Parameters:**
- `election-id` (uint): Target election ID
- `voter` (principal): Address to assign weight
- `weight` (uint): Voting weight value

**Returns:** `(ok true)`

**Errors:**
- `err-not-found (u101)`: Election not found
- `err-unauthorized (u106)`: Caller is not the election creator

---

#### `cast-vote`
Casts a weighted vote for a candidate.

**Parameters:**
- `election-id` (uint): Target election ID
- `candidate-id` (uint): Candidate to vote for

**Returns:** `(ok true)`

**Errors:**
- `err-not-found (u101)`: Election not found
- `err-invalid-candidate (u105)`: Candidate not found
- `err-already-voted (u102)`: Voter has already voted in this election
- `err-election-not-active (u103)`: Election is not active or not yet started
- `err-election-ended (u104)`: Election voting period has ended

---

#### `end-election`
Terminates an active election (creator only).

**Parameters:**
- `election-id` (uint): Election ID to end

**Returns:** `(ok true)`

**Errors:**
- `err-not-found (u101)`: Election not found
- `err-unauthorized (u106)`: Caller is not the election creator
- `err-election-not-active (u103)`: Election is already inactive

---

### Read-Only Functions

#### `get-election`
Retrieves election details.

**Parameters:**
- `election-id` (uint): Election ID

**Returns:** `(ok (optional {...}))` - Election data or none

---

#### `get-candidate`
Retrieves candidate details.

**Parameters:**
- `election-id` (uint): Election ID
- `candidate-id` (uint): Candidate ID

**Returns:** `(ok (optional {...}))` - Candidate data or none

---

#### `get-candidate-count`
Returns the total number of candidates in an election.

**Parameters:**
- `election-id` (uint): Election ID

**Returns:** `(ok {count: uint})`

---

#### `get-vote`
Retrieves a voter's vote record for an election.

**Parameters:**
- `election-id` (uint): Election ID
- `voter` (principal): Voter address

**Returns:** `(ok (optional {...}))` - Vote data or none

---

#### `get-stakeholder-weight`
Returns the voting weight assigned to an address.

**Parameters:**
- `election-id` (uint): Election ID
- `voter` (principal): Voter address

**Returns:** `(ok {weight: uint})` - Defaults to 1 if not set

---

#### `has-voted`
Checks if an address has voted in an election.

**Parameters:**
- `election-id` (uint): Election ID
- `voter` (principal): Voter address

**Returns:** `(ok bool)`

---

#### `get-current-election-id`
Returns the latest election ID.

**Returns:** `(ok uint)`

---

#### `is-election-open`
Checks if an election is currently accepting votes.

**Parameters:**
- `election-id` (uint): Election ID

**Returns:** `(ok bool)` - True if active and within voting period

---

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify the deployment:
```bash
clarinet console --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml` with production parameters

2. Ensure thorough testing on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract deployment on Stacks Explorer

### Environment Configuration

Configuration files are located in `settings/`:
- `Devnet.toml` - Local development environment
- `Testnet.toml` - Stacks testnet configuration
- `Mainnet.toml` - Production deployment settings

## Security Notes

### Access Control
- Election creators have exclusive rights to:
  - Set stakeholder voting weights
  - End elections prematurely
- No owner-only functions for general contract operations
- All users can create elections and register as candidates

### Vote Integrity
- One vote per address per election (enforced on-chain)
- Votes are immutable once cast
- Vote weights must be set before voting begins
- Block height validation ensures votes are only accepted during active periods

### Time-Based Security
- Elections use block height for timing (more reliable than timestamps)
- Start and end blocks are immutable once set
- Automatic validation prevents votes outside the election period

### Data Validation
- Maximum string lengths enforced to prevent data bloat
- All inputs validated before state changes
- Candidate and election existence verified before operations

### Potential Considerations

1. **Front-running**: Vote transactions are public on the blockchain before confirmation
2. **Election Creator Privileges**: Creators can set arbitrary stakeholder weights
3. **No Vote Withdrawal**: Votes cannot be changed once cast
4. **Early Termination**: Election creators can end elections before the scheduled end block
5. **Sybil Resistance**: Default weight of 1 for all addresses unless explicitly set by creator

### Best Practices

- Thoroughly vet election creators before participating
- Verify stakeholder weights are set fairly and transparently
- Monitor election parameters before voting
- Use time-locked or multi-sig addresses for high-stakes elections
- Audit vote counts independently using blockchain explorers
- Consider implementing additional governance layers for critical decisions

## License

Specify your license here (e.g., MIT, Apache 2.0, GPL-3.0)

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with detailed description

## Support

For issues, questions, or contributions:
- Open an issue on GitHub
- Review existing documentation
- Check Clarity language documentation: https://docs.stacks.co/clarity

## Acknowledgments

Built with Clarity on the Stacks blockchain, leveraging Bitcoin's security for decentralized voting infrastructure.
