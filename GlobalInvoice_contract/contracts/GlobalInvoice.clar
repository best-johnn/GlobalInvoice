;; title: GlobalInvoice
;; version: 1.0.0
;; summary: A cross-border invoicing protocol with multi-currency support, exchange rate oracles, and tax compliance
;; description: This contract enables businesses to create, manage, and pay invoices across borders with automatic currency conversion and tax calculation

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVOICE-NOT-FOUND (err u101))
(define-constant ERR-INVOICE-ALREADY-PAID (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-INVALID-CURRENCY (err u104))
(define-constant ERR-EXCHANGE-RATE-NOT-SET (err u105))
(define-constant ERR-INVOICE-EXPIRED (err u106))
(define-constant ERR-ALREADY-EXISTS (err u107))
(define-constant ERR-INVALID-TAX-RATE (err u108))

;; Currency codes (represented as string-ascii)
(define-constant CURRENCY-USD "USD")
(define-constant CURRENCY-EUR "EUR")
(define-constant CURRENCY-GBP "GBP")
(define-constant CURRENCY-JPY "JPY")
(define-constant CURRENCY-STX "STX")

;; Data Variables
(define-data-var invoice-counter uint u0)
(define-data-var oracle-enabled bool true)

;; Data Maps

;; Exchange rates (base currency STX, rates stored as micro-units, e.g., 1 USD = 1000000 micro-USD per STX)
(define-map exchange-rates
    (string-ascii 10)
    {
        rate: uint,
        last-updated: uint,
        oracle: principal
    }
)

;; Tax rates per jurisdiction (stored as percentage * 100, e.g., 20% = 2000)
(define-map tax-rates
    (string-ascii 10)
    {
        rate: uint,
        jurisdiction-name: (string-ascii 50)
    }
)

;; Invoice structure
(define-map invoices
    uint
    {
        issuer: principal,
        recipient: principal,
        amount: uint,
        currency: (string-ascii 10),
        tax-jurisdiction: (string-ascii 10),
        tax-amount: uint,
        total-amount: uint,
        description: (string-ascii 256),
        issue-date: uint,
        due-date: uint,
        paid: bool,
        payment-date: (optional uint),
        payment-currency: (optional (string-ascii 10)),
        payment-amount: (optional uint)
    }
)

;; Oracle authorization map
(define-map authorized-oracles principal bool)

;; User invoice tracking
(define-map user-issued-invoices principal (list 100 uint))
(define-map user-received-invoices principal (list 100 uint))

;; Read-only functions

;; Get invoice details
(define-read-only (get-invoice (invoice-id uint))
    (map-get? invoices invoice-id)
)

;; Get exchange rate for a currency
(define-read-only (get-exchange-rate (currency (string-ascii 10)))
    (map-get? exchange-rates currency)
)

;; Get tax rate for a jurisdiction
(define-read-only (get-tax-rate (jurisdiction (string-ascii 10)))
    (map-get? tax-rates jurisdiction)
)

;; Check if oracle is authorized
(define-read-only (is-authorized-oracle (oracle principal))
    (default-to false (map-get? authorized-oracles oracle))
)

;; Get total invoices count
(define-read-only (get-invoice-counter)
    (ok (var-get invoice-counter))
)

;; Get invoices issued by a user
(define-read-only (get-user-issued-invoices (user principal))
    (default-to (list) (map-get? user-issued-invoices user))
)

;; Get invoices received by a user
(define-read-only (get-user-received-invoices (user principal))
    (default-to (list) (map-get? user-received-invoices user))
)

;; Calculate total amount including tax
(define-read-only (calculate-total-with-tax (amount uint) (tax-jurisdiction (string-ascii 10)))
    (let
        (
            (tax-info (map-get? tax-rates tax-jurisdiction))
        )
        (match tax-info
            tax-data
                (let
                    (
                        (tax-amount (/ (* amount (get rate tax-data)) u10000))
                        (total (+ amount tax-amount))
                    )
                    (ok {
                        tax-amount: tax-amount,
                        total-amount: total
                    })
                )
            (ok {
                tax-amount: u0,
                total-amount: amount
            })
        )
    )
)

;; Convert amount from one currency to STX
(define-read-only (convert-to-stx (amount uint) (from-currency (string-ascii 10)))
    (let
        (
            (rate-info (map-get? exchange-rates from-currency))
        )
        (match rate-info
            rate-data
                (ok (/ (* amount u1000000) (get rate rate-data)))
            ERR-EXCHANGE-RATE-NOT-SET
        )
    )
)

;; Public functions

;; Initialize default exchange rates (only contract owner)
(define-public (initialize-exchange-rates)
    (let
        (
            (current-height stacks-block-height)
        )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-set exchange-rates CURRENCY-USD { rate: u2000000, last-updated: current-height, oracle: CONTRACT-OWNER })
        (map-set exchange-rates CURRENCY-EUR { rate: u2200000, last-updated: current-height, oracle: CONTRACT-OWNER })
        (map-set exchange-rates CURRENCY-GBP { rate: u2500000, last-updated: current-height, oracle: CONTRACT-OWNER })
        (map-set exchange-rates CURRENCY-JPY { rate: u15000, last-updated: current-height, oracle: CONTRACT-OWNER })
        (map-set exchange-rates CURRENCY-STX { rate: u1000000, last-updated: current-height, oracle: CONTRACT-OWNER })
        (ok true)
    )
)

;; Add or update exchange rate (authorized oracles only)
(define-public (set-exchange-rate (currency (string-ascii 10)) (rate uint))
    (let
        (
            (current-height stacks-block-height)
        )
        (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-authorized-oracle tx-sender)) ERR-NOT-AUTHORIZED)
        (asserts! (> rate u0) ERR-INVALID-AMOUNT)
        (ok (map-set exchange-rates currency {
            rate: rate,
            last-updated: current-height,
            oracle: tx-sender
        }))
    )
)

;; Authorize an oracle (contract owner only)
(define-public (authorize-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-set authorized-oracles oracle true))
    )
)

;; Revoke oracle authorization (contract owner only)
(define-public (revoke-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-set authorized-oracles oracle false))
    )
)

;; Set tax rate for a jurisdiction (contract owner only)
(define-public (set-tax-rate (jurisdiction (string-ascii 10)) (rate uint) (jurisdiction-name (string-ascii 50)))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (<= rate u10000) ERR-INVALID-TAX-RATE) ;; Max 100% tax rate
        (ok (map-set tax-rates jurisdiction {
            rate: rate,
            jurisdiction-name: jurisdiction-name
        }))
    )
)

;; Create an invoice
(define-public (create-invoice
    (recipient principal)
    (amount uint)
    (currency (string-ascii 10))
    (tax-jurisdiction (string-ascii 10))
    (description (string-ascii 256))
    (due-date uint)
)
    (let
        (
            (current-height stacks-block-height)
            (invoice-id (+ (var-get invoice-counter) u1))
            (tax-calc (unwrap! (calculate-total-with-tax amount tax-jurisdiction) ERR-INVALID-TAX-RATE))
            (issuer-invoices (default-to (list) (map-get? user-issued-invoices tx-sender)))
            (recipient-invoices (default-to (list) (map-get? user-received-invoices recipient)))
        )
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (> due-date current-height) ERR-INVOICE-EXPIRED)

        ;; Create the invoice
        (map-set invoices invoice-id {
            issuer: tx-sender,
            recipient: recipient,
            amount: amount,
            currency: currency,
            tax-jurisdiction: tax-jurisdiction,
            tax-amount: (get tax-amount tax-calc),
            total-amount: (get total-amount tax-calc),
            description: description,
            issue-date: current-height,
            due-date: due-date,
            paid: false,
            payment-date: none,
            payment-currency: none,
            payment-amount: none
        })

        ;; Update user invoice lists
        (map-set user-issued-invoices tx-sender (unwrap-panic (as-max-len? (append issuer-invoices invoice-id) u100)))
        (map-set user-received-invoices recipient (unwrap-panic (as-max-len? (append recipient-invoices invoice-id) u100)))

        ;; Increment counter
        (var-set invoice-counter invoice-id)

        (ok invoice-id)
    )
)

;; Pay an invoice in the specified currency
(define-public (pay-invoice (invoice-id uint) (payment-currency (string-ascii 10)))
    (let
        (
            (current-height stacks-block-height)
            (invoice (unwrap! (map-get? invoices invoice-id) ERR-INVOICE-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender (get recipient invoice)) ERR-NOT-AUTHORIZED)
        (asserts! (not (get paid invoice)) ERR-INVOICE-ALREADY-PAID)
        (asserts! (<= current-height (get due-date invoice)) ERR-INVOICE-EXPIRED)

        ;; Update invoice as paid
        (map-set invoices invoice-id (merge invoice {
            paid: true,
            payment-date: (some current-height),
            payment-currency: (some payment-currency),
            payment-amount: (some (get total-amount invoice))
        }))

        (ok true)
    )
)

;; Mark invoice as paid (for external payments tracking)
(define-public (mark-invoice-paid
    (invoice-id uint)
    (payment-currency (string-ascii 10))
    (payment-amount uint)
)
    (let
        (
            (current-height stacks-block-height)
            (invoice (unwrap! (map-get? invoices invoice-id) ERR-INVOICE-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender (get issuer invoice)) ERR-NOT-AUTHORIZED)
        (asserts! (not (get paid invoice)) ERR-INVOICE-ALREADY-PAID)

        ;; Update invoice as paid
        (map-set invoices invoice-id (merge invoice {
            paid: true,
            payment-date: (some current-height),
            payment-currency: (some payment-currency),
            payment-amount: (some payment-amount)
        }))

        (ok true)
    )
)

;; Cancel an unpaid invoice (issuer only)
(define-public (cancel-invoice (invoice-id uint))
    (let
        (
            (current-height stacks-block-height)
            (invoice (unwrap! (map-get? invoices invoice-id) ERR-INVOICE-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender (get issuer invoice)) ERR-NOT-AUTHORIZED)
        (asserts! (not (get paid invoice)) ERR-INVOICE-ALREADY-PAID)

        ;; Mark as paid with zero amount to effectively cancel
        (map-set invoices invoice-id (merge invoice {
            paid: true,
            payment-date: (some current-height),
            payment-currency: (some "CANCELLED"),
            payment-amount: (some u0)
        }))

        (ok true)
    )
)

;; Private functions

;; Validate currency code (helper function for future use)
(define-private (is-valid-currency (currency (string-ascii 10)))
    (or
        (is-eq currency CURRENCY-USD)
        (or (is-eq currency CURRENCY-EUR)
            (or (is-eq currency CURRENCY-GBP)
                (or (is-eq currency CURRENCY-JPY)
                    (is-eq currency CURRENCY-STX)
                )
            )
        )
    )
)
