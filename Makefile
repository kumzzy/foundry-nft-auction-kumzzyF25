-include .env

.PHONY: all test clean deploy fund help install snapshot format anvil deploy-anvil deploy-sepolia

build:; forge build

test:; forge test

install:; forge install cyfrin/foundry-devops && forge install smartcontractkit/chainlink-brownie-contracts@1.1.1 && forge install foundry-rs/forge-std@v1.8.2 && forge install openzeppelin/openzeppelin-contracts

deploy-anvil:
	@echo "Deploying to Anvil..."
	@forge script script/DeployNft.s.sol:DeployNft --rpc-url $(ANVIL_RPC_URL) --private-key $(DEFAULT_ANVIL_KEY) --broadcast

deploy-sepolia:
	@echo "Deploying to Sepolia..."
	@forge script script/DeployNft.s.sol:DeployNft --rpc-url $(SEPOLIA_RPC_URL) --account $(ACCOUNT_NAME) --broadcast --verify --etherscan-api-key $(ETHERSCAN_API_KEY) -vvvv

mint-anvil:
	@echo "Minting NFT on Anvil..."
	@forge script script/Interactions.s.sol:MintKumzzyNft --rpc-url $(ANVIL_RPC_URL) --private-key $(DEFAULT_ANVIL_KEY) --broadcast

create-auction-anvil:
	@echo "Creating auction on Anvil..."
	@forge script script/Interactions.s.sol:CreateAuction --rpc-url $(ANVIL_RPC_URL) --private-key $(DEFAULT_ANVIL_KEY) --broadcast

place-bid-anvil:
	@echo "Placing bid on Anvil..."
	@forge script script/Interactions.s.sol:PlaceBid --rpc-url $(ANVIL_RPC_URL) --private-key $(DEFAULT_ANVIL_KEY2) --broadcast

buy-now-anvil:
	@echo "Buying now on Anvil..."
	@forge script script/Interactions.s.sol:BuyNowOnContract --rpc-url $(ANVIL_RPC_URL) --private-key 0x59c6995e998f97a5a0044966f0945389dc9e86dae88c7a8412f4603b6b78690d --broadcast

complete-auction-anvil:
	@echo "Completing auction on Anvil..."
	@forge script script/Interactions.s.sol:CompleteAuction --rpc-url $(ANVIL_RPC_URL) --private-key $(DEFAULT_ANVIL_KEY) --broadcast

withdraw-bid-anvil:
	@echo "Withdrawing bid on Anvil..."
	@forge script script/Interactions.s.sol:WithdrawBidsOnContract --rpc-url $(ANVIL_RPC_URL) --private-key $(DEFAULT_ANVIL_KEY) --broadcast

withdraw-anvil:
	@echo "Withdrawing funds on Anvil..."
	@forge script script/Interactions.s.sol:WithdrawOnContract --rpc-url $(ANVIL_RPC_URL) --private-key $(DEFAULT_ANVIL_KEY) --broadcast

###############################
# Interactions - Sepolia
###############################

mint-sepolia:
	@echo "Minting NFT on Sepolia..."
	@forge script script/Interactions.s.sol:MintKumzzyNft --rpc-url $(SEPOLIA_RPC_URL) --account $(ACCOUNT_NAME) --broadcast

create-auction-sepolia:
	@echo "Creating auction on Sepolia..."
	@forge script script/Interactions.s.sol:CreateAuction --rpc-url $(SEPOLIA_RPC_URL) --account $(ACCOUNT_NAME) --broadcast

place-bid-sepolia:
	@echo "Placing bid on Sepolia..."
	@forge script script/Interactions.s.sol:PlaceBid --rpc-url $(SEPOLIA_RPC_URL) --account $(ACCOUNT2) --broadcast

buy-now-sepolia:
	@echo "Buying now on Sepolia..."
	@forge script script/Interactions.s.sol:BuyNowOnContract --rpc-url $(SEPOLIA_RPC_URL) --account $(ACCOUNT2) --broadcast

complete-auction-sepolia:
	@echo "Completing auction on Sepolia..."
	@forge script script/Interactions.s.sol:CompleteAuction --rpc-url $(SEPOLIA_RPC_URL) --account $(ACCOUNT_NAME) --broadcast

withdraw-bid-sepolia:
	@echo "Withdrawing bid on Sepolia..."
	@forge script script/Interactions.s.sol:WithdrawBidsOnContract --rpc-url $(SEPOLIA_RPC_URL) --account $(ACCOUNT2) --broadcast

withdraw-sepolia:
	@echo "Withdrawing funds on Sepolia..."
	@forge script script/Interactions.s.sol:WithdrawOnContract --rpc-url $(SEPOLIA_RPC_URL) --account $(ACCOUNT2) --broadcast

	