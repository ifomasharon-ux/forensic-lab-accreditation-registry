;; title: forensic_lab_accreditation_registry
;; version: 1.0.0
;; summary: Smart contract for Forensic Lab Accreditation Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-STATUS u400)
(define-constant CONTRACT-OWNER tx-sender)

(define-data-var total-labs uint u0)
(define-data-var registry-admin principal tx-sender)

(define-map labs
  { lab-id: uint }
  {
    name: (string-ascii 100),
    address: (string-ascii 200),
    status: (string-ascii 20),
    accreditation-date: uint,
    expiration-date: uint,
    owner: principal,
    created-at: uint
  }
)

(define-map lab-certifications
  { lab-id: uint, cert-type: (string-ascii 50) }
  {
    cert-name: (string-ascii 100),
    issued-date: uint,
    valid: bool
  }
)

(define-map inspector-approvals
  { inspector: principal }
  {
    is-approved: bool,
    approved-at: uint
  }
)

(define-public (register-lab (name (string-ascii 100)) (address (string-ascii 200)) (accred-years uint))
  (let ((lab-id (+ (var-get total-labs) u1)))
    (if (is-eq tx-sender (var-get registry-admin))
      (begin
        (map-set labs
          { lab-id: lab-id }
          {
            name: name,
            address: address,
            status: "pending",
            accreditation-date: burn-block-height,
            expiration-date: (+ burn-block-height (* accred-years u52560)),
            owner: tx-sender,
            created-at: burn-block-height
          }
        )
        (var-set total-labs lab-id)
        (ok lab-id)
      )
      (err ERR-UNAUTHORIZED)
    )
  )
)

(define-public (approve-lab (lab-id uint))
  (let ((lab (map-get? labs { lab-id: lab-id })))
    (if (is-none lab)
      (err ERR-NOT-FOUND)
      (if (is-eq tx-sender (var-get registry-admin))
        (let ((lab-data (unwrap-panic lab)))
          (map-set labs
            { lab-id: lab-id }
            (merge lab-data { status: "approved" })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
    )
  )
)

(define-public (add-certification (lab-id uint) (cert-type (string-ascii 50)) (cert-name (string-ascii 100)))
  (let ((lab (map-get? labs { lab-id: lab-id })))
    (if (is-none lab)
      (err ERR-NOT-FOUND)
      (begin
        (map-set lab-certifications
          { lab-id: lab-id, cert-type: cert-type }
          {
            cert-name: cert-name,
            issued-date: burn-block-height,
            valid: true
          }
        )
        (ok true)
      )
    )
  )
)

(define-public (approve-inspector (inspector principal))
  (if (is-eq tx-sender (var-get registry-admin))
    (begin
      (map-set inspector-approvals
        { inspector: inspector }
        {
          is-approved: true,
          approved-at: burn-block-height
        }
      )
      (ok true)
    )
    (err ERR-UNAUTHORIZED)
  )
)

(define-public (revoke-lab-accreditation (lab-id uint))
  (let ((lab (map-get? labs { lab-id: lab-id })))
    (if (is-none lab)
      (err ERR-NOT-FOUND)
      (if (is-eq tx-sender (var-get registry-admin))
        (let ((lab-data (unwrap-panic lab)))
          (map-set labs
            { lab-id: lab-id }
            (merge lab-data { status: "revoked" })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
    )
  )
)

(define-read-only (get-lab (lab-id uint))
  (map-get? labs { lab-id: lab-id })
)

(define-read-only (get-lab-certification (lab-id uint) (cert-type (string-ascii 50)))
  (map-get? lab-certifications { lab-id: lab-id, cert-type: cert-type })
)

(define-read-only (is-inspector-approved (inspector principal))
  (let ((approval (map-get? inspector-approvals { inspector: inspector })))
    (if (is-none approval)
      false
      (get is-approved (unwrap-panic approval))
    )
  )
)
