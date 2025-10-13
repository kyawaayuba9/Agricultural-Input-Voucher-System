# 🌾 Agricultural Input Voucher System

A blockchain-based smart contract system for distributing and redeeming agricultural input vouchers (seeds, fertilizer, etc.) through NGOs with full traceability and tamper resistance.

## ✨ Features

- 🏢 **NGO Registration**: Authorized NGOs can be registered by the contract owner
- 💰 **Fund Management**: Add funds to NGO balances for voucher creation
- 🎫 **Voucher Creation**: NGOs can create vouchers with specific types, amounts, and validity periods
- 📦 **Distribution System**: Assign vouchers to specific beneficiaries
- ✅ **Secure Redemption**: Beneficiaries can redeem valid vouchers
- 📊 **Full Traceability**: Complete audit trail of all voucher activities
- ⏰ **Expiration Handling**: Vouchers automatically expire after validity period
- 🔒 **Tamper Resistance**: Blockchain immutability ensures voucher integrity

## 🚀 Usage Instructions

### 1️⃣ Deploy the Contract

```bash
clarinet deploy --testnet
```

### 2️⃣ Register an NGO

Only the contract owner can register NGOs:

```clarity
(contract-call? .Agricultural-Input-Voucher-System register-ngo)
```

### 3️⃣ Add Funds to NGO

The contract owner adds funds to an NGO's balance:

```clarity
(contract-call? .Agricultural-Input-Voucher-System add-ngo-funds 'SP1NGO-PRINCIPAL u1000000)
```

### 4️⃣ Create a Voucher

NGOs create vouchers specifying type, amount, and validity:

```clarity
(contract-call? .Agricultural-Input-Voucher-System create-voucher "seeds" u500000 u144)
```
*Creates a seed voucher worth 500,000 microSTX valid for 144 blocks (~24 hours)*

### 5️⃣ Distribute Voucher to Beneficiary

NGOs assign vouchers to specific beneficiaries:

```clarity
(contract-call? .Agricultural-Input-Voucher-System distribute-voucher u1 'SP1BENEFICIARY-PRINCIPAL)
```

### 6️⃣ Redeem Voucher

Beneficiaries redeem their vouchers:

```clarity
(contract-call? .Agricultural-Input-Voucher-System redeem-voucher u1)
```

## 🔍 Query Functions

### Check Voucher Details
```clarity
(contract-call? .Agricultural-Input-Voucher-System get-voucher u1)
```

### Check NGO Registration Status
```clarity
(contract-call? .Agricultural-Input-Voucher-System is-ngo-registered 'SP1NGO-PRINCIPAL)
```

### Check NGO Balance
```clarity
(contract-call? .Agricultural-Input-Voucher-System get-ngo-balance 'SP1NGO-PRINCIPAL)
```

### Check Voucher Validity
```clarity
(contract-call? .Agricultural-Input-Voucher-System is-voucher-valid u1)
```

### Get Voucher Status
```clarity
(contract-call? .Agricultural-Input-Voucher-System get-voucher-status u1)
```
*Returns: "created", "distributed", "redeemed", "expired", or "not-found"*

### Get Redemption History
```clarity
(contract-call? .Agricultural-Input-Voucher-System get-redemption-history 'SP1BENEFICIARY-PRINCIPAL u1)
```

## 📋 Contract Structure

### Data Maps
- **registered-ngos**: Track authorized NGO principals
- **ngo-balances**: Store fund balances for each NGO
- **vouchers**: Store voucher details with full metadata
- **redemption-history**: Track all redemption activities

### Voucher States
1. **Created** 🆕 - Voucher exists but not assigned
2. **Distributed** 📤 - Assigned to a beneficiary
3. **Redeemed** ✅ - Successfully redeemed by beneficiary
4. **Expired** ⏰ - Past validity period

## 🛡️ Security Features

- **Authorization Controls**: Only registered NGOs can create vouchers
- **Balance Verification**: NGOs must have sufficient funds
- **Expiration Enforcement**: Vouchers cannot be redeemed after expiry
- **Double-Spending Prevention**: Vouchers can only be redeemed once
- **Beneficiary Validation**: Only assigned beneficiaries can redeem

## 🧪 Testing

Run the test suite:

```bash
clarinet test
```

## 📦 Error Codes

- **u100**: Not authorized
- **u101**: Voucher not found
- **u102**: Voucher expired
- **u103**: Voucher already redeemed
- **u104**: Insufficient balance
- **u105**: NGO not registered
- **u106**: Already registered
- **u107**: Invalid amount

## 🌍 Impact

This system enables:
- **Targeted Aid Distribution** 🎯 - Precise delivery to intended beneficiaries
- **Transparent Operations** 👁️ - Full visibility into fund usage
- **Fraud Prevention** 🛡️ - Tamper-resistant blockchain records
- **Efficient Tracking** 📈 - Real-time monitoring of aid distribution
- **Accountability** 📋 - Complete audit trail for all stakeholders

---

*Built with ❤️ for agricultural communities worldwide* 🌾
