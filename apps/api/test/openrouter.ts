// SPDX-License-Identifier: Apache-2.0 OR MIT

import { vi } from "vitest";
import type { FetchLike } from "../src/openrouter.js";

export const TEST_API_KEY = "test-openrouter-key";
export const TEST_ANSWER = "The post office is on the high street.";

export function openRouterOk(answer = TEST_ANSWER) {
  return vi.fn<FetchLike>(async () =>
    Response.json({
      choices: [{ message: { content: answer } }],
    }),
  );
}

export function openRouterStatus(status: number) {
  return vi.fn<FetchLike>(async () => new Response("nope", { status }));
}

export function openRouterBody(payload: unknown) {
  return vi.fn<FetchLike>(async () => Response.json(payload));
}
