// SPDX-License-Identifier: Apache-2.0 OR MIT

import { MAX_BODY_BYTES, type AskDeps } from "./ask.js";
import { handleRequest } from "./app.js";
import { fail } from "./http.js";
import { USER_MESSAGES } from "./messages.js";
import { DEFAULT_OPENROUTER_MODEL } from "./openrouter.js";
import { memoryUsageStore } from "./quota.js";

export function depsFromEnv(env: Record<string, string | undefined> = process.env): AskDeps {
  return {
    store: memoryUsageStore(),
    openRouter: {
      apiKey: env.OPENROUTER_API_KEY,
      model: env.OPENROUTER_MODEL?.trim() || DEFAULT_OPENROUTER_MODEL,
    },
  };
}

export function listenPort(env: Record<string, string | undefined> = process.env): number {
  const raw = env.PORT ?? "8787";
  const port = Number(raw);
  return Number.isInteger(port) && port > 0 ? port : 8787;
}

export function createQuinnHandler(deps: AskDeps = depsFromEnv()) {
  return async function fetch(request: Request): Promise<Response> {
    try {
      return await handleRequest(request, deps);
    } catch {
      return fail(502, USER_MESSAGES.upstream);
    }
  };
}

export function startQuinnServer(deps: AskDeps = depsFromEnv()) {
  return Bun.serve({
    hostname: "0.0.0.0",
    port: listenPort(),
    maxRequestBodySize: MAX_BODY_BYTES,
    fetch: createQuinnHandler(deps),
  });
}

if (import.meta.main) {
  startQuinnServer();
}
