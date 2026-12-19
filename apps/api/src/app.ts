// SPDX-License-Identifier: Apache-2.0 OR MIT

import { handleAsk, type AskDeps } from "./ask.js";
import { fail, json } from "./http.js";
import { USER_MESSAGES } from "./messages.js";

export async function handleRequest(request: Request, deps: AskDeps): Promise<Response> {
  const { pathname } = new URL(request.url);

  if (pathname === "/health") {
    if (request.method !== "GET" && request.method !== "HEAD") {
      return fail(405, USER_MESSAGES.method);
    }
    return json({ ok: true });
  }

  if (pathname === "/ask") {
    return handleAsk(request, deps);
  }

  return fail(404, USER_MESSAGES.missing);
}
