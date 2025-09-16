
# SecureToken (STK) – SIP-010 Fungible Token Contract

This contract implements a **SIP-010 compliant fungible token** with enhanced **security**, **gas optimization**, and **owner-controlled features**. It is designed for safe transfers, controlled minting/burning, and advanced functionality such as **batch transfers** and **emergency pause controls**.

---

## Features

### SIP-010 Compliance

* Fully implements the [SIP-010 fungible token standard](https://github.com/stacksgov/sips/blob/main/sips/sip-010/sip-010-ft-standard.md).
* Provides standard token metadata (name, symbol, decimals, URI).

### Security Enhancements

* **Owner-only controls** for minting, burning, and pausing.
* **Safe math operations** to prevent overflow/underflow.
* **Emergency pause/unpause** to freeze transfers in case of security incidents.

### Optimization

* **Efficient balance checks** with default handling.
* **Batch transfers** to minimize gas usage for multiple transfers.
* **Optimized storage** for balances and allowances.

### Tokenomics

* Token Name: `SecureToken`
* Symbol: `STK`
* Decimals: `6`
* Max Supply: `1,000,000.000000 STK`
* Token URI: `https://example.com/token-metadata.json`

---

## Contract Functions

### Public Functions

* `transfer(amount, from, to, memo)` → Transfer tokens securely.
* `mint(amount, to)` → Mint new tokens (owner only, within max supply).
* `burn(amount, from)` → Burn tokens (owner or token holder).
* `pause()` → Pause all transfers (owner only).
* `unpause()` → Resume transfers (owner only).
* `batch-transfer(transfers)` → Execute up to 50 transfers in one call.

### Read-Only Functions

* `get-name()` → Returns token name.
* `get-symbol()` → Returns token symbol.
* `get-decimals()` → Returns decimal precision.
* `get-balance(who)` → Returns balance of an account.
* `get-total-supply()` → Returns circulating supply.
* `get-max-supply()` → Returns maximum supply cap.
* `get-token-uri()` → Returns token metadata URI.
* `is-contract-paused()` → Checks if the contract is paused.
* `get-contract-owner()` → Returns the contract owner.

---

## Error Codes

* `u100` → Owner-only access required.
* `u101` → Not the token owner.
* `u102` → Insufficient balance.
* `u103` → Invalid amount.
* `u104` → Transfer failed.
* `u105` → Mint failed.
* `u106` → Burn failed.
* `u107` → Contract is paused.

---

## Example Use Cases

* **Standard Transfers**: Users can securely transfer tokens with SIP-010 compliance.
* **Batch Payouts**: Organizations can distribute rewards or salaries efficiently using `batch-transfer`.
* **Emergency Controls**: Owner can freeze activity in case of suspicious activity.
* **Capped Supply Token**: Ensures no minting beyond the predefined maximum supply.

---

## Deployment Notes

* The deployer becomes the **contract owner**.
* Ensure the **max supply** is sufficient for your tokenomics before deployment.
* Metadata (name, symbol, URI) is **immutable** after deployment.
