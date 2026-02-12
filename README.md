# Faucet Contract

A multi-token faucet contract for Ethereum testnets. Users can claim supported ERC20 tokens for testing and development purposes.

## Features

- **Multi-token support** - Owner can configure any ERC20 token
- **Flexible claiming** - Default amounts or custom amounts per claim
- **Gas-sponsored claims** - Claim on behalf of another address
- **Owner controls** - Add/remove tokens, set claim amounts, withdraw funds
- **Upgradeable (UUPS)** - Contract can be upgraded by owner

## Contracts

| Contract | Description |
|----------|-------------|
| `Faucet.sol` | Standard non-upgradeable implementation |
| `FaucetUpgradeable.sol` | UUPS-upgradeable implementation |

## Contract Details

| Property | Value |
|----------|-------|
| Solidity Version | 0.8.23 |
| License | MIT |
| Dependencies | OpenZeppelin Contracts, OpenZeppelin Upgradeable |
| Upgrade Pattern | UUPS (Universal Upgradeable Proxy Standard) |

## Upgradeable Architecture

**UUPS Pattern**: The upgrade logic lives in the implementation contract, not the proxy. Uses OpenZeppelin's `UUPSUpgradeable` and `Initializable`.

**Deployment Flow**:
1. Deploy implementation contract (`FaucetUpgradeable`)
2. Deploy proxy pointing to implementation
3. Call `initialize()` on the proxy
4. Interact through proxy address

**Upgrading**:
- Call `upgradeTo()` or `upgradeToAndCall()` on the proxy
- Only owner can authorize upgrades via `_authorizeUpgrade()`

**Storage Safety**: Never remove or reorder existing storage variables when upgrading.

## Installation

```bash
git clone <repo-url>
cd faucet-contract
forge install
```

## Environment Setup

Copy `.env.example` to `.env` and configure:

```bash
cp .env.example .env
```

Edit `.env` with your values:

```bash
# Ethereum Sepolia RPC URL
ETH_RPC_URL_SEPOLIA=https://your-sepolia-rpc-url

# Etherscan API Key for contract verification
ETHERSCAN_API_KEY=your_etherscan_api_key
```


## Development

### Build

```bash
forge build
```

### Test

```bash
forge test
```

### Format

```bash
forge fmt
```

### Gas Snapshots

```bash
forge snapshot
```

## Deployed Contracts

### Sepolia Testnet

| Contract | Address | Type |
|----------|---------|------|
| FaucetUpgradeable (Proxy) | [`0x45BDD4dA991c8C1DB6F10428bFcA94cB9B47fb93`](https://sepolia.etherscan.io/address/0x45BDD4dA991c8C1DB6F10428bFcA94cB9B47fb93) | UUPS Proxy |
| FaucetUpgradeable (Logic) | [`0x9aCe62453bEe3636DC1582EC00bc1Cc4Bda61Bd6`](https://sepolia.etherscan.io/address/0x9aCe62453bEe3636DC1582EC00bc1Cc4Bda61Bd6) | Implementation |

**Important:** Always interact with the **Proxy** address.

## Deployment

### Standard Faucet

```bash
forge script script/DeployFaucet.s.sol --rpc-url sepolia --broadcast --account <account>
```

### Upgradeable Faucet

**Deploy:**
```bash
forge script script/DeployFaucetUpgradeable.s.sol --rpc-url sepolia --broadcast --account <account>
```

**Upgrade:**
```bash
forge script script/UpgradeFaucet.s.sol --rpc-url sepolia --broadcast --account <account>
```

### Verify Contract on Etherscan

```bash
forge verify-contract <contract-address> src/Faucet.sol:Faucet --chain sepolia
```

### Using Different Networks

Add the network to `foundry.toml`:

```toml
[rpc_endpoints]
mainnet = "${ETH_RPC_URL_MAINNET}"

[etherscan]
mainnet = { key = "${ETHERSCAN_API_KEY}" }
```

Then deploy with:

```bash
forge script script/DeployFaucet.s.sol --rpc-url mainnet --broadcast --account <your-account-name>
```


## Contract Functions

### User Functions

| Function | Description |
|----------|-------------|
| `claim(address token)` | Claim default amount of a token |
| `claimWithAmount(address token, uint256 amount)` | Claim custom amount |
| `claimTo(address recipient, address token)` | Claim to another address |
| `claimToWithAmount(address recipient, address token, uint256 amount)` | Claim custom amount to another address |
| `getSupportedTokens()` | Get all supported token addresses |
| `getTokenInfo(address token)` | Get token info (enabled, claimAmount, decimals) |

### Owner Functions

| Function | Description |
|----------|-------------|
| `addToken(address token, uint256 claimAmount, uint8 decimals)` | Add a supported token |
| `removeToken(address token)` | Remove a token |
| `setClaimAmount(address token, uint256 newAmount)` | Update claim amount |
| `withdraw(address token, uint256 amount)` | Withdraw tokens |

## CI/CD

The project includes GitHub Actions CI that runs on every push and PR:

- **Linting** - `forge fmt --check`
- **Compilation** - `forge build --sizes`
- **Testing** - `forge test -vvv`
