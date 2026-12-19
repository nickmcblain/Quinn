// SPDX-License-Identifier: Apache-2.0 OR MIT

import { createServer } from "node:http";
import { afterEach, describe, expect, it } from "vitest";
import { memoryUsageStore } from "../src/quota.js";
import { createQuinnServer, listenPort } from "../src/server.js";
import { openRouterOk, TEST_ANSWER, TEST_API_KEY } from "./openrouter.js";

const servers: Array<ReturnType<typeof createServer>> = [];

afterEach(async () => {
  await Promise.all(
    servers.splice(0).map(
      (server) =>
        new Promise<void>((resolve, reject) => {
          server.close((error) => (error ? reject(error) : resolve()));
        }),
    ),
  );
});

async function listen(): Promise<string> {
  const server = createQuinnServer({
    store: memoryUsageStore(),
    openRouter: {
      apiKey: TEST_API_KEY,
      model: "google/gemini-2.5-flash",
      fetchImpl: openRouterOk(),
    },
  });
  servers.push(server);
  await new Promise<void>((resolve) => {
    server.listen(0, "127.0.0.1", () => resolve());
  });
  const address = server.address();
  if (address === null || typeof address === "string") {
    throw new Error("Server did not bind a port.");
  }
  return `http://127.0.0.1:${address.port}`;
}

describe("Node server", () => {
  it("defaults to port 8787", () => {
    expect(listenPort({})).toBe(8787);
    expect(listenPort({ PORT: "3000" })).toBe(3000);
  });

  it("serves /health and /ask over HTTP", async () => {
    const base = await listen();
    const health = await fetch(`${base}/health`);
    expect(health.status).toBe(200);
    expect(await health.json()).toEqual({ ok: true });

    const ask = await fetch(`${base}/ask`, {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ deviceId: "phone-1", question: "Hello" }),
    });
    expect(ask.status).toBe(200);
    expect(await ask.json()).toEqual({
      answer: TEST_ANSWER,
      remaining: 34,
    });
  });
});
