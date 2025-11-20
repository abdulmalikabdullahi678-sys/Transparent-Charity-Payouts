;; title: impact-oracle
;; version: 1.0.0
;; summary: Simple impact oracle that stores attestations for project milestones.
;; description: an operator records impact events which can be inspected off-chain.

;; -----------------------------------------------------------------------------
;; constants
;; -----------------------------------------------------------------------------

(define-constant ERR-NOT-OPERATOR (err u200))
(define-constant ERR-NON-POSITIVE-MILESTONE (err u201))

(define-constant ORACLE-OPERATOR tx-sender)

;; -----------------------------------------------------------------------------
;; data vars and maps
;; -----------------------------------------------------------------------------

(define-data-var total-attestations uint u0)

(define-map attestations
  { project-id: uint, milestone-id: uint }
  {
    operator: principal,
    description: (string-ascii 128),
    timestamp: uint
  })

;; -----------------------------------------------------------------------------
;; private helpers
;; -----------------------------------------------------------------------------

(define-private (is-operator (who principal))
  (is-eq who ORACLE-OPERATOR))

;; -----------------------------------------------------------------------------
;; public functions
;; -----------------------------------------------------------------------------

(define-public (record-attestation (project-id uint) (milestone-id uint) (description (string-ascii 128)) (timestamp uint))
  (begin
    (asserts! (is-operator tx-sender) ERR-NOT-OPERATOR)
    (asserts! (> milestone-id u0) ERR-NON-POSITIVE-MILESTONE)
    (map-set attestations
      { project-id: project-id, milestone-id: milestone-id }
      {
        operator: tx-sender,
        description: description,
        timestamp: timestamp
      })
    (var-set total-attestations (+ (var-get total-attestations) u1))
    (ok milestone-id)))

;; -----------------------------------------------------------------------------
;; read-only functions
;; -----------------------------------------------------------------------------

(define-read-only (get-attestation (project-id uint) (milestone-id uint))
  (map-get? attestations { project-id: project-id, milestone-id: milestone-id }))

(define-read-only (get-total-attestations)
  (var-get total-attestations))
