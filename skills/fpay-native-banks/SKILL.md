---
name: fpay-native-banks
description: >-
  Guides setup, session lifecycle, pause/resume for mobile app sharing, and V1/V2/V3
  polling for Fpay.vn Vietnamese bank gateways: VietinBank iPay Native (3s auto-relogin),
  Vietcombank Native (browser OTP + mobile pause/resume), MBBank OpenAPI V2 (OTP-only
  VQR), ACB, BIDV, Techcombank, TPBank, Sacombank, Cake, Timo, Viettel Money, and TSR.
  Use when connecting a native bank account, handling session kickouts or phone login
  pauses, choosing between OpenAPI and Native gateways, or troubleshooting bank sync
  delays. Do not use for QR rendering (use fpay-qr-engine), crypto USDT/LTC (use
  fpay-crypto-usdt), or webhook signature debugging (use fpay-webhooks).
---

# Fpay.vn Native Bank Gateways (`v1.2.0`)

Fpay runs high-speed pure-Rust native engines alongside official OpenAPI integrations so merchants receive 1–15 second transaction updates without sharing bank transfer OTPs.

Use Fpay MCP `v1.2.0` (`https://pay.netz.vn/mcp` Hybrid or `https://pay.netz.vn/mcp/oauth` OAuth 2.1; manage scopes at `https://pay.netz.vn/mcp/permissions`, legal at `/privacy` & `/terms`) to check live gateway health (`check_health_and_plans`), inspect active plan slots (`whoami`), and verify incoming transfers (`get_transactions`, `verify_payment`). Outbound transfers and withdrawals are permanently excluded from MCP.

## Gateway Selection Guide

| Gateway | Speed | Auth Model | Best For |
| :--- | :--- | :--- | :--- |
| **MBBank OpenAPI V2 (`MB`)** | **1–2s** | OTP-only VQR linking (no password stored) | Highest reliability, zero phone-login conflicts, instant VQR reconciliation (`40.000đ/tháng` add-on). |
| **VietinBank iPay Native (`ICB`/`VTB`)** | **3s** | Native iPay session with Rust `<0.1ms` auto-SVG captcha & transparent auto-relogin | High-volume merchants wanting 3s speed inside `popular` (`25.000đ/tháng`) with automatic recovery after kickouts. |
| **Vietcombank Native (`VCB`)** | **15s** | Human-entered captcha + 1-time trusted browser OTP binding | VCB personal/business accounts with explicit Pause/Resume toggle when using the VCB mobile app. |
| **ACB / BIDV / TPB / STB / CAKE / VTM / TSR** | **5–15s** | Native / V1–V2 gateway connectors | Included in `popular` (`25.000đ/tháng`) or `card_api` (`15.000đ/tháng`). |
| **TCB / VPB / TIMO** | **5–15s** | Advanced gateway connectors | Included in `advanced` (`40.000đ/tháng`) or `api_custom`. |

## Workflow

1. **Confirm plan eligibility, active slots & maintenance status.**
   - Call `check_health_and_plans` (`docs:read`) or `docs_read` (`topic: "vcb"`, `"vietinbank"`, or `"mbbank_openapi"`) before onboarding a gateway.
   - Call `whoami` (`account:read`) to check current plan expiry, connected bank slots, and VND balance; call `deposit_info` if a balance top-up is needed before upgrading.
2. **Connect the bank account in Dashboard (`https://pay.netz.vn/dashboard/banks`).**
   - **MBBank OpenAPI:** Link via OTP + VQR only — never enter your MB password. Poll `/openapimbbankv2/{token}` or `/api/v2/history/{token}`.
   - **VietinBank iPay Native:** Log in via `/api/native-banks/vtb/login`; Fpay's Rust engine solves iPay's SVG captcha in `<0.1ms`, polls every 3s, and automatically re-authenticates if a mobile login or upstream timeout drops the session.
   - **Vietcombank Native:** Fetch same-session captcha (`GET /api/native-banks/vcb/captcha`), submit login (`POST /api/native-banks/vcb/login`), and complete the one-time trusted browser OTP (`POST /api/native-banks/vcb/verify-otp`).
3. **Share your phone banking app safely (Pause / Resume).**
   - Vietnamese mobile banking apps enforce single-session limits. Before logging into Vietcombank or VietinBank on your phone, call **Pause** (`POST /api/native-banks/vcb/{id}/toggle-pause` or `POST /api/native-banks/vtb/{id}/toggle-pause`) or click Pause in Dashboard.
   - When finished on mobile, click **Resume** — VietinBank resumes immediately via auto-relogin; Vietcombank resumes cleanly or prompts a quick re-login if the bank invalidated the browser session.
4. **Configure webhooks or poll V2 history.**
   - Prefer webhooks (`POST /api/native-banks/vtb/{id}/webhook` or Dashboard Webhook settings) plus fallback polling on `GET /api/v2/history/{token}`.
   - Use manual `POST /api/native-banks/{vcb|vtb}/{id}/sync` only for immediate on-demand testing, never inside tight loops.

## Operational Guardrails

- **Never bypass VCB captcha in scripts:** Fpay's VCB Native flow intentionally uses human-entered same-session captcha + one-time browser OTP binding.
- **Mind `ACB` route auto-detection:** `/historyapiacbv2/{token}` inspects the token prefix (`fp_acb*` vs native) and routes automatically — prefer `/api/v2/history/{token}` for unified handling.
- **Avoid double-polling:** Running both a 1-second external cron and native background polling triggers `RATE_LIMITED` (`429`); rely on webhooks + 15–30s safety polls.

## References

- Complete route list, alias mappings, V1/V2/V3 paths, and sync-state troubleshooting: [bank-gateways.md](./references/bank-gateways.md)
