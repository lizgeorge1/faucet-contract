// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

import {Initializable} from "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import {OwnableUpgradeable} from "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

/// @notice UUPS-upgradeable multi-token faucet contract
/// @dev Users can claim supported tokens by specifying token address
contract FaucetUpgradeable is Initializable, UUPSUpgradeable, OwnableUpgradeable {
    // Token configuration
    struct TokenInfo {
        bool enabled;
        uint256 claimAmount;
        uint8 decimals;
    }

    // Mapping of token address => token info
    mapping(address => TokenInfo) public tokens;

    // Track supported tokens for enumeration
    address[] public supportedTokens;

    // Events
    event TokenAdded(address indexed token, uint256 claimAmount, uint8 decimals);
    event TokenRemoved(address indexed token);
    event ClaimAmountUpdated(address indexed token, uint256 oldAmount, uint256 newAmount);
    event Claimed(address indexed user, address indexed token, uint256 amount);
    event ClaimedWithAmount(address indexed user, address indexed token, uint256 amount);
    event ClaimedTo(address indexed recipient, address indexed sponsor, address indexed token, uint256 amount);
    event Withdrawn(address indexed to, address indexed token, uint256 amount);

    error TokenNotSupported(address token);
    error InvalidRecipient();
    error FaucetEmpty();
    error InvalidAmount();
    error TokenAlreadyEnabled(address token);

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }

    /// @notice Initializes the contract (replaces constructor in upgradeable contracts)
    /// @param initialOwner The address that will own the contract
    function initialize(address initialOwner) external initializer {
        __Ownable_init(initialOwner);
    }

    /// @notice Claim tokens from faucet using default claim amount
    /// @param token The address of token to claim
    function claim(address token) external {
        _claim(msg.sender, token, tokens[token].claimAmount);
    }

    /// @notice Claim tokens from faucet with custom amount
    /// @param token The address of token to claim
    /// @param amount The custom amount to claim (must be > 0)
    function claimWithAmount(address token, uint256 amount) external {
        if (amount == 0) revert InvalidAmount();
        _claim(msg.sender, token, amount);
    }

    /// @notice Claim tokens from faucet to a specific recipient (gas sponsored calls)
    /// @param recipient The address to receive the tokens
    /// @param token The address of token to claim
    function claimTo(address recipient, address token) external {
        if (recipient == address(0)) revert InvalidRecipient();
        _claim(recipient, token, tokens[token].claimAmount);
        emit ClaimedTo(recipient, msg.sender, token, tokens[token].claimAmount);
    }

    /// @notice Claim tokens from faucet to a specific recipient with custom amount (gas sponsored calls)
    /// @param recipient The address to receive the tokens
    /// @param token The address of token to claim
    /// @param amount The custom amount to claim (must be > 0)
    function claimToWithAmount(address recipient, address token, uint256 amount) external {
        if (recipient == address(0)) revert InvalidRecipient();
        if (amount == 0) revert InvalidAmount();
        _claim(recipient, token, amount);
        emit ClaimedTo(recipient, msg.sender, token, amount);
    }

    /// @notice Internal claim function
    /// @param recipient The address to receive the tokens
    /// @param token The address of the token to claim
    /// @param amount The amount to claim
    function _claim(address recipient, address token, uint256 amount) internal {
        TokenInfo memory info = tokens[token];
        if (!info.enabled) revert TokenNotSupported(token);

        bool success = IERC20(token).transfer(recipient, amount);
        require(success, "Transfer failed");
        emit Claimed(recipient, token, amount);
    }


    /// @notice Owner can add a supported token
    /// @param token The token address
    /// @param claimAmount The amount to claim per request (in token's smallest unit)
    /// @param decimals The token's decimals (e.g., 6 for USDC, 18 for most tokens)
    function addToken(address token, uint256 claimAmount, uint8 decimals) external onlyOwner {
        _addToken(token, claimAmount, decimals);
    }

    /// @notice Internal function to add a token
    function _addToken(address token, uint256 claimAmount, uint8 decimals) internal {
        if (tokens[token].enabled) revert TokenAlreadyEnabled(token);
        if (claimAmount == 0) revert InvalidAmount();

        tokens[token] = TokenInfo({
            enabled: true,
            claimAmount: claimAmount,
            decimals: decimals
        });
        supportedTokens.push(token);
        emit TokenAdded(token, claimAmount, decimals);
    }

    /// @notice Owner can remove a supported token
    /// @param token The token address to remove
    function removeToken(address token) external onlyOwner {
        if (!tokens[token].enabled) revert TokenNotSupported(token);

        tokens[token].enabled = false;

        // Remove from supportedTokens array
        for (uint256 i = 0; i < supportedTokens.length; i++) {
            if (supportedTokens[i] == token) {
                supportedTokens[i] = supportedTokens[supportedTokens.length - 1];
                supportedTokens.pop();
                break;
            }
        }

        emit TokenRemoved(token);
    }

    /// @notice Owner can set claim amount for a specific token
    /// @param token The token address
    /// @param newAmount The new claim amount
    function setClaimAmount(address token, uint256 newAmount) external onlyOwner {
        if (!tokens[token].enabled) revert TokenNotSupported(token);
        if (newAmount == 0) revert InvalidAmount();

        uint256 oldAmount = tokens[token].claimAmount;
        tokens[token].claimAmount = newAmount;
        emit ClaimAmountUpdated(token, oldAmount, newAmount);
    }

    /// @notice Owner can withdraw tokens from the faucet
    /// @param token The token address to withdraw
    /// @param amount The amount to withdraw
    function withdraw(address token, uint256 amount) external onlyOwner {
        if (!tokens[token].enabled) revert TokenNotSupported(token);

        bool success = IERC20(token).transfer(msg.sender, amount);
        require(success, "Transfer failed");
        emit Withdrawn(msg.sender, token, amount);
    }

    /// @notice Get the number of supported tokens
    function getSupportedTokensCount() external view returns (uint256) {
        return supportedTokens.length;
    }

    /// @notice Get all supported token addresses
    function getSupportedTokens() external view returns (address[] memory) {
        return supportedTokens;
    }

    /// @notice Get token info for a specific token
    function getTokenInfo(address token) external view returns (bool enabled, uint256 claimAmount, uint8 decimals) {
        TokenInfo memory info = tokens[token];
        return (info.enabled, info.claimAmount, info.decimals);
    }

    /// @notice UUPS upgrade authorization function
    /// @dev Only owner can upgrade the contract
    /// @param newImplementation Address of the new implementation
    function _authorizeUpgrade(address newImplementation) internal override onlyOwner {}
}
