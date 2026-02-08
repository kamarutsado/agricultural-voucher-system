;; Agricultural Input Voucher System
;; A blockchain-based platform for managing government agricultural input vouchers
;; connecting farmers with verified suppliers for transparent subsidy distribution

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-voucher-expired (err u104))
(define-constant err-voucher-inactive (err u105))
(define-constant err-insufficient-balance (err u106))
(define-constant err-already-exists (err u107))
(define-constant err-invalid-supplier (err u108))
(define-constant err-farmer-not-registered (err u109))
(define-constant err-invalid-category (err u110))
(define-constant err-voucher-revoked (err u111))
(define-constant err-transfer-failed (err u112))
(define-constant err-invalid-expiration (err u113))

;; Input category constants
(define-constant category-seeds u1)
(define-constant category-fertilizers u2)
(define-constant category-pesticides u3)
(define-constant category-irrigation u4)
(define-constant category-tools u5)
(define-constant category-livestock-feed u6)
(define-constant category-soil-amendments u7)

;; Voucher status constants
(define-constant status-active u1)
(define-constant status-partially-used u2)
(define-constant status-fully-redeemed u3)
(define-constant status-expired u4)
(define-constant status-revoked u5)

;; Data Variables
(define-data-var voucher-nonce uint u0)
(define-data-var redemption-nonce uint u0)
(define-data-var total-vouchers-issued uint u0)
(define-data-var total-value-issued uint u0)
(define-data-var total-value-redeemed uint u0)
(define-data-var contract-active bool true)

;; Data Maps

;; Farmer registry with eligibility and registration details
(define-map farmers
  principal
  {
    registered: bool,
    registration-date: uint,
    total-vouchers-received: uint,
    total-value-redeemed: uint,
    eligible: bool,
    region: (string-ascii 50),
    farm-size: uint
  }
)

;; Supplier registry with verification and operational status
(define-map suppliers
  principal
  {
    verified: bool,
    registration-date: uint,
    business-name: (string-ascii 100),
    location: (string-ascii 100),
    total-redemptions-processed: uint,
    total-value-processed: uint,
    active: bool,
    reputation-score: uint
  }
)

;; Voucher details with complete lifecycle tracking
(define-map vouchers
  uint
  {
    farmer: principal,
    original-value: uint,
    current-value: uint,
    category: uint,
    issue-date: uint,
    expiration-date: uint,
    status: uint,
    issuer: principal,
    description: (string-ascii 200)
  }
)

;; Redemption transaction records
(define-map redemptions
  uint
  {
    voucher-id: uint,
    farmer: principal,
    supplier: principal,
    amount: uint,
    redemption-date: uint,
    category: uint,
    notes: (string-ascii 150)
  }
)

;; Farmer voucher ownership tracking
(define-map farmer-vouchers
  { farmer: principal, voucher-id: uint }
  bool
)

;; Supplier category authorization
(define-map supplier-categories
  { supplier: principal, category: uint }
  bool
)

;; Voucher transfer history
(define-map voucher-transfers
  { voucher-id: uint, transfer-index: uint }
  {
    from-farmer: principal,
    to-farmer: principal,
    transfer-date: uint,
    reason: (string-ascii 100)
  }
)

;; Administrative Functions

;; Initialize or update contract settings
(define-public (set-contract-status (active bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set contract-active active))
  )
)

;; Register a new farmer in the system
(define-public (register-farmer (farmer principal) (region (string-ascii 50)) (farm-size uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? farmers farmer)) err-already-exists)
    (ok (map-set farmers farmer {
      registered: true,
      registration-date: burn-block-height,
      total-vouchers-received: u0,
      total-value-redeemed: u0,
      eligible: true,
      region: region,
      farm-size: farm-size
    }))
  )
)

;; Update farmer eligibility status
(define-public (update-farmer-eligibility (farmer principal) (eligible bool))
  (let
    (
      (farmer-data (unwrap! (map-get? farmers farmer) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set farmers farmer (merge farmer-data { eligible: eligible })))
  )
)

;; Add and verify a new supplier
(define-public (add-supplier 
    (supplier principal) 
    (business-name (string-ascii 100)) 
    (location (string-ascii 100))
    (categories (list 10 uint))
  )
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? suppliers supplier)) err-already-exists)
    (map-set suppliers supplier {
      verified: true,
      registration-date: burn-block-height,
      business-name: business-name,
      location: location,
      total-redemptions-processed: u0,
      total-value-processed: u0,
      active: true,
      reputation-score: u100
    })
    (map authorize-supplier-category categories)
    (ok true)
  )
)

;; Helper function to authorize supplier for specific category
(define-private (authorize-supplier-category (category uint))
  (map-set supplier-categories { supplier: tx-sender, category: category } true)
)

;; Update supplier active status
(define-public (update-supplier-status (supplier principal) (active bool))
  (let
    (
      (supplier-data (unwrap! (map-get? suppliers supplier) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set suppliers supplier (merge supplier-data { active: active })))
  )
)

;; Issue a new voucher to a registered farmer
(define-public (issue-voucher
    (farmer principal)
    (value uint)
    (category uint)
    (expiration-blocks uint)
    (description (string-ascii 200))
  )
  (let
    (
      (voucher-id (var-get voucher-nonce))
      (farmer-data (unwrap! (map-get? farmers farmer) err-farmer-not-registered))
      (expiration-date (+ burn-block-height expiration-blocks))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get eligible farmer-data) err-unauthorized)
    (asserts! (> value u0) err-invalid-amount)
    (asserts! (and (>= category category-seeds) (<= category category-soil-amendments)) err-invalid-category)
    (asserts! (> expiration-blocks u0) err-invalid-expiration)
    
    (map-set vouchers voucher-id {
      farmer: farmer,
      original-value: value,
      current-value: value,
      category: category,
      issue-date: burn-block-height,
      expiration-date: expiration-date,
      status: status-active,
      issuer: tx-sender,
      description: description
    })
    
    (map-set farmer-vouchers { farmer: farmer, voucher-id: voucher-id } true)
    
    (map-set farmers farmer (merge farmer-data {
      total-vouchers-received: (+ (get total-vouchers-received farmer-data) u1)
    }))
    
    (var-set voucher-nonce (+ voucher-id u1))
    (var-set total-vouchers-issued (+ (var-get total-vouchers-issued) u1))
    (var-set total-value-issued (+ (var-get total-value-issued) value))
    
    (ok voucher-id)
  )
)

;; Revoke a voucher
(define-public (revoke-voucher (voucher-id uint))
  (let
    (
      (voucher-data (unwrap! (map-get? vouchers voucher-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (is-eq (get status voucher-data) status-fully-redeemed)) err-voucher-inactive)
    (ok (map-set vouchers voucher-id (merge voucher-data { status: status-revoked })))
  )
)

;; Farmer Functions

;; Redeem voucher at a verified supplier
(define-public (redeem-voucher
    (voucher-id uint)
    (supplier principal)
    (amount uint)
    (notes (string-ascii 150))
  )
  (let
    (
      (voucher-data (unwrap! (map-get? vouchers voucher-id) err-not-found))
      (supplier-data (unwrap! (map-get? suppliers supplier) err-invalid-supplier))
      (farmer-data (unwrap! (map-get? farmers tx-sender) err-farmer-not-registered))
      (redemption-id (var-get redemption-nonce))
      (new-value (- (get current-value voucher-data) amount))
      (new-status (if (is-eq new-value u0) status-fully-redeemed status-partially-used))
    )
    ;; Validations
    (asserts! (is-eq (get farmer voucher-data) tx-sender) err-unauthorized)
    (asserts! (get active supplier-data) err-invalid-supplier)
    (asserts! (get verified supplier-data) err-invalid-supplier)
    (asserts! (is-eq (get status voucher-data) status-active) err-voucher-inactive)
    (asserts! (<= burn-block-height (get expiration-date voucher-data)) err-voucher-expired)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= amount (get current-value voucher-data)) err-insufficient-balance)
    (asserts! (default-to false (map-get? supplier-categories 
      { supplier: supplier, category: (get category voucher-data) })) err-unauthorized)
    
    ;; Update voucher
    (map-set vouchers voucher-id (merge voucher-data {
      current-value: new-value,
      status: new-status
    }))
    
    ;; Record redemption
    (map-set redemptions redemption-id {
      voucher-id: voucher-id,
      farmer: tx-sender,
      supplier: supplier,
      amount: amount,
      redemption-date: burn-block-height,
      category: (get category voucher-data),
      notes: notes
    })
    
    ;; Update supplier stats
    (map-set suppliers supplier (merge supplier-data {
      total-redemptions-processed: (+ (get total-redemptions-processed supplier-data) u1),
      total-value-processed: (+ (get total-value-processed supplier-data) amount)
    }))
    
    ;; Update farmer stats
    (map-set farmers tx-sender (merge farmer-data {
      total-value-redeemed: (+ (get total-value-redeemed farmer-data) amount)
    }))
    
    ;; Update global stats
    (var-set redemption-nonce (+ redemption-id u1))
    (var-set total-value-redeemed (+ (var-get total-value-redeemed) amount))
    
    (ok redemption-id)
  )
)

;; Transfer voucher to another eligible farmer
(define-public (transfer-voucher
    (voucher-id uint)
    (to-farmer principal)
    (reason (string-ascii 100))
  )
  (let
    (
      (voucher-data (unwrap! (map-get? vouchers voucher-id) err-not-found))
      (to-farmer-data (unwrap! (map-get? farmers to-farmer) err-farmer-not-registered))
      (from-farmer-data (unwrap! (map-get? farmers tx-sender) err-farmer-not-registered))
    )
    (asserts! (is-eq (get farmer voucher-data) tx-sender) err-unauthorized)
    (asserts! (get eligible to-farmer-data) err-unauthorized)
    (asserts! (is-eq (get status voucher-data) status-active) err-voucher-inactive)
    (asserts! (<= burn-block-height (get expiration-date voucher-data)) err-voucher-expired)
    
    ;; Update voucher owner
    (map-set vouchers voucher-id (merge voucher-data { farmer: to-farmer }))
    
    ;; Update ownership records
    (map-delete farmer-vouchers { farmer: tx-sender, voucher-id: voucher-id })
    (map-set farmer-vouchers { farmer: to-farmer, voucher-id: voucher-id } true)
    
    ;; Update recipient farmer stats
    (map-set farmers to-farmer (merge to-farmer-data {
      total-vouchers-received: (+ (get total-vouchers-received to-farmer-data) u1)
    }))
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get voucher details
(define-read-only (get-voucher-details (voucher-id uint))
  (ok (unwrap! (map-get? vouchers voucher-id) err-not-found))
)

;; Get farmer information
(define-read-only (get-farmer-info (farmer principal))
  (ok (unwrap! (map-get? farmers farmer) err-not-found))
)

;; Get supplier information
(define-read-only (get-supplier-info (supplier principal))
  (ok (unwrap! (map-get? suppliers supplier) err-not-found))
)

;; Get redemption details
(define-read-only (get-redemption-details (redemption-id uint))
  (ok (unwrap! (map-get? redemptions redemption-id) err-not-found))
)

;; Check if farmer owns a voucher
(define-read-only (check-voucher-ownership (farmer principal) (voucher-id uint))
  (ok (default-to false (map-get? farmer-vouchers { farmer: farmer, voucher-id: voucher-id })))
)

;; Check if supplier is authorized for category
(define-read-only (check-supplier-authorization (supplier principal) (category uint))
  (ok (default-to false (map-get? supplier-categories { supplier: supplier, category: category })))
)

;; Validate voucher for redemption
(define-read-only (is-voucher-valid (voucher-id uint))
  (match (map-get? vouchers voucher-id)
    voucher-data
      (ok (and
        (is-eq (get status voucher-data) status-active)
        (<= burn-block-height (get expiration-date voucher-data))
        (> (get current-value voucher-data) u0)
      ))
    err-not-found
  )
)

;; Get voucher balance
(define-read-only (get-voucher-balance (voucher-id uint))
  (match (map-get? vouchers voucher-id)
    voucher-data (ok (get current-value voucher-data))
    err-not-found
  )
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  (ok {
    total-vouchers-issued: (var-get total-vouchers-issued),
    total-value-issued: (var-get total-value-issued),
    total-value-redeemed: (var-get total-value-redeemed),
    contract-active: (var-get contract-active),
    current-block: burn-block-height
  })
)

;; Get category name for reference
(define-read-only (get-category-name (category uint))
  (ok
    (if (is-eq category category-seeds) "Seeds"
    (if (is-eq category category-fertilizers) "Fertilizers"
    (if (is-eq category category-pesticides) "Pesticides"
    (if (is-eq category category-irrigation) "Irrigation Equipment"
    (if (is-eq category category-tools) "Farm Tools"
    (if (is-eq category category-livestock-feed) "Livestock Feed"
    (if (is-eq category category-soil-amendments) "Soil Amendments"
    "Unknown")))))))
  )
)

;; Get status name for reference
(define-read-only (get-status-name (status uint))
  (ok
    (if (is-eq status status-active) "Active"
    (if (is-eq status status-partially-used) "Partially Used"
    (if (is-eq status status-fully-redeemed) "Fully Redeemed"
    (if (is-eq status status-expired) "Expired"
    (if (is-eq status status-revoked) "Revoked"
    "Unknown")))))
  )
)

;; Check if farmer is registered and eligible
(define-read-only (is-farmer-eligible (farmer principal))
  (match (map-get? farmers farmer)
    farmer-data (ok (and (get registered farmer-data) (get eligible farmer-data)))
    (ok false)
  )
)

;; Check if supplier is active and verified
(define-read-only (is-supplier-active (supplier principal))
  (match (map-get? suppliers supplier)
    supplier-data (ok (and (get verified supplier-data) (get active supplier-data)))
    (ok false)
  )
)

;; Get total vouchers issued count
(define-read-only (get-total-vouchers-issued)
  (ok (var-get total-vouchers-issued))
)

;; Get total redemptions count
(define-read-only (get-total-redemptions)
  (ok (var-get redemption-nonce))
)

;; Calculate voucher utilization percentage (scaled by 100)
(define-read-only (get-utilization-rate)
  (let
    (
      (issued (var-get total-value-issued))
      (redeemed (var-get total-value-redeemed))
    )
    (if (is-eq issued u0)
      (ok u0)
      (ok (/ (* redeemed u10000) issued))
    )
  )
)

;; title: agricultural-voucher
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

