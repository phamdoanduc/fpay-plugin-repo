---
name: fpay-qr-engine
description: >-
  Generates and customizes Fpay.vn self-hosted EMVCo QR chuyển khoản NAPAS 247 (78
  Vietnamese banks + e-wallets) and 8-chain crypto QR images (PNG/SVG/JSON), card
  templates (card, compact, qr_only), visual styles A-H, 35 banking-app deep-links,
  0đ NAPAS account lookups, and authenticated merchant deposit QR guidance. Use when
  rendering checkout QR codes, building QR embeds, selecting bank BINs/aliases,
  launching mobile banking apps, looking up recipient account names, or fetching wallet
  top-up QR codes. Do not use for transaction history polling (use fpay-integration)
  or webhook signature verification (use fpay-webhooks).
---

# Fpay.vn Self-Hosted QR Engine (`v1.2.0`)

Fpay renders `<1.5ms` Retina PNG and crisp SVG payment QR codes directly from `https://pay.netz.vn` — zero external QR CDN dependency, full NAPAS 247 EMVCo CRC16 compliance, and automatic crypto-rail rendering (omitting the NAPAS 247 badge for crypto wallets).

Available via Dual MCP Endpoints (`https://pay.netz.vn/mcp` Hybrid & `https://pay.netz.vn/mcp/oauth` OAuth 2.1, scopes `banks:read`, `qr:generate`, `account:read`; permissions at `https://pay.netz.vn/mcp/permissions`, legal at `/privacy` & `/terms`).

## Workflow

1. **Resolve bank or chain code.**
   - Call the `list_banks` MCP tool (`banks:read`, public on `/mcp`) or `GET https://pay.netz.vn/api/v2/banks` to look up any of the 78 Vietnamese NAPAS banks (by short code like `MB`, `VCB`, `ICB`, `ACB`, 6-digit BIN like `970422`, or alias) or 8 crypto rails (`BEP20`, `TRC20`, `ARB`, `POLYGON`, `SOL`, `TON`, `LTC`, `BTC`).
2. **Generate a live preview & embed URL.**
   - Call the `generate_qr` MCP tool (`qr:generate`, renders the interactive `Fpay QR Studio` MCP App `ui://fpay/qr-studio.html` directly in-chat alongside `qrUrl`, `imgTag`, `emvcoPayload`, and `crc16`).
   - For topping up a merchant's own Fpay.vn wallet balance, call `deposit_info` (`account:read`) to obtain the official receiving bank account, transfer memo `FPAYNAP{user_id}`, self-hosted QR URL `https://pay.netz.vn/qr/{bank}-{stk}-card.png?addInfo=FPAYNAP{user_id}`, and 0%-fee USDT BEP-20 deposit address.
   - Or construct any deterministic self-hosted URL directly:
     ```text
     https://pay.netz.vn/qr/{bank}-{accountNo}-{template}.{ext}?amount={amount}&addInfo={memo}&accountName={name}&style=H&showInfo=0&size=800
     ```
3. **Choose the right endpoint format:**
   - **Direct `<img>` embed (fastest):** `GET /qr/{bank}-{accountNo}-{template}.{ext}` (`.png` or `.svg`).
   - **Slash-separated image or JSON metadata:** `GET /qr/{bank}/{accountNo}?format=png|svg|json`.
   - **Full JSON payload + Base64 data URI + all template URLs:** `GET` or `POST /api/v2/qr`.
4. **Add mobile bank app launch buttons (optional).**
   - Query `GET /api/v2/deeplinks?bank={bank}&accountNo={accountNo}&amount={amount}&memo={memo}` to obtain pre-filled launch links for 35 Vietnamese banking apps (5 with full transfer autofill).
5. **Verify recipient account holder name before checkout (optional).**
   - Call `POST /api/v2/lookup` with `{ "bank": "MB", "accountNumber": "0123456789" }` for 0đ NAPAS account name lookup (cached 6 hours).

## URL Parameters Quick Reference

| Parameter | Values / Default | Notes |
| :--- | :--- | :--- |
| `template` | `compact` *(default)*, `card`, `qr_only` | `compact` for checkout modals, `card` for printed/standee cards, `qr_only` for raw QR matrix. |
| `ext` / `format` | `png` *(default)*, `svg`, `json` | PNG is Retina `800px` by default; SVG is infinitely scalable vector. |
| `style` | `A` .. `H` *(default `H`)* | `H` = Ultra-Compact (>82% QR area); `A`..`G` = branded cards (`D` = Obsidian Dark). |
| `showInfo` | `0` *(default)*, `1` | Displays recipient name, account number, amount, and memo inside the rendered card. |
| `size` | `200`..`1200` *(default `800`)* | Output PNG width in pixels. |
| `amount` | Positive number | VND integer for VN banks; decimal string (`10.0042`) for crypto rails. |
| `addInfo` | String (`<= 50` chars) | Vietnamese diacritics & `đ`/`Đ` are automatically normalized to ASCII uppercase before CRC16. |
| `accountName` | String | Displayed when `showInfo=1` and in checkout metadata. |
| `download` | `1` | Sets `Content-Disposition: attachment; filename="fpay-qr-..."` for one-click download buttons. |

## Strict Rules

- **Always use `https://pay.netz.vn/qr/...` or `https://pay.netz.vn/api/v2/qr`.** Never link external third-party QR image hosts or legacy deprecated aliases.
- **Keep visible UI labels white-label:** Use `QR chuyển khoản NAPAS 247`, `Fpay QR`, or `EMVCo QR`.
- **Keep memos under 50 ASCII characters** (Fpay converts `đ`/`Đ` → `d`/`D` before NFD stripping so order codes like `DH1024` stay scan-safe across all banking apps).

## References

- Bank BINs, 8 crypto rails, styles `A..H`, 35 deep-link apps, and lookup schema: [banks-and-templates.md](./references/banks-and-templates.md)
