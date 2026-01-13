# 🔮 Token Price Oracle Interface

A decentralized price feed system for managing token prices on the Stacks blockchain

## 📋 Overview

This smart contract provides a robust Token Price Oracle Interface that enables authorized oracles to submit price feeds for various tokens. The system includes price freshness validation, oracle management, and comprehensive query capabilities.

## ✨ Features

- 🏛️ **Admin Controls**: Contract admin can manage oracles and tokens
- 🔐 **Oracle Authorization**: Only authorized oracles can update prices
- ⏰ **Price Freshness**: Configurable validity period for price data
- 📊 **Bulk Updates**: Support for updating multiple token prices at once
- 📈 **Price History**: Track oracle statistics and update history
- 🔍 **Query Functions**: Multiple ways to retrieve price data

## 🚀 Quick Start

### Deploy the Contract

```bash
clarinet deploy --mainnet
```

### Initialize the System

1. **Add Oracle**:
```clarity
(contract-call? .token-price-oracle-interface add-oracle 'SP1EXAMPLE...)
```

2. **Register Token**:
```clarity
(contract-call? .token-price-oracle-interface add-token "STX" "Stacks Token" u6)
```

3. **Update Price** (as authorized oracle):
```clarity
(contract-call? .token-price-oracle-interface update-price "STX" u1250000)
```

## 📖 Usage Guide

### 🔧 Admin Functions

**Set Admin**:
```clarity
(contract-call? .token-price-oracle-interface set-admin 'SP1NEWADMIN...)
```

**Configure Price Validity Period**:
```clarity
(contract-call? .token-price-oracle-interface set-price-validity-period u7200)
```

**Add Oracle**:
```clarity
(contract-call? .token-price-oracle-interface add-oracle 'SP1ORACLE...)
```

**Remove Oracle**:
```clarity
(contract-call? .token-price-oracle-interface remove-oracle 'SP1ORACLE...)
```

**Add Token**:
```clarity
(contract-call? .token-price-oracle-interface add-token "BTC" "Bitcoin" u8)
```

**Deactivate Token**:
```clarity
(contract-call? .token-price-oracle-interface deactivate-token "BTC")
```

### 📊 Oracle Functions

**Update Single Price**:
```clarity
(contract-call? .token-price-oracle-interface update-price "STX" u1250000)
```

**Bulk Update Prices**:
```clarity
(contract-call? .token-price-oracle-interface bulk-update-prices 
  (list 
    {symbol: "STX", price: u1250000}
    {symbol: "BTC", price: u4500000000}
  )
)
```

### 🔍 Query Functions

**Get Latest Price**:
```clarity
(contract-call? .token-price-oracle-interface get-latest-price "STX")
```

**Get Price with Timestamp**:
```clarity
(contract-call? .token-price-oracle-interface get-price-with-timestamp "STX")
```

**Check Price Freshness**:
```clarity
(contract-call? .token-price-oracle-interface is-price-fresh "STX")
```

**Get Fresh Price Only**:
```clarity
(contract-call? .token-price-oracle-interface get-fresh-price "STX")
```

**Get Multiple Prices**:
```clarity
(contract-call? .token-price-oracle-interface get-multiple-prices (list "STX" "BTC"))
```

**Get Price Feed Info**:
```clarity
(contract-call? .token-price-oracle-interface get-price-feed-info "STX")
```

**Get Oracle Statistics**:
```clarity
(contract-call? .token-price-oracle-interface get-oracle-stats 'SP1ORACLE...)
```

## 🗂️ Data Structures

### Token Price Data
```clarity
{
  price: uint,           // Price in micro-units
  timestamp: uint,       // Block timestamp
  oracle: principal      // Oracle that provided the price
}
```

### Oracle Information
```clarity
{
  is-active: bool,       // Oracle status
  added-at: uint         // When oracle was added
}
```

### Token Metadata
```clarity
{
  name: (string-ascii 50),    // Token name
  decimals: uint,             // Decimal places
  is-active: bool             // Token status
}
```

## ⚠️ Error Codes

- `u100` - ERR-UNAUTHORIZED: Caller not authorized
- `u101` - ERR-NOT-FOUND: Resource not found
- `u102` - ERR-INVALID-PRICE: Invalid price value
- `u103` - ERR-ORACLE-NOT-FOUND: Oracle doesn't exist
- `u104` - ERR-ORACLE-ALREADY-EXISTS: Oracle already registered
- `u105` - ERR-STALE-PRICE: Price data is stale
- `u106` - ERR-INVALID-SYMBOL: Invalid token symbol

## 🔐 Security Features

- ✅ **Access Control**: Only authorized oracles can update prices
- ✅ **Admin Protection**: Critical functions restricted to admin
- ✅ **Price Validation**: Ensures positive price values
- ✅ **Freshness Check**: Validates price data timestamp
- ✅ **Symbol Validation**: Prevents empty symbol strings

## 🧪 Testing

Run the test suite:
```bash
clarinet test
```

## 📝 License

This project is licensed under the MIT License.

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## 📞 Support

For questions or support, please open an issue in the repository.

---

*Built with ❤️ for the Stacks ecosystem*
