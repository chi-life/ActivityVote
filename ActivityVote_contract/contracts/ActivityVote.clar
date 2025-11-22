;; title: ActivityVote
;; version: 1.0.0
;; summary: Decentralized decision platform for group activity planning
;; description: A smart contract for democratic activity voting and funding mechanics
;; allowing groups to propose, vote on, and fund activities collectively.

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u101))
(define-constant ERR_PROPOSAL_EXPIRED (err u102))
(define-constant ERR_PROPOSAL_NOT_ACTIVE (err u103))
(define-constant ERR_ALREADY_VOTED (err u104))
(define-constant ERR_INVALID_PREFERENCE (err u105))
(define-constant ERR_INSUFFICIENT_FUNDS (err u106))
(define-constant ERR_PROPOSAL_NOT_FUNDED (err u107))
(define-constant ERR_PROPOSAL_ALREADY_EXECUTED (err u108))
(define-constant ERR_FUNDING_GOAL_NOT_MET (err u109))

;; Proposal status constants
(define-constant STATUS_ACTIVE u1)
(define-constant STATUS_EXPIRED u2)
(define-constant STATUS_EXECUTED u3)
(define-constant STATUS_CANCELLED u4)

;; Data Variables
(define-data-var proposal-nonce uint u0)

;; Data Maps

;; Proposal data structure
(define-map proposals
  { proposal-id: uint }
  {
    creator: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    funding-goal: uint,
    current-funding: uint,
    created-at: uint,
    expires-at: uint,
    status: uint,
    total-votes: uint,
    total-preference-score: uint
  }
)

;; Vote tracking - stores individual votes
(define-map votes
  { proposal-id: uint, voter: principal }
  {
    preference-score: uint,  ;; 1-5 rating
    contribution: uint,      ;; STX contributed
    voted-at: uint
  }
)

;; Voter participation tracking
(define-map voter-history
  { voter: principal }
  {
    total-votes: uint,
    total-contributions: uint
  }
)

;; Funding contributions
(define-map contributions
  { proposal-id: uint, contributor: principal }
  { amount: uint }
)

;; Public Functions

;; Create a new activity proposal
(define-public (create-proposal
  (title (string-ascii 100))
  (description (string-ascii 500))
  (funding-goal uint)
  (duration uint))
  (let
    (
      (proposal-id (+ (var-get proposal-nonce) u1))
    )
    (asserts! (> funding-goal u0) ERR_INSUFFICIENT_FUNDS)
    (asserts! (> duration u0) ERR_PROPOSAL_EXPIRED)

    ;; Create the proposal
    (map-set proposals
      { proposal-id: proposal-id }
      {
        creator: tx-sender,
        title: title,
        description: description,
        funding-goal: funding-goal,
        current-funding: u0,
        created-at: stacks-block-height,
        expires-at: (+ stacks-block-height duration),
        status: STATUS_ACTIVE,
        total-votes: u0,
        total-preference-score: u0
      }
    )

    ;; Increment nonce
    (var-set proposal-nonce proposal-id)
    (ok proposal-id)
  )
)

;; Vote on a proposal with preference score (1-5)
(define-public (vote-on-proposal
  (proposal-id uint)
  (preference-score uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR_PROPOSAL_NOT_FOUND))
      (existing-vote (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
    )
    ;; Validations
    (asserts! (is-eq (get status proposal) STATUS_ACTIVE) ERR_PROPOSAL_NOT_ACTIVE)
    (asserts! (<= stacks-block-height (get expires-at proposal)) ERR_PROPOSAL_EXPIRED)
    (asserts! (is-none existing-vote) ERR_ALREADY_VOTED)
    (asserts! (and (>= preference-score u1) (<= preference-score u5)) ERR_INVALID_PREFERENCE)

    ;; Record vote
    (map-set votes
      { proposal-id: proposal-id, voter: tx-sender }
      {
        preference-score: preference-score,
        contribution: u0,
        voted-at: stacks-block-height
      }
    )

    ;; Update proposal vote counts
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal {
        total-votes: (+ (get total-votes proposal) u1),
        total-preference-score: (+ (get total-preference-score proposal) preference-score)
      })
    )

    ;; Update voter history
    (update-voter-history tx-sender u0)

    (ok true)
  )
)

;; Contribute funds to a proposal
(define-public (contribute-to-proposal
  (proposal-id uint)
  (amount uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR_PROPOSAL_NOT_FOUND))
      (current-contribution (default-to { amount: u0 }
        (map-get? contributions { proposal-id: proposal-id, contributor: tx-sender })))
    )
    ;; Validations
    (asserts! (is-eq (get status proposal) STATUS_ACTIVE) ERR_PROPOSAL_NOT_ACTIVE)
    (asserts! (<= stacks-block-height (get expires-at proposal)) ERR_PROPOSAL_EXPIRED)
    (asserts! (> amount u0) ERR_INSUFFICIENT_FUNDS)

    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

    ;; Update contribution record
    (map-set contributions
      { proposal-id: proposal-id, contributor: tx-sender }
      { amount: (+ (get amount current-contribution) amount) }
    )

    ;; Update proposal funding
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal {
        current-funding: (+ (get current-funding proposal) amount)
      })
    )

    ;; Update vote record if exists
    (match (map-get? votes { proposal-id: proposal-id, voter: tx-sender })
      vote-data (map-set votes
        { proposal-id: proposal-id, voter: tx-sender }
        (merge vote-data { contribution: (+ (get contribution vote-data) amount) }))
      true
    )

    ;; Update voter history
    (update-voter-history tx-sender amount)

    (ok true)
  )
)

;; Execute proposal if funding goal is met
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR_PROPOSAL_NOT_FOUND))
      (creator (get creator proposal))
    )
    ;; Validations
    (asserts! (is-eq (get status proposal) STATUS_ACTIVE) ERR_PROPOSAL_ALREADY_EXECUTED)
    (asserts! (>= (get current-funding proposal) (get funding-goal proposal)) ERR_FUNDING_GOAL_NOT_MET)

    ;; Transfer funds to proposal creator
    (try! (as-contract (stx-transfer? (get current-funding proposal) tx-sender creator)))

    ;; Update proposal status
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal { status: STATUS_EXECUTED })
    )

    (ok true)
  )
)

;; Cancel a proposal (only by creator, before expiration)
(define-public (cancel-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR_PROPOSAL_NOT_FOUND))
    )
    ;; Only creator can cancel
    (asserts! (is-eq tx-sender (get creator proposal)) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq (get status proposal) STATUS_ACTIVE) ERR_PROPOSAL_NOT_ACTIVE)

    ;; Update status
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal { status: STATUS_CANCELLED })
    )

    (ok true)
  )
)

;; Claim refund if proposal is cancelled or expired without meeting goal
(define-public (claim-refund (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR_PROPOSAL_NOT_FOUND))
      (contribution (unwrap! (map-get? contributions { proposal-id: proposal-id, contributor: tx-sender })
        ERR_INSUFFICIENT_FUNDS))
      (refund-amount (get amount contribution))
    )
    ;; Can refund if cancelled OR (expired AND goal not met)
    (asserts! (or
      (is-eq (get status proposal) STATUS_CANCELLED)
      (and
        (> stacks-block-height (get expires-at proposal))
        (< (get current-funding proposal) (get funding-goal proposal))
      )
    ) ERR_PROPOSAL_NOT_ACTIVE)

    (asserts! (> refund-amount u0) ERR_INSUFFICIENT_FUNDS)

    ;; Transfer refund
    (try! (as-contract (stx-transfer? refund-amount tx-sender tx-sender)))

    ;; Clear contribution
    (map-delete contributions { proposal-id: proposal-id, contributor: tx-sender })

    (ok refund-amount)
  )
)

;; Read-only Functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (ok (map-get? proposals { proposal-id: proposal-id }))
)

;; Get vote details for a specific voter
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (ok (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

;; Get contribution amount for a specific contributor
(define-read-only (get-contribution (proposal-id uint) (contributor principal))
  (ok (map-get? contributions { proposal-id: proposal-id, contributor: contributor }))
)

;; Get voter history
(define-read-only (get-voter-history (voter principal))
  (ok (map-get? voter-history { voter: voter }))
)

;; Get average preference score for a proposal
(define-read-only (get-average-preference (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal (if (> (get total-votes proposal) u0)
      (ok (/ (get total-preference-score proposal) (get total-votes proposal)))
      (ok u0))
    ERR_PROPOSAL_NOT_FOUND
  )
)

;; Get funding progress percentage (out of 100)
(define-read-only (get-funding-progress (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal (if (> (get funding-goal proposal) u0)
      (ok (/ (* (get current-funding proposal) u100) (get funding-goal proposal)))
      (ok u0))
    ERR_PROPOSAL_NOT_FOUND
  )
)

;; Check if proposal is active
(define-read-only (is-proposal-active (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal (ok (and
      (is-eq (get status proposal) STATUS_ACTIVE)
      (<= stacks-block-height (get expires-at proposal))
    ))
    ERR_PROPOSAL_NOT_FOUND
  )
)

;; Get current proposal nonce (total proposals created)
(define-read-only (get-proposal-count)
  (ok (var-get proposal-nonce))
)

;; Private Functions

;; Update voter history helper
(define-private (update-voter-history (voter principal) (contribution uint))
  (let
    (
      (history (default-to
        { total-votes: u0, total-contributions: u0 }
        (map-get? voter-history { voter: voter })))
    )
    (map-set voter-history
      { voter: voter }
      {
        total-votes: (+ (get total-votes history) u1),
        total-contributions: (+ (get total-contributions history) contribution)
      }
    )
  )
)
