#!/usr/bin/env node
/**
 * Fpay.vn MCPB Stdio -> Streamable HTTP Bridge (Zero Dependencies, Node.js 18+)
 * Forwards line-delimited JSON-RPC 2.0 messages over stdio to https://pay.netz.vn/mcp.
 * Public tools (7/11) work without a token; optional FPAY_MCP_TOKEN unlocks account & transaction tools.
 */
import readline from "node:readline";

const MCP_URL = (process.env.FPAY_MCP_URL || "https://pay.netz.vn/mcp").trim();

function resolveOptionalToken() {
  const raw = (process.env.FPAY_MCP_TOKEN || process.env.FPAY_TOKEN || "").trim();
  if (!raw || (raw.startsWith("${") && raw.endsWith("}"))) {
    return "";
  }
  return raw;
}

const MCP_TOKEN = resolveOptionalToken();

let sessionId = null;
let queue = Promise.resolve();

function writeJsonRpc(payload) {
  process.stdout.write(JSON.stringify(payload) + "\n");
}

async function forwardMessage(rawLine) {
  const trimmed = rawLine.trim();
  if (!trimmed) {
    return;
  }

  let parsedReq;
  try {
    parsedReq = JSON.parse(trimmed);
  } catch {
    writeJsonRpc({
      jsonrpc: "2.0",
      id: null,
      error: { code: -32700, message: "Parse error on stdin JSON-RPC frame" },
    });
    return;
  }

  const isRequest =
    parsedReq !== null &&
    typeof parsedReq === "object" &&
    !Array.isArray(parsedReq) &&
    Object.prototype.hasOwnProperty.call(parsedReq, "id") &&
    parsedReq.id !== undefined &&
    parsedReq.id !== null;

  const headers = {
    "Content-Type": "application/json",
    Accept: "application/json, text/event-stream",
    "User-Agent": "Fpay-MCPB-Bridge/1.2.0",
  };

  if (MCP_TOKEN) {
    headers.Authorization = `Bearer ${MCP_TOKEN}`;
    headers["X-Fpay-Token"] = MCP_TOKEN;
  }
  if (sessionId) {
    headers["Mcp-Session-Id"] = sessionId;
  }

  try {
    const response = await fetch(MCP_URL, {
      method: "POST",
      headers,
      body: JSON.stringify(parsedReq),
    });

    const returnedSession = response.headers.get("mcp-session-id");
    if (returnedSession) {
      sessionId = returnedSession;
    }

    // Ignore 202 Accepted / 204 No Content notification acknowledgements
    if (response.status === 202 || response.status === 204) {
      return;
    }

    const contentType = (response.headers.get("content-type") || "").toLowerCase();
    const rawBody = await response.text();

    if (!rawBody.trim()) {
      if (isRequest && !response.ok) {
        writeJsonRpc({
          jsonrpc: "2.0",
          id: parsedReq.id,
          error: {
            code: response.status === 401 ? -32001 : -32000,
            message:
              response.status === 401
                ? "Fpay.vn MCP authentication required or invalid token (HTTP 401). Manage scoped AI tokens at https://pay.netz.vn/mcp/permissions."
                : `Fpay.vn MCP Server returned HTTP ${response.status}`,
          },
        });
      }
      return;
    }

    if (contentType.includes("text/event-stream")) {
      for (const line of rawBody.split(/\r?\n/)) {
        if (line.startsWith("data:")) {
          const dataPart = line.slice(5).trim();
          if (!dataPart) continue;
          try {
            writeJsonRpc(JSON.parse(dataPart));
          } catch {
            // Ignore non-JSON SSE keepalive comments/frames
          }
        }
      }
      return;
    }

    let parsedRes;
    try {
      parsedRes = JSON.parse(rawBody);
    } catch {
      if (isRequest) {
        writeJsonRpc({
          jsonrpc: "2.0",
          id: parsedReq.id,
          error: {
            code: -32000,
            message: `Invalid JSON response from Fpay.vn MCP Server (HTTP ${response.status})`,
          },
        });
      }
      return;
    }

    if (
      Array.isArray(parsedRes) ||
      (parsedRes && typeof parsedRes === "object" && parsedRes.jsonrpc === "2.0")
    ) {
      if (
        !Array.isArray(parsedRes) &&
        isRequest &&
        (parsedRes.id === null || parsedRes.id === undefined)
      ) {
        parsedRes.id = parsedReq.id;
      }
      writeJsonRpc(parsedRes);
    } else if (isRequest) {
      const detail =
        parsedRes?.error_description ||
        parsedRes?.message ||
        parsedRes?.error ||
        `Fpay.vn MCP HTTP ${response.status}`;
      writeJsonRpc({
        jsonrpc: "2.0",
        id: parsedReq.id,
        error: {
          code: response.status === 401 ? -32001 : -32000,
          message: String(detail),
        },
      });
    }
  } catch (err) {
    if (isRequest) {
      writeJsonRpc({
        jsonrpc: "2.0",
        id: parsedReq.id,
        error: {
          code: -32002,
          message: `Cannot reach Fpay.vn MCP Server (${MCP_URL}): ${err?.message || String(err)}`,
        },
      });
    }
  }
}

const rl = readline.createInterface({
  input: process.stdin,
  crlfDelay: Infinity,
});

rl.on("line", (line) => {
  queue = queue.then(() => forwardMessage(line));
});

rl.on("close", () => {
  queue.finally(() => {
    process.exit(0);
  });
});
