// SPDX-License-Identifier: Apache-2.0 OR MIT

import { describe, expect, it } from "bun:test";
import { USER_MESSAGES } from "../src/messages.js";
import { PHOTO_ONLY_QUESTION, SYSTEM_INSTRUCTION } from "../src/prompt.js";

const banned = ["LLM", "prompt", "token", "AI model", "hallucination"];

describe("SYSTEM_INSTRUCTION", () => {
  it("asks for short plain UK English and numbered steps", () => {
    expect(SYSTEM_INSTRUCTION).toContain("plain UK English");
    expect(SYSTEM_INSTRUCTION).toContain("short paragraphs");
    expect(SYSTEM_INSTRUCTION).toContain("numbered steps");
  });

  it("covers scam checks, letters, medicine labels, and everyday tech help", () => {
    expect(SYSTEM_INSTRUCTION).toContain("whether a text, email, letter, or call is real");
    expect(SYSTEM_INSTRUCTION).toContain("7726");
    expect(SYSTEM_INSTRUCTION).toContain("159");
    expect(SYSTEM_INSTRUCTION).toContain("bill, letter, or official form");
    expect(SYSTEM_INSTRUCTION).toContain("medicine label");
    expect(SYSTEM_INSTRUCTION).toContain("pharmacist");
    expect(SYSTEM_INSTRUCTION).toContain("NHS 111");
    expect(SYSTEM_INSTRUCTION).toContain("everyday tech help");
  });

  it("tells Quinn how to handle a photo with no question", () => {
    expect(SYSTEM_INSTRUCTION).toContain("photo with no question");
    expect(SYSTEM_INSTRUCTION).toContain("pill bottle");
    expect(PHOTO_ONLY_QUESTION).toContain("what is in it");
    expect(PHOTO_ONLY_QUESTION).toContain("how I would like help");
  });

  it("does not use technical computing words", () => {
    const haystack = `${SYSTEM_INSTRUCTION}\n${PHOTO_ONLY_QUESTION}\n${Object.values(USER_MESSAGES).join("\n")}`.toLowerCase();
    for (const word of banned) {
      expect(haystack).not.toContain(word.toLowerCase());
    }
  });
});
