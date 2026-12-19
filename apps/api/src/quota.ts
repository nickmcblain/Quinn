// SPDX-License-Identifier: Apache-2.0 OR MIT

export const DAILY_QUERY_CAP = 35;
export const USAGE_TTL_SECONDS = 60 * 60 * 48;

export type QuotaDecision =
  | { allowed: true; count: number; remaining: number }
  | { allowed: false; count: number };

/** In-memory daily counts. consume() is atomic for one process. */
export interface UsageStore {
  consume(key: string, cap: number, ttlSeconds: number, nowMs?: number): Promise<QuotaDecision>;
}

export function usageKey(deviceId: string, day: string): string {
  return `usage:${deviceId}:${day}`;
}

export function londonDay(now: Date): string {
  const parts = new Intl.DateTimeFormat("en-GB", {
    timeZone: "Europe/London",
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
  }).formatToParts(now);
  const pick = (type: Intl.DateTimeFormatPartTypes) =>
    parts.find((part) => part.type === type)?.value;
  const year = pick("year");
  const month = pick("month");
  const day = pick("day");
  if (year === undefined || month === undefined || day === undefined) {
    throw new Error("Could not read the London calendar day.");
  }
  return `${year}-${month}-${day}`;
}

export function decideQuota(
  used: number | null,
  cap: number = DAILY_QUERY_CAP,
): { allowed: boolean; count: number } {
  const current = used ?? 0;
  if (!Number.isInteger(current) || current < 0 || current >= cap) {
    return { allowed: false, count: Math.max(0, current) };
  }
  return { allowed: true, count: current + 1 };
}

/** `count: null` means no stored use. `ok: false` means the stored value is unusable. */
export function readUsageCount(
  raw: string | null,
): { ok: true; count: number | null } | { ok: false } {
  if (raw === null) {
    return { ok: true, count: null };
  }
  if (!/^[0-9]+$/.test(raw)) {
    return { ok: false };
  }
  const count = Number(raw);
  if (!Number.isSafeInteger(count)) {
    return { ok: false };
  }
  return { ok: true, count };
}

type StoredCount = {
  value: string;
  expiresAt: number;
};

export function memoryUsageStore(): UsageStore & {
  saved: Map<string, StoredCount>;
} {
  const saved = new Map<string, StoredCount>();
  let chain = Promise.resolve();

  function locked<T>(work: () => T): Promise<T> {
    const run = chain.then(work, work);
    chain = run.then(
      () => undefined,
      () => undefined,
    );
    return run;
  }

  return {
    saved,
    consume(key, cap, ttlSeconds, nowMs = Date.now()) {
      return locked(() => {
        const current = saved.get(key);
        if (current !== undefined && current.expiresAt <= nowMs) {
          saved.delete(key);
        }
        const reading = readUsageCount(saved.get(key)?.value ?? null);
        if (!reading.ok) {
          return { allowed: false, count: cap };
        }
        const decision = decideQuota(reading.count, cap);
        if (!decision.allowed) {
          return { allowed: false, count: decision.count };
        }
        saved.set(key, {
          value: String(decision.count),
          expiresAt: nowMs + ttlSeconds * 1000,
        });
        return {
          allowed: true,
          count: decision.count,
          remaining: cap - decision.count,
        };
      });
    },
  };
}
