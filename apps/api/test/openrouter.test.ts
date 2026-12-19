// SPDX-License-Identifier: Apache-2.0 OR MIT

import { describe, expect, it } from "bun:test";
import { readOpenRouterAnswer } from "../src/openrouter.js";

describe("readOpenRouterAnswer", () => {
  it("reads a plain text choice", () => {
    expect(
      readOpenRouterAnswer({
        choices: [{ message: { content: "  The library is open until five.  " } }],
      }),
    ).toBe("The library is open until five.");
  });

  it("joins text parts", () => {
    expect(
      readOpenRouterAnswer({
        choices: [{ message: { content: [{ type: "text", text: "Take care." }, { type: "text", text: " Call 159." }] } }],
      }),
    ).toBe("Take care. Call 159.");
  });

  it("rejects an empty or missing answer", () => {
    expect(readOpenRouterAnswer({ choices: [] })).toBeNull();
    expect(readOpenRouterAnswer({ choices: [{ message: { content: "   " } }] })).toBeNull();
    expect(readOpenRouterAnswer({})).toBeNull();
  });
});
