;; title: HolderDAO
;; version: 1.0.0
;; summary: Permissioned voting rights management for equity holders
;; description: This contract manages equity holders and their voting rights,
;;              allowing for proposal creation, voting, and execution with proper permissions.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-holder (err u101))
(define-constant err-already-holder (err u102))
(define-constant err-proposal-not-found (err u103))
(define-constant err-voting-closed (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-insufficient-votes (err u106))
(define-constant err-proposal-not-passed (err u107))
(define-constant err-proposal-executed (err u108))
(define-constant err-invalid-shares (err u109))

;; data vars
;;
(define-data-var proposal-count uint u0)
(define-data-var total-shares uint u0)
(define-data-var voting-period uint u1440) ;; ~10 days in Bitcoin blocks (144 blocks/day)

;; data maps
;;
;; Map to track equity holders and their share amounts
(define-map equity-holders principal uint)

;; Map to track voting power (shares held by each holder)
(define-map voting-power principal uint)

;; Proposal structure
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        votes-for: uint,
        votes-against: uint,
        start-block: uint,
        end-block: uint,
        executed: bool,
        passed: bool
    }
)

;; Track who voted on which proposal
(define-map votes
    {proposal-id: uint, voter: principal}
    {vote: bool, shares: uint}
)

;; public functions
;;

;; Add a new equity holder (only contract owner)
(define-public (add-holder (holder principal) (shares uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> shares u0) err-invalid-shares)
        (asserts! (is-none (map-get? equity-holders holder)) err-already-holder)

        (map-set equity-holders holder shares)
        (map-set voting-power holder shares)
        (var-set total-shares (+ (var-get total-shares) shares))
        (ok true)
    )
)

;; Update holder's shares (only contract owner)
(define-public (update-holder-shares (holder principal) (new-shares uint))
    (let
        (
            (current-shares (default-to u0 (map-get? equity-holders holder)))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> new-shares u0) err-invalid-shares)
        (asserts! (is-some (map-get? equity-holders holder)) err-not-holder)

        ;; Update total shares
        (var-set total-shares (+ (- (var-get total-shares) current-shares) new-shares))

        ;; Update holder's shares
        (map-set equity-holders holder new-shares)
        (map-set voting-power holder new-shares)
        (ok true)
    )
)

;; Remove an equity holder (only contract owner)
(define-public (remove-holder (holder principal))
    (let
        (
            (holder-shares (default-to u0 (map-get? equity-holders holder)))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-some (map-get? equity-holders holder)) err-not-holder)

        ;; Update total shares
        (var-set total-shares (- (var-get total-shares) holder-shares))

        ;; Remove holder
        (map-delete equity-holders holder)
        (map-delete voting-power holder)
        (ok true)
    )
)

;; Create a new proposal (only equity holders)
(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500)))
    (let
        (
            (proposal-id (+ (var-get proposal-count) u1))
            (start-block stacks-block-height)
            (end-block (+ stacks-block-height (var-get voting-period)))
        )
        (asserts! (is-some (map-get? equity-holders tx-sender)) err-not-holder)

        (map-set proposals proposal-id
            {
                proposer: tx-sender,
                title: title,
                description: description,
                votes-for: u0,
                votes-against: u0,
                start-block: start-block,
                end-block: end-block,
                executed: false,
                passed: false
            }
        )

        (var-set proposal-count proposal-id)
        (ok proposal-id)
    )
)

;; Vote on a proposal (only equity holders)
(define-public (vote (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (voter-shares (unwrap! (map-get? voting-power tx-sender) err-not-holder))
            (vote-key {proposal-id: proposal-id, voter: tx-sender})
        )
        ;; Check if voting is still open
        (asserts! (<= stacks-block-height (get end-block proposal)) err-voting-closed)

        ;; Check if user hasn't voted yet
        (asserts! (is-none (map-get? votes vote-key)) err-already-voted)

        ;; Record the vote
        (map-set votes vote-key {vote: vote-for, shares: voter-shares})

        ;; Update proposal vote counts
        (if vote-for
            (map-set proposals proposal-id
                (merge proposal {votes-for: (+ (get votes-for proposal) voter-shares)})
            )
            (map-set proposals proposal-id
                (merge proposal {votes-against: (+ (get votes-against proposal) voter-shares)})
            )
        )

        (ok true)
    )
)

;; Finalize a proposal after voting period ends
(define-public (finalize-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
            (majority-threshold (/ (var-get total-shares) u2))
        )
        ;; Check if voting period has ended
        (asserts! (> stacks-block-height (get end-block proposal)) err-voting-closed)

        ;; Check if not already executed
        (asserts! (not (get executed proposal)) err-proposal-executed)

        ;; Determine if proposal passed (simple majority of votes cast, and quorum met)
        (let
            (
                (passed (and
                    (> (get votes-for proposal) (get votes-against proposal))
                    (> total-votes majority-threshold)
                ))
            )
            (map-set proposals proposal-id
                (merge proposal {passed: passed, executed: true})
            )
            (ok passed)
        )
    )
)

;; Update voting period (only contract owner)
(define-public (set-voting-period (new-period uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set voting-period new-period)
        (ok true)
    )
)

;; read only functions
;;

;; Get holder's shares
(define-read-only (get-holder-shares (holder principal))
    (ok (default-to u0 (map-get? equity-holders holder)))
)

;; Get holder's voting power
(define-read-only (get-voting-power (holder principal))
    (ok (default-to u0 (map-get? voting-power holder)))
)

;; Check if address is a holder
(define-read-only (is-holder (address principal))
    (is-some (map-get? equity-holders address))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? proposals proposal-id))
)

;; Get vote details for a specific voter on a proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (ok (map-get? votes {proposal-id: proposal-id, voter: voter}))
)

;; Get total number of proposals
(define-read-only (get-proposal-count)
    (ok (var-get proposal-count))
)

;; Get total shares in circulation
(define-read-only (get-total-shares)
    (ok (var-get total-shares))
)

;; Get current voting period
(define-read-only (get-voting-period)
    (ok (var-get voting-period))
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (ok contract-owner)
)

;; private functions
;;
