# Foundry NFT Auction Platform

A decentralized NFT auction marketplace built with Solidity and Foundry, enabling users to create, bid on, and trade NFTs through a secure auction mechanism.

*Created by kumzzy*

- [Foundry NFT Auction Platform](#foundry-nft-auction-platform)
- [About](#about)
- [Getting Started](#getting-started)
  - [Requirements](#requirements)
  - [Quickstart](#quickstart)
- [Usage](#usage)
  - [Start a local node](#start-a-local-node)
  - [Library](#library)
  - [Deploy](#deploy)
  - [Deploy - Other Network](#deploy---other-network)
  - [Testing](#testing)
    - [Test Coverage](#test-coverage)
- [Deployment to a testnet or mainnet](#deployment-to-a-testnet-or-mainnet)
  - [Scripts](#scripts)
  - [Estimate gas](#estimate-gas)
- [Formatting](#formatting)
- [Project Design and Architecture](#project-design-and-architecture)
- [Security Features](#security-features)
- [Thank you!](#thank-you)

# About

This project is a fully-featured NFT auction marketplace that allows users to mint NFTs and list them for auction. The platform supports traditional bidding, instant "buy now" purchases, and includes a robust fee distribution system for platform fees and creator royalties.

**Key Features:**

- **Mint Custom NFTs**: Create ERC721 NFTs with IPFS metadata
- **Flexible Auction System**: Set start prices, reserve prices, and buy-now options
- **Competitive Bidding**: Automatic bid increment enforcement (10% minimum)
- **Instant Purchase**: Buy Now feature for immediate NFT acquisition
- **Fee Distribution**: Automated platform fees (2.5%) and creator royalties (5%)
- **Secure Withdrawals**: Two-step withdrawal system for losing bidders
- **ReentrancyGuard**: Protection against reentrancy attacks
- **Access Control**: Owner-based administrative functions

# Getting Started

## Requirements

- [git](https://git-scm.com/book/en/v2/Getting-Started-Installing-Git)
  - You'll know you did it right if you can run `git --version` and you see a response like `git version x.x.x`
- [foundry](https://getfoundry.sh/)
  - You'll know you did it right if you can run `forge --version` and you see a response like `forge 0.2.0 (816e00b 2023-03-16T00:05:26.396218Z)`

## Quickstart

```bash
git clone https://github.com/kumzzy/foundry-nft-auction-f25
cd foundry-nft-auction-f25
forge build
```

# Usage

## Start a local node

```bash
make anvil
```

## Library

If you're having a hard time installing the required libraries, you can optionally run these commands:

**Foundry DevOps:**

```bash
forge install cyfrin/foundry-devops --no-commit
```

**OpenZeppelin Contracts:**

```bash
forge install OpenZeppelin/openzeppelin-contracts --no-commit
```

**Forge Standard Library:**

```bash
forge install foundry-rs/forge-std --no-commit
```

## Deploy

This will default to your local node. You need to have it running in another terminal in order for it to deploy.

```bash
make deploy-anvil
```

## Deploy - Other Network

[See below](#deployment-to-a-testnet-or-mainnet)

## Testing

This project includes comprehensive test coverage for all core functionality:

1. **Unit Tests**: Individual function testing
2. **Integration Tests**: Full workflow testing
3. **Edge Cases**: Security and error condition testing

```bash
forge test
```

or run tests with detailed output:

```bash
forge test -vvv
```

### Test Coverage

```bash
forge coverage
```

and for coverage based testing:

```bash
forge coverage --report debug
```

# Deployment to a testnet or mainnet

1. **Setup environment variables**

You'll want to set your environment variables in a `.env` file. Use the keystore function for your private key:

```bash
cast wallet import <ACCOUNT_NAME> --interactive
```

Create a `.env` file with the following:

```env
SEPOLIA_RPC_URL=<your_sepolia_rpc_url>
ANVIL_RPC_URL=http://localhost:8545
ACCOUNT_NAME=<your_keystore_account_name>
ACCOUNT2=<second_account_for_bidding>
DEFAULT_ANVIL_KEY=0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
DEFAULT_ANVIL_KEY2=0x59c6995e998f97a5a0044966f0945389dc9e86dae88c7a8412f4603b6b78690d
ETHERSCAN_API_KEY=<your_etherscan_api_key>
```

- `SEPOLIA_RPC_URL`: Get from [Alchemy](https://alchemy.com/?a=673c802981) or [Infura](https://infura.io/)
- `ACCOUNT_NAME`: Your keystore wallet name
- `ETHERSCAN_API_KEY`: Get from [Etherscan](https://etherscan.io/)

⚠️ **NOTE:** FOR DEVELOPMENT, PLEASE USE A KEY THAT DOESN'T HAVE ANY REAL FUNDS ASSOCIATED WITH IT.

2. **Get testnet ETH**

Head over to [faucets.chain.link](https://faucets.chain.link/) and get some testnet ETH. You should see the ETH show up in your metamask.

3. **Deploy**

```bash
make deploy-sepolia
```

## Scripts

After deploying to a testnet or local net, you can run the following interactions:

### Mint an NFT

**Anvil:**

```bash
make mint-anvil
```

**Sepolia:**

```bash
make mint-sepolia
```

### Create an Auction

**Anvil:**

```bash
make create-auction-anvil
```

**Sepolia:**

```bash
make create-auction-sepolia
```

### Place a Bid

**Anvil:**

```bash
make place-bid-anvil
```

**Sepolia:**

```bash
make place-bid-sepolia
```

### Buy Now

**Anvil:**

```bash
make buy-now-anvil
```

**Sepolia:**

```bash
make buy-now-sepolia
```

### Complete Auction

**Anvil:**

```bash
make complete-auction-anvil
```

**Sepolia:**

```bash
make complete-auction-sepolia
```

### Withdraw Losing Bid

**Anvil:**

```bash
make withdraw-bid-anvil
```

**Sepolia:**

```bash
make withdraw-bid-sepolia
```

### Withdraw Funds

**Anvil:**

```bash
make withdraw-anvil
```

**Sepolia:**

```bash
make withdraw-sepolia
```

## Estimate gas

You can estimate how much gas things cost by running:

```bash
forge snapshot
```

And you'll see an output file called `.gas-snapshot`

# Formatting

To run code formatting:

```bash
forge fmt
```

# Project Design and Architecture

## Core Components

### KumzzyNft Contract (ERC721)

The NFT contract handles token minting and metadata:

- **Standard**: ERC721 with URI Storage extension
- **Token Symbol**: KUM
- **Features**:
  - Custom metadata via IPFS URIs
  - Creator tracking for royalty distribution
  - Standard ERC721 interface compliance

### AuctionNft Contract

The auction contract manages the entire auction lifecycle:

**Auction Parameters:**

- `startPrice`: Minimum starting bid
- `reservePrice`: Minimum price to complete sale (must be ≥ startPrice)
- `buyNowPrice`: Instant purchase price (optional, must be > reservePrice)
- `durationInSeconds`: Auction duration

**Auction States:**

- `Active`: Auction is running, bids accepted
- `Ended`: Auction completed successfully
- `Cancelled`: Auction ended without meeting reserve price

## Key Mechanics

### Bidding System

- **Minimum Increment**: Each bid must be at least 10% higher than current highest bid
- **Cumulative Bidding**: Users can place multiple bids; amounts are cumulative
- **Automatic Tracking**: Contract automatically tracks highest bidder
- **Seller Protection**: Sellers cannot bid on their own auctions

### Buy Now Feature

- Optional instant purchase option
- Automatically ends auction when used
- Excess payment is refunded
- Seller cannot buy their own NFT

### Fee Distribution

When an auction completes or buy now is used:

1. **Platform Fee**: 2.5% goes to contract owner
2. **Creator Royalty**: 5% goes to original NFT creator (if different from seller)
3. **Seller Payment**: Remaining amount goes to NFT seller

All fees are held in `pendingWithdrawals` for secure two-step withdrawal.

### Withdrawal System

**Two-Step Process:**

1. `withdrawBid()`: Moves losing bid from active bids to pending withdrawals
2. `withdraw()`: Transfers pending withdrawals to user

**Benefits:**

- Prevents reentrancy attacks
- Clear separation of concerns
- Gas-efficient batch withdrawals

## Important Notes

- NFTs are held in escrow by the auction contract during active auctions
- Only the seller can complete an auction
- Auctions below reserve price are automatically cancelled
- Winner's bid is locked until auction completion
- Losing bidders can only withdraw after auction ends

# Security Features

## Built-in Protections

1. **ReentrancyGuard**: Prevents reentrancy attacks on all state-changing functions
2. **Access Control**:
   - Ownable pattern for administrative functions
   - Seller-only auction completion
   - Owner-only fee adjustments
3. **Input Validation**: Comprehensive checks for auction parameters
4. **Two-Step Withdrawals**: Reduces attack surface for fund transfers
5. **Fee Caps**:
   - Platform fee maximum: 2.5%
   - Royalty fee maximum: 5%

## Custom Errors

Gas-efficient error handling with descriptive custom errors:

- `AuctionNft__OnlyOwnerCanList`
- `AuctionNft__BidTooLow`
- `AuctionNft__AuctionNotActive`
- `AuctionNft__SellerCantBid`
- And more...

# Thank you

Let's connect on Twitter: [https://x.com/kumzzyy](https://x.com/kumzzyy)

## Additional Resources

- [Cyfrin Updraft](https://updraft.cyfrin.io/)
- [OpenZeppelin Contracts Documentation](https://docs.openzeppelin.com/contracts/)
- [Foundry Documentation](https://book.getfoundry.sh/)

---

*This project is for educational purposes as part of the Cyfrin Foundry Solidity Course.*

## License

MIT
