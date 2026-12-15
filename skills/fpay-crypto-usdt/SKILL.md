---
name: fpay-crypto-usdt
description: >-
  Guides integration of Fpay.vn multi-chain USDT (BEP-20 BSC, TRC-20, Arbitrum,
  Polygon, Solana, TON) and Watch-Only Litecoin (LTC) on-chain auto-crediting, unique
  4-decimal (.XXXX) TTL payment sessions, crypto QR generation (auto-omitting the
  NAPAS 247 badge), 0%-fee USDT BEP-20 wallet top-up info, and crypto transaction
  history polling. Use when accepting USDT or LTC payments, creating unique-amount
  checkout sessions, verifying exact-decimal on-chain transfers, or rendering crypto
  wallet QR codes. Do not use for Vietnamese bank NAPAS 247 transfers (use
  fpay-integration or fpay-native-banks).
---

# Fpay.vn Multi-Chain USDT & Watch-Only LTC (`v1.2.0`)

Fpay tracks non-custodial on-chain deposits directly to your own wallet address (no custody, 0% transaction fee) and solves blockchain memo absence using **unique 4-decimal `.XXXX` payment sessions** with configurable TTL.

Available via Fpay MCP `v1.2.0` (`https://pay.netz.vn/mcp` Hybrid & `https://pay.netz.vn/mcp/oauth` Strict OAuth 2.1; manage scopes at `https://pay.netz.vn/mcp/permissions`, legal at `/privacy` & `/terms`). Merchants can also call `deposit_info` (`account:read`) to obtain 0%-fee USDT BEP-20 instructions for topping up their own Fpay wallet.

## Supported Crypto Rails

| Rail Code | Asset & Network | Key Contract / Notes |
| :--- | :--- | :--- |
| `BEP20` | USDT · BNB Smart Chain (BSC) | Official contract `0x55d398326f99059fF775485246999027B3197955` (most popular, lowest fee). |
| `TRC20` | USDT · TRON Network | Contract `TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t`. |
| `ARB` | USDT · Arbitrum One | EVM L2 low-fee USDT rail. |
| `POLYGON` | USDT · Polygon PoS | EVM PoS USDT rail. |
| `SOL` | USDT · Solana SPL | High-throughput SPL USDT rail. |
| `TON` | USDT · The Open Network | Native TON Jetton USDT rail. |
| `LTC` | Litecoin Mainnet (Watch-Only) | Non-custodial Litecoin address monitoring (`/historyapiltcv2/{token}`). |
| `BTC` | Bitcoin Mainnet (Watch-Only) | Supported in Fpay QR engine for self-hosted wallet QR cards. |

*Plan requirement:* Crypto gateways (`BINANCE/USDT`, `LTC`) are included in `advanced` (`40.000đ/tháng`) or selectable individually in `api_custom` (`25.000đ/tháng`). Call `whoami` to verify your active plan.

## End-to-End Checkout Workflow (Unique `.XXXX` Amount Matching)

Because EVM/BSC transfers do not carry bank transfer memos, Fpay assigns each pending order a unique 4-decimal suffix (for example, `10.0000` → `10.0042` USDT) that remains exclusively locked for the session TTL (default **15 minutes**).

1. **Create a unique-amount payment session (`POST /api/crypto/sessions`).**
   Authenticate with `Authorization: Bearer {fpay_token}` (or pass `token` in the JSON body; dashboard cookie + `accountId` also supported):
   ```http
   POST https://pay.netz.vn/api/crypto/sessions
   Authorization: Bearer <FPAY_CRYPTO_TOKEN>
   Content-Type: application/json

   {
     "orderCode": "ORD-88412",
     "amount": "10.00",
     "ttlMinutes": 15
   }
   ```
   Response (`201 Created`) returns `{ ok: true, session }` containing the unique `sessionCode`, `walletAddress`, `exactAmount` (e.g. `"10.0042"`), `expiresAt`, and `status: "pending"`.

2. **Display a self-hosted Crypto QR card (no NAPAS 247 logo).**
   Call the `generate_qr` MCP tool (`qr:generate`) with `bank: "BEP20"` or embed directly:
   ```text
   https://pay.netz.vn/qr/BEP20-{walletAddress}-card.png?amount=10.0042&showInfo=1
   ```
   - Fpay automatically omits the NAPAS 247 badge on all crypto rails and prints a clean `Fpay.vn | USDT BEP-20` footer.
   - Add `&eip681=true` if you want an EIP-681 smart-contract transfer URI for MetaMask/Trust Wallet deep-scan.
   - Clearly warn the payer to send the **exact 4-decimal amount** (`10.0042 USDT`) on the exact network (**BEP-20 / BSC**) before the countdown expires.

3. **Poll session status or receive webhook push.**
   - **Frontend/Backend Session Check:**
     ```http
     GET https://pay.netz.vn/api/crypto/sessions/{sessionCode}
     ```
     Fpay enforces an 8-second single-flight on-chain sync cooldown per account, auto-expires stale sessions when `remaining_seconds <= 0`, and masks `fromAddress` on unauthenticated public calls.
   - **History API Polling:**
     - USDT / Binance Pay: `GET https://pay.netz.vn/historyapibinancev2/{token}?source=all|bep20|pay`
     - Litecoin Watch-Only: `GET https://pay.netz.vn/historyapiltcv2/{token}`
     - Unified V2: `GET https://pay.netz.vn/api/v2/history/{token}`
   - **MCP Verification:** Call `verify_payment` (`transactions:read`) with `exact_amount: true` (matches decimal amounts within `0.0001` precision).

4. **Credit idempotently by on-chain `txHash`.**
   Store the blockchain transaction hash (`transactionID` / `reference_code`) with a `UNIQUE` index so repeated session polls and webhook deliveries never double-credit.

## Common Pitfalls

- **Floating-point rounding bugs:** Never compare `10.0042` with raw binary floats (`===`); store and compare amounts as fixed-precision decimal strings or integer micro-units (`amount * 10000`).
- **Wrong network selected by customer:** Always render the network badge prominently (`USDT BEP-20 · BNB Smart Chain`) alongside the QR code.
- **Unconfigured `0x...` address:** `POST /api/crypto/sessions` returns `400` if the crypto account lacks a valid EVM wallet address — configure it first in `https://pay.netz.vn/dashboard/banks`.
