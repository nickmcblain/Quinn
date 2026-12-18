// SPDX-License-Identifier: Apache-2.0 OR MIT

import { verifyAppAttest } from "./attest";
import { json } from "./http";
import { buildUpstreamRequest } from "./multimodal";
import {
  DAILY_QUERY_CAP,
  USAGE_TTL_SECONDS,
  decideQuota,
  londonDay,
  readUsageCount,
  usageKey,
  type UsageStore,
} from "./quota";
import { validateAsk } from "./validate";

/** Large enough for a compressed photo, still bounded. */
export const MAX_BODY_BYTES = 2_500_000;
const SPOKEN_STUB = "I'm here. I can't answer that yet.";

export async function handleAsk(
  request: Request,
  store: UsageStore,
  now: Date = new Date(),
): Promise<Response> {
  if (request.method !== "POST") {
    return json({ error: "method_not_allowed" }, 405);
  }

  const body = await readBody(request);
  if (body === "too_large") {
    return json({ error: "payload_too_large" }, 413);
  }
  if (body === "invalid_json") {
    return json({ error: "invalid_json" }, 400);
  }

  const parsed = validateAsk(body);
  if (!parsed.ok) {
    return json({ error: parsed.error }, 400);
  }

  // Built now so photo-only and photo-plus-text requests are ready for a later live call.
  // The worker still returns the stand-in reply and does not send the picture anywhere.
  buildUpstreamRequest(parsed.value);

  // Not yet implemented. The result is reported and the request continues.
  const attest = verifyAppAttest(parsed.value.attestToken);

  const key = usageKey(parsed.value.deviceId, londonDay(now));
  const reading = readUsageCount(await store.get(key));
  if (!reading.ok) {
    return json({ error: "daily_cap", limit: DAILY_QUERY_CAP }, 429);
  }

  const decision = decideQuota(reading.count);
  if (!decision.allowed) {
    return json({ error: "daily_cap", limit: DAILY_QUERY_CAP }, 429);
  }

  // Read-then-write. Two requests at the same moment can both pass.
  await store.put(key, String(decision.count), { expirationTtl: USAGE_TTL_SECONDS });

  return json({
    answer: SPOKEN_STUB,
    remaining: DAILY_QUERY_CAP - decision.count,
    attest: attest.status,
  });
}

async function readBody(request: Request): Promise<unknown | "too_large" | "invalid_json"> {
  const declared = request.headers.get("content-length");
  if (declared !== null) {
    const size = Number(declared);
    if (!Number.isFinite(size) || size > MAX_BODY_BYTES) {
      return "too_large";
    }
  }

  const text = await request.text();
  if (new TextEncoder().encode(text).byteLength > MAX_BODY_BYTES) {
    return "too_large";
  }

  try {
    return JSON.parse(text) as unknown;
  } catch {
    return "invalid_json";
  }
}
