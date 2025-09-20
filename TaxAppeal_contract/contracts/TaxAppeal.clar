
;; title: TaxAppeal
;; version: 1.0.0
;; summary: A citizen voting platform for property assessment challenges and tax policy decisions
;; description: This contract enables property owners to submit assessment appeals and allows registered voters to participate in tax policy decisions

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-voting-closed (err u105))
(define-constant err-already-voted (err u106))

;; data vars
(define-data-var next-appeal-id uint u1)
(define-data-var next-proposal-id uint u1)
(define-data-var voting-period uint u144) ;; ~24 hours in blocks (10 min blocks)

;; data maps
;; Property assessment appeals
(define-map appeals
  { appeal-id: uint }
  {
    property-owner: principal,
    property-address: (string-ascii 256),
    current-assessment: uint,
    proposed-assessment: uint,
    reason: (string-ascii 1024),
    status: (string-ascii 20), ;; "pending", "approved", "rejected"
    created-at: uint,
    votes-for: uint,
    votes-against: uint
  }
)

;; Tax policy proposals
(define-map proposals
  { proposal-id: uint }
  {
    proposer: principal,
    title: (string-ascii 256),
    description: (string-ascii 2048),
    proposal-type: (string-ascii 50), ;; "tax-rate", "exemption", "assessment-method"
    status: (string-ascii 20), ;; "active", "passed", "rejected", "expired"
    created-at: uint,
    voting-ends-at: uint,
    votes-for: uint,
    votes-against: uint,
    min-votes-required: uint
  }
)

;; Registered voters
(define-map registered-voters
  { voter: principal }
  {
    registration-date: uint,
    is-active: bool,
    votes-cast: uint
  }
)

;; Appeal votes tracking
(define-map appeal-votes
  { appeal-id: uint, voter: principal }
  { vote: bool, voted-at: uint }
)

;; Proposal votes tracking
(define-map proposal-votes
  { proposal-id: uint, voter: principal }
  { vote: bool, voted-at: uint }
)

;; public functions

;; Register as a voter
(define-public (register-voter)
  (let ((voter tx-sender))
    (if (is-some (map-get? registered-voters { voter: voter }))
      (err err-already-exists)
      (begin
        (map-set registered-voters
          { voter: voter }
          {
            registration-date: block-height,
            is-active: true,
            votes-cast: u0
          }
        )
        (ok true)
      )
    )
  )
)

;; Submit a property assessment appeal
(define-public (submit-appeal (property-address (string-ascii 256))
                             (current-assessment uint)
                             (proposed-assessment uint)
                             (reason (string-ascii 1024)))
  (let ((appeal-id (var-get next-appeal-id)))
    (if (and (> (len property-address) u0)
             (> current-assessment u0)
             (> proposed-assessment u0)
             (> (len reason) u0))
      (begin
        (map-set appeals
          { appeal-id: appeal-id }
          {
            property-owner: tx-sender,
            property-address: property-address,
            current-assessment: current-assessment,
            proposed-assessment: proposed-assessment,
            reason: reason,
            status: "pending",
            created-at: block-height,
            votes-for: u0,
            votes-against: u0
          }
        )
        (var-set next-appeal-id (+ appeal-id u1))
        (ok appeal-id)
      )
      (err err-invalid-input)
    )
  )
)

;; Submit a tax policy proposal
(define-public (submit-proposal (title (string-ascii 256))
                               (description (string-ascii 2048))
                               (proposal-type (string-ascii 50))
                               (min-votes-required uint))
  (let ((proposal-id (var-get next-proposal-id)))
    (if (and (> (len title) u0)
             (> (len description) u0)
             (> (len proposal-type) u0)
             (> min-votes-required u0))
      (begin
        (map-set proposals
          { proposal-id: proposal-id }
          {
            proposer: tx-sender,
            title: title,
            description: description,
            proposal-type: proposal-type,
            status: "active",
            created-at: block-height,
            voting-ends-at: (+ block-height (var-get voting-period)),
            votes-for: u0,
            votes-against: u0,
            min-votes-required: min-votes-required
          }
        )
        (var-set next-proposal-id (+ proposal-id u1))
        (ok proposal-id)
      )
      (err err-invalid-input)
    )
  )
)

;; Vote on an appeal
(define-public (vote-on-appeal (appeal-id uint) (support bool))
  (let ((voter tx-sender)
        (appeal-data (map-get? appeals { appeal-id: appeal-id }))
        (voter-data (map-get? registered-voters { voter: voter }))
        (existing-vote (map-get? appeal-votes { appeal-id: appeal-id, voter: voter })))
    (if (and (is-some appeal-data)
             (is-some voter-data)
             (get is-active (unwrap-panic voter-data))
             (is-none existing-vote)
             (is-eq (get status (unwrap-panic appeal-data)) "pending"))
      (let ((appeal (unwrap-panic appeal-data)))
        (map-set appeal-votes
          { appeal-id: appeal-id, voter: voter }
          { vote: support, voted-at: block-height }
        )
        (map-set appeals
          { appeal-id: appeal-id }
          (merge appeal {
            votes-for: (if support (+ (get votes-for appeal) u1) (get votes-for appeal)),
            votes-against: (if support (get votes-against appeal) (+ (get votes-against appeal) u1))
          })
        )
        (map-set registered-voters
          { voter: voter }
          (merge (unwrap-panic voter-data) {
            votes-cast: (+ (get votes-cast (unwrap-panic voter-data)) u1)
          })
        )
        (ok true)
      )
      (err err-unauthorized)
    )
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (support bool))
  (let ((voter tx-sender)
        (proposal-data (map-get? proposals { proposal-id: proposal-id }))
        (voter-data (map-get? registered-voters { voter: voter }))
        (existing-vote (map-get? proposal-votes { proposal-id: proposal-id, voter: voter })))
    (if (and (is-some proposal-data)
             (is-some voter-data)
             (get is-active (unwrap-panic voter-data))
             (is-none existing-vote))
      (let ((proposal (unwrap-panic proposal-data)))
        (if (and (is-eq (get status proposal) "active")
                 (<= block-height (get voting-ends-at proposal)))
          (begin
            (map-set proposal-votes
              { proposal-id: proposal-id, voter: voter }
              { vote: support, voted-at: block-height }
            )
            (map-set proposals
              { proposal-id: proposal-id }
              (merge proposal {
                votes-for: (if support (+ (get votes-for proposal) u1) (get votes-for proposal)),
                votes-against: (if support (get votes-against proposal) (+ (get votes-against proposal) u1))
              })
            )
            (map-set registered-voters
              { voter: voter }
              (merge (unwrap-panic voter-data) {
                votes-cast: (+ (get votes-cast (unwrap-panic voter-data)) u1)
              })
            )
            (ok true)
          )
          (err err-voting-closed)
        )
      )
      (err err-unauthorized)
    )
  )
)

;; Finalize proposal (can be called by anyone after voting period ends)
(define-public (finalize-proposal (proposal-id uint))
  (let ((proposal-data (map-get? proposals { proposal-id: proposal-id })))
    (if (is-some proposal-data)
      (let ((proposal (unwrap-panic proposal-data)))
        (if (and (is-eq (get status proposal) "active")
                 (> block-height (get voting-ends-at proposal)))
          (let ((total-votes (+ (get votes-for proposal) (get votes-against proposal)))
                (new-status (if (and (>= total-votes (get min-votes-required proposal))
                                   (> (get votes-for proposal) (get votes-against proposal)))
                              "passed"
                              "rejected")))
            (map-set proposals
              { proposal-id: proposal-id }
              (merge proposal { status: new-status })
            )
            (ok new-status)
          )
          (err err-voting-closed)
        )
      )
      (err err-not-found)
    )
  )
)

;; Admin function to update appeal status (only contract owner)
(define-public (update-appeal-status (appeal-id uint) (new-status (string-ascii 20)))
  (if (is-eq tx-sender contract-owner)
    (let ((appeal-data (map-get? appeals { appeal-id: appeal-id })))
      (if (is-some appeal-data)
        (begin
          (map-set appeals
            { appeal-id: appeal-id }
            (merge (unwrap-panic appeal-data) { status: new-status })
          )
          (ok true)
        )
        (err err-not-found)
      )
    )
    (err err-owner-only)
  )
)

;; read only functions

;; Get appeal details
(define-read-only (get-appeal (appeal-id uint))
  (map-get? appeals { appeal-id: appeal-id })
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

;; Get voter details
(define-read-only (get-voter (voter principal))
  (map-get? registered-voters { voter: voter })
)

;; Check if user has voted on appeal
(define-read-only (has-voted-on-appeal (appeal-id uint) (voter principal))
  (is-some (map-get? appeal-votes { appeal-id: appeal-id, voter: voter }))
)

;; Check if user has voted on proposal
(define-read-only (has-voted-on-proposal (proposal-id uint) (voter principal))
  (is-some (map-get? proposal-votes { proposal-id: proposal-id, voter: voter }))
)

;; Get current appeal ID counter
(define-read-only (get-next-appeal-id)
  (var-get next-appeal-id)
)

;; Get current proposal ID counter
(define-read-only (get-next-proposal-id)
  (var-get next-proposal-id)
)

;; Get voting period
(define-read-only (get-voting-period)
  (var-get voting-period)
)

;; Check if proposal voting is still active
(define-read-only (is-proposal-active (proposal-id uint))
  (let ((proposal-data (map-get? proposals { proposal-id: proposal-id })))
    (if (is-some proposal-data)
      (let ((proposal (unwrap-panic proposal-data)))
        (and (is-eq (get status proposal) "active")
             (<= block-height (get voting-ends-at proposal)))
      )
      false
    )
  )
)
