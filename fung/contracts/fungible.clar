;; ------------------------------------------------------------
;; SIP-010 Compliant Fungible Token (Enhanced + Safe)
;; ------------------------------------------------------------
;; - Safe ownership (owner captured at deploy; owner can be rotated)
;; - Pausable transfers/mint/burn
;; - Hard max-supply
;; - Clean error handling via asserts!
;; - Batch transfers using fold
;; - No prohibition on contract principals (DEX/vault compatibility)
;; ------------------------------------------------------------

(define-trait sip-010-trait
  (
    ;; SIP-010 required functions
    (get-name () (response (string-utf8 32) uint))
    (get-symbol () (response (string-utf8 10) uint))
    (get-decimals () (response uint uint))
    (get-balance (principal) (response uint uint))
    (get-total-supply () (response uint uint))
    (get-token-uri () (response (optional (string-utf8 256)) uint))
    (transfer (uint principal principal (optional (buff 34))) (response bool uint))
  )
)

;; -----------------------
;; Error constants
;; -----------------------
(define-constant ERR_OWNER_ONLY          (err u100))
(define-constant ERR_NOT_TOKEN_OWNER     (err u101))
(define-constant ERR_INSUFFICIENT_BAL    (err u102))
(define-constant ERR_INVALID_AMOUNT      (err u103))
(define-constant ERR_PAUSED              (err u104))
(define-constant ERR_MAX_SUPPLY_EXCEEDED (err u106))

;; -----------------------
;; Token constants
;; -----------------------
(define-constant TOKEN_NAME    u"SecureToken")
(define-constant TOKEN_SYMBOL  u"STK")
(define-constant TOKEN_DECIMALS u6)
(define-constant TOKEN_URI     u"https://example.com/token-metadata.json")

;; 1,000,000.000000 total (6 decimals) = 1_000_000 * 10^6 = 1_000_000_000_000
(define-constant MAX_SUPPLY u1000000000000)

;; -----------------------
;; Storage
;; -----------------------
(define-data-var contract-owner principal tx-sender)
(define-data-var token-paused bool false)
(define-data-var total-supply uint u0)

(define-map token-balances principal uint)

;; -----------------------
;; Internal helpers
;; -----------------------
(define-private (is-owner)
  (is-eq tx-sender (var-get contract-owner))
)

(define-private (is-paused?)
  (var-get token-paused)
)

(define-private (balance-of (who principal))
  (default-to u0 (map-get? token-balances who))
)

;; -----------------------
;; SIP-010 required views
;; -----------------------
(define-read-only (get-name)
  (ok TOKEN_NAME)
)

(define-read-only (get-symbol)
  (ok TOKEN_SYMBOL)
)

(define-read-only (get-decimals)
  (ok TOKEN_DECIMALS)
)

(define-read-only (get-balance (who principal))
  (ok (balance-of who))
)

(define-read-only (get-total-supply)
  (ok (var-get total-supply))
)

(define-read-only (get-token-uri)
  (ok (some TOKEN_URI))
)

;; -----------------------
;; Core transfer
;; SIP-010 signature matches imported trait:
;; (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
;; -----------------------
(define-public (transfer (amount uint) (from principal) (to principal) (memo (optional (buff 34))))
  (begin
    (asserts! (not (is-paused?)) ERR_PAUSED)
    (asserts! (> amount u0)        ERR_INVALID_AMOUNT)
    (asserts! (is-eq tx-sender from) ERR_NOT_TOKEN_OWNER)
    (asserts! (not (is-eq from to)) ERR_INVALID_AMOUNT)

    (let (
          (from-bal (balance-of from))
          (to-bal   (balance-of to))
         )
      (asserts! (>= from-bal amount) ERR_INSUFFICIENT_BAL)

      (map-set token-balances from (- from-bal amount))
      (map-set token-balances to   (+ to-bal   amount))

      (print {event: "transfer", from: from, to: to, amount: amount, memo: memo})
      (ok true)
    )
  )
)

;; -----------------------
;; Mint & Burn (admin/owner)
;; -----------------------
(define-public (mint (amount uint) (to principal))
  (begin
    (asserts! (is-owner)        ERR_OWNER_ONLY)
    (asserts! (not (is-paused?)) ERR_PAUSED)
    (asserts! (> amount u0)      ERR_INVALID_AMOUNT)

    (let (
          (curr-supply (var-get total-supply))
          (new-supply  (+ curr-supply amount))
          (to-bal      (balance-of to))
         )
      (asserts! (<= new-supply MAX_SUPPLY) ERR_MAX_SUPPLY_EXCEEDED)

      (var-set total-supply new-supply)
      (map-set token-balances to (+ to-bal amount))

      (print {event: "mint", to: to, amount: amount})
      (ok true)
    )
  )
)

(define-public (burn (amount uint) (from principal))
  (begin
    ;; Owner can burn from any account; otherwise only self-burn
    (asserts! (or (is-owner) (is-eq tx-sender from)) ERR_NOT_TOKEN_OWNER)
    (asserts! (not (is-paused?)) ERR_PAUSED)
    (asserts! (> amount u0)      ERR_INVALID_AMOUNT)

    (let (
          (from-bal    (balance-of from))
          (curr-supply (var-get total-supply))
         )
      (asserts! (>= from-bal amount) ERR_INSUFFICIENT_BAL)

      (var-set total-supply (- curr-supply amount))
      (map-set token-balances from (- from-bal amount))

      (print {event: "burn", from: from, amount: amount})
      (ok true)
    )
  )
)

;; -----------------------
;; Admin (pause / unpause / owner rotation)
;; -----------------------
(define-public (pause)
  (begin
    (asserts! (is-owner) ERR_OWNER_ONLY)
    (var-set token-paused true)
    (print {event: "pause"})
    (ok true)
  )
)

(define-public (unpause)
  (begin
    (asserts! (is-owner) ERR_OWNER_ONLY)
    (var-set token-paused false)
    (print {event: "unpause"})
    (ok true)
  )
)

(define-public (set-owner (new-owner principal))
  (begin
    (asserts! (is-owner) ERR_OWNER_ONLY)
    (var-set contract-owner new-owner)
    (print {event: "set-owner", newOwner: new-owner})
    (ok true)
  )
)

;; -----------------------
;; Batch operations
;; -----------------------
(define-public (batch-transfer (items (list 50 {to: principal, amount: uint})))
  (begin
    (asserts! (not (is-paused?)) ERR_PAUSED)
    (asserts! (> (len items) u0) ERR_INVALID_AMOUNT)
    (fold batch-helper items (ok true))
  )
)

(define-private (batch-helper (entry {to: principal, amount: uint}) (acc (response bool uint)))
  (match acc
    ok-val
      (transfer (get amount entry) tx-sender (get to entry) none)
    err-code
      (err err-code)
  )
)

;; -----------------------
;; Convenience views
;; -----------------------
(define-read-only (get-max-supply)
  (ok MAX_SUPPLY)
)

(define-read-only (is-contract-paused)
  (ok (is-paused?))
)

(define-read-only (get-contract-owner)
  (ok (var-get contract-owner))
)
