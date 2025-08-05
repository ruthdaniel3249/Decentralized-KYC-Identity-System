(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-insufficient-payment (err u105))
(define-constant err-expired (err u106))

(define-data-var verification-fee uint u1000000)
(define-data-var access-token-price uint u500000)

(define-map identities
  { user: principal }
  {
    document-hash: (buff 32),
    verification-status: uint,
    verified-at: uint,
    expires-at: uint,
    verification-level: uint
  }
)

(define-map verifiers
  { verifier: principal }
  {
    is-active: bool,
    reputation-score: uint,
    total-verifications: uint
  }
)

(define-map access-tokens
  { token-id: uint }
  {
    owner: principal,
    granted-to: principal,
    expires-at: uint,
    access-level: uint,
    is-active: bool
  }
)

(define-map dapp-registrations
  { dapp: principal }
  {
    name: (string-ascii 50),
    is-approved: bool,
    access-count: uint
  }
)

(define-map user-permissions
  { user: principal, dapp: principal }
  {
    permission-level: uint,
    granted-at: uint,
    expires-at: uint
  }
)

(define-data-var next-token-id uint u1)

(define-public (submit-identity (document-hash (buff 32)) (verification-level uint))
  (let ((user tx-sender))
    (asserts! (is-none (map-get? identities { user: user })) err-already-exists)
    (asserts! (<= verification-level u3) err-invalid-status)
    (try! (stx-transfer? (var-get verification-fee) user contract-owner))
    (map-set identities
      { user: user }
      {
        document-hash: document-hash,
        verification-status: u0,
        verified-at: u0,
        expires-at: (+ stacks-block-height u52560),
        verification-level: verification-level
      }
    )
    (ok true)
  )
)

(define-public (add-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set verifiers
      { verifier: verifier }
      {
        is-active: true,
        reputation-score: u100,
        total-verifications: u0
      }
    )
    (ok true)
  )
)

(define-public (verify-identity (user principal) (approved bool))
  (let (
    (verifier-data (unwrap! (map-get? verifiers { verifier: tx-sender }) err-unauthorized))
    (identity-data (unwrap! (map-get? identities { user: user }) err-not-found))
  )
    (asserts! (get is-active verifier-data) err-unauthorized)
    (asserts! (is-eq (get verification-status identity-data) u0) err-invalid-status)
    (map-set identities
      { user: user }
      (merge identity-data {
        verification-status: (if approved u2 u1),
        verified-at: stacks-block-height
      })
    )
    (map-set verifiers
      { verifier: tx-sender }
      (merge verifier-data {
        total-verifications: (+ (get total-verifications verifier-data) u1),
        reputation-score: (if approved 
          (+ (get reputation-score verifier-data) u1)
          (if (> (get reputation-score verifier-data) u0)
            (- (get reputation-score verifier-data) u1)
            u0
          )
        )
      })
    )
    (ok approved)
  )
)

(define-public (create-access-token (granted-to principal) (access-level uint) (duration uint))
  (let (
    (token-id (var-get next-token-id))
    (user tx-sender)
    (identity-data (unwrap! (map-get? identities { user: user }) err-not-found))
  )
    (asserts! (is-eq (get verification-status identity-data) u2) err-unauthorized)
    (asserts! (<= access-level (get verification-level identity-data)) err-unauthorized)
    (asserts! (> (get expires-at identity-data) stacks-block-height) err-expired)
    (try! (stx-transfer? (var-get access-token-price) user contract-owner))
    (map-set access-tokens
      { token-id: token-id }
      {
        owner: user,
        granted-to: granted-to,
        expires-at: (+ stacks-block-height duration),
        access-level: access-level,
        is-active: true
      }
    )
    (var-set next-token-id (+ token-id u1))
    (ok token-id)
  )
)

(define-public (register-dapp (name (string-ascii 50)))
  (begin
    (asserts! (is-none (map-get? dapp-registrations { dapp: tx-sender })) err-already-exists)
    (map-set dapp-registrations
      { dapp: tx-sender }
      {
        name: name,
        is-approved: false,
        access-count: u0
      }
    )
    (ok true)
  )
)

(define-public (approve-dapp (dapp principal))
  (let ((dapp-data (unwrap! (map-get? dapp-registrations { dapp: dapp }) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set dapp-registrations
      { dapp: dapp }
      (merge dapp-data { is-approved: true })
    )
    (ok true)
  )
)

(define-public (grant-dapp-permission (dapp principal) (permission-level uint) (duration uint))
  (let (
    (user tx-sender)
    (identity-data (unwrap! (map-get? identities { user: user }) err-not-found))
    (dapp-data (unwrap! (map-get? dapp-registrations { dapp: dapp }) err-not-found))
  )
    (asserts! (is-eq (get verification-status identity-data) u2) err-unauthorized)
    (asserts! (get is-approved dapp-data) err-unauthorized)
    (asserts! (<= permission-level (get verification-level identity-data)) err-unauthorized)
    (asserts! (> (get expires-at identity-data) stacks-block-height) err-expired)
    (map-set user-permissions
      { user: user, dapp: dapp }
      {
        permission-level: permission-level,
        granted-at: stacks-block-height,
        expires-at: (+ stacks-block-height duration)
      }
    )
    (ok true)
  )
)

(define-public (verify-access-token (token-id uint))
  (let (
    (token-data (unwrap! (map-get? access-tokens { token-id: token-id }) err-not-found))
    (requester tx-sender)
  )
    (asserts! (is-eq (get granted-to token-data) requester) err-unauthorized)
    (asserts! (get is-active token-data) err-unauthorized)
    (asserts! (> (get expires-at token-data) stacks-block-height) err-expired)
    (ok {
      access-level: (get access-level token-data),
      owner: (get owner token-data),
      expires-at: (get expires-at token-data)
    })
  )
)

(define-public (revoke-access-token (token-id uint))
  (let ((token-data (unwrap! (map-get? access-tokens { token-id: token-id }) err-not-found)))
    (asserts! (is-eq (get owner token-data) tx-sender) err-unauthorized)
    (map-set access-tokens
      { token-id: token-id }
      (merge token-data { is-active: false })
    )
    (ok true)
  )
)

(define-public (update-verification-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set verification-fee new-fee)
    (ok true)
  )
)

(define-public (update-access-token-price (new-price uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set access-token-price new-price)
    (ok true)
  )
)

(define-read-only (get-identity (user principal))
  (map-get? identities { user: user })
)

(define-read-only (get-verifier (verifier principal))
  (map-get? verifiers { verifier: verifier })
)

(define-read-only (get-access-token (token-id uint))
  (map-get? access-tokens { token-id: token-id })
)

(define-read-only (get-dapp-registration (dapp principal))
  (map-get? dapp-registrations { dapp: dapp })
)

(define-read-only (get-user-permission (user principal) (dapp principal))
  (map-get? user-permissions { user: user, dapp: dapp })
)

(define-read-only (get-verification-fee)
  (var-get verification-fee)
)

(define-read-only (get-access-token-price)
  (var-get access-token-price)
)

(define-read-only (is-identity-verified (user principal))
  (match (map-get? identities { user: user })
    identity-data (and 
      (is-eq (get verification-status identity-data) u2)
      (> (get expires-at identity-data) stacks-block-height)
    )
    false
  )
)

(define-map verification-history
  { history-id: uint }
  {
    user: principal,
    action: (string-ascii 20),
    actor: principal,
    timestamp: uint,
    old-status: uint,
    new-status: uint,
    metadata: (string-ascii 100)
  }
)

(define-data-var next-history-id uint u1)

(define-private (record-verification-event (user principal) (action (string-ascii 20)) (old-status uint) (new-status uint) (metadata (string-ascii 100)))
  (let ((history-id (var-get next-history-id)))
    (map-set verification-history
      { history-id: history-id }
      {
        user: user,
        action: action,
        actor: tx-sender,
        timestamp: stacks-block-height,
        old-status: old-status,
        new-status: new-status,
        metadata: metadata
      }
    )
    (var-set next-history-id (+ history-id u1))
    (ok history-id)
  )
)

(define-public (get-verification-history (user principal) (limit uint))
  (let ((max-limit (if (> limit u50) u50 limit)))
    (ok (list))
  )
)

(define-private (get-history-id (n uint))
  n
)

(define-private (is-user-history (history-id uint) (target-user principal))
  (match (map-get? verification-history { history-id: history-id })
    history-data (is-eq (get user history-data) target-user)
    false
  )
)

(define-private (get-history-entry (history-id uint))
  (map-get? verification-history { history-id: history-id })
)

(define-read-only (get-total-history-entries)
  (- (var-get next-history-id) u1)
)

(define-read-only (get-history-entry-by-id (history-id uint))
  (map-get? verification-history { history-id: history-id })
)
