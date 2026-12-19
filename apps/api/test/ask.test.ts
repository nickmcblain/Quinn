// SPDX-License-Identifier: Apache-2.0 OR MIT

import { describe, expect, it, vi } from "vitest";
import { handleAsk } from "../src/ask.js";
import { handleRequest } from "../src/app.js";
import { USER_MESSAGES } from "../src/messages.js";
import { PHOTO_ONLY_QUESTION } from "../src/prompt.js";
import { DAILY_QUERY_CAP, memoryUsageStore, usageKey } from "../src/quota.js";
import { OPENROUTER_URL } from "../src/openrouter.js";
import { openRouterBody, openRouterOk, openRouterStatus, TEST_ANSWER, TEST_API_KEY } from "./openrouter.js";
import { TINY_JPEG_BASE64 } from "./pictures.js";
import type { FetchLike } from "../src/openrouter.js";

const question = "Where is the nearest post office?";
const now = new Date("2026-12-17T12:00:00Z");

function deps(store = memoryUsageStore(), fetchImpl: FetchLike = openRouterOk()) {
  return {
    store,
    openRouter: {
      apiKey: TEST_API_KEY,
      model: "google/gemini-2.5-flash",
      fetchImpl,
    },
    now,
  };
}

function ask(
  store: ReturnType<typeof memoryUsageStore>,
  body: unknown,
  options: {
    fetchImpl?: FetchLike;
    at?: Date;
  } = {},
) {
  return handleAsk(
    new Request("https://quinn.example/ask", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify(body),
    }),
    {
      ...deps(store, options.fetchImpl ?? openRouterOk()),
      now: options.at ?? now,
    },
  );
}

function sentBody(fetchImpl: ReturnType<typeof openRouterOk>): {
  messages: Array<{ role: string; content: unknown }>;
} {
  const init = fetchImpl.mock.calls[0]?.[1];
  return JSON.parse(String(init?.body)) as { messages: Array<{ role: string; content: unknown }> };
}

describe("POST /ask", () => {
  it("returns a live answer and counts the device", async () => {
    const store = memoryUsageStore();
    const fetchImpl = openRouterOk();
    const response = await ask(store, { deviceId: "phone-1", question }, { fetchImpl });
    expect(response.status).toBe(200);
    expect(await response.json()).toEqual({
      answer: TEST_ANSWER,
      remaining: DAILY_QUERY_CAP - 1,
    });
    expect(store.saved.get(usageKey("phone-1", "2026-12-17"))?.value).toBe("1");
    expect(fetchImpl).toHaveBeenCalledOnce();
    expect(fetchImpl.mock.calls[0]?.[0]).toBe(OPENROUTER_URL);
    expect(JSON.stringify(sentBody(fetchImpl))).toContain(question);
    const stored = JSON.stringify([...store.saved]);
    expect(stored).not.toContain(question);
  });

  it("stops at 35 queries for that device and that London day", async () => {
    const store = memoryUsageStore();
    store.saved.set(usageKey("phone-1", "2026-12-17"), {
      value: "35",
      expiresAt: Date.now() + 60_000,
    });
    const fetchImpl = openRouterOk();
    const response = await ask(store, { deviceId: "phone-1", question }, { fetchImpl });
    expect(response.status).toBe(429);
    expect(await response.json()).toEqual({ message: USER_MESSAGES.dailyCap });
    expect(fetchImpl).not.toHaveBeenCalled();

    const other = await ask(store, { deviceId: "phone-2", question });
    expect(other.status).toBe(200);

    const nextDay = await ask(store, { deviceId: "phone-1", question }, { at: new Date("2026-12-18T12:00:00Z") });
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
    store.saved.set(usageKey("phone-1", "2026-12-17"), {
      value: "lots",
      expiresAt: Date.now() + 60_000,
    });
    const response = await ask(store, { deviceId: "phone-1", question });
    expect(response.status).toBe(429);
  });

  it("counts concurrent questions without going past the daily cap", async () => {
    const store = memoryUsageStore();
    store.saved.set(usageKey("phone-1", "2026-12-17"), {
      value: "34",
      expiresAt: Date.now() + 60_000,
    });
    const [first, second] = await Promise.all([
      ask(store, { deviceId: "phone-1", question: "First" }),
      ask(store, { deviceId: "phone-1", question: "Second" }),
    ]);
    const statuses = [first.status, second.status].sort();
    expect(statuses).toEqual([200, 429]);
    expect(store.saved.get(usageKey("phone-1", "2026-12-17"))?.value).toBe("35");
  });

  it("rejects GET", async () => {
    const store = memoryUsageStore();
    const response = await handleAsk(new Request("https://quinn.example/ask"), deps(store));
    expect(response.status).toBe(405);
    expect(store.saved.size).toBe(0);
  });

  it("rejects a bad question and does not store it", async () => {
    const store = memoryUsageStore();
    const response = await ask(store, { deviceId: "phone-1", question: "   " });
    expect(response.status).toBe(400);
    expect(await response.json()).toEqual({ message: USER_MESSAGES.missingQuestion });
    expect(store.saved.size).toBe(0);
  });

  it("accepts a photo with no typed question", async () => {
    const store = memoryUsageStore();
    const fetchImpl = openRouterOk("That looks like a ceiling light.");
    const response = await ask(
      store,
      {
        deviceId: "phone-1",
        photo: { mimeType: "image/jpeg", base64: TINY_JPEG_BASE64 },
      },
      { fetchImpl },
    );
    expect(response.status).toBe(200);
    expect(await response.json()).toMatchObject({
      answer: "That looks like a ceiling light.",
      remaining: DAILY_QUERY_CAP - 1,
    });
    const sent = sentBody(fetchImpl);
    const user = sent.messages.at(-1);
    expect(user?.content).toEqual([
      { type: "text", text: PHOTO_ONLY_QUESTION },
      {
        type: "image_url",
        image_url: { url: `data:image/jpeg;base64,${TINY_JPEG_BASE64}` },
      },
    ]);
    const stored = JSON.stringify([...store.saved]);
    expect(stored).not.toContain(TINY_JPEG_BASE64);
  });

  it("accepts a photo with a typed question", async () => {
    const store = memoryUsageStore();
    const fetchImpl = openRouterOk("It looks like a bill.");
    const response = await ask(
      store,
      {
        deviceId: "phone-1",
        question: "Is this letter real?",
        photo: { mimeType: "image/jpeg", base64: TINY_JPEG_BASE64 },
      },
      { fetchImpl },
    );
    expect(response.status).toBe(200);
    const sent = sentBody(fetchImpl);
    expect(sent.messages.at(-1)?.content).toEqual([
      { type: "text", text: "Is this letter real?" },
      {
        type: "image_url",
        image_url: { url: `data:image/jpeg;base64,${TINY_JPEG_BASE64}` },
      },
    ]);
  });

  it("sends earlier turns so the next answer can follow on", async () => {
    const store = memoryUsageStore();
    const fetchImpl = openRouterOk("Yes, take it with food.");
    const response = await ask(
      store,
      {
        deviceId: "phone-1",
        question: "Should I take it with food?",
        history: [
          { role: "user", text: "What is this medicine?" },
          { role: "assistant", text: "The label says ibuprofen." },
        ],
      },
      { fetchImpl },
    );
    expect(response.status).toBe(200);
    const sent = sentBody(fetchImpl);
    expect(sent.messages.map((message) => message.role)).toEqual([
      "system",
      "user",
      "assistant",
      "user",
    ]);
    expect(sent.messages[1]?.content).toBe("What is this medicine?");
    expect(sent.messages[2]?.content).toBe("The label says ibuprofen.");
    expect(sent.messages[3]?.content).toBe("Should I take it with food?");
  });

  it("reads an OpenRouter answer made of text parts", async () => {
    const store = memoryUsageStore();
    const fetchImpl = openRouterBody({
      choices: [{ message: { content: [{ type: "text", text: "Call 159." }] } }],
    });
    const response = await ask(store, { deviceId: "phone-1", question }, { fetchImpl });
    expect(response.status).toBe(200);
    expect(await response.json()).toEqual({
      answer: "Call 159.",
      remaining: DAILY_QUERY_CAP - 1,
    });
  });

  it("returns a plain message when OpenRouter fails", async () => {
    const store = memoryUsageStore();
    const fetchImpl = openRouterStatus(500);
    const response = await ask(store, { deviceId: "phone-1", question }, { fetchImpl });
    expect(response.status).toBe(502);
    expect(await response.json()).toEqual({ message: USER_MESSAGES.upstream });
  });

  it("returns a plain message when the OpenRouter key is missing", async () => {
    const store = memoryUsageStore();
    const fetchImpl = openRouterOk();
    const response = await handleAsk(
      new Request("https://quinn.example/ask", {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({ deviceId: "phone-1", question }),
      }),
      {
        store,
        openRouter: {
          apiKey: undefined,
          model: "google/gemini-2.5-flash",
          fetchImpl,
        },
        now,
      },
    );
    expect(response.status).toBe(503);
    expect(await response.json()).toEqual({ message: USER_MESSAGES.notReady });
    expect(fetchImpl).not.toHaveBeenCalled();
    expect(store.saved.size).toBe(0);
  });

  it("rejects a picture of the wrong type and does not count it", async () => {
    const store = memoryUsageStore();
    const response = await ask(store, {
      deviceId: "phone-1",
      photo: { mimeType: "image/gif", base64: TINY_JPEG_BASE64 },
    });
    expect(response.status).toBe(400);
    expect(await response.json()).toEqual({ message: USER_MESSAGES.unsupportedPhoto });
    expect(store.saved.size).toBe(0);
  });

  it("does not write the question, photo, or key to the console", async () => {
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
        photo: { mimeType: "image/jpeg", base64: TINY_JPEG_BASE64 },
      });
      const dumped = JSON.stringify([log.mock.calls, info.mock.calls, error.mock.calls, warn.mock.calls]);
      expect(dumped).not.toContain(secret);
      expect(dumped).not.toContain(TINY_JPEG_BASE64);
      expect(dumped).not.toContain(TEST_API_KEY);
    } finally {
      log.mockRestore();
      info.mockRestore();
      error.mockRestore();
      warn.mockRestore();
    }
  });
});

describe("HTTP routes", () => {
  it("answers GET /health", async () => {
    const response = await handleRequest(new Request("https://quinn.example/health"), deps());
    expect(response.status).toBe(200);
    expect(await response.json()).toEqual({ ok: true });
  });

  it("routes POST /ask and misses unknown paths", async () => {
    const store = memoryUsageStore();
    const ok = await handleRequest(
      new Request("https://quinn.example/ask", {
        method: "POST",
        body: JSON.stringify({ deviceId: "phone-1", question }),
      }),
      deps(store),
    );
    expect(ok.status).toBe(200);

    const missing = await handleRequest(new Request("https://quinn.example/v1/ask"), deps(store));
    expect(missing.status).toBe(404);
    expect(await missing.json()).toEqual({ message: USER_MESSAGES.missing });
  });
});
