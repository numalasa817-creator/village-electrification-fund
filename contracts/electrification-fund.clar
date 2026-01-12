;; Village Electrification Fund Contract
;; Enables communities to raise funds for bringing electricity to villages

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-campaign-inactive (err u104))
(define-constant err-campaign-active (err u105))
(define-constant err-deadline-passed (err u106))
(define-constant err-deadline-not-passed (err u107))
(define-constant err-not-creator (err u108))
(define-constant err-insufficient-funds (err u109))
(define-constant err-already-refunded (err u110))
(define-constant err-target-not-met (err u111))
(define-constant err-target-met (err u112))
(define-constant err-milestone-incomplete (err u113))
(define-constant err-milestone-complete (err u114))
(define-constant err-invalid-milestone (err u115))
(define-constant err-no-contribution (err u116))
(define-constant err-invalid-status (err u117))

;; Campaign status constants
(define-constant status-active u1)
(define-constant status-completed u2)
(define-constant status-cancelled u3)
(define-constant status-failed u4)

;; Data Variables
(define-data-var campaign-nonce uint u0)
(define-data-var total-campaigns-created uint u0)
(define-data-var total-funds-raised uint u0)
(define-data-var total-villages-funded uint u0)

;; Data Maps
(define-map campaigns
  { campaign-id: uint }
  {
    creator: principal,
    village-name: (string-ascii 100),
    description: (string-ascii 500),
    target-amount: uint,
    raised-amount: uint,
    deadline: uint,
    created-at: uint,
    status: uint,
    min-contribution: uint,
    total-contributors: uint,
    milestones-completed: uint,
    total-milestones: uint
  }
)

(define-map contributions
  { campaign-id: uint, contributor: principal }
  {
    amount: uint,
    contributed-at: uint,
    refunded: bool
  }
)

(define-map milestones
  { campaign-id: uint, milestone-id: uint }
  {
    description: (string-ascii 200),
    amount-required: uint,
    completed: bool,
    completed-at: uint,
    verified-by: (optional principal)
  }
)

(define-map campaign-balances
  { campaign-id: uint }
  { balance: uint }
)

(define-map fund-releases
  { campaign-id: uint, release-id: uint }
  {
    recipient: principal,
    amount: uint,
    purpose: (string-ascii 200),
    released-at: uint,
    milestone-id: uint
  }
)

(define-map contributor-stats
  { contributor: principal }
  {
    total-contributed: uint,
    campaigns-supported: uint,
    total-refunded: uint
  }
)

;; Private Functions
(define-private (is-campaign-creator (campaign-id uint) (caller principal))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign (is-eq (get creator campaign) caller)
    false
  )
)

(define-private (is-campaign-active (campaign-id uint))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign (is-eq (get status campaign) status-active)
    false
  )
)

(define-private (is-deadline-passed (campaign-id uint))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign (>= burn-block-height (get deadline campaign))
    false
  )
)

(define-private (update-contributor-stats (contributor principal) (amount uint) (is-new bool))
  (let
    (
      (stats (default-to
        { total-contributed: u0, campaigns-supported: u0, total-refunded: u0 }
        (map-get? contributor-stats { contributor: contributor })
      ))
    )
    (map-set contributor-stats
      { contributor: contributor }
      {
        total-contributed: (+ (get total-contributed stats) amount),
        campaigns-supported: (if is-new (+ (get campaigns-supported stats) u1) (get campaigns-supported stats)),
        total-refunded: (get total-refunded stats)
      }
    )
  )
)

;; Public Functions
(define-public (create-campaign
    (village-name (string-ascii 100))
    (description (string-ascii 500))
    (target-amount uint)
    (deadline uint)
    (min-contribution uint)
    (total-milestones uint)
  )
  (let
    (
      (campaign-id (+ (var-get campaign-nonce) u1))
    )
    (asserts! (> target-amount u0) err-invalid-amount)
    (asserts! (> deadline burn-block-height) err-deadline-passed)
    (asserts! (> total-milestones u0) err-invalid-milestone)
    
    (map-set campaigns
      { campaign-id: campaign-id }
      {
        creator: tx-sender,
        village-name: village-name,
        description: description,
        target-amount: target-amount,
        raised-amount: u0,
        deadline: deadline,
        created-at: burn-block-height,
        status: status-active,
        min-contribution: min-contribution,
        total-contributors: u0,
        milestones-completed: u0,
        total-milestones: total-milestones
      }
    )
    
    (map-set campaign-balances
      { campaign-id: campaign-id }
      { balance: u0 }
    )
    
    (var-set campaign-nonce campaign-id)
    (var-set total-campaigns-created (+ (var-get total-campaigns-created) u1))
    (ok campaign-id)
  )
)

(define-public (contribute (campaign-id uint) (amount uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (existing-contribution (map-get? contributions { campaign-id: campaign-id, contributor: tx-sender }))
      (current-balance (default-to { balance: u0 } (map-get? campaign-balances { campaign-id: campaign-id })))
    )
    (asserts! (is-eq (get status campaign) status-active) err-campaign-inactive)
    (asserts! (< burn-block-height (get deadline campaign)) err-deadline-passed)
    (asserts! (>= amount (get min-contribution campaign)) err-invalid-amount)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (match existing-contribution
      contribution
      (begin
        (map-set contributions
          { campaign-id: campaign-id, contributor: tx-sender }
          {
            amount: (+ (get amount contribution) amount),
            contributed-at: (get contributed-at contribution),
            refunded: false
          }
        )
        (update-contributor-stats tx-sender amount false)
      )
      (begin
        (map-set contributions
          { campaign-id: campaign-id, contributor: tx-sender }
          {
            amount: amount,
            contributed-at: burn-block-height,
            refunded: false
          }
        )
        (map-set campaigns
          { campaign-id: campaign-id }
          (merge campaign { total-contributors: (+ (get total-contributors campaign) u1) })
        )
        (update-contributor-stats tx-sender amount true)
      )
    )
    
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { raised-amount: (+ (get raised-amount campaign) amount) })
    )
    
    (map-set campaign-balances
      { campaign-id: campaign-id }
      { balance: (+ (get balance current-balance) amount) }
    )
    
    (var-set total-funds-raised (+ (var-get total-funds-raised) amount))
    (ok true)
  )
)

(define-public (create-milestone
    (campaign-id uint)
    (milestone-id uint)
    (description (string-ascii 200))
    (amount-required uint)
  )
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
    )
    (asserts! (is-campaign-creator campaign-id tx-sender) err-not-creator)
    (asserts! (is-none (map-get? milestones { campaign-id: campaign-id, milestone-id: milestone-id })) err-already-exists)
    (asserts! (> amount-required u0) err-invalid-amount)
    
    (map-set milestones
      { campaign-id: campaign-id, milestone-id: milestone-id }
      {
        description: description,
        amount-required: amount-required,
        completed: false,
        completed-at: u0,
        verified-by: none
      }
    )
    (ok true)
  )
)

(define-public (complete-milestone (campaign-id uint) (milestone-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (milestone (unwrap! (map-get? milestones { campaign-id: campaign-id, milestone-id: milestone-id }) err-invalid-milestone))
    )
    (asserts! (is-campaign-creator campaign-id tx-sender) err-not-creator)
    (asserts! (not (get completed milestone)) err-milestone-complete)
    (asserts! (>= (get raised-amount campaign) (get amount-required milestone)) err-insufficient-funds)
    
    (map-set milestones
      { campaign-id: campaign-id, milestone-id: milestone-id }
      (merge milestone {
        completed: true,
        completed-at: burn-block-height,
        verified-by: (some tx-sender)
      })
    )
    
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { milestones-completed: (+ (get milestones-completed campaign) u1) })
    )
    
    (ok true)
  )
)

(define-public (release-funds
    (campaign-id uint)
    (release-id uint)
    (recipient principal)
    (amount uint)
    (purpose (string-ascii 200))
    (milestone-id uint)
  )
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (milestone (unwrap! (map-get? milestones { campaign-id: campaign-id, milestone-id: milestone-id }) err-invalid-milestone))
      (current-balance (unwrap! (map-get? campaign-balances { campaign-id: campaign-id }) err-not-found))
    )
    (asserts! (is-campaign-creator campaign-id tx-sender) err-not-creator)
    (asserts! (get completed milestone) err-milestone-incomplete)
    (asserts! (<= amount (get balance current-balance)) err-insufficient-funds)
    (asserts! (> amount u0) err-invalid-amount)
    
    (try! (as-contract (stx-transfer? amount tx-sender recipient)))
    
    (map-set campaign-balances
      { campaign-id: campaign-id }
      { balance: (- (get balance current-balance) amount) }
    )
    
    (map-set fund-releases
      { campaign-id: campaign-id, release-id: release-id }
      {
        recipient: recipient,
        amount: amount,
        purpose: purpose,
        released-at: burn-block-height,
        milestone-id: milestone-id
      }
    )
    
    (ok true)
  )
)

(define-public (claim-refund (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (contribution (unwrap! (map-get? contributions { campaign-id: campaign-id, contributor: tx-sender }) err-no-contribution))
      (current-balance (unwrap! (map-get? campaign-balances { campaign-id: campaign-id }) err-not-found))
    )
    (asserts! (or
      (is-eq (get status campaign) status-cancelled)
      (is-eq (get status campaign) status-failed)
    ) err-campaign-active)
    (asserts! (not (get refunded contribution)) err-already-refunded)
    (asserts! (<= (get amount contribution) (get balance current-balance)) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? (get amount contribution) tx-sender tx-sender)))
    
    (map-set contributions
      { campaign-id: campaign-id, contributor: tx-sender }
      (merge contribution { refunded: true })
    )
    
    (map-set campaign-balances
      { campaign-id: campaign-id }
      { balance: (- (get balance current-balance) (get amount contribution)) }
    )
    
    (let
      (
        (stats (default-to
          { total-contributed: u0, campaigns-supported: u0, total-refunded: u0 }
          (map-get? contributor-stats { contributor: tx-sender })
        ))
      )
      (map-set contributor-stats
        { contributor: tx-sender }
        (merge stats { total-refunded: (+ (get total-refunded stats) (get amount contribution)) })
      )
    )
    
    (ok (get amount contribution))
  )
)

(define-public (cancel-campaign (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
    )
    (asserts! (is-campaign-creator campaign-id tx-sender) err-not-creator)
    (asserts! (is-eq (get status campaign) status-active) err-campaign-inactive)
    
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { status: status-cancelled })
    )
    (ok true)
  )
)

(define-public (update-campaign-status (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
    )
    (asserts! (is-eq (get status campaign) status-active) err-campaign-inactive)
    
    (if (>= burn-block-height (get deadline campaign))
      (if (>= (get raised-amount campaign) (get target-amount campaign))
        (begin
          (map-set campaigns
            { campaign-id: campaign-id }
            (merge campaign { status: status-completed })
          )
          (var-set total-villages-funded (+ (var-get total-villages-funded) u1))
          (ok status-completed)
        )
        (begin
          (map-set campaigns
            { campaign-id: campaign-id }
            (merge campaign { status: status-failed })
          )
          (ok status-failed)
        )
      )
      (ok status-active)
    )
  )
)

;; Read-Only Functions
(define-read-only (get-campaign (campaign-id uint))
  (ok (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
)

(define-read-only (get-contribution (campaign-id uint) (contributor principal))
  (ok (unwrap! (map-get? contributions { campaign-id: campaign-id, contributor: contributor }) err-not-found))
)

(define-read-only (get-milestone (campaign-id uint) (milestone-id uint))
  (ok (unwrap! (map-get? milestones { campaign-id: campaign-id, milestone-id: milestone-id }) err-not-found))
)

(define-read-only (get-campaign-balance (campaign-id uint))
  (ok (unwrap! (map-get? campaign-balances { campaign-id: campaign-id }) err-not-found))
)

(define-read-only (get-fund-release (campaign-id uint) (release-id uint))
  (ok (unwrap! (map-get? fund-releases { campaign-id: campaign-id, release-id: release-id }) err-not-found))
)

(define-read-only (get-contributor-stats (contributor principal))
  (ok (default-to
    { total-contributed: u0, campaigns-supported: u0, total-refunded: u0 }
    (map-get? contributor-stats { contributor: contributor })
  ))
)

(define-read-only (get-total-campaigns)
  (ok (var-get total-campaigns-created))
)

(define-read-only (get-total-funds-raised)
  (ok (var-get total-funds-raised))
)

(define-read-only (get-total-villages-funded)
  (ok (var-get total-villages-funded))
)

(define-read-only (calculate-refund (campaign-id uint) (contributor principal))
  (match (map-get? contributions { campaign-id: campaign-id, contributor: contributor })
    contribution
    (if (get refunded contribution)
      (ok u0)
      (ok (get amount contribution))
    )
    err-no-contribution
  )
)

(define-read-only (is-target-met (campaign-id uint))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign (ok (>= (get raised-amount campaign) (get target-amount campaign)))
    err-not-found
  )
)

(define-read-only (get-campaign-progress (campaign-id uint))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign
    (ok {
      raised: (get raised-amount campaign),
      target: (get target-amount campaign),
      percentage: (/ (* (get raised-amount campaign) u100) (get target-amount campaign)),
      contributors: (get total-contributors campaign),
      milestones-completed: (get milestones-completed campaign),
      total-milestones: (get total-milestones campaign)
    })
    err-not-found
  )
)

;; title: electrification-fund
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

