// SPDX-License-Identifier: Apache-2.0 OR MIT

import { describe, expect, it } from "bun:test";
import { buildOpenRouterRequest, questionForAsk } from "../src/multimodal.js";
import { PHOTO_ONLY_QUESTION, SYSTEM_INSTRUCTION } from "../src/prompt.js";
import { TINY_JPEG_BASE64 } from "./pictures.js";

const photo = { mimeType: "image/jpeg" as const, base64: TINY_JPEG_BASE64 };
const model = "google/gemini-2.5-flash";

describe("buildOpenRouterRequest", () => {
  it("sends a typed question as text only", () => {
    expect(buildOpenRouterRequest({ question: "Where is the post office?", history: [] }, model)).toEqual({
      model,
      messages: [
        { role: "system", content: SYSTEM_INSTRUCTION },
        { role: "user", content: "Where is the post office?" },
      ],
    });
  });

  it("defaults a photo with no question to a plain description request", () => {
    expect(questionForAsk({ question: "", photo })).toBe(PHOTO_ONLY_QUESTION);
    expect(buildOpenRouterRequest({ question: "  ", photo, history: [] }, model)).toEqual({
      model,
      messages: [
        { role: "system", content: SYSTEM_INSTRUCTION },
        {
          role: "user",
          content: [
            { type: "text", text: PHOTO_ONLY_QUESTION },
            {
              type: "image_url",
              image_url: { url: `data:image/jpeg;base64,${TINY_JPEG_BASE64}` },
            },
          ],
        },
      ],
    });
  });

  it("keeps the typed question when a photo is attached", () => {
    expect(
      buildOpenRouterRequest(
        {
          question: "Is this parking sign for residents only?",
          photo,
          history: [],
        },
        model,
      ),
    ).toEqual({
      model,
      messages: [
        { role: "system", content: SYSTEM_INSTRUCTION },
        {
          role: "user",
          content: [
            { type: "text", text: "Is this parking sign for residents only?" },
            {
              type: "image_url",
              image_url: { url: `data:image/jpeg;base64,${TINY_JPEG_BASE64}` },
            },
          ],
        },
      ],
    });
  });
});
