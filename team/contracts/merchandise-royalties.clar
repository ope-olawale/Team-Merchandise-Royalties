;; Team Merchandise Royalties Smart Contract
;; Manages revenue tracking, member allocations, and automated distributions

;; Define Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-INVALID-MEMBER (err u402))
(define-constant ERR-INSUFFICIENT-BALANCE (err u403))
(define-constant ERR-INVALID-AMOUNT (err u404))
(define-constant ERR-MEMBER-EXISTS (err u405))
(define-constant ERR-MEMBER-NOT-FOUND (err u406))
(define-constant ERR-INVALID-PERCENTAGE (err u407))
(define-constant ERR-PERCENTAGE-OVERFLOW (err u408))
(define-constant ERR-INVALID-PRODUCT (err u409))
(define-constant ONE-HUNDRED u100)
(define-constant MIN-DISTRIBUTION u1)
(define-constant MAX-PRODUCT-LEN u64)

;; Define Data Structures
(define-map members {member: principal} {percentage: uint, claimed: uint})
(define-map revenue {id: uint} {amount: uint, timestamp: uint, product: (string-ascii 64)})
(define-data-var member-list (list 50 principal) (list))
(define-data-var total-revenue uint u0)
(define-data-var revenue-count uint u0)
(define-data-var contract-balance uint u0)

;; Read-only Functions

(define-read-only (get-member-info (member principal))
  (map-get? members {member: member})
)

(define-read-only (get-total-revenue)
  (ok (var-get total-revenue))
)

(define-read-only (get-member-list)
  (ok (var-get member-list))
)

(define-read-only (calculate-member-share (member principal) (revenue-amount uint))
  (let ((member-data (map-get? members {member: member})))
    (if (is-some member-data)
      (let ((percentage (get percentage (unwrap-panic member-data))))
        (ok (/ (* revenue-amount percentage) ONE-HUNDRED))
      )
      ERR-MEMBER-NOT-FOUND
    )
  )
)

(define-read-only (get-contract-balance)
  (ok (var-get contract-balance))
)

(define-read-only (get-revenue-record (id uint))
  (ok (map-get? revenue {id: id}))
)

;; Admin Functions

;; Added comprehensive validation for all untrusted inputs before map operations
(define-public (add-member (member principal) (percentage uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    ;; Validate percentage bounds before storing
    (asserts! (> percentage u0) ERR-INVALID-PERCENTAGE)
    (asserts! (<= percentage ONE-HUNDRED) ERR-INVALID-PERCENTAGE)
    ;; Verify member doesn't already exist
    (asserts! (is-none (map-get? members {member: member})) ERR-MEMBER-EXISTS)
    
    (let ((current-total (fold add-percentages (var-get member-list) u0)))
      ;; Validate total percentages won't overflow
      (asserts! (<= (+ current-total percentage) ONE-HUNDRED) ERR-PERCENTAGE-OVERFLOW)
      ;; Now safely store validated data
      (map-set members {member: member} {percentage: percentage, claimed: u0})
      (var-set member-list (unwrap! (as-max-len? (append (var-get member-list) member) u50) ERR-INVALID-MEMBER))
      (ok true)
    )
  )
)

;; Added pre-validation of member existence and percentage bounds
(define-public (update-member-percentage (member principal) (new-percentage uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    ;; Validate new percentage before using
    (asserts! (> new-percentage u0) ERR-INVALID-PERCENTAGE)
    (asserts! (<= new-percentage ONE-HUNDRED) ERR-INVALID-PERCENTAGE)
    ;; Verify member exists
    (asserts! (is-some (map-get? members {member: member})) ERR-MEMBER-NOT-FOUND)
    
    (let ((member-data (unwrap-panic (map-get? members {member: member})))
          (old-percentage (get percentage (unwrap-panic (map-get? members {member: member})))))
      (let ((current-total (fold add-percentages (var-get member-list) u0)))
        ;; Validate total percentages after update
        (asserts! 
          (<= (+ (- current-total old-percentage) new-percentage) ONE-HUNDRED) 
          ERR-PERCENTAGE-OVERFLOW
        )
        ;; Now safely update with validated data
        (map-set members {member: member} {percentage: new-percentage, claimed: (get claimed member-data)})
        (ok true)
      )
    )
  )
)

;; Added member existence check before map-delete operation
(define-public (remove-member (member principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    ;; Verify member exists before attempting deletion
    (asserts! (is-some (map-get? members {member: member})) ERR-MEMBER-NOT-FOUND)
    (map-delete members {member: member})
    (ok true)
  )
)

;; Revenue and Distribution Functions

;; Added validation for product string before storing
(define-public (record-revenue (amount uint) (product (string-ascii 64)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    ;; Validate amount is positive
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    ;; Validate product string is not empty
    (asserts! (> (len product) u0) ERR-INVALID-PRODUCT)
    
    (let ((revenue-id (var-get revenue-count)))
      (map-set revenue {id: revenue-id} {amount: amount, timestamp: block-height, product: product})
      (var-set total-revenue (+ (var-get total-revenue) amount))
      (var-set contract-balance (+ (var-get contract-balance) amount))
      (var-set revenue-count (+ revenue-id u1))
      (ok revenue-id)
    )
  )
)

(define-public (distribute-royalties)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (> (var-get contract-balance) u0) ERR-INSUFFICIENT-BALANCE)
    (let ((balance (var-get contract-balance)))
      (var-set contract-balance u0)
      (ok balance)
    )
  )
)

(define-public (claim-royalties)
  (let ((member-data (unwrap! (map-get? members {member: tx-sender}) ERR-MEMBER-NOT-FOUND))
        (share (/ (* (var-get contract-balance) (get percentage member-data)) ONE-HUNDRED)))
    (begin
      (asserts! (>= share MIN-DISTRIBUTION) ERR-INSUFFICIENT-BALANCE)
      (map-set members 
        {member: tx-sender} 
        {percentage: (get percentage member-data), claimed: (+ (get claimed member-data) share)}
      )
      (var-set contract-balance (- (var-get contract-balance) share))
      (ok share)
    )
  )
)

;; Helper Functions

(define-private (add-percentages (member principal) (total uint))
  (match (map-get? members {member: member})
    member-data (+ total (get percentage member-data))
    total
  )
)
