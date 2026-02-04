;; title: context-switch-recursion-depth
;; version: 1.0.0
;; summary: Tracks context switching depth and distraction patterns in developer workflows
;; description: Monitors how many layers of distraction developers accumulate from their original task,
;;              including tabs opened, documentation visited, and issues explored.

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-depth (err u101))
(define-constant err-invalid-count (err u102))
(define-constant err-task-not-found (err u103))
(define-constant err-task-already-exists (err u104))
(define-constant err-unauthorized (err u105))

;; Maximum depth allowed for context switches
(define-constant max-context-depth u100)

;; Resource type constants
(define-constant resource-type-tab u1)
(define-constant resource-type-stackoverflow u2)
(define-constant resource-type-github-issue u3)
(define-constant resource-type-documentation u4)
(define-constant resource-type-other u5)

;; data vars
;;
(define-data-var total-tasks-tracked uint u0)
(define-data-var total-context-switches uint u0)
(define-data-var deepest-context-depth uint u0)
(define-data-var total-resources-opened uint u0)

;; data maps
;;

;; Main task tracking map - stores the original task and its context depth
(define-map tasks
  { task-id: uint }
  {
    creator: principal,
    original-task: (string-ascii 256),
    current-depth: uint,
    max-depth-reached: uint,
    total-switches: uint,
    created-at: uint,
    updated-at: uint,
    is-active: bool
  }
)

;; Context switch history for each task
(define-map context-switches
  { task-id: uint, switch-id: uint }
  {
    from-context: (string-ascii 256),
    to-context: (string-ascii 256),
    depth-level: uint,
    timestamp: uint
  }
)

;; Resource tracking - tabs, docs, issues opened during task
(define-map resources-opened
  { task-id: uint, resource-id: uint }
  {
    resource-type: uint,
    resource-description: (string-ascii 256),
    depth-when-opened: uint,
    timestamp: uint
  }
)

;; User statistics
(define-map user-stats
  { user: principal }
  {
    total-tasks: uint,
    total-switches: uint,
    average-depth: uint,
    highest-depth: uint
  }
)

;; Task counter per user
(define-map user-task-counter
  { user: principal }
  { counter: uint }
)

;; private functions
;;

;; Get next task ID for a user
(define-private (get-next-task-id (user principal))
  (let
    (
      (current-counter (default-to u0 (get counter (map-get? user-task-counter { user: user }))))
      (next-id (+ current-counter u1))
    )
    (map-set user-task-counter { user: user } { counter: next-id })
    next-id
  )
)

;; Update user statistics
(define-private (update-user-stats (user principal) (depth uint))
  (let
    (
      (current-stats (default-to 
        { total-tasks: u0, total-switches: u0, average-depth: u0, highest-depth: u0 }
        (map-get? user-stats { user: user })
      ))
      (new-total-tasks (+ (get total-tasks current-stats) u1))
      (new-highest-depth (if (> depth (get highest-depth current-stats)) 
                             depth 
                             (get highest-depth current-stats)))
    )
    (map-set user-stats { user: user }
      {
        total-tasks: new-total-tasks,
        total-switches: (get total-switches current-stats),
        average-depth: (get average-depth current-stats),
        highest-depth: new-highest-depth
      }
    )
    true
  )
)

;; public functions
;;

;; Create a new task to track
(define-public (create-task (original-task (string-ascii 256)))
  (let
    (
      (task-id (get-next-task-id tx-sender))
      (current-block stacks-block-height)
    )
    (asserts! (is-none (map-get? tasks { task-id: task-id })) err-task-already-exists)
    
    (map-set tasks { task-id: task-id }
      {
        creator: tx-sender,
        original-task: original-task,
        current-depth: u0,
        max-depth-reached: u0,
        total-switches: u0,
        created-at: current-block,
        updated-at: current-block,
        is-active: true
      }
    )
    
    (var-set total-tasks-tracked (+ (var-get total-tasks-tracked) u1))
    (update-user-stats tx-sender u0)
    
    (ok task-id)
  )
)

;; Record a context switch
(define-public (record-context-switch 
    (task-id uint) 
    (from-context (string-ascii 256)) 
    (to-context (string-ascii 256))
  )
  (let
    (
      (task (unwrap! (map-get? tasks { task-id: task-id }) err-task-not-found))
      (new-depth (+ (get current-depth task) u1))
      (switch-id (get total-switches task))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq (get creator task) tx-sender) err-unauthorized)
    (asserts! (get is-active task) err-task-not-found)
    (asserts! (<= new-depth max-context-depth) err-invalid-depth)
    
    ;; Record the context switch
    (map-set context-switches 
      { task-id: task-id, switch-id: switch-id }
      {
        from-context: from-context,
        to-context: to-context,
        depth-level: new-depth,
        timestamp: current-block
      }
    )
    
    ;; Update task
    (map-set tasks { task-id: task-id }
      (merge task {
        current-depth: new-depth,
        max-depth-reached: (if (> new-depth (get max-depth-reached task)) 
                               new-depth 
                               (get max-depth-reached task)),
        total-switches: (+ switch-id u1),
        updated-at: current-block
      })
    )
    
    ;; Update global stats
    (var-set total-context-switches (+ (var-get total-context-switches) u1))
    (if (> new-depth (var-get deepest-context-depth))
        (var-set deepest-context-depth new-depth)
        true
    )
    
    (ok new-depth)
  )
)

;; Record a resource opened (tab, doc, issue, etc.)
(define-public (record-resource-opened
    (task-id uint)
    (resource-type uint)
    (resource-description (string-ascii 256))
  )
  (let
    (
      (task (unwrap! (map-get? tasks { task-id: task-id }) err-task-not-found))
      (resource-id (var-get total-resources-opened))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq (get creator task) tx-sender) err-unauthorized)
    (asserts! (get is-active task) err-task-not-found)
    (asserts! (and (>= resource-type u1) (<= resource-type u5)) err-invalid-count)
    
    (map-set resources-opened
      { task-id: task-id, resource-id: resource-id }
      {
        resource-type: resource-type,
        resource-description: resource-description,
        depth-when-opened: (get current-depth task),
        timestamp: current-block
      }
    )
    
    (var-set total-resources-opened (+ resource-id u1))
    
    (ok resource-id)
  )
)

;; Complete a task and return to depth 0
(define-public (complete-task (task-id uint))
  (let
    (
      (task (unwrap! (map-get? tasks { task-id: task-id }) err-task-not-found))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq (get creator task) tx-sender) err-unauthorized)
    (asserts! (get is-active task) err-task-not-found)
    
    (map-set tasks { task-id: task-id }
      (merge task {
        current-depth: u0,
        is-active: false,
        updated-at: current-block
      })
    )
    
    (ok true)
  )
)

;; read only functions
;;

;; Get task details
(define-read-only (get-task (task-id uint))
  (ok (map-get? tasks { task-id: task-id }))
)

;; Get context switch details
(define-read-only (get-context-switch (task-id uint) (switch-id uint))
  (ok (map-get? context-switches { task-id: task-id, switch-id: switch-id }))
)

;; Get resource details
(define-read-only (get-resource (task-id uint) (resource-id uint))
  (ok (map-get? resources-opened { task-id: task-id, resource-id: resource-id }))
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-stats { user: user }))
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-tasks: (var-get total-tasks-tracked),
    total-switches: (var-get total-context-switches),
    deepest-depth: (var-get deepest-context-depth),
    total-resources: (var-get total-resources-opened)
  })
)

;; Check if task is active
(define-read-only (is-task-active (task-id uint))
  (match (map-get? tasks { task-id: task-id })
    task (ok (get is-active task))
    (err err-task-not-found)
  )
)
