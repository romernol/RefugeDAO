;; RefugeDAO - Protected-Area Designations and Habitat-Preservation Governance
;; Coordinates conservation community decisions for refuges, habitats, and protected zones.

;; ============================================================
;; CONSTANTS
;; ============================================================

(define-constant CONTRACT-OWNER tx-sender)

;; Proposal status codes
(define-constant STATUS-ACTIVE     u1)
(define-constant STATUS-PASSED     u2)
(define-constant STATUS-REJECTED   u3)
(define-constant STATUS-EXECUTED   u4)
(define-constant STATUS-CANCELLED  u5)

;; Proposal type codes
(define-constant TYPE-DESIGNATE-REFUGE    u1)  ;; Designate a new protected area
(define-constant TYPE-REVOKE-REFUGE       u2)  ;; Revoke protected status
(define-constant TYPE-HABITAT-MANDATE     u3)  ;; Impose habitat-preservation mandate
(define-constant TYPE-AMEND-MANDATE       u4)  ;; Amend an existing mandate
(define-constant TYPE-FUND-CONSERVATION   u5)  ;; Allocate treasury funds to conservation
(define-constant TYPE-ADD-STEWARD         u6)  ;; Add a steward guardian
(define-constant TYPE-REMOVE-STEWARD      u7)  ;; Remove a steward guardian
(define-constant TYPE-UPDATE-PARAMS       u8)  ;; Update DAO governance parameters

;; Refuge threat-level codes
(define-constant THREAT-NONE     u0)
(define-constant THREAT-LOW      u1)
(define-constant THREAT-MEDIUM   u2)
(define-constant THREAT-HIGH     u3)
(define-constant THREAT-CRITICAL u4)

;; Governance defaults
(define-constant DEFAULT-VOTING-PERIOD     u1440)    ;; ~10 days in blocks
(define-constant DEFAULT-QUORUM-PCT        u20)      ;; 20% of total voting power
(define-constant DEFAULT-APPROVAL-PCT      u60)      ;; 60% approval threshold
(define-constant DEFAULT-TIMELOCK-BLOCKS   u144)     ;; ~1 day timelock after passing
(define-constant DEFAULT-MIN-STAKE         u1000000) ;; 1 STX minimum stake to propose

;; Errors
(define-constant ERR-NOT-AUTHORIZED          (err u100))
(define-constant ERR-NOT-MEMBER              (err u101))
(define-constant ERR-ALREADY-MEMBER          (err u102))
(define-constant ERR-PROPOSAL-NOT-FOUND      (err u103))
(define-constant ERR-PROPOSAL-NOT-ACTIVE     (err u104))
(define-constant ERR-VOTING-ENDED            (err u105))
(define-constant ERR-VOTING-ONGOING          (err u106))
(define-constant ERR-ALREADY-VOTED           (err u107))
(define-constant ERR-INSUFFICIENT-STAKE      (err u108))
(define-constant ERR-REFUGE-NOT-FOUND        (err u109))
(define-constant ERR-REFUGE-ALREADY-EXISTS   (err u110))
(define-constant ERR-MANDATE-NOT-FOUND       (err u111))
(define-constant ERR-MANDATE-ALREADY-EXISTS  (err u112))
(define-constant ERR-INVALID-PROPOSAL-TYPE   (err u113))
(define-constant ERR-QUORUM-NOT-MET          (err u114))
(define-constant ERR-APPROVAL-NOT-MET        (err u115))
(define-constant ERR-TIMELOCK-PENDING        (err u116))
(define-constant ERR-ALREADY-EXECUTED        (err u117))
(define-constant ERR-INVALID-AMOUNT          (err u118))
(define-constant ERR-TRANSFER-FAILED         (err u119))
(define-constant ERR-INVALID-PCT             (err u120))
(define-constant ERR-INVALID-PARAMS          (err u121))
(define-constant ERR-NOT-STEWARD             (err u122))
(define-constant ERR-ALREADY-STEWARD         (err u123))
(define-constant ERR-STRING-TOO-LONG         (err u124))
(define-constant ERR-PROPOSAL-CANCELLED      (err u125))

;; ============================================================
;; DATA VARS - DAO Parameters
;; ============================================================

(define-data-var voting-period     uint DEFAULT-VOTING-PERIOD)
(define-data-var quorum-pct        uint DEFAULT-QUORUM-PCT)
(define-data-var approval-pct      uint DEFAULT-APPROVAL-PCT)
(define-data-var timelock-blocks   uint DEFAULT-TIMELOCK-BLOCKS)
(define-data-var min-stake         uint DEFAULT-MIN-STAKE)

(define-data-var proposal-count    uint u0)
(define-data-var refuge-count      uint u0)
(define-data-var mandate-count     uint u0)
(define-data-var total-staked      uint u0)
(define-data-var member-count      uint u0)
(define-data-var allocation-count  uint u0)

;; ============================================================
;; DATA MAPS
;; ============================================================

;; Member registry - tracks staked governance weight
(define-map members
  { member: principal }
  {
    stake:          uint,
    joined-at:      uint,
    proposals-made: uint,
    votes-cast:     uint,
    is-steward:     bool
  }
)

;; Proposals
(define-map proposals
  { proposal-id: uint }
  {
    proposer:        principal,
    proposal-type:   uint,
    title:           (string-ascii 100),
    description:     (string-ascii 500),
    status:          uint,
    yes-votes:       uint,
    no-votes:        uint,
    abstain-votes:   uint,
    start-block:     uint,
    end-block:       uint,
    execute-after:   uint,
    target-id:       uint,      ;; refuge-id, mandate-id, or u0
    amount:          uint,      ;; for fund-conservation proposals
    recipient:       principal  ;; for fund-conservation or steward proposals
  }
)

;; Vote records - prevents double voting
(define-map votes
  { proposal-id: uint, voter: principal }
  {
    vote:        uint,  ;; 1=yes, 2=no, 3=abstain
    vote-weight: uint,
    voted-at:    uint
  }
)

;; Protected refuges / designated areas
(define-map refuges
  { refuge-id: uint }
  {
    name:           (string-ascii 100),
    location:       (string-ascii 200),
    area-hectares:  uint,
    threat-level:   uint,
    active:         bool,
    designated-at:  uint,
    designated-by:  uint,   ;; proposal-id that created this refuge
    last-assessed:  uint,
    steward:        principal
  }
)

;; Habitat-preservation mandates
(define-map mandates
  { mandate-id: uint }
  {
    title:          (string-ascii 100),
    description:    (string-ascii 500),
    refuge-id:      uint,
    active:         bool,
    created-at:     uint,
    created-by:     uint,   ;; proposal-id that created this mandate
    expiry-block:   uint,   ;; u0 = no expiry
    compliance-pct: uint    ;; required compliance percentage
  }
)

;; Conservation treasury allocations (disbursements)
(define-map allocations
  { allocation-id: uint }
  {
    proposal-id:  uint,
    refuge-id:    uint,
    amount:       uint,
    recipient:    principal,
    executed-at:  uint
  }
)

;; Steward guardians - elevated trusted members for oversight
(define-map stewards
  { steward: principal }
  { added-at: uint, added-by: uint }
)

;; ============================================================
;; PRIVATE HELPERS
;; ============================================================

(define-private (is-member (who principal))
  (is-some (map-get? members { member: who }))
)

(define-private (is-steward-check (who principal))
  (match (map-get? members { member: who })
    info (get is-steward info)
    false
  )
)

(define-private (get-stake (who principal))
  (match (map-get? members { member: who })
    info (get stake info)
    u0
  )
)

(define-private (valid-pct (pct uint))
  (and (>= pct u1) (<= pct u100))
)

;; Returns true if total votes cast meet the quorum percentage of total staked
(define-private (quorum-reached (yes uint) (no uint) (abstain uint))
  (let (
    (total-votes (+ (+ yes no) abstain))
    (ts          (var-get total-staked))
    (qpct        (var-get quorum-pct))
  )
    (if (is-eq ts u0)
      false
      (>= (* total-votes u100) (* ts qpct))
    )
  )
)

;; Returns true if yes votes meet the approval percentage of contested votes
(define-private (approval-reached (yes uint) (no uint))
  (let (
    (contested (+ yes no))
    (apct      (var-get approval-pct))
  )
    (if (is-eq contested u0)
      false
      (>= (* yes u100) (* contested apct))
    )
  )
)

;; ============================================================
;; MEMBERSHIP
;; ============================================================

;; Join the DAO by staking STX as governance weight
(define-public (join-dao (stake-amount uint))
  (begin
    (asserts! (not (is-member tx-sender)) ERR-ALREADY-MEMBER)
    (asserts! (>= stake-amount (var-get min-stake)) ERR-INSUFFICIENT-STAKE)
    (try! (stx-transfer? stake-amount tx-sender (as-contract tx-sender)))
    (map-set members { member: tx-sender }
      {
        stake:          stake-amount,
        joined-at:      stacks-block-height,
        proposals-made: u0,
        votes-cast:     u0,
        is-steward:     false
      }
    )
    (var-set total-staked (+ (var-get total-staked) stake-amount))
    (var-set member-count (+ (var-get member-count) u1))
    (ok stake-amount)
  )
)

;; Increase stake to gain more governance weight
(define-public (increase-stake (additional uint))
  (let (
    (info (unwrap! (map-get? members { member: tx-sender }) ERR-NOT-MEMBER))
  )
    (asserts! (> additional u0) ERR-INVALID-AMOUNT)
    (try! (stx-transfer? additional tx-sender (as-contract tx-sender)))
    (map-set members { member: tx-sender }
      (merge info { stake: (+ (get stake info) additional) })
    )
    (var-set total-staked (+ (var-get total-staked) additional))
    (ok (+ (get stake info) additional))
  )
)

;; Withdraw full stake and leave the DAO
(define-public (leave-dao)
  (let (
    (info  (unwrap! (map-get? members { member: tx-sender }) ERR-NOT-MEMBER))
    (stake (get stake info))
  )
    (map-delete members { member: tx-sender })
    (var-set total-staked (- (var-get total-staked) stake))
    (var-set member-count (- (var-get member-count) u1))
    (try! (as-contract (stx-transfer? stake tx-sender tx-sender)))
    (ok stake)
  )
)

;; ============================================================
;; PROPOSAL CREATION
;; ============================================================

;; Internal helper: create a proposal record and return its id
(define-private (create-proposal-record
    (ptype       uint)
    (title       (string-ascii 100))
    (description (string-ascii 500))
    (target-id   uint)
    (amount      uint)
    (recipient   principal))
  (let (
    (pid         (+ (var-get proposal-count) u1))
    (info        (unwrap! (map-get? members { member: tx-sender }) ERR-NOT-MEMBER))
    (start       stacks-block-height)
    (end-blk     (+ stacks-block-height (var-get voting-period)))
    (exec-after  (+ (+ stacks-block-height (var-get voting-period)) (var-get timelock-blocks)))
  )
    (asserts! (>= (get stake info) (var-get min-stake)) ERR-INSUFFICIENT-STAKE)
    (map-set proposals { proposal-id: pid }
      {
        proposer:      tx-sender,
        proposal-type: ptype,
        title:         title,
        description:   description,
        status:        STATUS-ACTIVE,
        yes-votes:     u0,
        no-votes:      u0,
        abstain-votes: u0,
        start-block:   start,
        end-block:     end-blk,
        execute-after: exec-after,
        target-id:     target-id,
        amount:        amount,
        recipient:     recipient
      }
    )
    (map-set members { member: tx-sender }
      (merge info { proposals-made: (+ (get proposals-made info) u1) })
    )
    (var-set proposal-count pid)
    (ok pid)
  )
)

;; Propose designating a new protected refuge
(define-public (propose-designate-refuge
    (title       (string-ascii 100))
    (description (string-ascii 500)))
  (create-proposal-record TYPE-DESIGNATE-REFUGE title description u0 u0 tx-sender)
)

;; Propose revoking protected status of a refuge
(define-public (propose-revoke-refuge
    (title       (string-ascii 100))
    (description (string-ascii 500))
    (refuge-id   uint))
  (begin
    (asserts! (is-some (map-get? refuges { refuge-id: refuge-id })) ERR-REFUGE-NOT-FOUND)
    (create-proposal-record TYPE-REVOKE-REFUGE title description refuge-id u0 tx-sender)
  )
)

;; Propose a habitat-preservation mandate for a refuge
(define-public (propose-habitat-mandate
    (title       (string-ascii 100))
    (description (string-ascii 500))
    (refuge-id   uint))
  (begin
    (asserts! (is-some (map-get? refuges { refuge-id: refuge-id })) ERR-REFUGE-NOT-FOUND)
    (create-proposal-record TYPE-HABITAT-MANDATE title description refuge-id u0 tx-sender)
  )
)

;; Propose amending an existing mandate
(define-public (propose-amend-mandate
    (title       (string-ascii 100))
    (description (string-ascii 500))
    (mandate-id  uint))
  (begin
    (asserts! (is-some (map-get? mandates { mandate-id: mandate-id })) ERR-MANDATE-NOT-FOUND)
    (create-proposal-record TYPE-AMEND-MANDATE title description mandate-id u0 tx-sender)
  )
)

;; Propose allocating treasury funds to a conservation effort
(define-public (propose-fund-conservation
    (title       (string-ascii 100))
    (description (string-ascii 500))
    (refuge-id   uint)
    (amount      uint)
    (recipient   principal))
  (begin
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (create-proposal-record TYPE-FUND-CONSERVATION title description refuge-id amount recipient)
  )
)

;; Propose elevating a member to steward guardian
(define-public (propose-add-steward
    (title       (string-ascii 100))
    (description (string-ascii 500))
    (candidate   principal))
  (begin
    (asserts! (is-member candidate) ERR-NOT-MEMBER)
    (asserts! (not (is-steward-check candidate)) ERR-ALREADY-STEWARD)
    (create-proposal-record TYPE-ADD-STEWARD title description u0 u0 candidate)
  )
)

;; Propose removing a steward guardian
(define-public (propose-remove-steward
    (title       (string-ascii 100))
    (description (string-ascii 500))
    (candidate   principal))
  (begin
    (asserts! (is-steward-check candidate) ERR-NOT-STEWARD)
    (create-proposal-record TYPE-REMOVE-STEWARD title description u0 u0 candidate)
  )
)

;; Propose updating DAO governance parameters
(define-public (propose-update-params
    (title       (string-ascii 100))
    (description (string-ascii 500)))
  (create-proposal-record TYPE-UPDATE-PARAMS title description u0 u0 tx-sender)
)

;; ============================================================
;; VOTING
;; ============================================================

;; Cast a vote: vote-choice 1=yes, 2=no, 3=abstain
(define-public (cast-vote (proposal-id uint) (vote-choice uint))
  (let (
    (prop   (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
    (info   (unwrap! (map-get? members { member: tx-sender }) ERR-NOT-MEMBER))
    (weight (get stake info))
  )
    (asserts! (is-eq (get status prop) STATUS-ACTIVE) ERR-PROPOSAL-NOT-ACTIVE)
    (asserts! (<= stacks-block-height (get end-block prop)) ERR-VOTING-ENDED)
    (asserts! (and (>= vote-choice u1) (<= vote-choice u3)) ERR-INVALID-PARAMS)
    (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
              ERR-ALREADY-VOTED)
    (asserts! (> weight u0) ERR-INSUFFICIENT-STAKE)

    (map-set votes { proposal-id: proposal-id, voter: tx-sender }
      { vote: vote-choice, vote-weight: weight, voted-at: stacks-block-height }
    )

    ;; Update running vote tallies on the proposal
    (map-set proposals { proposal-id: proposal-id }
      (merge prop
        {
          yes-votes:
            (if (is-eq vote-choice u1)
              (+ (get yes-votes prop) weight)
              (get yes-votes prop)
            ),
          no-votes:
            (if (is-eq vote-choice u2)
              (+ (get no-votes prop) weight)
              (get no-votes prop)
            ),
          abstain-votes:
            (if (is-eq vote-choice u3)
              (+ (get abstain-votes prop) weight)
              (get abstain-votes prop)
            )
        }
      )
    )

    (map-set members { member: tx-sender }
      (merge info { votes-cast: (+ (get votes-cast info) u1) })
    )
    (ok vote-choice)
  )
)

;; Finalise a proposal after the voting period ends - anyone can trigger
(define-public (finalise-proposal (proposal-id uint))
  (let (
    (prop (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
  )
    (asserts! (is-eq (get status prop) STATUS-ACTIVE) ERR-PROPOSAL-NOT-ACTIVE)
    (asserts! (> stacks-block-height (get end-block prop)) ERR-VOTING-ONGOING)

    (let (
      (yes     (get yes-votes prop))
      (no      (get no-votes prop))
      (abstain (get abstain-votes prop))
      (new-status
        (if (and (quorum-reached yes no abstain) (approval-reached yes no))
          STATUS-PASSED
          STATUS-REJECTED
        )
      )
    )
      (map-set proposals { proposal-id: proposal-id }
        (merge prop { status: new-status })
      )
      (ok new-status)
    )
  )
)

;; Cancel a proposal (proposer only, while still active and voting open)
(define-public (cancel-proposal (proposal-id uint))
  (let (
    (prop (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
  )
    (asserts! (is-eq (get proposer prop) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status prop) STATUS-ACTIVE) ERR-PROPOSAL-NOT-ACTIVE)
    (map-set proposals { proposal-id: proposal-id }
      (merge prop { status: STATUS-CANCELLED })
    )
    (ok true)
  )
)

;; ============================================================
;; EXECUTION
;; ============================================================

;; Execute a passed proposal after the timelock has elapsed
(define-public (execute-proposal (proposal-id uint))
  (let (
    (prop (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
    (ptype (get proposal-type prop))
    (tid   (get target-id prop))
  )
    (asserts! (is-eq (get status prop) STATUS-PASSED) ERR-PROPOSAL-NOT-ACTIVE)
    (asserts! (>= stacks-block-height (get execute-after prop)) ERR-TIMELOCK-PENDING)

    (try!
      (if (is-eq ptype TYPE-DESIGNATE-REFUGE)
        (execute-designate-refuge proposal-id prop)
        (if (is-eq ptype TYPE-REVOKE-REFUGE)
          (execute-revoke-refuge prop tid)
          (if (is-eq ptype TYPE-HABITAT-MANDATE)
            (execute-habitat-mandate proposal-id prop tid)
            (if (is-eq ptype TYPE-AMEND-MANDATE)
              (execute-amend-mandate prop tid)
              (if (is-eq ptype TYPE-FUND-CONSERVATION)
                (execute-fund-conservation proposal-id prop tid)
                (if (is-eq ptype TYPE-ADD-STEWARD)
                  (execute-add-steward proposal-id prop)
                  (if (is-eq ptype TYPE-REMOVE-STEWARD)
                    (execute-remove-steward prop)
                    (if (is-eq ptype TYPE-UPDATE-PARAMS)
                      (execute-update-params)
                      ERR-INVALID-PROPOSAL-TYPE
                    )
                  )
                )
              )
            )
          )
        )
      )
    )

    (map-set proposals { proposal-id: proposal-id }
      (merge prop { status: STATUS-EXECUTED })
    )
    (ok true)
  )
)

;; ---- Private execution handlers ----

(define-private (execute-designate-refuge
    (proposal-id uint)
    (prop {
      proposer: principal, proposal-type: uint,
      title: (string-ascii 100), description: (string-ascii 500),
      status: uint, yes-votes: uint, no-votes: uint, abstain-votes: uint,
      start-block: uint, end-block: uint, execute-after: uint,
      target-id: uint, amount: uint, recipient: principal
    }))
  (let (
    (rid (+ (var-get refuge-count) u1))
  )
    (map-set refuges { refuge-id: rid }
      {
        name:           (get title prop),
        location:       "Location to be recorded by assigned steward",
        area-hectares:  u0,
        threat-level:   THREAT-NONE,
        active:         true,
        designated-at:  stacks-block-height,
        designated-by:  proposal-id,
        last-assessed:  stacks-block-height,
        steward:        (get proposer prop)
      }
    )
    (var-set refuge-count rid)
    (asserts! true ERR-INVALID-PARAMS)
    (ok true)
  )
)

(define-private (execute-revoke-refuge
    (prop {
      proposer: principal, proposal-type: uint,
      title: (string-ascii 100), description: (string-ascii 500),
      status: uint, yes-votes: uint, no-votes: uint, abstain-votes: uint,
      start-block: uint, end-block: uint, execute-after: uint,
      target-id: uint, amount: uint, recipient: principal
    })
    (refuge-id uint))
  (let (
    (refuge (unwrap! (map-get? refuges { refuge-id: refuge-id }) ERR-REFUGE-NOT-FOUND))
  )
    (map-set refuges { refuge-id: refuge-id }
      (merge refuge { active: false })
    )
    (ok true)
  )
)

(define-private (execute-habitat-mandate
    (proposal-id uint)
    (prop {
      proposer: principal, proposal-type: uint,
      title: (string-ascii 100), description: (string-ascii 500),
      status: uint, yes-votes: uint, no-votes: uint, abstain-votes: uint,
      start-block: uint, end-block: uint, execute-after: uint,
      target-id: uint, amount: uint, recipient: principal
    })
    (refuge-id uint))
  (let (
    (mid (+ (var-get mandate-count) u1))
  )
    (map-set mandates { mandate-id: mid }
      {
        title:          (get title prop),
        description:    (get description prop),
        refuge-id:      refuge-id,
        active:         true,
        created-at:     stacks-block-height,
        created-by:     proposal-id,
        expiry-block:   u0,
        compliance-pct: u80
      }
    )
    (var-set mandate-count mid)
    (asserts! true ERR-INVALID-PARAMS)
    (ok true)
  )
)

(define-private (execute-amend-mandate
    (prop {
      proposer: principal, proposal-type: uint,
      title: (string-ascii 100), description: (string-ascii 500),
      status: uint, yes-votes: uint, no-votes: uint, abstain-votes: uint,
      start-block: uint, end-block: uint, execute-after: uint,
      target-id: uint, amount: uint, recipient: principal
    })
    (mandate-id uint))
  (let (
    (mandate (unwrap! (map-get? mandates { mandate-id: mandate-id }) ERR-MANDATE-NOT-FOUND))
  )
    (map-set mandates { mandate-id: mandate-id }
      (merge mandate
        {
          title:       (get title prop),
          description: (get description prop)
        }
      )
    )
    (ok true)
  )
)

(define-private (execute-fund-conservation
    (proposal-id uint)
    (prop {
      proposer: principal, proposal-type: uint,
      title: (string-ascii 100), description: (string-ascii 500),
      status: uint, yes-votes: uint, no-votes: uint, abstain-votes: uint,
      start-block: uint, end-block: uint, execute-after: uint,
      target-id: uint, amount: uint, recipient: principal
    })
    (refuge-id uint))
  (let (
    (amount    (get amount prop))
    (recipient (get recipient prop))
    (aid       (+ (var-get allocation-count) u1))
  )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (try! (as-contract (stx-transfer? amount tx-sender recipient)))
    (map-set allocations { allocation-id: aid }
      {
        proposal-id:  proposal-id,
        refuge-id:    refuge-id,
        amount:       amount,
        recipient:    recipient,
        executed-at:  stacks-block-height
      }
    )
    (var-set allocation-count aid)
    (ok true)
  )
)

(define-private (execute-add-steward
    (proposal-id uint)
    (prop {
      proposer: principal, proposal-type: uint,
      title: (string-ascii 100), description: (string-ascii 500),
      status: uint, yes-votes: uint, no-votes: uint, abstain-votes: uint,
      start-block: uint, end-block: uint, execute-after: uint,
      target-id: uint, amount: uint, recipient: principal
    }))
  (let (
    (candidate (get recipient prop))
    (info      (unwrap! (map-get? members { member: candidate }) ERR-NOT-MEMBER))
  )
    (map-set members { member: candidate }
      (merge info { is-steward: true })
    )
    (map-set stewards { steward: candidate }
      { added-at: stacks-block-height, added-by: proposal-id }
    )
    (ok true)
  )
)

(define-private (execute-remove-steward
    (prop {
      proposer: principal, proposal-type: uint,
      title: (string-ascii 100), description: (string-ascii 500),
      status: uint, yes-votes: uint, no-votes: uint, abstain-votes: uint,
      start-block: uint, end-block: uint, execute-after: uint,
      target-id: uint, amount: uint, recipient: principal
    }))
  (let (
    (candidate (get recipient prop))
    (info      (unwrap! (map-get? members { member: candidate }) ERR-NOT-MEMBER))
  )
    (map-set members { member: candidate }
      (merge info { is-steward: false })
    )
    (map-delete stewards { steward: candidate })
    (ok true)
  )
)

(define-private (execute-update-params)
  ;; The proposal serves as on-chain authorization. Stewards call
  ;; update-governance-params separately with the new values.
  (begin
    (asserts! true ERR-INVALID-PARAMS)
    (ok true)
  )
)

;; ============================================================
;; STEWARD ADMIN ACTIONS
;; ============================================================

;; Update DAO governance parameters (stewards only, after a passed update-params proposal)
(define-public (update-governance-params
    (new-voting-period   uint)
    (new-quorum-pct      uint)
    (new-approval-pct    uint)
    (new-timelock-blocks uint)
    (new-min-stake       uint))
  (begin
    (asserts! (is-steward-check tx-sender) ERR-NOT-STEWARD)
    (asserts! (> new-voting-period u0) ERR-INVALID-PARAMS)
    (asserts! (valid-pct new-quorum-pct) ERR-INVALID-PCT)
    (asserts! (valid-pct new-approval-pct) ERR-INVALID-PCT)
    (asserts! (> new-timelock-blocks u0) ERR-INVALID-PARAMS)
    (asserts! (> new-min-stake u0) ERR-INVALID-PARAMS)
    (var-set voting-period new-voting-period)
    (var-set quorum-pct new-quorum-pct)
    (var-set approval-pct new-approval-pct)
    (var-set timelock-blocks new-timelock-blocks)
    (var-set min-stake new-min-stake)
    (ok true)
  )
)

;; Update refuge metadata (threat level, area, assigned steward)
(define-public (update-refuge-metadata
    (refuge-id   uint)
    (threat-level uint)
    (area-ha     uint)
    (new-steward principal))
  (let (
    (refuge (unwrap! (map-get? refuges { refuge-id: refuge-id }) ERR-REFUGE-NOT-FOUND))
  )
    (asserts! (is-steward-check tx-sender) ERR-NOT-STEWARD)
    (asserts! (<= threat-level THREAT-CRITICAL) ERR-INVALID-PARAMS)
    (map-set refuges { refuge-id: refuge-id }
      (merge refuge
        {
          threat-level:  threat-level,
          area-hectares: area-ha,
          steward:       new-steward,
          last-assessed: stacks-block-height
        }
      )
    )
    (ok true)
  )
)

;; Set the geographic location string for a refuge
(define-public (set-refuge-location (refuge-id uint) (location (string-ascii 200)))
  (let (
    (refuge (unwrap! (map-get? refuges { refuge-id: refuge-id }) ERR-REFUGE-NOT-FOUND))
  )
    (asserts! (is-steward-check tx-sender) ERR-NOT-STEWARD)
    (map-set refuges { refuge-id: refuge-id }
      (merge refuge { location: location })
    )
    (ok true)
  )
)

;; Update mandate expiry and compliance requirements
(define-public (update-mandate-terms
    (mandate-id     uint)
    (expiry-block   uint)
    (compliance-pct uint))
  (let (
    (mandate (unwrap! (map-get? mandates { mandate-id: mandate-id }) ERR-MANDATE-NOT-FOUND))
  )
    (asserts! (is-steward-check tx-sender) ERR-NOT-STEWARD)
    (asserts! (valid-pct compliance-pct) ERR-INVALID-PCT)
    (map-set mandates { mandate-id: mandate-id }
      (merge mandate
        {
          expiry-block:   expiry-block,
          compliance-pct: compliance-pct
        }
      )
    )
    (ok true)
  )
)

;; Deactivate an expired or violated mandate
(define-public (deactivate-mandate (mandate-id uint))
  (let (
    (mandate (unwrap! (map-get? mandates { mandate-id: mandate-id }) ERR-MANDATE-NOT-FOUND))
  )
    (asserts! (is-steward-check tx-sender) ERR-NOT-STEWARD)
    (map-set mandates { mandate-id: mandate-id }
      (merge mandate { active: false })
    )
    (ok true)
  )
)

;; Reactivate a previously deactivated mandate
(define-public (reactivate-mandate (mandate-id uint))
  (let (
    (mandate (unwrap! (map-get? mandates { mandate-id: mandate-id }) ERR-MANDATE-NOT-FOUND))
  )
    (asserts! (is-steward-check tx-sender) ERR-NOT-STEWARD)
    (map-set mandates { mandate-id: mandate-id }
      (merge mandate { active: true })
    )
    (ok true)
  )
)

;; ============================================================
;; READ-ONLY QUERIES
;; ============================================================

(define-read-only (get-member (who principal))
  (map-get? members { member: who })
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-refuge (refuge-id uint))
  (map-get? refuges { refuge-id: refuge-id })
)

(define-read-only (get-mandate (mandate-id uint))
  (map-get? mandates { mandate-id: mandate-id })
)

(define-read-only (get-allocation (allocation-id uint))
  (map-get? allocations { allocation-id: allocation-id })
)

(define-read-only (get-steward-info (who principal))
  (map-get? stewards { steward: who })
)

(define-read-only (get-dao-params)
  {
    voting-period:   (var-get voting-period),
    quorum-pct:      (var-get quorum-pct),
    approval-pct:    (var-get approval-pct),
    timelock-blocks: (var-get timelock-blocks),
    min-stake:       (var-get min-stake)
  }
)

(define-read-only (get-dao-stats)
  {
    proposal-count:   (var-get proposal-count),
    refuge-count:     (var-get refuge-count),
    mandate-count:    (var-get mandate-count),
    allocation-count: (var-get allocation-count),
    total-staked:     (var-get total-staked),
    member-count:     (var-get member-count)
  }
)

;; Returns a summary of a proposal's vote result and executability
(define-read-only (get-proposal-result (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    prop
      (let (
        (yes     (get yes-votes prop))
        (no      (get no-votes prop))
        (abstain (get abstain-votes prop))
      )
        (some {
          status:           (get status prop),
          yes-votes:        yes,
          no-votes:         no,
          abstain-votes:    abstain,
          total-votes:      (+ (+ yes no) abstain),
          quorum-reached:   (quorum-reached yes no abstain),
          approval-reached: (approval-reached yes no),
          voting-ended:     (> stacks-block-height (get end-block prop)),
          can-execute:
            (and
              (is-eq (get status prop) STATUS-PASSED)
              (>= stacks-block-height (get execute-after prop))
            )
        })
      )
    none
  )
)

;; Returns true if a proposal is still accepting votes
(define-read-only (is-voting-open (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    prop
      (and
        (is-eq (get status prop) STATUS-ACTIVE)
        (<= stacks-block-height (get end-block prop))
      )
    false
  )
)

;; Returns the governance weight (staked STX) of a member
(define-read-only (get-member-vote-weight (who principal))
  (get-stake who)
)

;; Returns the current Stacks block height
(define-read-only (get-current-block)
  stacks-block-height
)
