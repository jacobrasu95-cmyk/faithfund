;; title: church-treasury
;; version: 1.0.0
;; summary: Blockchain Church Treasury for transparent donations and aid distribution
;; description: A smart contract system for managing church finances with donation tracking,
;;              aid request management, and transparent fund distribution to members in need.

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u401))
(define-constant ERR-ALREADY-REGISTERED (err u402))
(define-constant ERR-NOT-REGISTERED (err u403))
(define-constant ERR-INSUFFICIENT-FUNDS (err u404))
(define-constant ERR-INVALID-AMOUNT (err u405))
(define-constant ERR-REQUEST-NOT-FOUND (err u406))
(define-constant ERR-REQUEST-ALREADY-PROCESSED (err u407))
(define-constant ERR-INVALID-STATUS (err u408))
(define-constant ERR-CANNOT-REQUEST-FOR-SELF (err u409))
(define-constant ERR-EMPTY-PURPOSE (err u410))

;; Status constants for aid requests
(define-constant STATUS-PENDING u0)
(define-constant STATUS-APPROVED u1)
(define-constant STATUS-DENIED u2)
(define-constant STATUS-DISTRIBUTED u3)

;; Contract owner (deployer becomes first admin)
(define-data-var contract-owner principal tx-sender)

;; Treasury balance tracking
(define-data-var total-donated uint u0)
(define-data-var total-distributed uint u0)
(define-data-var treasury-balance uint u0)

;; Request ID counter
(define-data-var next-request-id uint u1)

;; Maps for data storage

;; Church members registry
(define-map members principal {
  registered-at: uint,
  is-active: bool
})

;; Administrative permissions
(define-map admins principal {
  added-at: uint,
  added-by: principal,
  is-active: bool
})

;; Donation records
(define-map donations uint {
  donor: principal,
  amount: uint,
  timestamp: uint,
  purpose: (optional (string-ascii 200))
})

;; Aid request records
(define-map aid-requests uint {
  requester: principal,
  recipient: principal,
  amount: uint,
  purpose: (string-ascii 500),
  status: uint,
  requested-at: uint,
  processed-at: (optional uint),
  processed-by: (optional principal)
})

;; Donation counter for unique IDs
(define-data-var next-donation-id uint u1)

;; Events for transparency and logging
(define-private (log-donation (donation-id uint) (donor principal) (amount uint))
  (print {
    event: "donation",
    donation-id: donation-id,
    donor: donor,
    amount: amount,
    timestamp: burn-block-height
  }))

(define-private (log-aid-request (request-id uint) (requester principal) (recipient principal) (amount uint))
  (print {
    event: "aid-request",
    request-id: request-id,
    requester: requester,
    recipient: recipient,
    amount: amount,
    timestamp: burn-block-height
  }))

(define-private (log-aid-decision (request-id uint) (admin principal) (decision (string-ascii 20)))
  (print {
    event: "aid-decision",
    request-id: request-id,
    admin: admin,
    decision: decision,
    timestamp: burn-block-height
  }))

;; Initialize contract owner as first admin
(map-set admins tx-sender {
  added-at: burn-block-height,
  added-by: tx-sender,
  is-active: true
})

;; Public Functions

;; Register as a church member
(define-public (register-member)
  (let ((member-exists (map-get? members tx-sender)))
    (if (is-some member-exists)
      ERR-ALREADY-REGISTERED
      (begin
        (map-set members tx-sender {
          registered-at: burn-block-height,
          is-active: true
        })
        (ok true)))))

;; Admin function to add other admins
(define-public (add-admin (new-admin principal))
  (let ((caller-admin (map-get? admins tx-sender)))
    (if (and (is-some caller-admin) 
             (get is-active (unwrap! caller-admin ERR-NOT-AUTHORIZED)))
      (begin
        (map-set admins new-admin {
          added-at: burn-block-height,
          added-by: tx-sender,
          is-active: true
        })
        (ok true))
      ERR-NOT-AUTHORIZED)))

;; Admin function to remove admins
(define-public (remove-admin (admin-to-remove principal))
  (let ((caller-admin (map-get? admins tx-sender))
        (target-admin (map-get? admins admin-to-remove)))
    (if (and (is-some caller-admin)
             (get is-active (unwrap! caller-admin ERR-NOT-AUTHORIZED))
             (is-some target-admin)
             (not (is-eq tx-sender admin-to-remove)))
      (begin
        (map-set admins admin-to-remove {
          added-at: (get added-at (unwrap! target-admin ERR-NOT-AUTHORIZED)),
          added-by: (get added-by (unwrap! target-admin ERR-NOT-AUTHORIZED)),
          is-active: false
        })
        (ok true))
      ERR-NOT-AUTHORIZED)))

;; Make a donation to the church treasury
(define-public (donate (amount uint) (purpose (optional (string-ascii 200))))
  (let ((member-info (map-get? members tx-sender))
        (donation-id (var-get next-donation-id)))
    (if (and (is-some member-info)
             (get is-active (unwrap! member-info ERR-NOT-REGISTERED))
             (> amount u0))
      (match (stx-transfer? amount tx-sender (as-contract tx-sender))
        success (begin
          ;; Record the donation
          (map-set donations donation-id {
            donor: tx-sender,
            amount: amount,
            timestamp: burn-block-height,
            purpose: purpose
          })
          ;; Update treasury tracking
          (var-set total-donated (+ (var-get total-donated) amount))
          (var-set treasury-balance (+ (var-get treasury-balance) amount))
          (var-set next-donation-id (+ donation-id u1))
          ;; Log the event
          (log-donation donation-id tx-sender amount)
          (ok donation-id))
        error (err error))
      (if (<= amount u0)
        ERR-INVALID-AMOUNT
        ERR-NOT-REGISTERED))))

;; Request aid from the church treasury
(define-public (request-aid (recipient principal) (amount uint) (purpose (string-ascii 500)))
  (let ((member-info (map-get? members tx-sender))
        (recipient-info (map-get? members recipient))
        (request-id (var-get next-request-id)))
    (if (and (is-some member-info)
             (get is-active (unwrap! member-info ERR-NOT-REGISTERED))
             (is-some recipient-info)
             (get is-active (unwrap! recipient-info ERR-NOT-REGISTERED))
             (> amount u0)
             (> (len purpose) u0)
             (not (is-eq tx-sender recipient)))
      (begin
        (map-set aid-requests request-id {
          requester: tx-sender,
          recipient: recipient,
          amount: amount,
          purpose: purpose,
          status: STATUS-PENDING,
          requested-at: burn-block-height,
          processed-at: none,
          processed-by: none
        })
        (var-set next-request-id (+ request-id u1))
        (log-aid-request request-id tx-sender recipient amount)
        (ok request-id))
      (if (is-eq tx-sender recipient)
        ERR-CANNOT-REQUEST-FOR-SELF
        (if (<= amount u0)
          ERR-INVALID-AMOUNT
          (if (<= (len purpose) u0)
            ERR-EMPTY-PURPOSE
            ERR-NOT-REGISTERED))))))

;; Admin function to approve aid request
(define-public (approve-aid (request-id uint))
  (let ((admin-info (map-get? admins tx-sender))
        (request-info (map-get? aid-requests request-id)))
    (if (and (is-some admin-info)
             (get is-active (unwrap! admin-info ERR-NOT-AUTHORIZED))
             (is-some request-info))
      (let ((request (unwrap! request-info ERR-REQUEST-NOT-FOUND)))
        (if (is-eq (get status request) STATUS-PENDING)
          (if (>= (var-get treasury-balance) (get amount request))
            (begin
              ;; Update request status
              (map-set aid-requests request-id {
                requester: (get requester request),
                recipient: (get recipient request),
                amount: (get amount request),
                purpose: (get purpose request),
                status: STATUS-APPROVED,
                requested-at: (get requested-at request),
                processed-at: (some burn-block-height),
                processed-by: (some tx-sender)
              })
              ;; Transfer funds to recipient
              (try! (as-contract (stx-transfer? (get amount request) tx-sender (get recipient request))))
              ;; Update treasury tracking
              (var-set treasury-balance (- (var-get treasury-balance) (get amount request)))
              (var-set total-distributed (+ (var-get total-distributed) (get amount request)))
              ;; Update final status to distributed
              (map-set aid-requests request-id {
                requester: (get requester request),
                recipient: (get recipient request),
                amount: (get amount request),
                purpose: (get purpose request),
                status: STATUS-DISTRIBUTED,
                requested-at: (get requested-at request),
                processed-at: (some burn-block-height),
                processed-by: (some tx-sender)
              })
              (log-aid-decision request-id tx-sender "approved")
              (ok true))
            ERR-INSUFFICIENT-FUNDS)
          ERR-REQUEST-ALREADY-PROCESSED))
      ERR-NOT-AUTHORIZED)))

;; Admin function to deny aid request
(define-public (deny-aid (request-id uint) (reason (string-ascii 200)))
  (let ((admin-info (map-get? admins tx-sender))
        (request-info (map-get? aid-requests request-id)))
    (if (and (is-some admin-info)
             (get is-active (unwrap! admin-info ERR-NOT-AUTHORIZED))
             (is-some request-info))
      (let ((request (unwrap! request-info ERR-REQUEST-NOT-FOUND)))
        (if (is-eq (get status request) STATUS-PENDING)
          (begin
            (map-set aid-requests request-id {
              requester: (get requester request),
              recipient: (get recipient request),
              amount: (get amount request),
              purpose: (get purpose request),
              status: STATUS-DENIED,
              requested-at: (get requested-at request),
              processed-at: (some burn-block-height),
              processed-by: (some tx-sender)
            })
            (log-aid-decision request-id tx-sender "denied")
            (ok true))
          ERR-REQUEST-ALREADY-PROCESSED))
      ERR-NOT-AUTHORIZED)))

;; Read-only functions

;; Get member information
(define-read-only (get-member-info (member principal))
  (map-get? members member))

;; Check if principal is a registered member
(define-read-only (is-member (principal-address principal))
  (match (map-get? members principal-address)
    member-info (get is-active member-info)
    false))

;; Check if principal is an admin
(define-read-only (is-admin (principal-address principal))
  (match (map-get? admins principal-address)
    admin-info (get is-active admin-info)
    false))

;; Get treasury balance
(define-read-only (get-treasury-balance)
  (var-get treasury-balance))

;; Get total donated amount
(define-read-only (get-total-donated)
  (var-get total-donated))

;; Get total distributed amount
(define-read-only (get-total-distributed)
  (var-get total-distributed))

;; Get donation information
(define-read-only (get-donation-info (donation-id uint))
  (map-get? donations donation-id))

;; Get aid request information
(define-read-only (get-aid-request-info (request-id uint))
  (map-get? aid-requests request-id))

;; Get current request ID counter
(define-read-only (get-next-request-id)
  (var-get next-request-id))

;; Get current donation ID counter
(define-read-only (get-next-donation-id)
  (var-get next-donation-id))

;; Get contract owner
(define-read-only (get-contract-owner)
  (var-get contract-owner))

;; Get admin information
(define-read-only (get-admin-info (admin principal))
  (map-get? admins admin))

;; Check treasury statistics
(define-read-only (get-treasury-stats)
  {
    total-donated: (var-get total-donated),
    total-distributed: (var-get total-distributed),
    current-balance: (var-get treasury-balance),
    next-request-id: (var-get next-request-id),
    next-donation-id: (var-get next-donation-id)
  })

;; Get request status as string for display
(define-read-only (get-status-string (status uint))
  (if (is-eq status STATUS-PENDING)
    "pending"
    (if (is-eq status STATUS-APPROVED)
      "approved"
      (if (is-eq status STATUS-DENIED)
        "denied"
        (if (is-eq status STATUS-DISTRIBUTED)
          "distributed"
          "unknown")))))
