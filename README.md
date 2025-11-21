# ArtistLaunch - Decentralized Artist Funding Platform

## Overview

**ArtistLaunch** is a decentralized funding platform built on the Stacks blockchain that empowers musicians and artists to launch crowdfunding campaigns for album production, tours, exhibitions, and other creative projects. By leveraging blockchain technology, it provides transparency, security, and direct fund transfers without intermediaries.

## Features

### 🎨 Campaign Management
- Artists can create funding campaigns with custom goals, durations, and descriptions
- Each campaign specifies a funding goal in STX and duration in blocks
- Campaigns automatically become active upon creation and inactive after the deadline
- Support for multiple campaign types: albums, tours, exhibitions, and more

### 💰 Contribution System
- Community members can contribute STX directly to campaigns
- Support multiple contributions from the same supporter
- All contributions are transparently recorded on the blockchain
- Backers receive no tokens but directly support their favorite artists

### 🎯 Goal-Based Fund Release
- Funds are only released to the artist if the campaign meets its goal
- If the goal is not met, all contributors can claim full refunds
- Zero-risk crowdfunding - backers are protected if the campaign underperforms

### 💳 Platform Revenue
- Small platform fee (default 2.5%) on successful campaigns
- Fee is automatically deducted when artists claim funds
- Remaining funds go directly to the artist's wallet

### 👑 Admin Controls
- Contract owner can adjust platform fees (0-10%)
- Ownership can be transferred to another principal
- Full transparency with read-only functions for campaign and contribution data

## Getting Started

### Prerequisites
- Stacks wallet (e.g., Hiro Wallet)
- STX tokens for transactions
- Clarity development environment (Clarinet recommended)

### Deployment

1. **Clone or download the contract**
   ```bash
   # Using Clarinet
   clarinet project create artist-launch
   cd artist-launch
   ```

2. **Add the contract**
   - Place `ArtistLaunch.clar` in the `contracts/` directory

3. **Deploy to testnet**
   ```bash
   clarinet deploy --network testnet
   ```

4. **Deploy to mainnet**
   ```bash
   clarinet deploy --network mainnet
   ```

## Contract Functions

### Public Functions

#### `create-campaign`
Creates a new funding campaign for an artist.

**Parameters:**
- `title` (string-utf8 256) - Campaign title
- `description` (string-utf8 1024) - Detailed campaign description
- `goal-amount` (uint) - Funding goal in STX
- `campaign-type` (string-utf8 50) - Type (album, tour, exhibition, etc.)
- `duration-blocks` (uint) - Campaign duration in blocks (~10 minutes per block)

**Returns:** Campaign ID if successful

**Example:**
```clarity
(contract-call? .artist-launch create-campaign
  u"Indie Album Release"
  u"Help us produce our debut album"
  u50000000  ;; 50 STX
  u"album"
  u4320  ;; ~30 days
)
```

#### `contribute`
Contributes STX to a campaign.

**Parameters:**
- `campaign-id` (uint) - ID of the campaign to support
- `amount` (uint) - Amount to contribute in microSTX

**Returns:** Amount contributed if successful

**Example:**
```clarity
(contract-call? .artist-launch contribute u0 u5000000)  ;; 5 STX
```

#### `claim-funds`
Artists claim funds after campaign ends and goal is met.

**Parameters:**
- `campaign-id` (uint) - Campaign to claim funds from

**Returns:** Artist amount and fee amount

**Requirements:**
- Only the campaign creator can call this
- Campaign deadline must have passed
- Campaign must have met its goal
- Can only be called once per campaign

#### `refund`
Contributors claim refunds if campaign goal is not met.

**Parameters:**
- `campaign-id` (uint) - Campaign to request refund from

**Returns:** Refund amount

**Requirements:**
- Campaign deadline must have passed
- Campaign must have failed to meet its goal
- Caller must have contributed to the campaign

#### `update-platform-fee`
Adjust the platform fee percentage (admin only).

**Parameters:**
- `new-fee` (uint) - New fee in basis points (e.g., 250 = 2.5%)

**Returns:** New fee if successful

**Requirements:**
- Only contract owner can call
- Fee cannot exceed 10% (1000 basis points)

#### `transfer-ownership`
Transfer contract ownership to another principal (admin only).

**Parameters:**
- `new-owner` (principal) - New contract owner address

**Returns:** New owner address

**Requirements:**
- Only current contract owner can call

### Read-Only Functions

#### `get-campaign`
Retrieve detailed information about a campaign.

**Parameters:**
- `campaign-id` (uint) - Campaign ID

**Returns:** Campaign object with all details, or none if not found

#### `get-contribution`
Check how much a contributor has given to a campaign.

**Parameters:**
- `campaign-id` (uint) - Campaign ID
- `contributor` (principal) - Contributor's wallet address

**Returns:** Contribution amount, or none if not found

#### `get-total-campaigns`
Get the total number of campaigns created.

**Returns:** Total campaign count

#### `get-platform-fee`
Get the current platform fee percentage.

**Returns:** Fee in basis points

#### `get-contract-owner`
Get the address of the contract owner.

**Returns:** Owner principal

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u1 | ERR-NOT-AUTHORIZED | Only contract owner or campaign creator can perform this action |
| u2 | ERR-CAMPAIGN-NOT-FOUND | Campaign ID does not exist |
| u3 | ERR-CAMPAIGN-INACTIVE | Campaign is not active or has ended |
| u4 | ERR-CAMPAIGN-ENDED | Campaign deadline has passed |
| u5 | ERR-INVALID-AMOUNT | Amount is zero or invalid |
| u6 | ERR-GOAL-NOT-MET | Campaign did not meet its funding goal |
| u8 | ERR-CAMPAIGN-ACTIVE | Campaign is still active |
| u9 | ERR-INVALID-DURATION | Duration must be greater than zero |

## Usage Examples

### For Artists

1. **Create a Campaign**
   ```clarity
   (contract-call? .artist-launch create-campaign
     u"Summer Tour 2025"
     u"Join us on our North American tour!"
     u100000000  ;; 100 STX goal
     u"tour"
     u8640  ;; ~60 days
   )
   ```

2. **Claim Funds (after campaign ends successfully)**
   ```clarity
   (contract-call? .artist-launch claim-funds u0)
   ```

### For Supporters

1. **Find a Campaign**
   ```clarity
   (contract-call? .artist-launch get-campaign u0)
   ```

2. **Contribute to a Campaign**
   ```clarity
   (contract-call? .artist-launch contribute u0 u10000000)  ;; 10 STX
   ```

3. **Check Your Contribution**
   ```clarity
   (contract-call? .artist-launch get-contribution u0 'SP2TQEM31QJX3K3JVYYHVZ5N9Y5J3Z3X9K3X9K3X9)
   ```

4. **Claim Refund (if goal not met)**
   ```clarity
   (contract-call? .artist-launch refund u0)
   ```

## Block Time Reference

On the Stacks blockchain:
- **1 block** ≈ 10 minutes
- **144 blocks** ≈ 1 day
- **1,008 blocks** ≈ 1 week
- **4,320 blocks** ≈ 30 days
- **8,640 blocks** ≈ 60 days

## Security Considerations

✅ **What's Protected:**
- Funds are held in the contract escrow until campaign ends
- Only artists can claim funds if goal is met
- Contributors get automatic refunds if goal fails
- Platform fees are transparent and capped at 10%
- Contract owner can only transfer ownership or adjust fees

⚠️ **Best Practices:**
- Always verify campaign details before contributing
- Keep your private keys secure
- Double-check the campaign ID and goal amount
- Campaigns are irreversible - review carefully before creating

## Technical Details

- **Blockchain:** Stacks (Bitcoin Layer 2)
- **Language:** Clarity
- **Token:** STX (microSTX used internally)
- **Data Storage:** On-chain maps for campaigns, contributions, and metadata

## Gas Costs

Typical transaction costs (estimated):
- Create Campaign: ~50,000 microSTX
- Contribute: ~10,000 microSTX
- Claim Funds: ~20,000 microSTX
- Refund: ~10,000 microSTX

## Future Enhancements

Potential features for future versions:
- Milestone-based fund releases
- Funding tiers with rewards
- Campaign updates and messaging
- Backer voting on project decisions
- Integration with NFT rewards
- Multi-currency support

## Support & Community

For questions, bug reports, or contributions:
- Create an issue on GitHub
- Join the Stacks community forums
- Visit the Stacks Discord

## License

This smart contract is provided as-is for educational and commercial use on the Stacks blockchain.

## Disclaimer

This contract has been tested but is provided without warranty. Users should conduct their own audit and security review before deploying with significant funds. The developers are not responsible for any loss of funds due to contract bugs, user error, or unforeseen circumstances.