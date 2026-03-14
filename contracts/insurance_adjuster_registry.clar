;; title: insurance_adjuster_registry
;; version: 1.0.0
;; summary: Smart contract for Insurance Adjuster Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-REGISTERED u409)
(define-constant ERR-INVALID-LICENSE u422)
(define-constant ERR-NOT-APPROVED u403)

(define-data-var contract-owner principal tx-sender)
(define-data-var total-adjusters uint u0)

(define-map adjusters
  { adjuster-id: uint }
  {
    address: principal,
    name: (string-ascii 100),
    license-number: (string-ascii 50),
    registration-date: uint,
    status: (string-ascii 20),
    approval-date: uint,
    specialties: (string-ascii 200)
  }
)

(define-map adjuster-by-address
  { address: principal }
  { adjuster-id: uint }
)

(define-map complaints
  { complaint-id: uint }
  {
    adjuster-id: uint,
    complainant: principal,
    description: (string-ascii 500),
    filed-date: uint,
    status: (string-ascii 20)
  }
)

(define-data-var total-complaints uint u0)

(define-public (register-adjuster (name (string-ascii 100)) (license-number (string-ascii 50)) (specialties (string-ascii 200)))
  (let ((adjuster-id (+ (var-get total-adjusters) u1)))
    (if (is-some (map-get? adjuster-by-address { address: tx-sender }))
      (err ERR-ALREADY-REGISTERED)
      (begin
        (map-set adjusters
          { adjuster-id: adjuster-id }
          {
            address: tx-sender,
            name: name,
            license-number: license-number,
            registration-date: burn-block-height,
            status: "pending",
            approval-date: u0,
            specialties: specialties
          }
        )
        (map-set adjuster-by-address
          { address: tx-sender }
          { adjuster-id: adjuster-id }
        )
        (var-set total-adjusters adjuster-id)
        (ok adjuster-id)
      )
    )
  )
)

(define-public (approve-adjuster (adjuster-id uint))
  (if (not (is-eq tx-sender (var-get contract-owner)))
    (err ERR-UNAUTHORIZED)
    (match (map-get? adjusters { adjuster-id: adjuster-id })
      adjuster
        (begin
          (map-set adjusters
            { adjuster-id: adjuster-id }
            (merge adjuster { status: "approved", approval-date: burn-block-height })
          )
          (ok true)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (file-complaint (adjuster-id uint) (description (string-ascii 500)))
  (let ((complaint-id (+ (var-get total-complaints) u1)))
    (if (is-none (map-get? adjusters { adjuster-id: adjuster-id }))
      (err ERR-NOT-FOUND)
      (begin
        (map-set complaints
          { complaint-id: complaint-id }
          {
            adjuster-id: adjuster-id,
            complainant: tx-sender,
            description: description,
            filed-date: burn-block-height,
            status: "open"
          }
        )
        (var-set total-complaints complaint-id)
        (ok complaint-id)
      )
    )
  )
)

(define-public (suspend-adjuster (adjuster-id uint))
  (if (not (is-eq tx-sender (var-get contract-owner)))
    (err ERR-UNAUTHORIZED)
    (match (map-get? adjusters { adjuster-id: adjuster-id })
      adjuster
        (begin
          (map-set adjusters
            { adjuster-id: adjuster-id }
            (merge adjuster { status: "suspended" })
          )
          (ok true)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-adjuster-info (adjuster-id uint))
  (map-get? adjusters { adjuster-id: adjuster-id })
)

(define-read-only (get-adjuster-by-address (address principal))
  (match (map-get? adjuster-by-address { address: address })
    entry (ok entry)
    (err ERR-NOT-FOUND)
  )
)

(define-read-only (get-complaint (complaint-id uint))
  (map-get? complaints { complaint-id: complaint-id })
)
