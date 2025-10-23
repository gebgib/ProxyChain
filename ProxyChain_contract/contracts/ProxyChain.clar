;; title: ProxyChain
;; version: 1.0.0
;; summary: Digital proxy infrastructure for corporate governance events
;; description: A smart contract that enables digital proxy voting for corporate governance,
;; allowing shareholders to delegate voting rights and participate in governance events.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-voted (err u103))
(define-constant err-event-closed (err u104))
(define-constant err-event-not-started (err u105))
(define-constant err-invalid-input (err u106))
(define-constant err-already-exists (err u107))
(define-constant err-insufficient-shares (err u108))
(define-constant err-proxy-exists (err u109))

;; Data Variables
(define-data-var next-event-id uint u1)
(define-data-var next-proposal-id uint u1)

;; Data Maps

;; Governance events (e.g., annual meetings, special votes)
(define-map governance-events
    uint
    {
        title: (string-ascii 100),
        description: (string-utf8 500),
        start-block: uint,
        end-block: uint,
        creator: principal,
        active: bool
    }
)

;; Proposals within governance events
(define-map proposals
    uint
    {
        event-id: uint,
        title: (string-ascii 100),
        description: (string-utf8 500),
        votes-for: uint,
        votes-against: uint,
        votes-abstain: uint,
        active: bool
    }
)

;; Shareholder registry - tracks share ownership
(define-map shareholders
    principal
    {
        shares: uint,
        registered: bool
    }
)

;; Proxy delegations - allows shareholders to delegate voting rights
(define-map proxy-delegations
    { delegator: principal, event-id: uint }
    {
        delegate: principal,
        shares-delegated: uint,
        active: bool
    }
)

;; Voting records - tracks votes cast
(define-map votes
    { voter: principal, proposal-id: uint }
    {
        vote-type: (string-ascii 10),
        shares-voted: uint,
        block-height: uint
    }
)

;; Public Functions

;; Register a shareholder with their share count
(define-public (register-shareholder (shareholder principal) (shares uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> shares u0) err-invalid-input)
        (ok (map-set shareholders
            shareholder
            {
                shares: shares,
                registered: true
            }
        ))
    )
)

;; Update shareholder shares
(define-public (update-shares (shareholder principal) (new-shares uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> new-shares u0) err-invalid-input)
        (match (map-get? shareholders shareholder)
            current-data (ok (map-set shareholders
                shareholder
                (merge current-data { shares: new-shares })
            ))
            err-not-found
        )
    )
)

;; Create a new governance event
(define-public (create-governance-event
    (title (string-ascii 100))
    (description (string-utf8 500))
    (start-block uint)
    (end-block uint))
    (let
        (
            (event-id (var-get next-event-id))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> end-block start-block) err-invalid-input)
        (map-set governance-events
            event-id
            {
                title: title,
                description: description,
                start-block: start-block,
                end-block: end-block,
                creator: tx-sender,
                active: true
            }
        )
        (var-set next-event-id (+ event-id u1))
        (ok event-id)
    )
)

;; Close a governance event
(define-public (close-governance-event (event-id uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (match (map-get? governance-events event-id)
            event-data (ok (map-set governance-events
                event-id
                (merge event-data { active: false })
            ))
            err-not-found
        )
    )
)

;; Create a proposal for a governance event
(define-public (create-proposal
    (event-id uint)
    (title (string-ascii 100))
    (description (string-utf8 500)))
    (let
        (
            (proposal-id (var-get next-proposal-id))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-some (map-get? governance-events event-id)) err-not-found)
        (map-set proposals
            proposal-id
            {
                event-id: event-id,
                title: title,
                description: description,
                votes-for: u0,
                votes-against: u0,
                votes-abstain: u0,
                active: true
            }
        )
        (var-set next-proposal-id (+ proposal-id u1))
        (ok proposal-id)
    )
)

;; Delegate voting rights to another principal
(define-public (delegate-proxy (event-id uint) (delegate principal) (shares-to-delegate uint))
    (let
        (
            (shareholder-data (unwrap! (map-get? shareholders tx-sender) err-not-found))
            (event-data (unwrap! (map-get? governance-events event-id) err-not-found))
        )
        (asserts! (get registered shareholder-data) err-unauthorized)
        (asserts! (<= shares-to-delegate (get shares shareholder-data)) err-insufficient-shares)
        (asserts! (> shares-to-delegate u0) err-invalid-input)
        (asserts! (get active event-data) err-event-closed)
        (asserts! (is-none (map-get? proxy-delegations { delegator: tx-sender, event-id: event-id })) err-proxy-exists)
        (ok (map-set proxy-delegations
            { delegator: tx-sender, event-id: event-id }
            {
                delegate: delegate,
                shares-delegated: shares-to-delegate,
                active: true
            }
        ))
    )
)

;; Revoke proxy delegation
(define-public (revoke-proxy (event-id uint))
    (let
        (
            (delegation (unwrap! (map-get? proxy-delegations { delegator: tx-sender, event-id: event-id }) err-not-found))
        )
        (ok (map-set proxy-delegations
            { delegator: tx-sender, event-id: event-id }
            (merge delegation { active: false })
        ))
    )
)

;; Cast a vote on a proposal
(define-public (cast-vote (proposal-id uint) (vote-type (string-ascii 10)))
    (let
        (
            (proposal-data (unwrap! (map-get? proposals proposal-id) err-not-found))
            (event-data (unwrap! (map-get? governance-events (get event-id proposal-data)) err-not-found))
            (shareholder-data (unwrap! (map-get? shareholders tx-sender) err-not-found))
            (shares-to-vote (get shares shareholder-data))
        )
        (asserts! (get registered shareholder-data) err-unauthorized)
        (asserts! (get active event-data) err-event-closed)
        (asserts! (get active proposal-data) err-event-closed)
        (asserts! (>= stacks-block-height (get start-block event-data)) err-event-not-started)
        (asserts! (<= stacks-block-height (get end-block event-data)) err-event-closed)
        (asserts! (is-none (map-get? votes { voter: tx-sender, proposal-id: proposal-id })) err-already-voted)

        ;; Record the vote
        (map-set votes
            { voter: tx-sender, proposal-id: proposal-id }
            {
                vote-type: vote-type,
                shares-voted: shares-to-vote,
                block-height: stacks-block-height
            }
        )

        ;; Update proposal vote counts
        (map-set proposals
            proposal-id
            (if (is-eq vote-type "for")
                (merge proposal-data { votes-for: (+ (get votes-for proposal-data) shares-to-vote) })
                (if (is-eq vote-type "against")
                    (merge proposal-data { votes-against: (+ (get votes-against proposal-data) shares-to-vote) })
                    (merge proposal-data { votes-abstain: (+ (get votes-abstain proposal-data) shares-to-vote) })
                )
            )
        )
        (ok true)
    )
)

;; Cast a vote as a proxy (delegate voting on behalf of delegator)
(define-public (cast-proxy-vote (proposal-id uint) (vote-type (string-ascii 10)) (delegator principal))
    (let
        (
            (proposal-data (unwrap! (map-get? proposals proposal-id) err-not-found))
            (event-id (get event-id proposal-data))
            (event-data (unwrap! (map-get? governance-events event-id) err-not-found))
            (delegation (unwrap! (map-get? proxy-delegations { delegator: delegator, event-id: event-id }) err-not-found))
            (shares-to-vote (get shares-delegated delegation))
        )
        (asserts! (is-eq tx-sender (get delegate delegation)) err-unauthorized)
        (asserts! (get active delegation) err-unauthorized)
        (asserts! (get active event-data) err-event-closed)
        (asserts! (get active proposal-data) err-event-closed)
        (asserts! (>= stacks-block-height (get start-block event-data)) err-event-not-started)
        (asserts! (<= stacks-block-height (get end-block event-data)) err-event-closed)
        (asserts! (is-none (map-get? votes { voter: delegator, proposal-id: proposal-id })) err-already-voted)

        ;; Record the vote (recorded under delegator's name)
        (map-set votes
            { voter: delegator, proposal-id: proposal-id }
            {
                vote-type: vote-type,
                shares-voted: shares-to-vote,
                block-height: stacks-block-height
            }
        )

        ;; Update proposal vote counts
        (map-set proposals
            proposal-id
            (if (is-eq vote-type "for")
                (merge proposal-data { votes-for: (+ (get votes-for proposal-data) shares-to-vote) })
                (if (is-eq vote-type "against")
                    (merge proposal-data { votes-against: (+ (get votes-against proposal-data) shares-to-vote) })
                    (merge proposal-data { votes-abstain: (+ (get votes-abstain proposal-data) shares-to-vote) })
                )
            )
        )
        (ok true)
    )
)

;; Read-Only Functions

;; Get shareholder information
(define-read-only (get-shareholder (shareholder principal))
    (ok (map-get? shareholders shareholder))
)

;; Get governance event details
(define-read-only (get-governance-event (event-id uint))
    (ok (map-get? governance-events event-id))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? proposals proposal-id))
)

;; Get proxy delegation
(define-read-only (get-proxy-delegation (delegator principal) (event-id uint))
    (ok (map-get? proxy-delegations { delegator: delegator, event-id: event-id }))
)

;; Get vote record
(define-read-only (get-vote (voter principal) (proposal-id uint))
    (ok (map-get? votes { voter: voter, proposal-id: proposal-id }))
)

;; Get proposal results
(define-read-only (get-proposal-results (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal-data (ok {
            votes-for: (get votes-for proposal-data),
            votes-against: (get votes-against proposal-data),
            votes-abstain: (get votes-abstain proposal-data),
            total-votes: (+ (+ (get votes-for proposal-data) (get votes-against proposal-data)) (get votes-abstain proposal-data))
        })
        err-not-found
    )
)

;; Check if event is currently active and open for voting
(define-read-only (is-event-open (event-id uint))
    (match (map-get? governance-events event-id)
        event-data (ok (and
            (get active event-data)
            (>= stacks-block-height (get start-block event-data))
            (<= stacks-block-height (get end-block event-data))
        ))
        err-not-found
    )
)

;; Get next event ID
(define-read-only (get-next-event-id)
    (ok (var-get next-event-id))
)

;; Get next proposal ID
(define-read-only (get-next-proposal-id)
    (ok (var-get next-proposal-id))
)
