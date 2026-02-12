// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

import {Script, console} from "forge-std/Script.sol";
import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
import {FaucetUpgradeable} from "../src/FaucetUpgradeable.sol";

/**
 * @title Upgradeable Faucet Deployment Script
 * @notice Deploys a UUPS-upgradeable faucet contract
 *
 * DEPLOYMENT PROCESS:
 * 1. Deploy the logic contract (FaucetUpgradeable)
 * 2. Deploy the proxy (ERC1967Proxy) pointing to logic
 * 3. Initialize the contract via proxy
 *
 * The proxy address is the one users interact with.
 *
 * USAGE:
 *   forge script script/DeployFaucetUpgradeable.s.sol \
 *     --rpc-url sepolia \
 *     --broadcast \
 *     --account piggy
 *
 * Note: The sender address is configured in foundry.toml to prevent
 * silent fallback to DEFAULT_SENDER if keystore auth fails.
 */
contract DeployFaucetUpgradeable is Script {
    FaucetUpgradeable public logic;
    ERC1967Proxy public proxy;

    function setUp() public {}

    function run() public {
        vm.startBroadcast();

        // 1. Deploy logic contract
        logic = new FaucetUpgradeable();

        // 2. Deploy proxy with initialization call data
        bytes memory initData = abi.encodeWithSelector(
            FaucetUpgradeable.initialize.selector,
            msg.sender // initial owner
        );

        proxy = new ERC1967Proxy(
            address(logic),
            initData
        );

        vm.stopBroadcast();

        // Log deployment details
        console.log("==========================================");
        console.log("UUPS Faucet Deployment");
        console.log("==========================================");
        console.log("Logic contract:  ", address(logic));
        console.log("Proxy contract:   ", address(proxy));
        console.log("Deployer:        ", msg.sender);
        console.log("Network:         Sepolia");
        console.log("==========================================");
        console.log("");
        console.log("IMPORTANT: Always interact with the PROXY address:");
        console.log(address(proxy));
        console.log("");
    }

    /**
     * @notice Deploy logic contract only (for upgrades)
     * @dev Use this when upgrading an existing proxy
     *
     * USAGE:
     *   forge script script/DeployFaucetUpgradeable.s.sol \
     *     --sig "deployLogic()" \
     *     --rpc-url sepolia \
     *     --broadcast \
     *     --account <account-name>
     */
    function deployLogic() public returns (address) {
        vm.startBroadcast();
        FaucetUpgradeable newLogic = new FaucetUpgradeable();
        vm.stopBroadcast();

        console.log("New logic contract:", address(newLogic));
        return address(newLogic);
    }
}
