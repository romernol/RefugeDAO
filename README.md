# RefugeDAO

A decentralized autonomous organization built in Clarity on the Stacks blockchain that coordinates protected-area designations and habitat-preservation mandates through conservation community governance. Members stake STX to earn voting weight, submit on-chain proposals, and collectively steward a registry of refuges, mandates, and treasury allocations.

---

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Architecture](#architecture)
- [Contract Functions](#contract-functions)
  - [Membership](#membership-functions)
  - [Proposal Creation](#proposal-creation-functions)
  - [Voting](#voting-functions)
  - [Execution](#execution-functions)
  - [Steward Admin Actions](#steward-admin-functions)
  - [Read-Only Queries](#read-only-query-functions)
- [Governance Parameters](#governance-parameters)
- [Proposal Types](#proposal-types)
- [Threat Levels](#threat-levels)
- [Error Reference](#error-reference)
- [Installation](#installation)
- [Testing](#testing)
- [Deployment](#deployment)
- [Security Considerations](#security-considerations)

---

## Overview

RefugeDAO enables conservation communities to govern protected-area designations and habitat-preservation mandates without a centralized authority. Participants join by staking STX, which doubles as their governance weight. All material decisions, including designating new refuges, imposing habitat mandates, and disbursing treasury funds, flow through on-chain proposals with configurable quorum and approval thresholds, followed by a mandatory timelock before execution.

Steward guardians, elected by the membership, hold elevated administrative permissions for tasks such as updating refuge metadata, managing mandate compliance terms, and applying governance-parameter changes authorized by a passed proposal.

---

## Features

- **Stake-weighted governance** - Members stake STX to join; voting power is proportional to staked amount.
- **Eight proposal types** - Covers the full lifecycle of refuge designation, mandate management, treasury allocation, and DAO administration.
- **Configurable parameters** - Voting period, quorum percentage, approval percentage, timelock, and minimum stake are all adjustable through governance.
- **Protected-area registry** - On-chain records for refuges including location, area in hectares, threat level, assigned steward, and designation provenance.
- **Habitat-mandate registry** - Immutable audit trail of mandates linked to specific refuges, with expiry blocks and compliance percentages.
- **Conservation treasury** - Disbursements are authorized by proposal and recorded as immutable allocation records.
- **Steward guardian layer** - Trusted members elected by the DAO perform administrative updates that require subject-matter expertise without requiring a new governance vote each time.
- **Mandatory timelock** - Passed proposals cannot be executed until a configurable number of blocks have elapsed, providing a window for community review.
- **Vote transparency** - Every cast vote is stored on-chain with weight and block height, and aggregated tallies are accessible at any time.

---

## Architecture

```
Members (stake STX)
     |
     v
Proposals  --->  Votes (weighted by stake)
     |
     v
finalise-proposal  (anyone can trigger after voting period)
     |
     +-- STATUS-PASSED  -->  timelock  -->  execute-proposal
     |                                           |
     +-- STATUS-REJECTED                         +-- Refuge Registry
                                                 +-- Mandate Registry
                                                 +-- Treasury Allocations
                                                 +-- Steward Registry
                                                 +-- Governance Params
```

**Data stores**

| Map / Var | Purpose |
|---|---|
| `members` | Stake, join date, activity counters, steward flag |
| `proposals` | Full proposal record including vote tallies and status |
| `votes` | Per-voter vote choice, weight, and timestamp |
| `refuges` | Protected-area records |
| `mandates` | Habitat-preservation mandate records |
| `allocations` | Executed treasury disbursement records |
| `stewards` | Steward provenance (added-at block, proposal-id) |
| Data vars | Governance parameters and global counters |

---

## Contract Functions

### Membership Functions

---

#### `join-dao`

```clarity
(define-public (join-dao (stake-amount uint)) (response uint uint))
```

Joins the DAO by transferring STX into the contract as a governance stake. The caller must not already be a member, and `stake-amount` must meet or exceed the current `min-stake` parameter. On success returns the staked amount.

| Parameter | Type | Description |
|---|---|---|
| `stake-amount` | `uint` | Amount of STX (in micro-STX) to stake |

---

#### `increase-stake`

```clarity
(define-public (increase-stake (additional uint)) (response uint uint))
```

Increases an existing member's stake, raising their governance weight for future votes. The caller must already be a member. Returns the new total stake.

| Parameter | Type | Description |
|---|---|---|
| `additional` | `uint` | Additional micro-STX to stake on top of existing stake |

---

#### `leave-dao`

```clarity
(define-public (leave-dao) (response uint uint))
```

Withdraws the full stake and removes the caller from the member registry. Returns the amount of STX refunded. No parameters required.

---

### Proposal Creation Functions

All proposal creation functions require the caller to be a member with a stake at or above `min-stake`. Each returns `(ok proposal-id)` on success.

---

#### `propose-designate-refuge`

```clarity
(define-public (propose-designate-refuge
    (title (string-ascii 100))
    (description (string-ascii 500)))
  (response uint uint))
```

Opens a vote to designate a new protected refuge. If the proposal passes and is executed, a new refuge record is created using the proposal title as the refuge name. The proposer is set as the initial steward of the refuge.

| Parameter | Type | Description |
|---|---|---|
| `title` | `string-ascii 100` | Human-readable name for the proposed refuge |
| `description` | `string-ascii 500` | Justification and details for the designation |

---

#### `propose-revoke-refuge`

```clarity
(define-public (propose-revoke-refuge
    (title (string-ascii 100))
    (description (string-ascii 500))
    (refuge-id uint))
  (response uint uint))
```

Opens a vote to revoke the protected status of an existing refuge. The refuge must exist in the registry.

| Parameter | Type | Description |
|---|---|---|
| `title` | `string-ascii 100` | Short description of the revocation proposal |
| `description` | `string-ascii 500` | Reasoning for revocation |
| `refuge-id` | `uint` | ID of the refuge to revoke |

---

#### `propose-habitat-mandate`

```clarity
(define-public (propose-habitat-mandate
    (title (string-ascii 100))
    (description (string-ascii 500))
    (refuge-id uint))
  (response uint uint))
```

Opens a vote to impose a new habitat-preservation mandate on an existing refuge. If passed and executed, a mandate record is created with an 80% default compliance requirement and no expiry block.

| Parameter | Type | Description |
|---|---|---|
| `title` | `string-ascii 100` | Short name for the mandate |
| `description` | `string-ascii 500` | Full text of the mandate requirements |
| `refuge-id` | `uint` | ID of the refuge the mandate applies to |

---

#### `propose-amend-mandate`

```clarity
(define-public (propose-amend-mandate
    (title (string-ascii 100))
    (description (string-ascii 500))
    (mandate-id uint))
  (response uint uint))
```

Opens a vote to update the title and description of an existing mandate. The mandate must exist in the registry.

| Parameter | Type | Description |
|---|---|---|
| `title` | `string-ascii 100` | Replacement title for the mandate |
| `description` | `string-ascii 500` | Replacement description for the mandate |
| `mandate-id` | `uint` | ID of the mandate to amend |

---

#### `propose-fund-conservation`

```clarity
(define-public (propose-fund-conservation
    (title (string-ascii 100))
    (description (string-ascii 500))
    (refuge-id uint)
    (amount uint)
    (recipient principal))
  (response uint uint))
```

Opens a vote to disburse STX from the contract treasury to a specified recipient for conservation work associated with a refuge. `amount` must be greater than zero.

| Parameter | Type | Description |
|---|---|---|
| `title` | `string-ascii 100` | Name of the conservation funding initiative |
| `description` | `string-ascii 500` | Detailed justification for the disbursement |
| `refuge-id` | `uint` | Refuge associated with the funding |
| `amount` | `uint` | Micro-STX to disburse |
| `recipient` | `principal` | Address that will receive the funds |

---

#### `propose-add-steward`

```clarity
(define-public (propose-add-steward
    (title (string-ascii 100))
    (description (string-ascii 500))
    (candidate principal))
  (response uint uint))
```

Opens a vote to elevate an existing member to steward guardian status. The candidate must be a member and must not already be a steward.

| Parameter | Type | Description |
|---|---|---|
| `title` | `string-ascii 100` | Proposal name |
| `description` | `string-ascii 500` | Justification for elevation |
| `candidate` | `principal` | Address of the member to elevate |

---

#### `propose-remove-steward`

```clarity
(define-public (propose-remove-steward
    (title (string-ascii 100))
    (description (string-ascii 500))
    (candidate principal))
  (response uint uint))
```

Opens a vote to remove steward guardian status from a current steward.

| Parameter | Type | Description |
|---|---|---|
| `title` | `string-ascii 100` | Proposal name |
| `description` | `string-ascii 500` | Justification for removal |
| `candidate` | `principal` | Address of the steward to remove |

---

#### `propose-update-params`

```clarity
(define-public (propose-update-params
    (title (string-ascii 100))
    (description (string-ascii 500)))
  (response uint uint))
```

Opens a vote to authorize a governance-parameter update. Because parameters vary by context, the actual new values are applied by a steward calling `update-governance-params` after the proposal is executed. The executed proposal serves as the on-chain authorization record.

| Parameter | Type | Description |
|---|---|---|
| `title` | `string-ascii 100` | Description of what parameters will change |
| `description` | `string-ascii 500` | Full rationale and intended new values |

---

### Voting Functions

---

#### `cast-vote`

```clarity
(define-public (cast-vote (proposal-id uint) (vote-choice uint)) (response uint uint))
```

Casts a stake-weighted vote on an active proposal. The caller must be a member with a non-zero stake and must not have voted on this proposal before. Voting must still be open (current block at or before `end-block`).

| Parameter | Type | Description |
|---|---|---|
| `proposal-id` | `uint` | ID of the proposal to vote on |
| `vote-choice` | `uint` | `1` = yes, `2` = no, `3` = abstain |

---

#### `finalise-proposal`

```clarity
(define-public (finalise-proposal (proposal-id uint)) (response uint uint))
```

Tallies the votes and transitions the proposal status to `STATUS-PASSED` or `STATUS-REJECTED`. Can be called by anyone after the voting period has closed. A proposal passes when both quorum and approval thresholds are met.

| Parameter | Type | Description |
|---|---|---|
| `proposal-id` | `uint` | ID of the proposal to finalise |

---

#### `cancel-proposal`

```clarity
(define-public (cancel-proposal (proposal-id uint)) (response bool uint))
```

Cancels an active proposal. Only the original proposer may call this function, and only while the proposal is still in `STATUS-ACTIVE` (i.e., voting is open).

| Parameter | Type | Description |
|---|---|---|
| `proposal-id` | `uint` | ID of the proposal to cancel |

---

### Execution Functions

---

#### `execute-proposal`

```clarity
(define-public (execute-proposal (proposal-id uint)) (response bool uint))
```

Executes a passed proposal after the timelock has elapsed. Dispatches to the appropriate internal handler based on the proposal type, then marks the proposal as `STATUS-EXECUTED`. Can be called by any member.

| Parameter | Type | Description |
|---|---|---|
| `proposal-id` | `uint` | ID of the passed proposal to execute |

---

### Steward Admin Functions

These functions are restricted to accounts with steward guardian status.

---

#### `update-governance-params`

```clarity
(define-public (update-governance-params
    (new-voting-period uint)
    (new-quorum-pct uint)
    (new-approval-pct uint)
    (new-timelock-blocks uint)
    (new-min-stake uint))
  (response bool uint))
```

Applies new governance parameters to the contract data vars. Should be called by a steward after a `TYPE-UPDATE-PARAMS` proposal has been executed. All percentage values must be between 1 and 100 inclusive.

| Parameter | Type | Description |
|---|---|---|
| `new-voting-period` | `uint` | New voting period in blocks |
| `new-quorum-pct` | `uint` | New quorum percentage (1-100) |
| `new-approval-pct` | `uint` | New approval percentage (1-100) |
| `new-timelock-blocks` | `uint` | New timelock duration in blocks |
| `new-min-stake` | `uint` | New minimum stake in micro-STX |

---

#### `update-refuge-metadata`

```clarity
(define-public (update-refuge-metadata
    (refuge-id uint)
    (threat-level uint)
    (area-ha uint)
    (new-steward principal))
  (response bool uint))
```

Updates the operational metadata for a refuge including its current threat level, surveyed area in hectares, and assigned steward. Also records the current block as `last-assessed`.

| Parameter | Type | Description |
|---|---|---|
| `refuge-id` | `uint` | ID of the refuge to update |
| `threat-level` | `uint` | Threat level code (0-4, see Threat Levels table) |
| `area-ha` | `uint` | Area of the refuge in hectares |
| `new-steward` | `principal` | Address of the member responsible for the refuge |

---

#### `set-refuge-location`

```clarity
(define-public (set-refuge-location (refuge-id uint) (location (string-ascii 200)))
  (response bool uint))
```

Records or updates the geographic location string for a refuge. Location detail is managed by stewards rather than embedded in governance proposals.

| Parameter | Type | Description |
|---|---|---|
| `refuge-id` | `uint` | ID of the refuge |
| `location` | `string-ascii 200` | Geographic description or coordinate string |

---

#### `update-mandate-terms`

```clarity
(define-public (update-mandate-terms
    (mandate-id uint)
    (expiry-block uint)
    (compliance-pct uint))
  (response bool uint))
```

Sets or revises the expiry block and compliance percentage for an existing mandate. Pass `u0` for `expiry-block` to indicate no expiry. Compliance percentage must be between 1 and 100.

| Parameter | Type | Description |
|---|---|---|
| `mandate-id` | `uint` | ID of the mandate to update |
| `expiry-block` | `uint` | Block height at which the mandate expires (`u0` = no expiry) |
| `compliance-pct` | `uint` | Required compliance percentage (1-100) |

---

#### `deactivate-mandate`

```clarity
(define-public (deactivate-mandate (mandate-id uint)) (response bool uint))
```

Sets a mandate's `active` flag to `false`. Used when a mandate has expired or been violated and enforcement should cease.

| Parameter | Type | Description |
|---|---|---|
| `mandate-id` | `uint` | ID of the mandate to deactivate |

---

#### `reactivate-mandate`

```clarity
(define-public (reactivate-mandate (mandate-id uint)) (response bool uint))
```

Restores a deactivated mandate to active status.

| Parameter | Type | Description |
|---|---|---|
| `mandate-id` | `uint` | ID of the mandate to reactivate |

---

### Read-Only Query Functions

---

#### `get-member`

```clarity
(define-read-only (get-member (who principal)) (optional {...}))
```

Returns the full member record for `who`, or `none` if they are not a member. The record includes stake, join block, proposal and vote counters, and the steward flag.

---

#### `get-proposal`

```clarity
(define-read-only (get-proposal (proposal-id uint)) (optional {...}))
```

Returns the full proposal record including vote tallies, status, block windows, and type-specific fields.

---

#### `get-vote`

```clarity
(define-read-only (get-vote (proposal-id uint) (voter principal)) (optional {...}))
```

Returns the vote record for a specific voter on a specific proposal, including choice, weight, and block height of the vote.

---

#### `get-refuge`

```clarity
(define-read-only (get-refuge (refuge-id uint)) (optional {...}))
```

Returns the full refuge record including name, location, area, threat level, active status, and designation provenance.

---

#### `get-mandate`

```clarity
(define-read-only (get-mandate (mandate-id uint)) (optional {...}))
```

Returns the full mandate record including linked refuge, compliance percentage, expiry block, and active status.

---

#### `get-allocation`

```clarity
(define-read-only (get-allocation (allocation-id uint)) (optional {...}))
```

Returns a treasury disbursement record including the authorizing proposal, refuge, amount, recipient, and execution block.

---

#### `get-steward-info`

```clarity
(define-read-only (get-steward-info (who principal)) (optional {...}))
```

Returns the steward provenance record for `who`, showing when and by which proposal they were elevated.

---

#### `get-dao-params`

```clarity
(define-read-only (get-dao-params) {...})
```

Returns a tuple containing all five current governance parameters: `voting-period`, `quorum-pct`, `approval-pct`, `timelock-blocks`, and `min-stake`.

---

#### `get-dao-stats`

```clarity
(define-read-only (get-dao-stats) {...})
```

Returns a tuple of global counters: `proposal-count`, `refuge-count`, `mandate-count`, `allocation-count`, `total-staked`, and `member-count`.

---

#### `get-proposal-result`

```clarity
(define-read-only (get-proposal-result (proposal-id uint)) (optional {...}))
```

Returns a comprehensive result summary for a proposal including current status, vote totals, whether quorum and approval thresholds were met, whether voting has ended, and whether the proposal is currently executable.

---

#### `is-voting-open`

```clarity
(define-read-only (is-voting-open (proposal-id uint)) bool)
```

Returns `true` if the proposal is in `STATUS-ACTIVE` and the current block is at or before the `end-block`. Returns `false` for unknown proposals.

---

#### `get-member-vote-weight`

```clarity
(define-read-only (get-member-vote-weight (who principal)) uint)
```

Returns the governance weight (staked micro-STX) for `who`. Returns `u0` if not a member.

---

#### `get-current-block`

```clarity
(define-read-only (get-current-block) uint)
```

Returns the current Stacks block height. Useful for off-chain tooling to compute remaining voting time and timelock windows.

---

## Governance Parameters

| Parameter | Default | Description |
|---|---|---|
| `voting-period` | 1440 blocks (~10 days) | Duration a proposal accepts votes |
| `quorum-pct` | 20% | Minimum share of total staked STX that must vote for a result to be valid |
| `approval-pct` | 60% | Minimum share of contested votes (yes + no) that must be yes for a proposal to pass |
| `timelock-blocks` | 144 blocks (~1 day) | Mandatory delay between a proposal passing and becoming executable |
| `min-stake` | 1,000,000 micro-STX (1 STX) | Minimum stake required to submit proposals |

Quorum is calculated as:

```
(yes + no + abstain) * 100 >= total-staked * quorum-pct
```

Approval is calculated against contested votes only (abstentions are excluded):

```
yes * 100 >= (yes + no) * approval-pct
```

---

## Proposal Types

| Code | Constant | Description |
|---|---|---|
| 1 | `TYPE-DESIGNATE-REFUGE` | Designate a new protected area |
| 2 | `TYPE-REVOKE-REFUGE` | Revoke protected status of an existing refuge |
| 3 | `TYPE-HABITAT-MANDATE` | Impose a habitat-preservation mandate on a refuge |
| 4 | `TYPE-AMEND-MANDATE` | Update the title and description of an existing mandate |
| 5 | `TYPE-FUND-CONSERVATION` | Disburse treasury STX to a conservation recipient |
| 6 | `TYPE-ADD-STEWARD` | Elevate a member to steward guardian status |
| 7 | `TYPE-REMOVE-STEWARD` | Remove steward guardian status from a member |
| 8 | `TYPE-UPDATE-PARAMS` | Authorize a governance-parameter update |

---

## Threat Levels

| Code | Constant | Description |
|---|---|---|
| 0 | `THREAT-NONE` | No current threat identified |
| 1 | `THREAT-LOW` | Minor threat, routine monitoring adequate |
| 2 | `THREAT-MEDIUM` | Notable threat requiring active management |
| 3 | `THREAT-HIGH` | Serious threat requiring urgent intervention |
| 4 | `THREAT-CRITICAL` | Existential threat to the refuge |

---

## Error Reference

| Code | Constant | Cause |
|---|---|---|
| u100 | `ERR-NOT-AUTHORIZED` | Caller is not authorized for this action |
| u101 | `ERR-NOT-MEMBER` | Caller or target is not a DAO member |
| u102 | `ERR-ALREADY-MEMBER` | Caller is already a member |
| u103 | `ERR-PROPOSAL-NOT-FOUND` | No proposal exists with the given ID |
| u104 | `ERR-PROPOSAL-NOT-ACTIVE` | Proposal is not in STATUS-ACTIVE |
| u105 | `ERR-VOTING-ENDED` | The voting period for this proposal has closed |
| u106 | `ERR-VOTING-ONGOING` | Voting period has not yet ended |
| u107 | `ERR-ALREADY-VOTED` | Caller has already voted on this proposal |
| u108 | `ERR-INSUFFICIENT-STAKE` | Stake is below the required minimum |
| u109 | `ERR-REFUGE-NOT-FOUND` | No refuge exists with the given ID |
| u110 | `ERR-REFUGE-ALREADY-EXISTS` | A refuge with this ID already exists |
| u111 | `ERR-MANDATE-NOT-FOUND` | No mandate exists with the given ID |
| u112 | `ERR-MANDATE-ALREADY-EXISTS` | A mandate with this ID already exists |
| u113 | `ERR-INVALID-PROPOSAL-TYPE` | Unknown proposal type code |
| u114 | `ERR-QUORUM-NOT-MET` | Quorum threshold was not reached |
| u115 | `ERR-APPROVAL-NOT-MET` | Approval threshold was not reached |
| u116 | `ERR-TIMELOCK-PENDING` | Timelock period has not yet elapsed |
| u117 | `ERR-ALREADY-EXECUTED` | Proposal has already been executed |
| u118 | `ERR-INVALID-AMOUNT` | Amount must be greater than zero |
| u119 | `ERR-TRANSFER-FAILED` | STX transfer failed |
| u120 | `ERR-INVALID-PCT` | Percentage must be between 1 and 100 |
| u121 | `ERR-INVALID-PARAMS` | One or more parameters are invalid |
| u122 | `ERR-NOT-STEWARD` | Caller or target does not have steward status |
| u123 | `ERR-ALREADY-STEWARD` | Target is already a steward guardian |
| u124 | `ERR-STRING-TOO-LONG` | String exceeds maximum allowed length |
| u125 | `ERR-PROPOSAL-CANCELLED` | Proposal has been cancelled |

---

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0 or later
- [Node.js](https://nodejs.org/) v18 or later (for test tooling)
- [Stacks CLI](https://docs.hiro.so/stacks-cli) (for mainnet/testnet deployment)

### Clone and Initialize

```bash
git clone https://github.com/your-org/refuge-dao.git
cd refuge-dao
```

### Install Clarinet

On macOS via Homebrew:

```bash
brew install clarinet
```

On Linux or Windows (via installer):

```bash
# Download the latest release binary from
# https://github.com/hirosystems/clarinet/releases
# and add it to your PATH
```

Verify the installation:

```bash
clarinet --version
```

### Set Up the Project

If starting from the source file alone, initialize a Clarinet project and place the contract:

```bash
clarinet new refuge-dao
cd refuge-dao
# Copy the contract into the contracts directory
cp /path/to/refuge-dao.clar contracts/refuge-dao.clar
```

Register the contract in `Clarinet.toml`:

```toml
[contracts.refuge-dao]
path = "contracts/refuge-dao.clar"
clarity_version = 2
epoch = "2.5"
```

Check the contract for syntax errors:

```bash
clarinet check
```

---

## Testing

### Run the Clarinet Console

The interactive console lets you call contract functions manually against a simulated chain:

```bash
clarinet console
```

Example session:

```clarity
;; Join the DAO with 5 STX
(contract-call? .refuge-dao join-dao u5000000)

;; Propose a new refuge
(contract-call? .refuge-dao propose-designate-refuge
  "Ironwood Forest Reserve"
  "Old-growth ironwood stand on the eastern plateau, critical raptor nesting habitat.")

;; Cast a yes vote on proposal 1
(contract-call? .refuge-dao cast-vote u1 u1)

;; Check DAO stats
(contract-call? .refuge-dao get-dao-stats)
```

### Automated Tests

Place test files in the `tests/` directory. Clarinet supports both Vitest-based TypeScript tests and Clarinet-native test scripts.

```bash
clarinet test
```

Example test structure for a TypeScript test suite:

```typescript
import { describe, it, expect } from "vitest";
import { Cl } from "@stacks/transactions";
import { initSimnet } from "@hirosystems/clarinet-sdk";

const simnet = await initSimnet();
const accounts = simnet.getAccounts();
const deployer = accounts.get("deployer")!;
const wallet1 = accounts.get("wallet_1")!;

describe("RefugeDAO membership", () => {
  it("allows a new member to join with sufficient stake", () => {
    const result = simnet.callPublicFn(
      "refuge-dao",
      "join-dao",
      [Cl.uint(1000000)],
      wallet1
    );
    expect(result.result).toBeOk(Cl.uint(1000000));
  });

  it("rejects a join attempt below min-stake", () => {
    const result = simnet.callPublicFn(
      "refuge-dao",
      "join-dao",
      [Cl.uint(500000)],
      wallet1
    );
    expect(result.result).toBeErr(Cl.uint(108));
  });
});
```

Run with coverage:

```bash
clarinet test --coverage
```

---

## Deployment

### Testnet Deployment

1. Configure your Stacks testnet account in `settings/Testnet.toml`:

```toml
[network]
name = "testnet"

[accounts.deployer]
mnemonic = "your twenty-four word mnemonic phrase here"
```

2. Fund the deployer address with testnet STX from the [Stacks testnet faucet](https://explorer.hiro.so/sandbox/faucet?chain=testnet).

3. Deploy:

```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

4. Confirm deployment in the [Stacks Explorer](https://explorer.hiro.so/?chain=testnet) by searching for your deployer address.

### Mainnet Deployment

1. Configure your mainnet account in `settings/Mainnet.toml` using the same format as above with a funded mainnet address.

2. Generate and review the deployment plan:

```bash
clarinet deployments generate --mainnet
```

3. Review the generated plan in `deployments/default.mainnet-plan.yaml` before applying.

4. Apply the deployment:

```bash
clarinet deployments apply --mainnet
```

5. Record the deployed contract address for use in your front-end or tooling. The contract identifier will be:

```
<deployer-address>.refuge-dao
```

### Post-Deployment Bootstrap

After deployment, perform the following steps to initialize the DAO:

1. The deployer should call `join-dao` with a meaningful stake to bootstrap membership.
2. Recruit founding members to call `join-dao` so that quorum can be reached on early proposals.
3. Use `propose-add-steward` and the subsequent vote lifecycle to elect initial steward guardians.
4. Stewards can then call `update-governance-params` if the default parameters need to be tuned for the community size.

---

## Security Considerations

- **Stake locking** - STX is held in the contract while a member is active. Members should only stake amounts they are comfortable having locked for extended periods.
- **Double-vote prevention** - The `votes` map keyed on `(proposal-id, voter)` prevents any address from voting more than once per proposal.
- **Proposer cancellation only** - Only the original proposer may cancel an active proposal, preventing griefing by third parties.
- **Timelock** - The mandatory delay between passing and execution gives the community time to coordinate a social response if a malicious proposal passes unexpectedly.
- **Steward privilege scope** - Stewards cannot unilaterally disburse funds or change governance parameters without a passed proposal providing on-chain authorization.
- **Parameter bounds** - Quorum and approval percentages are validated to be between 1 and 100. Voting period, timelock, and min-stake must be greater than zero.
- **No upgradeability** - The contract does not include a proxy or upgrade mechanism. Governance-parameter changes are the only form of on-chain evolution. Significant logic changes require redeployment with a new contract address.
- **Principal security** - Steward and recipient principals are stored directly from proposal data. Verify all recipient addresses before voting yes on fund-conservation proposals.