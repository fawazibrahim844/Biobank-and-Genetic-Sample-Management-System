;; Compensation Management Contract
;; Manages transparent participant compensation for research participation with audit trails

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u400))
(define-constant ERR-PARTICIPANT-NOT-FOUND (err u401))
(define-constant ERR-PAYMENT-NOT-FOUND (err u402))
(define-constant ERR-INSUFFICIENT-FUNDS (err u403))
(define-constant ERR-INVALID-AMOUNT (err u404))
(define-constant ERR-PAYMENT-ALREADY-PROCESSED (err u405))
(define-constant ERR-SCHEDULE-NOT-FOUND (err u406))
(define-constant ERR-INVALID-STATUS (err u407))
(define-constant ERR-MILESTONE-NOT-MET (err u408))
(define-constant ERR-INVALID-INPUT (err u409))
(define-constant ERR-PAYMENT-EXPIRED (err u410))

;; Data Variables
(define-data-var contract-active bool true)
(define-data-var total-participants uint u0)
(define-data-var total-payments uint u0)
(define-data-var total-disbursed uint u0)
(define-data-var next-payment-id uint u1)
(define-data-var next-schedule-id uint u1)

;; Data Maps
(define-map participant-profiles
  { participant-id: principal }
  {
    enrollment-date: uint,
    total-earned: uint,
    total-received: uint,
    pending-amount: uint,
    payment-method: (string-ascii 50),
    tax-id: (string-ascii 50),
    address-hash: (string-ascii 64),
    status: (string-ascii 20),
    last-payment: (optional uint),
    compliance-verified: bool
  }
)

(define-map compensation-schedules
  { schedule-id: uint }
  {
    research-type: (string-ascii 50),
    activity-type: (string-ascii 50),
    base-amount: uint,
    currency: (string-ascii 10),
    payment-frequency: (string-ascii 20),
    milestone-requirements: (list 10 (string-ascii 100)),
    bonus-criteria: (string-ascii 200),
    bonus-amount: uint,
    effective-date: uint,
    expiry-date: (optional uint),
    created-by: principal,
    active: bool
  }
)

(define-map payment-records
  { payment-id: uint }
  {
    participant-id: principal,
    schedule-id: uint,
    activity-type: (string-ascii 50),
    base-amount: uint,
    bonus-amount: uint,
    total-amount: uint,
    currency: (string-ascii 10),
    payment-reason: (string-ascii 200),
    milestone-completed: (string-ascii 100),
    earned-date: uint,
    due-date: uint,
    processed-date: (optional uint),
    status: (string-ascii 20),
    transaction-hash: (optional (string-ascii 64)),
    tax-withheld: uint,
    net-amount: uint,
    processed-by: (optional principal)
  }
)

(define-map payment-batches
  { batch-id: uint }
  {
    batch-date: uint,
    total-payments: uint,
    total-amount: uint,
    currency: (string-ascii 10),
    payment-method: (string-ascii 50),
    processed-by: principal,
    status: (string-ascii 20),
    completion-date: (optional uint),
    notes: (string-ascii 200)
  }
)

(define-map milestone-tracking
  { participant-id: principal, milestone: (string-ascii 100) }
  {
    completion-date: uint,
    verified-by: principal,
    verification-notes: (string-ascii 200),
    compensation-earned: uint,
    payment-id: (optional uint)
  }
)

(define-map tax-records
  { participant-id: principal, tax-year: uint }
  {
    total-compensation: uint,
    total-tax-withheld: uint,
    currency: (string-ascii 10),
    payment-count: uint,
    reporting-status: (string-ascii 20),
    form-generated: bool,
    submission-date: (optional uint)
  }
)

(define-map authorized-payroll-officers
  { officer-id: principal }
  {
    institution: (string-ascii 100),
    authorization-level: uint,
    authorized-amount-limit: uint,
    certification-date: uint,
    expiry-date: uint,
    active: bool
  }
)

;; Counters for unique IDs
(define-data-var next-batch-id uint u1)

;; Read-only functions

(define-read-only (get-participant-profile (participant-id principal))
  (map-get? participant-profiles { participant-id: participant-id })
)

(define-read-only (get-compensation-schedule (schedule-id uint))
  (map-get? compensation-schedules { schedule-id: schedule-id })
)

(define-read-only (get-payment-record (payment-id uint))
  (map-get? payment-records { payment-id: payment-id })
)

(define-read-only (get-payment-batch (batch-id uint))
  (map-get? payment-batches { batch-id: batch-id })
)

(define-read-only (get-milestone-status (participant-id principal) (milestone (string-ascii 100)))
  (map-get? milestone-tracking { participant-id: participant-id, milestone: milestone })
)

(define-read-only (get-tax-record (participant-id principal) (tax-year uint))
  (map-get? tax-records { participant-id: participant-id, tax-year: tax-year })
)

(define-read-only (is-participant-enrolled (participant-id principal))
  (match (map-get? participant-profiles { participant-id: participant-id })
    profile-data (is-eq (get status profile-data) "active")
    false
  )
)

(define-read-only (calculate-compensation
  (schedule-id uint)
  (milestones-completed (list 10 (string-ascii 100)))
)
  (match (map-get? compensation-schedules { schedule-id: schedule-id })
    schedule-data
    (let
      (
        (base-amount (get base-amount schedule-data))
        (bonus-amount (get bonus-amount schedule-data))
        (required-milestones (get milestone-requirements schedule-data))
        (completed-count (len milestones-completed))
        (required-count (len required-milestones))
      )
      {
        base-compensation: base-amount,
        bonus-eligible: (>= completed-count required-count),
        bonus-amount: (if (>= completed-count required-count) bonus-amount u0),
        total-amount: (+ base-amount (if (>= completed-count required-count) bonus-amount u0))
      }
    )
    { base-compensation: u0, bonus-eligible: false, bonus-amount: u0, total-amount: u0 }
  )
)

(define-read-only (get-pending-payments (participant-id principal))
  (match (map-get? participant-profiles { participant-id: participant-id })
    profile-data (get pending-amount profile-data)
    u0
  )
)

(define-read-only (is-payroll-officer-authorized (officer-id principal) (amount uint))
  (match (map-get? authorized-payroll-officers { officer-id: officer-id })
    officer-data
    (and
      (get active officer-data)
      (< block-height (get expiry-date officer-data))
      (<= amount (get authorized-amount-limit officer-data))
    )
    false
  )
)

(define-read-only (get-contract-stats)
  {
    active: (var-get contract-active),
    total-participants: (var-get total-participants),
    total-payments: (var-get total-payments),
    total-disbursed: (var-get total-disbursed),
    next-payment-id: (var-get next-payment-id),
    contract-owner: CONTRACT-OWNER
  }
)

;; Public functions

(define-public (enroll-participant
  (participant-data {
    payment-method: (string-ascii 50),
    tax-id: (string-ascii 50),
    address-hash: (string-ascii 64)
  })
)
  (let
    (
      (participant-id tx-sender)
      (current-time block-height)
    )
    (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (map-get? participant-profiles { participant-id: participant-id })) ERR-PARTICIPANT-NOT-FOUND)
    (asserts! (> (len (get payment-method participant-data)) u0) ERR-INVALID-INPUT)

    (map-set participant-profiles
      { participant-id: participant-id }
      {
        enrollment-date: current-time,
        total-earned: u0,
        total-received: u0,
        pending-amount: u0,
        payment-method: (get payment-method participant-data),
        tax-id: (get tax-id participant-data),
        address-hash: (get address-hash participant-data),
        status: "active",
        last-payment: none,
        compliance-verified: false
      }
    )

    (var-set total-participants (+ (var-get total-participants) u1))

    (print { event: "participant-enrolled", participant-id: participant-id })
    (ok participant-id)
  )
)

(define-public (create-compensation-schedule
  (schedule-data {
    research-type: (string-ascii 50),
    activity-type: (string-ascii 50),
    base-amount: uint,
    currency: (string-ascii 10),
    payment-frequency: (string-ascii 20),
    milestone-requirements: (list 10 (string-ascii 100)),
    bonus-criteria: (string-ascii 200),
    bonus-amount: uint,
    expiry-date: (optional uint)
  })
)
  (let
    (
      (schedule-id (var-get next-schedule-id))
      (current-time block-height)
    )
    (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> (get base-amount schedule-data) u0) ERR-INVALID-AMOUNT)
    (asserts! (> (len (get research-type schedule-data)) u0) ERR-INVALID-INPUT)

    (map-set compensation-schedules
      { schedule-id: schedule-id }
      {
        research-type: (get research-type schedule-data),
        activity-type: (get activity-type schedule-data),
        base-amount: (get base-amount schedule-data),
        currency: (get currency schedule-data),
        payment-frequency: (get payment-frequency schedule-data),
        milestone-requirements: (get milestone-requirements schedule-data),
        bonus-criteria: (get bonus-criteria schedule-data),
        bonus-amount: (get bonus-amount schedule-data),
        effective-date: current-time,
        expiry-date: (get expiry-date schedule-data),
        created-by: tx-sender,
        active: true
      }
    )

    (var-set next-schedule-id (+ schedule-id u1))

    (print { event: "compensation-schedule-created", schedule-id: schedule-id, research-type: (get research-type schedule-data) })
    (ok schedule-id)
  )
)

(define-public (record-milestone-completion
  (participant-id principal)
  (milestone (string-ascii 100))
  (verification-notes (string-ascii 200))
)
  (let
    (
      (current-time block-height)
    )
    (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
    (asserts! (is-participant-enrolled participant-id) ERR-PARTICIPANT-NOT-FOUND)
    (asserts! (is-none (map-get? milestone-tracking { participant-id: participant-id, milestone: milestone })) ERR-MILESTONE-NOT-MET)

    (map-set milestone-tracking
      { participant-id: participant-id, milestone: milestone }
      {
        completion-date: current-time,
        verified-by: tx-sender,
        verification-notes: verification-notes,
        compensation-earned: u0,
        payment-id: none
      }
    )

    (print { event: "milestone-completed", participant-id: participant-id, milestone: milestone })
    (ok true)
  )
)

(define-public (create-payment
  (participant-id principal)
  (schedule-id uint)
  (milestone-completed (string-ascii 100))
  (payment-reason (string-ascii 200))
)
  (let
    (
      (payment-id (var-get next-payment-id))
      (participant-profile (unwrap! (map-get? participant-profiles { participant-id: participant-id }) ERR-PARTICIPANT-NOT-FOUND))
      (schedule-data (unwrap! (map-get? compensation-schedules { schedule-id: schedule-id }) ERR-SCHEDULE-NOT-FOUND))
      (current-time block-height)
      (due-date (+ current-time u144)) ;; 1 day in blocks
      (base-amount (get base-amount schedule-data))
      (bonus-amount (get bonus-amount schedule-data))
      (total-amount (+ base-amount bonus-amount))
      (tax-rate u15) ;; 15% tax rate
      (tax-withheld (/ (* total-amount tax-rate) u100))
      (net-amount (- total-amount tax-withheld))
    )
    (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
    (asserts! (is-payroll-officer-authorized tx-sender total-amount) ERR-NOT-AUTHORIZED)
    (asserts! (get active schedule-data) ERR-SCHEDULE-NOT-FOUND)
    (asserts! (is-some (map-get? milestone-tracking { participant-id: participant-id, milestone: milestone-completed })) ERR-MILESTONE-NOT-MET)

    ;; Create payment record
    (map-set payment-records
      { payment-id: payment-id }
      {
        participant-id: participant-id,
        schedule-id: schedule-id,
        activity-type: (get activity-type schedule-data),
        base-amount: base-amount,
        bonus-amount: bonus-amount,
        total-amount: total-amount,
        currency: (get currency schedule-data),
        payment-reason: payment-reason,
        milestone-completed: milestone-completed,
        earned-date: current-time,
        due-date: due-date,
        processed-date: none,
        status: "pending",
        transaction-hash: none,
        tax-withheld: tax-withheld,
        net-amount: net-amount,
        processed-by: none
      }
    )

    ;; Update participant profile
    (map-set participant-profiles
      { participant-id: participant-id }
      (merge participant-profile
        {
          total-earned: (+ (get total-earned participant-profile) total-amount),
          pending-amount: (+ (get pending-amount participant-profile) net-amount)
        }
      )
    )

    ;; Update milestone tracking
    (map-set milestone-tracking
      { participant-id: participant-id, milestone: milestone-completed }
      (merge
        (unwrap! (map-get? milestone-tracking { participant-id: participant-id, milestone: milestone-completed }) ERR-MILESTONE-NOT-MET)
        {
          compensation-earned: total-amount,
          payment-id: (some payment-id)
        }
      )
    )

    (var-set next-payment-id (+ payment-id u1))
    (var-set total-payments (+ (var-get total-payments) u1))

    (print { event: "payment-created", payment-id: payment-id, participant-id: participant-id, amount: total-amount })
    (ok payment-id)
  )
)

(define-public (process-payment (payment-id uint) (transaction-hash (string-ascii 64)))
  (let
    (
      (payment-data (unwrap! (map-get? payment-records { payment-id: payment-id }) ERR-PAYMENT-NOT-FOUND))
      (participant-profile (unwrap! (map-get? participant-profiles { participant-id: (get participant-id payment-data) }) ERR-PARTICIPANT-NOT-FOUND))
      (current-time block-height)
      (net-amount (get net-amount payment-data))
    )
    (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
    (asserts! (is-payroll-officer-authorized tx-sender (get total-amount payment-data)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status payment-data) "pending") ERR-PAYMENT-ALREADY-PROCESSED)
    (asserts! (< current-time (get due-date payment-data)) ERR-PAYMENT-EXPIRED)

    ;; Update payment record
    (map-set payment-records
      { payment-id: payment-id }
      (merge payment-data
        {
          processed-date: (some current-time),
          status: "processed",
          transaction-hash: (some transaction-hash),
          processed-by: (some tx-sender)
        }
      )
    )

    ;; Update participant profile
    (map-set participant-profiles
      { participant-id: (get participant-id payment-data) }
      (merge participant-profile
        {
          total-received: (+ (get total-received participant-profile) net-amount),
          pending-amount: (- (get pending-amount participant-profile) net-amount),
          last-payment: (some current-time)
        }
      )
    )

    ;; Update tax records
    (unwrap! (update-tax-record (get participant-id payment-data) (get total-amount payment-data) (get tax-withheld payment-data) (get currency payment-data)) ERR-INVALID-INPUT)

    (var-set total-disbursed (+ (var-get total-disbursed) net-amount))

    (print { event: "payment-processed", payment-id: payment-id, participant-id: (get participant-id payment-data), amount: net-amount })
    (ok true)
  )
)

(define-public (create-payment-batch
  (payment-ids (list 50 uint))
  (payment-method (string-ascii 50))
  (notes (string-ascii 200))
)
  (let
    (
      (batch-id (var-get next-batch-id))
      (current-time block-height)
      (batch-total (fold calculate-batch-total payment-ids u0))
    )
    (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
    (asserts! (is-payroll-officer-authorized tx-sender batch-total) ERR-NOT-AUTHORIZED)
    (asserts! (> (len payment-ids) u0) ERR-INVALID-INPUT)

    (map-set payment-batches
      { batch-id: batch-id }
      {
        batch-date: current-time,
        total-payments: (len payment-ids),
        total-amount: batch-total,
        currency: "USD",
        payment-method: payment-method,
        processed-by: tx-sender,
        status: "processing",
        completion-date: none,
        notes: notes
      }
    )

    (var-set next-batch-id (+ batch-id u1))

    (print { event: "payment-batch-created", batch-id: batch-id, total-payments: (len payment-ids), total-amount: batch-total })
    (ok batch-id)
  )
)

(define-public (update-participant-compliance (participant-id principal) (verified bool))
  (let
    (
      (participant-profile (unwrap! (map-get? participant-profiles { participant-id: participant-id }) ERR-PARTICIPANT-NOT-FOUND))
    )
    (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    (map-set participant-profiles
      { participant-id: participant-id }
      (merge participant-profile
        { compliance-verified: verified }
      )
    )

    (print { event: "compliance-updated", participant-id: participant-id, verified: verified })
    (ok true)
  )
)

;; Admin functions

(define-public (authorize-payroll-officer
  (officer-id principal)
  (institution (string-ascii 100))
  (authorization-level uint)
  (amount-limit uint)
  (expiry-date uint)
)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
    (asserts! (> authorization-level u0) ERR-INVALID-INPUT)
    (asserts! (> amount-limit u0) ERR-INVALID-AMOUNT)
    (asserts! (> expiry-date block-height) ERR-INVALID-INPUT)

    (map-set authorized-payroll-officers
      { officer-id: officer-id }
      {
        institution: institution,
        authorization-level: authorization-level,
        authorized-amount-limit: amount-limit,
        certification-date: block-height,
        expiry-date: expiry-date,
        active: true
      }
    )

    (print { event: "payroll-officer-authorized", officer-id: officer-id, institution: institution })
    (ok true)
  )
)

(define-public (toggle-contract-status)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    (var-set contract-active (not (var-get contract-active)))

    (print { event: "contract-status-toggled", active: (var-get contract-active) })
    (ok (var-get contract-active))
  )
)

;; Private functions

(define-private (calculate-batch-total (payment-id uint) (current-total uint))
  (match (map-get? payment-records { payment-id: payment-id })
    payment-data (+ current-total (get net-amount payment-data))
    current-total
  )
)

(define-private (update-tax-record
  (participant-id principal)
  (compensation uint)
  (tax-withheld uint)
  (currency (string-ascii 10))
)
  (let
    (
      (current-year (/ block-height u52560)) ;; Approximate blocks per year
      (current-record (default-to
        { total-compensation: u0, total-tax-withheld: u0, currency: currency, payment-count: u0, reporting-status: "active", form-generated: false, submission-date: none }
        (map-get? tax-records { participant-id: participant-id, tax-year: current-year })
      ))
    )
    (map-set tax-records
      { participant-id: participant-id, tax-year: current-year }
      {
        total-compensation: (+ (get total-compensation current-record) compensation),
        total-tax-withheld: (+ (get total-tax-withheld current-record) tax-withheld),
        currency: currency,
        payment-count: (+ (get payment-count current-record) u1),
        reporting-status: (get reporting-status current-record),
        form-generated: (get form-generated current-record),
        submission-date: (get submission-date current-record)
      }
    )
    (ok true)
  )
)
