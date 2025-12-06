// SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import {Script, console} from "forge-std/Script.sol";
import {KumzzyNft} from "src/KumzzyNft.sol";
import {AuctionNft} from "src/AuctionNft.sol";
import {DevOpsTools} from "foundry-devops/src/DevOpsTools.sol";

contract MintKumzzyNft is Script {
    string private constant PUG_IMAGE_URI =
        "ipfs://bafybeig37ioir76s7mg5oobetncojcm3c3hxasyd4rvid4jqhy4gkaheg4/?filename=0-PUG.json";

    function run() external {
        address mostRecentDeploymentKumzzyNft = DevOpsTools.get_most_recent_deployment("KumzzyNft", block.chainid);

        mintKumzzyNft(mostRecentDeploymentKumzzyNft);
    }

    function mintKumzzyNft(address kumzzyNftAddress) public {
        vm.startBroadcast();
        KumzzyNft(kumzzyNftAddress).mintNft(PUG_IMAGE_URI);
        console.log("Minted Kumzzy NFT with token ID 100");
        vm.stopBroadcast();
    }
}

contract CreateAuction is Script {
    uint256 tokenId = 1;
    uint256 price = 0.01 ether;
    uint256 reservePrice = 0.03 ether;
    uint256 buyNowPrice = 0.07 ether;
    uint256 durationInSeconds = 840 seconds; // 5 minutes

    function run() external {
        address mostRecentDeploymentKumzzyNft = DevOpsTools.get_most_recent_deployment("KumzzyNft", block.chainid);
        address mostRecentDeploymentAuctionNft = DevOpsTools.get_most_recent_deployment("AuctionNft", block.chainid);

        createAuction(mostRecentDeploymentKumzzyNft, mostRecentDeploymentAuctionNft);
    }

    function createAuction(address kumzzyNftAddress, address auctionNftAddress) public returns (uint256) {
        vm.startBroadcast();
        KumzzyNft(kumzzyNftAddress).approve(auctionNftAddress, tokenId);
        console.log("Approved token", tokenId);

        uint256 listingId = AuctionNft(auctionNftAddress)
            .createAuctionListing(tokenId, price, reservePrice, buyNowPrice, durationInSeconds);
        console.log("Created Auction with listing ID:", listingId);
        vm.stopBroadcast();
        return listingId;
    }
}

contract PlaceBid is Script {
    uint256 listingId = 1;
    uint256 bidAmount = 0.05 ether;

    function run() external {
        address mostRecentDeploymentAuctionNft = DevOpsTools.get_most_recent_deployment("AuctionNft", block.chainid);

        placeBid(mostRecentDeploymentAuctionNft);
    }

    function placeBid(address auctionNftAddress) public {
        vm.startBroadcast();
        AuctionNft(auctionNftAddress).bid{value: bidAmount}(listingId);
        console.log("Placed bid of", bidAmount, "on listing ID:", listingId);
        vm.stopBroadcast();
    }
}

contract BuyNowOnContract is Script {
    uint256 listingId = 1;
    uint256 buyNowPrice = 0.07 ether;

    function run() external {
        address mostRecentDeploymentAuctionNft = DevOpsTools.get_most_recent_deployment("AuctionNft", block.chainid);

        buyNowOnContract(mostRecentDeploymentAuctionNft);
    }

    function buyNowOnContract(address auctionNftAddress) public {
        vm.startBroadcast();
        AuctionNft(auctionNftAddress).buyNow{value: buyNowPrice}(listingId);
        console.log("Bought now on listing ID:", listingId);
        vm.stopBroadcast();
    }
}

contract CompleteAuction is Script {
    uint256 listingId = 1;

    function run() external {
        address mostRecentDeploymentAuctionNft = DevOpsTools.get_most_recent_deployment("AuctionNft", block.chainid);

        completeAuction(mostRecentDeploymentAuctionNft);
    }

    function completeAuction(address auctionNftAddress) public {
        vm.startBroadcast();
        AuctionNft(auctionNftAddress).completeAuction(listingId);
        console.log("Completed auction for listing ID:", listingId);
        vm.stopBroadcast();
    }
}

contract WithdrawBidsOnContract is Script {
    uint256 listingId = 1;

    function run() external {
        address mostRecentDeploymentAuctionNft = DevOpsTools.get_most_recent_deployment("AuctionNft", block.chainid);

        withdrawBidsOnContract(mostRecentDeploymentAuctionNft);
    }

    function withdrawBidsOnContract(address auctionNftAddress) public {
        vm.startBroadcast();
        AuctionNft(auctionNftAddress).withdrawBid(listingId);
        console.log("Withdrew bid for listing ID:", listingId);
        vm.stopBroadcast();
    }
}

contract WithdrawOnContract is Script {
    function run() external {
        address mostRecentDeploymentAuctionNft = DevOpsTools.get_most_recent_deployment("AuctionNft", block.chainid);

        withdrawOnContract(mostRecentDeploymentAuctionNft);
    }

    function withdrawOnContract(address auctionNftAddress) public {
        vm.startBroadcast();
        AuctionNft(auctionNftAddress).withdraw();
        console.log("Withdrew funds from contract");
        vm.stopBroadcast();
    }
}
