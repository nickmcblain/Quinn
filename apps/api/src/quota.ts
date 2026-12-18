// SPDX-License-Identifier: Apache-2.0 OR MIT

export const DAILY_QUERY_CAP = 35;
export const USAGE_TTL_SECONDS = 60 * 60 * 48;

/** The subset of KV this worker uses. */
export interface UsageStore {
  get(key: string): Promise<string | null>;
  put(key: string, value: string, options?: { expirationTtl?: number }): Promise<void>;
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
