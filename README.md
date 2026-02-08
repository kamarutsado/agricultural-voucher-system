A blockchain-based voucher distribution platform that connects government agricultural programs with verified suppliers, enabling transparent and fraud-resistant input distribution to farmers.

## Overview

This smart contract system manages the lifecycle of agricultural input vouchers, from government issuance to farmer redemption at authorized supplier locations. The platform ensures that subsidized agricultural inputs (seeds, fertilizers, pesticides, tools) reach eligible farmers through verified channels.

## Core Features

### Government Administration
- Issue vouchers with specific input categories and monetary values
- Define eligibility criteria for farmer recipients
- Track voucher utilization and program effectiveness
- Revoke vouchers when necessary
- Monitor supplier compliance

### Supplier Management
- Register and verify agricultural input suppliers
- Enable/disable supplier authorization status
- Track redemption history per supplier
- Maintain supplier reputation scores

### Farmer Operations
- Receive vouchers from government programs
- View available voucher balances by input type
- Redeem vouchers at authorized suppliers
- Transfer unused vouchers to other eligible farmers
- Track voucher usage history

### Voucher Lifecycle
- Issued: Government allocates voucher to farmer
- Active: Farmer can redeem at suppliers
- Partially Used: Voucher value decremented after partial redemption
- Fully Redeemed: No remaining value
- Expired: Past validity period
- Revoked: Administratively cancelled

## Technical Implementation

### Data Structures
- **Vouchers**: Unique ID, farmer address, input category, value, expiration, status
- **Suppliers**: Verification status, location data, input categories, redemption capacity
- **Farmers**: Registration status, eligibility criteria, voucher holdings
- **Redemptions**: Transaction records linking vouchers, farmers, and suppliers

### Input Categories
- Seeds (grains, vegetables, cash crops)
- Fertilizers (organic, synthetic)
- Pesticides and herbicides
- Irrigation equipment
- Farm tools and machinery
- Livestock feed
- Soil amendments

## Security Model

- Contract owner has administrative privileges
- Only verified suppliers can process redemptions
- Farmers must be registered to receive vouchers
- Vouchers are non-transferable except to eligible farmers
- Expiration dates prevent indefinite voucher circulation
- Redemption amounts cannot exceed voucher balance

## Usage Scenarios

### Scenario 1: Seasonal Seed Distribution
Government issues 500 STX seed vouchers to 1000 registered farmers before planting season. Farmers redeem at 50 verified agricultural stores within 90 days.

### Scenario 2: Fertilizer Subsidy Program
Targeted vouchers for smallholder farmers in specific regions, redeemable only for certified organic fertilizers at approved cooperatives.

### Scenario 3: Emergency Input Relief
Rapid voucher deployment after natural disasters, allowing farmers to quickly access replacement inputs without cash transactions.

## Development Setup

```bash
# Check contract syntax
clarinet check

# Run test suite
npm test

# Deploy to devnet
clarinet integrate
```

## Contract Functions

### Administrative
- `initialize-contract`: Set up initial contract state
- `add-supplier`: Register new verified supplier
- `remove-supplier`: Revoke supplier authorization
- `issue-voucher`: Create new voucher for farmer

### Farmer Functions
- `register-farmer`: Enroll in voucher program
- `redeem-voucher`: Exchange voucher for inputs at supplier
- `check-balance`: View available voucher value
- `transfer-voucher`: Send voucher to another farmer

### Supplier Functions
- `process-redemption`: Accept voucher payment from farmer
- `update-inventory`: Report available input stock
- `view-redemption-history`: Access transaction records

### Read-Only Functions
- `get-voucher-details`: Retrieve voucher information
- `get-supplier-info`: View supplier verification status
- `get-farmer-vouchers`: List all vouchers for address
- `is-voucher-valid`: Check voucher redemption eligibility

## Configuration Files

- `Clarinet.toml`: Contract deployment configuration
- `package.json`: Node.js dependencies for testing
- `settings/Devnet.toml`: Local development network settings
- `settings/Testnet.toml`: Test network deployment parameters
- `settings/Mainnet.toml`: Production deployment configuration

## Benefits

- **Transparency**: All transactions recorded on blockchain
- **Fraud Reduction**: Vouchers cannot be duplicated or counterfeited
- **Efficiency**: Eliminates paper-based voucher systems
- **Traceability**: Complete audit trail from issuance to redemption
- **Targeting**: Precise delivery to eligible beneficiaries
- **Real-time Monitoring**: Government visibility into program performance

## Future Enhancements

- Multi-signature approval for large voucher batches
- GPS verification for supplier locations
- Integration with farmer identification systems
- Mobile app for voucher redemption QR codes
- Analytics dashboard for program administrators
- Automated voucher renewal for seasonal programs

## License

MIT License
