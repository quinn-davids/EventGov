;; title: EventGov
;; version: 1.0.0
;; summary: Collaborative voting contract for community event organization
;; description: Enables community members to propose events, vote on venues,
;;              and pool funds for event organization through participatory governance

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-VOTED (err u101))
(define-constant ERR-EVENT-NOT-FOUND (err u102))
(define-constant ERR-VENUE-NOT-FOUND (err u103))
(define-constant ERR-EVENT-ENDED (err u104))
(define-constant ERR-EVENT-NOT-ENDED (err u105))
(define-constant ERR-INSUFFICIENT-FUNDS (err u106))
(define-constant ERR-ALREADY-CONTRIBUTED (err u107))
(define-constant ERR-INVALID-AMOUNT (err u108))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Data variables
(define-data-var event-nonce uint u0)
(define-data-var venue-nonce uint u0)

;; Data maps
;; Event structure
(define-map events
  { event-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    organizer: principal,
    funding-goal: uint,
    total-funds: uint,
    voting-end-height: uint,
    is-finalized: bool,
    winning-venue: (optional uint)
  }
)

;; Venue proposals for events
(define-map venues
  { event-id: uint, venue-id: uint }
  {
    name: (string-ascii 100),
    description: (string-ascii 300),
    proposed-by: principal,
    vote-count: uint
  }
)

;; Track votes per user per event
(define-map event-votes
  { event-id: uint, voter: principal }
  { venue-id: uint }
)

;; Track fund contributions
(define-map contributions
  { event-id: uint, contributor: principal }
  { amount: uint }
)

;; Read-only functions

;; Get event details
(define-read-only (get-event (event-id uint))
  (map-get? events { event-id: event-id })
)

;; Get venue details
(define-read-only (get-venue (event-id uint) (venue-id uint))
  (map-get? venues { event-id: event-id, venue-id: venue-id })
)

;; Get user's vote for an event
(define-read-only (get-user-vote (event-id uint) (voter principal))
  (map-get? event-votes { event-id: event-id, voter: voter })
)

;; Get user's contribution
(define-read-only (get-contribution (event-id uint) (contributor principal))
  (map-get? contributions { event-id: event-id, contributor: contributor })
)

;; Get current event nonce
(define-read-only (get-event-nonce)
  (var-get event-nonce)
)

;; Get current venue nonce for an event
(define-read-only (get-venue-nonce)
  (var-get venue-nonce)
)

;; Public functions

;; Create a new event
(define-public (create-event
    (title (string-ascii 100))
    (description (string-ascii 500))
    (funding-goal uint)
    (voting-duration uint))
  (let
    (
      (event-id (var-get event-nonce))
      (current-height stacks-block-height)
      (voting-end (+ current-height voting-duration))
    )
    (asserts! (> funding-goal u0) ERR-INVALID-AMOUNT)
    (asserts! (> voting-duration u0) ERR-INVALID-AMOUNT)

    (map-set events
      { event-id: event-id }
      {
        title: title,
        description: description,
        organizer: tx-sender,
        funding-goal: funding-goal,
        total-funds: u0,
        voting-end-height: voting-end,
        is-finalized: false,
        winning-venue: none
      }
    )

    (var-set event-nonce (+ event-id u1))
    (ok event-id)
  )
)

;; Propose a venue for an event
(define-public (propose-venue
    (event-id uint)
    (venue-name (string-ascii 100))
    (venue-description (string-ascii 300)))
  (let
    (
      (event (unwrap! (get-event event-id) ERR-EVENT-NOT-FOUND))
      (venue-id (var-get venue-nonce))
    )
    (asserts! (< stacks-block-height (get voting-end-height event)) ERR-EVENT-ENDED)
    (asserts! (not (get is-finalized event)) ERR-EVENT-ENDED)

    (map-set venues
      { event-id: event-id, venue-id: venue-id }
      {
        name: venue-name,
        description: venue-description,
        proposed-by: tx-sender,
        vote-count: u0
      }
    )

    (var-set venue-nonce (+ venue-id u1))
    (ok venue-id)
  )
)

;; Vote for a venue
(define-public (vote-for-venue (event-id uint) (venue-id uint))
  (let
    (
      (event (unwrap! (get-event event-id) ERR-EVENT-NOT-FOUND))
      (venue (unwrap! (get-venue event-id venue-id) ERR-VENUE-NOT-FOUND))
      (existing-vote (get-user-vote event-id tx-sender))
    )
    (asserts! (< stacks-block-height (get voting-end-height event)) ERR-EVENT-ENDED)
    (asserts! (not (get is-finalized event)) ERR-EVENT-ENDED)
    (asserts! (is-none existing-vote) ERR-ALREADY-VOTED)

    ;; Record the vote
    (map-set event-votes
      { event-id: event-id, voter: tx-sender }
      { venue-id: venue-id }
    )

    ;; Increment venue vote count
    (map-set venues
      { event-id: event-id, venue-id: venue-id }
      (merge venue { vote-count: (+ (get vote-count venue) u1) })
    )

    (ok true)
  )
)

;; Contribute funds to an event
(define-public (contribute-funds (event-id uint) (amount uint))
  (let
    (
      (event (unwrap! (get-event event-id) ERR-EVENT-NOT-FOUND))
      (existing-contribution (get-contribution event-id tx-sender))
    )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (not (get is-finalized event)) ERR-EVENT-ENDED)

    ;; Transfer STX from contributor to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

    ;; Update or create contribution record
    (match existing-contribution
      contrib
        (map-set contributions
          { event-id: event-id, contributor: tx-sender }
          { amount: (+ (get amount contrib) amount) }
        )
        (map-set contributions
          { event-id: event-id, contributor: tx-sender }
          { amount: amount }
        )
    )

    ;; Update event total funds
    (map-set events
      { event-id: event-id }
      (merge event { total-funds: (+ (get total-funds event) amount) })
    )

    (ok true)
  )
)

;; Finalize event voting and determine winning venue
(define-public (finalize-event (event-id uint) (winning-venue-id uint))
  (let
    (
      (event (unwrap! (get-event event-id) ERR-EVENT-NOT-FOUND))
      (venue (unwrap! (get-venue event-id winning-venue-id) ERR-VENUE-NOT-FOUND))
    )
    (asserts! (>= stacks-block-height (get voting-end-height event)) ERR-EVENT-NOT-ENDED)
    (asserts! (not (get is-finalized event)) ERR-EVENT-ENDED)
    (asserts! (is-eq tx-sender (get organizer event)) ERR-NOT-AUTHORIZED)

    ;; Mark event as finalized with winning venue
    (map-set events
      { event-id: event-id }
      (merge event {
        is-finalized: true,
        winning-venue: (some winning-venue-id)
      })
    )

    (ok true)
  )
)

;; Withdraw funds (only organizer, only after finalization)
(define-public (withdraw-funds (event-id uint) (amount uint))
  (let
    (
      (event (unwrap! (get-event event-id) ERR-EVENT-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get organizer event)) ERR-NOT-AUTHORIZED)
    (asserts! (get is-finalized event) ERR-EVENT-NOT-ENDED)
    (asserts! (>= (get total-funds event) amount) ERR-INSUFFICIENT-FUNDS)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)

    ;; Transfer funds from contract to organizer
    (try! (as-contract (stx-transfer? amount tx-sender (get organizer event))))

    ;; Update event total funds
    (map-set events
      { event-id: event-id }
      (merge event { total-funds: (- (get total-funds event) amount) })
    )

    (ok true)
  )
)
