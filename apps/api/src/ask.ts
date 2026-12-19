// SPDX-License-Identifier: Apache-2.0 OR MIT

import { fail, json } from "./http.js";
import { USER_MESSAGES } from "./messages.js";
import { askOpenRouter, type OpenRouterOptions } from "./openrouter.js";
import {
  DAILY_QUERY_CAP,
  USAGE_TTL_SECONDS,
  londonDay,
  usageKey,
  type UsageStore,
} from "./quota.js";
import { validateAsk, type ValidationFailure } from "./validate.js";

/** Large enough for a compressed photo, still bounded. */
export const MAX_BODY_BYTES = 2_500_000;

export type AskDeps = {
  store: UsageStore;
  openRouter: OpenRouterOptions;
  now?: Date;
};

export async function handleAsk(request: Request, deps: AskDeps): Promise<Response> {
  if (request.method !== "POST") {
    return fail(405, USER_MESSAGES.method);
  }

  const body = await readBody(request);
  if (body === "too_large") {
    return fail(413, USER_MESSAGES.payloadTooLarge);
  }
  if (body === "invalid_json") {
    return fail(400, USER_MESSAGES.invalidJson);
  }

  const parsed = validateAsk(body);
  if (!parsed.ok) {
    return fail(statusFor(parsed.error), messageFor(parsed.error));
  }

  const apiKey = deps.openRouter.apiKey?.trim() ?? "";
  if (apiKey === "") {
    return fail(503, USER_MESSAGES.notReady);
  }

  const now = deps.now ?? new Date();
  const key = usageKey(parsed.value.deviceId, londonDay(now));
  const quota = await deps.store.consume(key, DAILY_QUERY_CAP, USAGE_TTL_SECONDS, now.getTime());
  if (!quota.allowed) {
    return fail(429, USER_MESSAGES.dailyCap);
  }

  const upstream = await askOpenRouter(parsed.value, deps.openRouter);
  if (!upstream.ok) {
    return fail(upstream.status, upstream.status === 503 ? USER_MESSAGES.notReady : USER_MESSAGES.upstream);
  }

  return json({
    answer: upstream.answer,
    remaining: quota.remaining,
  });
}

export async function readBody(request: Request): Promise<unknown | "too_large" | "invalid_json"> {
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

function statusFor(error: ValidationFailure): number {
  if (error === "photo_too_large") {
    return 413;
  }
  return 400;
}

function messageFor(error: ValidationFailure): string {
  switch (error) {
    case "invalid_json":
      return USER_MESSAGES.invalidJson;
    case "missing_device":
      return USER_MESSAGES.missingDevice;
    case "bad_device":
      return USER_MESSAGES.badDevice;
    case "missing_question":
      return USER_MESSAGES.missingQuestion;
    case "question_too_long":
      return USER_MESSAGES.questionTooLong;
    case "bad_history":
      return USER_MESSAGES.badHistory;
    case "bad_photo":
      return USER_MESSAGES.badPhoto;
    case "unsupported_photo":
      return USER_MESSAGES.unsupportedPhoto;
    case "photo_too_large":
      return USER_MESSAGES.photoTooLarge;
  }
}
