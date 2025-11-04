(define-constant err-not-verified (err u201))
(define-constant err-unauthorized (err u202))
(define-constant err-invalid-score (err u203))

(define-map user-reputation
  { user: principal }
  {
    base-score: uint,
    interaction-count: uint,
    positive-feedback: uint,
    negative-feedback: uint,
    delegation-success-rate: uint,
    last-updated: uint,
    calculated-score: uint
  }
)

(define-map feedback-records
  { feedback-id: uint }
  {
    reviewer: principal,
    subject: principal,
    score: uint,
    timestamp: uint,
    interaction-type: (string-ascii 20)
  }
)

(define-data-var next-feedback-id uint u1)

(define-public (initialize-reputation (user principal))
  (let ((identity-data (unwrap! 
    (contract-call? .Decentralized-KYC-Identity-System get-identity user) 
    err-not-verified)))
    (asserts! (is-eq (get verification-status identity-data) u2) err-not-verified)
    (asserts! (is-none (map-get? user-reputation { user: user })) err-unauthorized)
    (map-set user-reputation { user: user } {
      base-score: u750,
      interaction-count: u0,
      positive-feedback: u0,
      negative-feedback: u0,
      delegation-success-rate: u100,
      last-updated: stacks-block-height,
      calculated-score: u750
    })
    (ok true)))

(define-public (submit-feedback (subject principal) (score uint) (interaction-type (string-ascii 20)))
  (let ((reviewer tx-sender)
        (feedback-id (var-get next-feedback-id))
        (subject-rep (unwrap! (map-get? user-reputation { user: subject }) err-not-verified)))
    (asserts! (<= score u10) err-invalid-score)
    (asserts! (not (is-eq reviewer subject)) err-unauthorized)
    (asserts! (is-some (contract-call? .Decentralized-KYC-Identity-System get-identity reviewer)) err-not-verified)
    (map-set feedback-records { feedback-id: feedback-id } {
      reviewer: reviewer,
      subject: subject,
      score: score,
      timestamp: stacks-block-height,
      interaction-type: interaction-type
    })
    (var-set next-feedback-id (+ feedback-id u1))
    (map-set user-reputation { user: subject }
      (merge subject-rep {
        interaction-count: (+ (get interaction-count subject-rep) u1),
        positive-feedback: (if (>= score u7) 
          (+ (get positive-feedback subject-rep) u1)
          (get positive-feedback subject-rep)),
        negative-feedback: (if (< score u4)
          (+ (get negative-feedback subject-rep) u1)
          (get negative-feedback subject-rep)),
        last-updated: stacks-block-height,
        calculated-score: (calculate-reputation-score subject)
      }))
    (ok feedback-id)))

(define-private (calculate-reputation-score (user principal))
  (let ((rep-data (default-to {
      base-score: u750,
      interaction-count: u0,
      positive-feedback: u0,
      negative-feedback: u0,
      delegation-success-rate: u100,
      last-updated: u0,
      calculated-score: u750
    } (map-get? user-reputation { user: user }))))
    (let ((positive-weight (if (> (get interaction-count rep-data) u0)
            (* (get positive-feedback rep-data) u50)
            u0))
          (negative-weight (* (get negative-feedback rep-data) u100))
          (activity-bonus (if (> (get interaction-count rep-data) u10) u100 u0)))
      (if (> (+ (get base-score rep-data) positive-weight activity-bonus) negative-weight)
        (- (+ (get base-score rep-data) positive-weight activity-bonus) negative-weight)
        u100))))

(define-read-only (get-reputation (user principal))
  (map-get? user-reputation { user: user }))

(define-read-only (get-trust-score (user principal))
  (match (map-get? user-reputation { user: user })
    rep-data (get calculated-score rep-data)
    u0))

(define-read-only (is-high-trust (user principal))
  (>= (get-trust-score user) u850))

(define-read-only (get-feedback-record (feedback-id uint))
  (map-get? feedback-records { feedback-id: feedback-id }))