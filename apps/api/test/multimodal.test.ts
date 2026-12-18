// SPDX-License-Identifier: Apache-2.0 OR MIT

import { describe, expect, it } from "vitest";
import { buildUpstreamRequest, questionForAsk } from "../src/multimodal";
import { PHOTO_ONLY_QUESTION, SYSTEM_INSTRUCTION } from "../src/prompt";
import { TINY_JPEG_BASE64 } from "./pictures";

const image = { mimeType: "image/jpeg" as const, data: TINY_JPEG_BASE64 };

describe("buildUpstreamRequest", () => {
  it("sends a typed question as text only", () => {
    expect(buildUpstreamRequest({ question: "Where is the post office?" })).toEqual({
      systemInstruction: SYSTEM_INSTRUCTION,
      contents: [
        {
          role: "user",
          parts: [{ text: "Where is the post office?" }],
        },
      ],
    });
  });

  it("defaults a photo with no question to a plain description request", () => {
    expect(questionForAsk({ question: "", image })).toBe(PHOTO_ONLY_QUESTION);
    expect(buildUpstreamRequest({ question: "  ", image })).toEqual({
      systemInstruction: SYSTEM_INSTRUCTION,
      contents: [
        {
          role: "user",
          parts: [
            { inlineData: { mimeType: "image/jpeg", data: TINY_JPEG_BASE64 } },
            { text: PHOTO_ONLY_QUESTION },
          ],
        },
      ],
    });
  });

  it("keeps the typed question when a photo is attached", () => {
    expect(
      buildUpstreamRequest({
        question: "Is this parking sign for residents only?",
        image,
      }),
    ).toEqual({
      systemInstruction: SYSTEM_INSTRUCTION,
      contents: [
        {
          role: "user",
          parts: [
            { inlineData: { mimeType: "image/jpeg", data: TINY_JPEG_BASE64 } },
            { text: "Is this parking sign for residents only?" },
          ],
        },
      ],
    });
  });
});
