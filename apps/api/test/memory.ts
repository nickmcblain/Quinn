// SPDX-License-Identifier: Apache-2.0 OR MIT

import type { UsageStore } from "../src/quota";

export type MemoryUsageStore = UsageStore & {
  saved: Map<string, { value: string; ttl?: number }>;
};

export function memoryUsageStore(): MemoryUsageStore {
  const saved = new Map<string, { value: string; ttl?: number }>();
  return {
    saved,
    async get(key) {
      return saved.get(key)?.value ?? null;
    },
    async put(key, value, options) {
      saved.set(key, { value, ttl: options?.expirationTtl });
    },
  };
}
