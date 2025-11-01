;; NFT Digital Art Marketplace Smart Contract
;; Handles NFT minting, listing, bidding, sales, and automated royalty payments

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-not-owner (err u102))
(define-constant err-already-listed (err u103))
(define-constant err-not-listed (err u104))
(define-constant err-insufficient-payment (err u105))
(define-constant err-invalid-royalty (err u106))
(define-constant err-auction-ended (err u107))
(define-constant err-auction-active (err u108))
(define-constant err-low-bid (err u109))
(define-constant err-transfer-failed (err u110))
(define-constant err-invalid-params (err u111))
(define-constant max-royalty-percentage u2000) ;; 20% max

;; Data Variables
(define-data-var nft-id-counter uint u0)
(define-data-var listing-id-counter uint u0)
(define-data-var auction-id-counter uint u0)
(define-data-var platform-fee-percentage uint u250) ;; 2.5%
(define-data-var total-volume uint u0)

;; Data Maps

;; NFT Registry
(define-map nfts
  uint ;; NFT ID
  {
    creator: principal,
    owner: principal,
    metadata-uri: (string-ascii 256),
    name: (string-ascii 100),
    royalty-percentage: uint,
    minted-at: uint,
    last-price: uint
  }
)

;; Marketplace Listings
(define-map listings
  uint ;; Listing ID
  {
    nft-id: uint,
    seller: principal,
    price: uint,
    listed-at: uint,
    is-active: bool
  }
)

(define-map nft-to-listing uint uint)

;; Auctions
(define-map auctions
  uint ;; Auction ID
  {
    nft-id: uint,
    seller: principal,
    starting-price: uint,
    current-bid: uint,
    highest-bidder: (optional principal),
    start-block: uint,
    end-block: uint,
    is-active: bool
  }
)

(define-map nft-to-auction uint uint)

;; Bids tracking
(define-map bids
  { auction-id: uint, bidder: principal }
  {
    amount: uint,
    timestamp: uint
  }
)

;; Creator profiles
(define-map creators
  principal
  {
    total-minted: uint,
    total-earned: uint,
    verified: bool
  }
)

;; Sales history
(define-map sales-history
  uint ;; Sale ID (using nft-id for simplicity)
  {
    nft-id: uint,
    seller: principal,
    buyer: principal,
    price: uint,
    timestamp: uint
  }
)

;; Read-Only Functions

(define-read-only (get-nft (nft-id uint))
  (ok (map-get? nfts nft-id))
)

(define-read-only (get-listing (listing-id uint))
  (ok (map-get? listings listing-id))
)

(define-read-only (get-auction (auction-id uint))
  (ok (map-get? auctions auction-id))
)

(define-read-only (get-creator-info (creator principal))
  (ok (map-get? creators creator))
)

(define-read-only (get-nft-listing (nft-id uint))
  (ok (map-get? nft-to-listing nft-id))
)

(define-read-only (get-nft-auction (nft-id uint))
  (ok (map-get? nft-to-auction nft-id))
)

(define-read-only (get-platform-fee)
  (ok (var-get platform-fee-percentage))
)

(define-read-only (get-total-volume)
  (ok (var-get total-volume))
)

(define-read-only (get-nft-count)
  (ok (var-get nft-id-counter))
)

(define-read-only (get-bid (auction-id uint) (bidder principal))
  (ok (map-get? bids { auction-id: auction-id, bidder: bidder }))
)

;; Public Functions

;; Mint NFT
(define-public (mint-nft (metadata-uri (string-ascii 256)) (name (string-ascii 100)) (royalty-percentage uint))
  (let
    (
      (nft-id (+ (var-get nft-id-counter) u1))
      (creator-data (default-to 
        { total-minted: u0, total-earned: u0, verified: false }
        (map-get? creators tx-sender)
      ))
    )
    (asserts! (<= royalty-percentage max-royalty-percentage) err-invalid-royalty)
    (asserts! (> (len metadata-uri) u0) err-invalid-params)
    (asserts! (> (len name) u0) err-invalid-params)
    
    ;; Create NFT
    (map-set nfts nft-id {
      creator: tx-sender,
      owner: tx-sender,
      metadata-uri: metadata-uri,
      name: name,
      royalty-percentage: royalty-percentage,
      minted-at: burn-block-height,
      last-price: u0
    })
    
    ;; Update creator stats
    (map-set creators tx-sender
      (merge creator-data {
        total-minted: (+ (get total-minted creator-data) u1)
      })
    )
    
    (var-set nft-id-counter nft-id)
    (ok nft-id)
  )
)

;; List NFT for Sale
(define-public (list-nft (nft-id uint) (price uint))
  (let
    (
      (nft-data (unwrap! (map-get? nfts nft-id) err-not-found))
      (listing-id (+ (var-get listing-id-counter) u1))
    )
    (asserts! (is-eq (get owner nft-data) tx-sender) err-not-owner)
    (asserts! (is-none (map-get? nft-to-listing nft-id)) err-already-listed)
    (asserts! (> price u0) err-invalid-params)
    
    ;; Create listing
    (map-set listings listing-id {
      nft-id: nft-id,
      seller: tx-sender,
      price: price,
      listed-at: burn-block-height,
      is-active: true
    })
    
    (map-set nft-to-listing nft-id listing-id)
    (var-set listing-id-counter listing-id)
    (ok listing-id)
  )
)

;; Cancel Listing
(define-public (cancel-listing (listing-id uint))
  (let
    (
      (listing-data (unwrap! (map-get? listings listing-id) err-not-found))
      (nft-id (get nft-id listing-data))
    )
    (asserts! (is-eq (get seller listing-data) tx-sender) err-not-owner)
    (asserts! (get is-active listing-data) err-not-listed)
    
    ;; Deactivate listing
    (map-set listings listing-id
      (merge listing-data { is-active: false })
    )
    
    (map-delete nft-to-listing nft-id)
    (ok true)
  )
)

;; Buy NFT from Listing
(define-public (buy-nft (listing-id uint))
  (let
    (
      (listing-data (unwrap! (map-get? listings listing-id) err-not-found))
      (nft-id (get nft-id listing-data))
      (nft-data (unwrap! (map-get? nfts nft-id) err-not-found))
      (price (get price listing-data))
      (platform-fee (/ (* price (var-get platform-fee-percentage)) u10000))
      (royalty-amount (/ (* price (get royalty-percentage nft-data)) u10000))
      (seller-amount (- (- price platform-fee) royalty-amount))
      (creator-data (default-to 
        { total-minted: u0, total-earned: u0, verified: false }
        (map-get? creators (get creator nft-data))
      ))
    )
    (asserts! (get is-active listing-data) err-not-listed)
    (asserts! (not (is-eq tx-sender (get seller listing-data))) err-invalid-params)
    
    ;; Transfer payment to seller
    (try! (stx-transfer? seller-amount tx-sender (get seller listing-data)))
    
    ;; Transfer royalty to creator
    (if (> royalty-amount u0)
      (try! (stx-transfer? royalty-amount tx-sender (get creator nft-data)))
      true
    )
    
    ;; Transfer platform fee to contract owner
    (try! (stx-transfer? platform-fee tx-sender contract-owner))
    
    ;; Update NFT owner
    (map-set nfts nft-id
      (merge nft-data {
        owner: tx-sender,
        last-price: price
      })
    )
    
    ;; Update creator earnings
    (map-set creators (get creator nft-data)
      (merge creator-data {
        total-earned: (+ (get total-earned creator-data) royalty-amount)
      })
    )
    
    ;; Deactivate listing
    (map-set listings listing-id
      (merge listing-data { is-active: false })
    )
    
    ;; Record sale
    (map-set sales-history nft-id {
      nft-id: nft-id,
      seller: (get seller listing-data),
      buyer: tx-sender,
      price: price,
      timestamp: burn-block-height
    })
    
    (map-delete nft-to-listing nft-id)
    (var-set total-volume (+ (var-get total-volume) price))
    (ok true)
  )
)

;; Create Auction
(define-public (create-auction (nft-id uint) (starting-price uint) (duration uint))
  (let
    (
      (nft-data (unwrap! (map-get? nfts nft-id) err-not-found))
      (auction-id (+ (var-get auction-id-counter) u1))
    )
    (asserts! (is-eq (get owner nft-data) tx-sender) err-not-owner)
    (asserts! (is-none (map-get? nft-to-auction nft-id)) err-already-listed)
    (asserts! (> starting-price u0) err-invalid-params)
    (asserts! (> duration u0) err-invalid-params)
    
    ;; Create auction
    (map-set auctions auction-id {
      nft-id: nft-id,
      seller: tx-sender,
      starting-price: starting-price,
      current-bid: starting-price,
      highest-bidder: none,
      start-block: burn-block-height,
      end-block: (+ burn-block-height duration),
      is-active: true
    })
    
    (map-set nft-to-auction nft-id auction-id)
    (var-set auction-id-counter auction-id)
    (ok auction-id)
  )
)

;; Place Bid
(define-public (place-bid (auction-id uint) (bid-amount uint))
  (let
    (
      (auction-data (unwrap! (map-get? auctions auction-id) err-not-found))
    )
    (asserts! (get is-active auction-data) err-not-listed)
    (asserts! (<= burn-block-height (get end-block auction-data)) err-auction-ended)
    (asserts! (> bid-amount (get current-bid auction-data)) err-low-bid)
    (asserts! (not (is-eq tx-sender (get seller auction-data))) err-invalid-params)
    
    ;; Return funds to previous highest bidder if exists
    (match (get highest-bidder auction-data)
      prev-bidder (try! (stx-transfer? (get current-bid auction-data) (as-contract tx-sender) prev-bidder))
      true
    )
    
    ;; Lock new bid in contract
    (try! (stx-transfer? bid-amount tx-sender (as-contract tx-sender)))
    
    ;; Update auction
    (map-set auctions auction-id
      (merge auction-data {
        current-bid: bid-amount,
        highest-bidder: (some tx-sender)
      })
    )
    
    ;; Record bid
    (map-set bids { auction-id: auction-id, bidder: tx-sender } {
      amount: bid-amount,
      timestamp: burn-block-height
    })
    
    (ok true)
  )
)

;; Complete Auction
(define-public (complete-auction (auction-id uint))
  (let
    (
      (auction-data (unwrap! (map-get? auctions auction-id) err-not-found))
      (nft-id (get nft-id auction-data))
      (nft-data (unwrap! (map-get? nfts nft-id) err-not-found))
      (final-price (get current-bid auction-data))
      (platform-fee (/ (* final-price (var-get platform-fee-percentage)) u10000))
      (royalty-amount (/ (* final-price (get royalty-percentage nft-data)) u10000))
      (seller-amount (- (- final-price platform-fee) royalty-amount))
      (creator-data (default-to 
        { total-minted: u0, total-earned: u0, verified: false }
        (map-get? creators (get creator nft-data))
      ))
    )
    (asserts! (get is-active auction-data) err-not-listed)
    (asserts! (> burn-block-height (get end-block auction-data)) err-auction-active)
    
    ;; Check if there's a winner
    (match (get highest-bidder auction-data)
      winner
      (begin
        ;; Transfer payment from contract to seller
        (try! (as-contract (stx-transfer? seller-amount tx-sender (get seller auction-data))))
        
        ;; Transfer royalty to creator
        (if (> royalty-amount u0)
          (try! (as-contract (stx-transfer? royalty-amount tx-sender (get creator nft-data))))
          true
        )
        
        ;; Transfer platform fee to contract owner
        (try! (as-contract (stx-transfer? platform-fee tx-sender contract-owner)))
        
        ;; Update NFT owner
        (map-set nfts nft-id
          (merge nft-data {
            owner: winner,
            last-price: final-price
          })
        )
        
        ;; Update creator earnings
        (map-set creators (get creator nft-data)
          (merge creator-data {
            total-earned: (+ (get total-earned creator-data) royalty-amount)
          })
        )
        
        ;; Record sale
        (map-set sales-history nft-id {
          nft-id: nft-id,
          seller: (get seller auction-data),
          buyer: winner,
          price: final-price,
          timestamp: burn-block-height
        })
        
        (var-set total-volume (+ (var-get total-volume) final-price))
      )
      ;; No bids - return NFT to seller
      true
    )
    
    ;; Deactivate auction
    (map-set auctions auction-id
      (merge auction-data { is-active: false })
    )
    
    (map-delete nft-to-auction nft-id)
    (ok true)
  )
)

;; Transfer NFT
(define-public (transfer-nft (nft-id uint) (recipient principal))
  (let
    (
      (nft-data (unwrap! (map-get? nfts nft-id) err-not-found))
    )
    (asserts! (is-eq (get owner nft-data) tx-sender) err-not-owner)
    (asserts! (is-none (map-get? nft-to-listing nft-id)) err-already-listed)
    (asserts! (is-none (map-get? nft-to-auction nft-id)) err-already-listed)
    
    (map-set nfts nft-id
      (merge nft-data { owner: recipient })
    )
    
    (ok true)
  )
)

;; Admin Functions

;; Set Platform Fee
(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u1000) err-invalid-params) ;; Max 10%
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)

;; Verify Creator
(define-public (verify-creator (creator principal))
  (let
    (
      (creator-data (default-to 
        { total-minted: u0, total-earned: u0, verified: false }
        (map-get? creators creator)
      ))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set creators creator
      (merge creator-data { verified: true })
    )
    
    (ok true)
  )
)

