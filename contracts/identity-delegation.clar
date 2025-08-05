(define-constant err-delegation-not-found (err u107))
(define-constant err-delegation-expired (err u108))
(define-constant err-invalid-delegation (err u109))
(define-constant err-self-delegation (err u110))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u103))
(define-constant err-expired (err u106))

(define-map identity-delegations
  { delegation-id: uint }
  {
    delegator: principal,
    delegate: principal,
    purpose: (string-ascii 30),
    access-level: uint,
    created-at: uint,
    expires-at: uint,
    is-active: bool,
    usage-count: uint,
    max-usage: uint,
  }
)

(define-map user-delegations
  {
    delegator: principal,
    delegate: principal,
  }
  { delegation-id: uint }
)

(define-data-var next-delegation-id uint u1)

(define-public (create-delegation
    (delegate principal)
    (purpose (string-ascii 30))
    (access-level uint)
    (duration uint)
    (max-usage uint)
  )
  (let (
      (delegator tx-sender)
      (delegation-id (var-get next-delegation-id))
      (identity-data (unwrap!
        (contract-call? .Decentralized-KYC-Identity-System get-identity delegator)
        err-not-found
      ))
    )
    (asserts! (not (is-eq delegator delegate)) err-self-delegation)
    (asserts! (is-eq (get verification-status identity-data) u2) err-unauthorized)
    (asserts! (> (get expires-at identity-data) stacks-block-height) err-expired)
    (asserts! (<= access-level (get verification-level identity-data))
      err-unauthorized
    )
    (asserts! (> max-usage u0) err-invalid-delegation)
    (map-set identity-delegations { delegation-id: delegation-id } {
      delegator: delegator,
      delegate: delegate,
      purpose: purpose,
      access-level: access-level,
      created-at: stacks-block-height,
      expires-at: (+ stacks-block-height duration),
      is-active: true,
      usage-count: u0,
      max-usage: max-usage,
    })
    (map-set user-delegations {
      delegator: delegator,
      delegate: delegate,
    } { delegation-id: delegation-id }
    )
    (var-set next-delegation-id (+ delegation-id u1))
    (ok delegation-id)
  )
)

(define-public (verify-delegation
    (delegate principal)
    (delegator principal)
  )
  (let (
      (delegation-mapping (unwrap!
        (map-get? user-delegations {
          delegator: delegator,
          delegate: delegate,
        })
        err-delegation-not-found
      ))
      (delegation-data (unwrap!
        (map-get? identity-delegations { delegation-id: (get delegation-id delegation-mapping) })
        err-delegation-not-found
      ))
    )
    (asserts! (get is-active delegation-data) err-invalid-delegation)
    (asserts! (> (get expires-at delegation-data) stacks-block-height)
      err-delegation-expired
    )
    (asserts!
      (< (get usage-count delegation-data) (get max-usage delegation-data))
      err-invalid-delegation
    )
    (map-set identity-delegations { delegation-id: (get delegation-id delegation-mapping) }
      (merge delegation-data { usage-count: (+ (get usage-count delegation-data) u1) })
    )
    (ok {
      access-level: (get access-level delegation-data),
      purpose: (get purpose delegation-data),
      expires-at: (get expires-at delegation-data),
      remaining-usage: (- (get max-usage delegation-data) (+ (get usage-count delegation-data) u1)),
    })
  )
)

(define-public (revoke-delegation (delegate principal))
  (let (
      (delegator tx-sender)
      (delegation-mapping (unwrap!
        (map-get? user-delegations {
          delegator: delegator,
          delegate: delegate,
        })
        err-delegation-not-found
      ))
      (delegation-data (unwrap!
        (map-get? identity-delegations { delegation-id: (get delegation-id delegation-mapping) })
        err-delegation-not-found
      ))
    )
    (map-set identity-delegations { delegation-id: (get delegation-id delegation-mapping) }
      (merge delegation-data { is-active: false })
    )
    (ok true)
  )
)

(define-read-only (get-delegation
    (delegator principal)
    (delegate principal)
  )
  (match (map-get? user-delegations {
    delegator: delegator,
    delegate: delegate,
  })
    delegation-mapping (map-get? identity-delegations { delegation-id: (get delegation-id delegation-mapping) })
    none
  )
)

(define-read-only (is-valid-delegation
    (delegator principal)
    (delegate principal)
  )
  (match (get-delegation delegator delegate)
    delegation-data (and
      (get is-active delegation-data)
      (> (get expires-at delegation-data) stacks-block-height)
      (< (get usage-count delegation-data) (get max-usage delegation-data))
    )
    false
  )
)
