(define-constant err-not-verified (err u401))
(define-constant err-unauthorized (err u402))
(define-constant err-challenge-expired (err u403))
(define-constant err-invalid-response (err u404))
(define-constant err-no-active-challenge (err u405))
(define-constant err-challenge-active (err u406))

(define-map identity-challenges
  { challenge-id: uint }
  {
    user: principal,
    challenger: principal,
    challenge-hash: (buff 32),
    created-at: uint,
    expires-at: uint,
    is-resolved: bool,
    response-hash: (optional (buff 32)),
    is-successful: (optional bool)
  }
)

(define-map active-user-challenges
  { user: principal }
  { challenge-id: uint }
)

(define-map challenge-stats
  { user: principal }
  {
    total-challenges: uint,
    successful-responses: uint,
    failed-responses: uint,
    trust-rating: uint
  }
)

(define-data-var next-challenge-id uint u1)
(define-data-var challenge-fee uint u100000)

(define-public (issue-challenge (user principal) (challenge-hash (buff 32)) (duration uint))
  (let ((challenger tx-sender)
        (challenge-id (var-get next-challenge-id))
        (identity-data (unwrap! 
          (contract-call? .Decentralized-KYC-Identity-System get-identity user)
          err-not-verified)))
    (asserts! (is-eq (get verification-status identity-data) u2) err-not-verified)
    (asserts! (is-none (map-get? active-user-challenges { user: user })) err-challenge-active)
    (try! (stx-transfer? (var-get challenge-fee) challenger user))
    (map-set identity-challenges { challenge-id: challenge-id } {
      user: user,
      challenger: challenger,
      challenge-hash: challenge-hash,
      created-at: stacks-block-height,
      expires-at: (+ stacks-block-height duration),
      is-resolved: false,
      response-hash: none,
      is-successful: none
    })
    (map-set active-user-challenges { user: user } { challenge-id: challenge-id })
    (var-set next-challenge-id (+ challenge-id u1))
    (ok challenge-id)))

(define-public (respond-challenge (challenge-id uint) (response-hash (buff 32)))
  (let ((user tx-sender)
        (challenge (unwrap! (map-get? identity-challenges { challenge-id: challenge-id }) err-no-active-challenge)))
    (asserts! (is-eq (get user challenge) user) err-unauthorized)
    (asserts! (not (get is-resolved challenge)) err-invalid-response)
    (asserts! (> (get expires-at challenge) stacks-block-height) err-challenge-expired)
    (map-set identity-challenges { challenge-id: challenge-id }
      (merge challenge {
        is-resolved: true,
        response-hash: (some response-hash),
        is-successful: (some true)
      }))
    (map-delete active-user-challenges { user: user })
    (update-challenge-stats user true)
    (ok true)))

(define-private (update-challenge-stats (user principal) (is-successful bool))
  (let ((stats (default-to {
          total-challenges: u0,
          successful-responses: u0,
          failed-responses: u0,
          trust-rating: u1000
        } (map-get? challenge-stats { user: user }))))
    (map-set challenge-stats { user: user }
      (merge stats {
        total-challenges: (+ (get total-challenges stats) u1),
        successful-responses: (if is-successful
          (+ (get successful-responses stats) u1)
          (get successful-responses stats)),
        failed-responses: (if is-successful
          (get failed-responses stats)
          (+ (get failed-responses stats) u1)),
        trust-rating: (calculate-trust-rating user is-successful)
      }))
    true))

(define-private (calculate-trust-rating (user principal) (is-successful bool))
  (let ((stats (default-to {
          total-challenges: u0,
          successful-responses: u0,
          failed-responses: u0,
          trust-rating: u1000
        } (map-get? challenge-stats { user: user }))))
    (if is-successful
      (if (< (get trust-rating stats) u1000)
        (+ (get trust-rating stats) u50)
        u1000)
      (if (> (get trust-rating stats) u100)
        (- (get trust-rating stats) u100)
        u0))))

(define-read-only (get-challenge (challenge-id uint))
  (map-get? identity-challenges { challenge-id: challenge-id }))

(define-read-only (get-active-challenge (user principal))
  (match (map-get? active-user-challenges { user: user })
    active (map-get? identity-challenges { challenge-id: (get challenge-id active) })
    none))

(define-read-only (get-user-challenge-stats (user principal))
  (map-get? challenge-stats { user: user }))

(define-read-only (is-high-trust-user (user principal))
  (match (map-get? challenge-stats { user: user })
    stats (>= (get trust-rating stats) u900)
    false))
