# GlobalInvoice

A cross-border invoicing protocol built on the Stacks blockchain that enables businesses to create, manage, and pay invoices across borders with multi-currency support, automated tax compliance, and exchange rate oracles.

## Overview

GlobalInvoice is a decentralized smart contract solution designed to simplify international invoicing. It provides automatic currency conversion, tax calculation based on jurisdiction, and transparent invoice management on the blockchain. The protocol supports multiple fiat currencies and STX, with oracle-based exchange rate updates for accurate pricing.

## Features

- **Multi-Currency Support**: Create and pay invoices in USD, EUR, GBP, JPY, and STX
- **Automated Tax Calculation**: Jurisdiction-based tax rates with automatic calculation
- **Exchange Rate Oracles**: Authorized oracles can update currency exchange rates
- **Invoice Lifecycle Management**: Create, pay, mark as paid, and cancel invoices
- **Cross-Border Payments**: Convert amounts between currencies using real-time exchange rates
- **User Invoice Tracking**: Track issued and received invoices per user
- **Payment Verification**: Record payment details including currency and amount
- **Expiration Handling**: Automatic validation of invoice due dates
- **Authorization Controls**: Owner-controlled tax rates and oracle management

## Technical Specifications

### Contract Details

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 3
- **Epoch**: Latest

### Supported Currencies

- USD (United States Dollar)
- EUR (Euro)
- GBP (British Pound)
- JPY (Japanese Yen)
- STX (Stacks Token)

### Data Structures

#### Invoice
```clarity
{
    issuer: principal,
    recipient: principal,
    amount: uint,
    currency: string-ascii,
    tax-jurisdiction: string-ascii,
    tax-amount: uint,
    total-amount: uint,
    description: string-ascii,
    issue-date: uint,
    due-date: uint,
    paid: bool,
    payment-date: optional uint,
    payment-currency: optional string-ascii,
    payment-amount: optional uint
}
```

#### Exchange Rate
```clarity
{
    rate: uint,
    last-updated: uint,
    oracle: principal
}
```

#### Tax Rate
```clarity
{
    rate: uint,
    jurisdiction-name: string-ascii
}
```

### Error Codes

- `u100`: ERR-NOT-AUTHORIZED - Caller lacks required permissions
- `u101`: ERR-INVOICE-NOT-FOUND - Invoice ID does not exist
- `u102`: ERR-INVOICE-ALREADY-PAID - Invoice has already been paid
- `u103`: ERR-INVALID-AMOUNT - Amount must be greater than zero
- `u104`: ERR-INVALID-CURRENCY - Currency code not supported
- `u105`: ERR-EXCHANGE-RATE-NOT-SET - Exchange rate not available
- `u106`: ERR-INVOICE-EXPIRED - Invoice due date has passed
- `u107`: ERR-ALREADY-EXISTS - Resource already exists
- `u108`: ERR-INVALID-TAX-RATE - Tax rate exceeds maximum (100%)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) v14 or higher (optional, for testing)
- [Stacks CLI](https://docs.stacks.co/docs/write-smart-contracts/cli-wallet-quickstart) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd GlobalInvoice
```

2. Navigate to the contract directory:
```bash
cd GlobalInvoice_contract
```

3. Install dependencies (if using Node.js):
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Initialize Exchange Rates

The contract owner must initialize exchange rates before creating invoices:

```clarity
(contract-call? .GlobalInvoice initialize-exchange-rates)
```

### Create an Invoice

Create a new invoice with tax calculation:

```clarity
(contract-call? .GlobalInvoice create-invoice
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; recipient
    u100000000                                      ;; amount (1000 USD in micro-units)
    "USD"                                           ;; currency
    "US-NY"                                         ;; tax jurisdiction
    "Professional services - Q1 2024"               ;; description
    u1000000                                        ;; due date (block height)
)
```

### Pay an Invoice

Recipients can mark invoices as paid:

```clarity
(contract-call? .GlobalInvoice pay-invoice
    u1        ;; invoice-id
    "USD"     ;; payment-currency
)
```

### Set Tax Rate

Owner can configure tax rates for jurisdictions:

```clarity
(contract-call? .GlobalInvoice set-tax-rate
    "US-NY"           ;; jurisdiction code
    u875              ;; rate (8.75% = 875/10000)
    "New York, USA"   ;; jurisdiction name
)
```

### Update Exchange Rate

Authorized oracles can update currency exchange rates:

```clarity
(contract-call? .GlobalInvoice set-exchange-rate
    "EUR"
    u2300000  ;; rate in micro-units per STX
)
```

### Query Invoice Details

Retrieve complete invoice information:

```clarity
(contract-call? .GlobalInvoice get-invoice u1)
```

### Get User Invoices

Retrieve all invoices issued by a user:

```clarity
(contract-call? .GlobalInvoice get-user-issued-invoices 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

Retrieve all invoices received by a user:

```clarity
(contract-call? .GlobalInvoice get-user-received-invoices 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Calculate Total with Tax

Preview total amount including tax before creating an invoice:

```clarity
(contract-call? .GlobalInvoice calculate-total-with-tax
    u100000000  ;; amount
    "US-NY"     ;; tax jurisdiction
)
```

### Convert Currency to STX

Convert an amount from a foreign currency to STX:

```clarity
(contract-call? .GlobalInvoice convert-to-stx
    u100000000  ;; amount in foreign currency
    "USD"       ;; from currency
)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions

**initialize-exchange-rates**
- **Access**: Contract owner only
- **Purpose**: Sets default exchange rates for all supported currencies
- **Returns**: `(ok true)` on success
- **Usage**: Must be called once after deployment

**authorize-oracle** `(oracle principal)`
- **Access**: Contract owner only
- **Purpose**: Grants oracle permissions to update exchange rates
- **Returns**: `(ok true)` on success

**revoke-oracle** `(oracle principal)`
- **Access**: Contract owner only
- **Purpose**: Removes oracle permissions from a principal
- **Returns**: `(ok true)` on success

**set-tax-rate** `(jurisdiction string-ascii) (rate uint) (jurisdiction-name string-ascii)`
- **Access**: Contract owner only
- **Purpose**: Configure tax rate for a jurisdiction
- **Parameters**:
  - `jurisdiction`: Jurisdiction code (e.g., "US-NY")
  - `rate`: Tax percentage * 100 (e.g., 875 = 8.75%)
  - `jurisdiction-name`: Human-readable name
- **Returns**: `(ok true)` on success
- **Constraints**: Rate cannot exceed 10000 (100%)

**set-exchange-rate** `(currency string-ascii) (rate uint)`
- **Access**: Contract owner or authorized oracles
- **Purpose**: Update exchange rate for a currency
- **Parameters**:
  - `currency`: Currency code (USD, EUR, GBP, JPY, STX)
  - `rate`: Exchange rate in micro-units per STX
- **Returns**: `(ok true)` on success

#### Invoice Management Functions

**create-invoice** `(recipient principal) (amount uint) (currency string-ascii) (tax-jurisdiction string-ascii) (description string-ascii) (due-date uint)`
- **Access**: Any user
- **Purpose**: Create a new invoice
- **Parameters**:
  - `recipient`: Principal that will pay the invoice
  - `amount`: Invoice amount (before tax)
  - `currency`: Currency code
  - `tax-jurisdiction`: Jurisdiction for tax calculation
  - `description`: Invoice description (max 256 characters)
  - `due-date`: Block height when invoice expires
- **Returns**: `(ok invoice-id)` with the new invoice ID
- **Constraints**:
  - Amount must be greater than 0
  - Due date must be in the future
  - Maximum 100 invoices per user

**pay-invoice** `(invoice-id uint) (payment-currency string-ascii)`
- **Access**: Invoice recipient only
- **Purpose**: Mark invoice as paid
- **Returns**: `(ok true)` on success
- **Constraints**:
  - Invoice must exist and not be paid
  - Must be called by recipient
  - Must be before due date

**mark-invoice-paid** `(invoice-id uint) (payment-currency string-ascii) (payment-amount uint)`
- **Access**: Invoice issuer only
- **Purpose**: Record external payment for an invoice
- **Returns**: `(ok true)` on success
- **Use Case**: When payment happens off-chain or via other methods

**cancel-invoice** `(invoice-id uint)`
- **Access**: Invoice issuer only
- **Purpose**: Cancel an unpaid invoice
- **Returns**: `(ok true)` on success
- **Note**: Marks invoice as paid with zero amount

### Read-Only Functions

**get-invoice** `(invoice-id uint)`
- **Purpose**: Retrieve complete invoice details
- **Returns**: `(optional invoice-data)`

**get-exchange-rate** `(currency string-ascii)`
- **Purpose**: Get current exchange rate for a currency
- **Returns**: `(optional exchange-rate-data)`

**get-tax-rate** `(jurisdiction string-ascii)`
- **Purpose**: Get tax rate for a jurisdiction
- **Returns**: `(optional tax-rate-data)`

**is-authorized-oracle** `(oracle principal)`
- **Purpose**: Check if a principal is an authorized oracle
- **Returns**: `bool`

**get-invoice-counter**
- **Purpose**: Get total number of invoices created
- **Returns**: `(ok uint)`

**get-user-issued-invoices** `(user principal)`
- **Purpose**: Get list of invoice IDs issued by a user
- **Returns**: `(list uint)`

**get-user-received-invoices** `(user principal)`
- **Purpose**: Get list of invoice IDs received by a user
- **Returns**: `(list uint)`

**calculate-total-with-tax** `(amount uint) (tax-jurisdiction string-ascii)`
- **Purpose**: Calculate total amount including tax
- **Returns**: `(ok {tax-amount: uint, total-amount: uint})`

**convert-to-stx** `(amount uint) (from-currency string-ascii)`
- **Purpose**: Convert amount from currency to STX
- **Returns**: `(ok uint)` with converted amount
- **Formula**: `(amount * 1000000) / exchange-rate`

## Deployment Guide

### Development Network (Devnet)

1. Start local Clarinet environment:
```bash
clarinet integrate
```

2. Deploy contract in console:
```clarity
(contract-call? .GlobalInvoice initialize-exchange-rates)
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Initialize the contract:
```bash
stacks-cli contract-call <contract-address> GlobalInvoice initialize-exchange-rates
```

4. Set up initial tax rates:
```bash
stacks-cli contract-call <contract-address> GlobalInvoice set-tax-rate "US-NY" 875 "New York, USA"
```

5. Authorize oracles if needed:
```bash
stacks-cli contract-call <contract-address> GlobalInvoice authorize-oracle <oracle-address>
```

### Mainnet Deployment

1. Verify contract thoroughly on testnet

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Complete initialization steps as in testnet

5. Set up production oracles for exchange rate updates

## Security Notes

### Access Controls

- **Contract Owner**: Has exclusive rights to initialize exchange rates, set tax rates, and manage oracle authorization
- **Authorized Oracles**: Can update exchange rates but cannot modify other contract parameters
- **Invoice Issuer**: Can cancel unpaid invoices and mark them as paid externally
- **Invoice Recipient**: Can pay invoices they receive before the due date

### Best Practices

1. **Exchange Rate Updates**: Ensure oracles update rates regularly to maintain accurate pricing
2. **Due Date Validation**: Always set reasonable due dates to allow sufficient payment time
3. **Amount Precision**: Use micro-units for amounts to maintain precision (1 token = 1,000,000 micro-units)
4. **Tax Rate Limits**: Tax rates are capped at 100% (10000 basis points) to prevent errors
5. **Invoice Limits**: Each user can issue/receive up to 100 invoices (can be modified in contract)
6. **Oracle Authorization**: Only authorize trusted oracles as they control exchange rates
7. **Payment Verification**: Cross-verify off-chain payments before using `mark-invoice-paid`

### Known Limitations

- Maximum of 100 invoices per user (issuer or recipient)
- Invoice descriptions limited to 256 characters
- Currency codes limited to 10 ASCII characters
- Jurisdiction codes limited to 10 ASCII characters
- Once an invoice is paid or cancelled, it cannot be modified
- No automatic payment transfers (payments must be handled externally)

### Audit Recommendations

Before production use, consider:
- Third-party security audit of smart contract code
- Testing exchange rate oracle reliability and update frequency
- Verification of tax calculation accuracy for all jurisdictions
- Load testing with maximum invoice counts per user
- Review of access control mechanisms
- Testing edge cases for currency conversion calculations

## Development

### Project Structure

```
GlobalInvoice/
├── GlobalInvoice_contract/
│   ├── contracts/
│   │   └── GlobalInvoice.clar      # Main contract
│   ├── settings/
│   │   ├── Devnet.toml             # Local development config
│   │   ├── Testnet.toml            # Testnet config
│   │   └── Mainnet.toml            # Mainnet config
│   ├── Clarinet.toml               # Project configuration
│   ├── package.json                # Node.js dependencies
│   └── tsconfig.json               # TypeScript configuration
└── README.md                       # This file
```

### Running Tests

Create test files in `tests/` directory:

```bash
clarinet test
```

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Interact with contract:
```clarity
(contract-call? .GlobalInvoice get-invoice-counter)
```

## Contributing

Contributions are welcome! Please ensure:

1. All tests pass before submitting PR
2. Code follows Clarity best practices
3. Documentation is updated for new features
4. Security considerations are addressed

## License

This project is licensed under the MIT License.

## Support

For issues, questions, or contributions:
- Open an issue in the repository
- Review existing documentation
- Check Clarity language documentation at [https://docs.stacks.co/clarity](https://docs.stacks.co/clarity)

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language. Designed for businesses requiring transparent, auditable cross-border invoicing solutions.
