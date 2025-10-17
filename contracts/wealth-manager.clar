(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-insufficient-balance (err u103))

(define-map client-portfolios
  { client: principal }
  {
    total-value: uint,
    risk-level: (string-ascii 10),
    rebalance-threshold: uint,
    last-rebalanced: uint
  }
)

(define-map asset-allocations
  { client: principal, asset-type: (string-ascii 20) }
  {
    target-percentage: uint,
    current-value: uint,
    current-percentage: uint
  }
)

(define-map advisory-fees
  { client: principal }
  {
    annual-fee-rate: uint,
    last-charged: uint,
    total-fees-paid: uint
  }
)

(define-public (create-portfolio (client principal) (initial-value uint) (risk-level (string-ascii 10)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> initial-value u0) err-invalid-amount)
    (map-set client-portfolios
      { client: client }
      {
        total-value: initial-value,
        risk-level: risk-level,
        rebalance-threshold: u5,
        last-rebalanced: stacks-block-height
      }
    )
    (ok true)
  )
)

(define-public (set-asset-allocation (client principal) (asset-type (string-ascii 20)) (target-percentage uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= target-percentage u100) err-invalid-amount)
    (map-set asset-allocations
      { client: client, asset-type: asset-type }
      {
        target-percentage: target-percentage,
        current-value: u0,
        current-percentage: u0
      }
    )
    (ok true)
  )
)

(define-public (update-portfolio-value (client principal) (new-value uint))
  (let (
    (portfolio (unwrap! (map-get? client-portfolios { client: client }) err-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-value u0) err-invalid-amount)
    (map-set client-portfolios
      { client: client }
      (merge portfolio { total-value: new-value })
    )
    (ok true)
  )
)

(define-public (trigger-rebalancing (client principal))
  (let (
    (portfolio (unwrap! (map-get? client-portfolios { client: client }) err-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set client-portfolios
      { client: client }
      (merge portfolio { last-rebalanced: stacks-block-height })
    )
    (ok true)
  )
)

(define-public (charge-advisory-fee (client principal) (fee-amount uint))
  (let (
    (current-fees (default-to
      { annual-fee-rate: u100, last-charged: u0, total-fees-paid: u0 }
      (map-get? advisory-fees { client: client })
    ))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> fee-amount u0) err-invalid-amount)
    (map-set advisory-fees
      { client: client }
      {
        annual-fee-rate: (get annual-fee-rate current-fees),
        last-charged: stacks-block-height,
        total-fees-paid: (+ (get total-fees-paid current-fees) fee-amount)
      }
    )
    (ok true)
  )
)

(define-read-only (get-portfolio (client principal))
  (map-get? client-portfolios { client: client })
)

(define-read-only (get-asset-allocation (client principal) (asset-type (string-ascii 20)))
  (map-get? asset-allocations { client: client, asset-type: asset-type })
)

(define-read-only (get-advisory-fees (client principal))
  (map-get? advisory-fees { client: client })
)
