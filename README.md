
## Overview

AdProof is a blockchain-based advertising transparency platform that enables advertisers, publishers, and auditors to track and verify ad impressions in real-time. The system creates an immutable record of every advertisement impression, providing transparency and accountability in digital advertising campaigns.

## Problem Statement

The digital advertising industry suffers from:
- Fraudulent impression reporting
- Lack of transparency between advertisers and publishers
- No verifiable audit trail for ad campaigns
- Payment disputes due to impression count discrepancies
- Ad fraud costing billions annually

## Solution

AdProof leverages blockchain technology to create a transparent, verifiable system where:
- Every ad impression is recorded on-chain with cryptographic proof
- Advertisers can verify impressions in real-time
- Publishers receive fair compensation for legitimate impressions
- Independent auditors can validate campaign metrics
- All parties have access to the same immutable data source

## Core Features

### Campaign Management
- Create advertising campaigns with budget allocation
- Define target impression goals and pricing per impression
- Pause, resume, or complete campaigns
- Real-time budget tracking and utilization

### Impression Verification
- Record individual ad impressions with metadata
- Cryptographic verification using content hashes
- Timestamp tracking for impression timing
- Publisher attribution for each impression

### Financial Transparency
- Automatic fund allocation upon campaign creation
- Pay-per-impression model with verified delivery
- Publisher payout tracking and claiming
- Budget reconciliation and unused fund returns

### Audit Capabilities
- Public verification of all impressions
- Campaign performance metrics
- Publisher performance tracking
- Fraud detection through pattern analysis

## Technical Architecture

### Data Structures

**Campaigns**
- Unique campaign identifier
- Advertiser principal
- Budget allocation in microSTX
- Target impression count
- Price per impression
- Active status and completion tracking
- Timestamps for creation and completion

**Impressions**
- Sequential impression ID
- Associated campaign reference
- Publisher principal
- Verification hash for content proof
- Timestamp of impression
- Payment status tracking

**Publisher Balances**
- Earned balance tracking per publisher
- Withdrawal history
- Performance metrics

### Access Control

- **Advertisers**: Create campaigns, fund budgets, complete campaigns
- **Publishers**: Submit verified impressions, claim earnings
- **Public**: Read-only access to verify data integrity
- **Contract Owner**: Administrative functions for system management

## Smart Contract Functions

### Public Functions

- `create-campaign`: Initialize new ad campaign with budget
- `submit-impression`: Record verified ad impression
- `complete-campaign`: Finalize campaign and return unused funds
- `claim-publisher-earnings`: Withdraw earned funds
- `pause-campaign`: Temporarily halt impression recording
- `resume-campaign`: Reactivate paused campaign

### Read-Only Functions

- `get-campaign-details`: Retrieve full campaign information
- `get-impression-details`: Fetch specific impression data
- `get-publisher-balance`: Check publisher earnings
- `get-campaign-stats`: View campaign performance metrics
- `verify-impression`: Confirm impression authenticity
- `get-total-campaigns`: System-wide campaign count

## Use Cases

### For Advertisers
1. Launch transparent campaigns with predetermined budgets
2. Verify every impression in real-time
3. Ensure budget is spent only on legitimate impressions
4. Access detailed campaign analytics
5. Prevent overpayment and fraud

### For Publishers
1. Prove legitimate ad delivery
2. Receive guaranteed payment for verified impressions
3. Build reputation through transparent metrics
4. Immediate earnings tracking
5. Fair compensation without intermediaries

### For Auditors
1. Independently verify campaign performance
2. Detect fraudulent patterns
3. Validate financial transactions
4. Ensure compliance with advertising standards
5. Generate comprehensive reports

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Stacks wallet for testing

### Installation

```bash
cd adproof
clarinet check
```

### Running Tests

```bash
npm test
```

### Deployment

```bash
clarinet deploy
```

## Security Considerations

- All funds held in contract escrow until verified delivery
- Publisher earnings protected from campaign cancellation
- Immutable impression records prevent tampering
- Rate limiting prevents spam attacks
- Budget constraints prevent overspending

## Future Enhancements

- Multi-token support for payments
- Advanced fraud detection algorithms
- Integration with off-chain impression verification services
- Analytics dashboard development
- Cross-chain compatibility

## License

MIT License

## Contact

For questions, issues, or contributions, please reach out through the project repository.
