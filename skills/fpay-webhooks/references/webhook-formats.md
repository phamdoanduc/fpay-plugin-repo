# Fpay.vn Multi-Format Webhook Payloads & Signing Reference

## 1. `fpay_native` (Recommended)

### Headers Sent
```http
Content-Type: application/json
User-Agent: Fpay-Webhook/1.0 (+https://fpay.vn)
X-Fpay-Event-Id: evt_9a7b2c...
X-Fpay-Event-Type: transaction.in
X-Fpay-Delivery-Attempt: 1
X-Fpay-Timestamp: 1765714800
X-Fpay-Signature: sha256=<hmac_sha256(secret, "{timestamp}.{raw_body}")>
signature: <hmac_sha256(secret, raw_body)>
webhook-id: evt_9a7b2c...
webhook-timestamp: 1765714800
webhook-signature: v1,<base64(hmac_sha256(key_bytes, "{event_id}.{timestamp}.{raw_body}"))>
```

### JSON Body
```json
{
  "id": "evt_9a7b2c3d4e5f",
  "event": "transaction.in",
  "created_at": "2026-12-14T12:20:00Z",
  "sandbox": false,
  "data": {
    "transaction_id": 48291,
    "bank_code": "MB",
    "bank_bin": "970422",
    "bank_name": "MBBank",
    "account_number": "0123456789",
    "virtual_account": null,
    "type": "IN",
    "amount": 150000,
    "amount_text": "150000",
    "currency": "VND",
    "balance_after": 12500000,
    "payment_code": "DH1024",
    "content": "MBVCB.88912.DH1024",
    "reference_code": "FT263489012345",
    "counter_account_name": "NGUYEN VAN A",
    "counter_account_number": "1012345678",
    "counter_bank_bin": "970436",
    "transaction_date_vn": "2026-12-14 19:20:00",
    "transaction_timestamp": "2026-12-14T19:20:00+07:00"
  }
}
```

### Verification Options (Use #1 for New Code)
1. **Timestamp-Bound Fpay HMAC (`X-Fpay-Signature`):** Strip optional `sha256=`, check `abs(now - X-Fpay-Timestamp) <= 300`, compare constant-time against `hex(HMAC-SHA256(secret, "{X-Fpay-Timestamp}.{raw_body}"))`.
2. **Standard Webhooks (`webhook-signature`):** Compatible with `standardwebhooks` / Svix SDKs (`v1,<base64>` over `{webhook-id}.{webhook-timestamp}.{raw_body}`).
3. **Legacy Raw HMAC (`signature`):** `hex(HMAC-SHA256(secret, raw_body))`.

---

## 2. `sepay` (12-Field Drop-In Compatible)

- `id`, `transferAmount`, and `accumulated` are strictly JSON integers.
- `code` is pre-extracted (empty string `""` when unmatched, never `null`).
- `Authorization: Apikey <KEY>` is normalized to strictly alphanumeric `[A-Za-z0-9]{10,}` (32 chars when generated) so strict PHP `ctype_alnum()` checks pass.
- Also sends `X-SePay-Timestamp` and `X-SePay-Signature: sha256=HMAC-SHA256(secret, "{ts}.{raw_body}")`.

```json
{
  "id": 48291,
  "gateway": "MBBank",
  "transactionDate": "2026-12-14 19:20:00",
  "accountNumber": "0123456789",
  "subAccount": "",
  "code": "DH1024",
  "content": "MBVCB.88912.DH1024",
  "transferType": "in",
  "description": "BankAPINotify MBVCB.88912.DH1024",
  "transferAmount": 150000,
  "referenceCode": "FT263489012345",
  "accumulated": 12500000
}
```

---

## 3. `casso_v1` (Legacy Array Drop-In)

- Header: `secure-token: <secret>` (verify with constant-time compare).
- `data` is ALWAYS an array and includes both `subAccId` and `bank_sub_acc_id` for broad WooCommerce/PHP handler compatibility.

```json
{
  "error": 0,
  "data": [
    {
      "id": 48291,
      "tid": "FT263489012345",
      "description": "MBVCB.88912.DH1024",
      "amount": 150000,
      "cusum_balance": 12500000,
      "when": "2026-12-14 19:20:00",
      "subAccId": "0123456789",
      "bank_sub_acc_id": "0123456789",
      "bankName": "MBBank",
      "bankAbbreviation": "MB",
      "virtualAccount": "",
      "virtualAccountName": "",
      "corresponsiveName": "NGUYEN VAN A",
      "corresponsiveAccount": "1012345678",
      "corresponsiveBankId": "970436",
      "corresponsiveBankName": "Vietcombank"
    }
  ]
}
```

---

## 4. `casso_v2` (HMAC-SHA512 Sorted JSON)

- Header: `X-Casso-Signature: t=<13_digit_unix_ms>,v1=<hmac_sha512_hex>`.
- Canonical message: `"{t}.{recursively_sorted_compact_json}"` (keys sorted recursively `A -> Z`, zero spaces after `:` or `,`).
- `data` is a single JSON object (not an array).

```js
// Verification sketch (Node.js)
function verifyCassoV2(rawSortedJson, sigHeader, secret) {
  const parts = Object.fromEntries(sigHeader.split(",").map((p) => p.split("=")));
  const expected = crypto
    .createHmac("sha512", secret)
    .update(`${parts.t}.${rawSortedJson}`)
    .digest("hex");
  return crypto.timingSafeEqual(Buffer.from(parts.v1 || ""), Buffer.from(expected));
}
```

---

## 5. `payos` (Alphabetical `ksort` HMAC-SHA256)

- No auth header; `"signature"` is embedded at the root of the JSON body.
- Signing algorithm:
  1. Take all key/value pairs inside `payload.data`.
  2. Sort keys alphabetically (`A -> Z`).
  3. Convert `null` / `"null"` / `"undefined"` values to empty string `""`; serialize primitives directly.
  4. Join as `key1=val1&key2=val2&...` (raw, NOT URL-encoded).
  5. Compute `hex(HMAC-SHA256(checksumKey, joinedString))` and compare in constant time against `payload.signature`.
- **Test-Ping Handling:** When a merchant triggers Test Webhook in PayOS mode, Fpay sets `data.reference = "MA_GIAO_DICH_THU_NGHIEM"` and `data.desc = "Giao dich thu nghiem"`. Your receiver should return HTTP `200` with `{ "success": true }` without crediting any real order.

---

## 6. Outbox Replay & Local Verification

- **MCP Quick Check:** Call `verify_webhook_signature` with `{ format, raw_body, secret, signature, timestamp }` to confirm exact digest parity.
- **Replay a Missed Delivery:**
  ```http
  POST https://pay.netz.vn/api/v2/webhooks/{deliveryId}/replay
  Cookie: <authenticated dashboard session>
  ```
- **Per-Account Native Webhook Configuration (VietinBank iPay):**
  ```http
  POST https://pay.netz.vn/api/native-banks/vtb/{id}/webhook
  Content-Type: application/json

  {
    "webhookUrl": "https://api.example.com/webhooks/fpay",
    "webhookSecret": "your_strong_secret",
    "webhookFormat": "fpay_native"
  }
  ```
