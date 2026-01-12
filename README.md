A blockchain-powered platform for transparent financing of off-grid power projects in rural communities.

## Overview

The Village Electrification Fund smart contract enables transparent, accountable fundraising for bringing electricity to villages without reliable power infrastructure. Campaign creators can launch targeted funding efforts, track milestone progress, and ensure donors maintain full visibility into how their contributions support real-world electrification projects.

## Core Features

### Campaign Management
- Create fundraising campaigns with specific village names, descriptions, target amounts, and deadlines
- Set minimum contribution thresholds to streamline community participation
- Define multiple milestones that map to real construction and installation phases
- Track campaign status through active, completed, cancelled, and failed states

### Contribution Tracking
- Contributors send STX tokens directly to campaigns they support
- All contributions are recorded on-chain with timestamps and amounts
- Contributors can support multiple campaigns and view their aggregated statistics
- Automatic tracking of total contributors per campaign

### Milestone-Based Fund Release
- Campaign creators define milestones corresponding to project phases
- Each milestone requires verification before funds can be released
- Funds release only after milestone completion is confirmed
- Complete audit trail of all fund disbursements with purpose descriptions

### Refund Protection
- Automatic refund eligibility if campaigns fail to meet targets by deadline
- Contributors can claim refunds for cancelled campaigns
- Built-in safeguards prevent double-refunds
- Refund statistics tracked per contributor

### Transparent Reporting
- Real-time campaign progress tracking (percentage funded, contributor count)
- Global statistics: total campaigns, funds raised, villages funded
- Individual contributor statistics across all campaigns
- Detailed milestone completion tracking

## Campaign Workflow

1. **Creation**: Village representative creates campaign with target amount, deadline, and milestones
2. **Fundraising**: Community members and supporters contribute STX tokens
3. **Milestone Execution**: Campaign creator marks milestones as completed when work is done
4. **Fund Release**: Funds are released to contractors/suppliers after milestone verification
5. **Completion**: Campaign closes successfully when target is met and work is finished

If a campaign doesn't reach its target by the deadline, contributors can reclaim their funds.

## Smart Contract Functions

### Public Functions

**create-campaign**: Launch a new electrification campaign
- Parameters: village-name, description, target-amount, deadline, min-contribution, total-milestones
- Returns: campaign-id

**contribute**: Send STX tokens to support a campaign
- Parameters: campaign-id, amount
- Requires: campaign active, before deadline, meets minimum contribution

**create-milestone**: Define a project milestone
- Parameters: campaign-id, milestone-id, description, amount-required
- Restricted to: campaign creator

**complete-milestone**: Mark milestone as accomplished
- Parameters: campaign-id, milestone-id
- Restricted to: campaign creator

**release-funds**: Disburse funds for completed milestone
- Parameters: campaign-id, release-id, recipient, amount, purpose, milestone-id
- Restricted to: campaign creator

**claim-refund**: Withdraw contribution from failed/cancelled campaign
- Parameters: campaign-id
- Available when: campaign failed or cancelled, not previously refunded

**cancel-campaign**: Creator cancels active campaign
- Parameters: campaign-id
- Restricted to: campaign creator

**update-campaign-status**: Check deadline and update campaign status
- Parameters: campaign-id
- Updates status based on deadline and target achievement

### Read-Only Functions

- **get-campaign**: Retrieve full campaign details
- **get-contribution**: Get specific contributor's donation details
- **get-milestone**: View milestone information
- **get-campaign-balance**: Check available campaign funds
- **get-fund-release**: Review specific fund disbursement details
- **get-contributor-stats**: View contributor's total stats across campaigns
- **get-total-campaigns**: Global count of all campaigns created
- **get-total-funds-raised**: Aggregate STX raised across all campaigns
- **get-total-villages-funded**: Number of successfully completed projects
- **calculate-refund**: Determine refund amount for a contributor
- **is-target-met**: Boolean check if campaign reached its goal
- **get-campaign-progress**: Detailed progress metrics

## Data Structures

### Campaigns
Stores village name, description, funding targets, raised amounts, deadlines, status, contributor counts, and milestone tracking.

### Contributions
Records amount, timestamp, and refund status for each contributor per campaign.

### Milestones
Tracks description, required amount, completion status, verification timestamp, and verifier.

### Fund Releases
Logs recipient, amount, purpose, release timestamp, and associated milestone.

### Contributor Stats
Aggregates total contributed, campaigns supported, and total refunded per address.

## Use Cases

- **Rural Cooperatives**: Organize community members to fund local power infrastructure
- **NGOs**: Launch verified campaigns for multiple villages with milestone-based accountability
- **Impact Investors**: Support electrification projects with transparent fund tracking
- **Government Programs**: Coordinate public-private partnerships with on-chain transparency
- **Diaspora Communities**: Enable remote contributors to support home villages

## Security Features

- Campaign creator authorization checks on sensitive operations
- Deadline enforcement prevents contributions to expired campaigns
- Milestone completion required before fund release
- Balance verification prevents over-disbursement
- Refund protection against double-claims
- Status validation ensures operations only occur in appropriate campaign states

## Development

Built with Clarity smart contract language for the Stacks blockchain.

### Prerequisites
- Clarinet CLI
- Stacks wallet

### Testing
```bash
clarinet check
```

## Contract Architecture

The contract maintains separation between campaign management, contribution tracking, milestone verification, and fund disbursement. This modular approach ensures each function has clear responsibility while maintaining data integrity across operations.

Campaign creators maintain control over milestone verification and fund release, while contributors retain refund rights if targets aren't met. The balance between creator authority and contributor protection creates a trustworthy platform for rural electrification financing.

## Statistics Tracking

Global variables maintain platform-wide metrics:
- Total campaigns created
- Aggregate funds raised
- Number of villages successfully funded

These metrics provide transparency into the platform's overall impact and help potential contributors understand the scope of successful projects.
