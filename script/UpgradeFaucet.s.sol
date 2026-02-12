// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

import {Script, console} from "forge-std/Script.sol";
import {FaucetUpgradeable} from "../src/FaucetUpgradeable.sol";

/**
 * @title Faucet Upgrade Script
 * @notice Upgrades an existing UUPS faucet proxy to a new implementation
 *
 * USAGE:
 *   forge script script/UpgradeFaucet.s.sol \
 *     --rpc-url sepolia \
 *     --broadcast \
 *     --account piggy \
 *     -- \
 *     <proxy-address>
 *
 * EXAMPLE:
 *   forge script script/UpgradeFaucet.s.sol \
 *     --rpc-url sepolia \
 *     --broadcast \
 *     --account piggy \
 *     -- \
 *     0x1234...abcd
 *
 * Note: The sender address is configured in foundry.toml to prevent
 * silent fallback to DEFAULT_SENDER if keystore auth fails.
 */
contract UpgradeFaucet is Script {
    FaucetUpgradeable public newLogic;

    function run(address _proxy) public {
        vm.startBroadcast();

        // Deploy new logic contract
        newLogic = new FaucetUpgradeable();

        // Upgrade the proxy (using upgradeToAndCall with empty data)
        FaucetUpgradeable(_proxy).upgradeToAndCall(address(newLogic), "");

        vm.stopBroadcast();

        console.log("==========================================");
        console.log("UUPS Faucet Upgrade");
        console.log("==========================================");
        console.log("Proxy address:        ", _proxy);
        console.log("New logic contract:   ", address(newLogic));
        console.log("==========================================");
        console.log("");
        console.log("Verify the upgrade worked:");
        console.log("cast call <proxy-address> \"owner()(address)\" --rpc-url sepolia");
        console.log("");
    }

    /**
     * @notice Upgrade and call in same transaction (for state migrations)
     * @dev Use this if you need to migrate storage during upgrade
     *
     * USAGE:
     *   forge script script/UpgradeFaucet.s.sol \
     *     --sig "upgradeToAndCall(address,bytes)" \
     *     --rpc-url sepolia \
     *     --broadcast \
     *     --account <account-name> \
     *     -- \
     *     <proxy-address> <calldata>
     */
    function upgradeToAndCall(address _proxy, bytes memory _data) public {
        vm.startBroadcast();

        newLogic = new FaucetUpgradeable();
        FaucetUpgradeable(_proxy).upgradeToAndCall(address(newLogic), _data);

        vm.stopBroadcast();

        console.log("Upgraded to:", address(newLogic));
    }
}
