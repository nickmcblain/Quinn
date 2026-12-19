// SPDX-License-Identifier: Apache-2.0 OR MIT

import { describe, expect, it } from "bun:test";
import { MAX_IMAGE_BYTES, MAX_QUESTION_CHARS, validateAsk } from "../src/validate.js";
import { TINY_JPEG_BASE64, TINY_PNG_BASE64 } from "./pictures.js";

const valid = {
  deviceId: "margaret-phone",
  question: "What day is the bin collected?",
};

describe("validateAsk", () => {
  it("accepts a device and a question", () => {
    expect(validateAsk(valid)).toEqual({
      ok: true,
      value: { ...valid, history: [] },
    });
  });

  it("trims the question", () => {
    expect(
      validateAsk({
        deviceId: "margaret-phone",
        question: "  Hello  ",
      }),
    ).toEqual({
      ok: true,
      value: {
        deviceId: "margaret-phone",
        question: "Hello",
        history: [],
      },
    });
  });

  it("rejects a missing or empty question", () => {
    expect(validateAsk({ deviceId: "margaret-phone" })).toEqual({
      ok: false,
      error: "missing_question",
    });
    expect(validateAsk({ deviceId: "margaret-phone", question: "   " })).toEqual({
      ok: false,
      error: "missing_question",
    });
  });

  it("accepts a photo with no question", () => {
    expect(
      validateAsk({
        deviceId: "margaret-phone",
        photo: { mimeType: "image/jpeg", base64: TINY_JPEG_BASE64 },
      }),
    ).toEqual({
      ok: true,
      value: {
        deviceId: "margaret-phone",
        question: "",
        history: [],
        photo: { mimeType: "image/jpeg", base64: TINY_JPEG_BASE64 },
      },
    });
  });

  it("accepts a photo with a typed question", () => {
    expect(
      validateAsk({
        deviceId: "margaret-phone",
        question: "  Is this bill real?  ",
        photo: { mimeType: "IMAGE/JPEG", base64: TINY_JPEG_BASE64 },
      }),
    ).toEqual({
      ok: true,
      value: {
        deviceId: "margaret-phone",
        question: "Is this bill real?",
        history: [],
        photo: { mimeType: "image/jpeg", base64: TINY_JPEG_BASE64 },
      },
    });
  });

  it("accepts a PNG photo", () => {
    const result = validateAsk({
      deviceId: "margaret-phone",
      question: "",
      photo: { mimeType: "image/png", base64: TINY_PNG_BASE64 },
    });
    expect(result.ok).toBe(true);
  });

  it("accepts recent turns and maps Quinn to assistant", () => {
    expect(
      validateAsk({
        ...valid,
        history: [
          { role: "user", text: "  Hello  " },
          { role: "quinn", text: "Hello. How can I help?" },
        ],
      }),
    ).toEqual({
      ok: true,
      value: {
        ...valid,
        history: [
          { role: "user", text: "Hello" },
          { role: "assistant", text: "Hello. How can I help?" },
        ],
      },
    });
  });

  it("rejects a question that is too long", () => {
    const question = "a".repeat(MAX_QUESTION_CHARS + 1);
    expect(validateAsk({ deviceId: "margaret-phone", question })).toEqual({
      ok: false,
      error: "question_too_long",
    });
  });

  it("rejects a bad device id and a non-object body", () => {
    expect(validateAsk({ deviceId: "", question: "Hello" })).toEqual({
      ok: false,
      error: "missing_device",
    });
    expect(validateAsk({ deviceId: "has space", question: "Hello" })).toEqual({
      ok: false,
      error: "bad_device",
    });
    expect(validateAsk(["nope"])).toEqual({ ok: false, error: "invalid_json" });
    expect(validateAsk(null)).toEqual({ ok: false, error: "invalid_json" });
  });

  it("rejects a picture that is not a JPEG or PNG", () => {
    expect(
      validateAsk({
        deviceId: "margaret-phone",
        photo: { mimeType: "image/gif", base64: TINY_JPEG_BASE64 },
      }),
    ).toEqual({ ok: false, error: "unsupported_photo" });
  });

  it("rejects a picture whose bytes do not match the stated type", () => {
    expect(
      validateAsk({
        deviceId: "margaret-phone",
        photo: { mimeType: "image/png", base64: TINY_JPEG_BASE64 },
      }),
    ).toEqual({ ok: false, error: "bad_photo" });
  });

  it("rejects a picture that is not valid base64", () => {
    expect(
      validateAsk({
        deviceId: "margaret-phone",
        photo: { mimeType: "image/jpeg", base64: "not-base64" },
      }),
    ).toEqual({ ok: false, error: "bad_photo" });
  });

  it("rejects a picture that is too large", () => {
    const huge = jpegBase64OfSize(MAX_IMAGE_BYTES + 1);
    expect(
      validateAsk({
        deviceId: "margaret-phone",
        photo: { mimeType: "image/jpeg", base64: huge },
      }),
    ).toEqual({ ok: false, error: "photo_too_large" });
  });
});

function jpegBase64OfSize(size: number): string {
  const bytes = new Uint8Array(size);
  bytes[0] = 0xff;
  bytes[1] = 0xd8;
  bytes[2] = 0xff;
  let binary = "";
  for (const byte of bytes) {
    binary += String.fromCharCode(byte);
  }
  return btoa(binary);
}
