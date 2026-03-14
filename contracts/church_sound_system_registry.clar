;; title: church_sound_system_registry
;; version: 1.0.0
;; summary: Smart contract for Church Sound System Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-map sound-systems
  { system-id: uint }
  {
    church-name: (string-ascii 100),
    location: (string-ascii 100),
    owner: principal,
    speakers-count: uint,
    power-watts: uint,
    installed-at: uint,
    is-active: bool
  }
)

(define-map technician-access
  { system-id: uint, technician: principal }
  { access-level: uint, granted-at: uint }
)

(define-map maintenance-logs
  { log-id: uint }
  {
    system-id: uint,
    technician: principal,
    work-type: (string-ascii 50),
    description: (string-ascii 200),
    logged-at: uint
  }
)

(define-data-var system-counter uint u0)
(define-data-var log-counter uint u0)

(define-public (register-sound-system (church-name (string-ascii 100)) (location (string-ascii 100)) (speakers uint) (power uint))
  (let ((system-id (var-get system-counter)))
    (if (> speakers u0)
      (begin
        (map-set sound-systems
          { system-id: system-id }
          {
            church-name: church-name,
            location: location,
            owner: tx-sender,
            speakers-count: speakers,
            power-watts: power,
            installed-at: burn-block-height,
            is-active: true
          }
        )
        (var-set system-counter (+ system-id u1))
        (ok system-id)
      )
      (err ERR-INVALID-INPUT)
    )
  )
)

(define-public (grant-technician-access (system-id uint) (technician principal) (access-level uint))
  (let ((system (map-get? sound-systems { system-id: system-id })))
    (if (is-none system)
      (err ERR-NOT-FOUND)
      (if (is-eq tx-sender (get owner (unwrap-panic system)))
        (begin
          (map-set technician-access
            { system-id: system-id, technician: technician }
            { access-level: access-level, granted-at: burn-block-height }
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
    )
  )
)

(define-public (log-maintenance (system-id uint) (work-type (string-ascii 50)) (description (string-ascii 200)))
  (let ((access (map-get? technician-access { system-id: system-id, technician: tx-sender })))
    (if (is-none access)
      (err ERR-UNAUTHORIZED)
      (let ((log-id (var-get log-counter)))
        (map-set maintenance-logs
          { log-id: log-id }
          {
            system-id: system-id,
            technician: tx-sender,
            work-type: work-type,
            description: description,
            logged-at: burn-block-height
          }
        )
        (var-set log-counter (+ log-id u1))
        (ok log-id)
      )
    )
  )
)

(define-public (deactivate-system (system-id uint))
  (let ((system (map-get? sound-systems { system-id: system-id })))
    (if (is-none system)
      (err ERR-NOT-FOUND)
      (if (is-eq tx-sender (get owner (unwrap-panic system)))
        (begin
          (map-set sound-systems
            { system-id: system-id }
            (merge (unwrap-panic system) { is-active: false })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
    )
  )
)

(define-read-only (get-system-details (system-id uint))
  (map-get? sound-systems { system-id: system-id })
)

(define-read-only (get-technician-access (system-id uint) (technician principal))
  (map-get? technician-access { system-id: system-id, technician: technician })
)

(define-read-only (get-maintenance-log (log-id uint))
  (map-get? maintenance-logs { log-id: log-id })
)
