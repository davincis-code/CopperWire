
;; title: CopperWire
;; version: 1.0.0
;; summary: Synthetic Assets Protocol for Industrial Metals
;; description: Provides synthetic exposure to traditional industrial assets like copper through collateralized tokens

;; SIP-010 Fungible Token Standard Implementation
;; This contract implements the SIP-010 standard for fungible tokens

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_OWNER_ONLY (err u100))
(define-constant ERR_NOT_TOKEN_OWNER (err u101))
(define-constant ERR_INSUFFICIENT_BALANCE (err u102))
(define-constant ERR_INSUFFICIENT_COLLATERAL (err u103))
(define-constant ERR_INVALID_AMOUNT (err u104))
(define-constant ERR_ORACLE_NOT_AUTHORIZED (err u105))
(define-constant ERR_PRICE_TOO_OLD (err u106))
(define-constant ERR_POSITION_NOT_FOUND (err u107))
(define-constant ERR_LIQUIDATION_THRESHOLD_NOT_MET (err u108))

;; Token constants
(define-constant TOKEN_NAME "CopperWire Synthetic Copper")
(define-constant TOKEN_SYMBOL "synCU")
(define-constant TOKEN_DECIMALS u6)

;; Collateralization settings
(define-constant MIN_COLLATERAL_RATIO u150) ;; 150% minimum collateral ratio
(define-constant LIQUIDATION_RATIO u120) ;; 120% liquidation threshold
(define-constant LIQUIDATION_PENALTY u10) ;; 10% penalty for liquidation

;; Data variables
(define-data-var token-uri (optional (string-utf8 256)) none)
(define-data-var contract-owner principal CONTRACT_OWNER)
(define-data-var total-supply uint u0)
(define-data-var copper-price uint u0) ;; Price in micro-STX per ounce
(define-data-var price-last-updated uint u0)
(define-data-var max-price-age uint u3600) ;; 1 hour in seconds

;; Data maps
(define-map token-balances principal uint)
(define-map token-supplies principal uint)
(define-map approved-contracts principal bool)
(define-map authorized-oracles principal bool)

;; Collateral positions map
(define-map collateral-positions 
  principal 
  {
    stx-collateral: uint,
    synthetic-debt: uint,
    created-at: uint
  }
)

;; Position counter for unique IDs
(define-data-var position-counter uint u0)

;; SIP-010 Implementation

(define-public (transfer (amount uint) (from principal) (to principal) (memo (optional (buff 34))))
  (begin
    (asserts! (or (is-eq from tx-sender) (is-eq from contract-caller)) ERR_NOT_TOKEN_OWNER)
    (ft-transfer? synCU amount from to)
  )
)

(define-read-only (get-name)
  (ok TOKEN_NAME)
)

(define-read-only (get-symbol)
  (ok TOKEN_SYMBOL)
)

(define-read-only (get-decimals)
  (ok TOKEN_DECIMALS)
)

(define-read-only (get-balance (who principal))
  (ok (ft-get-balance synCU who))
)

(define-read-only (get-total-supply)
  (ok (ft-get-supply synCU))
)

(define-read-only (get-token-uri)
  (ok (var-get token-uri))
)

;; Define the fungible token
(define-fungible-token synCU)

;; Oracle Functions

(define-public (add-authorized-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_OWNER_ONLY)
    (ok (map-set authorized-oracles oracle true))
  )
)

(define-public (remove-authorized-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_OWNER_ONLY)
    (ok (map-delete authorized-oracles oracle))
  )
)

(define-public (update-copper-price (new-price uint))
  (begin
    (asserts! (default-to false (map-get? authorized-oracles tx-sender)) ERR_ORACLE_NOT_AUTHORIZED)
    (asserts! (> new-price u0) ERR_INVALID_AMOUNT)
    (var-set copper-price new-price)
    (var-set price-last-updated block-height)
    (ok new-price)
  )
)

;; Core Functions

(define-public (open-position (stx-amount uint))
  (let (
    (current-price (var-get copper-price))
    (price-age (- block-height (var-get price-last-updated)))
    (max-synthetic-amount (/ (* stx-amount u100) MIN_COLLATERAL_RATIO))
    (synthetic-amount (/ (* max-synthetic-amount current-price) u1000000)) ;; Convert to token units
  )
    ;; Validate inputs
    (asserts! (> stx-amount u0) ERR_INVALID_AMOUNT)
    (asserts! (> current-price u0) ERR_INVALID_AMOUNT)
    (asserts! (<= price-age (var-get max-price-age)) ERR_PRICE_TOO_OLD)
    
    ;; Transfer STX collateral from sender
    (try! (stx-transfer? stx-amount tx-sender (as-contract tx-sender)))
    
    ;; Create or update position
    (match (map-get? collateral-positions tx-sender)
      existing-position
        (map-set collateral-positions tx-sender {
          stx-collateral: (+ (get stx-collateral existing-position) stx-amount),
          synthetic-debt: (+ (get synthetic-debt existing-position) synthetic-amount),
          created-at: (get created-at existing-position)
        })
      (map-set collateral-positions tx-sender {
        stx-collateral: stx-amount,
        synthetic-debt: synthetic-amount,
        created-at: block-height
      })
    )
    
    ;; Mint synthetic tokens
    (try! (ft-mint? synCU synthetic-amount tx-sender))
    
    (ok synthetic-amount)
  )
)

(define-public (close-position (synthetic-amount uint))
  (let (
    (position (unwrap! (map-get? collateral-positions tx-sender) ERR_POSITION_NOT_FOUND))
    (current-debt (get synthetic-debt position))
    (current-collateral (get stx-collateral position))
    (collateral-to-return (/ (* current-collateral synthetic-amount) current-debt))
  )
    ;; Validate inputs
    (asserts! (> synthetic-amount u0) ERR_INVALID_AMOUNT)
    (asserts! (<= synthetic-amount current-debt) ERR_INSUFFICIENT_BALANCE)
    
    ;; Burn synthetic tokens
    (try! (ft-burn? synCU synthetic-amount tx-sender))
    
    ;; Update position
    (if (is-eq synthetic-amount current-debt)
      ;; Closing entire position
      (begin
        (map-delete collateral-positions tx-sender)
        (try! (as-contract (stx-transfer? current-collateral tx-sender tx-sender)))
      )
      ;; Partial close
      (begin
        (map-set collateral-positions tx-sender {
          stx-collateral: (- current-collateral collateral-to-return),
          synthetic-debt: (- current-debt synthetic-amount),
          created-at: (get created-at position)
        })
        (try! (as-contract (stx-transfer? collateral-to-return tx-sender tx-sender)))
      )
    )
    
    (ok collateral-to-return)
  )
)

(define-public (add-collateral (stx-amount uint))
  (let (
    (position (unwrap! (map-get? collateral-positions tx-sender) ERR_POSITION_NOT_FOUND))
  )
    (asserts! (> stx-amount u0) ERR_INVALID_AMOUNT)
    
    ;; Transfer additional STX collateral
    (try! (stx-transfer? stx-amount tx-sender (as-contract tx-sender)))
    
    ;; Update position
    (map-set collateral-positions tx-sender {
      stx-collateral: (+ (get stx-collateral position) stx-amount),
      synthetic-debt: (get synthetic-debt position),
      created-at: (get created-at position)
    })
    
    (ok true)
  )
)

(define-public (liquidate-position (user principal))
  (let (
    (position (unwrap! (map-get? collateral-positions user) ERR_POSITION_NOT_FOUND))
    (current-price (var-get copper-price))
    (price-age (- block-height (var-get price-last-updated)))
    (collateral-value (* (get stx-collateral position) current-price))
    (debt-value (* (get synthetic-debt position) u1000000))
    (collateral-ratio (/ (* collateral-value u100) debt-value))
    (penalty-amount (/ (* (get stx-collateral position) LIQUIDATION_PENALTY) u100))
    (liquidator-reward penalty-amount)
    (remaining-collateral (- (get stx-collateral position) penalty-amount))
  )
    ;; Validate liquidation conditions
    (asserts! (<= price-age (var-get max-price-age)) ERR_PRICE_TOO_OLD)
    (asserts! (< collateral-ratio LIQUIDATION_RATIO) ERR_LIQUIDATION_THRESHOLD_NOT_MET)
    
    ;; Burn the debt tokens (liquidator must have them)
    (try! (ft-burn? synCU (get synthetic-debt position) tx-sender))
    
    ;; Transfer liquidation reward to liquidator
    (try! (as-contract (stx-transfer? liquidator-reward tx-sender tx-sender)))
    
    ;; Return remaining collateral to position owner
    (try! (as-contract (stx-transfer? remaining-collateral tx-sender user)))
    
    ;; Remove position
    (map-delete collateral-positions user)
    
    (ok {
      liquidated-debt: (get synthetic-debt position),
      liquidator-reward: liquidator-reward,
      returned-collateral: remaining-collateral
    })
  )
)

;; Read-only functions

(define-read-only (get-position (user principal))
  (map-get? collateral-positions user)
)

(define-read-only (get-copper-price)
  {
    price: (var-get copper-price),
    last-updated: (var-get price-last-updated),
    age: (- block-height (var-get price-last-updated))
  }
)

(define-read-only (calculate-collateral-ratio (user principal))
  (match (map-get? collateral-positions user)
    position
      (let (
        (current-price (var-get copper-price))
        (collateral-value (* (get stx-collateral position) current-price))
        (debt-value (* (get synthetic-debt position) u1000000))
      )
        (if (> debt-value u0)
          (some (/ (* collateral-value u100) debt-value))
          none
        )
      )
    none
  )
)

(define-read-only (is-position-liquidatable (user principal))
  (match (calculate-collateral-ratio user)
    ratio (< ratio LIQUIDATION_RATIO)
    false
  )
)

(define-read-only (get-max-synthetic-amount (stx-collateral uint))
  (let (
    (current-price (var-get copper-price))
    (max-value (/ (* stx-collateral u100) MIN_COLLATERAL_RATIO))
  )
    (/ (* max-value current-price) u1000000)
  )
)

;; Admin functions

(define-public (set-contract-owner (new-owner principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_OWNER_ONLY)
    (var-set contract-owner new-owner)
    (ok true)
  )
)

(define-public (set-token-uri (new-uri (optional (string-utf8 256))))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_OWNER_ONLY)
    (var-set token-uri new-uri)
    (ok true)
  )
)

(define-public (emergency-pause)
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_OWNER_ONLY)
    ;; Emergency pause functionality can be implemented here
    (ok true)
  )
)

;; Initialize contract
(begin
  ;; Set initial authorized oracle to contract owner
  (map-set authorized-oracles CONTRACT_OWNER true)
)
