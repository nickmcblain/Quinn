// SPDX-License-Identifier: Apache-2.0 OR MIT

import { handleAsk } from "./ask";
import { json } from "./http";
import type { UsageStore } from "./quota";

/** Matches the USAGE binding in wrangler.jsonc. */
export interface Env {
  USAGE: UsageStore;
}

const worker = {
  fetch(request: Request, env: Env): Promise<Response> {
    const { pathname } = new URL(request.url);
    if (pathname === "/v1/ask") {
      return handleAsk(request, env.USAGE);
    }
    return Promise.resolve(json({ error: "not_found" }, 404));
  },
};

export default worker;
