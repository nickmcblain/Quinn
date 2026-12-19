// SPDX-License-Identifier: Apache-2.0 OR MIT

import { createServer, type IncomingMessage, type ServerResponse } from "node:http";
import { resolve } from "node:path";
import { pathToFileURL } from "node:url";
import { MAX_BODY_BYTES, type AskDeps } from "./ask.js";
import { handleRequest } from "./app.js";
import { fail } from "./http.js";
import { USER_MESSAGES } from "./messages.js";
import { DEFAULT_OPENROUTER_MODEL } from "./openrouter.js";
import { memoryUsageStore } from "./quota.js";

export function depsFromEnv(env: NodeJS.ProcessEnv = process.env): AskDeps {
  return {
    store: memoryUsageStore(),
    openRouter: {
      apiKey: env.OPENROUTER_API_KEY,
      model: env.OPENROUTER_MODEL?.trim() || DEFAULT_OPENROUTER_MODEL,
    },
  };
}

export function createQuinnServer(deps: AskDeps = depsFromEnv()) {
  return createServer((req, res) => {
    void serve(req, res, deps);
  });
}

export function listenPort(env: NodeJS.ProcessEnv = process.env): number {
  const raw = env.PORT ?? "8787";
  const port = Number(raw);
  return Number.isInteger(port) && port > 0 ? port : 8787;
}

async function serve(req: IncomingMessage, res: ServerResponse, deps: AskDeps): Promise<void> {
  try {
    const request = await toWebRequest(req);
    if (request === "too_large") {
      await writeWebResponse(res, fail(413, USER_MESSAGES.payloadTooLarge));
      return;
    }
    const response = await handleRequest(request, deps);
    await writeWebResponse(res, response);
  } catch {
    await writeWebResponse(res, fail(502, USER_MESSAGES.upstream));
  }
}

async function toWebRequest(req: IncomingMessage): Promise<Request | "too_large"> {
  const host = req.headers.host ?? "127.0.0.1";
  const url = `http://${host}${req.url ?? "/"}`;
  const method = req.method ?? "GET";
  const headers = new Headers();
  for (const [name, value] of Object.entries(req.headers)) {
    if (typeof value === "string") {
      headers.set(name, value);
    } else if (Array.isArray(value)) {
      headers.set(name, value.join(", "));
    }
  }

  if (method === "GET" || method === "HEAD") {
    return new Request(url, { method, headers });
  }

  const body = await readNodeBody(req);
  if (body === "too_large") {
    return "too_large";
  }
  return new Request(url, { method, headers, body });
}

async function readNodeBody(req: IncomingMessage): Promise<Buffer | "too_large"> {
  const declared = req.headers["content-length"];
  if (declared !== undefined) {
    const size = Number(declared);
    if (!Number.isFinite(size) || size > MAX_BODY_BYTES) {
      req.resume();
      return "too_large";
    }
  }

  const chunks: Buffer[] = [];
  let total = 0;
  for await (const chunk of req) {
    const buffer = Buffer.isBuffer(chunk) ? chunk : Buffer.from(chunk);
    total += buffer.byteLength;
    if (total > MAX_BODY_BYTES) {
      req.resume();
      return "too_large";
    }
    chunks.push(buffer);
  }
  return Buffer.concat(chunks);
}

async function writeWebResponse(res: ServerResponse, response: Response): Promise<void> {
  res.statusCode = response.status;
  response.headers.forEach((value, name) => {
    res.setHeader(name, value);
  });
  const body = Buffer.from(await response.arrayBuffer());
  res.end(body);
}

function isMainModule(): boolean {
  const entry = process.argv[1];
  if (entry === undefined) {
    return false;
  }
  return import.meta.url === pathToFileURL(resolve(entry)).href;
}

if (isMainModule()) {
  const port = listenPort();
  const server = createQuinnServer();
  server.listen(port, "0.0.0.0");
}
