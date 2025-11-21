# Community Infrastructure Governance System Contract

A decentralized governance platform built on Stacks blockchain for community-driven infrastructure project decision-making. This smart contract enables transparent proposal creation, stake-weighted voting, and secure fund management for local infrastructure initiatives.

## Overview

This contract provides a complete governance framework where community members can propose infrastructure projects, vote on proposals based on their staked tokens, and manage the disbursement of funds to approved recipients.

## Core Features

### Voter Registration and Staking
- Voters must register and stake a minimum amount of STX tokens to participate
- Staked tokens determine voting eligibility
- Voters can add additional stake to their existing accounts
- Administrators can suspend voter accounts when necessary

### Proposal Management
- Registered voters can submit infrastructure proposals with detailed descriptions and budget requirements
- Proposals must meet minimum budget thresholds and text length requirements
- Each proposal goes through distinct lifecycle states: Draft, Active Voting, Passed, Failed, and Implemented

### Voting Process
- Proposals enter an active voting period set by administrators
- Voting duration is configurable within defined block height limits
- Each eligible voter can cast one vote per proposal (yes or no)
- Votes are recorded immutably on-chain
- Quorum requirements ensure adequate participation

### Fund Management
- Community members can contribute funds to approved proposals
- Only whitelisted recipients can receive disbursed funds
- Administrators control fund disbursement to ensure accountability
- All financial transactions are transparent and auditable

### Access Control
- Contract owner has ultimate authority
- Multiple administrators can be designated for operational tasks
- Recipient whitelist ensures funds go to verified entities

## Constants

### Proposal States
- PROPOSAL-STATE-DRAFT: Initial state after creation
- PROPOSAL-STATE-ACTIVE-VOTING: Voting period is open
- PROPOSAL-STATE-PASSED: Proposal succeeded
- PROPOSAL-STATE-FAILED: Proposal did not pass
- PROPOSAL-STATE-IMPLEMENTED: Funds have been disbursed

### Configuration Parameters
- Minimum voting period: 144 blocks
- Maximum voting period: 1,008 blocks
- Minimum proposal budget: 1,000,000 microSTX
- Required quorum: 20% of registered voters
- Minimum stake requirement: 1,000,000 microSTX (modifiable)

### Text Validation
- Proposal title: 5-100 characters
- Proposal description: 10-500 characters

## Public Functions

### Administrative Functions

**grant-admin-privileges**
```clarity
(grant-admin-privileges (admin-address principal))
```
Grants administrator privileges to a specified address. Only callable by contract owner.

**revoke-admin-privileges**
```clarity
(revoke-admin-privileges (admin-address principal))
```
Removes administrator privileges from a specified address. Only callable by contract owner.

**whitelist-fund-recipient**
```clarity
(whitelist-fund-recipient (recipient-address principal))
```
Adds an address to the approved recipient list for fund disbursement. Requires admin rights.

**remove-whitelisted-recipient**
```clarity
(remove-whitelisted-recipient (recipient-address principal))
```
Removes an address from the approved recipient list. Requires admin rights.

**suspend-voter-account**
```clarity
(suspend-voter-account (voter-address principal))
```
Deactivates a voter's eligibility status. Requires admin rights.

**transfer-ownership**
```clarity
(transfer-ownership (new-owner-address principal))
```
Transfers contract ownership to a new address. Only callable by current owner.

**modify-stake-requirement**
```clarity
(modify-stake-requirement (new-minimum-amount uint))
```
Updates the minimum stake required for voting eligibility. Requires admin rights.

### Voter Functions

**register-voter-account**
```clarity
(register-voter-account (stake-deposit uint))
```
Registers a new voter by staking the required amount of STX tokens.

**add-additional-stake**
```clarity
(add-additional-stake (additional-amount uint))
```
Allows registered voters to increase their staked amount.

### Proposal Functions

**submit-infrastructure-proposal**
```clarity
(submit-infrastructure-proposal (proposal-title (string-ascii 100)) 
                                (proposal-description (string-ascii 500)) 
                                (budget-amount uint)
                                (voting-duration uint))
```
Creates a new infrastructure proposal. Requires voter eligibility.

**activate-proposal-voting**
```clarity
(activate-proposal-voting (proposal-id uint) (voting-duration uint))
```
Activates the voting period for a draft proposal. Requires admin rights.

**submit-proposal-vote**
```clarity
(submit-proposal-vote (proposal-id uint) (vote-in-favor bool))
```
Records a vote on an active proposal. Each voter can only vote once per proposal.

**finalize-proposal-vote**
```clarity
(finalize-proposal-vote (proposal-id uint))
```
Finalizes voting and determines the proposal outcome. Requires admin rights and that voting period has ended.

**contribute-to-proposal**
```clarity
(contribute-to-proposal (proposal-id uint) (contribution-amount uint))
```
Allows community members to contribute funds to passed proposals.

**disburse-proposal-funds**
```clarity
(disburse-proposal-funds (proposal-id uint) (recipient-address principal))
```
Disburses proposal funds to a whitelisted recipient. Requires admin rights.

## Read-Only Functions

**fetch-proposal-details**
```clarity
(fetch-proposal-details (proposal-id uint))
```
Returns complete information about a specific proposal.

**fetch-vote-record**
```clarity
(fetch-vote-record (proposal-id uint) (voter-address principal))
```
Returns the vote record for a specific voter on a specific proposal.

**fetch-voter-info**
```clarity
(fetch-voter-info (voter-address principal))
```
Returns voter registration information including stake amount and status.

**fetch-contribution-total**
```clarity
(fetch-contribution-total (proposal-id uint) (contributor-address principal))
```
Returns the total contribution amount from a specific contributor to a proposal.

**check-admin-status**
```clarity
(check-admin-status (principal-address principal))
```
Checks if an address has administrator privileges.

**check-recipient-whitelist-status**
```clarity
(check-recipient-whitelist-status (recipient-address principal))
```
Checks if an address is whitelisted to receive funds.

**fetch-governance-metrics**
```clarity
(fetch-governance-metrics)
```
Returns comprehensive statistics about the governance system.

**check-voting-window-status**
```clarity
(check-voting-window-status (proposal-id uint))
```
Determines if a proposal's voting period is currently active.

**fetch-proposal-vote-summary**
```clarity
(fetch-proposal-vote-summary (proposal-id uint))
```
Returns voting results and quorum status for a proposal.

## Error Codes

- ERR-UNAUTHORIZED-ACCESS (u100): Caller lacks required permissions
- ERR-PROPOSAL-NOT-FOUND (u101): Proposal ID does not exist
- ERR-INVALID-PROPOSAL-STATE (u102): Operation not valid for current proposal state
- ERR-VOTING-WINDOW-CLOSED (u103): Voting period has ended or not started
- ERR-VOTING-STILL-ACTIVE (u104): Cannot finalize while voting is ongoing
- ERR-DUPLICATE-VOTE-ATTEMPT (u105): Voter has already voted on this proposal
- ERR-INSUFFICIENT-BALANCE (u106): Insufficient funds for operation
- ERR-INVALID-TRANSFER-AMOUNT (u107): Transfer amount is invalid
- ERR-VOTER-NOT-ELIGIBLE (u108): Caller is not an eligible voter
- ERR-INVALID-VOTING-DURATION (u109): Voting duration outside allowed range
- ERR-PROPOSAL-ALREADY-COMPLETED (u110): Proposal has already been completed
- ERR-MINIMUM-QUORUM-NOT-REACHED (u111): Not enough voters participated
- ERR-INVALID-PRINCIPAL-ADDRESS (u112): Invalid or zero address provided
- ERR-STRING-LENGTH-INVALID (u113): Text input does not meet length requirements

## Usage Flow

1. **Setup**: Contract owner grants admin privileges and whitelists fund recipients
2. **Registration**: Community members register as voters by staking STX
3. **Proposal Creation**: Eligible voters submit infrastructure proposals
4. **Voting Activation**: Admins activate voting periods for proposals
5. **Community Voting**: Registered voters cast their votes during the active period
6. **Vote Finalization**: Admins finalize voting after the period ends
7. **Funding**: Community members contribute to approved proposals
8. **Implementation**: Admins disburse funds to whitelisted recipients
9. **Completion**: Proposal marked as implemented

## Security Features

- Stake-based eligibility prevents spam and ensures commitment
- Single vote per voter per proposal prevents manipulation
- Quorum requirements ensure adequate participation
- Whitelisted recipients prevent unauthorized fund access
- Admin controls provide necessary oversight while maintaining decentralization
- Principal address validation prevents zero-address attacks
- State machine enforcement ensures proper proposal lifecycle