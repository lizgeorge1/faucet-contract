// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {Faucet} from "../src/Faucet.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

// Mock ERC20 token for testing
contract MockToken is IERC20 {
    string public NAME;
    string public SYMBOL;
    uint8 public decimals;
    uint256 public override totalSupply;
    mapping(address => uint256) public override balanceOf;
    mapping(address => mapping(address => uint256)) public override allowance;

    constructor(string memory name, string memory symbol, uint8 decimals_) {
        NAME = name;
        SYMBOL = symbol;
        decimals = decimals_;
        totalSupply = 1_000_000_000 * 10**decimals_;
        balanceOf[msg.sender] = totalSupply;
    }

    function transfer(address to, uint256 amount) external override returns (bool) {
        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;
        emit Transfer(msg.sender, to, amount);
        return true;
    }

    function approve(address spender, uint256 amount) external override returns (bool) {
        allowance[msg.sender][spender] = amount;
        emit Approval(msg.sender, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external override returns (bool) {
        allowance[from][msg.sender] -= amount;
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        emit Transfer(from, to, amount);
        return true;
    }

    function name() external view returns (string memory) {
        return NAME;
    }

    function symbol() external view returns (string memory) {
        return SYMBOL;
    }
}

contract FaucetTest is Test {
    Faucet public faucet;
    MockToken public usdc;
    MockToken public usdt;
    MockToken public dai;

    address public owner = address(0x1);
    address public user1 = address(0x2);
    address public user2 = address(0x3);
    address public recipient = address(0x4);

    function setUp() public {
        vm.startPrank(owner);

        // Deploy mock tokens
        usdc = new MockToken("USD Coin", "USDC", 6);
        usdt = new MockToken("Tether USD", "USDT", 6);
        dai = new MockToken("Dai Stablecoin", "DAI", 18);

        // Deploy faucet
        faucet = new Faucet();

        // Fund faucet with tokens
        usdc.transfer(address(faucet), 1_000_000 * 10**6); // 1 million USDC
        usdt.transfer(address(faucet), 1_000_000 * 10**6); // 1 million USDT
        dai.transfer(address(faucet), 1_000_000 * 10**18); // 1 million DAI

        vm.stopPrank();
    }

    // ===== Token Management Tests =====

    function test_AddToken() public {
        MockToken newToken = new MockToken("New Token", "NEW", 18);

        vm.prank(owner);
        newToken.transfer(address(faucet), 100_000 * 10**18);

        vm.prank(owner);
        faucet.addToken(address(newToken), 50 * 10**18, 18);

        (bool enabled, uint256 claimAmount, uint8 decimals) = faucet.getTokenInfo(address(newToken));
        assertTrue(enabled);
        assertEq(claimAmount, 50 * 10**18);
        assertEq(decimals, 18);
    }

    function test_AddToken_NotOwner_Reverts() public {
        MockToken newToken = new MockToken("New Token", "NEW", 18);

        vm.prank(user1);
        vm.expectRevert();
        faucet.addToken(address(newToken), 100 * 10**18, 18);
    }

    function test_AddToken_ZeroAmount_Reverts() public {
        MockToken newToken = new MockToken("New Token", "NEW", 18);

        vm.prank(owner);
        vm.expectRevert(bytes4(keccak256("InvalidAmount()")));
        faucet.addToken(address(newToken), 0, 18);
    }

    function test_AddToken_AlreadyEnabled_Reverts() public {
        vm.prank(owner);
        vm.expectRevert(bytes4(keccak256("TokenAlreadyEnabled(address)")));
        faucet.addToken(address(usdc), 100 * 10**6, 6);
    }

    function test_RemoveToken() public {
        vm.prank(owner);
        faucet.removeToken(address(usdt));

        (bool enabled, , ) = faucet.getTokenInfo(address(usdt));
        assertFalse(enabled);

        address[] memory supportedTokens = faucet.getSupportedTokens();
        assertEq(supportedTokens.length, 1); // Only USDC left
    }

    function test_RemoveToken_NotOwner_Reverts() public {
        vm.prank(user1);
        vm.expectRevert();
        faucet.removeToken(address(usdc));
    }

    function test_RemoveToken_NotSupported_Reverts() public {
        MockToken newToken = new MockToken("New Token", "NEW", 18);

        vm.prank(owner);
        vm.expectRevert(bytes4(keccak256("TokenNotSupported(address)")));
        faucet.removeToken(address(newToken));
    }

    // ===== Claim Tests =====

    function test_Claim_DefaultAmount() public {
        uint256 initialBalance = usdc.balanceOf(user1);
        (, uint256 claimAmount, ) = faucet.getTokenInfo(address(usdc));

        vm.prank(user1);
        faucet.claim(address(usdc));

        assertEq(usdc.balanceOf(user1), initialBalance + claimAmount);
    }

    function test_Claim_UnsupportedToken_Reverts() public {
        MockToken unsupportedToken = new MockToken("Unsupported", "NOSUP", 18);

        vm.prank(user1);
        vm.expectRevert(bytes4(keccak256("TokenNotSupported(address)")));
        faucet.claim(address(unsupportedToken));
    }

    function test_ClaimWithAmount_CustomAmount() public {
        uint256 initialBalance = dai.balanceOf(user1);
        uint256 customAmount = 500 * 10**18; // 500 DAI

        vm.prank(user1);
        faucet.claimWithAmount(address(dai), customAmount);

        assertEq(dai.balanceOf(user1), initialBalance + customAmount);
    }

    function test_ClaimWithAmount_Zero_Reverts() public {
        vm.prank(user1);
        vm.expectRevert(bytes4(keccak256("InvalidAmount()")));
        faucet.claimWithAmount(address(usdc), 0);
    }

    function test_ClaimWithAmount_UnsupportedToken_Reverts() public {
        MockToken unsupportedToken = new MockToken("Unsupported", "NOSUP", 18);

        vm.prank(user1);
        vm.expectRevert(bytes4(keccak256("TokenNotSupported(address)")));
        faucet.claimWithAmount(address(unsupportedToken), 100);
    }

    function test_ClaimTo() public {
        uint256 initialBalance = usdt.balanceOf(recipient);
        (, uint256 claimAmount, ) = faucet.getTokenInfo(address(usdt));

        vm.prank(user1);
        faucet.claimTo(recipient, address(usdt));

        assertEq(usdt.balanceOf(recipient), initialBalance + claimAmount);
        assertEq(usdt.balanceOf(user1), 0); // sponsor doesn't receive tokens
    }

    function test_ClaimTo_ZeroAddress_Reverts() public {
        vm.prank(user1);
        vm.expectRevert(bytes4(keccak256("InvalidRecipient()")));
        faucet.claimTo(address(0), address(usdc));
    }

    function test_ClaimToWithAmount() public {
        uint256 initialBalance = usdt.balanceOf(recipient);
        uint256 customAmount = 50 * 10**6; // 50 USDT

        vm.prank(user1);
        faucet.claimToWithAmount(recipient, address(usdt), customAmount);

        assertEq(usdt.balanceOf(recipient), initialBalance + customAmount);
        assertEq(usdt.balanceOf(user1), 0); // sponsor doesn't receive tokens
    }

    function test_ClaimToWithAmount_ZeroRecipient_Reverts() public {
        vm.prank(user1);
        vm.expectRevert(bytes4(keccak256("InvalidRecipient()")));
        faucet.claimToWithAmount(address(0), address(usdc), 100);
    }

    function test_ClaimToWithAmount_ZeroAmount_Reverts() public {
        vm.prank(user1);
        vm.expectRevert(bytes4(keccak256("InvalidAmount()")));
        faucet.claimToWithAmount(recipient, address(usdc), 0);
    }

    // ===== Management Tests =====

    function test_SetClaimAmount() public {
        uint256 newAmount = 200_000; // 0.2 USDC

        vm.prank(owner);
        faucet.setClaimAmount(address(usdc), newAmount);

        (, uint256 claimAmount, ) = faucet.getTokenInfo(address(usdc));
        assertEq(claimAmount, newAmount);
    }

    function test_SetClaimAmount_NotOwner_Reverts() public {
        vm.prank(user1);
        vm.expectRevert();
        faucet.setClaimAmount(address(usdc), 200_000);
    }

    function test_SetClaimAmount_UnsupportedToken_Reverts() public {
        MockToken newToken = new MockToken("New", "NEW", 18);

        vm.prank(owner);
        vm.expectRevert(bytes4(keccak256("TokenNotSupported(address)")));
        faucet.setClaimAmount(address(newToken), 100);
    }

    function test_SetClaimAmount_Zero_Reverts() public {
        vm.prank(owner);
        vm.expectRevert(bytes4(keccak256("InvalidAmount()")));
        faucet.setClaimAmount(address(usdc), 0);
    }

    function test_Withdraw() public {
        uint256 withdrawAmount = 500_000 * 10**6; // 500k USDC
        uint256 initialBalance = usdc.balanceOf(owner);

        vm.prank(owner);
        faucet.withdraw(address(usdc), withdrawAmount);

        assertEq(usdc.balanceOf(owner), initialBalance + withdrawAmount);
    }

    function test_Withdraw_NotOwner_Reverts() public {
        vm.prank(user1);
        vm.expectRevert();
        faucet.withdraw(address(usdc), 100 * 10**6);
    }

    function test_Withdraw_UnsupportedToken_Reverts() public {
        MockToken newToken = new MockToken("New", "NEW", 18);

        vm.prank(owner);
        vm.expectRevert(bytes4(keccak256("TokenNotSupported(address)")));
        faucet.withdraw(address(newToken), 100);
    }

    // ===== View Tests =====

    function test_GetSupportedTokens() public {
        address[] memory supportedTokens = faucet.getSupportedTokens();

        assertEq(supportedTokens.length, 2); // USDC and USDT
        assertEq(supportedTokens[0], address(usdc));
    }

    function test_GetSupportedTokensCount() public {
        assertEq(faucet.getSupportedTokensCount(), 2);
    }

    function test_Owner() public {
        assertEq(faucet.owner(), owner);
    }

    // ===== Fuzz Tests =====

    function test_Fuzz_ClaimWithAmount(uint256 amount) public {
        // Set claim amount to fuzzed value (bounded)
        vm.assume(amount > 0 && amount <= 1_000_000 * 10**18);

        vm.prank(user1);
        faucet.claimWithAmount(address(dai), amount);

        // Fund faucet if needed
        if (dai.balanceOf(address(faucet)) < amount) {
            vm.prank(owner);
            dai.transfer(address(faucet), 1_000_000 * 10**18);
        }

        uint256 initialBalance = dai.balanceOf(user1);

        vm.prank(user1);
        faucet.claimWithAmount(address(dai), amount);

        assertEq(dai.balanceOf(user1), initialBalance + amount);
    }

    function test_Fuzz_MultipleTokens(address token1, address token2, uint256 amount1, uint256 amount2) public {
        // Ensure tokens are different and non-zero
        vm.assume(token1 != token2);
        vm.assume(token1 != address(0) && token2 != address(0));
        vm.assume(amount1 > 0 && amount2 > 0);
        vm.assume(amount1 <= 1_000_000 * 10**18);
        vm.assume(amount2 <= 1_000_000 * 10**18);

        // Create new tokens for testing
        vm.startPrank(owner);
        MockToken mock1 = new MockToken("Token1", "TK1", 18);
        MockToken mock2 = new MockToken("Token2", "TK2", 18);

        mock1.transfer(address(faucet), 2_000_000 * 10**18);
        mock2.transfer(address(faucet), 2_000_000 * 10**18);

        faucet.addToken(address(mock1), amount1, 18);
        faucet.addToken(address(mock2), amount2, 18);
        vm.stopPrank();

        // User claims both tokens
        uint256 balance1Before = mock1.balanceOf(user1);
        uint256 balance2Before = mock2.balanceOf(user1);

        vm.prank(user1);
        faucet.claimWithAmount(address(mock1), amount1);
        vm.prank(user1);
        faucet.claimWithAmount(address(mock2), amount2);

        assertEq(mock1.balanceOf(user1), balance1Before + amount1);
        assertEq(mock2.balanceOf(user1), balance2Before + amount2);
    }
}
