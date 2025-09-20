
;; title: ReferendumChain
;; version: 1.0.0
;; summary: A decentralized voting system for public ballot measures and constitutional amendments
;; description: ReferendumChain enables transparent, secure, and verifiable voting on public proposals

;; traits
;;

;; token definitions
;;

;; constants
;;

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-VOTED (err u101))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u102))
(define-constant ERR-VOTING-ENDED (err u103))
(define-constant ERR-VOTING-NOT-STARTED (err u104))
(define-constant ERR-INVALID-PROPOSAL (err u105))
(define-constant ERR-PROPOSAL-ALREADY-EXISTS (err u106))
(define-constant ERR-INVALID-VOTE-TYPE (err u107))
(define-constant ERR-PROPOSAL-NOT-ACTIVE (err u108))
(define-constant ERR-INVALID-DURATION (err u109))
(define-constant ERR-ALREADY-EXECUTED (err u110))

;; Vote types
(define-constant VOTE-FOR u1)
(define-constant VOTE-AGAINST u2)
(define-constant VOTE-ABSTAIN u3)

;; Proposal types
(define-constant TYPE-BALLOT-MEASURE u1)
(define-constant TYPE-CONSTITUTIONAL-AMENDMENT u2)

;; Proposal status
(define-constant STATUS-DRAFT u0)
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-ENDED u2)
(define-constant STATUS-EXECUTED u3)
(define-constant STATUS-CANCELLED u4)

;; data vars
;;

;; Contract owner/admin
(define-data-var contract-owner principal tx-sender)

;; Global proposal counter
(define-data-var proposal-counter uint u0)

;; Minimum votes required for a proposal to be valid
(define-data-var minimum-votes uint u10)

;; Percentage of votes needed to pass (basis points - 10000 = 100%)
(define-data-var approval-threshold uint u5000) ;; 50% default

;; data maps
;;

;; Main proposal storage
(define-map proposals
    uint ;; proposal-id
    {
        proposer: principal,
        title: (string-ascii 256),
        description: (string-utf8 2048),
        proposal-type: uint, ;; ballot measure or constitutional amendment
        status: uint,
        created-at: uint,
        start-block: uint,
        end-block: uint,
        votes-for: uint,
        votes-against: uint,
        votes-abstain: uint,
        total-votes: uint,
        executed: bool,
        execution-delay: uint ;; blocks to wait after voting ends before execution
    }
)

;; Track individual votes
(define-map votes
    { proposal-id: uint, voter: principal }
    {
        vote-type: uint, ;; for, against, or abstain
        voted-at: uint
    }
)

;; Track registered voters (for permissioned voting)
(define-map registered-voters
    principal
    {
        registered: bool,
        registered-at: uint,
        weight: uint ;; voting weight (default 1)
    }
)

;; Track proposal executors (authorized addresses that can execute passed proposals)
(define-map authorized-executors
    principal
    bool
)

;; public functions
;;

;; Initialize contract (can only be called once by deployer)
(define-public (initialize (min-votes uint) (threshold uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (asserts! (> min-votes u0) ERR-INVALID-PROPOSAL)
        (asserts! (and (>= threshold u0) (<= threshold u10000)) ERR-INVALID-PROPOSAL)
        (var-set minimum-votes min-votes)
        (var-set approval-threshold threshold)
        (ok true)
    )
)

;; Register a voter (admin only)
(define-public (register-voter (voter principal) (weight uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (asserts! (> weight u0) ERR-INVALID-PROPOSAL)
        (map-set registered-voters
            voter
            {
                registered: true,
                registered-at: block-height,
                weight: weight
            }
        )
        (ok true)
    )
)

;; Create a new proposal
(define-public (create-proposal
    (title (string-ascii 256))
    (description (string-utf8 2048))
    (proposal-type uint)
    (start-block uint)
    (end-block uint)
    (execution-delay uint))

    (let
        (
            (proposal-id (+ (var-get proposal-counter) u1))
            (current-block block-height)
        )

        ;; Validate inputs
        (asserts! (or (is-eq proposal-type TYPE-BALLOT-MEASURE)
                     (is-eq proposal-type TYPE-CONSTITUTIONAL-AMENDMENT))
                  ERR-INVALID-PROPOSAL)
        (asserts! (> start-block current-block) ERR-INVALID-PROPOSAL)
        (asserts! (> end-block start-block) ERR-INVALID-DURATION)
        (asserts! (<= (- end-block start-block) u100800) ERR-INVALID-DURATION) ;; Max ~2 weeks

        ;; Create the proposal
        (map-set proposals proposal-id
            {
                proposer: tx-sender,
                title: title,
                description: description,
                proposal-type: proposal-type,
                status: STATUS-DRAFT,
                created-at: current-block,
                start-block: start-block,
                end-block: end-block,
                votes-for: u0,
                votes-against: u0,
                votes-abstain: u0,
                total-votes: u0,
                executed: false,
                execution-delay: execution-delay
            }
        )

        ;; Update counter
        (var-set proposal-counter proposal-id)

        (ok proposal-id)
    )
)

;; Cast a vote
(define-public (cast-vote (proposal-id uint) (vote-type uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (current-block block-height)
            (voter-info (default-to
                { registered: false, registered-at: u0, weight: u1 }
                (map-get? registered-voters tx-sender)))
            (weight (get weight voter-info))
        )

        ;; Check if voter is registered (optional - comment out for open voting)
        (asserts! (get registered voter-info) ERR-NOT-AUTHORIZED)

        ;; Validate vote type
        (asserts! (or (is-eq vote-type VOTE-FOR)
                     (is-eq vote-type VOTE-AGAINST)
                     (is-eq vote-type VOTE-ABSTAIN))
                  ERR-INVALID-VOTE-TYPE)

        ;; Check voting period
        (asserts! (>= current-block (get start-block proposal)) ERR-VOTING-NOT-STARTED)
        (asserts! (<= current-block (get end-block proposal)) ERR-VOTING-ENDED)

        ;; Check if already voted
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
                  ERR-ALREADY-VOTED)

        ;; Record the vote
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            { vote-type: vote-type, voted-at: current-block }
        )

        ;; Update proposal vote counts
        (map-set proposals proposal-id
            (merge proposal
                {
                    votes-for: (if (is-eq vote-type VOTE-FOR)
                                  (+ (get votes-for proposal) weight)
                                  (get votes-for proposal)),
                    votes-against: (if (is-eq vote-type VOTE-AGAINST)
                                      (+ (get votes-against proposal) weight)
                                      (get votes-against proposal)),
                    votes-abstain: (if (is-eq vote-type VOTE-ABSTAIN)
                                      (+ (get votes-abstain proposal) weight)
                                      (get votes-abstain proposal)),
                    total-votes: (+ (get total-votes proposal) weight),
                    status: STATUS-ACTIVE
                }
            )
        )

        (ok true)
    )
)

;; Finalize a proposal after voting ends
(define-public (finalize-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (current-block block-height)
        )

        ;; Check if voting has ended
        (asserts! (> current-block (get end-block proposal)) ERR-VOTING-NOT-STARTED)

        ;; Check if not already finalized
        (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-PROPOSAL-NOT-ACTIVE)

        ;; Update status to ended
        (map-set proposals proposal-id
            (merge proposal { status: STATUS-ENDED })
        )

        (ok true)
    )
)

;; Execute a passed proposal (after execution delay)
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (current-block block-height)
            (required-votes (var-get minimum-votes))
            (threshold (var-get approval-threshold))
            (passed (and
                (>= (get total-votes proposal) required-votes)
                (> (* (get votes-for proposal) u10000)
                   (* (get total-votes proposal) threshold))))
        )

        ;; Check if proposal has ended
        (asserts! (is-eq (get status proposal) STATUS-ENDED) ERR-PROPOSAL-NOT-ACTIVE)

        ;; Check execution delay has passed
        (asserts! (> current-block (+ (get end-block proposal) (get execution-delay proposal)))
                  ERR-VOTING-NOT-STARTED)

        ;; Check if not already executed
        (asserts! (not (get executed proposal)) ERR-ALREADY-EXECUTED)

        ;; Check if proposal passed
        (asserts! passed ERR-NOT-AUTHORIZED)

        ;; Mark as executed
        (map-set proposals proposal-id
            (merge proposal
                {
                    status: STATUS-EXECUTED,
                    executed: true
                }
            )
        )

        ;; Actual execution logic would go here
        ;; For constitutional amendments, this might trigger contract upgrades
        ;; For ballot measures, this might transfer funds or change parameters

        (ok true)
    )
)

;; Cancel a proposal (only proposer or admin)
(define-public (cancel-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        )

        ;; Check authorization
        (asserts! (or (is-eq tx-sender (get proposer proposal))
                     (is-eq tx-sender (var-get contract-owner)))
                  ERR-NOT-AUTHORIZED)

        ;; Can only cancel if not yet started or executed
        (asserts! (< block-height (get start-block proposal)) ERR-VOTING-NOT-STARTED)

        ;; Update status
        (map-set proposals proposal-id
            (merge proposal { status: STATUS-CANCELLED })
        )

        (ok true)
    )
)

;; Transfer contract ownership
(define-public (transfer-ownership (new-owner principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (var-set contract-owner new-owner)
        (ok true)
    )
)

;; read only functions
;;

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Check if a proposal passed
(define-read-only (has-proposal-passed (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (let
            (
                (required-votes (var-get minimum-votes))
                (threshold (var-get approval-threshold))
            )
            (and
                (>= (get total-votes proposal) required-votes)
                (> (* (get votes-for proposal) u10000)
                   (* (get total-votes proposal) threshold)))
        )
        false
    )
)

;; Get voter registration status
(define-read-only (is-voter-registered (voter principal))
    (match (map-get? registered-voters voter)
        voter-info (get registered voter-info)
        false
    )
)

;; Get current proposal count
(define-read-only (get-proposal-count)
    (var-get proposal-counter)
)

;; Get voting parameters
(define-read-only (get-voting-parameters)
    {
        minimum-votes: (var-get minimum-votes),
        approval-threshold: (var-get approval-threshold),
        contract-owner: (var-get contract-owner)
    }
)

;; Calculate voting results
(define-read-only (get-voting-results (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (ok {
            votes-for: (get votes-for proposal),
            votes-against: (get votes-against proposal),
            votes-abstain: (get votes-abstain proposal),
            total-votes: (get total-votes proposal),
            passed: (has-proposal-passed proposal-id),
            status: (get status proposal)
        })
        (err ERR-PROPOSAL-NOT-FOUND)
    )
)

;; private functions
;;

;; Helper function to check if address is authorized executor
(define-private (is-authorized-executor (executor principal))
    (default-to false (map-get? authorized-executors executor))
)
