// SPDX-License-Identifier: Apache-2.0 OR MIT

import { describe, expect, it, vi } from "vitest";
import { handleAsk } from "../src/ask";
import worker from "../src/index";
import { DAILY_QUERY_CAP, USAGE_TTL_SECONDS } from "../src/quota";
import { memoryUsageStore } from "./memory";
import { TINY_JPEG_BASE64 } from "./pictures";

const question = "Where is the nearest post office?";

function ask(store: ReturnType<typeof memoryUsageStore>, body: unknown, now = new Date("2026-12-17T12:00:00Z")) {
  return handleAsk(
    new Request("https://quinn.example/v1/ask", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify(body),
    }),
    store,
    now,
  );
}

describe("POST /v1/ask", () => {
  it("returns a spoken stand-in and counts the device", async () => {
    const store = memoryUsageStore();
    const response = await ask(store, { deviceId: "phone-1", question });
    expect(response.status).toBe(200);
    expect(await response.json()).toEqual({
      answer: "I'm here. I can't answer that yet.",
      remaining: DAILY_QUERY_CAP - 1,
      attest: "not_implemented",
    });
    expect(store.saved.get("usage:phone-1:2026-12-17")).toEqual({
      value: "1",
      ttl: USAGE_TTL_SECONDS,
    });
    const stored = JSON.stringify([...store.saved]);
    expect(stored).not.toContain(question);
  });

  it("stops at 35 queries for that device and that London day", async () => {
    const store = memoryUsageStore();
    store.saved.set("usage:phone-1:2026-12-17", { value: "35" });
    const response = await ask(store, { deviceId: "phone-1", question });
    expect(response.status).toBe(429);
    expect(await response.json()).toEqual({ error: "daily_cap", limit: 35 });

    const other = await ask(store, { deviceId: "phone-2", question });
    expect(other.status).toBe(200);

    const nextDay = await ask(store, { deviceId: "phone-1", question }, new Date("2026-12-18T12:00:00Z"));
    expect(nextDay.status).toBe(200);
  });

  it("allows exactly 35 new queries, then refuses", async () => {
    const store = memoryUsageStore();
    for (let i = 0; i < 35; i += 1) {
      const response = await ask(store, { deviceId: "phone-1", question: `Question ${i}` });
      expect(response.status).toBe(200);
    }
    const blocked = await ask(store, { deviceId: "phone-1", question: "one more" });
    expect(blocked.status).toBe(429);
  });

  it("fails closed when the stored count is unusable", async () => {
    const store = memoryUsageStore();
    store.saved.set("usage:phone-1:2026-12-17", { value: "lots" });
    const response = await ask(store, { deviceId: "phone-1", question });
    expect(response.status).toBe(429);
  });

  it("rejects GET", async () => {
    const store = memoryUsageStore();
    const response = await handleAsk(new Request("https://quinn.example/v1/ask"), store);
    expect(response.status).toBe(405);
    expect(store.saved.size).toBe(0);
  });

  it("rejects a bad question and does not store it", async () => {
    const store = memoryUsageStore();
    const response = await ask(store, { deviceId: "phone-1", question: "   " });
    expect(response.status).toBe(400);
    expect(await response.json()).toEqual({ error: "missing_question" });
    expect(store.saved.size).toBe(0);
  });

  it("accepts a photo with no typed question", async () => {
    const store = memoryUsageStore();
    const response = await ask(store, {
      deviceId: "phone-1",
      image: { mimeType: "image/jpeg", data: TINY_JPEG_BASE64 },
    });
    expect(response.status).toBe(200);
    expect(await response.json()).toMatchObject({
      answer: "I'm here. I can't answer that yet.",
      remaining: DAILY_QUERY_CAP - 1,
    });
    const stored = JSON.stringify([...store.saved]);
    expect(stored).not.toContain(TINY_JPEG_BASE64);
  });

  it("accepts a photo with a typed question", async () => {
    const store = memoryUsageStore();
    const response = await ask(store, {
      deviceId: "phone-1",
      question: "Is this letter real?",
      image: { mimeType: "image/jpeg", data: TINY_JPEG_BASE64 },
    });
    expect(response.status).toBe(200);
  });

  it("rejects a picture of the wrong type and does not count it", async () => {
    const store = memoryUsageStore();
    const response = await ask(store, {
      deviceId: "phone-1",
      image: { mimeType: "image/gif", data: TINY_JPEG_BASE64 },
    });
    expect(response.status).toBe(400);
    expect(await response.json()).toEqual({ error: "unsupported_image" });
    expect(store.saved.size).toBe(0);
  });

  it("does not write the question to the console", async () => {
    const store = memoryUsageStore();
    const secret = "pension-reference-should-not-be-logged";
    const log = vi.spyOn(console, "log").mockImplementation(() => {});
    const info = vi.spyOn(console, "info").mockImplementation(() => {});
    const error = vi.spyOn(console, "error").mockImplementation(() => {});
    const warn = vi.spyOn(console, "warn").mockImplementation(() => {});
    try {
      await ask(store, {
        deviceId: "phone-1",
        question: secret,
        image: { mimeType: "image/jpeg", data: TINY_JPEG_BASE64 },
      });
      const dumped = JSON.stringify([log.mock.calls, info.mock.calls, error.mock.calls, warn.mock.calls]);
      expect(dumped).not.toContain(secret);
      expect(dumped).not.toContain(TINY_JPEG_BASE64);
    } finally {
      log.mockRestore();
      info.mockRestore();
      error.mockRestore();
      warn.mockRestore();
    }
  });

  it("routes through the worker and misses unknown paths", async () => {
    const store = memoryUsageStore();
    const ok = await worker.fetch(
      new Request("https://quinn.example/v1/ask", {
        method: "POST",
        body: JSON.stringify({ deviceId: "phone-1", question }),
      }),
      { USAGE: store },
    );
    expect(ok.status).toBe(200);

    const missing = await worker.fetch(new Request("https://quinn.example/v1/other"), { USAGE: store });
    expect(missing.status).toBe(404);
  });
});
