# Fpay.vn REST API Endpoint Reference

Base URL: `https://pay.netz.vn`

## 1. Unified & Bank History Endpoints

All history routes accept a merchant Access Token (`{token}`) issued in `https://pay.netz.vn/dashboard/banks`.

| Method | Route | Version | Target / Notes |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/v2/history/{token}` | V2 Unified | Auto-routes across all 5 token stores (Bank, OpenAPI, VCB Native, VietinBank iPay Native, Crypto/LTC, PayPal). |
| `GET` | `/openapimbbankv2/{token}` | V2 | MBBank OpenAPI V2 (OTP-only VQR, 1–2s sync). |
| `GET` | `/historyapimbbankv2/{token}` | V2 | Alias for MBBank OpenAPI V2 history. |
| `GET` | `/historyapimbbank/{token}` | V1 | Legacy `TranList` envelope (`creditAmount` / `debitAmount`). |
| `GET` | `/historyapimbv3/{pw}/{acc}/{token}` | V3 | Legacy V3 path (`{acc}` accepts account number, VQR, or wildcard `auto`). |
| `GET` | `/historyapiviettinv2/{token}` | V2 | VietinBank iPay Native (aliases: `/historyapivietinv2/{token}`, `/historyapiicbv2/{token}`). |
| `GET` | `/historyapivcbv2/{token}` | V2 | Vietcombank Native Digibank. |
| `GET` | `/historyapiacbv2/{token}` | V2 | ACB (automatically routes `fp_acb*` tokens vs native sessions). |
| `GET` | `/historyapisacombankv2/{token}` | V2 | Sacombank (`STB`). |
| `GET` | `/historyapitimov2/{token}` | V2 | Timo Digital Bank (`TIMO`). |
| `GET` | `/historyapicakev2/{token}` | V2 | Cake by VPBank (`CAKE`). |
| `GET` | `/historyapibinancev2/{token}` | V2 | Multi-chain USDT (`?source=all\|bep20\|pay`). |
| `GET` | `/historyapiltcv2/{token}` | V2 | Watch-Only Litecoin (`LTC`) on-chain transactions. |
| `GET` | `/historyapipaypalv2/{token}` | V2 | PayPal exact-cent USD transactions. |
| `GET` | `/paypaltransidv2/{token}/{tx_id}` | V2 | Single PayPal transaction verification by capture/transaction ID. |

### Standard V2 Transaction Wire Shape

```json
{
  "status": "success",
  "message": "Thành công",
  "bank": "MB",
  "account": "0123456789",
  "transactions": [
    {
      "transactionID": "FT263489012345",
      "amount": 150000,
      "description": "MBVCB.123456.DH1024",
      "transactionDate": "14/12/2026 19:20:05",
      "type": "IN"
    }
  ]
}
```

## 2. Public Utility, QR & Discovery Endpoints

| Method | Route | Auth | Purpose |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/health` | Public | Live server + MariaDB health probe and p99 latency. |
| `GET` | `/openapi.json` | Public | Machine-readable OpenAPI specification. |
| `GET` | `/api/v2/banks` | Public | Complete 78-bank Vietnamese NAPAS catalog with BINs and logos. |
| `GET` | `/qr/{bank}-{accountNo}-{template}.{ext}` | Public | Self-hosted Retina PNG/SVG QR (`card`, `compact`, `qr_only`). |
| `GET` | `/qr/{bank}/{accountNo}?format=png\|svg\|json` | Public | Direct QR image or JSON metadata response. |
| `GET` / `POST` | `/api/v2/qr` | Public | JSON QR payload + CRC16 + Base64 data URI + all self-hosted URLs. |
| `GET` | `/api/v2/deeplinks` | Public | 35 Vietnamese banking-app deep-link templates (5 with full autofill). |
| `POST` | `/api/v2/lookup` | Public / Session | 0đ NAPAS account holder name lookup (6-hour cache). |
| `POST` | `/api/v2/sandbox/simulate` | Session | Trigger synthetic sandbox webhook delivery for integration testing. |
| `POST` | `/api/v2/webhooks/{id}/replay` | Session | Replay a failed or historical webhook delivery from the outbox. |

## 3. Plan Tiers & Entitlement Reference

All Fpay plans include **0% transaction fees**. Multi-month billing discounts: **3 months (-5%)**, **6 months (-10%)**, **12 months (-20%)**.

| Plan Key | Name | Monthly Price | Included Scope |
| :--- | :--- | :--- | :--- |
| `trial` | Dùng thử 3 ngày | `0đ` | 1 account across 9 popular gateways (1 time per account). |
| `popular` | API Phổ Biến | `25.000đ` | 1 account/gateway × 9 gateways (`VCB`, `ACB`, `BIDV`, `ICB`, `TPB`, `STB`, `CAKE`, `VTM`, `TSR`). |
| `advanced` | Gói Nâng Cao | `40.000đ` | 1 account across 8 gateways (`TCB`, `VPB`, `TIMO`, `BINANCE/USDT`, `PAYPAL`, `LTC`, `TSR`, `VTM`). |
| `card_api` | API Gạch Thẻ | `15.000đ` | 1 account/gateway × `TSR`, `VTM`. |
| `team` | API TEAM | `40.000đ` | 2 accounts/gateway × 9 popular gateways. |
| `ultra_team` | API ULTRA TEAM | `350.000đ` | 10 accounts/gateway × 9 popular gateways. |
| `api_custom` | API Custom | À la carte | Pick gateways individually (Wallet/Card 10k, Popular 15k, Advanced/Crypto 25k, +15k extra slot, up to -25% multi-gateway + -20% annual). |

**Add-ons:**
- **MBBank OpenAPI (1 TK):** `40.000đ/tháng` (OTP-only VQR linking, zero bank password required).
- **Permanent Account Slot:** `+50.000đ/TK` one-time add-on for traditional plans.
- **Cloud Cron-Job Rental:** `5.000đ/tháng` (minimum 5-second interval).

## 4. Machine-Readable Error Envelope

```json
{
  "status": "error",
  "code": "IP_NOT_WHITELISTED",
  "message": "Địa chỉ IP máy chủ chưa nằm trong danh sách cho phép (IP Whitelist)."
}
```
