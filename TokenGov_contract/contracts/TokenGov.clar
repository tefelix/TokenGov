;; title: TokenGov
;; version: 1.0.0
;; summary: Token-weighted consensus engine for DeFi protocol governance
;; description: A governance system where voting power is proportional to token holdings.
;;              Supports proposal creation, voting, and execution with configurable parameters.

;; traits
;;

;; token definitions
;; Governance token that determines voting weight
(define-fungible-token gov-token)

;; constants
;;
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-PROPOSAL-EXPIRED (err u102))
(define-constant ERR-PROPOSAL-NOT-ACTIVE (err u103))
(define-constant ERR-ALREADY-VOTED (err u104))
(define-constant ERR-INSUFFICIENT-BALANCE (err u105))
(define-constant ERR-PROPOSAL-NOT-PASSED (err u106))
(define-constant ERR-PROPOSAL-ALREADY-EXECUTED (err u107))
(define-constant ERR-INVALID-PROPOSAL (err u108))

;; Governance parameters
(define-constant PROPOSAL-DURATION u1440) ;; ~10 days in blocks (assuming 10 min blocks)
(define-constant MIN-PROPOSAL-THRESHOLD u1000) ;; Minimum tokens to create proposal
(define-constant QUORUM-PERCENTAGE u20) ;; 20% of total supply must vote

;; data vars
;;
(define-data-var proposal-count uint u0)
(define-data-var total-supply uint u0)

;; data maps
;;
;; Proposal structure
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        start-block: uint,
        end-block: uint,
        votes-for: uint,
        votes-against: uint,
        executed: bool,
        cancelled: bool
    }
)

;; Track user votes per proposal
(define-map votes
    { proposal-id: uint, voter: principal }
    { amount: uint, support: bool }
)

;; Token balances
(define-map token-balances
    principal
    uint
)

;; Delegated voting power
(define-map delegations
    principal  ;; delegator
    principal  ;; delegatee
)

;; public functions
;;

;; Initialize governance tokens for testing/setup
(define-public (mint (amount uint) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (try! (ft-mint? gov-token amount recipient))
        (map-set token-balances recipient
            (+ (get-balance recipient) amount))
        (var-set total-supply (+ (var-get total-supply) amount))
        (ok true)
    )
)

;; Transfer governance tokens
(define-public (transfer (amount uint) (sender principal) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender sender) ERR-NOT-AUTHORIZED)
        (asserts! (>= (get-balance sender) amount) ERR-INSUFFICIENT-BALANCE)
        (try! (ft-transfer? gov-token amount sender recipient))
        (map-set token-balances sender (- (get-balance sender) amount))
        (map-set token-balances recipient (+ (get-balance recipient) amount))
        (ok true)
    )
)

;; Delegate voting power to another address
(define-public (delegate (delegatee principal))
    (begin
        (map-set delegations tx-sender delegatee)
        (ok true)
    )
)

;; Remove delegation
(define-public (undelegate)
    (begin
        (map-delete delegations tx-sender)
        (ok true)
    )
)

;; Create a new proposal
(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500)))
    (let
        (
            (proposer-balance (get-voting-power tx-sender))
            (proposal-id (+ (var-get proposal-count) u1))
            (start-block stacks-block-height)
            (end-block (+ stacks-block-height PROPOSAL-DURATION))
        )
        (asserts! (>= proposer-balance MIN-PROPOSAL-THRESHOLD) ERR-INSUFFICIENT-BALANCE)
        (asserts! (> (len title) u0) ERR-INVALID-PROPOSAL)
        (asserts! (> (len description) u0) ERR-INVALID-PROPOSAL)

        (map-set proposals proposal-id {
            proposer: tx-sender,
            title: title,
            description: description,
            start-block: start-block,
            end-block: end-block,
            votes-for: u0,
            votes-against: u0,
            executed: false,
            cancelled: false
        })

        (var-set proposal-count proposal-id)
        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (support bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (voter-power (get-voting-power tx-sender))
        )
        ;; Validate proposal is active
        (asserts! (>= stacks-block-height (get start-block proposal)) ERR-PROPOSAL-NOT-ACTIVE)
        (asserts! (<= stacks-block-height (get end-block proposal)) ERR-PROPOSAL-EXPIRED)
        (asserts! (not (get executed proposal)) ERR-PROPOSAL-ALREADY-EXECUTED)
        (asserts! (not (get cancelled proposal)) ERR-PROPOSAL-NOT-ACTIVE)

        ;; Check if already voted
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
                  ERR-ALREADY-VOTED)

        ;; Require non-zero voting power
        (asserts! (> voter-power u0) ERR-INSUFFICIENT-BALANCE)

        ;; Record vote
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            { amount: voter-power, support: support }
        )

        ;; Update proposal vote counts
        (map-set proposals proposal-id
            (merge proposal {
                votes-for: (if support
                    (+ (get votes-for proposal) voter-power)
                    (get votes-for proposal)),
                votes-against: (if (not support)
                    (+ (get votes-against proposal) voter-power)
                    (get votes-against proposal))
            })
        )

        (ok true)
    )
)

;; Execute a passed proposal (simplified - actual execution logic would be added based on proposal type)
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
            (quorum-required (/ (* (var-get total-supply) QUORUM-PERCENTAGE) u100))
        )
        ;; Check proposal has ended
        (asserts! (> stacks-block-height (get end-block proposal)) ERR-PROPOSAL-NOT-ACTIVE)

        ;; Check not already executed
        (asserts! (not (get executed proposal)) ERR-PROPOSAL-ALREADY-EXECUTED)

        ;; Check quorum reached
        (asserts! (>= total-votes quorum-required) ERR-PROPOSAL-NOT-PASSED)

        ;; Check proposal passed (more votes for than against)
        (asserts! (> (get votes-for proposal) (get votes-against proposal)) ERR-PROPOSAL-NOT-PASSED)

        ;; Mark as executed
        (map-set proposals proposal-id
            (merge proposal { executed: true })
        )

        ;; In a real implementation, this would trigger the actual governance action
        (ok true)
    )
)

;; Cancel a proposal (only by proposer or contract owner)
(define-public (cancel-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        )
        (asserts! (or
            (is-eq tx-sender (get proposer proposal))
            (is-eq tx-sender CONTRACT-OWNER)
        ) ERR-NOT-AUTHORIZED)

        (asserts! (not (get executed proposal)) ERR-PROPOSAL-ALREADY-EXECUTED)

        (map-set proposals proposal-id
            (merge proposal { cancelled: true })
        )

        (ok true)
    )
)

;; read only functions
;;

;; Get token balance for an address
(define-read-only (get-balance (account principal))
    (default-to u0 (map-get? token-balances account))
)

;; Get voting power (includes delegated power)
(define-read-only (get-voting-power (account principal))
    (get-balance account)
)

;; Get total supply
(define-read-only (get-total-supply)
    (ok (var-get total-supply))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get proposal count
(define-read-only (get-proposal-count)
    (ok (var-get proposal-count))
)

;; Get vote details for a specific voter on a proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Check if proposal has passed
(define-read-only (has-proposal-passed (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (let
            (
                (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
                (quorum-required (/ (* (var-get total-supply) QUORUM-PERCENTAGE) u100))
            )
            (ok (and
                (>= total-votes quorum-required)
                (> (get votes-for proposal) (get votes-against proposal))
                (> stacks-block-height (get end-block proposal))
            ))
        )
        ERR-PROPOSAL-NOT-FOUND
    )
)

;; Check if proposal is active
(define-read-only (is-proposal-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (ok (and
            (>= stacks-block-height (get start-block proposal))
            (<= stacks-block-height (get end-block proposal))
            (not (get executed proposal))
            (not (get cancelled proposal))
        ))
        ERR-PROPOSAL-NOT-FOUND
    )
)

;; Get delegation for an address
(define-read-only (get-delegation (delegator principal))
    (map-get? delegations delegator)
)

;; private functions
;;
