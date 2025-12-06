// SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {ERC721URIStorage} from "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";

contract KumzzyNft is ERC721, ERC721URIStorage {
    uint256 private s_tokenCounter;

    mapping(uint256 => address) public nftCreator; // mapping to track the creator of each NFT by tokenId

    event NftMinted(uint256 indexed tokenId, string tokenUri, address indexed creator);

    constructor() ERC721("KumzzyNft", "Kum") {
        s_tokenCounter = 0;
    }

    function mintNft(string memory tokenUri) public returns (uint256) {
        s_tokenCounter++; // increment tokenCounter

        uint256 tokenId = s_tokenCounter; //set tokenId to current tokenCounter identifier

        _safeMint(msg.sender, tokenId);
        _setTokenURI(tokenId, tokenUri); // set the tokenURI metadata for the minted NFT

        nftCreator[tokenId] = msg.sender; // map the tokenId to the creator's address

        emit NftMinted(tokenId, tokenUri, msg.sender);
        return tokenId;
    }

    function tokenURI(uint256 tokenId) public view override(ERC721, ERC721URIStorage) returns (string memory) {
        return super.tokenURI(tokenId);
    }
    // Override supportsInterface - specify both parent contracts

    function supportsInterface(bytes4 interfaceId) public view override(ERC721, ERC721URIStorage) returns (bool) {
        return super.supportsInterface(interfaceId);
    }
}
