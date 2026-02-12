// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {Faucet} from "../src/Faucet.sol";

/**
 * @title Faucet Deployment Script
 * @notice Secure deployment script using Foundry's keystore system
 *
 * SECURITY BEST PRACTICES:
 * - Never commit private keys or .env files to version control
 * - Use keystore files with strong passwords
 * - Use hardware wallets when possible
 *
 * DEPLOYMENT:
 * 1. Create an encrypted keystore (one-time setup):
 *    cast wallet import --interactive <ACCOUNT NAME>
 *    or use an existing keystore with: cast wallet <keystore>
 *
 * 2. Deploy using the keystore:
 *    forge script script/Deploy.s:s --rpc-url sepolia --broadcast --account <account-name>
 *
 * 3. Or set ACCOUNT env variable for the account name
 */
contract DeployScript is Script {
    Faucet public faucet;

    function setUp() public {}

    function run() public {
        // Uses Foundry's account system - reads from keystore or env var
        // This is secure and doesn't require .env files with private keys
        vm.startBroadcast();

        // Deploy Faucet contract (starts with no tokens)
        faucet = new Faucet();

        vm.stopBroadcast();

        // Log deployment details
        console.log("==========================================");
        console.log("Faucet deployed at:", address(faucet));
        console.log("Deployer:", faucet.owner());
        console.log("Network: Ethereum Sepolia");
        console.log("==========================================");
        console.log("Supported Tokens:", faucet.getSupportedTokensCount());
        console.log("");
    }
}
