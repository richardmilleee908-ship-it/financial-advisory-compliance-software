
(define-constant err-unauthorized (err u1))
(define-constant err-advisor-not-found (err u2))
(define-constant err-document-not-found (err u3))
(define-constant err-invalid-status (err u4))

(define-data-var advisor-counter uint u0)
(define-data-var document-counter uint u0)
(define-data-var disclosure-counter uint u0)

(define-map advisors
  { advisor-id: uint }
  {
    address: principal,
    name: (string-ascii 128),
    registration-date: uint,
    compliance-status: (string-ascii 32),
    audit-ready: bool,
    last-audit: uint
  }
)

(define-map fiduciary-documents
  { doc-id: uint }
  {
    advisor-id: uint,
    doc-type: (string-ascii 64),
    timestamp: uint,
    verified: bool,
    content-hash: (string-ascii 256)
  }
)

(define-map disclosure-records
  { disclosure-id: uint }
  {
    advisor-id: uint,
    client-principal: principal,
    conflict-disclosed: bool,
    fee-structure: (string-ascii 128),
    recorded-at: uint
  }
)

(define-map audit-checklist
  { advisor-id: uint, item-id: uint }
  { completed: bool, timestamp: uint }
)

(define-public (register-advisor (name (string-ascii 128)))
  (let
    (
      (new-id (+ (var-get advisor-counter) u1))
      (caller tx-sender)
    )
    (map-set advisors
      { advisor-id: new-id }
      {
        address: caller,
        name: name,
        registration-date: u0,
        compliance-status: "pending",
        audit-ready: false,
        last-audit: u0
      }
    )
    (var-set advisor-counter new-id)
    (ok new-id)
  )
)

(define-public (submit-document (advisor-id uint) (doc-type (string-ascii 64)) (content-hash (string-ascii 256)))
  (let
    (
      (advisor (map-get? advisors { advisor-id: advisor-id }))
      (new-doc-id (+ (var-get document-counter) u1))
    )
    (match advisor
      advisor-data
        (if (is-eq (get address advisor-data) tx-sender)
          (begin
            (map-set fiduciary-documents
              { doc-id: new-doc-id }
              {
                advisor-id: advisor-id,
                doc-type: doc-type,
                timestamp: u0,
                verified: false,
                content-hash: content-hash
              }
            )
            (var-set document-counter new-doc-id)
            (ok new-doc-id)
          )
          err-unauthorized
        )
      err-advisor-not-found
    )
  )
)

(define-public (record-disclosure (advisor-id uint) (client principal) (conflict bool) (fee-structure (string-ascii 128)))
  (let
    (
      (advisor (map-get? advisors { advisor-id: advisor-id }))
      (new-disclosure-id (+ (var-get disclosure-counter) u1))
    )
    (match advisor
      advisor-data
        (if (is-eq (get address advisor-data) tx-sender)
          (begin
            (map-set disclosure-records
              { disclosure-id: new-disclosure-id }
              {
                advisor-id: advisor-id,
                client-principal: client,
                conflict-disclosed: conflict,
                fee-structure: fee-structure,
                recorded-at: u0
              }
            )
            (var-set disclosure-counter new-disclosure-id)
            (ok new-disclosure-id)
          )
          err-unauthorized
        )
      err-advisor-not-found
    )
  )
)

(define-public (verify-document (doc-id uint))
  (let ((doc (map-get? fiduciary-documents { doc-id: doc-id })))
    (match doc
      doc-data
        (begin
          (map-set fiduciary-documents
            { doc-id: doc-id }
            (merge doc-data { verified: true })
          )
          (ok true)
        )
      err-document-not-found
    )
  )
)

(define-public (update-compliance-status (advisor-id uint) (status (string-ascii 32)))
  (let ((advisor (map-get? advisors { advisor-id: advisor-id })))
    (match advisor
      advisor-data
        (begin
          (map-set advisors
            { advisor-id: advisor-id }
            (merge advisor-data { compliance-status: status })
          )
          (ok true)
        )
      err-advisor-not-found
    )
  )
)

(define-public (mark-audit-ready (advisor-id uint))
  (let ((advisor (map-get? advisors { advisor-id: advisor-id })))
    (match advisor
      advisor-data
        (if (is-eq (get address advisor-data) tx-sender)
          (begin
            (map-set advisors
              { advisor-id: advisor-id }
              (merge advisor-data { audit-ready: true, last-audit: u0 })
            )
            (ok true)
          )
          err-unauthorized
        )
      err-advisor-not-found
    )
  )
)

(define-public (complete-audit-item (advisor-id uint) (item-id uint))
  (let ((advisor (map-get? advisors { advisor-id: advisor-id })))
    (match advisor
      advisor-data
        (if (is-eq (get address advisor-data) tx-sender)
          (begin
            (map-set audit-checklist
              { advisor-id: advisor-id, item-id: item-id }
              { completed: true, timestamp: u0 }
            )
            (ok true)
          )
          err-unauthorized
        )
      err-advisor-not-found
    )
  )
)

(define-read-only (get-advisor-info (advisor-id uint))
  (map-get? advisors { advisor-id: advisor-id })
)

(define-read-only (get-document-info (doc-id uint))
  (map-get? fiduciary-documents { doc-id: doc-id })
)

(define-read-only (get-disclosure-info (disclosure-id uint))
  (map-get? disclosure-records { disclosure-id: disclosure-id })
)

(define-read-only (get-audit-item-status (advisor-id uint) (item-id uint))
  (map-get? audit-checklist { advisor-id: advisor-id, item-id: item-id })
)

(define-read-only (get-total-advisors)
  (var-get advisor-counter)
)

(define-read-only (get-total-documents)
  (var-get document-counter)
)

