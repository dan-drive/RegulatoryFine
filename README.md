# RegulatoryFine

A multi-signature wallet smart contract for managing regulatory penalties on the Stacks blockchain. RegulatoryFine requires approval from both the company and regulator before fines can be paid, ensuring transparent and consensual regulatory compliance.

## Overview

RegulatoryFine is a Clarity smart contract that implements a secure, transparent system for handling regulatory fines and penalties. The contract enforces a dual-approval mechanism where both the regulatory authority and the penalized company must agree before any payment is executed.

## Features

- **Multi-Signature Authorization**: Requires approval from both company and regulator before fine payment
- **Automated Compliance**: Regulator creates fines with automatic approval on their side
- **Company Consent**: Company must explicitly approve fines before payment
- **Payment Tracking**: Complete audit trail of fine creation, approval, and payment status
- **Revocation Capability**: Regulators can revoke approval before payment is made
- **Immutable Records**: All fine details stored on-chain with timestamps
- **Single-Setup Security**: Company and regulator principals can only be set once by contract owner
- **STX Payment Integration**: Native Stacks token (STX) transfer functionality

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Token**: STX (Native Stacks Token)
- **Contract Type**: Multi-signature wallet for regulatory compliance

### Data Structures

#### Fine Record
Each fine contains the following information:
- `company`: Principal address of the penalized company
- `regulator`: Principal address of the regulatory authority
- `amount`: Fine amount in microSTX (1 STX = 1,000,000 microSTX)
- `reason`: Description of the violation (max 256 ASCII characters)
- `company-approved`: Boolean indicating company approval status
- `regulator-approved`: Boolean indicating regulator approval status
- `paid`: Boolean indicating payment status
- `created-at`: Block height when the fine was created

#### Error Codes
- `u100`: Owner-only operation
- `u101`: Not authorized
- `u102`: Fine not found
- `u103`: Fine already exists
- `u104`: Already approved
- `u105`: Fine already paid
- `u106`: Insufficient funds
- `u107`: Invalid amount
- `u108`: Not fully approved
- `u109`: Regulator already set
- `u110`: Company already set

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd RegulatoryFine
```

2. Navigate to the contract directory:
```bash
cd RegulatoryFine_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Initial Setup

The contract owner must first set the regulator and company principals. This can only be done once.

```clarity
;; Set regulator (called by contract owner)
(contract-call? .RegulatoryFine set-regulator 'ST1REGULATOR_ADDRESS)

;; Set company (called by contract owner)
(contract-call? .RegulatoryFine set-company 'ST1COMPANY_ADDRESS)
```

### Creating a Fine

Only the designated regulator can create fines:

```clarity
;; Create a fine for 1000 STX (1,000,000,000 microSTX)
(contract-call? .RegulatoryFine create-fine
  'ST1COMPANY_ADDRESS
  u1000000000
  "Violation of regulation XYZ section 4.2")
```

### Approving a Fine

The company must approve the fine before payment:

```clarity
;; Company approves fine with ID 1
(contract-call? .RegulatoryFine approve-fine-as-company u1)
```

### Paying a Fine

After both parties have approved, the company can pay the fine:

```clarity
;; Pay fine with ID 1 (transfers STX from company to regulator)
(contract-call? .RegulatoryFine pay-fine u1)
```

### Revoking Approval

The regulator can revoke approval before payment:

```clarity
;; Regulator revokes approval for fine ID 1
(contract-call? .RegulatoryFine revoke-approval-as-regulator u1)
```

### Querying Fine Information

```clarity
;; Get details of fine ID 1
(contract-call? .RegulatoryFine get-fine u1)

;; Check if fine is fully approved
(contract-call? .RegulatoryFine is-fine-approved u1)

;; Check if fine is paid
(contract-call? .RegulatoryFine is-fine-paid u1)

;; Get total number of fines created
(contract-call? .RegulatoryFine get-fine-nonce)

;; Get regulator address
(contract-call? .RegulatoryFine get-regulator)

;; Get company address
(contract-call? .RegulatoryFine get-company)
```

## Contract Functions Documentation

### Public Functions

#### `set-regulator (regulator principal)`
Sets the regulator principal address. Can only be called once by the contract owner.

**Parameters:**
- `regulator`: Principal address of the regulatory authority

**Returns:** `(ok true)` on success

**Errors:**
- `err-owner-only`: Caller is not the contract owner
- `err-regulator-already-set`: Regulator has already been set

---

#### `set-company (company principal)`
Sets the company principal address. Can only be called once by the contract owner.

**Parameters:**
- `company`: Principal address of the company

**Returns:** `(ok true)` on success

**Errors:**
- `err-owner-only`: Caller is not the contract owner
- `err-company-already-set`: Company has already been set

---

#### `create-fine (company principal) (amount uint) (reason (string-ascii 256))`
Creates a new regulatory fine. Can only be called by the designated regulator. Automatically approves the fine on the regulator's side.

**Parameters:**
- `company`: Principal address of the company being fined
- `amount`: Fine amount in microSTX (must be greater than 0)
- `reason`: Description of the violation (max 256 ASCII characters)

**Returns:** `(ok fine-id)` with the new fine ID

**Errors:**
- `err-not-authorized`: Caller is not the regulator
- `err-invalid-amount`: Amount is zero or invalid
- `err-fine-already-exists`: Fine ID collision (should not occur)

---

#### `approve-fine-as-company (fine-id uint)`
Allows the company to approve a fine. Must be called by the designated company principal.

**Parameters:**
- `fine-id`: ID of the fine to approve

**Returns:** `(ok true)` on success

**Errors:**
- `err-fine-not-found`: Fine with given ID does not exist
- `err-not-authorized`: Caller is not the company or fine is not for this company
- `err-already-approved`: Company has already approved this fine
- `err-fine-already-paid`: Fine has already been paid

---

#### `pay-fine (fine-id uint)`
Executes the payment of a fine from company to regulator. Requires both company and regulator approval. Transfers STX tokens from the company to the regulator.

**Parameters:**
- `fine-id`: ID of the fine to pay

**Returns:** `(ok true)` on success

**Errors:**
- `err-fine-not-found`: Fine with given ID does not exist
- `err-not-authorized`: Caller is not the company or fine is not for this company
- `err-not-fully-approved`: Missing approval from company or regulator
- `err-fine-already-paid`: Fine has already been paid
- `err-insufficient-funds`: Company does not have enough STX to pay

---

#### `revoke-approval-as-regulator (fine-id uint)`
Allows the regulator to revoke their approval before payment is made.

**Parameters:**
- `fine-id`: ID of the fine to revoke approval for

**Returns:** `(ok true)` on success

**Errors:**
- `err-fine-not-found`: Fine with given ID does not exist
- `err-not-authorized`: Caller is not the regulator or fine is not from this regulator
- `err-fine-already-paid`: Fine has already been paid (cannot revoke)

---

### Read-Only Functions

#### `get-fine (fine-id uint)`
Retrieves complete details of a specific fine.

**Parameters:**
- `fine-id`: ID of the fine to retrieve

**Returns:** `(ok (some fine-data))` if found, `(ok none)` if not found

---

#### `get-fine-nonce ()`
Returns the total number of fines created.

**Returns:** `(ok uint)` with the current fine counter

---

#### `get-regulator ()`
Returns the designated regulator principal.

**Returns:** `(ok (some principal))` if set, `(ok none)` if not set

---

#### `get-company ()`
Returns the designated company principal.

**Returns:** `(ok (some principal))` if set, `(ok none)` if not set

---

#### `is-fine-approved (fine-id uint)`
Checks if a fine has been approved by both company and regulator.

**Parameters:**
- `fine-id`: ID of the fine to check

**Returns:** `(ok true)` if fully approved, `(ok false)` otherwise

---

#### `is-fine-paid (fine-id uint)`
Checks if a fine has been paid.

**Parameters:**
- `fine-id`: ID of the fine to check

**Returns:** `(ok true)` if paid, `(ok false)` otherwise

---

## Deployment Guide

### Using Clarinet

1. Configure your deployment settings in `Clarinet.toml`:

```toml
[contracts.RegulatoryFine]
path = "contracts/RegulatoryFine.clar"
```

2. Deploy to devnet (for testing):
```bash
clarinet integrate
```

3. Deploy to testnet:
```bash
clarinet deployment generate --testnet
clarinet deployment apply -p deployments/<deployment-plan>.yaml
```

### Using Stacks CLI

1. Check your STX balance:
```bash
stx balance <your-address>
```

2. Deploy the contract:
```bash
stx deploy_contract RegulatoryFine contracts/RegulatoryFine.clar \
  --testnet \
  --fee 10000 \
  --nonce <your-nonce>
```

3. Verify deployment:
```bash
stx get_contract_info <deployer-address>.RegulatoryFine --testnet
```

### Post-Deployment Configuration

After deployment, the contract owner must:

1. Set the regulator principal
2. Set the company principal

These operations can only be performed once and are irreversible.

## Security Notes

### Critical Security Features

1. **Single Configuration**: Regulator and company principals can only be set once, preventing unauthorized changes
2. **Dual Approval**: Payments require approval from both parties, preventing unilateral actions
3. **Authorization Checks**: All sensitive operations verify the caller's identity
4. **Payment Protection**: Fines cannot be paid multiple times
5. **Immutable Records**: Once created, fine details cannot be modified (only approval/payment status changes)

### Security Considerations

1. **Contract Owner**: The contract owner has privileged access to set regulator and company principals. Ensure this address is secure and controlled by a trusted entity.

2. **Principal Verification**: Always verify regulator and company addresses before setting them, as this action cannot be undone.

3. **Amount Validation**: Fine amounts must be greater than zero. Always verify amounts are in microSTX (1 STX = 1,000,000 microSTX).

4. **Sufficient Funds**: Ensure the company principal has sufficient STX balance before attempting payment.

5. **Approval Order**: While the regulator auto-approves on creation, the company must manually approve. Plan the approval workflow accordingly.

6. **Revocation Window**: Regulators can revoke approval before payment. Companies should be aware of this possibility.

7. **No Refunds**: Once paid, fines cannot be refunded through the contract. Implement off-chain processes for dispute resolution if needed.

### Best Practices

- Use multi-signature wallets for contract owner, regulator, and company principals
- Implement monitoring for fine creation and approval events
- Maintain off-chain records as backup for fine details and reasons
- Test thoroughly on testnet before mainnet deployment
- Document the reason for each fine clearly (within the 256 character limit)
- Establish clear governance processes for dispute resolution
- Regular audits of contract interactions and payment flows

### Audit Recommendations

Before production deployment:
- Conduct a professional security audit
- Perform comprehensive unit and integration testing
- Test edge cases (zero amounts, duplicate approvals, etc.)
- Verify STX transfer mechanics with various amounts
- Test access control for all functions
- Simulate regulatory workflow end-to-end

## License

This project is provided as-is for regulatory compliance purposes. Ensure compliance with local regulations before deployment.

## Support

For questions, issues, or contributions, please refer to the project repository or contact the maintainers.

## Version History

- **1.0.0** - Initial release with core multi-signature functionality
