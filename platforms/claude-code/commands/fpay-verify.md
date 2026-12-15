---
description: Inspect and verify an Fpay.vn payment match (memo + amount), account status, or raw webhook signature
argument-hint: "[mode: payment|webhook|account] [memo/amount or payload/signature details]"
---

Inspect and verify an Fpay.vn payment, account status, or webhook signature based on: `$ARGUMENTS`

## Mode A — Webhook Signature Verification
If `$ARGUMENTS` includes a raw JSON webhook payload, header (`X-Fpay-Signature`, `X-Fpay-Timestamp`, `X-SePay-Signature`, `X-Casso-Signature`, `secure-token`, or `payos` `signature`), or secret:
1. Call the public Fpay MCP tool `verify_webhook_signature` with the exact raw body, format (`fpay_native`, `sepay`, `casso_v1`, `casso_v2`, or `payos`), signature, timestamp (if applicable), and secret.
2. Report:
   - Whether the signature matches in constant time
   - Expected vs. received digest (redacting the secret)
   - Timestamp skew check (flag if `> 300s`)
   - Common root causes if mismatched (parsed-then-reserialized JSON body, wrong secret, missing `{timestamp}.` prefix, or wrong webhook format).

## Mode B — Live Payment Matching Verification
If `$ARGUMENTS` asks to verify whether an order memo + amount has been received:
1. Ask the user for any missing parameters: order memo/code, expected amount (minimum or exact), gateway type if needed, and ensure they authenticated via OAuth 2.1 (`/mcp/oauth`), a scoped `fp_mcp_...` token from `https://pay.netz.vn/mcp/permissions`, or runtime `X-Fpay-Token` (never commit tokens to files).
2. Call `verify_payment` (or `get_transactions` to inspect recent incoming `type: "IN"` transfers when debugging memo typos or underpayments).
3. Summarize:
   - Match status (`paid` / `not_found` / `partial_amount`)
   - Matched `transactionID`, `amount`, `description`, `transactionDate`
   - Actionable diagnosis if unmatched (case sensitivity, bank stripped special characters, transfer underpayment, or gateway sync window).

## Mode C — Account Profile, Deposit Info & Gateway Health
- Call `whoami` (`account:read`) to check authenticated plan status, balance, and connected gateways, or `deposit_info` (`account:read`) for official top-up instructions.
- Call `check_health_and_plans` (public, zero auth) to confirm live Fpay.vn service status.
