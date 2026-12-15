# Fpay.vn Native Bank Gateways Reference

Base URL: `https://pay.netz.vn`

## 1. VietinBank iPay Native (`ICB` / `VTB`)

Accepted path bank aliases: `vtb`, `icb`, `vietinbank`, `viettin`.

| Method | Endpoint | Purpose |
| :--- | :--- | :--- |
| `POST` | `/api/native-banks/vtb/login` | Authenticate iPay account (Rust `<0.1ms` auto-SVG captcha, encrypts session & credentials for auto-relogin). |
| `GET` | `/api/native-banks/vtb/states` | Inspect live session states (`active`, `paused`, `reauth_required`), `lastSyncedAt`, `txCount`, `lastError`. |
| `POST` / `PATCH` | `/api/native-banks/vtb/{id}/toggle-pause` | Pause or resume 3-second poller cleanly when logging into VietinBank iPay on mobile. |
| `POST` / `PATCH` | `/api/native-banks/vtb/{id}/webhook` | Set or clear per-account `webhookUrl`, `webhookSecret`, and `webhookFormat` (`fpay_native`, `sepay`, `casso_v1`, `casso_v2`, `payos`). |
| `POST` | `/api/native-banks/vtb/{id}/sync` | Trigger an immediate single sync cycle. |
| `DELETE` | `/api/native-banks/vtb/{id}` | Remove native session and clean up credentials. |
| `GET` | `/historyapiviettinv2/{token}` | V2 JSON history (aliases: `/historyapivietinv2/{token}`, `/historyapiicbv2/{token}`). |
| `GET` / `POST` | `/historyapiviettin/{token}` | V1 legacy polymorphic history & balance envelope (aliases: `/historyapivietin/{token}`, `/historyapiicb/{token}`). |
| `GET` | `/historyapiviettinv3/{password}/{stk}/{token}` | V3 legacy path (accepts wildcard `auto` for `{stk}`). |

**Auto-Relogin Behavior:** When VietinBank returns a session-expired or mobile-kickout code, Fpay transparently executes `try_auto_relogin_vtb_session` on the next 3-second tick unless the merchant explicitly paused the session (`sync_state = "paused"`).

---

## 2. Vietcombank Native (`VCB`)

| Method | Endpoint | Purpose |
| :--- | :--- | :--- |
| `GET` | `/api/native-banks/vcb/captcha` | Fetch same-session VCB captcha challenge (`challengeId` + image; 5-minute TTL). |
| `POST` | `/api/native-banks/vcb/login` | Submit credentials + human-entered captcha answer using the matching `challengeId`. |
| `POST` | `/api/native-banks/vcb/verify-otp` | Complete one-time trusted browser OTP binding. |
| `GET` | `/api/native-banks/vcb/states` | Check live sync state, `lastSyncedAt`, `txCount`, and `lastError`. |
| `POST` / `PATCH` | `/api/native-banks/vcb/{id}/toggle-pause` | Pause 15-second poller before opening VCB Digibank on mobile, then resume after closing the app. |
| `POST` | `/api/native-banks/vcb/{id}/sync` | Trigger immediate on-demand sync (subject to 3s staleness guard). |
| `DELETE` | `/api/native-banks/vcb/{id}` | Disconnect and delete VCB session. |
| `GET` | `/historyapivcbv2/{token}` | V2 JSON history. |
| `GET` / `POST` | `/historyapivcb/{token}` | V1 legacy history & balance envelope. |
| `GET` | `/historyapivcbv3/{password}/{stk}/{token}` | V3 legacy path (`auto` wildcard supported). |

---

## 3. MBBank OpenAPI V2 (`MB`)

- **Auth model:** Official OTP-only VQR linking — no MBBank login password required.
- **Sync speed:** 1–2 seconds with real-time webhook push.
- **History routes:**
  - `GET /openapimbbankv2/{token}` *(canonical V2)*
  - `GET /historyapimbbankv2/{token}` *(V2 alias)*
  - `GET /historyapimbbank/{token}` *(V1 `TranList` format)*
  - `GET /historyapimbv3/{password}/{account}/{token}` *(V3; checks `{account}` against account number or VQR unless wildcard `auto` is passed)*
  - `GET /api/v2/history/{token}` *(unified V2)*

---

## 4. Other Supported Vietnamese Gateways

| Bank / Service | Code | Direct History / Balance Route | Unified V2 Supported |
| :--- | :--- | :--- | :--- |
| **ACB** | `ACB` | `GET /historyapiacbv2/{token}` (`fp_acb*` vs native auto-routed) | Yes (`/api/v2/history/{token}`) |
| **Sacombank** | `STB` | `GET /historyapisacombankv2/{token}` | Yes |
| **Timo Digital Bank** | `TIMO` | `GET /historyapitimov2/{token}` | Yes |
| **Cake by VPBank** | `CAKE` | `GET /historyapicakev2/{token}` | Yes |
| **TPBank** | `TPB` | `GET /historyapitpb/{token}` (V1) | Yes |
| **BIDV / TCB / VPB** | `BIDV`, `TCB`, `VPB` | Unified V2 history & webhooks | Yes |
| **Viettel Money** | `VTM` | Unified V2 history & webhooks | Yes |
| **TheSieuRe** | `TSR` | `GET /balancetsr/{token}` + Unified V2 | Yes |

## 5. Troubleshooting Sync States

| `syncState` | Meaning | Recommended Action |
| :--- | :--- | :--- |
| `active` | Healthy background polling & webhook dispatch running. | None. |
| `paused` | Intentionally paused by merchant (e.g. for mobile app usage). | Call `toggle-pause` to resume once mobile app session is closed. |
| `reauth_required` | Bank invalidated session (password changed, new device OTP needed, or VCB kickout). | Re-authenticate once in `https://pay.netz.vn/dashboard/banks`. |
