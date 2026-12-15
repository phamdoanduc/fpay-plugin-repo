---
name: fpay-cron-jobs
description: >-
  Guides setup, scheduling, renewal, testing, and log monitoring for Fpay.vn Cloud
  Cron-as-a-Service (5.000đ/tháng, 5s-3600s intervals, SSRF-guarded GET/POST runner,
  automatic atomic billing). Use when scheduling recurring HTTP polling endpoints,
  creating or renewing Fpay Cloud Cron jobs via /api/cron-jobs, inspecting execution
  logs, checking wallet balance before creating cron jobs, or diagnosing consecutive
  cron failures. Do not use for webhook delivery setup (use fpay-webhooks) or bank
  history parsing (use fpay-integration).
---

# Fpay.vn Cloud Cron-as-a-Service (`v1.2.0`)

Fpay operates an in-process Rust 5-second Tokio batch scheduler that reliably calls your public `GET` or `POST` HTTP endpoints on fixed intervals — ideal for triggering order reconciliation scripts, clearing expired invoices, or running shared-hosting cron URLs without needing a VPS.

Before purchasing or renewing Cloud Cron jobs, use Fpay MCP `v1.2.0` (`https://pay.netz.vn/mcp` Hybrid or `https://pay.netz.vn/mcp/oauth` OAuth 2.1): call `whoami` (`account:read`) to check your VND wallet balance and `deposit_info` (`account:read`) if top-up instructions are needed. Manage AI scopes (`cron:read`, `account:read`, `docs:read`) at `https://pay.netz.vn/mcp/permissions` (`https://pay.netz.vn/privacy` · `https://pay.netz.vn/terms`).

## Pricing & Engine Limits

| Spec | Value |
| :--- | :--- |
| **Price** | `5.000đ / tháng` per job (atomic wallet deduction; `30 * months` days). |
| **Billing Cycles (`months`)** | `1`, `3`, `6`, or `12` months. |
| **Supported Intervals (`intervalSec`)** | `5`, `10`, `15`, `30`, `60`, `300`, `900`, `3600` seconds (minimum `5s`). |
| **HTTP Methods** | `GET` *(default)* or `POST`. |
| **Execution Timeout** | `10 seconds` per tick; maximum `2` SSRF-rechecked redirects. |
| **Response Capture** | Reads up to `512 bytes` and stores a UTF-8 safe `220`-character snippet per run. |
| **Quota & Log Retention** | Up to `50` jobs per user; run logs retained for `7 days` (hourly cleanup). |

## REST API Endpoints

All `/api/cron-jobs*` routes require an authenticated Fpay dashboard session cookie. Call `docs_read` (`topic: "cron"`) or `check_health_and_plans` to verify live defaults.

| Method | Route | Purpose |
| :--- | :--- | :--- |
| `GET` | `/api/cron-jobs` | Lists user's jobs plus `{ config, walletBalance, jobs }`. |
| `POST` | `/api/cron-jobs` | Atomically charges `5.000đ * months` and creates an active job. |
| `GET` | `/api/cron-jobs/{id}` | Returns `{ ok: true, job, logs }` with recent HTTP status, latency, and snippets. |
| `PATCH` | `/api/cron-jobs/{id}` | Supports `action: "update"` (name/url/method/interval/status), `"test"` (manual run), or `"renew"` (extend by `months`). |
| `DELETE` | `/api/cron-jobs/{id}` | Permanently deletes a cron job. |

### Create a Cron Job (`POST /api/cron-jobs`)

```json
POST https://pay.netz.vn/api/cron-jobs
Content-Type: application/json

{
  "name": "Sync MBBank Orders",
  "url": "https://shop.example.com/cron/fpay-sync?key=YOUR_CRON_SECRET",
  "method": "GET",
  "intervalSec": 15,
  "months": 3
}
```

### Trigger Manual Test or Renew (`PATCH /api/cron-jobs/{id}`)

```json
// Immediate one-off test run
{ "action": "test" }

// Renew for 6 additional months (30.000đ)
{ "action": "renew", "months": 6 }

// Pause or adjust interval
{ "action": "update", "status": "paused", "intervalSec": 30 }
```

## Production Best Practices

1. **Protect your cron target URL with a secret token.** Require a high-entropy header or query token (`?key=...`) and validate it in constant time so arbitrary third parties cannot trigger your job.
2. **Return fast `200 OK` (< 3s) and keep handlers idempotent.** Because Fpay enforces a 10-second HTTP timeout and advances `next_run_at` atomically before execution, long-running jobs should lock via DB/Redis mutex and return compact JSON (`{"ok":true,"processed":2}`) that fits cleanly inside the 220-character log snippet.
3. **Ensure public HTTPS reachability (SSRF Guard).** Fpay validates DNS resolution on the initial URL and every redirect hop (max 2 hops), rejecting `localhost`, RFC1918 private networks (`10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`), loopback, and cloud metadata IPs.
4. **Monitor `consecutiveFails` and `remainingDays`.** Poll `GET /api/cron-jobs/{id}` or watch Dashboard alerts for non-2xx `lastHttpStatus`, spikes in `lastLatencyMs`, or expiring jobs before `isExpired` flips to `true`.
