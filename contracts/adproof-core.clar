;; AdProof - Blockchain Ad Campaign Transparency Smart Contract
;; This contract enables transparent tracking of advertising impressions on the blockchain

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-campaign-inactive (err u104))
(define-constant err-campaign-complete (err u105))
(define-constant err-invalid-amount (err u106))
(define-constant err-invalid-parameters (err u107))
(define-constant err-campaign-paused (err u108))
(define-constant err-already-active (err u109))
(define-constant err-no-balance (err u110))
(define-constant err-transfer-failed (err u111))
(define-constant err-impression-limit-reached (err u112))
(define-constant err-budget-exceeded (err u113))

;; Data Variables
(define-data-var campaign-nonce uint u0)
(define-data-var impression-nonce uint u0)
(define-data-var total-campaigns-created uint u0)
(define-data-var total-impressions-recorded uint u0)
(define-data-var total-volume-processed uint u0)

;; Data Maps

;; Campaign storage with comprehensive tracking
(define-map campaigns
  { campaign-id: uint }
  {
    advertiser: principal,
    budget: uint,
    spent: uint,
    price-per-impression: uint,
    target-impressions: uint,
    current-impressions: uint,
    is-active: bool,
    is-paused: bool,
    is-complete: bool,
    created-at: uint,
    completed-at: (optional uint),
    campaign-name: (string-ascii 100),
    campaign-hash: (buff 32)
  }
)

;; Impression records with verification data
(define-map impressions
  { impression-id: uint }
  {
    campaign-id: uint,
    publisher: principal,
    verification-hash: (buff 32),
    timestamp: uint,
    paid: bool,
    payment-amount: uint,
    metadata: (string-ascii 256)
  }
)

;; Publisher earnings tracking
(define-map publisher-balances
  { publisher: principal }
  {
    total-earned: uint,
    total-claimed: uint,
    available-balance: uint,
    impression-count: uint,
    last-claim: (optional uint)
  }
)

;; Campaign impressions index for lookups
(define-map campaign-impressions-list
  { campaign-id: uint, index: uint }
  { impression-id: uint }
)

;; Publisher campaign participation tracking
(define-map publisher-campaign-stats
  { publisher: principal, campaign-id: uint }
  {
    impressions-delivered: uint,
    total-earned: uint
  }
)

;; Private Functions

;; Validate campaign parameters
(define-private (validate-campaign-params (budget uint) (price uint) (target uint))
  (and
    (> budget u0)
    (> price u0)
    (> target u0)
    (>= budget (* price target))
  )
)

;; Calculate remaining budget for campaign
(define-private (get-remaining-budget (campaign-id uint))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign (- (get budget campaign) (get spent campaign))
    u0
  )
)

;; Update publisher balance after impression payment
(define-private (update-publisher-balance (publisher principal) (amount uint))
  (let
    (
      (current-balance (default-to
        { total-earned: u0, total-claimed: u0, available-balance: u0, impression-count: u0, last-claim: none }
        (map-get? publisher-balances { publisher: publisher })
      ))
    )
    (map-set publisher-balances
      { publisher: publisher }
      {
        total-earned: (+ (get total-earned current-balance) amount),
        total-claimed: (get total-claimed current-balance),
        available-balance: (+ (get available-balance current-balance) amount),
        impression-count: (+ (get impression-count current-balance) u1),
        last-claim: (get last-claim current-balance)
      }
    )
  )
)

;; Public Functions

;; Create new advertising campaign
(define-public (create-campaign 
  (budget uint)
  (price-per-impression uint)
  (target-impressions uint)
  (campaign-name (string-ascii 100))
  (campaign-hash (buff 32))
)
  (let
    (
      (campaign-id (var-get campaign-nonce))
    )
    (asserts! (validate-campaign-params budget price-per-impression target-impressions) err-invalid-parameters)
    (try! (stx-transfer? budget tx-sender (as-contract tx-sender)))
    (map-set campaigns
      { campaign-id: campaign-id }
      {
        advertiser: tx-sender,
        budget: budget,
        spent: u0,
        price-per-impression: price-per-impression,
        target-impressions: target-impressions,
        current-impressions: u0,
        is-active: true,
        is-paused: false,
        is-complete: false,
        created-at: stacks-block-height,
        completed-at: none,
        campaign-name: campaign-name,
        campaign-hash: campaign-hash
      }
    )
    (var-set campaign-nonce (+ campaign-id u1))
    (var-set total-campaigns-created (+ (var-get total-campaigns-created) u1))
    (var-set total-volume-processed (+ (var-get total-volume-processed) budget))
    (ok campaign-id)
  )
)

;; Submit verified ad impression
(define-public (submit-impression
  (campaign-id uint)
  (verification-hash (buff 32))
  (metadata (string-ascii 256))
)
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (impression-id (var-get impression-nonce))
      (price (get price-per-impression campaign))
      (publisher tx-sender)
    )
    (asserts! (get is-active campaign) err-campaign-inactive)
    (asserts! (not (get is-paused campaign)) err-campaign-paused)
    (asserts! (not (get is-complete campaign)) err-campaign-complete)
    (asserts! (< (get current-impressions campaign) (get target-impressions campaign)) err-impression-limit-reached)
    (asserts! (>= (get-remaining-budget campaign-id) price) err-budget-exceeded)
    
    ;; Record impression
    (map-set impressions
      { impression-id: impression-id }
      {
        campaign-id: campaign-id,
        publisher: publisher,
        verification-hash: verification-hash,
        timestamp: stacks-block-height,
        paid: true,
        payment-amount: price,
        metadata: metadata
      }
    )
    
    ;; Update campaign stats
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign {
        spent: (+ (get spent campaign) price),
        current-impressions: (+ (get current-impressions campaign) u1)
      })
    )
    
    ;; Index impression for campaign
    (map-set campaign-impressions-list
      { campaign-id: campaign-id, index: (get current-impressions campaign) }
      { impression-id: impression-id }
    )
    
    ;; Update publisher stats
    (update-publisher-balance publisher price)
    
    (let
      (
        (pub-stats (default-to
          { impressions-delivered: u0, total-earned: u0 }
          (map-get? publisher-campaign-stats { publisher: publisher, campaign-id: campaign-id })
        ))
      )
      (map-set publisher-campaign-stats
        { publisher: publisher, campaign-id: campaign-id }
        {
          impressions-delivered: (+ (get impressions-delivered pub-stats) u1),
          total-earned: (+ (get total-earned pub-stats) price)
        }
      )
    )
    
    (var-set impression-nonce (+ impression-id u1))
    (var-set total-impressions-recorded (+ (var-get total-impressions-recorded) u1))
    (ok impression-id)
  )
)

;; Complete campaign and return unused funds
(define-public (complete-campaign (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (remaining-budget (get-remaining-budget campaign-id))
    )
    (asserts! (is-eq tx-sender (get advertiser campaign)) err-unauthorized)
    (asserts! (not (get is-complete campaign)) err-campaign-complete)
    
    ;; Return unused budget if any
    (if (> remaining-budget u0)
      (try! (as-contract (stx-transfer? remaining-budget tx-sender (get advertiser campaign))))
      true
    )
    
    ;; Mark campaign complete
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign {
        is-active: false,
        is-complete: true,
        completed-at: (some stacks-block-height)
      })
    )
    (ok true)
  )
)

;; Claim publisher earnings
(define-public (claim-publisher-earnings)
  (let
    (
      (publisher tx-sender)
      (balance (unwrap! (map-get? publisher-balances { publisher: publisher }) err-no-balance))
      (claimable (get available-balance balance))
    )
    (asserts! (> claimable u0) err-no-balance)
    
    (try! (as-contract (stx-transfer? claimable tx-sender publisher)))
    
    (map-set publisher-balances
      { publisher: publisher }
      (merge balance {
        total-claimed: (+ (get total-claimed balance) claimable),
        available-balance: u0,
        last-claim: (some stacks-block-height)
      })
    )
    (ok claimable)
  )
)

;; Pause active campaign
(define-public (pause-campaign (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get advertiser campaign)) err-unauthorized)
    (asserts! (get is-active campaign) err-campaign-inactive)
    (asserts! (not (get is-paused campaign)) err-campaign-paused)
    (asserts! (not (get is-complete campaign)) err-campaign-complete)
    
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { is-paused: true })
    )
    (ok true)
  )
)

;; Resume paused campaign
(define-public (resume-campaign (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get advertiser campaign)) err-unauthorized)
    (asserts! (get is-active campaign) err-campaign-inactive)
    (asserts! (get is-paused campaign) err-already-active)
    (asserts! (not (get is-complete campaign)) err-campaign-complete)
    
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { is-paused: false })
    )
    (ok true)
  )
)

;; Read-Only Functions

;; Get campaign details
(define-read-only (get-campaign-details (campaign-id uint))
  (ok (map-get? campaigns { campaign-id: campaign-id }))
)

;; Get impression details
(define-read-only (get-impression-details (impression-id uint))
  (ok (map-get? impressions { impression-id: impression-id }))
)

;; Get publisher balance
(define-read-only (get-publisher-balance (publisher principal))
  (ok (map-get? publisher-balances { publisher: publisher }))
)

;; Get campaign statistics
(define-read-only (get-campaign-stats (campaign-id uint))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign (ok {
      total-impressions: (get current-impressions campaign),
      total-spent: (get spent campaign),
      remaining-budget: (- (get budget campaign) (get spent campaign)),
      completion-rate: (/ (* (get current-impressions campaign) u100) (get target-impressions campaign)),
      is-active: (get is-active campaign),
      is-complete: (get is-complete campaign)
    })
    err-not-found
  )
)

;; Verify impression authenticity
(define-read-only (verify-impression (impression-id uint) (expected-hash (buff 32)))
  (match (map-get? impressions { impression-id: impression-id })
    impression (ok (is-eq (get verification-hash impression) expected-hash))
    err-not-found
  )
)

;; Get total campaigns count
(define-read-only (get-total-campaigns)
  (ok (var-get total-campaigns-created))
)

;; Get total impressions count
(define-read-only (get-total-impressions)
  (ok (var-get total-impressions-recorded))
)

;; Get total volume processed
(define-read-only (get-total-volume)
  (ok (var-get total-volume-processed))
)

;; Get publisher campaign statistics
(define-read-only (get-publisher-campaign-stats (publisher principal) (campaign-id uint))
  (ok (map-get? publisher-campaign-stats { publisher: publisher, campaign-id: campaign-id }))
)

;; Get campaign impression by index
(define-read-only (get-campaign-impression (campaign-id uint) (index uint))
  (ok (map-get? campaign-impressions-list { campaign-id: campaign-id, index: index }))
)

;; Check if campaign is accepting impressions
(define-read-only (can-accept-impressions (campaign-id uint))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign (ok (and
      (get is-active campaign)
      (not (get is-paused campaign))
      (not (get is-complete campaign))
      (< (get current-impressions campaign) (get target-impressions campaign))
    ))
    err-not-found
  )
)

;; title: adproof-core
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

