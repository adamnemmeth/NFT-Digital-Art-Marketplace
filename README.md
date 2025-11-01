# NFT Digital Art Marketplace

## Overview

The NFT Digital Art Marketplace is a decentralized platform built on the Stacks blockchain that enables artists to mint, list, trade, and auction digital artwork as NFTs. The platform features automated royalty distribution, ensuring creators receive fair compensation for secondary sales of their work.

## Problem Statement

Digital artists face several challenges in monetizing their work:
- Lack of guaranteed royalties on secondary sales
- High fees on centralized platforms
- Limited control over their artwork distribution
- Difficulty proving authenticity and ownership
- Complex processes for listing and selling digital art

## Solution

This blockchain-based marketplace provides:
- **NFT Minting**: Simple process for artists to tokenize their digital artwork
- **Listing & Trading**: Peer-to-peer marketplace for buying and selling NFTs
- **Auction System**: Time-based auctions with automated bidding
- **Royalty Distribution**: Automatic royalty payments to original creators on every resale
- **Authenticity Verification**: Blockchain-based proof of ownership and provenance

## Smart Contract Features

The `nft-marketplace-contract` implements:

1. **NFT Management**: Mint unique NFTs with metadata
2. **Marketplace Listings**: List NFTs for fixed-price sales
3. **Bidding System**: Place and manage bids on listed NFTs
4. **Auction Mechanism**: Time-bound auctions with highest bidder wins
5. **Sales Processing**: Secure transfer of NFTs and payment
6. **Royalty Enforcement**: Automatic royalty distribution to creators
7. **Ownership Tracking**: Complete history of ownership transfers
8. **Creator Registry**: Verified creator profiles and portfolios

## Technical Architecture

- **Blockchain**: Stacks blockchain using Clarity smart contracts
- **Language**: Clarity (Smart Contract Language)
- **Development Tool**: Clarinet
- **NFT Standard**: SIP-009 compliant
- **Testing**: Clarinet testing framework

## Getting Started

### Prerequisites

- Clarinet installed ([Installation Guide](https://docs.hiro.so/clarinet))
- Node.js and npm (for testing)
- Stacks wallet (Hiro Wallet or Xverse)

### Installation

```bash
# Clone the repository
git clone https://github.com/adamnemmeth/NFT-Digital-Art-Marketplace.git

# Navigate to project directory
cd NFT-Digital-Art-Marketplace

# Install dependencies
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Open Clarinet console
clarinet console
```

## Contract Structure

```
contracts/
  └── nft-marketplace-contract.clar  # Main marketplace contract
tests/
  └── nft-marketplace-contract_test.ts  # Contract tests
```

## Usage Examples

### Mint an NFT
```clarity
(contract-call? .nft-marketplace-contract mint-nft 
  "ipfs://QmXXXX..." 
  "Artwork Title" 
  u500) ;; 5% royalty
```

### List NFT for Sale
```clarity
(contract-call? .nft-marketplace-contract list-nft u1 u100000000)
```

### Place a Bid
```clarity
(contract-call? .nft-marketplace-contract place-bid u1 u110000000)
```

### Complete Sale
```clarity
(contract-call? .nft-marketplace-contract complete-sale u1)
```

## Features

### For Artists
- Simple NFT minting process
- Set custom royalty percentages
- Automatic royalty collection on resales
- Portfolio management
- Creator verification

### For Collectors
- Browse and discover digital art
- Secure purchasing process
- Bid on auctions
- Proven ownership and authenticity
- Transfer and resell NFTs

### For the Ecosystem
- Decentralized and censorship-resistant
- Transparent pricing and sales history
- Lower fees compared to centralized platforms
- Immutable ownership records

## Royalty System

The platform enforces creator royalties on all secondary sales:
- Royalty percentages set at minting (typically 5-10%)
- Automatic distribution on every resale
- Immutable royalty rules encoded in smart contract
- Direct payment to original creator

## Security Considerations

- Owner verification for all NFT operations
- Secure escrow for marketplace transactions
- Protection against reentrancy attacks
- Input validation on all public functions
- Safe arithmetic operations

## Roadmap

- [ ] IPFS integration for metadata storage
- [ ] Multi-edition NFT support
- [ ] Collection management
- [ ] Social features (likes, comments, follows)
- [ ] Advanced filtering and search
- [ ] Mobile app integration
- [ ] Cross-chain NFT bridging

## Contributing

Contributions are welcome! Please follow these steps:
1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Submit a pull request

## License

This project is licensed under the MIT License.

## Support

For issues, questions, or support, please open an issue on GitHub.

## Acknowledgments

Built for digital artists seeking fair compensation and collectors wanting authentic digital artwork with verified provenance.
