// SPDX-License-Identifier: Apache-2.0 OR MIT

import { mock } from "bun:test";
import type { FetchLike } from "../src/openrouter.js";

export const TEST_API_KEY = "test-openrouter-key";
export const TEST_ANSWER = "The post office is on the high street.";

export function openRouterOk(answer = TEST_ANSWER) {
  return mock<FetchLike>(async () =>
    Response.json({
      choices: [{ message: { content: answer } }],
    }),
  );
}

export function openRouterStatus(status: number) {
  return mock<FetchLike>(async () => new Response("nope", { status }));
}

export function openRouterBody(payload: unknown) {
  return mock<FetchLike>(async () => Response.json(payload));
}
