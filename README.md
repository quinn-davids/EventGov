# EventGov

A Clarity smart contract for collaborative event organization and venue selection through participatory governance on the Stacks blockchain. EventGov enables community members to propose events, vote on venues, and pool funds for event organization through a transparent, decentralized voting system.

## Overview

EventGov provides a complete framework for community-driven event planning where organizers can create events with funding goals, community members can propose and vote on venues, and contributors can pool resources to make events happen. The contract ensures fair voting through one-vote-per-user rules and provides secure fund management accessible only to event organizers after voting completion.

## Features

- **Event Creation**: Create events with customizable titles, descriptions, funding goals, and voting durations
- **Venue Proposals**: Community members can propose multiple venue options for each event
- **Democratic Voting**: One vote per user per event to ensure fair venue selection
- **Fund Pooling**: Contributors can pool STX tokens to help reach event funding goals
- **Organizer Controls**: Event organizers can finalize voting and withdraw funds after completion
- **Transparent Tracking**: All votes, contributions, and event details are publicly readable
- **Block-based Timing**: Voting periods based on Stacks block heights for predictable timing
- **Security Features**: Authorization checks, double-voting prevention, and controlled fund withdrawals

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 3
- **Contract Version**: 1.0.0
- **Token**: STX (for contributions)

### Data Structures

#### Events
- `event-id`: Unique identifier
- `title`: Event name (max 100 characters)
- `description`: Event details (max 500 characters)
- `organizer`: Principal address of event creator
- `funding-goal`: Target amount in microSTX
- `total-funds`: Current funds collected
- `voting-end-height`: Block height when voting ends
- `is-finalized`: Whether voting has been finalized
- `winning-venue`: ID of selected venue (if finalized)

#### Venues
- `venue-id`: Unique identifier per event
- `name`: Venue name (max 100 characters)
- `description`: Venue details (max 300 characters)
- `proposed-by`: Principal address of proposer
- `vote-count`: Number of votes received

#### Votes
- Tracks which venue each user voted for per event
- Prevents duplicate voting

#### Contributions
- Tracks STX contributions per user per event
- Allows multiple contributions from same user

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0 or higher
- [Node.js](https://nodejs.org/) v18 or higher
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd EventGov
```

2. Navigate to the contract directory:
```bash
cd EventGov_contract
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

### Creating an Event

```clarity
(contract-call? .EventGov create-event
  "Community BBQ"
  "Annual summer barbecue in the park"
  u1000000000  ;; 1000 STX funding goal
  u144         ;; ~1 day voting period (144 blocks)
)
;; Returns: (ok u0) - event ID 0
```

### Proposing a Venue

```clarity
(contract-call? .EventGov propose-venue
  u0  ;; event-id
  "Central Park Pavilion"
  "Large pavilion with BBQ facilities, tables, and shade"
)
;; Returns: (ok u0) - venue ID 0
```

### Voting for a Venue

```clarity
(contract-call? .EventGov vote-for-venue
  u0  ;; event-id
  u0  ;; venue-id
)
;; Returns: (ok true)
```

### Contributing Funds

```clarity
(contract-call? .EventGov contribute-funds
  u0          ;; event-id
  u50000000   ;; 50 STX contribution
)
;; Returns: (ok true)
```

### Finalizing Event (Organizer Only)

```clarity
(contract-call? .EventGov finalize-event
  u0  ;; event-id
  u0  ;; winning-venue-id
)
;; Returns: (ok true)
```

### Withdrawing Funds (Organizer Only, After Finalization)

```clarity
(contract-call? .EventGov withdraw-funds
  u0          ;; event-id
  u500000000  ;; 500 STX withdrawal
)
;; Returns: (ok true)
```

## Contract Functions Documentation

### Read-Only Functions

#### `get-event`
```clarity
(get-event (event-id uint))
```
Returns complete event details for a given event ID.

**Parameters:**
- `event-id`: The unique identifier of the event

**Returns:** Optional event object with all event properties

#### `get-venue`
```clarity
(get-venue (event-id uint) (venue-id uint))
```
Returns venue details for a specific event and venue.

**Parameters:**
- `event-id`: The event identifier
- `venue-id`: The venue identifier

**Returns:** Optional venue object with venue properties

#### `get-user-vote`
```clarity
(get-user-vote (event-id uint) (voter principal))
```
Returns which venue a user voted for in a specific event.

**Parameters:**
- `event-id`: The event identifier
- `voter`: The principal address of the voter

**Returns:** Optional vote record containing venue-id

#### `get-contribution`
```clarity
(get-contribution (event-id uint) (contributor principal))
```
Returns the total contribution amount from a specific user for an event.

**Parameters:**
- `event-id`: The event identifier
- `contributor`: The principal address of the contributor

**Returns:** Optional contribution record with amount

#### `get-event-nonce`
```clarity
(get-event-nonce)
```
Returns the current event counter (next event ID to be created).

**Returns:** uint - current event nonce

#### `get-venue-nonce`
```clarity
(get-venue-nonce)
```
Returns the current venue counter (next venue ID to be created).

**Returns:** uint - current venue nonce

### Public Functions

#### `create-event`
```clarity
(create-event (title (string-ascii 100))
              (description (string-ascii 500))
              (funding-goal uint)
              (voting-duration uint))
```
Creates a new event with specified parameters.

**Parameters:**
- `title`: Event name (max 100 ASCII characters)
- `description`: Event description (max 500 ASCII characters)
- `funding-goal`: Target funding amount in microSTX
- `voting-duration`: Number of blocks until voting ends

**Returns:** `(ok event-id)` on success

**Errors:**
- `ERR-INVALID-AMOUNT` (u108): funding-goal or voting-duration is 0

#### `propose-venue`
```clarity
(propose-venue (event-id uint)
               (venue-name (string-ascii 100))
               (venue-description (string-ascii 300)))
```
Proposes a new venue option for an event.

**Parameters:**
- `event-id`: The event to propose venue for
- `venue-name`: Venue name (max 100 ASCII characters)
- `venue-description`: Venue description (max 300 ASCII characters)

**Returns:** `(ok venue-id)` on success

**Errors:**
- `ERR-EVENT-NOT-FOUND` (u102): Event does not exist
- `ERR-EVENT-ENDED` (u104): Voting period has ended or event is finalized

#### `vote-for-venue`
```clarity
(vote-for-venue (event-id uint) (venue-id uint))
```
Casts a vote for a specific venue. Each user can only vote once per event.

**Parameters:**
- `event-id`: The event to vote in
- `venue-id`: The venue to vote for

**Returns:** `(ok true)` on success

**Errors:**
- `ERR-EVENT-NOT-FOUND` (u102): Event does not exist
- `ERR-VENUE-NOT-FOUND` (u103): Venue does not exist
- `ERR-ALREADY-VOTED` (u101): User has already voted in this event
- `ERR-EVENT-ENDED` (u104): Voting period has ended or event is finalized

#### `contribute-funds`
```clarity
(contribute-funds (event-id uint) (amount uint))
```
Contributes STX tokens to an event's funding pool. Users can contribute multiple times.

**Parameters:**
- `event-id`: The event to contribute to
- `amount`: Amount in microSTX to contribute

**Returns:** `(ok true)` on success

**Errors:**
- `ERR-EVENT-NOT-FOUND` (u102): Event does not exist
- `ERR-INVALID-AMOUNT` (u108): Amount is 0
- `ERR-EVENT-ENDED` (u104): Event is finalized

**Note:** Transfers STX from caller to contract immediately.

#### `finalize-event`
```clarity
(finalize-event (event-id uint) (winning-venue-id uint))
```
Finalizes an event and declares the winning venue. Only callable by event organizer after voting period ends.

**Parameters:**
- `event-id`: The event to finalize
- `winning-venue-id`: The venue ID that won the vote

**Returns:** `(ok true)` on success

**Errors:**
- `ERR-EVENT-NOT-FOUND` (u102): Event does not exist
- `ERR-VENUE-NOT-FOUND` (u103): Winning venue does not exist
- `ERR-NOT-AUTHORIZED` (u100): Caller is not the event organizer
- `ERR-EVENT-NOT-ENDED` (u105): Voting period has not ended yet
- `ERR-EVENT-ENDED` (u104): Event already finalized

**Note:** Organizer should manually verify vote counts before finalizing.

#### `withdraw-funds`
```clarity
(withdraw-funds (event-id uint) (amount uint))
```
Withdraws funds from a finalized event. Only callable by event organizer.

**Parameters:**
- `event-id`: The event to withdraw funds from
- `amount`: Amount in microSTX to withdraw

**Returns:** `(ok true)` on success

**Errors:**
- `ERR-EVENT-NOT-FOUND` (u102): Event does not exist
- `ERR-NOT-AUTHORIZED` (u100): Caller is not the event organizer
- `ERR-EVENT-NOT-ENDED` (u105): Event has not been finalized
- `ERR-INSUFFICIENT-FUNDS` (u106): Requested amount exceeds available funds
- `ERR-INVALID-AMOUNT` (u108): Amount is 0

## Deployment Guide

### Testing

1. Run the test suite:
```bash
npm test
```

2. Run tests with coverage:
```bash
npm run test:report
```

3. Run tests in watch mode:
```bash
npm run test:watch
```

### Local Deployment

1. Start a local Stacks blockchain with Clarinet:
```bash
clarinet integrate
```

2. Deploy the contract:
```bash
clarinet deploy --network=devnet
```

### Testnet Deployment

1. Configure your testnet account in `Clarinet.toml`

2. Deploy to testnet:
```bash
clarinet deploy --network=testnet
```

3. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Thoroughly test on devnet and testnet

2. Configure mainnet deployment settings in `Clarinet.toml`

3. Deploy to mainnet:
```bash
clarinet deploy --network=mainnet
```

4. Verify on [Stacks Explorer](https://explorer.stacks.co/)

## Security Notes

### Access Control

- **Event Creation**: Open to all users
- **Venue Proposals**: Open to all users during voting period
- **Voting**: Open to all users (one vote per user per event)
- **Fund Contributions**: Open to all users before finalization
- **Event Finalization**: Restricted to event organizer only
- **Fund Withdrawal**: Restricted to event organizer only, after finalization

### Important Considerations

1. **Vote Verification**: The contract does not automatically determine the winning venue. Organizers must manually verify vote counts before calling `finalize-event` with the correct winning venue ID.

2. **No Vote Changes**: Once a vote is cast, it cannot be changed. Users should carefully select their preferred venue.

3. **Contribution Tracking**: Multiple contributions from the same user are aggregated. All contributions are non-refundable once transferred to the contract.

4. **Fund Security**: Funds can only be withdrawn by the event organizer after finalization. Ensure organizers are trusted community members.

5. **Block Height Timing**: Voting durations are measured in Stacks blocks (approximately 10 minutes per block). Plan voting periods accordingly.

6. **No Proposal Limits**: There is no limit on the number of venues that can be proposed for an event.

7. **Finalization Permanence**: Once an event is finalized, no more votes or venue proposals can be submitted.

8. **STX Precision**: All amounts are in microSTX (1 STX = 1,000,000 microSTX).

### Best Practices

- Set reasonable voting durations (144 blocks = ~24 hours)
- Verify all venue vote counts before finalization
- Communicate winning venue to the community before finalizing
- Only withdraw funds as needed for event expenses
- Keep the community informed about fund usage
- Consider setting realistic funding goals based on expected participation

## Error Codes Reference

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks permission for this action |
| u101 | ERR-ALREADY-VOTED | User has already voted in this event |
| u102 | ERR-EVENT-NOT-FOUND | Event ID does not exist |
| u103 | ERR-VENUE-NOT-FOUND | Venue ID does not exist for this event |
| u104 | ERR-EVENT-ENDED | Voting has ended or event is finalized |
| u105 | ERR-EVENT-NOT-ENDED | Voting period has not ended yet |
| u106 | ERR-INSUFFICIENT-FUNDS | Requested withdrawal exceeds available funds |
| u107 | ERR-ALREADY-CONTRIBUTED | Reserved for future use |
| u108 | ERR-INVALID-AMOUNT | Amount must be greater than zero |

## License

This project is released under the ISC License.

## Contributing

Contributions are welcome. Please ensure all tests pass before submitting pull requests.

## Support

For questions, issues, or suggestions, please open an issue in the repository.
