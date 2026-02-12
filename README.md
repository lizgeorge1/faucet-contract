# Faucet Contract

A multi-token faucet contract for Ethereum testnets. Users can claim supported ERC20 tokens for testing and development purposes.

## Features

- **Multi-token support** - Owner can configure any ERC20 token
- **Flexible claiming** - Default amounts or custom amounts per claim
- **Gas-sponsored claims** - Claim on behalf of another address
- **Owner controls** - Add/remove tokens, set claim amounts, withdraw funds

## Contract Details

| Property | Value |
|----------|-------|
| Solidity Version | 0.8.20 |
| License | MIT |
| Dependencies | OpenZeppelin Contracts |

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

## Deployment

### Deploy to Sepolia

```bash
forge script script/DeployFaucet.s.sol \
  --rpc-url sepolia \
  --broadcast \
  --account <your-account-name>
```

Foundry will prompt for your keystore password automatically.

### Verify Contract on Etherscan

```bash
forge verify-contract \
  <contract-address> \
  src/Faucet.sol:Faucet \
  --chain sepolia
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
forge script script/DeployFaucet.s.sol \
  --rpc-url mainnet \
  --broadcast \
  --account <your-account-name>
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
