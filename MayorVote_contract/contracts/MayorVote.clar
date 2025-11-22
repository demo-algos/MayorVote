;; title: MayorVote
;; version: 1.0.0
;; summary: On-chain voting contract for mayoral campaigns
;; description: Facilitates mayoral campaign coordination and referendum participation
;; through transparent ballot mechanics and weighted stakeholder voting.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-election-not-active (err u103))
(define-constant err-election-ended (err u104))
(define-constant err-invalid-candidate (err u105))
(define-constant err-unauthorized (err u106))
(define-constant err-election-active (err u107))

;; data vars
;;
(define-data-var election-id-nonce uint u0)

;; data maps
;;

;; Election data structure
(define-map elections
  { election-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    start-block: uint,
    end-block: uint,
    active: bool,
    total-votes: uint,
    created-by: principal
  }
)

;; Candidate registration for each election
(define-map candidates
  { election-id: uint, candidate-id: uint }
  {
    name: (string-ascii 50),
    platform: (string-ascii 200),
    vote-count: uint,
    vote-weight: uint
  }
)

;; Track candidate count per election
(define-map candidate-count
  { election-id: uint }
  { count: uint }
)

;; Voter registration and vote tracking
(define-map votes
  { election-id: uint, voter: principal }
  {
    candidate-id: uint,
    vote-weight: uint,
    block-height: uint
  }
)

;; Stakeholder weights for weighted voting
(define-map stakeholder-weights
  { election-id: uint, voter: principal }
  { weight: uint }
)

;; public functions
;;

;; Create a new election
(define-public (create-election
  (title (string-ascii 100))
  (description (string-ascii 500))
  (duration-blocks uint))
  (let
    (
      (new-election-id (+ (var-get election-id-nonce) u1))
    )
    (asserts! (> duration-blocks u0) err-not-found)
    (map-set elections
      { election-id: new-election-id }
      {
        title: title,
        description: description,
        start-block: stacks-block-height,
        end-block: (+ stacks-block-height duration-blocks),
        active: true,
        total-votes: u0,
        created-by: tx-sender
      }
    )
    (map-set candidate-count
      { election-id: new-election-id }
      { count: u0 }
    )
    (var-set election-id-nonce new-election-id)
    (ok new-election-id)
  )
)

;; Register a candidate for an election
(define-public (register-candidate
  (election-id uint)
  (name (string-ascii 50))
  (platform (string-ascii 200)))
  (let
    (
      (election (unwrap! (map-get? elections { election-id: election-id }) err-not-found))
      (current-count (default-to { count: u0 } (map-get? candidate-count { election-id: election-id })))
      (new-candidate-id (+ (get count current-count) u1))
    )
    (asserts! (get active election) err-election-not-active)
    (asserts! (< stacks-block-height (get end-block election)) err-election-ended)
    (map-set candidates
      { election-id: election-id, candidate-id: new-candidate-id }
      {
        name: name,
        platform: platform,
        vote-count: u0,
        vote-weight: u0
      }
    )
    (map-set candidate-count
      { election-id: election-id }
      { count: new-candidate-id }
    )
    (ok new-candidate-id)
  )
)

;; Set stakeholder weight for weighted voting (only election creator can set)
(define-public (set-stakeholder-weight
  (election-id uint)
  (voter principal)
  (weight uint))
  (let
    (
      (election (unwrap! (map-get? elections { election-id: election-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get created-by election)) err-unauthorized)
    (map-set stakeholder-weights
      { election-id: election-id, voter: voter }
      { weight: weight }
    )
    (ok true)
  )
)

;; Cast a vote with weighted voting
(define-public (cast-vote
  (election-id uint)
  (candidate-id uint))
  (let
    (
      (election (unwrap! (map-get? elections { election-id: election-id }) err-not-found))
      (candidate (unwrap! (map-get? candidates { election-id: election-id, candidate-id: candidate-id }) err-invalid-candidate))
      (voter-weight-data (default-to { weight: u1 } (map-get? stakeholder-weights { election-id: election-id, voter: tx-sender })))
      (vote-weight (get weight voter-weight-data))
    )
    ;; Validate election is active and within timeframe
    (asserts! (get active election) err-election-not-active)
    (asserts! (>= stacks-block-height (get start-block election)) err-election-not-active)
    (asserts! (< stacks-block-height (get end-block election)) err-election-ended)

    ;; Check if voter has already voted
    (asserts! (is-none (map-get? votes { election-id: election-id, voter: tx-sender })) err-already-voted)

    ;; Record the vote
    (map-set votes
      { election-id: election-id, voter: tx-sender }
      {
        candidate-id: candidate-id,
        vote-weight: vote-weight,
        block-height: stacks-block-height
      }
    )

    ;; Update candidate vote counts
    (map-set candidates
      { election-id: election-id, candidate-id: candidate-id }
      (merge candidate {
        vote-count: (+ (get vote-count candidate) u1),
        vote-weight: (+ (get vote-weight candidate) vote-weight)
      })
    )

    ;; Update total votes for the election
    (map-set elections
      { election-id: election-id }
      (merge election {
        total-votes: (+ (get total-votes election) u1)
      })
    )

    (ok true)
  )
)

;; End an election (only creator can end)
(define-public (end-election (election-id uint))
  (let
    (
      (election (unwrap! (map-get? elections { election-id: election-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get created-by election)) err-unauthorized)
    (asserts! (get active election) err-election-not-active)
    (map-set elections
      { election-id: election-id }
      (merge election { active: false })
    )
    (ok true)
  )
)

;; read only functions
;;

;; Get election details
(define-read-only (get-election (election-id uint))
  (ok (map-get? elections { election-id: election-id }))
)

;; Get candidate details
(define-read-only (get-candidate (election-id uint) (candidate-id uint))
  (ok (map-get? candidates { election-id: election-id, candidate-id: candidate-id }))
)

;; Get candidate count for an election
(define-read-only (get-candidate-count (election-id uint))
  (ok (default-to { count: u0 } (map-get? candidate-count { election-id: election-id })))
)

;; Get voter's vote for an election
(define-read-only (get-vote (election-id uint) (voter principal))
  (ok (map-get? votes { election-id: election-id, voter: voter }))
)

;; Get stakeholder weight
(define-read-only (get-stakeholder-weight (election-id uint) (voter principal))
  (ok (default-to { weight: u1 } (map-get? stakeholder-weights { election-id: election-id, voter: voter })))
)

;; Check if voter has voted
(define-read-only (has-voted (election-id uint) (voter principal))
  (ok (is-some (map-get? votes { election-id: election-id, voter: voter })))
)

;; Get current election ID nonce
(define-read-only (get-current-election-id)
  (ok (var-get election-id-nonce))
)

;; Check if election is active and within voting period
(define-read-only (is-election-open (election-id uint))
  (match (map-get? elections { election-id: election-id })
    election (ok (and
      (get active election)
      (>= stacks-block-height (get start-block election))
      (< stacks-block-height (get end-block election))
    ))
    (ok false)
  )
)

;; private functions
;;
