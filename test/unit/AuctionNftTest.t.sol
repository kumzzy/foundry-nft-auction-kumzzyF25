// SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import {Test, console} from "forge-std/Test.sol";
import {AuctionNft} from "src/AuctionNft.sol";
import {KumzzyNft} from "src/KumzzyNft.sol";
import {DeployNft} from "script/DeployNft.s.sol";

contract AuctionNftTest is Test {
    uint256 constant STARTING_BALANCE = 100 ether;
    uint256 constant START_PRICE = 1 ether;
    uint256 constant RESERVE_PRICE = 5 ether;
    uint256 constant BUY_NOW_PRICE = 10 ether;
    uint256 constant DURATION_TIME = 5 minutes;

    string private constant PUG_IMAGE_URI =
        "ipfs://bafybeig37ioir76s7mg5oobetncojcm3c3hxasyd4rvid4jqhy4gkaheg4/?filename=0-PUG.json";
    AuctionNft auctionNft;
    KumzzyNft kumzzyNft;
    address user = makeAddr("user");
    address bidder1 = makeAddr("bidder1");
    address bidder2 = makeAddr("bidder2");
    address bidder3 = makeAddr("bidder3");

    uint256 tokenId = 1;
    uint256 price = START_PRICE;
    uint256 reservePrice = RESERVE_PRICE;
    uint256 buyNowPrice = BUY_NOW_PRICE;
    uint256 durationInSeconds = DURATION_TIME;

    event bidPlaced(uint256 indexed listingId, address indexed bidder1, uint256 bidAmount);

    modifier mintAndApproveNft() {
        vm.startPrank(user);
        kumzzyNft.mintNft(PUG_IMAGE_URI);
        kumzzyNft.approve(address(auctionNft), 1);
        vm.stopPrank();
        _;
    }

    function setUp() public {
        DeployNft deployer = new DeployNft();
        (auctionNft, kumzzyNft) = deployer.run();
        vm.deal(user, STARTING_BALANCE);
        vm.deal(bidder1, STARTING_BALANCE);
        vm.deal(bidder2, STARTING_BALANCE);
        vm.deal(bidder3, STARTING_BALANCE);
    }

    function testCreateAuctionListing() public mintAndApproveNft {
        vm.startPrank(user);
        uint256 listingId =
            auctionNft.createAuctionListing(tokenId, price, reservePrice, buyNowPrice, durationInSeconds);

        (
            address seller,
            uint256 listedTokenId,
            uint256 startPrice,
            uint256 currentPrice,
            uint256 listedReservePrice,
            uint256 listedBuyNowPrice,
            uint256 startTime,,
            AuctionNft.AuctionStatus status
        ) = auctionNft.listings(listingId);

        assertEq(seller, user);
        assertEq(listedTokenId, tokenId);
        assertEq(startPrice, price);
        assertEq(currentPrice, price);
        assertEq(listedReservePrice, reservePrice);
        assertEq(listedBuyNowPrice, buyNowPrice);
        assertEq(startTime, block.timestamp);
        assertEq(listingId, 1);
        assert(status == AuctionNft.AuctionStatus.Active);
        assertEq(kumzzyNft.ownerOf(tokenId), address(auctionNft));

        console.log("Auction listing created successfully with ID:", listingId);
        console.log("Seller:", seller);
        console.log("Token ID:", listedTokenId);
        console.log("Start Price:", startPrice);
        console.log("Reserve Price:", listedReservePrice);
        console.log("Buy Now Price:", listedBuyNowPrice);
        console.log("Start Time:", startTime);
        vm.stopPrank();
    }

    function testOnlySellerCanCreateAuction() public mintAndApproveNft {
        vm.startPrank(bidder1);
        vm.expectRevert(AuctionNft.AuctionNft__OnlyOwnerCanList.selector);
        auctionNft.createAuctionListing(tokenId, price, reservePrice, buyNowPrice, durationInSeconds);
        vm.stopPrank();
    }

    function testCreateAuctionWithoutApproval() public {
        vm.startPrank(user);
        kumzzyNft.mintNft(PUG_IMAGE_URI);
        vm.expectRevert(); // expect revert due to lack of approval
        auctionNft.createAuctionListing(tokenId, price, reservePrice, buyNowPrice, durationInSeconds);
        vm.stopPrank();
    }

    function testCantCreateAuctionNftIfReservePriceIsBelowStartPrice() public mintAndApproveNft {
        vm.startPrank(user);
        vm.expectRevert(AuctionNft.AuctionNft__ReservePriceMustBeAboveStartPrice.selector);
        auctionNft.createAuctionListing(tokenId, price, price - 0.5 ether, buyNowPrice, durationInSeconds);
        vm.stopPrank();
    }

    function testCantCreateAuctionNftIfBuyNowPriceIsBelowReservePrice() public mintAndApproveNft {
        vm.startPrank(user);
        vm.expectRevert(AuctionNft.AuctionNft__BuyNowPriceMustBeAboveReservePrice.selector);
        auctionNft.createAuctionListing(tokenId, price, reservePrice, reservePrice - 1 ether, durationInSeconds);
        vm.stopPrank();
    }

    // bid functions tests

    function testBidderPlaceBidSuccessfully() public mintAndApproveNft {
        vm.prank(user);

        uint256 listingId =
            auctionNft.createAuctionListing(tokenId, price, reservePrice, buyNowPrice, durationInSeconds);

        vm.prank(bidder1);
        uint256 bidAmount = 2 ether;
        auctionNft.bid{value: bidAmount}(listingId);
        console.log("Bid placed successfully by bidder1");
        assertEq(auctionNft.bids(listingId, bidder1), bidAmount);
        console.log("Bidder1 placed a bid of:", bidAmount);
        assertEq(auctionNft.highestBidders(listingId), bidder1);
        (,,, uint256 currentPrice,,,,,) = auctionNft.listings(listingId);
        console.log("Current highest bid is:", currentPrice);
        assertEq(currentPrice, bidAmount);
    }

    function testMultipleBid() public mintAndApproveNft {
        vm.prank(user);
        uint256 bidAmount = 3 ether;

        uint256 listingId =
            auctionNft.createAuctionListing(tokenId, price, reservePrice, buyNowPrice, durationInSeconds);

        vm.prank(bidder1);
        auctionNft.bid{value: bidAmount}(listingId);
        console.log("Bid placed successfully by bidder1");

        vm.prank(bidder2);
        auctionNft.bid{value: bidAmount + 1 ether}(listingId);
        console.log("Bid placed successfully by bidder2");

        vm.prank(bidder3);
        auctionNft.bid{value: bidAmount + 4 ether}(listingId);
        console.log("Bid placed successfully by bidder3");

        assertEq(auctionNft.highestBidders(listingId), bidder3);
        assertEq(auctionNft.bids(listingId, bidder1), bidAmount);
        assertEq(auctionNft.bids(listingId, bidder2), bidAmount + 1 ether);
        assertEq(auctionNft.bids(listingId, bidder3), bidAmount + 4 ether);

        (,,, uint256 currentPrice,,,,,) = auctionNft.listings(listingId);
        assertEq(currentPrice, bidAmount + 4 ether);
    }

    function testBidShouldFailIfBidIsBelowCurrentPrice() public mintAndApproveNft {
        vm.prank(user);
        uint256 listingId =
            auctionNft.createAuctionListing(tokenId, price, reservePrice, buyNowPrice, durationInSeconds);

        vm.prank(bidder1);
        uint256 bidAmount = 3 ether;
        auctionNft.bid{value: bidAmount}(listingId);
        console.log("Bid placed successfully by bidder1");

        vm.prank(bidder2);
        vm.expectRevert(AuctionNft.AuctionNft__BidTooLow.selector);
        auctionNft.bid{value: bidAmount}(listingId);
        console.log("Bid by bidder2 failed as expected due to low bid amount");
    }

    function testSellerCantBid() public mintAndApproveNft {
        vm.prank(user);
        uint256 listingId =
            auctionNft.createAuctionListing(tokenId, price, reservePrice, buyNowPrice, durationInSeconds);

        vm.prank(user);
        uint256 bidAmount = 3 ether;
        vm.expectRevert(AuctionNft.AuctionNft__SellerCantBid.selector);
        auctionNft.bid{value: bidAmount}(listingId);
    }

    function testBidShouldFailIFuctionIsInactive() public mintAndApproveNft {
        vm.prank(user);
        uint256 listingId =
            auctionNft.createAuctionListing(tokenId, price, reservePrice, buyNowPrice, durationInSeconds);

        // Fast forward time to after the auction duration
        vm.warp(block.timestamp + durationInSeconds + 1);

        vm.prank(bidder1);
        uint256 bidAmount = 3 ether;
        vm.expectRevert(AuctionNft.AuctionNft__AuctionNotActive.selector);
        auctionNft.bid{value: bidAmount}(listingId);
        console.log("Bid by bidder1 failed as expected due to inactive auction");
    }

    function testExpectEmitBid() public mintAndApproveNft {
        vm.prank(user);
        uint256 listingId =
            auctionNft.createAuctionListing(tokenId, price, reservePrice, buyNowPrice, durationInSeconds);

        uint256 bidAmount = 3 ether;

        vm.expectEmit(true, true, false, true);
        emit bidPlaced(listingId, bidder1, bidAmount);

        vm.prank(bidder1);
        auctionNft.bid{value: bidAmount}(listingId);
    }

    // buyNow testing

    function testUserCanBuyNftInstantly() public mintAndApproveNft {
        vm.prank(user);
        uint256 listingId =
            auctionNft.createAuctionListing(tokenId, price, reservePrice, buyNowPrice, durationInSeconds);

        vm.prank(bidder1);
        auctionNft.buyNow{value: buyNowPrice}(listingId);

        assertEq(kumzzyNft.ownerOf(tokenId), bidder1);
        (,,,,,,,, AuctionNft.AuctionStatus status) = auctionNft.listings(listingId);
        assert(status == AuctionNft.AuctionStatus.Ended);
        console.log("Bidder1 successfully bought the NFT instantly using buyNow feature");
    }

    function testBuyNowFailsIfBidderAmountIsLow() public mintAndApproveNft {
        vm.prank(user);
        uint256 listingId =
            auctionNft.createAuctionListing(tokenId, price, reservePrice, buyNowPrice, durationInSeconds);

        vm.prank(bidder1);
        vm.expectRevert(AuctionNft.AuctionNft__InsufficientFunds.selector);
        auctionNft.buyNow{value: 2 ether}(listingId);
        console.log("BuyNow by bidder1 failed as expected due to insufficient funds");
    }

    function testSellerCantUseBuyNow() public mintAndApproveNft {
        vm.prank(user);
        uint256 listingId =
            auctionNft.createAuctionListing(tokenId, price, reservePrice, buyNowPrice, durationInSeconds);

        vm.prank(user);
        vm.expectRevert(AuctionNft.AuctionNft__SellerCantBuyOwnedNft.selector);
        auctionNft.buyNow{value: buyNowPrice}(listingId);
        console.log("BuyNow by seller failed as expected");
    }

    function testBuyNowFailsIfAuctionIsInactive() public mintAndApproveNft {
        vm.prank(user);
        uint256 listingId =
            auctionNft.createAuctionListing(tokenId, price, reservePrice, buyNowPrice, durationInSeconds);

        // Fast forward time to after the auction duration
        vm.warp(block.timestamp + durationInSeconds + 1);

        vm.prank(bidder1);
        vm.expectRevert(AuctionNft.AuctionNft__AuctionNotActive.selector);
        auctionNft.buyNow{value: buyNowPrice}(listingId);
        console.log("BuyNow by bidder1 failed as expected due to inactive auction");
    }

    function testUserGetRefundsIfTheyPayExcess() public mintAndApproveNft {
        vm.prank(user);
        uint256 listingId =
            auctionNft.createAuctionListing(tokenId, price, reservePrice, buyNowPrice, durationInSeconds);

        uint256 excessAmount = 2 ether;
        vm.prank(bidder1);
        uint256 bidderStartingBalance = bidder1.balance;
        auctionNft.buyNow{value: buyNowPrice + excessAmount}(listingId);

        uint256 remainingBalance = bidder1.balance;

        assertEq(bidderStartingBalance - remainingBalance, buyNowPrice);
    }

    // Complete Auction test

    function testCompleteAuctionWithWinner() public mintAndApproveNft {
        vm.prank(user);
        uint256 listingId =
            auctionNft.createAuctionListing(tokenId, price, reservePrice, buyNowPrice, durationInSeconds);

        uint256 bidAmount = 3 ether;

        vm.prank(bidder1);
        auctionNft.bid{value: bidAmount}(listingId);

        vm.prank(bidder2);
        auctionNft.bid{value: bidAmount + 3 ether}(listingId);

        vm.prank(bidder3);
        auctionNft.bid{value: bidAmount + 5 ether}(listingId);

        // Fast forward time to after the auction duration
        vm.warp(block.timestamp + durationInSeconds + 1);

        vm.prank(user);
        auctionNft.completeAuction(listingId);

        assertEq(kumzzyNft.ownerOf(tokenId), bidder3);

        (,,,,,,,, AuctionNft.AuctionStatus status) = auctionNft.listings(listingId);
        assert(status == AuctionNft.AuctionStatus.Ended);
    }

    function testCompleteAuctionRevertsIfReservePriceIsNotMet() public mintAndApproveNft {
        vm.prank(user);
        uint256 listingId =
            auctionNft.createAuctionListing(tokenId, price, reservePrice, buyNowPrice, durationInSeconds);

        uint256 bidAmount = 2 ether;

        vm.prank(bidder1);
        auctionNft.bid{value: bidAmount}(listingId);

        vm.prank(bidder2);
        auctionNft.bid{value: bidAmount + 1 ether}(listingId);

        vm.prank(bidder3);
        auctionNft.bid{value: bidAmount + 2 ether}(listingId);

        // Fast forward time to after the auction duration
        vm.warp(block.timestamp + durationInSeconds + 1);

        vm.prank(user);
        auctionNft.completeAuction(listingId);

        assertEq(kumzzyNft.ownerOf(tokenId), user);

        (,,,,,,,, AuctionNft.AuctionStatus status) = auctionNft.listings(listingId);
        assert(status == AuctionNft.AuctionStatus.Cancelled);
    }

    function testCompleteAuctionRevertsIfUserDidntCallFunction() public mintAndApproveNft {
        vm.prank(user);
        uint256 listingId =
            auctionNft.createAuctionListing(tokenId, price, reservePrice, buyNowPrice, durationInSeconds);

        uint256 bidAmount = 3 ether;

        vm.prank(bidder1);
        auctionNft.bid{value: bidAmount}(listingId);

        vm.prank(bidder2);
        auctionNft.bid{value: bidAmount + 1 ether}(listingId);

        vm.prank(bidder3);
        auctionNft.bid{value: bidAmount + 3 ether}(listingId);

        // Fast forward time to after the auction duration
        vm.warp(block.timestamp + durationInSeconds + 1);

        vm.prank(bidder1);
        vm.expectRevert(AuctionNft.AuctionNft__cantCompleteAuction.selector);
        auctionNft.completeAuction(listingId);
    }

    function testCantCompleteAuctionIfAuctionActive() public mintAndApproveNft {
        vm.prank(user);
        uint256 listingId =
            auctionNft.createAuctionListing(tokenId, price, reservePrice, buyNowPrice, durationInSeconds);

        uint256 bidAmount = 3 ether;

        vm.prank(bidder1);
        auctionNft.bid{value: bidAmount}(listingId);

        vm.prank(bidder2);
        auctionNft.bid{value: bidAmount + 3 ether}(listingId);

        vm.prank(bidder3);
        auctionNft.bid{value: bidAmount + 5 ether}(listingId);

        vm.prank(user);
        vm.expectRevert(AuctionNft.AuctionNft__AuctionstillActive.selector);
        auctionNft.completeAuction(listingId);
    }

    function testCantCallCompleteAuctiionIfCompleted() public mintAndApproveNft {
        vm.prank(user);
        uint256 listingId =
            auctionNft.createAuctionListing(tokenId, price, reservePrice, buyNowPrice, durationInSeconds);

        uint256 bidAmount = 3 ether;

        vm.prank(bidder1);
        auctionNft.bid{value: bidAmount}(listingId);

        vm.prank(bidder2);
        auctionNft.bid{value: bidAmount + 3 ether}(listingId);

        // Fast forward time to after the auction duration
        vm.warp(block.timestamp + durationInSeconds + 1);

        vm.prank(user);
        auctionNft.completeAuction(listingId);

        assertEq(kumzzyNft.ownerOf(tokenId), bidder2);

        (,,,,,,,, AuctionNft.AuctionStatus status) = auctionNft.listings(listingId);
        assert(status == AuctionNft.AuctionStatus.Ended);

        vm.prank(user);
        vm.expectRevert(AuctionNft.AuctionNft__AuctionCompleted.selector);
        auctionNft.completeAuction(listingId);
    }

    function testCantCallCompleteAuctionIfCompleted() public mintAndApproveNft {
        vm.prank(user);
        uint256 listingId =
            auctionNft.createAuctionListing(tokenId, price, reservePrice, buyNowPrice, durationInSeconds);

        uint256 bidAmount = 2 ether;

        vm.prank(bidder1);
        auctionNft.bid{value: bidAmount}(listingId);

        vm.prank(bidder2);
        auctionNft.bid{value: bidAmount + 1 ether}(listingId);

        vm.prank(bidder3);
        auctionNft.bid{value: bidAmount + 2 ether}(listingId);

        // Fast forward time to after the auction duration
        vm.warp(block.timestamp + durationInSeconds + 1);

        vm.prank(user);
        auctionNft.completeAuction(listingId);

        assertEq(kumzzyNft.ownerOf(tokenId), user);

        (,,,,,,,, AuctionNft.AuctionStatus status) = auctionNft.listings(listingId);
        assert(status == AuctionNft.AuctionStatus.Cancelled);

        vm.prank(user);
        vm.expectRevert(AuctionNft.AuctionNft__AuctionCompleted.selector);
        auctionNft.completeAuction(listingId);
    }

    // WITHDRAW BID & WITHDRAWAL

    function testWithdrawBids() public mintAndApproveNft {
        vm.prank(user);
        uint256 listingId =
            auctionNft.createAuctionListing(tokenId, price, reservePrice, buyNowPrice, durationInSeconds);

        uint256 bidAmount = 2 ether;

        vm.prank(bidder1);
        auctionNft.bid{value: bidAmount}(listingId);

        vm.prank(bidder2);
        auctionNft.bid{value: bidAmount + 2 ether}(listingId);

        vm.prank(bidder3);
        auctionNft.bid{value: bidAmount + 4 ether}(listingId);

        // Fast forward time to after the auction duration
        vm.warp(block.timestamp + durationInSeconds + 1);

        vm.prank(user);
        auctionNft.completeAuction(listingId);

        assertEq(kumzzyNft.ownerOf(tokenId), bidder3);

        (,,,,,,,, AuctionNft.AuctionStatus status) = auctionNft.listings(listingId);
        assert(status == AuctionNft.AuctionStatus.Ended);

        vm.prank(bidder1);
        uint256 balanceBefore = bidder1.balance;
        console.log("Bidder1 balance before withdraw:", balanceBefore);
        auctionNft.withdrawBid(listingId);
        console.log("Bidder1 withdrew their bid");

        vm.prank(bidder2);
        uint256 balanceBefore2 = bidder2.balance;
        console.log("Bidder2 balance before withdraw:", balanceBefore2);
        auctionNft.withdrawBid(listingId);
        console.log("Bidder2 withdrew their bid");

        vm.prank(bidder1);
        auctionNft.withdraw();
        uint256 balanceAfter = bidder1.balance;
        console.log("Bidder1 balance after withdraw:", balanceAfter);

        vm.prank(bidder2);
        auctionNft.withdraw();
        uint256 balanceAfter2 = bidder2.balance;
        console.log("Bidder2 balance after withdraw:", balanceAfter2);

        vm.prank(user);
        uint256 userBalanceBefore = user.balance;
        console.log("User balance before withdraw:", userBalanceBefore);
        auctionNft.withdraw();
        uint256 userBalanceAfter = user.balance;
        console.log("User balance after withdraw:", userBalanceAfter);

        assertEq(balanceAfter, balanceBefore + bidAmount);
        assertEq(balanceAfter2, balanceBefore2 + bidAmount + 2 ether);
        assertGt(userBalanceAfter, userBalanceBefore);
        assertEq(kumzzyNft.ownerOf(tokenId), bidder3);
    }

    function testHighestBidderCantWithdrawBids() public mintAndApproveNft {
        vm.prank(user);
        uint256 listingId =
            auctionNft.createAuctionListing(tokenId, price, reservePrice, buyNowPrice, durationInSeconds);

        uint256 bidAmount = 2 ether;

        vm.prank(bidder1);
        auctionNft.bid{value: bidAmount}(listingId);

        vm.prank(bidder2);
        auctionNft.bid{value: bidAmount + 2 ether}(listingId);

        vm.prank(bidder3);
        auctionNft.bid{value: bidAmount + 4 ether}(listingId);

        // Fast forward time to after the auction duration
        vm.warp(block.timestamp + durationInSeconds + 1);

        vm.prank(user);
        auctionNft.completeAuction(listingId);

        assertEq(kumzzyNft.ownerOf(tokenId), bidder3);

        (,,,,,,,, AuctionNft.AuctionStatus status) = auctionNft.listings(listingId);
        assert(status == AuctionNft.AuctionStatus.Ended);

        vm.prank(bidder3);
        vm.expectRevert(AuctionNft.Auction__winnerCantWithdrawBid.selector);
        auctionNft.withdrawBid(listingId);
    }

    function testWithdrawBidsRevertIfAuctionStillActive() public mintAndApproveNft {
        vm.prank(user);
        uint256 listingId =
            auctionNft.createAuctionListing(tokenId, price, reservePrice, buyNowPrice, durationInSeconds);

        uint256 bidAmount = 2 ether;

        vm.prank(bidder1);
        auctionNft.bid{value: bidAmount}(listingId);

        vm.prank(bidder2);
        auctionNft.bid{value: bidAmount + 2 ether}(listingId);

        vm.prank(bidder3);
        auctionNft.bid{value: bidAmount + 4 ether}(listingId);

        vm.prank(bidder2);
        vm.expectRevert(AuctionNft.AuctionNft__AuctionstillActive.selector);
        auctionNft.withdrawBid(listingId);
    }

    function testCantWithdrawBidsIfZeroBalance() public mintAndApproveNft {
        vm.prank(user);
        uint256 listingId =
            auctionNft.createAuctionListing(tokenId, price, reservePrice, buyNowPrice, durationInSeconds);

        uint256 bidAmount = 2 ether;

        vm.prank(bidder1);
        auctionNft.bid{value: bidAmount}(listingId);

        vm.prank(bidder2);
        auctionNft.bid{value: bidAmount + 2 ether}(listingId);

        vm.prank(bidder3);
        auctionNft.bid{value: bidAmount + 4 ether}(listingId);

        // Fast forward time to after the auction duration
        vm.warp(block.timestamp + durationInSeconds + 1);

        vm.prank(user);
        auctionNft.completeAuction(listingId);

        assertEq(kumzzyNft.ownerOf(tokenId), bidder3);

        (,,,,,,,, AuctionNft.AuctionStatus status) = auctionNft.listings(listingId);
        assert(status == AuctionNft.AuctionStatus.Ended);

        vm.prank(bidder1);
        uint256 balanceBefore = bidder1.balance;
        console.log("Bidder1 balance before withdraw:", balanceBefore);
        auctionNft.withdrawBid(listingId);
        console.log("Bidder1 withdrew their bid");

        vm.prank(bidder1);
        vm.expectRevert(AuctionNft.Auction__NeedsMoreThanZero.selector);
        auctionNft.withdrawBid(listingId);
    }

    function testCantWithdrawZeroBalance() public mintAndApproveNft {
        vm.prank(user);
        uint256 listingId =
            auctionNft.createAuctionListing(tokenId, price, reservePrice, buyNowPrice, durationInSeconds);

        uint256 bidAmount = 2 ether;

        vm.prank(bidder1);
        auctionNft.bid{value: bidAmount}(listingId);

        vm.prank(bidder2);
        auctionNft.bid{value: bidAmount + 2 ether}(listingId);

        vm.prank(bidder3);
        auctionNft.bid{value: bidAmount + 4 ether}(listingId);

        // Fast forward time to after the auction duration
        vm.warp(block.timestamp + durationInSeconds + 1);

        vm.prank(user);
        auctionNft.completeAuction(listingId);

        assertEq(kumzzyNft.ownerOf(tokenId), bidder3);

        (,,,,,,,, AuctionNft.AuctionStatus status) = auctionNft.listings(listingId);
        assert(status == AuctionNft.AuctionStatus.Ended);

        vm.prank(bidder1);
        uint256 balanceBefore = bidder1.balance;
        console.log("Bidder1 balance before withdraw:", balanceBefore);
        auctionNft.withdrawBid(listingId);
        console.log("Bidder1 withdrew their bid");

        vm.prank(bidder1);
        auctionNft.withdraw();
        uint256 balanceAfter = bidder1.balance;
        console.log("Bidder1 balance after withdraw:", balanceAfter);

        vm.prank(bidder1);
        vm.expectRevert(AuctionNft.Auction__NeedsMoreThanZero.selector);
        auctionNft.withdraw();
    }

    // ADMIN ROLE TESTING

    function testSetPlatformFee() public {
        vm.prank(auctionNft.owner());
        auctionNft.setPlatFormFee(250);
        assertEq(auctionNft.platformFeePercentage(), 250);
    }

    function testCannotSetPlatformFeeAboveMax() public {
        vm.prank(auctionNft.owner());
        vm.expectRevert(AuctionNft.AuctionNft__MaximumFeesExceeded.selector);
        auctionNft.setPlatFormFee(300);
    }

    function testSetRoyaltyFee() public {
        vm.prank(auctionNft.owner());
        auctionNft.setRoyaltyFee(400);
        assertEq(auctionNft.royaltyFeePercentage(), 400);
    }

    function testCannotSetRoyaltyFeeAboveMax() public {
        vm.prank(auctionNft.owner());
        vm.expectRevert(AuctionNft.AuctionNft__MaximumFeesExceeded.selector);
        auctionNft.setRoyaltyFee(600);
    }

    // internal function test

    function testFeeDistribution() public mintAndApproveNft {
        vm.prank(user);
        uint256 listingId =
            auctionNft.createAuctionListing(tokenId, price, reservePrice, buyNowPrice, durationInSeconds);

        uint256 bidAmount = 2 ether;

        vm.prank(bidder1);
        auctionNft.bid{value: bidAmount}(listingId);

        vm.prank(bidder2);
        auctionNft.bid{value: bidAmount + 2 ether}(listingId);

        vm.prank(bidder3);
        auctionNft.bid{value: bidAmount + 4 ether}(listingId);

        // Fast forward time to after the auction duration
        vm.warp(block.timestamp + durationInSeconds + 1);

        vm.prank(user);
        auctionNft.completeAuction(listingId);

        assertEq(kumzzyNft.ownerOf(tokenId), bidder3);

        // Check pending withdrawals
        uint256 platformFee = ((bidAmount + 4 ether) * 250) / 10000; // 2.5%
        uint256 royaltyFee = ((bidAmount + 4 ether) * 500) / 10000; // 5%
        uint256 sellerAmount = (bidAmount + 4 ether) - platformFee - royaltyFee;

        assertEq(auctionNft.pendingWithdrawals(auctionNft.owner()), platformFee);
        assertEq(auctionNft.pendingWithdrawals(user), sellerAmount + royaltyFee); // user is both seller and creator
    }

    function testIsAuctionActiveAndExpired() public mintAndApproveNft {
        vm.prank(user);
        uint256 listingId =
            auctionNft.createAuctionListing(tokenId, price, reservePrice, buyNowPrice, durationInSeconds);

        // Auction should be active initially
        assertTrue(auctionNft.isAuctionActive(listingId));
        assertFalse(auctionNft.isAuctionExpired(listingId));

        // Warp to just before end time
        vm.warp(block.timestamp + durationInSeconds - 1);
        assertTrue(auctionNft.isAuctionActive(listingId));
        assertFalse(auctionNft.isAuctionExpired(listingId));

        // Warp past end time
        vm.warp(block.timestamp + 1 days);
        assertFalse(auctionNft.isAuctionActive(listingId));
        assertTrue(auctionNft.isAuctionExpired(listingId));
    }
}
