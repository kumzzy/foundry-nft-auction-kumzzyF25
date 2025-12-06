// SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {KumzzyNft} from "src/KumzzyNft.sol";

contract KumzzyNftTest is Test {
    event NftMinted(uint256 indexed tokenId, string tokenUri, address indexed creator);

    KumzzyNft kumzzyNft;
    address user = makeAddr("user");
    string private constant PUG_IMAGE_URI =
        "ipfs://bafybeig37ioir76s7mg5oobetncojcm3c3hxasyd4rvid4jqhy4gkaheg4/?filename=0-PUG.json";

    function setUp() public {
        kumzzyNft = new KumzzyNft();
        vm.deal(user, 10 ether);
    }

    function testNameAndSymbolIsCorrect() public view {
        assertEq(keccak256(abi.encode(kumzzyNft.name())), keccak256(abi.encode("KumzzyNft")));
        assertEq(keccak256(abi.encode(kumzzyNft.symbol())), keccak256(abi.encode("Kum")));
    }

    function testMintNft() public {
        vm.prank(user);
        uint256 tokenId = kumzzyNft.mintNft(PUG_IMAGE_URI);

        assertEq(tokenId, 1);
        assertEq(kumzzyNft.ownerOf(tokenId), user);
        assertEq(kumzzyNft.tokenURI(tokenId), PUG_IMAGE_URI);
        assertEq(kumzzyNft.nftCreator(tokenId), user);
        assertEq(kumzzyNft.balanceOf(user), 1);
    }

    function testMintMultipleNfts() public {
        vm.prank(user);
        uint256 firstTokenId = kumzzyNft.mintNft(PUG_IMAGE_URI);
        vm.prank(user);
        uint256 secondTokenId = kumzzyNft.mintNft(PUG_IMAGE_URI);

        assertEq(firstTokenId, 1);
        assertEq(secondTokenId, 2);
        assertEq(kumzzyNft.balanceOf(user), 2);
    }

    function testTokenURIMatches() public {
        vm.prank(user);
        uint256 tokenId = kumzzyNft.mintNft(PUG_IMAGE_URI);

        string memory expectedUri = kumzzyNft.tokenURI(tokenId);
        string memory actualUri = PUG_IMAGE_URI;
        assertEq(keccak256(abi.encode(expectedUri)), keccak256(abi.encode(actualUri)));
    }

    function testEmitMinting() public {
        vm.prank(user);
        vm.expectEmit(true, true, false, true);
        emit NftMinted(1, PUG_IMAGE_URI, user);
        kumzzyNft.mintNft(PUG_IMAGE_URI);
    }

    function testSupportInterface() public view {
        // ERC721 interface ID is 0x80ac58cd
        assertTrue(kumzzyNft.supportsInterface(0x80ac58cd));
        // ERC721Metadata interface ID is 0x5b5e139f
        assertTrue(kumzzyNft.supportsInterface(0x5b5e139f));
    }
}
