
;; title: RegulatoryFine
;; version: 1.0.0
;; summary: Multi-signature wallet for regulatory penalties
;; description: A smart contract that manages regulatory fines requiring approval from both company and regulator

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-fine-not-found (err u102))
(define-constant err-fine-already-exists (err u103))
(define-constant err-already-approved (err u104))
(define-constant err-fine-already-paid (err u105))
(define-constant err-insufficient-funds (err u106))
(define-constant err-invalid-amount (err u107))
(define-constant err-not-fully-approved (err u108))
(define-constant err-regulator-already-set (err u109))
(define-constant err-company-already-set (err u110))

;; data vars
;;
(define-data-var regulator-principal (optional principal) none)
(define-data-var company-principal (optional principal) none)
(define-data-var fine-nonce uint u0)

;; data maps
;;
(define-map fines
  { fine-id: uint }
  {
    company: principal,
    regulator: principal,
    amount: uint,
    reason: (string-ascii 256),
    company-approved: bool,
    regulator-approved: bool,
    paid: bool,
    created-at: uint
  }
)

;; public functions
;;

;; Set the regulator principal (can only be called once by contract owner)
(define-public (set-regulator (regulator principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (var-get regulator-principal)) err-regulator-already-set)
    (ok (var-set regulator-principal (some regulator)))
  )
)

;; Set the company principal (can only be called once by contract owner)
(define-public (set-company (company principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (var-get company-principal)) err-company-already-set)
    (ok (var-set company-principal (some company)))
  )
)

;; Create a new fine (can only be called by regulator)
(define-public (create-fine (company principal) (amount uint) (reason (string-ascii 256)))
  (let
    (
      (fine-id (+ (var-get fine-nonce) u1))
      (regulator-addr (unwrap! (var-get regulator-principal) err-not-authorized))
    )
    (asserts! (is-eq tx-sender regulator-addr) err-not-authorized)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-none (map-get? fines { fine-id: fine-id })) err-fine-already-exists)

    (map-set fines
      { fine-id: fine-id }
      {
        company: company,
        regulator: tx-sender,
        amount: amount,
        reason: reason,
        company-approved: false,
        regulator-approved: true,  ;; Auto-approved by regulator on creation
        paid: false,
        created-at: block-height
      }
    )
    (var-set fine-nonce fine-id)
    (ok fine-id)
  )
)

;; Company approves the fine
(define-public (approve-fine-as-company (fine-id uint))
  (let
    (
      (fine (unwrap! (map-get? fines { fine-id: fine-id }) err-fine-not-found))
      (company-addr (unwrap! (var-get company-principal) err-not-authorized))
    )
    (asserts! (is-eq tx-sender company-addr) err-not-authorized)
    (asserts! (is-eq (get company fine) company-addr) err-not-authorized)
    (asserts! (not (get company-approved fine)) err-already-approved)
    (asserts! (not (get paid fine)) err-fine-already-paid)

    (ok (map-set fines
      { fine-id: fine-id }
      (merge fine { company-approved: true })
    ))
  )
)

;; Pay the fine (requires both approvals and payment amount)
(define-public (pay-fine (fine-id uint))
  (let
    (
      (fine (unwrap! (map-get? fines { fine-id: fine-id }) err-fine-not-found))
      (company-addr (unwrap! (var-get company-principal) err-not-authorized))
    )
    (asserts! (is-eq tx-sender company-addr) err-not-authorized)
    (asserts! (is-eq (get company fine) company-addr) err-not-authorized)
    (asserts! (get company-approved fine) err-not-fully-approved)
    (asserts! (get regulator-approved fine) err-not-fully-approved)
    (asserts! (not (get paid fine)) err-fine-already-paid)

    ;; Transfer STX from company to regulator
    (try! (stx-transfer? (get amount fine) tx-sender (get regulator fine)))

    ;; Mark fine as paid
    (ok (map-set fines
      { fine-id: fine-id }
      (merge fine { paid: true })
    ))
  )
)

;; Regulator can revoke their approval (before payment)
(define-public (revoke-approval-as-regulator (fine-id uint))
  (let
    (
      (fine (unwrap! (map-get? fines { fine-id: fine-id }) err-fine-not-found))
      (regulator-addr (unwrap! (var-get regulator-principal) err-not-authorized))
    )
    (asserts! (is-eq tx-sender regulator-addr) err-not-authorized)
    (asserts! (is-eq (get regulator fine) regulator-addr) err-not-authorized)
    (asserts! (not (get paid fine)) err-fine-already-paid)

    (ok (map-set fines
      { fine-id: fine-id }
      (merge fine { regulator-approved: false })
    ))
  )
)

;; read only functions
;;

;; Get fine details
(define-read-only (get-fine (fine-id uint))
  (ok (map-get? fines { fine-id: fine-id }))
)

;; Get current fine nonce (total number of fines created)
(define-read-only (get-fine-nonce)
  (ok (var-get fine-nonce))
)

;; Get regulator principal
(define-read-only (get-regulator)
  (ok (var-get regulator-principal))
)

;; Get company principal
(define-read-only (get-company)
  (ok (var-get company-principal))
)

;; Check if fine is fully approved
(define-read-only (is-fine-approved (fine-id uint))
  (match (map-get? fines { fine-id: fine-id })
    fine (ok (and (get company-approved fine) (get regulator-approved fine)))
    (ok false)
  )
)

;; Check if fine is paid
(define-read-only (is-fine-paid (fine-id uint))
  (match (map-get? fines { fine-id: fine-id })
    fine (ok (get paid fine))
    (ok false)
  )
)

;; private functions
;;

