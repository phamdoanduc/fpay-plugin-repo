---
description: Generate a self-hosted Fpay.vn NAPAS 247 bank transfer QR or multi-chain USDT/crypto payment QR
argument-hint: "[bank-or-chain] [account-or-wallet] [amount] [memo]"
---

Generate a self-hosted Fpay.vn payment QR code for: `$ARGUMENTS`

## Workflow
1. Parse the user's input (`$ARGUMENTS`) for:
   - **Rail / Bank code:** Any of the 78 Vietnamese NAPAS 247 bank codes/BINs (e.g., `MB`, `VCB`, `ICB`, `ACB`, `BIDV`, `TCB`, `TPB`, `VPB`) or supported crypto rails (`BEP20`, `TRC20`, `ARB`, `POLYGON`, `SOL`, `TON`, `LTC`, `BTC`). If unsure of a bank code or BIN, call the Fpay MCP tool `list_banks` first.
   - **Account / Wallet:** Bank account number or crypto wallet address.
   - **Amount (optional):** VND integer for Vietnamese banks or decimal USDT/crypto amount (e.g., unique `.XXXX` decimal for USDT sessions).
   - **Transfer Memo / Description (optional):** Order code such as `DH1024` (keep concise, ASCII alphanumeric).
   - **Template & Style (optional):** `card` (default), `compact`, `qr_only`; card style `A`..`H`; format `png` or `svg`.
2. Call the Fpay MCP tool `generate_qr` with the parsed parameters.
   - If the user asks for their own Fpay wallet top-up QR, call `deposit_info` (`account:read`) instead.
   - If critical fields (bank/rail or account/wallet) are missing, ask one concise clarifying question before generating.
3. Return to the user:
   - The direct self-hosted image URL (`https://pay.netz.vn/qr/{bank}-{accountNo}-{template}.{ext}?...`)
   - Ready-to-paste HTML `<img>` snippet (with descriptive `alt` text using `QR chuyển khoản NAPAS 247` for banks or `QR thanh toán USDT` for crypto)
   - The raw EMVCo QR payload / CRC16 or crypto payment URI returned by `generate_qr`
   - Optional banking-app deep-link guidance (`GET https://pay.netz.vn/api/v2/deeplinks`) if building a mobile checkout.

## Non-Negotiable Rules
- Use **only** Fpay.vn's self-hosted QR endpoints (`https://pay.netz.vn/qr/...` or `https://pay.netz.vn/api/v2/qr`). Never hotlink external third-party QR image providers.
- Use white-label branding (`QR chuyển khoản NAPAS 247`, `Fpay QR`, or `EMVCo QR`) in all copy, comments, and `alt` attributes.
- Never embed merchant Access Tokens inside QR URLs or frontend code.
