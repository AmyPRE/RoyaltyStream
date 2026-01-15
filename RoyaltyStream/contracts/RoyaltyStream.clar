;; RoyaltyStream - Automated NFT Royalty Distribution Protocol
;; A smart contract for transparent royalty tracking and automatic payment splits

;; Constants
(define-constant contract-deployer tx-sender)
(define-constant err-deployer-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-percentage (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-invalid-split (err u105))
(define-constant err-insufficient-balance (err u106))

;; Data Variables
(define-data-var service-fee uint u250) ;; 2.5% service fee (in basis points)

;; Data Maps
;; Store artist profiles
(define-map artists
    principal
    {
        total-revenue: uint,
        sale-count: uint,
        is-active: bool
    }
)

;; Store royalty settings per NFT collection
(define-map collection-royalties
    principal ;; NFT contract address
    {
        artist: principal,
        royalty-rate: uint, ;; in basis points (e.g., 1000 = 10%)
        cumulative-volume: uint,
        cumulative-royalties: uint
    }
)

;; Store split settings for collaborative works
(define-map revenue-splits
    {collection: principal, split-index: uint}
    {
        payees: (list 10 principal),
        shares: (list 10 uint), ;; in basis points
        is-active: bool
    }
)

;; Counter for split configurations
(define-map split-indexes principal uint)

;; Transaction history tracking
(define-map transaction-records
    {collection: principal, transaction-index: uint}
    {
        seller: principal,
        purchaser: principal,
        sale-price: uint,
        royalty-amount: uint,
        block-height: uint
    }
)

(define-map transaction-indexes principal uint)

;; Read-only functions

(define-read-only (get-artist-profile (artist principal))
    (map-get? artists artist)
)

(define-read-only (get-collection-royalty-settings (collection principal))
    (map-get? collection-royalties collection)
)

(define-read-only (get-revenue-split-config (collection principal) (split-index uint))
    (map-get? revenue-splits {collection: collection, split-index: split-index})
)

(define-read-only (get-service-fee)
    (ok (var-get service-fee))
)

(define-read-only (compute-royalty-amount (sale-price uint) (royalty-rate uint))
    (ok (/ (* sale-price royalty-rate) u10000))
)

(define-read-only (get-transaction-record (collection principal) (transaction-index uint))
    (map-get? transaction-records {collection: collection, transaction-index: transaction-index})
)

(define-read-only (get-transaction-count (collection principal))
    (ok (default-to u0 (map-get? transaction-indexes collection)))
)

;; Public functions

;; Register as an artist
(define-public (register-as-artist)
    (let ((existing-artist (map-get? artists tx-sender)))
        (if (is-some existing-artist)
            err-already-exists
            (begin
                (map-set artists tx-sender {
                    total-revenue: u0,
                    sale-count: u0,
                    is-active: true
                })
                (ok true)
            )
        )
    )
)

;; Configure royalties for an NFT collection
(define-public (configure-collection-royalty (collection principal) (royalty-rate uint))
    (begin
        (asserts! (> royalty-rate u0) err-invalid-percentage)
        (asserts! (<= royalty-rate u5000) err-invalid-percentage) ;; Max 50%
        
        (map-set collection-royalties collection {
            artist: tx-sender,
            royalty-rate: royalty-rate,
            cumulative-volume: u0,
            cumulative-royalties: u0
        })
        (ok true)
    )
)

;; Update royalty rate (only by collection artist)
(define-public (update-collection-royalty-rate (collection principal) (new-rate uint))
    (let (
        (settings (unwrap! (map-get? collection-royalties collection) err-not-found))
    )
        (asserts! (is-eq tx-sender (get artist settings)) err-unauthorized)
        (asserts! (> new-rate u0) err-invalid-percentage)
        (asserts! (<= new-rate u5000) err-invalid-percentage)
        
        (map-set collection-royalties collection
            (merge settings { royalty-rate: new-rate })
        )
        (ok true)
    )
)

;; Create a revenue split configuration
(define-public (create-revenue-split (collection principal) (payees (list 10 principal)) (shares (list 10 uint)))
    (let (
        (split-index (default-to u0 (map-get? split-indexes collection)))
        (total-shares (fold + shares u0))
    )
        (asserts! (is-eq total-shares u10000) err-invalid-split) ;; Must total 100%
        (asserts! (is-eq (len payees) (len shares)) err-invalid-split)
        (asserts! (> (len payees) u0) err-invalid-split)
        
        (map-set revenue-splits 
            {collection: collection, split-index: split-index}
            {
                payees: payees,
                shares: shares,
                is-active: true
            }
        )
        (map-set split-indexes collection (+ split-index u1))
        (ok split-index)
    )
)

;; Process a transaction and distribute royalties
(define-public (process-transaction (collection principal) (sale-price uint) (purchaser principal))
    (let (
        (royalty-settings (unwrap! (map-get? collection-royalties collection) err-not-found))
        (royalty-payment (/ (* sale-price (get royalty-rate royalty-settings)) u10000))
        (service-payment (/ (* sale-price (var-get service-fee)) u10000))
        (transaction-index (default-to u0 (map-get? transaction-indexes collection)))
        (current-height stacks-block-height)
    )
        ;; Validate sale price is greater than zero
        (asserts! (> sale-price u0) err-invalid-percentage)
        
        ;; Transfer royalty to artist
        (try! (stx-transfer? royalty-payment tx-sender (get artist royalty-settings)))
        
        ;; Transfer service fee
        (try! (stx-transfer? service-payment tx-sender contract-deployer))
        
        ;; Update collection royalty statistics
        (map-set collection-royalties collection
            (merge royalty-settings {
                cumulative-volume: (+ (get cumulative-volume royalty-settings) sale-price),
                cumulative-royalties: (+ (get cumulative-royalties royalty-settings) royalty-payment)
            })
        )
        
        ;; Update artist profile
        (match (map-get? artists (get artist royalty-settings))
            artist-data (map-set artists (get artist royalty-settings)
                (merge artist-data {
                    total-revenue: (+ (get total-revenue artist-data) royalty-payment),
                    sale-count: (+ (get sale-count artist-data) u1)
                })
            )
            false
        )
        
        ;; Record transaction
        (map-set transaction-records
            {collection: collection, transaction-index: transaction-index}
            {
                seller: tx-sender,
                purchaser: purchaser,
                sale-price: sale-price,
                royalty-amount: royalty-payment,
                block-height: current-height
            }
        )
        (map-set transaction-indexes collection (+ transaction-index u1))
        
        (ok royalty-payment)
    )
)

;; Process a transaction with revenue split
(define-public (process-split-transaction (collection principal) (split-index uint) (sale-price uint) (purchaser principal))
    (let (
        (split-settings (unwrap! (map-get? revenue-splits {collection: collection, split-index: split-index}) err-not-found))
        (service-payment (/ (* sale-price (var-get service-fee)) u10000))
        (transaction-index (default-to u0 (map-get? transaction-indexes collection)))
        (current-height stacks-block-height)
        (payees (get payees split-settings))
        (shares (get shares split-settings))
    )
        ;; Validate split is active
        (asserts! (get is-active split-settings) err-unauthorized)
        (asserts! (> sale-price u0) err-invalid-percentage)
        
        ;; Transfer service fee
        (try! (stx-transfer? service-payment tx-sender contract-deployer))
        
        ;; Distribute to split payees
        (try! (execute-split-distribution tx-sender payees shares sale-price))
        
        ;; Record transaction
        (map-set transaction-records
            {collection: collection, transaction-index: transaction-index}
            {
                seller: tx-sender,
                purchaser: purchaser,
                sale-price: sale-price,
                royalty-amount: (- sale-price service-payment),
                block-height: current-height
            }
        )
        (map-set transaction-indexes collection (+ transaction-index u1))
        
        (ok true)
    )
)

;; Helper function to distribute split payments
(define-private (execute-split-distribution (sender principal) (payees (list 10 principal)) (shares (list 10 uint)) (total-amount uint))
    (let (
        (payment-data (map create-payment-data payees shares))
    )
        (fold execute-payment payment-data (ok sender))
    )
)

;; Helper to create payment data tuple
(define-private (create-payment-data (payee principal) (share uint))
    { payee: payee, share: share }
)

;; Helper to execute individual payment
(define-private (execute-payment (payment-info { payee: principal, share: uint }) (sender-response (response principal uint)))
    (match sender-response
        sender (let (
            (payment-amount (/ (* u1000000 (get share payment-info)) u10000))
        )
            (match (stx-transfer? payment-amount sender (get payee payment-info))
                success (ok sender)
                error (err error)
            )
        )
        error (err error)
    )
)

;; Admin function to update service fee
(define-public (update-service-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-deployer) err-deployer-only)
        (asserts! (<= new-fee u1000) err-invalid-percentage) ;; Max 10%
        (var-set service-fee new-fee)
        (ok true)
    )
)

;; Deactivate a split configuration
(define-public (deactivate-revenue-split (collection principal) (split-index uint))
    (let (
        (split-settings (unwrap! (map-get? revenue-splits {collection: collection, split-index: split-index}) err-not-found))
    )
        (map-set revenue-splits
            {collection: collection, split-index: split-index}
            (merge split-settings { is-active: false })
        )
        (ok true)
    )
)

;; Initialize contract
(begin
    (map-set artists contract-deployer {
        total-revenue: u0,
        sale-count: u0,
        is-active: true
    })
)