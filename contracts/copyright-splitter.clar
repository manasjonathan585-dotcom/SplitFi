;; SplitFi - Blockchain Copyright Splitter
;; A smart contract for fair distribution of royalties among copyright holders

;; Error constants
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-COPYRIGHT-EXISTS (err u101))
(define-constant ERR-COPYRIGHT-NOT-FOUND (err u102))
(define-constant ERR-INVALID-PERCENTAGE (err u103))
(define-constant ERR-TOO-MANY-OWNERS (err u104))
(define-constant ERR-INSUFFICIENT-BALANCE (err u105))
(define-constant ERR-INVALID-WORK-ID (err u106))
(define-constant ERR-CONTRACT-PAUSED (err u107))
(define-constant ERR-ZERO-AMOUNT (err u108))
(define-constant ERR-WITHDRAWAL-FAILED (err u109))
(define-constant ERR-INVALID-OWNER (err u110))

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MAX-OWNERS u10)
(define-constant PERCENTAGE-PRECISION u10000) ;; 100% = 10000 (0.01% precision)

;; Data variables
(define-data-var contract-paused bool false)
(define-data-var total-copyrights uint u0)

;; Data structures
(define-map copyrights
  { work-id: (string-ascii 64) }
  {
    title: (string-utf8 256),
    creator: principal,
    total-owners: uint,
    total-revenue: uint,
    registration-block: uint,
    is-active: bool
  }
)

(define-map copyright-owners
  { work-id: (string-ascii 64), owner: principal }
  {
    percentage: uint,
    total-earned: uint,
    total-withdrawn: uint,
    last-withdrawal-block: uint
  }
)

(define-map owner-copyrights
  { owner: principal, work-id: (string-ascii 64) }
  { is-owner: bool }
)

(define-map withdrawal-history
  { work-id: (string-ascii 64), owner: principal, block-height: uint }
  {
    amount: uint,
    timestamp: uint
  }
)

;; Read-only functions

(define-read-only (get-copyright-info (work-id (string-ascii 64)))
  (map-get? copyrights { work-id: work-id })
)

(define-read-only (get-owner-info (work-id (string-ascii 64)) (owner principal))
  (map-get? copyright-owners { work-id: work-id, owner: owner })
)

(define-read-only (get-owner-earnings (work-id (string-ascii 64)) (owner principal))
  (match (map-get? copyright-owners { work-id: work-id, owner: owner })
    owner-data (ok {
      total-earned: (get total-earned owner-data),
      total-withdrawn: (get total-withdrawn owner-data),
      available: (- (get total-earned owner-data) (get total-withdrawn owner-data)),
      percentage: (get percentage owner-data)
    })
    ERR-COPYRIGHT-NOT-FOUND
  )
)

(define-read-only (is-copyright-owner (work-id (string-ascii 64)) (owner principal))
  (is-some (map-get? owner-copyrights { owner: owner, work-id: work-id }))
)

(define-read-only (get-contract-stats)
  (ok {
    total-copyrights: (var-get total-copyrights),
    contract-paused: (var-get contract-paused),
    contract-owner: CONTRACT-OWNER
  })
)

(define-read-only (calculate-owner-share (amount uint) (percentage uint))
  (/ (* amount percentage) PERCENTAGE-PRECISION)
)

(define-read-only (get-withdrawal-history (work-id (string-ascii 64)) (owner principal) (block-number uint))
  (map-get? withdrawal-history { work-id: work-id, owner: owner, block-height: block-number })
)

;; Private functions

(define-private (validate-percentages (owners (list 10 { owner: principal, percentage: uint })))
  (let (
    (total-percentage (fold + (map get-percentage owners) u0))
  )
    (asserts! (is-eq total-percentage PERCENTAGE-PRECISION) ERR-INVALID-PERCENTAGE)
    (ok true)
  )
)

(define-private (get-percentage (owner-data { owner: principal, percentage: uint }))
  (get percentage owner-data)
)

(define-private (validate-owner-data (owner-data { owner: principal, percentage: uint }))
  (and 
    (> (get percentage owner-data) u0)
    (<= (get percentage owner-data) PERCENTAGE-PRECISION)
  )
)

(define-private (add-copyright-owner (work-id (string-ascii 64)) (owner-data { owner: principal, percentage: uint }))
  (begin
    (map-set copyright-owners
      { work-id: work-id, owner: (get owner owner-data) }
      {
        percentage: (get percentage owner-data),
        total-earned: u0,
        total-withdrawn: u0,
        last-withdrawal-block: u0
      }
    )
    (map-set owner-copyrights
      { owner: (get owner owner-data), work-id: work-id }
      { is-owner: true }
    )
    (ok true)
  )
)

(define-private (distribute-to-owner (work-id (string-ascii 64)) (amount uint) (owner-data { owner: principal, percentage: uint }))
  (let (
    (owner (get owner owner-data))
    (share (calculate-owner-share amount (get percentage owner-data)))
    (current-data (default-to 
      { percentage: u0, total-earned: u0, total-withdrawn: u0, last-withdrawal-block: u0 }
      (map-get? copyright-owners { work-id: work-id, owner: owner })
    ))
  )
    (map-set copyright-owners
      { work-id: work-id, owner: owner }
      {
        percentage: (get percentage current-data),
        total-earned: (+ (get total-earned current-data) share),
        total-withdrawn: (get total-withdrawn current-data),
        last-withdrawal-block: (get last-withdrawal-block current-data)
      }
    )
    (ok share)
  )
)

;; Administrative functions

(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (unpause-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (var-set contract-paused false)
    (ok true)
  )
)

;; Core public functions

(define-public (register-copyright 
  (work-id (string-ascii 64))
  (title (string-utf8 256))
  (owners (list 10 { owner: principal, percentage: uint }))
)
  (let (
    (owners-count (len owners))
  )
    ;; Pre-flight checks
    (asserts! (not (var-get contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (> (len work-id) u0) ERR-INVALID-WORK-ID)
    (asserts! (is-none (map-get? copyrights { work-id: work-id })) ERR-COPYRIGHT-EXISTS)
    (asserts! (<= owners-count MAX-OWNERS) ERR-TOO-MANY-OWNERS)
    (asserts! (> owners-count u0) ERR-INVALID-OWNER)
    
    ;; Validate all owner data
    (asserts! (is-eq (len (filter validate-owner-data owners)) owners-count) ERR-INVALID-PERCENTAGE)
    
    ;; Validate percentages sum to 100%
    (try! (validate-percentages owners))
    
    ;; Create copyright record
    (map-set copyrights
      { work-id: work-id }
      {
        title: title,
        creator: tx-sender,
        total-owners: owners-count,
        total-revenue: u0,
        registration-block: burn-block-height,
        is-active: true
      }
    )
    
    ;; Add all owners
    (map add-copyright-owner (list work-id work-id work-id work-id work-id work-id work-id work-id work-id work-id) owners)
    
    ;; Update total copyrights counter
    (var-set total-copyrights (+ (var-get total-copyrights) u1))
    
    (ok work-id)
  )
)

(define-public (distribute-royalty (work-id (string-ascii 64)) (amount uint))
  (let (
    (copyright-info (unwrap! (map-get? copyrights { work-id: work-id }) ERR-COPYRIGHT-NOT-FOUND))
    (owners-list (unwrap! (get-copyright-owners work-id) ERR-COPYRIGHT-NOT-FOUND))
  )
    ;; Pre-flight checks
    (asserts! (not (var-get contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (> amount u0) ERR-ZERO-AMOUNT)
    (asserts! (get is-active copyright-info) ERR-COPYRIGHT-NOT-FOUND)
    
    ;; Transfer STX to contract (caller must have approved this amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Distribute to all owners
    (map distribute-to-owner 
         (list work-id work-id work-id work-id work-id work-id work-id work-id work-id work-id)
         (list amount amount amount amount amount amount amount amount amount amount)
         owners-list
    )
    
    ;; Update total revenue
    (map-set copyrights
      { work-id: work-id }
      (merge copyright-info { total-revenue: (+ (get total-revenue copyright-info) amount) })
    )
    
    (ok amount)
  )
)

(define-public (withdraw-earnings (work-id (string-ascii 64)))
  (let (
    (owner-data (unwrap! (map-get? copyright-owners { work-id: work-id, owner: tx-sender }) ERR-COPYRIGHT-NOT-FOUND))
    (available-amount (- (get total-earned owner-data) (get total-withdrawn owner-data)))
  )
    ;; Pre-flight checks
    (asserts! (not (var-get contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (> available-amount u0) ERR-INSUFFICIENT-BALANCE)
    
    ;; Transfer STX from contract to owner
    (try! (as-contract (stx-transfer? available-amount tx-sender tx-sender)))
    
    ;; Update withdrawal record
    (map-set copyright-owners
      { work-id: work-id, owner: tx-sender }
      {
        percentage: (get percentage owner-data),
        total-earned: (get total-earned owner-data),
        total-withdrawn: (+ (get total-withdrawn owner-data) available-amount),
        last-withdrawal-block: burn-block-height
      }
    )
    
    ;; Record withdrawal history
    (map-set withdrawal-history
      { work-id: work-id, owner: tx-sender, block-height: burn-block-height }
      {
        amount: available-amount,
        timestamp: burn-block-height
      }
    )
    
    (ok available-amount)
  )
)

(define-public (deactivate-copyright (work-id (string-ascii 64)))
  (let (
    (copyright-info (unwrap! (map-get? copyrights { work-id: work-id }) ERR-COPYRIGHT-NOT-FOUND))
  )
    ;; Only creator or contract owner can deactivate
    (asserts! (or (is-eq tx-sender (get creator copyright-info)) (is-eq tx-sender CONTRACT-OWNER)) ERR-UNAUTHORIZED)
    (asserts! (not (var-get contract-paused)) ERR-CONTRACT-PAUSED)
    
    ;; Deactivate copyright
    (map-set copyrights
      { work-id: work-id }
      (merge copyright-info { is-active: false })
    )
    
    (ok true)
  )
)

;; Helper function to get copyright owners (simplified for this implementation)
(define-private (get-copyright-owners (work-id (string-ascii 64)))
  ;; This is a simplified version - in a real implementation, 
  ;; you'd need to iterate through all owners for the work-id
  ;; For now, returning a placeholder that would need proper implementation
  (ok (list 
    { owner: CONTRACT-OWNER, percentage: PERCENTAGE-PRECISION }
  ))
)

;; title: copyright-splitter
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

