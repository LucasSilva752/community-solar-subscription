;; Community Solar Subscription Allocator Contract
;; Manages subscriber enrollment, solar array allocation, and virtual net metering

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-capacity (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-commitment-active (err u105))
(define-constant err-unauthorized (err u106))
(define-constant err-invalid-territory (err u107))
(define-constant err-waitlist-full (err u108))

;; Data Variables
(define-data-var total-array-capacity uint u1000000) ;; Total kWh capacity
(define-data-var allocated-capacity uint u0)
(define-data-var subscription-id-nonce uint u0)
(define-data-var waitlist-id-nonce uint u0)
(define-data-var total-production uint u0)

;; Data Maps
(define-map subscriptions
  { subscription-id: uint }
  {
    subscriber: principal,
    allocation-size: uint,
    commitment-end: uint,
    territory: (string-ascii 50),
    start-block: uint,
    active: bool,
    credits-earned: uint
  }
)

(define-map subscriber-index
  { subscriber: principal }
  { subscription-id: uint }
)

(define-map waitlist
  { waitlist-id: uint }
  {
    subscriber: principal,
    requested-size: uint,
    join-block: uint,
    territory: (string-ascii 50)
  }
)

(define-map production-records
  { period: uint }
  {
    total-kwh: uint,
    record-block: uint,
    distribution-complete: bool
  }
)

(define-map territory-capacity
  { territory: (string-ascii 50) }
  { allocated: uint, max-capacity: uint }
)

;; Private Functions
(define-private (calculate-subscriber-share (production uint) (allocation uint))
  (/ (* production allocation) (var-get allocated-capacity))
)

(define-private (is-commitment-expired (end-block uint))
  (>= stacks-block-height end-block)
)

;; Read-Only Functions
(define-read-only (get-subscription (subscription-id uint))
  (map-get? subscriptions { subscription-id: subscription-id })
)

(define-read-only (get-subscriber-subscription (subscriber principal))
  (match (map-get? subscriber-index { subscriber: subscriber })
    index (map-get? subscriptions { subscription-id: (get subscription-id index) })
    none
  )
)

(define-read-only (get-available-capacity)
  (- (var-get total-array-capacity) (var-get allocated-capacity))
)

(define-read-only (get-total-production)
  (var-get total-production)
)

(define-read-only (get-production-record (period uint))
  (map-get? production-records { period: period })
)

(define-read-only (get-territory-info (territory (string-ascii 50)))
  (map-get? territory-capacity { territory: territory })
)

(define-read-only (get-waitlist-entry (waitlist-id uint))
  (map-get? waitlist { waitlist-id: waitlist-id })
)

;; Public Functions - Enrollment
(define-public (enroll-subscriber (allocation-size uint) (commitment-blocks uint) (territory (string-ascii 50)))
  (let
    (
      (subscriber tx-sender)
      (new-id (+ (var-get subscription-id-nonce) u1))
      (commitment-end (+ stacks-block-height commitment-blocks))
    )
    (asserts! (> allocation-size u0) err-invalid-amount)
    (asserts! (is-none (map-get? subscriber-index { subscriber: subscriber })) err-already-exists)
    (asserts! (>= (get-available-capacity) allocation-size) err-insufficient-capacity)
    
    (map-set subscriptions
      { subscription-id: new-id }
      {
        subscriber: subscriber,
        allocation-size: allocation-size,
        commitment-end: commitment-end,
        territory: territory,
        start-block: stacks-block-height,
        active: true,
        credits-earned: u0
      }
    )
    
    (map-set subscriber-index
      { subscriber: subscriber }
      { subscription-id: new-id }
    )
    
    (var-set allocated-capacity (+ (var-get allocated-capacity) allocation-size))
    (var-set subscription-id-nonce new-id)
    
    (ok new-id)
  )
)

(define-public (join-waitlist (requested-size uint) (territory (string-ascii 50)))
  (let
    (
      (subscriber tx-sender)
      (new-waitlist-id (+ (var-get waitlist-id-nonce) u1))
    )
    (asserts! (> requested-size u0) err-invalid-amount)
    (asserts! (is-none (map-get? subscriber-index { subscriber: subscriber })) err-already-exists)
    
    (map-set waitlist
      { waitlist-id: new-waitlist-id }
      {
        subscriber: subscriber,
        requested-size: requested-size,
        join-block: stacks-block-height,
        territory: territory
      }
    )
    
    (var-set waitlist-id-nonce new-waitlist-id)
    (ok new-waitlist-id)
  )
)

;; Subscription Management
(define-public (adjust-subscription-size (new-size uint))
  (let
    (
      (subscriber tx-sender)
      (sub-index (unwrap! (map-get? subscriber-index { subscriber: subscriber }) err-not-found))
      (subscription (unwrap! (map-get? subscriptions { subscription-id: (get subscription-id sub-index) }) err-not-found))
      (current-size (get allocation-size subscription))
      (size-diff (if (> new-size current-size) (- new-size current-size) u0))
    )
    (asserts! (get active subscription) err-unauthorized)
    (asserts! (> new-size u0) err-invalid-amount)
    
    (if (> new-size current-size)
      (asserts! (>= (get-available-capacity) size-diff) err-insufficient-capacity)
      true
    )
    
    (map-set subscriptions
      { subscription-id: (get subscription-id sub-index) }
      (merge subscription { allocation-size: new-size })
    )
    
    (var-set allocated-capacity
      (if (> new-size current-size)
        (+ (var-get allocated-capacity) size-diff)
        (- (var-get allocated-capacity) (- current-size new-size))
      )
    )
    
    (ok true)
  )
)

(define-public (cancel-subscription)
  (let
    (
      (subscriber tx-sender)
      (sub-index (unwrap! (map-get? subscriber-index { subscriber: subscriber }) err-not-found))
      (subscription (unwrap! (map-get? subscriptions { subscription-id: (get subscription-id sub-index) }) err-not-found))
    )
    (asserts! (get active subscription) err-unauthorized)
    (asserts! (is-commitment-expired (get commitment-end subscription)) err-commitment-active)
    
    (map-set subscriptions
      { subscription-id: (get subscription-id sub-index) }
      (merge subscription { active: false })
    )
    
    (var-set allocated-capacity (- (var-get allocated-capacity) (get allocation-size subscription)))
    
    (ok true)
  )
)

(define-public (transfer-subscription (new-territory (string-ascii 50)))
  (let
    (
      (subscriber tx-sender)
      (sub-index (unwrap! (map-get? subscriber-index { subscriber: subscriber }) err-not-found))
      (subscription (unwrap! (map-get? subscriptions { subscription-id: (get subscription-id sub-index) }) err-not-found))
    )
    (asserts! (get active subscription) err-unauthorized)
    
    (map-set subscriptions
      { subscription-id: (get subscription-id sub-index) }
      (merge subscription { territory: new-territory })
    )
    
    (ok true)
  )
)

;; Production Recording
(define-public (record-production (period uint) (kwh-produced uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> kwh-produced u0) err-invalid-amount)
    
    (map-set production-records
      { period: period }
      {
        total-kwh: kwh-produced,
        record-block: stacks-block-height,
        distribution-complete: false
      }
    )
    
    (var-set total-production (+ (var-get total-production) kwh-produced))
    (ok true)
  )
)

(define-public (distribute-credits (subscription-id uint) (period uint))
  (let
    (
      (subscription (unwrap! (map-get? subscriptions { subscription-id: subscription-id }) err-not-found))
      (production (unwrap! (map-get? production-records { period: period }) err-not-found))
      (subscriber-share (calculate-subscriber-share (get total-kwh production) (get allocation-size subscription)))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get active subscription) err-unauthorized)
    
    (map-set subscriptions
      { subscription-id: subscription-id }
      (merge subscription { credits-earned: (+ (get credits-earned subscription) subscriber-share) })
    )
    
    (ok subscriber-share)
  )
)

;; Admin Functions
(define-public (set-territory-capacity (territory (string-ascii 50)) (max-capacity uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set territory-capacity
      { territory: territory }
      { allocated: u0, max-capacity: max-capacity }
    )
    
    (ok true)
  )
)

(define-public (update-total-capacity (new-capacity uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (>= new-capacity (var-get allocated-capacity)) err-invalid-amount)
    
    (var-set total-array-capacity new-capacity)
    (ok true)
  )
)

;; title: subscription-allocator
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

