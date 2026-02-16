;; title: MissionChain
;; version: 1.0.0
;; summary: Collective charity coordination platform
;; description: Enables transparent mission prioritization and contribution distribution
;; with escrow-locked capital release mechanics

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-mission-closed (err u105))
(define-constant err-mission-not-funded (err u106))
(define-constant err-invalid-amount (err u107))
(define-constant err-already-voted (err u108))
(define-constant err-milestone-incomplete (err u109))

;; data vars
(define-data-var mission-counter uint u0)
(define-data-var milestone-counter uint u0)

;; data maps
;; Mission structure with escrow mechanics
(define-map missions
    { mission-id: uint }
    {
        creator: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        target-amount: uint,
        raised-amount: uint,
        status: (string-ascii 20),
        created-at: uint,
        vote-count: uint
    }
)

;; Milestone tracking for capital release
(define-map milestones
    { milestone-id: uint }
    {
        mission-id: uint,
        description: (string-ascii 200),
        amount: uint,
        completed: bool,
        approved-by: uint
    }
)

;; Contributions tracking
(define-map contributions
    { contributor: principal, mission-id: uint }
    { amount: uint }
)

;; Vote tracking for mission prioritization
(define-map votes
    { voter: principal, mission-id: uint }
    { weight: uint }
)

;; Escrow balances per mission
(define-map escrow-balances
    { mission-id: uint }
    { balance: uint }
)

;; public functions

;; Create a new charity mission
(define-public (create-mission (title (string-ascii 100)) (description (string-ascii 500)) (target-amount uint))
    (let
        (
            (mission-id (+ (var-get mission-counter) u1))
        )
        (asserts! (> target-amount u0) err-invalid-amount)
        (map-set missions
            { mission-id: mission-id }
            {
                creator: tx-sender,
                title: title,
                description: description,
                target-amount: target-amount,
                raised-amount: u0,
                status: "active",
                created-at: stacks-block-height,
                vote-count: u0
            }
        )
        (map-set escrow-balances
            { mission-id: mission-id }
            { balance: u0 }
        )
        (var-set mission-counter mission-id)
        (ok mission-id)
    )
)

;; Contribute to a mission (funds go to escrow)
(define-public (contribute (mission-id uint) (amount uint))
    (let
        (
            (mission (unwrap! (map-get? missions { mission-id: mission-id }) err-not-found))
            (current-contribution (default-to { amount: u0 }
                (map-get? contributions { contributor: tx-sender, mission-id: mission-id })))
            (current-escrow (unwrap! (map-get? escrow-balances { mission-id: mission-id }) err-not-found))
        )
        (asserts! (is-eq (get status mission) "active") err-mission-closed)
        (asserts! (> amount u0) err-invalid-amount)

        ;; Transfer STX to contract (escrow)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

        ;; Update contribution tracking
        (map-set contributions
            { contributor: tx-sender, mission-id: mission-id }
            { amount: (+ (get amount current-contribution) amount) }
        )

        ;; Update mission raised amount
        (map-set missions
            { mission-id: mission-id }
            (merge mission { raised-amount: (+ (get raised-amount mission) amount) })
        )

        ;; Update escrow balance
        (map-set escrow-balances
            { mission-id: mission-id }
            { balance: (+ (get balance current-escrow) amount) }
        )

        (ok true)
    )
)

;; Vote for mission prioritization
(define-public (vote-mission (mission-id uint) (weight uint))
    (let
        (
            (mission (unwrap! (map-get? missions { mission-id: mission-id }) err-not-found))
            (existing-vote (map-get? votes { voter: tx-sender, mission-id: mission-id }))
        )
        (asserts! (is-none existing-vote) err-already-voted)
        (asserts! (is-eq (get status mission) "active") err-mission-closed)
        (asserts! (> weight u0) err-invalid-amount)

        ;; Record vote
        (map-set votes
            { voter: tx-sender, mission-id: mission-id }
            { weight: weight }
        )

        ;; Update mission vote count
        (map-set missions
            { mission-id: mission-id }
            (merge mission { vote-count: (+ (get vote-count mission) weight) })
        )

        (ok true)
    )
)

;; Create milestone for capital release
(define-public (create-milestone (mission-id uint) (description (string-ascii 200)) (amount uint))
    (let
        (
            (mission (unwrap! (map-get? missions { mission-id: mission-id }) err-not-found))
            (milestone-id (+ (var-get milestone-counter) u1))
        )
        (asserts! (is-eq (get creator mission) tx-sender) err-unauthorized)
        (asserts! (> amount u0) err-invalid-amount)

        (map-set milestones
            { milestone-id: milestone-id }
            {
                mission-id: mission-id,
                description: description,
                amount: amount,
                completed: false,
                approved-by: u0
            }
        )
        (var-set milestone-counter milestone-id)
        (ok milestone-id)
    )
)

;; Complete milestone and release funds from escrow
(define-public (complete-milestone (milestone-id uint))
    (let
        (
            (milestone (unwrap! (map-get? milestones { milestone-id: milestone-id }) err-not-found))
            (mission (unwrap! (map-get? missions { mission-id: (get mission-id milestone) }) err-not-found))
            (escrow (unwrap! (map-get? escrow-balances { mission-id: (get mission-id milestone) }) err-not-found))
        )
        (asserts! (is-eq (get creator mission) tx-sender) err-unauthorized)
        (asserts! (not (get completed milestone)) err-milestone-incomplete)
        (asserts! (>= (get balance escrow) (get amount milestone)) err-insufficient-funds)

        ;; Mark milestone as completed
        (map-set milestones
            { milestone-id: milestone-id }
            (merge milestone { completed: true })
        )

        ;; Release funds from escrow to mission creator
        (try! (as-contract (stx-transfer? (get amount milestone) tx-sender (get creator mission))))

        ;; Update escrow balance
        (map-set escrow-balances
            { mission-id: (get mission-id milestone) }
            { balance: (- (get balance escrow) (get amount milestone)) }
        )

        (ok true)
    )
)

;; Close a mission
(define-public (close-mission (mission-id uint))
    (let
        (
            (mission (unwrap! (map-get? missions { mission-id: mission-id }) err-not-found))
        )
        (asserts! (is-eq (get creator mission) tx-sender) err-unauthorized)
        (asserts! (is-eq (get status mission) "active") err-mission-closed)

        (map-set missions
            { mission-id: mission-id }
            (merge mission { status: "closed" })
        )

        (ok true)
    )
)

;; Refund contributor if mission fails (only if mission is closed and funds remain in escrow)
(define-public (request-refund (mission-id uint))
    (let
        (
            (mission (unwrap! (map-get? missions { mission-id: mission-id }) err-not-found))
            (contribution (unwrap! (map-get? contributions { contributor: tx-sender, mission-id: mission-id }) err-not-found))
            (escrow (unwrap! (map-get? escrow-balances { mission-id: mission-id }) err-not-found))
        )
        (asserts! (is-eq (get status mission) "closed") err-mission-closed)
        (asserts! (> (get amount contribution) u0) err-insufficient-funds)
        (asserts! (>= (get balance escrow) (get amount contribution)) err-insufficient-funds)

        ;; Transfer refund from escrow
        (try! (as-contract (stx-transfer? (get amount contribution) tx-sender tx-sender)))

        ;; Clear contribution
        (map-set contributions
            { contributor: tx-sender, mission-id: mission-id }
            { amount: u0 }
        )

        ;; Update escrow balance
        (map-set escrow-balances
            { mission-id: mission-id }
            { balance: (- (get balance escrow) (get amount contribution)) }
        )

        (ok true)
    )
)

;; read only functions

;; Get mission details
(define-read-only (get-mission (mission-id uint))
    (ok (map-get? missions { mission-id: mission-id }))
)

;; Get milestone details
(define-read-only (get-milestone (milestone-id uint))
    (ok (map-get? milestones { milestone-id: milestone-id }))
)

;; Get contribution amount
(define-read-only (get-contribution (contributor principal) (mission-id uint))
    (ok (map-get? contributions { contributor: contributor, mission-id: mission-id }))
)

;; Get escrow balance for mission
(define-read-only (get-escrow-balance (mission-id uint))
    (ok (map-get? escrow-balances { mission-id: mission-id }))
)

;; Get vote for a mission
(define-read-only (get-vote (voter principal) (mission-id uint))
    (ok (map-get? votes { voter: voter, mission-id: mission-id }))
)

;; Get total missions created
(define-read-only (get-mission-count)
    (ok (var-get mission-counter))
)

;; Get total milestones created
(define-read-only (get-milestone-count)
    (ok (var-get milestone-counter))
)
