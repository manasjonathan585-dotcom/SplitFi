
## Overview

SplitFi is a blockchain-based copyright splitter system that ensures fair and transparent distribution of royalties among multiple copyright holders. Built on the Stacks blockchain using Clarity smart contracts, SplitFi automates the complex process of royalty distribution, making it transparent, immutable, and trustless.

## Core Features

### Copyright Registration
- Register creative works with multiple copyright holders
- Define ownership percentages for each contributor
- Immutable record of copyright ownership on-chain

### Automated Royalty Distribution
- Automatic splitting of payments based on predefined percentages
- Real-time distribution when royalties are received
- No manual intervention required once configured

### Transparent Revenue Tracking
- Complete audit trail of all payments
- Individual earnings tracking per copyright holder
- Historical revenue data for each registered work

### Secure Withdrawal System
- Copyright holders can withdraw their earned royalties at any time
- Multi-signature support for enhanced security
- Emergency controls for dispute resolution

## Smart Contract Architecture

### Core Data Structures

1. **Copyright Registry**: Maps work IDs to copyright information
2. **Owner Splits**: Defines percentage ownership for each work
3. **Revenue Tracking**: Tracks total and individual earnings
4. **Withdrawal Records**: Maintains withdrawal history

### Key Functions

- `register-copyright`: Register a new creative work with multiple owners
- `distribute-royalty`: Process incoming royalty payments
- `withdraw-earnings`: Allow owners to claim their share
- `get-copyright-info`: Query copyright details
- `get-owner-earnings`: Check individual earnings

## Technical Specifications

- **Blockchain**: Stacks (Bitcoin Layer 2)
- **Smart Contract Language**: Clarity
- **Token Standard**: STX (Stacks native token)
- **Precision**: 6 decimal places for percentage calculations
- **Maximum Owners**: 10 per copyright registration

## Use Cases

### Music Industry
- Split streaming royalties among songwriters, producers, and performers
- Manage publishing rights distribution
- Handle collaboration revenue sharing

### Digital Art & NFTs
- Split NFT sale proceeds among artists and collaborators
- Manage ongoing royalties from secondary sales
- Handle collection-based revenue distribution

### Content Creation
- YouTube/streaming platform revenue sharing
- Book publishing royalty distribution
- Podcast advertising revenue splits

### Software Development
- Open source project revenue sharing
- App store revenue distribution
- SaaS subscription revenue splits

## Getting Started

### Prerequisites
- Node.js (v16 or higher)
- Clarinet CLI
- Stacks Wallet

### Installation

```bash
# Clone the repository
git clone https://github.com/your-org/SplitFi.git
cd SplitFi

# Install dependencies
npm install

# Run tests
clarinet test

# Deploy to devnet
clarinet deploy --devnet
```

### Basic Usage

```clarity
;; Register a copyright with 3 owners
(contract-call? .copyright-splitter register-copyright
  "song-id-123"
  "My Amazing Song"
  (list 
    {owner: 'SP1AAAAA..., percentage: u5000}  ;; 50%
    {owner: 'SP2BBBBB..., percentage: u3000}  ;; 30%
    {owner: 'SP3CCCCC..., percentage: u2000}  ;; 20%
  )
)

;; Distribute royalty payment
(contract-call? .copyright-splitter distribute-royalty
  "song-id-123"
  u100000  ;; 1 STX in microSTX
)

;; Withdraw earnings
(contract-call? .copyright-splitter withdraw-earnings "song-id-123")
```

## Security Features

- **Overflow Protection**: Safe arithmetic operations prevent overflow attacks
- **Access Controls**: Only authorized parties can perform sensitive operations
- **Validation Checks**: Comprehensive input validation and error handling
- **Emergency Stops**: Contract owner can pause operations if needed

## Testing

The project includes comprehensive tests covering:
- Copyright registration scenarios
- Royalty distribution calculations
- Withdrawal mechanics
- Error conditions and edge cases

```bash
# Run all tests
clarinet test

# Run specific test file
clarinet test tests/copyright-splitter_test.ts
```

## Deployment

### Testnet Deployment
```bash
clarinet deploy --testnet
```

### Mainnet Deployment
```bash
clarinet deploy --mainnet
```

## Contributing

We welcome contributions! Please see our [Contributing Guidelines](CONTRIBUTING.md) for details.

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Roadmap

- [ ] Multi-token support (beyond STX)
- [ ] Integration with major streaming platforms
- [ ] Mobile wallet support
- [ ] Advanced analytics dashboard
- [ ] Legal framework integration
- [ ] Cross-chain compatibility

## Support

For support and questions:
- GitHub Issues: [Create an issue](https://github.com/your-org/SplitFi/issues)
- Documentation: [docs.splitfi.com](https://docs.splitfi.com)
- Discord: [Join our community](https://discord.gg/splitfi)

---

**SplitFi** - Making fair royalty distribution accessible to all creators. 🎵💰✨