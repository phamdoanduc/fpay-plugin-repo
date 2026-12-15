# Fpay.vn Framework Integration Examples

All examples follow Fpay security defaults:
- Credentials come strictly from environment variables (`FPAY_TOKEN`, `FPAY_WEBHOOK_SECRET`).
- Webhook signatures are verified in **constant time** against the **raw body**.
- Crediting enforces a **`UNIQUE(transaction_id)`** database guard inside an atomic transaction.
- Checkout QR URLs always use self-hosted `https://pay.netz.vn/qr/...`.

---

## 1. Database Schema (Idempotency Foundation)

```sql
CREATE TABLE payment_transactions (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  transaction_id VARCHAR(128) NOT NULL,
  order_code VARCHAR(64) NOT NULL,
  amount BIGINT NOT NULL,
  bank_code VARCHAR(32) NOT NULL,
  raw_description TEXT NOT NULL,
  credited_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uniq_fpay_tx_id (transaction_id),
  INDEX idx_order_code (order_code)
);
```

---

## 2. Next.js (App Router — TypeScript)

### QR Helper (`lib/fpay.ts`)
```ts
export function buildFpayQrUrl(params: {
  bank: string;
  accountNo: string;
  amount: number;
  orderCode: string;
  accountName?: string;
  template?: "card" | "compact" | "qr_only";
}) {
  const tpl = params.template ?? "compact";
  const qs = new URLSearchParams({
    amount: String(Math.round(params.amount)),
    addInfo: params.orderCode,
  });
  if (params.accountName) qs.set("accountName", params.accountName);
  return `https://pay.netz.vn/qr/${encodeURIComponent(params.bank)}-${encodeURIComponent(params.accountNo)}-${tpl}.png?${qs.toString()}`;
}
```

### Webhook Handler (`app/api/webhooks/fpay/route.ts`)
```ts
import crypto from "crypto";
import { NextResponse } from "next/server";

function verifyFpaySignature(rawBody: string, secret: string, headers: Headers): boolean {
  const ts = headers.get("x-fpay-timestamp");
  const sigHeader = headers.get("x-fpay-signature");
  const legacySig = headers.get("signature");

  if (ts && sigHeader) {
    const skew = Math.abs(Math.floor(Date.now() / 1000) - Number(ts));
    if (!Number.isFinite(skew) || skew > 300) return false;
    const provided = sigHeader.replace(/^sha256=/i, "").trim().toLowerCase();
    const expected = crypto.createHmac("sha256", secret).update(`${ts}.${rawBody}`).digest("hex");
    if (provided.length !== expected.length) return false;
    return crypto.timingSafeEqual(Buffer.from(provided, "utf8"), Buffer.from(expected, "utf8"));
  }

  if (legacySig) {
    const provided = legacySig.replace(/^sha256=/i, "").trim().toLowerCase();
    const expected = crypto.createHmac("sha256", secret).update(rawBody).digest("hex");
    if (provided.length !== expected.length) return false;
    return crypto.timingSafeEqual(Buffer.from(provided, "utf8"), Buffer.from(expected, "utf8"));
  }
  return false;
}

export async function POST(req: Request) {
  const secret = process.env.FPAY_WEBHOOK_SECRET;
  if (!secret) return NextResponse.json({ ok: false }, { status: 500 });

  const rawBody = await req.text();
  if (!verifyFpaySignature(rawBody, secret, req.headers)) {
    return NextResponse.json({ ok: false, error: "Invalid signature" }, { status: 401 });
  }

  const payload = JSON.parse(rawBody);
  if (payload.event !== "transaction.in") {
    return NextResponse.json({ ok: true, ignored: true });
  }

  const txRef = String(payload.data?.reference_code || payload.id);
  const amount = Number(payload.data?.amount || 0);
  const paymentCode = String(payload.data?.payment_code || "").toUpperCase();

  // Execute atomic DB insert with UNIQUE(transaction_id) and mark order paid
  // await creditOrderIdempotently({ txRef, amount, paymentCode });
  return NextResponse.json({ ok: true, txRef, amount, paymentCode });
}
```

---

## 3. Laravel (PHP 8.2+)

```php
<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class FpayWebhookController extends Controller
{
    public function handle(Request $request)
    {
        $secret = (string) config('services.fpay.webhook_secret');
        $rawBody = $request->getContent();
        $ts = $request->header('X-Fpay-Timestamp');
        $sigHeader = (string) $request->header('X-Fpay-Signature', '');
        $legacySig = (string) $request->header('signature', '');

        $valid = false;
        if ($ts && $sigHeader !== '') {
            if (abs(time() - (int) $ts) <= 300) {
                $provided = strtolower(preg_replace('/^sha256=/i', '', trim($sigHeader)));
                $expected = hash_hmac('sha256', "{$ts}.{$rawBody}", $secret);
                $valid = hash_equals($expected, $provided);
            }
        } elseif ($legacySig !== '') {
            $provided = strtolower(preg_replace('/^sha256=/i', '', trim($legacySig)));
            $expected = hash_hmac('sha256', $rawBody, $secret);
            $valid = hash_equals($expected, $provided);
        }

        if (!$valid) {
            return response()->json(['ok' => false, 'error' => 'Invalid signature'], 401);
        }

        $payload = json_decode($rawBody, true, 512, JSON_THROW_ON_ERROR);
        if (($payload['event'] ?? '') !== 'transaction.in') {
            return response()->json(['ok' => true, 'ignored' => true]);
        }

        $data = $payload['data'] ?? [];
        $txId = (string) ($data['reference_code'] ?? $payload['id']);
        $amount = (int) round((float) ($data['amount'] ?? 0));
        $code = strtoupper((string) ($data['payment_code'] ?? ''));

        DB::transaction(function () use ($txId, $amount, $code, $data) {
            $inserted = DB::table('payment_transactions')->insertOrIgnore([
                'transaction_id' => $txId,
                'order_code' => $code,
                'amount' => $amount,
                'bank_code' => (string) ($data['bank_code'] ?? ''),
                'raw_description' => (string) ($data['content'] ?? ''),
            ]);
            if ($inserted === 0) {
                return; // Already processed
            }
            // Mark matching pending order as paid where amount >= order.total
            DB::table('orders')
                ->where('code', $code)
                ->where('status', 'pending')
                ->where('total', '<=', $amount)
                ->update(['status' => 'paid', 'paid_at' => now()]);
        });

        return response()->json(['ok' => true]);
    }
}
```

---

## 4. Plain PHP Polling Worker (Cron-Safe)

```php
<?php
$token = getenv('FPAY_TOKEN');
$ch = curl_init("https://pay.netz.vn/api/v2/history/" . rawurlencode($token) . "?limit=30");
curl_setopt_array($ch, [
    CURLOPT_RETURNTRANSFER => true,
    CURLOPT_TIMEOUT => 10,
    CURLOPT_HTTPHEADER => ['Accept: application/json'],
]);
$res = curl_exec($ch);
$httpCode = curl_getinfo($ch, CURLINFO_HTTP_CODE);
curl_close($ch);

if ($httpCode !== 200 || $res === false) {
    exit(1);
}
$json = json_decode($res, true);
foreach ($json['transactions'] ?? [] as $tx) {
    if (($tx['type'] ?? '') !== 'IN' || (float) ($tx['amount'] ?? 0) <= 0) {
        continue;
    }
    // Match order code and INSERT IGNORE into payment_transactions(transaction_id)
}
```

---

## 5. Node.js / Express Webhook Middleware

Capture raw bytes before `express.json()` parses the payload:

```js
import express from "express";
import crypto from "crypto";

const app = express();
app.post("/webhooks/fpay", express.raw({ type: "application/json" }), (req, res) => {
  const rawBody = req.body.toString("utf8");
  const ts = req.get("x-fpay-timestamp") || "";
  const sig = (req.get("x-fpay-signature") || "").replace(/^sha256=/i, "").trim().toLowerCase();
  const expected = crypto
    .createHmac("sha256", process.env.FPAY_WEBHOOK_SECRET)
    .update(`${ts}.${rawBody}`)
    .digest("hex");

  const fresh = Math.abs(Math.floor(Date.now() / 1000) - Number(ts)) <= 300;
  const ok =
    fresh &&
    sig.length === expected.length &&
    crypto.timingSafeEqual(Buffer.from(sig), Buffer.from(expected));

  if (!ok) return res.status(401).json({ ok: false });
  const event = JSON.parse(rawBody);
  // Process event.data idempotently by event.data.reference_code
  return res.json({ ok: true, eventId: event.id });
});
```

---

## 6. Python (FastAPI)

```python
import hashlib, hmac, os, time
from fastapi import FastAPI, Header, HTTPException, Request

app = FastAPI()

@app.post("/webhooks/fpay")
async def fpay_webhook(
    request: Request,
    x_fpay_timestamp: str = Header(default=""),
    x_fpay_signature: str = Header(default=""),
):
    secret = os.environ["FPAY_WEBHOOK_SECRET"].encode("utf-8")
    raw_body = await request.body()
    if not x_fpay_timestamp or abs(int(time.time()) - int(x_fpay_timestamp)) > 300:
        raise HTTPException(status_code=401, detail="Stale timestamp")

    provided = x_fpay_signature.removeprefix("sha256=").strip().lower()
    signed = f"{x_fpay_timestamp}.".encode("utf-8") + raw_body
    expected = hmac.new(secret, signed, hashlib.sha256).hexdigest()
    if not hmac.compare_digest(provided, expected):
        raise HTTPException(status_code=401, detail="Invalid signature")

    payload = await request.json()
    return {"ok": True, "event_id": payload.get("id")}
```

---

## 7. Go (`net/http`)

```go
package fpay

import (
	"crypto/hmac"
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"io"
	"math"
	"net/http"
	"os"
	"strconv"
	"strings"
	"time"
)

func WebhookHandler(w http.ResponseWriter, r *http.Request) {
	raw, err := io.ReadAll(io.LimitReader(r.Body, 1<<20))
	if err != nil {
		http.Error(w, "bad body", http.StatusBadRequest)
		return
	}
	tsStr := r.Header.Get("X-Fpay-Timestamp")
	ts, err := strconv.ParseInt(tsStr, 10, 64)
	if err != nil || math.Abs(float64(time.Now().Unix()-ts)) > 300 {
		http.Error(w, "stale timestamp", http.StatusUnauthorized)
		return
	}
	provided := strings.ToLower(strings.TrimPrefix(strings.TrimSpace(r.Header.Get("X-Fpay-Signature")), "sha256="))
	mac := hmac.New(sha256.New, []byte(os.Getenv("FPAY_WEBHOOK_SECRET")))
	mac.Write([]byte(fmt.Sprintf("%s.%s", tsStr, raw)))
	expected := hex.EncodeToString(mac.Sum(nil))
	if !hmac.Equal([]byte(provided), []byte(expected)) {
		http.Error(w, "invalid signature", http.StatusUnauthorized)
		return
	}
	w.Header().Set("Content-Type", "application/json")
	w.Write([]byte(`{"ok":true}`))
}
```

---

## 8. Rust (`axum` + `hmac` + `subtle`)

```rust
use axum::{body::Bytes, http::{HeaderMap, StatusCode}, Json};
use hmac::{Hmac, Mac};
use serde_json::{json, Value};
use sha2::Sha256;
use subtle::ConstantTimeEq;

type HmacSha256 = Hmac<Sha256>;

pub async fn fpay_webhook(headers: HeaderMap, raw_body: Bytes) -> Result<Json<Value>, StatusCode> {
    let secret = std::env::var("FPAY_WEBHOOK_SECRET").map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    let ts = headers.get("x-fpay-timestamp").and_then(|v| v.to_str().ok()).ok_or(StatusCode::UNAUTHORIZED)?;
    let sig_raw = headers.get("x-fpay-signature").and_then(|v| v.to_str().ok()).ok_or(StatusCode::UNAUTHORIZED)?;
    let provided = sig_raw.trim().strip_prefix("sha256=").unwrap_or(sig_raw.trim()).to_ascii_lowercase();

    let mut mac = HmacSha256::new_from_slice(secret.as_bytes()).map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;
    mac.update(ts.as_bytes());
    mac.update(b".");
    mac.update(&raw_body);
    let expected = hex::encode(mac.finalize().into_bytes());

    if provided.len() != expected.len() || !bool::from(provided.as_bytes().ct_eq(expected.as_bytes())) {
        return Err(StatusCode::UNAUTHORIZED);
    }
    Ok(Json(json!({ "ok": true })))
}
```
