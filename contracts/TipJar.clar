;; TipJar - Decentralized Tipping Protocol for Salons
;; Allows customers to tip stylists in STX with automatic distribution

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-UNAUTHORIZED (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-INACTIVE (err u104))
(define-constant ERR-ALREADY-EXISTS (err u105))
(define-constant ERR-INVALID-PERCENTAGE (err u106))
(define-constant ERR-TRANSFER-FAILED (err u107))
;; Added new error constant for invalid input validation
(define-constant ERR-INVALID-INPUT (err u108))

;; Data Variables
(define-data-var platform-fee-rate uint u250) ;; 2.5% in basis points
(define-data-var next-salon-id uint u1)
(define-data-var next-stylist-id uint u1)

;; Data Maps
(define-map salons 
  { salon-id: uint }
  { 
    owner: principal,
    name: (string-ascii 50),
    active: bool
  }
)

(define-map stylists
  { stylist-id: uint }
  {
    salon-id: uint,
    address: principal,
    name: (string-ascii 50),
    tip-percentage: uint, ;; basis points (10000 = 100%)
    active: bool
  }
)

(define-map salon-tips
  { salon-id: uint }
  { total-tips: uint }
)

(define-map stylist-tips
  { stylist-id: uint }
  { total-tips: uint }
)

;; Read-only functions
(define-read-only (get-salon (salon-id uint))
  (map-get? salons { salon-id: salon-id })
)

(define-read-only (get-stylist (stylist-id uint))
  (map-get? stylists { stylist-id: stylist-id })
)

(define-read-only (get-salon-tips (salon-id uint))
  (default-to u0 (get total-tips (map-get? salon-tips { salon-id: salon-id })))
)

(define-read-only (get-stylist-tips (stylist-id uint))
  (default-to u0 (get total-tips (map-get? stylist-tips { stylist-id: stylist-id })))
)

(define-read-only (get-platform-fee-rate)
  (var-get platform-fee-rate)
)

(define-read-only (calculate-platform-fee (amount uint))
  (/ (* amount (var-get platform-fee-rate)) u10000)
)

;; Private functions
(define-private (is-salon-owner (salon-id uint) (caller principal))
  (match (map-get? salons { salon-id: salon-id })
    salon-data (is-eq (get owner salon-data) caller)
    false
  )
)

(define-private (is-salon-active (salon-id uint))
  (match (map-get? salons { salon-id: salon-id })
    salon-data (get active salon-data)
    false
  )
)

(define-private (is-stylist-active (stylist-id uint))
  (match (map-get? stylists { stylist-id: stylist-id })
    stylist-data (get active stylist-data)
    false
  )
)

;; Added input validation helper functions
(define-private (is-valid-name (name (string-ascii 50)))
  (and (> (len name) u0) (<= (len name) u50))
)

(define-private (is-valid-principal (address principal))
  (not (is-eq address 'SP000000000000000000002Q6VF78))
)

(define-private (is-valid-stylist-id (stylist-id uint))
  (< stylist-id (var-get next-stylist-id))
)

;; Public functions
(define-public (register-salon (name (string-ascii 50)))
  (begin
    ;; Added input validation for salon name
    (asserts! (is-valid-name name) ERR-INVALID-INPUT)
    (let ((salon-id (var-get next-salon-id)))
      (map-set salons 
        { salon-id: salon-id }
        {
          owner: tx-sender,
          name: name,
          active: true
        }
      )
      (map-set salon-tips { salon-id: salon-id } { total-tips: u0 })
      (var-set next-salon-id (+ salon-id u1))
      (ok salon-id)
    )
  )
)

(define-public (add-stylist (salon-id uint) (stylist-address principal) (name (string-ascii 50)) (tip-percentage uint))
  (begin
    (asserts! (is-salon-owner salon-id tx-sender) ERR-UNAUTHORIZED)
    (asserts! (is-salon-active salon-id) ERR-INACTIVE)
    (asserts! (<= tip-percentage u10000) ERR-INVALID-PERCENTAGE)
    ;; Added input validation for stylist address and name
    (asserts! (is-valid-principal stylist-address) ERR-INVALID-INPUT)
    (asserts! (is-valid-name name) ERR-INVALID-INPUT)
    (let ((stylist-id (var-get next-stylist-id)))
      (map-set stylists
        { stylist-id: stylist-id }
        {
          salon-id: salon-id,
          address: stylist-address,
          name: name,
          tip-percentage: tip-percentage,
          active: true
        }
      )
      (map-set stylist-tips { stylist-id: stylist-id } { total-tips: u0 })
      (var-set next-stylist-id (+ stylist-id u1))
      (ok stylist-id)
    )
  )
)

(define-public (tip-stylist (salon-id uint) (stylist-id uint) (amount uint))
  (let (
    (platform-fee (calculate-platform-fee amount))
    (net-amount (- amount platform-fee))
  )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (is-salon-active salon-id) ERR-INACTIVE)
    (asserts! (is-stylist-active stylist-id) ERR-INACTIVE)

    (match (map-get? stylists { stylist-id: stylist-id })
      stylist-data
      (begin
        (asserts! (is-eq (get salon-id stylist-data) salon-id) ERR-NOT-FOUND)

        ;; Transfer platform fee to contract owner
        (try! (stx-transfer? platform-fee tx-sender CONTRACT-OWNER))

        ;; Transfer tip to stylist
        (try! (stx-transfer? net-amount tx-sender (get address stylist-data)))

        ;; Update tip totals
        (map-set stylist-tips 
          { stylist-id: stylist-id }
          { total-tips: (+ (get-stylist-tips stylist-id) net-amount) }
        )
        (map-set salon-tips
          { salon-id: salon-id }
          { total-tips: (+ (get-salon-tips salon-id) net-amount) }
        )

        (ok net-amount)
      )
      ERR-NOT-FOUND
    )
  )
)

(define-public (tip-salon (salon-id uint) (amount uint) (stylist-ids (list 10 uint)))
  (let (
    (platform-fee (calculate-platform-fee amount))
    (net-amount (- amount platform-fee))
    (num-stylists (len stylist-ids))
    (amount-per-stylist (/ net-amount num-stylists))
  )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (> num-stylists u0) ERR-INVALID-AMOUNT)
    (asserts! (is-salon-active salon-id) ERR-INACTIVE)

    ;; Transfer platform fee to contract owner
    (try! (stx-transfer? platform-fee tx-sender CONTRACT-OWNER))

    ;; Distribute tips to stylists
    (try! (fold distribute-tip-to-stylist stylist-ids (ok { salon-id: salon-id, amount: amount-per-stylist })))

    ;; Update salon tip total
    (map-set salon-tips
      { salon-id: salon-id }
      { total-tips: (+ (get-salon-tips salon-id) net-amount) }
    )

    (ok net-amount)
  )
)

(define-private (distribute-tip-to-stylist (stylist-id uint) (prev-result (response { salon-id: uint, amount: uint } uint)))
  (match prev-result
    success-data
    (match (map-get? stylists { stylist-id: stylist-id })
      stylist-data
      (begin
        (asserts! (is-eq (get salon-id stylist-data) (get salon-id success-data)) ERR-NOT-FOUND)
        (asserts! (is-stylist-active stylist-id) ERR-INACTIVE)

        ;; Transfer tip to stylist
        (try! (stx-transfer? (get amount success-data) tx-sender (get address stylist-data)))

        ;; Update stylist tip total
        (map-set stylist-tips 
          { stylist-id: stylist-id }
          { total-tips: (+ (get-stylist-tips stylist-id) (get amount success-data)) }
        )

        (ok success-data)
      )
      ERR-NOT-FOUND
    )
    err-val (err err-val)
  )
)

(define-public (set-stylist-status (salon-id uint) (stylist-id uint) (active bool))
  (begin
    (asserts! (is-salon-owner salon-id tx-sender) ERR-UNAUTHORIZED)
    ;; Added input validation for stylist-id
    (asserts! (is-valid-stylist-id stylist-id) ERR-INVALID-INPUT)
    (match (map-get? stylists { stylist-id: stylist-id })
      stylist-data
      (begin
        (asserts! (is-eq (get salon-id stylist-data) salon-id) ERR-NOT-FOUND)
        (map-set stylists
          { stylist-id: stylist-id }
          (merge stylist-data { active: active })
        )
        (ok true)
      )
      ERR-NOT-FOUND
    )
  )
)

(define-public (set-salon-status (salon-id uint) (active bool))
  (begin
    (asserts! (is-salon-owner salon-id tx-sender) ERR-UNAUTHORIZED)
    (match (map-get? salons { salon-id: salon-id })
      salon-data
      (begin
        (map-set salons
          { salon-id: salon-id }
          (merge salon-data { active: active })
        )
        (ok true)
      )
      ERR-NOT-FOUND
    )
  )
)

(define-public (set-platform-fee-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
    (asserts! (<= new-rate u1000) ERR-INVALID-PERCENTAGE) ;; Max 10%
    (var-set platform-fee-rate new-rate)
    (ok true)
  )
)
