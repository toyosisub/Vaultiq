# Vaultiq - Decentralized Digital Art Marketplace

A Clarity smart contract for the Stacks blockchain that enables artists to mint, showcase, and sell digital artwork while collectors can discover, purchase, and curate their collections in a fully decentralized environment.

## Overview

Vaultiq provides a complete marketplace infrastructure for digital art, featuring artist profiles, artwork minting, trading capabilities, engagement metrics, and platform administration. The contract handles commission distribution, ownership tracking, and social features like favorites and view counts.

## Features

### For Artists
- **Artist Profiles**: Create and manage artist profiles with display names and bios
- **Artwork Minting**: Mint digital artworks with rich metadata including name, description, storage hash, resolution, and style
- **Revenue Tracking**: Automatic tracking of revenue generated per artwork and lifetime sales
- **Verification System**: Platform admin can verify trusted artists
- **Visibility Control**: Choose whether artworks are publicly visible or private

### For Collectors
- **Artwork Acquisition**: Purchase artworks with automatic STX transfers and commission handling
- **Collection Management**: Track owned artworks with acquisition history
- **Social Features**: Favorite artworks and track engagement
- **View Permissions**: Access control based on ownership and visibility settings

### Platform Features
- **Automated Commissions**: Platform commission (default 3%) automatically deducted and distributed
- **Engagement Metrics**: Track views, favorites, and reviews for each artwork
- **Gallery Statistics**: Overall platform statistics and artwork counts
- **Admin Controls**: Adjustable commission rates and artist verification

## Technical Details

### Constants

```clarity
PLATFORM_ADMIN: tx-sender (contract deployer)
ERR_ACCESS_DENIED: u100
ERR_ITEM_NOT_FOUND: u101
ERR_DUPLICATE_ENTRY: u102
ERR_INVALID_AMOUNT: u103
ERR_BALANCE_TOO_LOW: u104
ERR_INVALID_DIMENSIONS: u105
ERR_INVALID_STYLE: u106
```

### Data Structures

#### Digital Artworks
Stores comprehensive artwork information including artist, metadata, pricing, visibility, and engagement metrics.

#### Artist Profiles
Maintains artist identity with display name, bio, artwork count, lifetime sales, and verification status.

#### Artwork Ownership
Records collector ownership with acquisition timestamp and purchase price.

#### Artwork Favorites
Tracks user favorites with timestamp data.

#### Artwork Metrics
Aggregates engagement data including favorites, views, and reviews.

## Public Functions

### Artist Functions

#### `register-artist`
```clarity
(register-artist (display-name (string-ascii 50)) (artist-bio (string-ascii 200)))
```
Creates a new artist profile. Can only be called once per principal.

**Parameters:**
- `display-name`: Artist's display name (max 50 characters)
- `artist-bio`: Artist biography (max 200 characters)

**Returns:** `(ok true)` or error

**Errors:**
- `ERR_DUPLICATE_ENTRY`: Profile already exists

---

#### `modify-artist-profile`
```clarity
(modify-artist-profile (display-name (string-ascii 50)) (artist-bio (string-ascii 200)))
```
Updates an existing artist profile.

**Parameters:**
- `display-name`: New display name
- `artist-bio`: New biography

**Returns:** `(ok true)` or error

**Errors:**
- `ERR_ITEM_NOT_FOUND`: Profile doesn't exist

---

#### `mint-artwork`
```clarity
(mint-artwork 
  (artwork-name (string-ascii 100))
  (artist-statement (string-ascii 500))
  (storage-hash (string-ascii 100))
  (resolution uint)
  (art-style (string-ascii 50))
  (list-price uint)
  (publicly-visible bool))
```
Mints a new digital artwork NFT.

**Parameters:**
- `artwork-name`: Title of the artwork (max 100 characters)
- `artist-statement`: Description or artist statement (max 500 characters)
- `storage-hash`: IPFS or storage identifier (max 100 characters)
- `resolution`: Artwork resolution/dimensions (must be > 0)
- `art-style`: Art style category (max 50 characters)
- `list-price`: Price in microSTX (≥ 0)
- `publicly-visible`: Whether artwork is visible to all users

**Returns:** `(ok artwork-id)` with the new artwork ID

**Errors:**
- `ERR_INVALID_DIMENSIONS`: Resolution must be greater than 0
- `ERR_INVALID_AMOUNT`: Invalid price

---

### Collector Functions

#### `acquire-artwork`
```clarity
(acquire-artwork (artwork-id uint))
```
Purchases an artwork, transferring STX to the artist (minus commission) and platform.

**Parameters:**
- `artwork-id`: ID of the artwork to purchase

**Returns:** `(ok true)` or error

**Errors:**
- `ERR_ITEM_NOT_FOUND`: Artwork doesn't exist
- `ERR_INVALID_AMOUNT`: Price must be greater than 0
- `ERR_ACCESS_DENIED`: Cannot buy your own artwork
- `ERR_DUPLICATE_ENTRY`: Already own this artwork

**Process:**
1. Calculates commission (default 3%)
2. Transfers artist payment to artist
3. Transfers commission to platform admin
4. Records ownership with timestamp and price
5. Updates artwork revenue and artist lifetime sales

---

#### `favorite-artwork`
```clarity
(favorite-artwork (artwork-id uint))
```
Adds an artwork to user's favorites.

**Parameters:**
- `artwork-id`: ID of the artwork to favorite

**Returns:** `(ok true)` or error

**Errors:**
- `ERR_ITEM_NOT_FOUND`: Artwork doesn't exist
- `ERR_DUPLICATE_ENTRY`: Already favorited

---

#### `unfavorite-artwork`
```clarity
(unfavorite-artwork (artwork-id uint))
```
Removes an artwork from favorites.

**Parameters:**
- `artwork-id`: ID of the artwork to unfavorite

**Returns:** `(ok true)` or error

**Errors:**
- `ERR_ITEM_NOT_FOUND`: Artwork not found or not favorited

---

#### `view-artwork`
```clarity
(view-artwork (artwork-id uint))
```
Increments view counter for an artwork.

**Parameters:**
- `artwork-id`: ID of the artwork being viewed

**Returns:** `(ok true)` or error

**Errors:**
- `ERR_ITEM_NOT_FOUND`: Artwork doesn't exist

---

### Admin Functions

#### `adjust-commission-rate`
```clarity
(adjust-commission-rate (new-rate uint))
```
Updates the platform commission rate (admin only).

**Parameters:**
- `new-rate`: New rate in basis points (max 1000 = 10%)

**Returns:** `(ok true)` or error

**Errors:**
- `ERR_ACCESS_DENIED`: Caller is not platform admin
- `ERR_INVALID_AMOUNT`: Rate exceeds 10%

---

#### `certify-artist`
```clarity
(certify-artist (artist principal))
```
Verifies an artist profile (admin only).

**Parameters:**
- `artist`: Principal of the artist to verify

**Returns:** `(ok true)` or error

**Errors:**
- `ERR_ACCESS_DENIED`: Caller is not platform admin
- `ERR_ITEM_NOT_FOUND`: Artist profile doesn't exist

---

## Read-Only Functions

### `get-artwork-details`
```clarity
(get-artwork-details (artwork-id uint))
```
Returns complete artwork information.

**Returns:** Optional artwork record with all fields

---

### `get-artist-profile`
```clarity
(get-artist-profile (artist principal))
```
Returns artist profile information.

**Returns:** Optional artist profile record

---

### `get-artwork-metrics`
```clarity
(get-artwork-metrics (artwork-id uint))
```
Returns engagement metrics for an artwork.

**Returns:** Optional metrics record with favorites, views, and reviews

---

### `owns-artwork`
```clarity
(owns-artwork (collector principal) (artwork-id uint))
```
Checks if a collector owns a specific artwork.

**Returns:** `true` if owned, `false` otherwise

---

### `has-favorited`
```clarity
(has-favorited (collector principal) (artwork-id uint))
```
Checks if a collector has favorited an artwork.

**Returns:** `true` if favorited, `false` otherwise

---

### `can-view-artwork`
```clarity
(can-view-artwork (collector principal) (artwork-id uint))
```
Determines if a user can view an artwork based on visibility settings and ownership.

**Returns:** `true` if viewable, `false` otherwise

**View Permissions:**
- Artwork is publicly visible, OR
- User is the artist, OR
- User owns the artwork

---

### `get-commission-rate`
```clarity
(get-commission-rate)
```
Returns current platform commission rate in basis points.

**Returns:** `uint` (e.g., 300 = 3%)

---

### `get-gallery-count`
```clarity
(get-gallery-count)
```
Returns total number of artworks minted.

**Returns:** `uint`

---

### `get-next-artwork-id`
```clarity
(get-next-artwork-id)
```
Returns the ID that will be assigned to the next minted artwork.

**Returns:** `uint`

---

## Usage Examples

### Example 1: Artist Registration and Minting

```clarity
;; Register as an artist
(contract-call? .artvault register-artist "CryptoArtist" "Digital artist specializing in abstract compositions")

;; Mint an artwork
(contract-call? .artvault mint-artwork 
  "Eternal Sunset" 
  "A meditation on impermanence through vibrant color gradients"
  "QmX7K9v2MnPqhG8fLwNcBx4D3YtZ5aEbCdFg"
  u3840  ;; 4K resolution
  "Abstract"
  u1000000  ;; 1 STX
  true)  ;; publicly visible
```

### Example 2: Collector Interaction

```clarity
;; View artwork details
(contract-call? .artvault get-artwork-details u1)

;; Favorite an artwork
(contract-call? .artvault favorite-artwork u1)

;; Track a view
(contract-call? .artvault view-artwork u1)

;; Purchase artwork
(contract-call? .artvault acquire-artwork u1)

;; Check ownership
(contract-call? .artvault owns-artwork tx-sender u1)
```

### Example 3: Admin Operations

```clarity
;; Adjust commission to 2.5%
(contract-call? .artvault adjust-commission-rate u250)

;; Verify an artist
(contract-call? .artvault certify-artist 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Commission Structure

The platform uses a basis point system for commissions:
- Default rate: 300 basis points (3%)
- Maximum rate: 1000 basis points (10%)
- Calculation: `commission = (price × rate) ÷ 10000`

Example: For a 1 STX (1,000,000 microSTX) artwork with 3% commission:
- Commission: 30,000 microSTX (0.03 STX)
- Artist receives: 970,000 microSTX (0.97 STX)

## Security Considerations

1. **No Double Purchases**: Users cannot acquire the same artwork twice
2. **No Self-Purchase**: Artists cannot buy their own artworks
3. **Admin Controls**: Only contract deployer can adjust rates and verify artists
4. **Atomic Transactions**: All transfers happen atomically or fail completely
5. **Access Control**: Private artworks only viewable by artist and owners

## Development & Deployment

### Prerequisites
- Clarity CLI or Clarinet for testing
- Stacks wallet for deployment
- STX tokens for gas fees

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy
```

## Future Enhancements

Potential features for future versions:
- Royalty system for secondary sales
- Auction functionality
- Limited edition collections
- Artist collaborations
- Review and rating system
- Price history tracking
- Offer/bidding system
- Gallery curation tools