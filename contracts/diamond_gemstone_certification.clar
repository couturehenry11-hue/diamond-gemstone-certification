;; title: diamond_gemstone_certification
;; version: 1.0.0
;; summary: Smart contract for Diamond Gemstone Certification

(define-constant contract-owner tx-sender)
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-CARAT u400)
(define-constant ERR-ALREADY-CERTIFIED u409)

(define-data-var total-certificates uint u0)
(define-data-var certification-fee uint u50000000)

(define-map diamonds 
  { diamond-id: (string-ascii 64) } 
  { owner: principal, carat-weight: uint, color-grade: (string-ascii 1), clarity-grade: (string-ascii 3), certified-at: uint, certification-hash: (string-ascii 64) }
)

(define-map certifications 
  { cert-id: uint } 
  { diamond-id: (string-ascii 64), appraiser: principal, appraisal-value: uint, cert-date: uint, is-valid: bool }
)

(define-map diamond-owners 
  { owner: principal } 
  { diamond-count: uint }
)

(define-public (submit-diamond (diamond-id (string-ascii 64)) (carat uint) (color (string-ascii 1)) (clarity (string-ascii 3)) (cert-hash (string-ascii 64)))
  (begin
    (asserts! (> carat u0) (err ERR-INVALID-CARAT))
    (asserts! (is-none (map-get? diamonds { diamond-id: diamond-id })) (err ERR-ALREADY-CERTIFIED))
    (map-set diamonds { diamond-id: diamond-id } { owner: tx-sender, carat-weight: carat, color-grade: color, clarity-grade: clarity, certified-at: burn-block-height, certification-hash: cert-hash })
    (ok true)
  )
)

(define-public (issue-certification (cert-id uint) (diamond-id (string-ascii 64)) (appraisal-value uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) (err ERR-UNAUTHORIZED))
    (let ((diamond (map-get? diamonds { diamond-id: diamond-id })))
      (asserts! (is-some diamond) (err ERR-NOT-FOUND))
      (map-set certifications { cert-id: cert-id } { diamond-id: diamond-id, appraiser: tx-sender, appraisal-value: appraisal-value, cert-date: burn-block-height, is-valid: true })
      (var-set total-certificates (+ (var-get total-certificates) u1))
      (ok cert-id)
    )
  )
)

(define-public (revoke-certification (cert-id uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) (err ERR-UNAUTHORIZED))
    (let ((cert (map-get? certifications { cert-id: cert-id })))
      (asserts! (is-some cert) (err ERR-NOT-FOUND))
      (map-set certifications { cert-id: cert-id } (merge (unwrap-panic cert) { is-valid: false }))
      (ok true)
    )
  )
)

(define-public (transfer-diamond (diamond-id (string-ascii 64)) (new-owner principal))
  (begin
    (let ((diamond (map-get? diamonds { diamond-id: diamond-id })))
      (asserts! (is-some diamond) (err ERR-NOT-FOUND))
      (asserts! (is-eq tx-sender (get owner (unwrap-panic diamond))) (err ERR-UNAUTHORIZED))
      (map-set diamonds { diamond-id: diamond-id } (merge (unwrap-panic diamond) { owner: new-owner }))
      (ok true)
    )
  )
)

(define-read-only (get-diamond-info (diamond-id (string-ascii 64)))
  (map-get? diamonds { diamond-id: diamond-id })
)

(define-read-only (get-certification (cert-id uint))
  (map-get? certifications { cert-id: cert-id })
)

(define-read-only (get-total-certifications)
  (ok (var-get total-certificates))
)
