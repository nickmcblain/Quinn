// SPDX-License-Identifier: Apache-2.0 OR MIT

import { describe, expect, it } from "bun:test";
import {
  DAILY_QUERY_CAP,
  USAGE_TTL_SECONDS,
  decideQuota,
  londonDay,
  memoryUsageStore,
  readUsageCount,
  usageKey,
} from "../src/quota.js";

describe("decideQuota", () => {
  it("starts at one when nothing is stored", () => {
    expect(decideQuota(null)).toEqual({ allowed: true, count: 1 });
  });

  it("allows the 35th query and refuses the next", () => {
    expect(DAILY_QUERY_CAP).toBe(35);
    expect(decideQuota(34)).toEqual({ allowed: true, count: 35 });
    expect(decideQuota(35)).toEqual({ allowed: false, count: 35 });
    expect(decideQuota(36)).toEqual({ allowed: false, count: 36 });
  });

  it("refuses a negative or fractional count", () => {
    expect(decideQuota(-1).allowed).toBe(false);
    expect(decideQuota(1.5).allowed).toBe(false);
  });
});

describe("readUsageCount", () => {
  it("treats a missing value as zero use", () => {
    expect(readUsageCount(null)).toEqual({ ok: true, count: null });
  });

  it("reads a whole number and rejects anything else", () => {
    expect(readUsageCount("34")).toEqual({ ok: true, count: 34 });
    expect(readUsageCount("nope")).toEqual({ ok: false });
    expect(readUsageCount("34.0")).toEqual({ ok: false });
  });
});

describe("usageKey and londonDay", () => {
  it("keeps the device and the London day in the key", () => {
    expect(usageKey("phone-1", "2026-12-17")).toBe("usage:phone-1:2026-12-17");
  });

  it("uses the London calendar, including British Summer Time", () => {
    expect(londonDay(new Date("2026-12-17T12:00:00Z"))).toBe("2026-12-17");
    expect(londonDay(new Date("2026-07-01T23:30:00Z"))).toBe("2026-07-02");
  });
});

describe("memoryUsageStore", () => {
  it("counts each accepted question and then refuses", async () => {
    const store = memoryUsageStore();
    const key = usageKey("phone-1", "2026-12-17");
    const first = await store.consume(key, DAILY_QUERY_CAP, USAGE_TTL_SECONDS);
    expect(first).toEqual({ allowed: true, count: 1, remaining: 34 });
    for (let i = 2; i <= 35; i += 1) {
      const next = await store.consume(key, DAILY_QUERY_CAP, USAGE_TTL_SECONDS);
      expect(next.allowed).toBe(true);
    }
    const blocked = await store.consume(key, DAILY_QUERY_CAP, USAGE_TTL_SECONDS);
    expect(blocked.allowed).toBe(false);
  });
});
