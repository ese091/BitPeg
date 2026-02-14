# BitPeg - Bitcoin-Backed Stablecoin Protocol

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Stacks](https://img.shields.io/badge/Built%20on-Stacks-5546FF)](https://www.stacks.co/)

BitPeg is a decentralized stablecoin protocol built on Stacks that allows users to mint USD-pegged stablecoins by depositing STX as collateral. The protocol maintains stability through over-collateralization and a liquidation mechanism.

##  Features

- **Over-Collateralized Stablecoin**: Mint stablecoins with a minimum 150% collateralization ratio
- **STX Collateral**: Use STX tokens as collateral to mint BitPeg stablecoins
- **Liquidation Protection**: Automatic liquidation mechanism when vaults fall below 130% collateral ratio
- **Transparent Pricing**: On-chain price oracles for real-time collateral valuation
- **Stability Fees**: Sustainable protocol with built-in stability fees
- **Full Control**: Users maintain complete control over their vaults

##  Architecture

### Core Components

1. **Vault System**: Users create vaults by depositing STX collateral
2. **Minting/Burning**: Mint stablecoins against collateral, burn to reduce debt
3. **Liquidation Engine**: Liquidate undercollateralized vaults with a 10% penalty
4. **Price Oracle**: BTC/USD price feed (upgradeable to Chainlink or other oracles)

### Key Parameters

- **Minimum Collateralization Ratio**: 150%
- **Liquidation Threshold**: 130%
- **Liquidation Penalty**: 10%
- **Stability Fee**: 2% annual (200 basis points)

##  Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- [Node.js](https://nodejs.org/) v14 or higher
- Basic understanding of Clarity smart contracts

### Installation
```bash
# Clone the repository
git clone https://github.com/ese091/BitPeg.git
cd bitpeg

# Install Clarinet (if not already installed)
curl -L https://github.com/hirosystems/clarinet/releases/latest/download/clarinet-linux-x64.tar.gz | tar xz
sudo mv clarinet /usr/local/bin/

# Initialize Clarinet project
clarinet integrate
```

### Project Structure
```
bitpeg/
├── contracts/
│   └── bitpeg.clar          # Main stablecoin contract
├── tests/
│   └── bitpeg_test.ts       # Contract tests
├── settings/
│   └── Devnet.toml          # Devnet configuration
├── Clarinet.toml            # Clarinet configuration
└── README.md
```

##  Usage

### 1. Deposit Collateral

Open a vault by depositing STX collateral:
```clarity
(contract-call? .bitpeg deposit-collateral u1000000) ;; Deposit 1 STX (in microSTX)
```

### 2. Mint Stablecoins

Mint stablecoins against your collateral:
```clarity
(contract-call? .bitpeg mint-stablecoin u100) ;; Mint 100 BitPeg stablecoins
```

### 3. Check Vault Status

View your vault's collateralization ratio:
```clarity
(contract-call? .bitpeg get-collateral-ratio tx-sender)
(contract-call? .bitpeg is-vault-safe tx-sender)
```

### 4. Burn Stablecoins

Reduce debt by burning stablecoins:
```clarity
(contract-call? .bitpeg burn-stablecoin u50) ;; Burn 50 stablecoins
```

### 5. Withdraw Collateral

Withdraw excess collateral (if vault remains safe):
```clarity
(contract-call? .bitpeg withdraw-collateral u500000) ;; Withdraw 0.5 STX
```

### 6. Liquidate Underwater Vaults

Anyone can liquidate undercollateralized vaults:
```clarity
(contract-call? .bitpeg liquidate 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u100)
```

##  Security Considerations

### Current Limitations

1. **Price Oracle**: Currently uses a simple admin-controlled price feed. In production, integrate with:
   - Redstone Oracle
   - Chainlink (when available on Stacks)
   - Multiple oracle sources for redundancy

2. **Liquidation Bots**: Requires external liquidation bots to monitor and liquidate unsafe vaults

3. **Collateral Types**: Currently only supports STX. Future versions could support:
   - Wrapped BTC (xBTC, aBTC)
   - Multiple collateral types
   - LP tokens

### Best Practices

- Never mint stablecoins at exactly 150% collateral - maintain a safety buffer
- Monitor your vault's collateralization ratio regularly
- Set up alerts for price movements
- Understand liquidation risks before using the protocol

##  Roadmap

### Phase 1: Core Protocol (Current)
- [ ] Basic vault system
- [ ] Minting and burning
- [ ] Liquidation mechanism
- [ ] Comprehensive test suite
- [ ] Security audit

### Phase 2: Enhanced Features
- [ ] Multiple collateral types (xBTC, aBTC)
- [ ] Decentralized oracle integration
- [ ] Governance token
- [ ] Frontend interface

### Phase 3: Advanced Functionality
- [ ] Flash loans
- [ ] Automated liquidation bots
- [ ] Yield farming integration
- [ ] Cross-chain bridges

##  Contract Functions

### User Functions

| Function | Description | Parameters |
|----------|-------------|------------|
| `deposit-collateral` | Deposit STX as collateral | `amount: uint` |
| `mint-stablecoin` | Mint stablecoins against collateral | `amount: uint` |
| `burn-stablecoin` | Burn stablecoins to reduce debt | `amount: uint` |
| `withdraw-collateral` | Withdraw excess collateral | `amount: uint` |
| `liquidate` | Liquidate underwater vault | `vault-owner: principal, debt-to-cover: uint` |
| `transfer` | Transfer stablecoins | `amount: uint, recipient: principal` |

### Read-Only Functions

| Function | Description | Returns |
|----------|-------------|---------|
| `get-vault` | Get vault details | Vault data |
| `get-balance` | Get stablecoin balance | `uint` |
| `get-collateral-ratio` | Get vault's collateral ratio | `uint` |
| `is-vault-safe` | Check if vault is above min ratio | `bool` |
| `is-vault-liquidatable` | Check if vault can be liquidated | `bool` |
| `get-btc-price` | Get current BTC price | `uint` |
| `get-total-supply` | Get total stablecoin supply | `uint` |

### Admin Functions

| Function | Description | Access |
|----------|-------------|--------|
| `update-btc-price` | Update BTC/USD price | Owner only |
| `update-stability-fee` | Update annual stability fee | Owner only |