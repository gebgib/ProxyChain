# ProxyChain

Digital proxy infrastructure for corporate governance events on the Stacks blockchain.

## Overview

ProxyChain is a Clarity smart contract that enables digital proxy voting for corporate governance. It allows shareholders to participate directly in governance events or delegate their voting rights to trusted representatives, providing a transparent and secure infrastructure for corporate decision-making on the blockchain.

## Features

- **Shareholder Registry**: Maintain an on-chain registry of shareholders with their respective share counts
- **Governance Events**: Create and manage time-bound governance events (e.g., annual meetings, special votes)
- **Proposal Management**: Submit and track proposals within governance events
- **Direct Voting**: Shareholders can cast votes directly on proposals with their full share weight
- **Proxy Delegation**: Shareholders can delegate voting rights to representatives for specific events
- **Vote Tracking**: Comprehensive tracking of all votes with share-weighted tallying
- **Time-Based Controls**: Events have defined start and end blocks for controlled voting periods
- **Immutable Records**: All votes and delegations are permanently recorded on-chain

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0
- **Clarity Version**: 3
- **Epoch**: Latest

### Error Codes

- `u100`: Owner-only operation
- `u101`: Resource not found
- `u102`: Unauthorized access
- `u103`: Already voted
- `u104`: Event closed
- `u105`: Event not started
- `u106`: Invalid input
- `u107`: Resource already exists
- `u108`: Insufficient shares
- `u109`: Proxy already exists

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- Node.js (v14 or higher)
- A Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ProxyChain
```

2. Navigate to the contract directory:
```bash
cd ProxyChain_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### 1. Register Shareholders

Only the contract owner can register shareholders with their share counts:

```clarity
(contract-call? .ProxyChain register-shareholder 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1000)
```

### 2. Create a Governance Event

Create a new governance event with a title, description, and voting period:

```clarity
(contract-call? .ProxyChain create-governance-event
    "Annual Shareholder Meeting 2024"
    u"Vote on key proposals for the upcoming year including board elections and corporate strategy"
    u1000  ;; start-block
    u2000  ;; end-block
)
```

### 3. Create a Proposal

Add proposals to a governance event:

```clarity
(contract-call? .ProxyChain create-proposal
    u1  ;; event-id
    "Board Member Election"
    u"Elect new board members for the next term"
)
```

### 4. Delegate Voting Rights

Shareholders can delegate their voting rights to a proxy for a specific event:

```clarity
(contract-call? .ProxyChain delegate-proxy
    u1  ;; event-id
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG  ;; delegate principal
    u500  ;; shares to delegate
)
```

### 5. Cast a Direct Vote

Shareholders vote directly on proposals:

```clarity
(contract-call? .ProxyChain cast-vote
    u1  ;; proposal-id
    "for"  ;; vote-type: "for", "against", or "abstain"
)
```

### 6. Cast a Proxy Vote

Delegates can vote on behalf of shareholders who delegated to them:

```clarity
(contract-call? .ProxyChain cast-proxy-vote
    u1  ;; proposal-id
    "for"  ;; vote-type
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; delegator principal
)
```

### 7. Query Proposal Results

Get the current vote tally for a proposal:

```clarity
(contract-call? .ProxyChain get-proposal-results u1)
```

### 8. Check Event Status

Verify if an event is currently open for voting:

```clarity
(contract-call? .ProxyChain is-event-open u1)
```

## Contract Functions Documentation

### Public Functions

#### Shareholder Management

**register-shareholder**
```clarity
(register-shareholder (shareholder principal) (shares uint))
```
Registers a new shareholder with their share count. Owner-only function.

**update-shares**
```clarity
(update-shares (shareholder principal) (new-shares uint))
```
Updates the share count for an existing shareholder. Owner-only function.

#### Governance Event Management

**create-governance-event**
```clarity
(create-governance-event (title (string-ascii 100)) (description (string-utf8 500)) (start-block uint) (end-block uint))
```
Creates a new governance event with specified parameters. Returns the event ID. Owner-only function.

**close-governance-event**
```clarity
(close-governance-event (event-id uint))
```
Manually closes a governance event before its end block. Owner-only function.

#### Proposal Management

**create-proposal**
```clarity
(create-proposal (event-id uint) (title (string-ascii 100)) (description (string-utf8 500)))
```
Creates a new proposal within a governance event. Returns the proposal ID. Owner-only function.

#### Proxy Delegation

**delegate-proxy**
```clarity
(delegate-proxy (event-id uint) (delegate principal) (shares-to-delegate uint))
```
Delegates voting rights to another principal for a specific event. Cannot exceed shareholder's total shares.

**revoke-proxy**
```clarity
(revoke-proxy (event-id uint))
```
Revokes an active proxy delegation for an event.

#### Voting

**cast-vote**
```clarity
(cast-vote (proposal-id uint) (vote-type (string-ascii 10)))
```
Casts a direct vote on a proposal. Vote types: "for", "against", "abstain". Uses all of voter's shares.

**cast-proxy-vote**
```clarity
(cast-proxy-vote (proposal-id uint) (vote-type (string-ascii 10)) (delegator principal))
```
Casts a vote on behalf of a delegator. Must be called by the designated delegate.

### Read-Only Functions

**get-shareholder**
```clarity
(get-shareholder (shareholder principal))
```
Returns shareholder information including shares and registration status.

**get-governance-event**
```clarity
(get-governance-event (event-id uint))
```
Returns details of a governance event.

**get-proposal**
```clarity
(get-proposal (proposal-id uint))
```
Returns proposal details including vote counts.

**get-proxy-delegation**
```clarity
(get-proxy-delegation (delegator principal) (event-id uint))
```
Returns proxy delegation information for a specific delegator and event.

**get-vote**
```clarity
(get-vote (voter principal) (proposal-id uint))
```
Returns the vote record for a specific voter and proposal.

**get-proposal-results**
```clarity
(get-proposal-results (proposal-id uint))
```
Returns aggregated voting results including total votes for, against, and abstain.

**is-event-open**
```clarity
(is-event-open (event-id uint))
```
Checks if an event is currently active and within its voting period.

**get-next-event-id**
```clarity
(get-next-event-id)
```
Returns the ID that will be assigned to the next governance event.

**get-next-proposal-id**
```clarity
(get-next-proposal-id)
```
Returns the ID that will be assigned to the next proposal.

## Deployment Guide

### Deploy to Devnet

1. Configure your devnet settings in `settings/Devnet.toml`

2. Start local devnet:
```bash
clarinet integrate
```

3. Deploy the contract:
```bash
clarinet deploy --devnet
```

### Deploy to Testnet

1. Configure your testnet settings in `settings/Testnet.toml`

2. Ensure you have testnet STX tokens in your wallet

3. Deploy to testnet:
```bash
clarinet deploy --testnet
```

### Deploy to Mainnet

1. Review and configure `settings/Mainnet.toml`

2. Ensure you have sufficient STX for deployment fees

3. Thoroughly test on testnet before mainnet deployment

4. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

## Security Notes

### Access Control

- **Owner Privileges**: The contract owner (deployer) has exclusive rights to:
  - Register and update shareholders
  - Create governance events and proposals
  - Close governance events

- **Shareholder Rights**: Registered shareholders can:
  - Delegate their voting rights
  - Vote on proposals (if not delegated)
  - Revoke delegations

- **Delegate Rights**: Designated proxies can:
  - Vote on behalf of delegators
  - Only vote with explicitly delegated shares

### Important Considerations

1. **Immutability**: All votes and delegations are permanently recorded on-chain and cannot be modified or deleted.

2. **One Vote Per Shareholder**: Each shareholder (or their proxy) can only vote once per proposal to prevent double voting.

3. **Time-Based Voting**: Votes can only be cast during the active voting period (between start-block and end-block).

4. **Share Validation**: The contract validates that delegated shares do not exceed the shareholder's total share count.

5. **Proxy Restrictions**:
   - Shareholders cannot create multiple proxies for the same event
   - Proxies must be revoked or will remain active for the entire event
   - Shareholders cannot vote directly if they have an active proxy for that event's proposals

6. **Event Lifecycle**: Once an event is closed, no new votes can be cast, even if within the block range.

### Best Practices

- **Test Thoroughly**: Always test governance flows on testnet before mainnet deployment
- **Validate Inputs**: Verify all shareholder addresses and share counts before registration
- **Monitor Events**: Track block heights to ensure events start and end as planned
- **Audit Delegations**: Regularly review proxy delegations for accuracy
- **Document Proposals**: Use clear, unambiguous language in proposal descriptions
- **Backup Data**: Maintain off-chain records of events and proposals for reference

### Known Limitations

- Share counts are managed manually by the contract owner
- No built-in mechanism for share transfers (must be updated by owner)
- Proxy delegations are event-specific and must be set up for each governance event
- Vote types are string-based; ensure consistency ("for", "against", "abstain")

## License

Please refer to the LICENSE file in the repository for licensing information.

## Contributing

Contributions are welcome. Please submit pull requests or open issues for bugs and feature requests.

## Support

For questions or support, please open an issue in the repository.
