// SPDX-License-Identifier: Apache-2.0 OR MIT

import { buildOpenRouterRequest } from "./multimodal.js";
import type { AskInput } from "./validate.js";

export const OPENROUTER_URL = "https://openrouter.ai/api/v1/chat/completions";
export const DEFAULT_OPENROUTER_MODEL = "google/gemini-2.5-flash";
export const OPENROUTER_TIMEOUT_MS = 40_000;

export type OpenRouterResult =
  | { ok: true; answer: string }
  | { ok: false; status: 502 | 503 };

export type FetchLike = (input: string | URL | Request, init?: RequestInit) => Promise<Response>;

export type OpenRouterOptions = {
  apiKey: string | undefined;
  model: string;
  fetchImpl?: FetchLike;
  timeoutMs?: number;
};

export function readOpenRouterAnswer(payload: unknown): string | null {
  if (!isRecord(payload) || !Array.isArray(payload.choices) || payload.choices.length === 0) {
    return null;
  }
  const first = payload.choices[0];
  if (!isRecord(first) || !isRecord(first.message)) {
    return null;
  }
  return readContent(first.message.content);
}

export async function askOpenRouter(
  input: Pick<AskInput, "question" | "photo" | "history">,
  options: OpenRouterOptions,
): Promise<OpenRouterResult> {
  const apiKey = options.apiKey?.trim() ?? "";
  if (apiKey === "") {
    return { ok: false, status: 503 };
  }

  const fetchImpl = options.fetchImpl ?? fetch;
  const timeoutMs = options.timeoutMs ?? OPENROUTER_TIMEOUT_MS;
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);

  try {
    const response = await fetchImpl(OPENROUTER_URL, {
      method: "POST",
      headers: {
        authorization: `Bearer ${apiKey}`,
        "content-type": "application/json",
        "x-title": "Quinn",
      },
      body: JSON.stringify(buildOpenRouterRequest(input, options.model)),
      signal: controller.signal,
    });

    if (!response.ok) {
      return { ok: false, status: 502 };
    }

    let payload: unknown;
    try {
      payload = (await response.json()) as unknown;
    } catch {
      return { ok: false, status: 502 };
    }

    const answer = readOpenRouterAnswer(payload);
    if (answer === null) {
      return { ok: false, status: 502 };
    }
    return { ok: true, answer };
  } catch {
    return { ok: false, status: 502 };
  } finally {
    clearTimeout(timer);
  }
}

function readContent(content: unknown): string | null {
  if (typeof content === "string") {
    const trimmed = content.trim();
    return trimmed === "" ? null : trimmed;
  }
  if (!Array.isArray(content)) {
    return null;
  }
  const text = content
    .map((part) => (isRecord(part) && typeof part.text === "string" ? part.text : ""))
    .join("")
    .trim();
  return text === "" ? null : text;
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}
