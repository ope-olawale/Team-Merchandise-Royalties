# Team Merchandise Royalties Smart Contract

A production-grade Clarity smart contract for managing team merchandise revenue distribution and automated royalty payouts on the Stacks blockchain.

## Overview

This contract provides a transparent, immutable system for tracking merchandise sales and distributing profits to team members based on pre-defined percentage allocations. It eliminates intermediaries and ensures fair, automated settlement of royalties with full on-chain audit trails.

## Features

### 🎯 Member Management
- Add team members with individual percentage allocations (0-100%)
- Update member percentages dynamically for changing agreements
- Remove members from the royalty program
- Support up to 50 team members per deployment
- Prevent duplicate entries and percentage overflow

### 💰 Revenue Tracking
- Record merchandise sales with amount, timestamp, and product description
- Maintain immutable history of all revenue transactions
- Auto-incrementing revenue IDs for easy reference
- Real-time contract balance tracking
- Cumulative total revenue monitoring

### 🔄 Royalty Distribution
- **Distribute Royalties**: Owner-triggered bulk settlement to all members
- **Claim Royalties**: Individual members claim their proportional share
- Automatic percentage-based share calculation: `(balance × percentage) / 100`
- Prevent double-claiming with claimed amount tracking per member

### 🔒 Security & Validation
- Owner-only access control for administrative functions
- Comprehensive input validation for all untrusted parameters
- Percentage bounds checking (>0 and ≤100)
- Amount validation (positive values only)
- Product string validation (non-empty, max 64 characters)
- 9 distinct error codes for precise failure diagnosis

## Contract Specifications

| Property | Value |
|----------|-------|
| Language | Clarity 2.0 |
| Lines of Code | ~195 |
| Max Members | 50 |
| Max Percentage | 100% |
| Deployment Chain | Stacks (STX) |
| Error Codes | 9 |

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| 401 | ERR-UNAUTHORIZED | Transaction sender is not contract owner |
| 402 | ERR-INVALID-MEMBER | Invalid member or member list capacity exceeded |
| 403 | ERR-INSUFFICIENT-BALANCE | Contract balance too low for operation |
| 404 | ERR-INVALID-AMOUNT | Revenue amount must be positive |
| 405 | ERR-MEMBER-EXISTS | Member already exists in contract |
| 406 | ERR-MEMBER-NOT-FOUND | Member not found in records |
| 407 | ERR-INVALID-PERCENTAGE | Percentage out of valid range (0-100) |
| 408 | ERR-PERCENTAGE-OVERFLOW | Total allocations would exceed 100% |
| 409 | ERR-INVALID-PRODUCT | Product description invalid or empty |

## Public Functions

### Admin Functions (Owner Only)

#### `add-member (member: principal) (percentage: uint)`
Adds a new team member with specified percentage allocation.

**Parameters:**
- `member`: Principal address of the team member
- `percentage`: Royalty percentage allocation (1-100)

**Returns:** `(ok true)` or error

**Example:**
```clarity
(contract-call? .team-merchandise-royalties add-member tx-sender u10)
