// SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import {Script} from "forge-std/Script.sol";
import {KumzzyNft} from "src/KumzzyNft.sol";
import {AuctionNft} from "src/AuctionNft.sol";
import {IERC721} from "@openzeppelin/contracts/token/ERC721/IERC721.sol";

contract DeployNft is Script {
    KumzzyNft kumzzyNft;
    AuctionNft auctionNft;

    function run() external returns (AuctionNft, KumzzyNft) {
        vm.startBroadcast();
        kumzzyNft = new KumzzyNft();
        auctionNft = new AuctionNft(IERC721(address(kumzzyNft)));
        vm.stopBroadcast();

        return (auctionNft, kumzzyNft);
    }
}
