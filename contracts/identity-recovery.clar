(define-constant err-not-verified (err u301))
(define-constant err-unauthorized (err u302))
(define-constant err-invalid-threshold (err u303))
(define-constant err-already-guardian (err u304))
(define-constant err-not-guardian (err u305))
(define-constant err-recovery-active (err u306))
(define-constant err-no-recovery (err u307))
(define-constant err-already-voted (err u308))
(define-constant err-threshold-not-met (err u309))

(define-map recovery-configs
  { user: principal }
  {
    threshold: uint,
    guardian-count: uint,
    recovery-window: uint,
    last-updated: uint
  }
)

(define-map guardians
  { user: principal, guardian: principal }
  { is-active: bool, added-at: uint }
)

(define-map recovery-requests
  { user: principal }
  {
    new-owner: principal,
    initiated-by: principal,
    votes: uint,
    initiated-at: uint,
    expires-at: uint,
    is-executed: bool
  }
)

(define-map recovery-votes
  { user: principal, guardian: principal }
  { has-voted: bool }
)

(define-public (setup-recovery (threshold uint) (recovery-window uint))
  (let ((user tx-sender)
        (identity-data (unwrap! 
          (contract-call? .Decentralized-KYC-Identity-System get-identity user)
          err-not-verified)))
    (asserts! (is-eq (get verification-status identity-data) u2) err-not-verified)
    (asserts! (and (>= threshold u2) (<= threshold u5)) err-invalid-threshold)
    (map-set recovery-configs { user: user } {
      threshold: threshold,
      guardian-count: u0,
      recovery-window: recovery-window,
      last-updated: stacks-block-height
    })
    (ok true)))

(define-public (add-guardian (guardian principal))
  (let ((user tx-sender)
        (config (unwrap! (map-get? recovery-configs { user: user }) err-unauthorized)))
    (asserts! (is-none (map-get? guardians { user: user, guardian: guardian })) err-already-guardian)
    (map-set guardians { user: user, guardian: guardian } {
      is-active: true,
      added-at: stacks-block-height
    })
    (map-set recovery-configs { user: user }
      (merge config { guardian-count: (+ (get guardian-count config) u1) }))
    (ok true)))

(define-public (initiate-recovery (user principal) (new-owner principal))
  (let ((guardian tx-sender)
        (config (unwrap! (map-get? recovery-configs { user: user }) err-unauthorized))
        (guardian-data (unwrap! (map-get? guardians { user: user, guardian: guardian }) err-not-guardian)))
    (asserts! (get is-active guardian-data) err-not-guardian)
    (asserts! (is-none (map-get? recovery-requests { user: user })) err-recovery-active)
    (map-set recovery-requests { user: user } {
      new-owner: new-owner,
      initiated-by: guardian,
      votes: u1,
      initiated-at: stacks-block-height,
      expires-at: (+ stacks-block-height (get recovery-window config)),
      is-executed: false
    })
    (map-set recovery-votes { user: user, guardian: guardian } { has-voted: true })
    (ok true)))

(define-public (vote-recovery (user principal))
  (let ((guardian tx-sender)
        (request (unwrap! (map-get? recovery-requests { user: user }) err-no-recovery))
        (guardian-data (unwrap! (map-get? guardians { user: user, guardian: guardian }) err-not-guardian)))
    (asserts! (get is-active guardian-data) err-not-guardian)
    (asserts! (> (get expires-at request) stacks-block-height) err-unauthorized)
    (asserts! (is-none (map-get? recovery-votes { user: user, guardian: guardian })) err-already-voted)
    (map-set recovery-votes { user: user, guardian: guardian } { has-voted: true })
    (map-set recovery-requests { user: user }
      (merge request { votes: (+ (get votes request) u1) }))
    (ok true)))

(define-read-only (get-recovery-config (user principal))
  (map-get? recovery-configs { user: user }))

(define-read-only (is-guardian (user principal) (guardian principal))
  (match (map-get? guardians { user: user, guardian: guardian })
    data (get is-active data)
    false))

(define-read-only (get-recovery-status (user principal))
  (map-get? recovery-requests { user: user }))