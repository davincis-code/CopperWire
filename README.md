# CopperWire 🔶

**Synthetic Assets Protocol for Industrial Metals**

CopperWire is a decentralized protocol built on the Stacks blockchain that provides synthetic exposure to traditional industrial assets, specifically copper. Users can create synthetic copper tokens (synCU) by depositing STX as collateral, enabling exposure to copper price movements without holding physical assets.

## 🌟 Features

- **Synthetic Asset Creation**: Mint synCU tokens representing synthetic copper exposure
- **Collateralized Positions**: Use STX as collateral with configurable collateral ratios
- **Price Oracle Integration**: Real-time copper price feeds from authorized oracles
- **Liquidation Protection**: Automated liquidation system to maintain protocol solvency
- **SIP-010 Compliance**: Full compatibility with Stacks fungible token standard
- **Position Management**: Open, close, and modify collateral positions dynamically

## 🔧 Technical Specifications

| Parameter | Value | Description |
|-----------|-------|-------------|
| **Token Name** | CopperWire Synthetic Copper | Full token name |
| **Token Symbol** | synCU | Trading symbol |
| **Decimals** | 6 | Token precision |
| **Min Collateral Ratio** | 150% | Minimum collateralization required |
| **Liquidation Threshold** | 120% | Ratio below which liquidation occurs |
| **Liquidation Penalty** | 10% | Penalty fee for liquidated positions |
| **Max Price Age** | 1 hour | Maximum oracle price staleness |

### Smart Contract Architecture

- **Language**: Clarity (Stacks blockchain)
- **Standard**: SIP-010 Fungible Token
- **Network**: Stacks Mainnet/Testnet compatible
- **Clarity Version**: 2
- **Epoch**: 2.5

## 🚀 Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0+
- [Node.js](https://nodejs.org/) v16+
- [Git](https://git-scm.com/)

### Setup

1. **Clone the repository**
   ```bash
   git clone https://github.com/your-org/CopperWire.git
   cd CopperWire
   ```

2. **Navigate to contract directory**
   ```bash
   cd CopperWire_contract
   ```

3. **Install dependencies**
   ```bash
   npm install
   ```

4. **Run tests**
   ```bash
   clarinet test
   ```

5. **Start local development**
   ```bash
   clarinet console
   ```

## 📖 Usage Examples

### Opening a Position

Create a collateralized position and mint synthetic copper tokens:

```clarity
;; Open position with 1000 STX collateral
(contract-call? .CopperWire open-position u1000000000) ;; 1000 STX in micro-STX
```

### Closing a Position

Burn synthetic tokens to reclaim collateral:

```clarity
;; Close position by burning 100 synCU tokens
(contract-call? .CopperWire close-position u100000000) ;; 100 synCU tokens
```

### Adding Collateral

Strengthen your position by adding more STX collateral:

```clarity
;; Add 500 STX additional collateral
(contract-call? .CopperWire add-collateral u500000000)
```

### Checking Position Health

Monitor your collateral ratio:

```clarity
;; Check current collateral ratio
(contract-call? .CopperWire calculate-collateral-ratio 'SP1EXAMPLE...)

;; Check if position is liquidatable
(contract-call? .CopperWire is-position-liquidatable 'SP1EXAMPLE...)
```

## 📋 Contract Functions Documentation

### Public Functions

#### Position Management
- `open-position(stx-amount)` - Create new collateralized position
- `close-position(synthetic-amount)` - Close position and reclaim collateral
- `add-collateral(stx-amount)` - Add additional STX collateral
- `liquidate-position(user)` - Liquidate undercollateralized positions

#### Token Operations (SIP-010)
- `transfer(amount, from, to, memo)` - Transfer synCU tokens
- `get-balance(who)` - Get token balance
- `get-total-supply()` - Get total token supply

#### Oracle Management (Admin Only)
- `add-authorized-oracle(oracle)` - Authorize price oracle
- `remove-authorized-oracle(oracle)` - Remove oracle authorization
- `update-copper-price(new-price)` - Update copper price (oracles only)

### Read-Only Functions

- `get-position(user)` - Retrieve user's position details
- `get-copper-price()` - Get current copper price and age
- `calculate-collateral-ratio(user)` - Calculate position's collateral ratio
- `is-position-liquidatable(user)` - Check liquidation eligibility
- `get-max-synthetic-amount(stx-collateral)` - Calculate max mintable tokens

### Token Information (SIP-010)
- `get-name()` - Returns "CopperWire Synthetic Copper"
- `get-symbol()` - Returns "synCU"
- `get-decimals()` - Returns 6
- `get-token-uri()` - Returns token metadata URI

## 🚀 Deployment Guide

### Testnet Deployment

1. **Configure Clarinet for testnet**
   ```bash
   clarinet deployments generate --testnet
   ```

2. **Deploy to testnet**
   ```bash
   clarinet deployments apply --testnet
   ```

### Mainnet Deployment

1. **Prepare mainnet configuration**
   ```bash
   clarinet deployments generate --mainnet
   ```

2. **Deploy to mainnet**
   ```bash
   clarinet deployments apply --mainnet
   ```

### Post-Deployment Setup

1. **Authorize price oracles**
   ```clarity
   (contract-call? .CopperWire add-authorized-oracle 'SP-ORACLE-ADDRESS)
   ```

2. **Set initial copper price**
   ```clarity
   (contract-call? .CopperWire update-copper-price u4500000) ;; Example: $4.50/oz
   ```

3. **Configure token metadata URI**
   ```clarity
   (contract-call? .CopperWire set-token-uri (some "https://metadata.copperwire.io"))
   ```

## 🔒 Security Notes

### Collateral Management
- **Minimum Collateral Ratio**: Maintain 150% collateralization to avoid liquidation
- **Price Staleness**: Oracle prices older than 1 hour are rejected
- **Liquidation Risk**: Positions below 120% collateral ratio face liquidation

### Oracle Security
- Only authorized oracles can update copper prices
- Price updates are timestamped and age-checked
- Multiple oracle support for redundancy

### Best Practices
- Monitor collateral ratios regularly
- Add collateral during volatile periods
- Understand liquidation mechanics before participating
- Keep oracle prices updated for healthy protocol operation

### Known Considerations
- Price oracle dependency for system functionality
- STX price volatility affects collateral values
- Smart contract risks inherent to DeFi protocols
- No emergency pause mechanism currently implemented

## 🧪 Testing

Run the test suite:

```bash
cd CopperWire_contract
npm test
```

Run specific tests:

```bash
clarinet test tests/CopperWire.test.ts
```

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📞 Support

For support and questions:
- Create an issue in this repository
- Join our community discussions
- Review the documentation

## ⚠️ Disclaimer

CopperWire is experimental DeFi software. Use at your own risk. This protocol involves financial risks including but not limited to:
- Smart contract vulnerabilities
- Liquidation risk
- Oracle failure risk
- Market volatility risk

Always do your own research and never invest more than you can afford to lose.

---

**Built on Stacks** | **Powered by Clarity**