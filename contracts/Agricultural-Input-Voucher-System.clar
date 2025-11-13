(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-VOUCHER-NOT-FOUND (err u101))
(define-constant ERR-VOUCHER-EXPIRED (err u102))
(define-constant ERR-VOUCHER-ALREADY-REDEEMED (err u103))
(define-constant ERR-INSUFFICIENT-BALANCE (err u104))
(define-constant ERR-NGO-NOT-REGISTERED (err u105))
(define-constant ERR-ALREADY-REGISTERED (err u106))
(define-constant ERR-INVALID-AMOUNT (err u107))

(define-constant ERR-TRANSFER-NOT-ALLOWED (err u108))
(define-constant ERR-TRANSFER-LIMIT-REACHED (err u109))
(define-constant ERR-CANNOT-TRANSFER-TO-SELF (err u110))
(define-constant MAX-TRANSFERS-PER-VOUCHER u3)

(define-constant ERR-BATCH-TOO-LARGE (err u111))
(define-constant ERR-EMPTY-BATCH (err u112))
(define-constant MAX-BATCH-SIZE u10)

(define-map registered-ngos principal bool)
(define-map ngo-balances principal uint)

(define-map vouchers
  { voucher-id: uint }
  {
    ngo: principal,
    beneficiary: (optional principal),
    voucher-type: (string-ascii 20),
    amount: uint,
    created-at: uint,
    expires-at: uint,
    redeemed: bool,
    redeemed-at: (optional uint)
  }
)

(define-data-var voucher-nonce uint u0)

(define-map redemption-history
  { beneficiary: principal, voucher-id: uint }
  {
    redeemed-at: uint,
    voucher-type: (string-ascii 20),
    amount: uint,
    ngo: principal
  }
)

(define-public (register-ngo)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (map-get? registered-ngos tx-sender)) ERR-ALREADY-REGISTERED)
    (map-set registered-ngos tx-sender true)
    (map-set ngo-balances tx-sender u0)
    (ok true)
  )
)

(define-public (add-ngo-funds (ngo principal) (amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (default-to false (map-get? registered-ngos ngo)) ERR-NGO-NOT-REGISTERED)
    (let ((current-balance (default-to u0 (map-get? ngo-balances ngo))))
      (map-set ngo-balances ngo (+ current-balance amount))
      (ok amount)
    )
  )
)

(define-public (create-voucher (voucher-type (string-ascii 20)) (amount uint) (validity-period uint))
  (let (
    (ngo tx-sender)
    (voucher-id (+ (var-get voucher-nonce) u1))
    (current-block stacks-block-height)
    (ngo-balance (default-to u0 (map-get? ngo-balances ngo)))
  )
    (asserts! (default-to false (map-get? registered-ngos ngo)) ERR-NGO-NOT-REGISTERED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (>= ngo-balance amount) ERR-INSUFFICIENT-BALANCE)
    
    (map-set ngo-balances ngo (- ngo-balance amount))
    (map-set vouchers { voucher-id: voucher-id }
      {
        ngo: ngo,
        beneficiary: none,
        voucher-type: voucher-type,
        amount: amount,
        created-at: current-block,
        expires-at: (+ current-block validity-period),
        redeemed: false,
        redeemed-at: none
      }
    )
    (var-set voucher-nonce voucher-id)
    (ok voucher-id)
  )
)

(define-public (distribute-voucher (voucher-id uint) (beneficiary principal))
  (let ((voucher (unwrap! (map-get? vouchers { voucher-id: voucher-id }) ERR-VOUCHER-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get ngo voucher)) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (get beneficiary voucher)) ERR-NOT-AUTHORIZED)
    
    (map-set vouchers { voucher-id: voucher-id }
      (merge voucher { beneficiary: (some beneficiary) })
    )
    (ok true)
  )
)

(define-public (redeem-voucher (voucher-id uint))
  (let (
    (voucher (unwrap! (map-get? vouchers { voucher-id: voucher-id }) ERR-VOUCHER-NOT-FOUND))
    (current-block stacks-block-height)
  )
    (asserts! (is-eq tx-sender (unwrap! (get beneficiary voucher) ERR-NOT-AUTHORIZED)) ERR-NOT-AUTHORIZED)
    (asserts! (not (get redeemed voucher)) ERR-VOUCHER-ALREADY-REDEEMED)
    (asserts! (< current-block (get expires-at voucher)) ERR-VOUCHER-EXPIRED)
    
    (map-set vouchers { voucher-id: voucher-id }
      (merge voucher { 
        redeemed: true, 
        redeemed-at: (some current-block) 
      })
    )
    
    (map-set redemption-history 
      { beneficiary: tx-sender, voucher-id: voucher-id }
      {
        redeemed-at: current-block,
        voucher-type: (get voucher-type voucher),
        amount: (get amount voucher),
        ngo: (get ngo voucher)
      }
    )
    (ok (get amount voucher))
  )
)

(define-read-only (get-voucher (voucher-id uint))
  (map-get? vouchers { voucher-id: voucher-id })
)

(define-read-only (is-ngo-registered (ngo principal))
  (default-to false (map-get? registered-ngos ngo))
)

(define-read-only (get-ngo-balance (ngo principal))
  (default-to u0 (map-get? ngo-balances ngo))
)

(define-read-only (get-voucher-count)
  (var-get voucher-nonce)
)

(define-read-only (get-redemption-history (beneficiary principal) (voucher-id uint))
  (map-get? redemption-history { beneficiary: beneficiary, voucher-id: voucher-id })
)

(define-read-only (is-voucher-valid (voucher-id uint))
  (match (map-get? vouchers { voucher-id: voucher-id })
    voucher (and
      (not (get redeemed voucher))
      (< stacks-block-height (get expires-at voucher))
      (is-some (get beneficiary voucher))
    )
    false
  )
)

(define-read-only (get-voucher-status (voucher-id uint))
  (match (map-get? vouchers { voucher-id: voucher-id })
    voucher 
      (if (get redeemed voucher)
        "redeemed"
        (if (>= stacks-block-height (get expires-at voucher))
          "expired"
          (if (is-some (get beneficiary voucher))
            "distributed"
            "created"
          )
        )
      )
    "not-found"
  )
)


(define-map voucher-transfer-count 
  { voucher-id: uint } 
  uint
)

(define-map transfer-history
  { voucher-id: uint, transfer-index: uint }
  {
    from: principal,
    to: principal,
    transferred-at: uint
  }
)

(define-public (transfer-voucher (voucher-id uint) (new-beneficiary principal))
  (let (
    (voucher (unwrap! (map-get? vouchers { voucher-id: voucher-id }) ERR-VOUCHER-NOT-FOUND))
    (current-block stacks-block-height)
    (transfer-count (default-to u0 (map-get? voucher-transfer-count { voucher-id: voucher-id })))
    (current-beneficiary (unwrap! (get beneficiary voucher) ERR-NOT-AUTHORIZED))
  )
    (asserts! (is-eq tx-sender current-beneficiary) ERR-NOT-AUTHORIZED)
    (asserts! (not (is-eq tx-sender new-beneficiary)) ERR-CANNOT-TRANSFER-TO-SELF)
    (asserts! (not (get redeemed voucher)) ERR-VOUCHER-ALREADY-REDEEMED)
    (asserts! (< current-block (get expires-at voucher)) ERR-VOUCHER-EXPIRED)
    (asserts! (< transfer-count MAX-TRANSFERS-PER-VOUCHER) ERR-TRANSFER-LIMIT-REACHED)
    
    (map-set vouchers { voucher-id: voucher-id }
      (merge voucher { beneficiary: (some new-beneficiary) })
    )
    
    (map-set transfer-history
      { voucher-id: voucher-id, transfer-index: transfer-count }
      {
        from: tx-sender,
        to: new-beneficiary,
        transferred-at: current-block
      }
    )
    
    (map-set voucher-transfer-count { voucher-id: voucher-id } (+ transfer-count u1))
    (ok true)
  )
)

(define-read-only (get-transfer-count (voucher-id uint))
  (default-to u0 (map-get? voucher-transfer-count { voucher-id: voucher-id }))
)

(define-read-only (get-transfer-record (voucher-id uint) (transfer-index uint))
  (map-get? transfer-history { voucher-id: voucher-id, transfer-index: transfer-index })
)

(define-read-only (can-transfer-voucher (voucher-id uint))
  (match (map-get? vouchers { voucher-id: voucher-id })
    voucher 
      (let ((transfer-count (default-to u0 (map-get? voucher-transfer-count { voucher-id: voucher-id }))))
        (and
          (not (get redeemed voucher))
          (< stacks-block-height (get expires-at voucher))
          (is-some (get beneficiary voucher))
          (< transfer-count MAX-TRANSFERS-PER-VOUCHER)
        )
      )
    false
  )
)

(define-map batch-redemptions
  { beneficiary: principal, batch-id: uint }
  {
    voucher-ids: (list 10 uint),
    total-amount: uint,
    redeemed-at: uint,
    voucher-count: uint
  }
)

(define-data-var batch-nonce uint u0)

(define-public (batch-redeem-vouchers (voucher-ids (list 10 uint)))
  (let (
    (current-block stacks-block-height)
    (batch-id (+ (var-get batch-nonce) u1))
    (list-length (len voucher-ids))
  )
    (asserts! (> list-length u0) ERR-EMPTY-BATCH)
    (asserts! (<= list-length MAX-BATCH-SIZE) ERR-BATCH-TOO-LARGE)
    
    (let ((total-redeemed (fold process-single-redemption voucher-ids (ok u0))))
      (match total-redeemed
        total-amount (begin
          (map-set batch-redemptions
            { beneficiary: tx-sender, batch-id: batch-id }
            {
              voucher-ids: voucher-ids,
              total-amount: total-amount,
              redeemed-at: current-block,
              voucher-count: list-length
            }
          )
          (var-set batch-nonce batch-id)
          (ok { batch-id: batch-id, total-amount: total-amount, count: list-length })
        )
        error-val (err error-val)
      )
    )
  )
)

(define-private (process-single-redemption (voucher-id uint) (acc-result (response uint uint)))
  (match acc-result
    accumulated-amount (match (redeem-voucher voucher-id)
      redeemed-amount (ok (+ accumulated-amount redeemed-amount))
      error-code (err error-code)
    )
    error-val (err error-val)
  )
)

(define-read-only (get-batch-redemption (beneficiary principal) (batch-id uint))
  (map-get? batch-redemptions { beneficiary: beneficiary, batch-id: batch-id })
)

(define-read-only (get-total-batches)
  (var-get batch-nonce)
)