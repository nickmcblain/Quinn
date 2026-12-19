// SPDX-License-Identifier: Apache-2.0 OR MIT

export function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json; charset=utf-8" },
  });
}

export function fail(status: number, message: string): Response {
  return json({ message }, status);
}
