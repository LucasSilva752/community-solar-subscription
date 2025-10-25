;; Community Solar Savings Calculator Contract
;; Handles savings calculations, utility billing, and environmental impact tracking

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-amount (err u202))
(define-constant err-already-exists (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-invalid-rate (err u205))

;; Data Variables
(define-data-var base-utility-rate uint u150) ;; Rate per kWh in micro-units
(define-data-var solar-credit-rate uint u120) ;; Solar credit rate per kWh
(define-data-var rec-value uint u50) ;; REC value per kWh
(define-data-var carbon-offset-rate uint u700) ;; grams CO2 per kWh
(define-data-var total-savings uint u0)
(define-data-var total-carbon-offset uint u0)

;; Data Maps
(define-map subscriber-accounts
  { subscriber: principal }
  {
    total-credits: uint,
    total-savings: uint,
    lifetime-kwh: uint,
    carbon-offset: uint,
    rec-balance: uint,
    join-date: uint
  }
)

(define-map billing-periods
  { subscriber: principal, period: uint }
  {
    credits-applied: uint,
    utility-charges: uint,
    net-savings: uint,
    kwh-consumed: uint,
    record-date: uint
  }
)

(define-map utility-rates
  { period: uint }
  {
    base-rate: uint,
    solar-rate: uint,
    effective-date: uint,
    inflation-factor: uint
  }
)

(define-map group-purchasing
  { group-id: uint }
  {
    member-count: uint,
    negotiated-rate: uint,
    total-capacity: uint,
    activation-block: uint,
    active: bool
  }
)

(define-map group-members
  { subscriber: principal }
  { group-id: uint, joined-block: uint }
)

(define-map environmental-impact
  { subscriber: principal }
  {
    total-carbon-avoided: uint,
    equivalent-trees: uint,
    last-updated: uint
  }
)

(define-map rooftop-comparison
  { subscriber: principal }
  {
    community-solar-cost: uint,
    rooftop-solar-cost: uint,
    savings-difference: uint,
    calculation-date: uint
  }
)

;; Private Functions
(define-private (calculate-savings (credits uint) (utility-cost uint))
  (if (> credits utility-cost)
    credits
    (- utility-cost (- utility-cost credits))
  )
)

(define-private (calculate-carbon-offset (kwh uint))
  (* kwh (var-get carbon-offset-rate))
)

(define-private (calculate-tree-equivalent (carbon-grams uint))
  ;; Average tree absorbs ~21,000 grams CO2/year
  (/ carbon-grams u21000)
)

(define-private (apply-inflation-factor (base-rate uint) (factor uint))
  (/ (* base-rate factor) u100)
)

;; Read-Only Functions
(define-read-only (get-subscriber-account (subscriber principal))
  (map-get? subscriber-accounts { subscriber: subscriber })
)

(define-read-only (get-billing-period (subscriber principal) (period uint))
  (map-get? billing-periods { subscriber: subscriber, period: period })
)

(define-read-only (get-utility-rate (period uint))
  (default-to
    { base-rate: (var-get base-utility-rate), solar-rate: (var-get solar-credit-rate), effective-date: u0, inflation-factor: u100 }
    (map-get? utility-rates { period: period })
  )
)

(define-read-only (get-environmental-impact (subscriber principal))
  (map-get? environmental-impact { subscriber: subscriber })
)

(define-read-only (get-group-info (group-id uint))
  (map-get? group-purchasing { group-id: group-id })
)

(define-read-only (get-subscriber-group (subscriber principal))
  (map-get? group-members { subscriber: subscriber })
)

(define-read-only (get-rooftop-comparison (subscriber principal))
  (map-get? rooftop-comparison { subscriber: subscriber })
)

(define-read-only (calculate-potential-savings (kwh-per-month uint) (months uint))
  (let
    (
      (utility-cost (* (* kwh-per-month months) (var-get base-utility-rate)))
      (solar-credit (* (* kwh-per-month months) (var-get solar-credit-rate)))
    )
    (ok (- utility-cost solar-credit))
  )
)

;; Public Functions - Account Management
(define-public (initialize-account)
  (let
    (
      (subscriber tx-sender)
    )
    (asserts! (is-none (map-get? subscriber-accounts { subscriber: subscriber })) err-already-exists)
    
    (map-set subscriber-accounts
      { subscriber: subscriber }
      {
        total-credits: u0,
        total-savings: u0,
        lifetime-kwh: u0,
        carbon-offset: u0,
        rec-balance: u0,
        join-date: stacks-block-height
      }
    )
    
    (map-set environmental-impact
      { subscriber: subscriber }
      {
        total-carbon-avoided: u0,
        equivalent-trees: u0,
        last-updated: stacks-block-height
      }
    )
    
    (ok true)
  )
)

;; Billing and Credits
(define-public (apply-credits (subscriber principal) (period uint) (credits uint) (kwh-consumed uint))
  (let
    (
      (account (unwrap! (map-get? subscriber-accounts { subscriber: subscriber }) err-not-found))
      (utility-cost (* kwh-consumed (var-get base-utility-rate)))
      (net-savings (calculate-savings credits utility-cost))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set billing-periods
      { subscriber: subscriber, period: period }
      {
        credits-applied: credits,
        utility-charges: utility-cost,
        net-savings: net-savings,
        kwh-consumed: kwh-consumed,
        record-date: stacks-block-height
      }
    )
    
    (map-set subscriber-accounts
      { subscriber: subscriber }
      (merge account {
        total-credits: (+ (get total-credits account) credits),
        total-savings: (+ (get total-savings account) net-savings),
        lifetime-kwh: (+ (get lifetime-kwh account) kwh-consumed)
      })
    )
    
    (var-set total-savings (+ (var-get total-savings) net-savings))
    
    (ok net-savings)
  )
)

;; REC Management
(define-public (allocate-recs (subscriber principal) (kwh uint))
  (let
    (
      (account (unwrap! (map-get? subscriber-accounts { subscriber: subscriber }) err-not-found))
      (rec-amount (* kwh (var-get rec-value)))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set subscriber-accounts
      { subscriber: subscriber }
      (merge account { rec-balance: (+ (get rec-balance account) rec-amount) })
    )
    
    (ok rec-amount)
  )
)

;; Environmental Impact Tracking
(define-public (update-environmental-impact (subscriber principal) (kwh uint))
  (let
    (
      (impact (unwrap! (map-get? environmental-impact { subscriber: subscriber }) err-not-found))
      (carbon-avoided (calculate-carbon-offset kwh))
      (trees (calculate-tree-equivalent carbon-avoided))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set environmental-impact
      { subscriber: subscriber }
      {
        total-carbon-avoided: (+ (get total-carbon-avoided impact) carbon-avoided),
        equivalent-trees: (+ (get equivalent-trees impact) trees),
        last-updated: stacks-block-height
      }
    )
    
    (var-set total-carbon-offset (+ (var-get total-carbon-offset) carbon-avoided))
    
    (ok { carbon: carbon-avoided, trees: trees })
  )
)

;; Group Purchasing
(define-public (create-purchasing-group (group-id uint) (negotiated-rate uint) (capacity uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> negotiated-rate u0) err-invalid-rate)
    
    (map-set group-purchasing
      { group-id: group-id }
      {
        member-count: u0,
        negotiated-rate: negotiated-rate,
        total-capacity: capacity,
        activation-block: stacks-block-height,
        active: true
      }
    )
    
    (ok true)
  )
)

(define-public (join-purchasing-group (group-id uint))
  (let
    (
      (subscriber tx-sender)
      (group (unwrap! (map-get? group-purchasing { group-id: group-id }) err-not-found))
    )
    (asserts! (get active group) err-unauthorized)
    (asserts! (is-none (map-get? group-members { subscriber: subscriber })) err-already-exists)
    
    (map-set group-members
      { subscriber: subscriber }
      { group-id: group-id, joined-block: stacks-block-height }
    )
    
    (map-set group-purchasing
      { group-id: group-id }
      (merge group { member-count: (+ (get member-count group) u1) })
    )
    
    (ok true)
  )
)

;; Cost Comparison
(define-public (record-rooftop-comparison (subscriber principal) (community-cost uint) (rooftop-cost uint))
  (let
    (
      (savings-diff (if (> rooftop-cost community-cost) (- rooftop-cost community-cost) u0))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set rooftop-comparison
      { subscriber: subscriber }
      {
        community-solar-cost: community-cost,
        rooftop-solar-cost: rooftop-cost,
        savings-difference: savings-diff,
        calculation-date: stacks-block-height
      }
    )
    
    (ok savings-diff)
  )
)

;; Rate Management
(define-public (set-utility-rates (period uint) (base-rate uint) (solar-rate uint) (inflation uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> base-rate u0) err-invalid-rate)
    (asserts! (> solar-rate u0) err-invalid-rate)
    
    (map-set utility-rates
      { period: period }
      {
        base-rate: base-rate,
        solar-rate: solar-rate,
        effective-date: stacks-block-height,
        inflation-factor: inflation
      }
    )
    
    (ok true)
  )
)

(define-public (update-base-rates (new-utility-rate uint) (new-solar-rate uint) (new-rec-value uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (var-set base-utility-rate new-utility-rate)
    (var-set solar-credit-rate new-solar-rate)
    (var-set rec-value new-rec-value)
    
    (ok true)
  )
)

;; Forecasting
(define-public (calculate-longterm-forecast (subscriber principal) (years uint))
  (let
    (
      (account (unwrap! (map-get? subscriber-accounts { subscriber: subscriber }) err-not-found))
      (annual-kwh (* (get lifetime-kwh account) u12))
      (base-cost (* annual-kwh (var-get base-utility-rate)))
      (solar-cost (* annual-kwh (var-get solar-credit-rate)))
      (annual-savings (- base-cost solar-cost))
      (total-forecast (* annual-savings years))
    )
    (ok total-forecast)
  )
)

;; title: savings-calculator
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

