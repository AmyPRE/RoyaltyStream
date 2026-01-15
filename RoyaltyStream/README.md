# RoyaltyStream 💎

**Automated NFT Royalty Distribution Protocol on Stacks**

RoyaltyStream is a decentralized smart contract protocol that enables NFT artists to automatically track, manage, and receive royalties from secondary sales. Built with Clarity on the Stacks blockchain, it provides transparent, trustless royalty distribution with comprehensive on-chain analytics.

## Features

### 🎯 Core Functionality
- **Automated Royalty Distribution** - Configure royalty rates (up to 50%) for your NFT collections
- **Artist Profiles** - Track total revenue, sales volume, and performance metrics on-chain
- **Revenue Split Management** - Multi-party revenue sharing for collaborative artworks
- **Transaction History** - Complete immutable record of all sales and royalty distributions
- **Service Fee Control** - Transparent, adjustable service fees (default 2.5%)

### 📊 Analytics & Insights
- Real-time revenue tracking per artist
- Cumulative sales volume per collection
- Historical transaction records with block heights
- Split payment verification and transparency

### 🔒 Security Features
- Artist-controlled royalty configurations
- Percentage validation (prevents invalid splits and over-allocations)
- On-chain verification of all transactions
- Immutable payment history

## Smart Contract Overview

### Key Functions

#### For Artists
```clarity
;; Register as an artist
(register-as-artist)

;; Configure royalty rate for your NFT collection
(configure-collection-royalty (collection principal) (royalty-rate uint))

;; Create revenue split for collaborative works
(create-revenue-split (collection principal) (payees (list 10 principal)) (shares (list 10 uint)))
```

#### For Marketplaces
```clarity
;; Process transaction and distribute royalties automatically
(process-transaction (collection principal) (sale-price uint) (purchaser principal))

;; Process transaction with revenue split
(process-split-transaction (collection principal) (split-index uint) (sale-price uint) (purchaser principal))
```

#### Read-Only Functions
```clarity
;; Get artist profile and statistics
(get-artist-profile (artist principal))

;; Get collection royalty settings
(get-collection-royalty-settings (collection principal))

;; Get revenue split configuration
(get-revenue-split-config (collection principal) (split-index uint))

;; Calculate royalty amount
(compute-royalty-amount (sale-price uint) (royalty-rate uint))
```

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Stacks Wallet](https://www.hiro.so/wallet) - For testnet/mainnet interactions
- Node.js 16+ (optional, for frontend development)

### Installation

1. **Clone the repository**
```bash
git clone https://github.com/AmyPRE/royaltystream.git
cd royaltystream
```

2. **Install Clarinet**
```bash
# macOS
brew install clarinet

# Linux/WSL
curl -L https://github.com/hirosystems/clarinet/releases/download/v1.7.0/clarinet-linux-x64.tar.gz -o clarinet.tar.gz
tar -xzf clarinet.tar.gz
```

3. **Initialize the project**
```bash
clarinet integrate
```

### Testing

Run the test suite:
```bash
clarinet test
```

Check contract syntax:
```bash
clarinet check
```

### Deployment

#### Testnet
```bash
clarinet deployment generate --testnet
clarinet deployment apply --testnet
```

#### Mainnet
```bash
clarinet deployment generate --mainnet
clarinet deployment apply --mainnet
```

## Usage Examples

### Example 1: Basic Royalty Setup

```clarity
;; Artist registers on the platform
(contract-call? .royaltystream register-as-artist)

;; Configure 10% royalty for NFT collection
(contract-call? .royaltystream configure-collection-royalty 
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM.my-nft-collection 
    u1000) ;; 1000 basis points = 10%
```

### Example 2: Revenue Split Configuration

```clarity
;; Create a 3-way split: 50% / 30% / 20%
(contract-call? .royaltystream create-revenue-split 
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM.collab-artwork
    (list 'ST1... 'ST2... 'ST3...)
    (list u5000 u3000 u2000))
```

### Example 3: Processing a Sale

```clarity
;; Marketplace processes sale and distributes royalties
(contract-call? .royaltystream process-transaction 
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM.my-nft-collection
    u1000000 ;; Sale price in microSTX (1 STX)
    'ST2...) ;; Purchaser address
```

### Example 4: Processing with Revenue Split

```clarity
;; Process sale with collaborative revenue split
(contract-call? .royaltystream process-split-transaction 
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM.collab-artwork
    u0 ;; Split index
    u5000000 ;; Sale price (5 STX)
    'ST2...) ;; Purchaser address
```

## Data Structures

### Artist Profile
```clarity
{
    total-revenue: uint,    ;; Total royalties earned (microSTX)
    sale-count: uint,       ;; Number of secondary sales
    is-active: bool         ;; Account status
}
```

### Collection Royalty Settings
```clarity
{
    artist: principal,              ;; Artist's address
    royalty-rate: uint,             ;; In basis points (10000 = 100%)
    cumulative-volume: uint,        ;; Total sales volume
    cumulative-royalties: uint      ;; Total royalties distributed
}
```

### Revenue Split Configuration
```clarity
{
    payees: (list 10 principal),    ;; Up to 10 recipients
    shares: (list 10 uint),         ;; Corresponding shares in basis points
    is-active: bool                 ;; Split status
}
```

### Transaction Record
```clarity
{
    seller: principal,          ;; Seller's address
    purchaser: principal,       ;; Buyer's address
    sale-price: uint,          ;; Transaction amount
    royalty-amount: uint,      ;; Royalty paid
    block-height: uint         ;; Block height of transaction
}
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-deployer-only` | Action requires contract deployer |
| u101 | `err-not-found` | Resource not found |
| u102 | `err-unauthorized` | Unauthorized access |
| u103 | `err-invalid-percentage` | Invalid percentage value |
| u104 | `err-already-exists` | Resource already exists |
| u105 | `err-invalid-split` | Invalid split configuration |
| u106 | `err-insufficient-balance` | Insufficient balance for operation |

## Architecture

RoyaltyStream uses a modular architecture with clear separation of concerns:

- **Artist Management**: Registration and profile tracking
- **Royalty Configuration**: Per-collection royalty settings
- **Split Management**: Multi-party revenue distribution
- **Transaction Processing**: Automated payment distribution
- **History Tracking**: Immutable transaction records

## Roadmap

- [ ] Support for SIP-009 and SIP-010 token standards
- [ ] Advanced analytics dashboard
- [ ] Dispute resolution mechanism
- [ ] Cross-chain royalty tracking
- [ ] Batch payment processing for gas optimization
- [ ] Time-based royalty decay models
- [ ] Integration with major Stacks NFT marketplaces
- [ ] Governance token for protocol upgrades

## Contributing

We welcome contributions from the community!

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request