# UUPS Upgradeability Guide

This project now supports **UUPS (Universal Upgradeable Proxy Standard)** for upgradeable deployments.

## Architecture

```
┌─────────────────────────────────┐
│       ERC1967Proxy           │  ← Users interact with this address
├─────────────────────────────────┤
│  implementation: 0xLogic...   │
│                               │
└──────────────┬──────────────────┘
               │ delegates to
               ▼
┌─────────────────────────────────┐
│   FaucetUpgradeable          │  ← Logic contract (upgradable)
│  - initialize()               │
│  - _authorizeUpgrade()        │
└─────────────────────────────────┘
```

## Files

| File | Purpose |
|------|----------|
| `src/Faucet.sol` | Original non-upgradeable contract |
| `src/FaucetUpgradeable.sol` | UUPS-upgradeable version |
| `script/DeployFaucetUpgradeable.s.sol` | Initial deployment script |
| `script/UpgradeFaucet.s.sol` | Upgrade script for existing proxy |

## Deployment

### 1. Deploy New UUPS Faucet

```bash
forge script script/DeployFaucetUpgradeable.s.sol \
  --rpc-url sepolia \
  --broadcast \
  --account <account-name>
```

This outputs:
- **Logic contract** - The implementation (keep this address for upgrades)
- **Proxy contract** - The address users interact with

### 2. Initialize After Deployment

The proxy automatically calls `initialize()` with `msg.sender` as initial owner.

## Upgrading

### Standard Upgrade

```bash
forge script script/UpgradeFaucet.s.sol \
  --rpc-url sepolia \
  --broadcast \
  --account <account-name> \
  -- \
  <proxy-address>
```

### Upgrade with State Migration

If you need to migrate storage during an upgrade:

```bash
forge script script/UpgradeFaucet.s.sol \
  --sig "upgradeToAndCall(address,bytes)" \
  --rpc-url sepolia \
  --broadcast \
  --account <account-name> \
  -- \
  <proxy-address> 0x<calldata>
```

## Verification

After deployment, verify both contracts:

```bash
# Verify logic contract
forge verify-contract <logic-address> \
  src/FaucetUpgradeable.sol:FaucetUpgradeable \
  --chain sepolia

# Verify proxy (points to Etherscan's verified logic)
forge verify-contract <proxy-address> \
  "src/FaucetUpgradeable.sol:FaucetUpgradeable" \
  --constructor-args $(cast abi-encode "constructor()" --rpc-url sepolia) \
  --chain sepolia
```

## Storage Layout

⚠️ **CRITICAL**: Never change existing storage layout in upgrades!

**Safe changes:**
- Add new functions
- Add new storage variables at the END
- Change function implementations (non-storage)

**Breaking changes (require new proxy deployment):**
- Remove or rename storage variables
- Change types of existing variables
- Reorder storage variables

## Why UUPS?

| Feature | UUPS | Transparent Proxy |
|----------|---------|------------------|
| Gas cost | Lower | Higher |
| Upgrade control | In contract | In proxy admin |
| Implementation | More complex | Simpler |
| Security | Requires `_authorizeUpgrade` | Built-in admin |

## Key Differences from Non-Upgradeable

| Non-Upgradeable | Upgradeable |
|-----------------|---------------|
| `constructor` | `initialize()` function |
| Direct deployment | Deploy proxy + logic |
| Cannot be changed | Call `upgradeToAndCall()` |
