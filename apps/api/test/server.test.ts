// SPDX-License-Identifier: Apache-2.0 OR MIT

import { afterEach, describe, expect, it } from "bun:test";
import { memoryUsageStore } from "../src/quota.js";
import { createQuinnHandler, listenPort, startQuinnServer } from "../src/server.js";
import { openRouterOk, TEST_ANSWER, TEST_API_KEY } from "./openrouter.js";

const servers: Array<ReturnType<typeof startQuinnServer>> = [];

afterEach(() => {
  for (const server of servers.splice(0)) {
    server.stop(true);
  }
});

function testDeps() {
  return {
    store: memoryUsageStore(),
    openRouter: {
      apiKey: TEST_API_KEY,
      model: "google/gemini-2.5-flash",
      fetchImpl: openRouterOk(),
    },
  };
}

describe("Bun server", () => {
  it("defaults to port 8787", () => {
    expect(listenPort({})).toBe(8787);
    expect(listenPort({ PORT: "3000" })).toBe(3000);
  });

  it("answers /health through the fetch handler", async () => {
    const fetchHandler = createQuinnHandler(testDeps());
    const response = await fetchHandler(new Request("http://quinn.example/health"));
    expect(response.status).toBe(200);
    expect(await response.json()).toEqual({ ok: true });
  });

  it("serves /health and /ask over HTTP", async () => {
    const server = Bun.serve({
      hostname: "127.0.0.1",
      port: 0,
      fetch: createQuinnHandler(testDeps()),
    });
    servers.push(server);
    const base = `http://127.0.0.1:${server.port}`;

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
