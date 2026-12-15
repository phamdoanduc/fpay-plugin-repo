# Fpay QR Engine — Banks, Crypto Rails, Templates & Deep-Links

## 1. Priority Vietnamese NAPAS 247 Banks (78 Banks Total)

Query `GET https://pay.netz.vn/api/v2/banks` or call `list_banks` for the complete live 78-bank list. Any valid 6-digit NAPAS BIN is also accepted dynamically.

| Code | 6-Digit BIN | Bank Name | Common Aliases |
| :--- | :--- | :--- | :--- |
| `MB` | `970422` | MBBank | `MBBANK`, `MBB`, `MB-OPENAPI` |
| `VCB` | `970436` | Vietcombank | `VIETCOMBANK` |
| `ICB` | `970415` | VietinBank | `VIETINBANK`, `VIETTIN`, `VTB`, `CTG` |
| `ACB` | `970416` | ACB | `ACHAU` |
| `BIDV` | `970418` | BIDV | `BID` |
| `TCB` | `970407` | Techcombank | `TECHCOMBANK` |
| `TPB` | `970423` | TPBank | `TPBANK` |
| `VPB` | `970432` | VPBank | `VPBANK` |
| `AGR` / `VBA` | `970405` | Agribank | `AGRIBANK`, `VBA` |
| `STB` | `970403` | Sacombank | `SACOMBANK` |
| `HDB` | `970437` | HDBank | `HDBANK` |
| `VIB` | `970441` | VIB | `VIB` |
| `SHB` | `970443` | SHB | `SHB` |
| `MSB` | `970426` | MSB | `MSB` |
| `OCB` | `970448` | OCB | `OCB` |
| `EIB` | `970431` | Eximbank | `EXIMBANK` |
| `LPB` | `970449` | LPBank | `LPBANK` |
| `SEAB` | `970440` | SeABank | `SEABANK` |
| `CAKE` | `546034` | Cake by VPBank | `CAKE` |
| `TIMO` | `963388` | Timo by BVBank | `TIMO` |
| `VTLMONEY` | `971005` | Viettel Money | `VTM`, `VIETTELMONEY` |
| `VNPTMONEY` | `971011` | VNPT Money | `VNPT`, `VNPTMONEY` |

*Personal e-wallet dynamic QR support:* Fpay also encodes NAPAS 247 personal MoMo (`971025` + tag `62.05` `referenceLabel`, or legacy `99MM` + `tag80`) and ZaloPay (`970454` `99ZP...`) QR payloads.

## 2. Multi-Chain Crypto QR Rails (Auto-Omits NAPAS 247 Logo)

Crypto QR cards automatically replace the NAPAS 247 footer with a clean `Fpay.vn | <CHAIN>` footer. Pass `eip681=true` on EVM chains to encode EIP-681 token-transfer URIs.

| Code | Chain / Network | Accepted Aliases |
| :--- | :--- | :--- |
| `BEP20` | Tether USDT · BNB Smart Chain (`0x55d398326f99059fF775485246999027B3197955`) | `BEP-20`, `USDT`, `BSC`, `BINANCE`, `USDT-BEP20` |
| `TRC20` | Tether USDT · TRON (`TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t`) | `TRC-20`, `TRON`, `USDT-TRC20` |
| `ARB` | Tether USDT · Arbitrum One | `ARBITRUM`, `USDT-ARB` |
| `POLYGON` | Tether USDT · Polygon PoS | `MATIC`, `USDT-POLYGON` |
| `SOL` | Tether USDT · Solana SPL | `SOLANA`, `USDT-SOL` |
| `TON` | Tether USDT · The Open Network | `USDT-TON` |
| `LTC` | Litecoin Mainnet (Watch-Only) | `LITECOIN` |
| `BTC` | Bitcoin Mainnet (Watch-Only) | `BITCOIN` |

## 3. Templates & Visual Card Styles (`A` .. `H`)

| Style | Name | Best Use Case |
| :--- | :--- | :--- |
| `H` *(default)* | Ultra-Compact | Checkout widgets & small modal containers (>82% QR density). |
| `A` | Classic Embed | Clean emerald border, centered brand header, `NAPAS 247 \| Bank` footer. |
| `B` | Scanner Brackets | Brand × Bank pill header with 4 emerald corner scanner brackets. |
| `C` | Emerald Top Bar | Bold emerald header strip with bank pill logo. |
| `D` | Obsidian Dark | Dark carbon outer frame with high-contrast white QR core. |
| `E` | Clean Split Header | Subtle emerald accent line with split Brand / Bank header. |
| `F` | Gradient Frame | Emerald-to-blue gradient frame with `QR 24/7` badge. |
| `G` | Soft Mint Pass | Soft mint background hugging a rounded white QR card. |

**Template aliases:**
- `compact` *(default)*: Balanced checkout card.
- `card` (aliases: `print`, `standee`, `full`): Full printable / counter display card.
- `qr_only` (aliases: `qronly`, `minimal`, `raw`): Pure scannable matrix with quiet zone, ideal for custom UI frames.

## 4. Programmatic JSON Endpoint (`POST /api/v2/qr`)

```json
POST https://pay.netz.vn/api/v2/qr
Content-Type: application/json

{
  "bank": "MB",
  "accountNo": "0123456789",
  "accountName": "NGUYEN VAN A",
  "amount": 150000,
  "addInfo": "DH1024",
  "template": "compact",
  "style": "H",
  "showInfo": true,
  "size": 800
}
```

Returns `{ ok, status, standard, emvcoPayload, crc16, bankCode, bankBin, bankName, accountNo, accountName, amount, addInfo, qrImageUrl, qrCompactUrl, qrCardUrl, qrOnlyUrl, qrSvgUrl, qrDataUri, urls }`.

## 5. Banking-App Deep-Links (`GET /api/v2/deeplinks`)

Returns all 35 Vietnamese banking apps with `appId`, `appName`, `iosScheme`, `androidPackage`, and (when `bank` & `accountNo` are provided) pre-filled `launchUrl` and `androidIntentUri`. Five major apps support full amount + memo autofill directly on launch.

## 6. Zero-Fee NAPAS Account Lookup (`POST /api/v2/lookup`)

```json
POST https://pay.netz.vn/api/v2/lookup
Content-Type: application/json

{
  "bank": "VCB",
  "accountNumber": "1012345678"
}
```

Returns resolved uppercase account holder name backed by Fpay's 6-hour lookup cache so checkout forms can confirm beneficiary names before showing a QR code.
