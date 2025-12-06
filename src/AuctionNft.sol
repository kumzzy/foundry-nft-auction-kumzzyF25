// SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import {IERC721} from "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

contract AuctionNft is ReentrancyGuard, Ownable {
    error AuctionNft__OnlyOwnerCanList();
    error AuctionNft__ReservePriceMustBeAboveStartPrice();
    error AuctionNft__BuyNowPriceMustBeAboveReservePrice();
    error AuctionNft__AuctionNotActive();
    error AuctionNft__SellerCantBid();
    error AuctionNft__BidTooLow();
    error AuctionNft__AuctionstillActive();
    error AuctionNft__AuctionCompleted();
    error AuctionNft__cantCompleteAuction();
    error Auction__winnerCantWithdrawBid();
    error Auction__NeedsMoreThanZero();
    error Auction__FundsTooLow();
    error Auction__TransferFailed();
    error AuctionNft__MaximumFeesExceeded();
    error AuctionNft__BuyNowPriceNotSetAndMustBeGreaterThanReservePrice();
    error AuctionNft__InsufficientFunds();
    error AuctionNft__SellerCantBuyOwnedNft();

    enum AuctionStatus {
        Active,
        Ended,
        Cancelled
    }

    uint256 private listingCounter;

    uint256 public minAuctionFeeIncrement = 10; // minimum increment percentage for bids must be at least 10% higher than current highest bid
    uint256 public platformFeePercentage = 250; // platform fee percentage (e.g., 250 = 2.5%)
    uint256 public royaltyFeePercentage = 500; // royalty fee percentage (e.g., 500 = 5%)

    IERC721 public nftContract;

    constructor(IERC721 _nftContract) Ownable(msg.sender) {
        nftContract = _nftContract;
    }

    struct Listing {
        address seller; // address of NFT seller
        uint256 tokenId; // NFT token ID
        uint256 startPrice; // starting bid price
        uint256 currentPrice; // highest bid amount so far
        uint256 reservePrice; // minimum price to be met
        uint256 buyNowPrice; // price for immediate purchase
        uint256 startTime; // auction start time
        uint256 endTime; // auction end time
        AuctionStatus status; // current status of the auction
    }

    mapping(uint256 => Listing) public listings; // mapping of auction ID to Listing details
    mapping(uint256 => mapping(address => uint256)) public bids; // mapping of auction ID to bidder address to bid amount
    mapping(uint256 => address) public highestBidders; // mapping of auction ID to highest bidder address
    mapping(uint256 => address) public nftCreator; // mapping of token ID to creator address
    mapping(address => uint256) public pendingWithdrawals;

    event AuctionCreated(
        uint256 indexed listingId,
        address indexed seller,
        uint256 indexed tokenId,
        uint256 startPrice,
        uint256 reservePrice,
        uint256 buyNowPrice,
        uint256 startTime,
        uint256 endTime
    );
    event bidPlaced(uint256 indexed listingId, address indexed bidder, uint256 bidAmount);
    event BuyNowExecuted(uint256 indexed listingId, address indexed buyer, uint256 buyNowPrice);

    function createAuctionListing(
        uint256 tokenId,
        uint256 price,
        uint256 reservePrice,
        uint256 buyNowPrice,
        uint256 durationInSeconds
    ) public returns (uint256) {
        // Implementation for creating an auction listing
        if (nftContract.ownerOf(tokenId) != msg.sender) {
            revert AuctionNft__OnlyOwnerCanList(); // Only the owner can create an auction listing
        }

        if (reservePrice < price) {
            revert AuctionNft__ReservePriceMustBeAboveStartPrice();
        }

        if (buyNowPrice > 0 && reservePrice > buyNowPrice) {
            revert AuctionNft__BuyNowPriceMustBeAboveReservePrice();
        }

        listingCounter++; // Increment listing counter to get new auction ID
        uint256 listingId = listingCounter;

        uint256 startTime = block.timestamp; // Auction starts now
        uint256 endTime = startTime + durationInSeconds; // Auction end time

        listings[listingId] = Listing({
            seller: msg.sender,
            tokenId: tokenId,
            startPrice: price,
            currentPrice: price,
            reservePrice: reservePrice,
            buyNowPrice: buyNowPrice,
            startTime: startTime,
            endTime: endTime,
            status: AuctionStatus.Active
        }); // create new listing details

        nftContract.transferFrom(msg.sender, address(this), tokenId); // transfer NFT to the auction contract for escrow

        emit AuctionCreated(listingId, msg.sender, tokenId, price, reservePrice, buyNowPrice, startTime, endTime);

        return listingId;
    }

    function bid(uint256 listingId) public payable nonReentrant {
        // Implementation for placing a bid on an auction listing

        Listing storage listing = listings[listingId];

        if (!isAuctionActive(listingId)) {
            revert AuctionNft__AuctionNotActive();
        }

        if ((listing.seller) == msg.sender) {
            revert AuctionNft__SellerCantBid();
        }

        uint256 newBid = bids[listingId][msg.sender] + msg.value; // calculates the new total bid amount for the bidder (current bid + new bid)

        uint256 minBid = listing.currentPrice + (listing.currentPrice * minAuctionFeeIncrement) / 100; // calculates minimum required bid based on current price and increment percentage

        if (newBid < minBid) {
            revert AuctionNft__BidTooLow();
        }

        bids[listingId][msg.sender] += msg.value; // records and updates the bidder's total bid amount

        highestBidders[listingId] = msg.sender; // updates the highest bidder for the auction
        listing.currentPrice = newBid; // updates the current highest bid price for the auction

        emit bidPlaced(listingId, msg.sender, newBid);
    }

    function buyNow(uint256 listingId) public payable nonReentrant {
        // Implementation for buying the NFT immediately at the buy now price

        Listing storage listing = listings[listingId];

        if (!isAuctionActive(listingId)) {
            revert AuctionNft__AuctionNotActive();
        }

        if (listing.buyNowPrice <= 0 && listing.buyNowPrice < listing.reservePrice) {
            revert AuctionNft__BuyNowPriceNotSetAndMustBeGreaterThanReservePrice();
        }

        if (listing.seller == msg.sender) {
            revert AuctionNft__SellerCantBuyOwnedNft();
        }

        if (msg.value < listing.buyNowPrice) {
            revert AuctionNft__InsufficientFunds();
        }

        listing.status = AuctionStatus.Ended; // update auction status to Ended

        nftContract.transferFrom(address(this), msg.sender, listing.tokenId);
        _distributeFunds(listingId, msg.sender, listing.buyNowPrice);

        if (msg.value > listing.buyNowPrice) {
            uint256 refund = (msg.value - listing.buyNowPrice);
            _transferFunds(payable(msg.sender), refund);
        }
        emit BuyNowExecuted(listingId, msg.sender, listing.buyNowPrice);
    }

    function completeAuction(uint256 listingId) public nonReentrant {
        // Implementation for completing the auction and transferring NFT to highest bidder

        Listing storage listing = listings[listingId]; // get the listing details

        if (isAuctionActive(listingId)) {
            revert AuctionNft__AuctionstillActive();
        }

        if (listing.status != AuctionStatus.Active) {
            revert AuctionNft__AuctionCompleted();
        }

        address winner = highestBidders[listingId]; // get the highest bidder address

        if (listing.seller != msg.sender) {
            revert AuctionNft__cantCompleteAuction();
        }

        if (winner != address(0) && listing.currentPrice >= listing.reservePrice) {
            uint256 amount = bids[listingId][winner]; // get the winning bid amount
            bids[listingId][winner] = 0;

            nftContract.transferFrom(address(this), winner, listing.tokenId); // transfer NFT to highest bidder
            _distributeFunds(listingId, winner, amount); // distribute funds to seller, platform, and creator
            listing.status = AuctionStatus.Ended; // update auction status to Ended
        } else {
            nftContract.transferFrom(address(this), listing.seller, listing.tokenId); // transfer NFT back to seller
            listing.status = AuctionStatus.Cancelled; // update auction status to Cancelled
        }
    }

    function withdrawBid(uint256 listingId) public nonReentrant {
        // Implementation for withdrawing a bid if the auction si not won
        if (!isAuctionExpired(listingId)) {
            revert AuctionNft__AuctionstillActive();
        }
        if (highestBidders[listingId] == msg.sender) {
            revert Auction__winnerCantWithdrawBid();
        }

        uint256 balance = bids[listingId][msg.sender];
        if (balance <= 0) {
            revert Auction__NeedsMoreThanZero();
        }
        bids[listingId][msg.sender] = 0;
        pendingWithdrawals[msg.sender] += balance;
    }

    function withdraw() public nonReentrant {
        uint256 amount = pendingWithdrawals[msg.sender];
        if (amount <= 0) {
            revert Auction__NeedsMoreThanZero();
        }
        pendingWithdrawals[msg.sender] = 0;
        _transferFunds(payable(msg.sender), amount);
    }

    // view function to check if an auction is active or expired

    function isAuctionActive(uint256 listingId) public view returns (bool) {
        return listings[listingId].status == AuctionStatus.Active && listings[listingId].endTime > block.timestamp;
    } // checks if auction is active based on status and end time

    function isAuctionExpired(uint256 listingId) public view returns (bool) {
        return listings[listingId].endTime <= block.timestamp;
        // checks if auction has expired based on end time
    }

    // internal function

    // this function distributes funds to the seller, platform, and creator after auction completion
    function _distributeFunds(
        uint256 listingId,
        address,
        /*buyer*/
        uint256 amount
    )
        internal
    {
        Listing storage listing = listings[listingId];

        uint256 platformFee = (amount * platformFeePercentage) / 10000; // calculate platform fee
        pendingWithdrawals[owner()] += platformFee;

        address creator = nftCreator[listing.tokenId]; // get the creator address
        uint256 royaltyFee = 0; // initialize royalty fee

        if (creator != listing.seller && creator != address(0)) {
            royaltyFee = (amount * royaltyFeePercentage) / 10000; // calculate royalty fee
            pendingWithdrawals[creator] += royaltyFee;
        }

        uint256 sellerAmount = amount - platformFee - royaltyFee; // calculate seller's final amount
        pendingWithdrawals[listing.seller] += sellerAmount;
    }

    function _transferFunds(address payable to, uint256 amount) internal {
        if (amount == 0) {
            revert Auction__FundsTooLow();
        }

        (bool success,) = to.call{value: amount}("");
        if (!success) {
            revert Auction__TransferFailed();
        }
    }

    // admin function

    function setPlatFormFee(uint256 newFee) public onlyOwner {
        if (newFee > 250) {
            revert AuctionNft__MaximumFeesExceeded(); // maximum platform percentage to set is 2.5%
        }
        platformFeePercentage = newFee;
    }

    function setRoyaltyFee(uint256 newFee) public onlyOwner {
        if (newFee > 500) {
            revert AuctionNft__MaximumFeesExceeded(); // maximum platform percentage to set is 5.0%
        }
        royaltyFeePercentage = newFee;
    }
}
