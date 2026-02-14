;; BitPeg - Bitcoin-Backed Stablecoin Protocol

(define-constant CONTRACT-OWNER tx-sender)
(define-constant MIN-COLLATERAL-RATIO u15000)
(define-constant LIQUIDATION-RATIO u13000)
(define-constant LIQUIDATION-PENALTY u1000)
(define-constant PRECISION u10000)

(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INSUFFICIENT-COLLATERAL (err u101))
(define-constant ERR-VAULT-NOT-FOUND (err u102))
(define-constant ERR-INSUFFICIENT-BALANCE (err u103))
(define-constant ERR-INVALID-AMOUNT (err u104))
(define-constant ERR-VAULT-UNHEALTHY (err u105))
(define-constant ERR-NOT-LIQUIDATABLE (err u106))

(define-map vaults
  { owner: principal }
  {
    collateral: uint,
    bitpeg-minted: uint,
    is-active: bool
  }
)

(define-map stablecoin-balances principal uint)

(define-data-var total-bitpeg-supply uint u0)
(define-data-var total-collateral uint u0)
(define-data-var btc-price uint u50000)

(define-private (get-collateral-ratio (collateral uint) (debt uint))
  (if (is-eq debt u0)
    u0
    (/ (* collateral PRECISION) debt)
  )
)

(define-read-only (get-vault (owner principal))
  (map-get? vaults { owner: owner })
)

(define-read-only (get-balance (owner principal))
  (default-to u0 (map-get? stablecoin-balances owner))
)

(define-read-only (get-total-supply)
  (var-get total-bitpeg-supply)
)

(define-read-only (get-btc-price)
  (var-get btc-price)
)

(define-public (deposit-collateral (amount uint))
  (let
    (
      (sender tx-sender)
      (current-vault (default-to { collateral: u0, bitpeg-minted: u0, is-active: false } (map-get? vaults { owner: sender })))
    )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (try! (stx-transfer? amount sender (as-contract tx-sender)))
    (map-set vaults
      { owner: sender }
      {
        collateral: (+ (get collateral current-vault) amount),
        bitpeg-minted: (get bitpeg-minted current-vault),
        is-active: true
      }
    )
    (var-set total-collateral (+ (var-get total-collateral) amount))
    (ok true)
  )
)

(define-public (mint-bitpeg (amount uint))
  (let
    (
      (sender tx-sender)
      (vault (unwrap! (map-get? vaults { owner: sender }) ERR-VAULT-NOT-FOUND))
      (new-debt (+ (get bitpeg-minted vault) amount))
      (collateral (get collateral vault))
      (ratio (get-collateral-ratio collateral new-debt))
    )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (>= ratio MIN-COLLATERAL-RATIO) ERR-INSUFFICIENT-COLLATERAL)
    (map-set vaults
      { owner: sender }
      {
        collateral: collateral,
        bitpeg-minted: new-debt,
        is-active: true
      }
    )
    (map-set stablecoin-balances sender (+ (get-balance sender) amount))
    (var-set total-bitpeg-supply (+ (var-get total-bitpeg-supply) amount))
    (ok true)
  )
)

(define-public (burn-bitpeg (amount uint))
  (let
    (
      (sender tx-sender)
      (vault (unwrap! (map-get? vaults { owner: sender }) ERR-VAULT-NOT-FOUND))
      (current-debt (get bitpeg-minted vault))
      (sender-balance (get-balance sender))
    )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (<= amount sender-balance) ERR-INSUFFICIENT-BALANCE)
    (asserts! (<= amount current-debt) ERR-INSUFFICIENT-BALANCE)
    (map-set vaults
      { owner: sender }
      {
        collateral: (get collateral vault),
        bitpeg-minted: (- current-debt amount),
        is-active: true
      }
    )
    (map-set stablecoin-balances sender (- sender-balance amount))
    (var-set total-bitpeg-supply (- (var-get total-bitpeg-supply) amount))
    (ok true)
  )
)

(define-public (withdraw-collateral (amount uint))
  (let
    (
      (sender tx-sender)
      (vault (unwrap! (map-get? vaults { owner: sender }) ERR-VAULT-NOT-FOUND))
      (current-collateral (get collateral vault))
      (debt (get bitpeg-minted vault))
      (new-collateral (- current-collateral amount))
      (new-ratio (get-collateral-ratio new-collateral debt))
    )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (<= amount current-collateral) ERR-INSUFFICIENT-BALANCE)
    (asserts! (or (is-eq debt u0) (>= new-ratio MIN-COLLATERAL-RATIO)) ERR-VAULT-UNHEALTHY)
    (map-set vaults
      { owner: sender }
      {
        collateral: new-collateral,
        bitpeg-minted: debt,
        is-active: true
      }
    )
    (var-set total-collateral (- (var-get total-collateral) amount))
    (as-contract (stx-transfer? amount tx-sender sender))
  )
)

(define-public (liquidate (vault-owner principal) (debt-amount uint))
  (let
    (
      (sender tx-sender)
      (vault (unwrap! (map-get? vaults { owner: vault-owner }) ERR-VAULT-NOT-FOUND))
      (collateral (get collateral vault))
      (debt (get bitpeg-minted vault))
      (ratio (get-collateral-ratio collateral debt))
      (sender-balance (get-balance sender))
      (collateral-to-seize (+ debt-amount (/ (* debt-amount LIQUIDATION-PENALTY) PRECISION)))
    )
    (asserts! (> debt-amount u0) ERR-INVALID-AMOUNT)
    (asserts! (<= debt-amount debt) ERR-INVALID-AMOUNT)
    (asserts! (< ratio LIQUIDATION-RATIO) ERR-NOT-LIQUIDATABLE)
    (asserts! (>= sender-balance debt-amount) ERR-INSUFFICIENT-BALANCE)
    (map-set stablecoin-balances sender (- sender-balance debt-amount))
    (var-set total-bitpeg-supply (- (var-get total-bitpeg-supply) debt-amount))
    (map-set vaults
      { owner: vault-owner }
      {
        collateral: (- collateral collateral-to-seize),
        bitpeg-minted: (- debt debt-amount),
        is-active: true
      }
    )
    (var-set total-collateral (- (var-get total-collateral) collateral-to-seize))
    (as-contract (stx-transfer? collateral-to-seize tx-sender sender))
  )
)

(define-public (transfer (amount uint) (recipient principal))
  (let
    (
      (sender tx-sender)
      (sender-balance (get-balance sender))
    )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (>= sender-balance amount) ERR-INSUFFICIENT-BALANCE)
    (map-set stablecoin-balances sender (- sender-balance amount))
    (map-set stablecoin-balances recipient (+ (get-balance recipient) amount))
    (ok true)
  )
)

(define-public (update-btc-price (new-price uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set btc-price new-price)
    (ok true)
  )
)