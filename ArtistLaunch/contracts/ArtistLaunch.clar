;; ArtistLaunch: Decentralized Funding Platform for Artists
;; A smart contract for musicians and artists to launch funding campaigns
;; for album production, tours, and exhibitions on the Stacks blockchain

;; Data structures
(define-map campaigns
  { campaign-id: uint }
  {
    artist: principal,
    title: (string-utf8 256),
    description: (string-utf8 1024),
    goal-amount: uint,
    raised-amount: uint,
    campaign-type: (string-utf8 50),
    start-block: uint,
    end-block: uint,
    is-active: bool,
    creator: principal
  }
)

(define-map contributions
  { campaign-id: uint, contributor: principal }
  { amount: uint }
)

(define-map campaign-contributors
  { campaign-id: uint, index: uint }
  { contributor: principal }
)

(define-map contributor-count
  { campaign-id: uint }
  { count: uint }
)

;; Counter for campaign IDs
(define-data-var campaign-counter uint u0)

;; Platform fee (in basis points: 250 = 2.5%)
(define-data-var platform-fee uint u250)

;; Contract owner
(define-data-var contract-owner principal tx-sender)

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u1))
(define-constant ERR-CAMPAIGN-NOT-FOUND (err u2))
(define-constant ERR-CAMPAIGN-INACTIVE (err u3))
(define-constant ERR-CAMPAIGN-ENDED (err u4))
(define-constant ERR-INVALID-AMOUNT (err u5))
(define-constant ERR-GOAL-NOT-MET (err u6))
(define-constant ERR-CAMPAIGN-ACTIVE (err u8))
(define-constant ERR-INVALID-DURATION (err u9))

;; Create a new funding campaign
(define-public (create-campaign
  (title (string-utf8 256))
  (description (string-utf8 1024))
  (goal-amount uint)
  (campaign-type (string-utf8 50))
  (duration-blocks uint)
)
      (let
    (
      (campaign-id (var-get campaign-counter))
      (start-block burn-block-height)
      (end-block (+ burn-block-height duration-blocks))
    )
    (asserts! (> goal-amount u0) ERR-INVALID-AMOUNT)
    (asserts! (> duration-blocks u0) ERR-INVALID-DURATION)
    
    (map-set campaigns
      { campaign-id: campaign-id }
      {
        artist: tx-sender,
        title: title,
        description: description,
        goal-amount: goal-amount,
        raised-amount: u0,
        campaign-type: campaign-type,
        start-block: start-block,
        end-block: end-block,
        is-active: true,
        creator: tx-sender
      }
    )
    
    (map-set contributor-count
      { campaign-id: campaign-id }
      { count: u0 }
    )
    
    (var-set campaign-counter (+ campaign-id u1))
    (ok campaign-id)
  )
)

;; Contribute to a campaign
(define-public (contribute (campaign-id uint) (amount uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) ERR-CAMPAIGN-NOT-FOUND))
      (existing-contribution (map-get? contributions { campaign-id: campaign-id, contributor: tx-sender }))
      (old-amount (if (is-some existing-contribution) (get amount (unwrap! existing-contribution ERR-INVALID-AMOUNT)) u0))
      (is-first-time (is-none existing-contribution))
      (count-opt (map-get? contributor-count { campaign-id: campaign-id }))
      (old-count (if (is-some count-opt) (get count (unwrap! count-opt ERR-INVALID-AMOUNT)) u0))
    )
    (asserts! (get is-active campaign) ERR-CAMPAIGN-INACTIVE)
    (asserts! (< burn-block-height (get end-block campaign)) ERR-CAMPAIGN-ENDED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    
    ;; Transfer STX from contributor to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update or create contribution
    (map-set contributions
      { campaign-id: campaign-id, contributor: tx-sender }
      { amount: (+ old-amount amount) }
    )
    
    ;; Add contributor if first time
    (if is-first-time
      (begin
        (map-set campaign-contributors
          { campaign-id: campaign-id, index: old-count }
          { contributor: tx-sender }
        )
        (map-set contributor-count
          { campaign-id: campaign-id }
          { count: (+ old-count u1) }
        )
      )
      true
    )
    
    ;; Update raised amount
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { raised-amount: (+ (get raised-amount campaign) amount) })
    )
    
    (ok amount)
  )
)

;; Claim funds after campaign ends (only if goal is met)
(define-public (claim-funds (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) ERR-CAMPAIGN-NOT-FOUND))
      (fee-amount (/ (* (get raised-amount campaign) (var-get platform-fee)) u10000))
      (artist-amount (- (get raised-amount campaign) fee-amount))
    )
    (asserts! (is-eq (get creator campaign) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (>= burn-block-height (get end-block campaign)) ERR-CAMPAIGN-ACTIVE)
    (asserts! (>= (get raised-amount campaign) (get goal-amount campaign)) ERR-GOAL-NOT-MET)
    
    ;; Deactivate campaign
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { is-active: false })
    )
    
    ;; Transfer funds to artist
    (try! (as-contract (stx-transfer? artist-amount (as-contract tx-sender) tx-sender)))
    
    ;; Transfer fee to contract owner
    (try! (as-contract (stx-transfer? fee-amount (as-contract tx-sender) (var-get contract-owner))))
    
    (ok { artist-amount: artist-amount, fee-amount: fee-amount })
  )
)

;; Refund contributors if goal is not met
(define-public (refund (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) ERR-CAMPAIGN-NOT-FOUND))
      (contribution (unwrap! (map-get? contributions { campaign-id: campaign-id, contributor: tx-sender }) ERR-INVALID-AMOUNT))
    )
    (asserts! (>= burn-block-height (get end-block campaign)) ERR-CAMPAIGN-ACTIVE)
    (asserts! (< (get raised-amount campaign) (get goal-amount campaign)) ERR-GOAL-NOT-MET)
    
    ;; Transfer funds back to contributor
    (try! (as-contract (stx-transfer? (get amount contribution) (as-contract tx-sender) tx-sender)))
    
    ;; Remove contribution record
    (map-delete contributions { campaign-id: campaign-id, contributor: tx-sender })
    
    (ok (get amount contribution))
  )
)

;; Get campaign details
(define-read-only (get-campaign (campaign-id uint))
  (map-get? campaigns { campaign-id: campaign-id })
)

;; Get contributor's contribution amount
(define-read-only (get-contribution (campaign-id uint) (contributor principal))
  (map-get? contributions { campaign-id: campaign-id, contributor: contributor })
)

;; Get total number of campaigns
(define-read-only (get-total-campaigns)
  (var-get campaign-counter)
)

;; Update platform fee (only contract owner)
(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (<= new-fee u1000) ERR-INVALID-AMOUNT)
    (var-set platform-fee new-fee)
    (ok new-fee)
  )
)

;; Transfer contract ownership
(define-public (transfer-ownership (new-owner principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (var-set contract-owner new-owner)
    (ok new-owner)
  )
)

;; Get platform fee
(define-read-only (get-platform-fee)
  (var-get platform-fee)
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (var-get contract-owner)
)