;; Vaultiq - Decentralized Digital Art Marketplace
;; A smart contract for creating, trading, and collecting digital artwork

;; Constants
(define-constant PLATFORM_ADMIN tx-sender)
(define-constant ERR_ACCESS_DENIED (err u100))
(define-constant ERR_ITEM_NOT_FOUND (err u101))
(define-constant ERR_DUPLICATE_ENTRY (err u102))
(define-constant ERR_INVALID_AMOUNT (err u103))
(define-constant ERR_BALANCE_TOO_LOW (err u104))
(define-constant ERR_INVALID_DIMENSIONS (err u105))
(define-constant ERR_INVALID_STYLE (err u106))

;; Data Variables
(define-data-var next-artwork-id uint u1)
(define-data-var commission-rate uint u300) ;; 3% in basis points
(define-data-var gallery-count uint u0)

;; Data Maps
(define-map digital-artworks
  { artwork-id: uint }
  {
    artist: principal,
    artwork-name: (string-ascii 100),
    artist-statement: (string-ascii 500),
    storage-hash: (string-ascii 100),
    resolution: uint,
    art-style: (string-ascii 50),
    list-price: uint,
    publicly-visible: bool,
    minted-at: uint,
    view-count: uint,
    revenue-generated: uint
  }
)

(define-map artist-profiles
  { artist: principal }
  {
    display-name: (string-ascii 50),
    artist-bio: (string-ascii 200),
    artwork-count: uint,
    lifetime-sales: uint,
    verified-artist: bool
  }
)

(define-map artwork-ownership
  { collector: principal, artwork-id: uint }
  {
    acquired-at: uint,
    acquisition-price: uint
  }
)

(define-map artwork-favorites
  { collector: principal, artwork-id: uint }
  {
    favorited-at: uint
  }
)

(define-map artwork-metrics
  { artwork-id: uint }
  {
    favorites: uint,
    views: uint,
    reviews: uint
  }
)

;; Authorization Functions
(define-private (is-platform-admin)
  (is-eq tx-sender PLATFORM_ADMIN)
)

(define-private (is-artwork-artist (artwork-id uint))
  (match (map-get? digital-artworks { artwork-id: artwork-id })
    artwork-info (is-eq tx-sender (get artist artwork-info))
    false
  )
)

;; Public Functions

;; Register artist profile
(define-public (register-artist (display-name (string-ascii 50)) (artist-bio (string-ascii 200)))
  (let ((artist tx-sender))
    (asserts! (is-none (map-get? artist-profiles { artist: artist })) ERR_DUPLICATE_ENTRY)
    (ok (map-set artist-profiles
      { artist: artist }
      {
        display-name: display-name,
        artist-bio: artist-bio,
        artwork-count: u0,
        lifetime-sales: u0,
        verified-artist: false
      }
    ))
  )
)

;; Modify artist profile
(define-public (modify-artist-profile (display-name (string-ascii 50)) (artist-bio (string-ascii 200)))
  (let ((artist tx-sender))
    (match (map-get? artist-profiles { artist: artist })
      existing-profile (ok (map-set artist-profiles
        { artist: artist }
        (merge existing-profile { display-name: display-name, artist-bio: artist-bio })
      ))
      ERR_ITEM_NOT_FOUND
    )
  )
)

;; Mint digital artwork
(define-public (mint-artwork 
  (artwork-name (string-ascii 100))
  (artist-statement (string-ascii 500))
  (storage-hash (string-ascii 100))
  (resolution uint)
  (art-style (string-ascii 50))
  (list-price uint)
  (publicly-visible bool)
)
  (let 
    (
      (artwork-id (var-get next-artwork-id))
      (artist tx-sender)
    )
    (asserts! (> resolution u0) ERR_INVALID_DIMENSIONS)
    (asserts! (>= list-price u0) ERR_INVALID_AMOUNT)
    
    ;; Create artwork entry
    (map-set digital-artworks
      { artwork-id: artwork-id }
      {
        artist: artist,
        artwork-name: artwork-name,
        artist-statement: artist-statement,
        storage-hash: storage-hash,
        resolution: resolution,
        art-style: art-style,
        list-price: list-price,
        publicly-visible: publicly-visible,
        minted-at: stacks-block-height,
        view-count: u0,
        revenue-generated: u0
      }
    )
    
    ;; Initialize metrics
    (map-set artwork-metrics
      { artwork-id: artwork-id }
      {
        favorites: u0,
        views: u0,
        reviews: u0
      }
    )
    
    ;; Update artist profile
    (match (map-get? artist-profiles { artist: artist })
      existing-profile (map-set artist-profiles
        { artist: artist }
        (merge existing-profile { artwork-count: (+ (get artwork-count existing-profile) u1) })
      )
      ;; Create profile if doesn't exist
      (map-set artist-profiles
        { artist: artist }
        {
          display-name: "",
          artist-bio: "",
          artwork-count: u1,
          lifetime-sales: u0,
          verified-artist: false
        }
      )
    )
    
    ;; Update counters
    (var-set next-artwork-id (+ artwork-id u1))
    (var-set gallery-count (+ (var-get gallery-count) u1))
    
    (ok artwork-id)
  )
)

;; Acquire artwork
(define-public (acquire-artwork (artwork-id uint))
  (match (map-get? digital-artworks { artwork-id: artwork-id })
    artwork-info
    (let
      (
        (list-price (get list-price artwork-info))
        (artist (get artist artwork-info))
        (collector tx-sender)
        (commission-amount (/ (* list-price (var-get commission-rate)) u10000))
        (artist-payment (- list-price commission-amount))
      )
      (asserts! (> list-price u0) ERR_INVALID_AMOUNT)
      (asserts! (not (is-eq collector artist)) ERR_ACCESS_DENIED)
      (asserts! (is-none (map-get? artwork-ownership { collector: collector, artwork-id: artwork-id })) ERR_DUPLICATE_ENTRY)
      
      ;; Transfer STX to artist
      (try! (stx-transfer? artist-payment collector artist))
      
      ;; Transfer commission to platform
      (try! (stx-transfer? commission-amount collector PLATFORM_ADMIN))
      
      ;; Record ownership
      (map-set artwork-ownership
        { collector: collector, artwork-id: artwork-id }
        {
          acquired-at: stacks-block-height,
          acquisition-price: list-price
        }
      )
      
      ;; Update artwork revenue
      (map-set digital-artworks
        { artwork-id: artwork-id }
        (merge artwork-info { revenue-generated: (+ (get revenue-generated artwork-info) artist-payment) })
      )
      
      ;; Update artist sales
      (match (map-get? artist-profiles { artist: artist })
        existing-profile (map-set artist-profiles
          { artist: artist }
          (merge existing-profile { lifetime-sales: (+ (get lifetime-sales existing-profile) artist-payment) })
        )
        true
      )
      
      (ok true)
    )
    ERR_ITEM_NOT_FOUND
  )
)

;; Favorite an artwork
(define-public (favorite-artwork (artwork-id uint))
  (match (map-get? digital-artworks { artwork-id: artwork-id })
    artwork-info
    (let ((collector tx-sender))
      (asserts! (is-none (map-get? artwork-favorites { collector: collector, artwork-id: artwork-id })) ERR_DUPLICATE_ENTRY)
      
      ;; Record favorite
      (map-set artwork-favorites
        { collector: collector, artwork-id: artwork-id }
        { favorited-at: stacks-block-height }
      )
      
      ;; Update metrics
      (match (map-get? artwork-metrics { artwork-id: artwork-id })
        current-metrics (map-set artwork-metrics
          { artwork-id: artwork-id }
          (merge current-metrics { favorites: (+ (get favorites current-metrics) u1) })
        )
        true
      )
      
      (ok true)
    )
    ERR_ITEM_NOT_FOUND
  )
)

;; Unfavorite an artwork
(define-public (unfavorite-artwork (artwork-id uint))
  (match (map-get? digital-artworks { artwork-id: artwork-id })
    artwork-info
    (let ((collector tx-sender))
      (asserts! (is-some (map-get? artwork-favorites { collector: collector, artwork-id: artwork-id })) ERR_ITEM_NOT_FOUND)
      
      ;; Remove favorite
      (map-delete artwork-favorites { collector: collector, artwork-id: artwork-id })
      
      ;; Update metrics
      (match (map-get? artwork-metrics { artwork-id: artwork-id })
        current-metrics (map-set artwork-metrics
          { artwork-id: artwork-id }
          (merge current-metrics { favorites: (- (get favorites current-metrics) u1) })
        )
        true
      )
      
      (ok true)
    )
    ERR_ITEM_NOT_FOUND
  )
)

;; Track artwork view
(define-public (view-artwork (artwork-id uint))
  (match (map-get? digital-artworks { artwork-id: artwork-id })
    artwork-info
    (begin
      ;; Update view count
      (map-set digital-artworks
        { artwork-id: artwork-id }
        (merge artwork-info { view-count: (+ (get view-count artwork-info) u1) })
      )
      
      ;; Update metrics
      (match (map-get? artwork-metrics { artwork-id: artwork-id })
        current-metrics (map-set artwork-metrics
          { artwork-id: artwork-id }
          (merge current-metrics { views: (+ (get views current-metrics) u1) })
        )
        true
      )
      
      (ok true)
    )
    ERR_ITEM_NOT_FOUND
  )
)

;; Admin Functions
(define-public (adjust-commission-rate (new-rate uint))
  (begin
    (asserts! (is-platform-admin) ERR_ACCESS_DENIED)
    (asserts! (<= new-rate u1000) ERR_INVALID_AMOUNT) ;; Max 10%
    (var-set commission-rate new-rate)
    (ok true)
  )
)

(define-public (certify-artist (artist principal))
  (begin
    (asserts! (is-platform-admin) ERR_ACCESS_DENIED)
    (match (map-get? artist-profiles { artist: artist })
      existing-profile (ok (map-set artist-profiles
        { artist: artist }
        (merge existing-profile { verified-artist: true })
      ))
      ERR_ITEM_NOT_FOUND
    )
  )
)

;; Read-only Functions
(define-read-only (get-artwork-details (artwork-id uint))
  (map-get? digital-artworks { artwork-id: artwork-id })
)

(define-read-only (get-artist-profile (artist principal))
  (map-get? artist-profiles { artist: artist })
)

(define-read-only (get-artwork-metrics (artwork-id uint))
  (map-get? artwork-metrics { artwork-id: artwork-id })
)

(define-read-only (owns-artwork (collector principal) (artwork-id uint))
  (is-some (map-get? artwork-ownership { collector: collector, artwork-id: artwork-id }))
)

(define-read-only (has-favorited (collector principal) (artwork-id uint))
  (is-some (map-get? artwork-favorites { collector: collector, artwork-id: artwork-id }))
)

(define-read-only (can-view-artwork (collector principal) (artwork-id uint))
  (match (map-get? digital-artworks { artwork-id: artwork-id })
    artwork-info
    (or
      (get publicly-visible artwork-info)
      (is-eq collector (get artist artwork-info))
      (is-some (map-get? artwork-ownership { collector: collector, artwork-id: artwork-id }))
    )
    false
  )
)

(define-read-only (get-commission-rate)
  (var-get commission-rate)
)

(define-read-only (get-gallery-count)
  (var-get gallery-count)
)

(define-read-only (get-next-artwork-id)
  (var-get next-artwork-id)
)