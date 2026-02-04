;; title: timebox-violation-severity-index
;; version: 1.0.0
;; summary: Monitors time estimation accuracy and tracks scope creep severity
;; description: Tracks how estimated task durations evolve into significantly larger efforts,
;;              measuring the severity of scope expansion and architectural changes.

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-time (err u201))
(define-constant err-invalid-severity (err u202))
(define-constant err-timebox-not-found (err u203))
(define-constant err-timebox-already-exists (err u204))
(define-constant err-unauthorized (err u205))
(define-constant err-timebox-not-started (err u206))
(define-constant err-timebox-already-completed (err u207))

;; Severity level constants (multiplier of original estimate)
(define-constant severity-low u2)        ;; 2x original estimate
(define-constant severity-medium u5)     ;; 5x original estimate
(define-constant severity-high u10)      ;; 10x original estimate
(define-constant severity-critical u20)  ;; 20x+ original estimate

;; Scope expansion types
(define-constant scope-refactor u1)
(define-constant scope-architectural-change u2)
(define-constant scope-new-feature u3)
(define-constant scope-dependency-upgrade u4)
(define-constant scope-documentation u5)

;; data vars
;;
(define-data-var total-timeboxes-tracked uint u0)
(define-data-var total-violations uint u0)
(define-data-var total-severity-score uint u0)
(define-data-var worst-violation-multiplier uint u0)

;; data maps
;;

;; Main timebox tracking map
(define-map timeboxes
  { timebox-id: uint }
  {
    creator: principal,
    task-name: (string-ascii 256),
    estimated-duration: uint,
    actual-duration: uint,
    started-at: uint,
    completed-at: uint,
    is-active: bool,
    is-completed: bool,
    severity-level: uint,
    violation-multiplier: uint
  }
)

;; Scope expansion tracking
(define-map scope-expansions
  { timebox-id: uint, expansion-id: uint }
  {
    expansion-type: uint,
    description: (string-ascii 256),
    estimated-additional-time: uint,
    recorded-at: uint
  }
)

;; Architectural changes that emerged from simple fixes
(define-map architectural-changes
  { timebox-id: uint, change-id: uint }
  {
    original-scope: (string-ascii 256),
    new-scope: (string-ascii 256),
    justification: (string-ascii 256),
    recorded-at: uint
  }
)

;; User statistics
(define-map user-timebox-stats
  { user: principal }
  {
    total-timeboxes: uint,
    total-violations: uint,
    average-multiplier: uint,
    worst-multiplier: uint,
    on-time-completions: uint
  }
)

;; Timebox counter per user
(define-map user-timebox-counter
  { user: principal }
  { counter: uint }
)

;; Expansion counter per timebox
(define-map timebox-expansion-counter
  { timebox-id: uint }
  { counter: uint }
)

;; Change counter per timebox
(define-map timebox-change-counter
  { timebox-id: uint }
  { counter: uint }
)

;; private functions
;;

;; Get next timebox ID for a user
(define-private (get-next-timebox-id (user principal))
  (let
    (
      (current-counter (default-to u0 (get counter (map-get? user-timebox-counter { user: user }))))
      (next-id (+ current-counter u1))
    )
    (map-set user-timebox-counter { user: user } { counter: next-id })
    next-id
  )
)

;; Calculate severity level based on multiplier
(define-private (calculate-severity (multiplier uint))
  (if (>= multiplier severity-critical)
      u4
      (if (>= multiplier severity-high)
          u3
          (if (>= multiplier severity-medium)
              u2
              (if (>= multiplier severity-low)
                  u1
                  u0))))
)

;; Update user statistics
(define-private (update-user-timebox-stats (user principal) (multiplier uint) (is-violation bool))
  (let
    (
      (current-stats (default-to 
        { total-timeboxes: u0, total-violations: u0, average-multiplier: u0, worst-multiplier: u0, on-time-completions: u0 }
        (map-get? user-timebox-stats { user: user })
      ))
      (new-total (+ (get total-timeboxes current-stats) u1))
      (new-violations (if is-violation (+ (get total-violations current-stats) u1) (get total-violations current-stats)))
      (new-on-time (if is-violation (get on-time-completions current-stats) (+ (get on-time-completions current-stats) u1)))
      (new-worst (if (> multiplier (get worst-multiplier current-stats)) multiplier (get worst-multiplier current-stats)))
    )
    (map-set user-timebox-stats { user: user }
      {
        total-timeboxes: new-total,
        total-violations: new-violations,
        average-multiplier: (get average-multiplier current-stats),
        worst-multiplier: new-worst,
        on-time-completions: new-on-time
      }
    )
    true
  )
)

;; Get next expansion ID for a timebox
(define-private (get-next-expansion-id (timebox-id uint))
  (let
    (
      (current-counter (default-to u0 (get counter (map-get? timebox-expansion-counter { timebox-id: timebox-id }))))
      (next-id (+ current-counter u1))
    )
    (map-set timebox-expansion-counter { timebox-id: timebox-id } { counter: next-id })
    next-id
  )
)

;; Get next change ID for a timebox
(define-private (get-next-change-id (timebox-id uint))
  (let
    (
      (current-counter (default-to u0 (get counter (map-get? timebox-change-counter { timebox-id: timebox-id }))))
      (next-id (+ current-counter u1))
    )
    (map-set timebox-change-counter { timebox-id: timebox-id } { counter: next-id })
    next-id
  )
)

;; public functions
;;

;; Create a new timebox with estimated duration
(define-public (create-timebox (task-name (string-ascii 256)) (estimated-duration uint))
  (let
    (
      (timebox-id (get-next-timebox-id tx-sender))
      (current-block stacks-block-height)
    )
    (asserts! (> estimated-duration u0) err-invalid-time)
    (asserts! (is-none (map-get? timeboxes { timebox-id: timebox-id })) err-timebox-already-exists)
    
    (map-set timeboxes { timebox-id: timebox-id }
      {
        creator: tx-sender,
        task-name: task-name,
        estimated-duration: estimated-duration,
        actual-duration: u0,
        started-at: u0,
        completed-at: u0,
        is-active: false,
        is-completed: false,
        severity-level: u0,
        violation-multiplier: u0
      }
    )
    
    (var-set total-timeboxes-tracked (+ (var-get total-timeboxes-tracked) u1))
    
    (ok timebox-id)
  )
)

;; Start working on a timebox
(define-public (start-timebox (timebox-id uint))
  (let
    (
      (timebox (unwrap! (map-get? timeboxes { timebox-id: timebox-id }) err-timebox-not-found))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq (get creator timebox) tx-sender) err-unauthorized)
    (asserts! (not (get is-active timebox)) err-timebox-already-exists)
    (asserts! (not (get is-completed timebox)) err-timebox-already-completed)
    
    (map-set timeboxes { timebox-id: timebox-id }
      (merge timebox {
        started-at: current-block,
        is-active: true
      })
    )
    
    (ok true)
  )
)

;; Complete a timebox and calculate violation
(define-public (complete-timebox (timebox-id uint))
  (let
    (
      (timebox (unwrap! (map-get? timeboxes { timebox-id: timebox-id }) err-timebox-not-found))
      (current-block stacks-block-height)
      (actual-duration (- current-block (get started-at timebox)))
      (estimated (get estimated-duration timebox))
      (multiplier (if (> actual-duration u0) (/ actual-duration estimated) u0))
      (severity (calculate-severity multiplier))
      (is-violation (> multiplier u1))
    )
    (asserts! (is-eq (get creator timebox) tx-sender) err-unauthorized)
    (asserts! (get is-active timebox) err-timebox-not-started)
    (asserts! (not (get is-completed timebox)) err-timebox-already-completed)
    
    (map-set timeboxes { timebox-id: timebox-id }
      (merge timebox {
        actual-duration: actual-duration,
        completed-at: current-block,
        is-active: false,
        is-completed: true,
        severity-level: severity,
        violation-multiplier: multiplier
      })
    )
    
    ;; Update global stats
    (if is-violation
        (begin
          (var-set total-violations (+ (var-get total-violations) u1))
          (var-set total-severity-score (+ (var-get total-severity-score) severity))
          (if (> multiplier (var-get worst-violation-multiplier))
              (var-set worst-violation-multiplier multiplier)
              true
          )
        )
        true
    )
    
    (update-user-timebox-stats tx-sender multiplier is-violation)
    
    (ok multiplier)
  )
)

;; Record a scope expansion
(define-public (record-scope-expansion
    (timebox-id uint)
    (expansion-type uint)
    (description (string-ascii 256))
    (estimated-additional-time uint)
  )
  (let
    (
      (timebox (unwrap! (map-get? timeboxes { timebox-id: timebox-id }) err-timebox-not-found))
      (expansion-id (get-next-expansion-id timebox-id))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq (get creator timebox) tx-sender) err-unauthorized)
    (asserts! (get is-active timebox) err-timebox-not-started)
    (asserts! (and (>= expansion-type u1) (<= expansion-type u5)) err-invalid-severity)
    
    (map-set scope-expansions
      { timebox-id: timebox-id, expansion-id: expansion-id }
      {
        expansion-type: expansion-type,
        description: description,
        estimated-additional-time: estimated-additional-time,
        recorded-at: current-block
      }
    )
    
    (ok expansion-id)
  )
)

;; Record an architectural change that emerged
(define-public (record-architectural-change
    (timebox-id uint)
    (original-scope (string-ascii 256))
    (new-scope (string-ascii 256))
    (justification (string-ascii 256))
  )
  (let
    (
      (timebox (unwrap! (map-get? timeboxes { timebox-id: timebox-id }) err-timebox-not-found))
      (change-id (get-next-change-id timebox-id))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq (get creator timebox) tx-sender) err-unauthorized)
    (asserts! (get is-active timebox) err-timebox-not-started)
    
    (map-set architectural-changes
      { timebox-id: timebox-id, change-id: change-id }
      {
        original-scope: original-scope,
        new-scope: new-scope,
        justification: justification,
        recorded-at: current-block
      }
    )
    
    (ok change-id)
  )
)

;; read only functions
;;

;; Get timebox details
(define-read-only (get-timebox (timebox-id uint))
  (ok (map-get? timeboxes { timebox-id: timebox-id }))
)

;; Get scope expansion details
(define-read-only (get-scope-expansion (timebox-id uint) (expansion-id uint))
  (ok (map-get? scope-expansions { timebox-id: timebox-id, expansion-id: expansion-id }))
)

;; Get architectural change details
(define-read-only (get-architectural-change (timebox-id uint) (change-id uint))
  (ok (map-get? architectural-changes { timebox-id: timebox-id, change-id: change-id }))
)

;; Get user timebox statistics
(define-read-only (get-user-timebox-stats (user principal))
  (ok (map-get? user-timebox-stats { user: user }))
)

;; Get global statistics
(define-read-only (get-global-timebox-stats)
  (ok {
    total-timeboxes: (var-get total-timeboxes-tracked),
    total-violations: (var-get total-violations),
    total-severity: (var-get total-severity-score),
    worst-multiplier: (var-get worst-violation-multiplier)
  })
)

;; Calculate severity for a given multiplier (public for testing)
(define-read-only (get-severity-level (multiplier uint))
  (ok (calculate-severity multiplier))
)

;; Check if timebox is active
(define-read-only (is-timebox-active (timebox-id uint))
  (match (map-get? timeboxes { timebox-id: timebox-id })
    timebox (ok (get is-active timebox))
    (err err-timebox-not-found)
  )
)

;; Check if timebox is completed
(define-read-only (is-timebox-completed (timebox-id uint))
  (match (map-get? timeboxes { timebox-id: timebox-id })
    timebox (ok (get is-completed timebox))
    (err err-timebox-not-found)
  )
)
