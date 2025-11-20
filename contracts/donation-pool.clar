;; title: donation-pool
;; version: 1.0.0
;; summary: Donation pool that holds earmarked funds for charity projects.
;; description: donors deposit STX into a pool for projects; funds are released when impact is verified.

;; -----------------------------------------------------------------------------
;; constants
;; -----------------------------------------------------------------------------

(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROJECT-EXISTS (err u101))
(define-constant ERR-PROJECT-UNKNOWN (err u102))
(define-constant ERR-NO-FUNDS (err u103))
(define-constant ERR-INSUFFICIENT-BALANCE (err u104))
(define-constant ERR-NON-POSITIVE-AMOUNT (err u105))

(define-constant CONTRACT-OWNER tx-sender)

;; -----------------------------------------------------------------------------
;; data vars and maps
;; -----------------------------------------------------------------------------

(define-data-var total-deposited uint u0)
(define-data-var total-paid-out uint u0)

(define-map donor-balances
  { donor: principal }
  { balance: uint })

(define-map projects
  { id: uint }
  {
    owner: principal,
    recipient: principal,
    goal-amount: uint,
    total-funded: uint,
    total-paid: uint,
    is-open: bool
  })

;; -----------------------------------------------------------------------------
;; private helpers
;; -----------------------------------------------------------------------------

(define-private (is-owner (who principal))
  (is-eq who CONTRACT-OWNER))

(define-private (get-donor-balance (donor principal))
  (default-to u0
    (get balance (map-get? donor-balances { donor: donor }))))

(define-private (set-donor-balance (donor principal) (amount uint))
  (if (is-eq amount u0)
      (map-delete donor-balances { donor: donor })
      (map-set donor-balances { donor: donor } { balance: amount })))

;; -----------------------------------------------------------------------------
;; public functions
;; -----------------------------------------------------------------------------

(define-public (create-project (project-id uint) (recipient principal) (goal-amount uint))
  (begin
    (asserts! (is-owner tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> goal-amount u0) ERR-NON-POSITIVE-AMOUNT)
    (match (map-get? projects { id: project-id })
      existing
        ERR-PROJECT-EXISTS
      (begin
        (map-set projects
          { id: project-id }
          {
            owner: tx-sender,
            recipient: recipient,
            goal-amount: goal-amount,
            total-funded: u0,
            total-paid: u0,
            is-open: true
          })
        (ok project-id)))))

(define-public (donate (project-id uint) (amount uint))
  (begin
    (asserts! (> amount u0) ERR-NON-POSITIVE-AMOUNT)
    (match (map-get? projects { id: project-id })
      project
        (let
          (
            (current-total (get total-funded project))
            (new-total (+ current-total amount))
            (donor-balance (get-donor-balance tx-sender))
            (new-donor-balance (+ donor-balance amount))
          )
          (begin
            (asserts! (is-ok (stx-transfer? amount tx-sender (as-contract tx-sender))) ERR-NO-FUNDS)
            (map-set projects
              { id: project-id }
              (merge project { total-funded: new-total }))
            (set-donor-balance tx-sender new-donor-balance)
            (var-set total-deposited (+ (var-get total-deposited) amount))
            (ok amount)))
      ERR-PROJECT-UNKNOWN)))

(define-public (withdraw-unallocated (amount uint))
  (let
    (
      (current (get-donor-balance tx-sender))
    )
    (if (or (<= amount u0) (> amount current))
        ERR-INSUFFICIENT-BALANCE
        (begin
          (asserts! (is-ok (stx-transfer? amount (as-contract tx-sender) tx-sender)) ERR-NO-FUNDS)
          (set-donor-balance tx-sender (- current amount))
          (ok amount)))))

(define-public (release-to-recipient (project-id uint) (amount uint))
  (match (map-get? projects { id: project-id })
    project
      (begin
        (asserts! (is-owner tx-sender) ERR-NOT-AUTHORIZED)
        (let
          (
            (available (- (get total-funded project) (get total-paid project)))
          )
          (if (or (<= amount u0) (> amount available))
              ERR-INSUFFICIENT-BALANCE
              (begin
                (asserts! (is-ok (stx-transfer? amount (as-contract tx-sender) (get recipient project))) ERR-NO-FUNDS)
                (let
                  (
                    (new-paid (+ (get total-paid project) amount))
                  )
                  (begin
                    (map-set projects
                      { id: project-id }
                      (merge project { total-paid: new-paid }))
                    (var-set total-paid-out (+ (var-get total-paid-out) amount))
                    (ok amount)))))))
    ERR-PROJECT-UNKNOWN))

(define-public (close-project (project-id uint))
  (match (map-get? projects { id: project-id })
    project
      (begin
        (asserts! (is-owner tx-sender) ERR-NOT-AUTHORIZED)
        (map-set projects
          { id: project-id }
          (merge project { is-open: false }))
        (ok true))
    ERR-PROJECT-UNKNOWN))

;; -----------------------------------------------------------------------------
;; read-only functions
;; -----------------------------------------------------------------------------

(define-read-only (get-project (project-id uint))
  (map-get? projects { id: project-id }))

(define-read-only (get-total-deposited)
  (var-get total-deposited))

(define-read-only (get-total-paid-out)
  (var-get total-paid-out))

(define-read-only (get-donor-info (donor principal))
  (let
    (
      (balance (get-donor-balance donor))
    )
    { balance: balance }))
  (if (is-eq amount u0)
      (map-delete donor-balances { donor: donor })
      (map-set donor-balances { donor: donor } { balance: amount })))

;; -----------------------------------------------------------------------------
;; public functions
;; -----------------------------------------------------------------------------

(define-public (create-project (project-id uint) (recipient principal) (goal-amount uint))
  (begin
    (asserts! (is-owner tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> goal-amount u0) ERR-NON-POSITIVE-AMOUNT)
    (match (map-get? projects { id: project-id })
      existing
        ERR-PROJECT-EXISTS
      (begin
        (map-set projects
          { id: project-id }
          {
            owner: tx-sender,
            recipient: recipient,
            goal-amount: goal-amount,
            total-funded: u0,
            total-paid: u0,
            is-open: true
          })
        (ok project-id)))))

(define-public (donate (project-id uint) (amount uint))
  (begin
    (asserts! (> amount u0) ERR-NON-POSITIVE-AMOUNT)
    (match (map-get? projects { id: project-id })
      project
        (let
          (
            (current-total (get total-funded project))
            (new-total (+ current-total amount))
            (donor-balance (get-donor-balance tx-sender))
            (new-donor-balance (+ donor-balance amount))
          )
          (begin
            (asserts! (is-ok (stx-transfer? amount tx-sender (as-contract tx-sender))) ERR-NO-FUNDS)
            (map-set projects
              { id: project-id }
              (merge project { total-funded: new-total }))
            (set-donor-balance tx-sender new-donor-balance)
            (var-set total-deposited (+ (var-get total-deposited) amount))
            (ok amount)))
      ERR-PROJECT-UNKNOWN)))

(define-public (withdraw-unallocated (amount uint))
  (let
    (
      (current (get-donor-balance tx-sender))
    )
    (if (or (<= amount u0) (> amount current))
        ERR-INSUFFICIENT-BALANCE
        (begin
          (asserts! (is-ok (stx-transfer? amount (as-contract tx-sender) tx-sender)) ERR-NO-FUNDS)
          (set-donor-balance tx-sender (- current amount))
          (ok amount)))))

(define-public (release-to-recipient (project-id uint) (amount uint))
  (match (map-get? projects { id: project-id })
    project
      (begin
        (asserts! (is-owner tx-sender) ERR-NOT-AUTHORIZED)
        (let
          (
            (available (- (get total-funded project) (get total-paid project)))
          )
          (if (or (<= amount u0) (> amount available))
              ERR-INSUFFICIENT-BALANCE
              (begin
                (asserts! (is-ok (stx-transfer? amount (as-contract tx-sender) (get recipient project))) ERR-NO-FUNDS)
                (let
                  (
                    (new-paid (+ (get total-paid project) amount))
                  )
                  (begin
                    (map-set projects
                      { id: project-id }
                      (merge project { total-paid: new-paid }))
                    (var-set total-paid-out (+ (var-get total-paid-out) amount))
                    (ok amount)))))))
    ERR-PROJECT-UNKNOWN))

(define-public (close-project (project-id uint))
  (match (map-get? projects { id: project-id })
    project
      (begin
        (asserts! (is-owner tx-sender) ERR-NOT-AUTHORIZED)
        (map-set projects
          { id: project-id }
          (merge project { is-open: false }))
        (ok true))
    ERR-PROJECT-UNKNOWN))

;; -----------------------------------------------------------------------------
;; read-only functions
;; -----------------------------------------------------------------------------

(define-read-only (get-project (project-id uint))
  (map-get? projects { id: project-id }))

(define-read-only (get-total-deposited)
  (var-get total-deposited))

(define-read-only (get-total-paid-out)
  (var-get total-paid-out))

(define-read-only (get-donor-info (donor principal))
  (let
    (
      (balance (get-donor-balance donor))
    )
    { balance: balance }))
;; version: 1.0.0
;; summary: Donation pool that holds earmarked funds for charity projects.
;; description: donors deposit STX into a pool for projects; funds are released when impact is verified.

;; -----------------------------------------------------------------------------
;; constants
;; -----------------------------------------------------------------------------

(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROJECT-EXISTS (err u101))
(define-constant ERR-PROJECT-UNKNOWN (err u102))
(define-constant ERR-NO-FUNDS (err u103))
(define-constant ERR-INSUFFICIENT-BALANCE (err u104))
(define-constant ERR-NON-POSITIVE-AMOUNT (err u105))

(define-constant CONTRACT-OWNER tx-sender)

;; -----------------------------------------------------------------------------
;; data vars and maps
;; -----------------------------------------------------------------------------

(define-data-var total-deposited uint u0)
(define-data-var total-paid-out uint u0)

(define-map donor-balances
  { donor: principal }
  { balance: uint })

(define-map projects
  { id: uint }
  {
    owner: principal,
    recipient: principal,
    goal-amount: uint,
    total-funded: uint,
    total-paid: uint,
    is-open: bool
  })

;; -----------------------------------------------------------------------------
;; private helpers
;; -----------------------------------------------------------------------------

(define-private (is-owner (who principal))
  (is-eq who CONTRACT-OWNER))

(define-private (get-donor-balance (donor principal))
  (default-to u0
    (get balance (map-get? donor-balances { donor: donor }))))

(define-private (set-donor-balance (donor principal) (amount uint))
  (if (is-eq amount u0)
      (map-delete donor-balances { donor: donor })
      (map-set donor-balances { donor: donor } { balance: amount })))

;; -----------------------------------------------------------------------------
;; public functions
;; -----------------------------------------------------------------------------

(define-public (create-project (project-id uint) (recipient principal) (goal-amount uint))
  (begin
    (asserts! (is-owner tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> goal-amount u0) ERR-NON-POSITIVE-AMOUNT)
    (match (map-get? projects { id: project-id })
      existing
        ERR-PROJECT-EXISTS
      (begin
        (map-set projects
          { id: project-id }
          {
            owner: tx-sender,
            recipient: recipient,
            goal-amount: goal-amount,
            total-funded: u0,
            total-paid: u0,
            is-open: true
          })
        (ok project-id))))

(define-public (donate (project-id uint) (amount uint))
  (begin
    (asserts! (> amount u0) ERR-NON-POSITIVE-AMOUNT)
    (match (map-get? projects { id: project-id })
      project
        (let
          (
            (current-total (get total-funded project))
            (new-total (+ current-total amount))
            (donor-balance (get-donor-balance tx-sender))
            (new-donor-balance (+ donor-balance amount))
          )
          (begin
            (asserts! (is-ok (stx-transfer? amount tx-sender (as-contract tx-sender))) ERR-NO-FUNDS)
            (map-set projects
              { id: project-id }
              (merge project { total-funded: new-total }))
            (set-donor-balance tx-sender new-donor-balance)
            (var-set total-deposited (+ (var-get total-deposited) amount))
            (ok amount)))
      ERR-PROJECT-UNKNOWN))

(define-public (withdraw-unallocated (amount uint))
  (let
    (
      (current (get-donor-balance tx-sender))
    )
    (if (or (<= amount u0) (> amount current))
        ERR-INSUFFICIENT-BALANCE
        (begin
          (asserts! (is-ok (stx-transfer? amount (as-contract tx-sender) tx-sender)) ERR-NO-FUNDS)
          (set-donor-balance tx-sender (- current amount))
          (ok amount)))))

(define-public (release-to-recipient (project-id uint) (amount uint))
  (match (map-get? projects { id: project-id })
    project
      (begin
        (asserts! (is-owner tx-sender) ERR-NOT-AUTHORIZED)
        (let
          (
            (available (- (get total-funded project) (get total-paid project)))
          )
          (if (or (<= amount u0) (> amount available))
              ERR-INSUFFICIENT-BALANCE
              (begin
                (asserts! (is-ok (stx-transfer? amount (as-contract tx-sender) (get recipient project))) ERR-NO-FUNDS)
                (let
                  (
                    (new-paid (+ (get total-paid project) amount))
                  )
                  (begin
                    (map-set projects
                      { id: project-id }
                      (merge project { total-paid: new-paid }))
                    (var-set total-paid-out (+ (var-get total-paid-out) amount))
                    (ok amount)))))))
    ERR-PROJECT-UNKNOWN))

(define-public (close-project (project-id uint))
  (match (map-get? projects { id: project-id })
    project
      (begin
        (asserts! (is-owner tx-sender) ERR-NOT-AUTHORIZED)
        (map-set projects
          { id: project-id }
          (merge project { is-open: false }))
        (ok true))
    ERR-PROJECT-UNKNOWN))

;; -----------------------------------------------------------------------------
;; read-only functions
;; -----------------------------------------------------------------------------

(define-read-only (get-project (project-id uint))
  (map-get? projects { id: project-id }))

(define-read-only (get-total-deposited)
  (var-get total-deposited))

(define-read-only (get-total-paid-out)
  (var-get total-paid-out))

(define-read-only (get-donor-info (donor principal))
  (let
    (
      (balance (get-donor-balance donor))
    )
    { balance: balance }))
