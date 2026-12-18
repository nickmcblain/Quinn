// SPDX-License-Identifier: Apache-2.0 OR MIT

import { describe, expect, it } from "vitest";
import { MAX_IMAGE_BYTES, MAX_QUESTION_CHARS, validateAsk } from "../src/validate";
import { TINY_JPEG_BASE64, TINY_PNG_BASE64 } from "./pictures";

const valid = {
  deviceId: "margaret-phone",
  question: "What day is the bin collected?",
};

describe("validateAsk", () => {
  it("accepts a device and a question", () => {
    expect(validateAsk(valid)).toEqual({
      ok: true,
      value: valid,
    });
  });

  it("trims the question and keeps an optional attest string", () => {
    expect(
      validateAsk({
        deviceId: "margaret-phone",
        question: "  Hello  ",
        attestToken: "placeholder",
      }),
    ).toEqual({
      ok: true,
      value: {
        deviceId: "margaret-phone",
        question: "Hello",
        attestToken: "placeholder",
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
        image: { mimeType: "image/jpeg", data: TINY_JPEG_BASE64 },
      }),
    ).toEqual({
      ok: true,
      value: {
        deviceId: "margaret-phone",
        question: "",
        image: { mimeType: "image/jpeg", data: TINY_JPEG_BASE64 },
      },
    });
  });

  it("accepts a photo with a typed question", () => {
    expect(
      validateAsk({
        deviceId: "margaret-phone",
        question: "  Is this bill real?  ",
        image: { mimeType: "IMAGE/JPEG", data: TINY_JPEG_BASE64 },
      }),
    ).toEqual({
      ok: true,
      value: {
        deviceId: "margaret-phone",
        question: "Is this bill real?",
        image: { mimeType: "image/jpeg", data: TINY_JPEG_BASE64 },
      },
    });
  });

  it("accepts a PNG photo", () => {
    const result = validateAsk({
      deviceId: "margaret-phone",
      question: "",
      image: { mimeType: "image/png", data: TINY_PNG_BASE64 },
    });
    expect(result.ok).toBe(true);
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

  it("rejects an attest value that is not a string", () => {
    expect(validateAsk({ ...valid, attestToken: 12 })).toEqual({
      ok: false,
      error: "bad_attest",
    });
  });

  it("rejects a picture that is not a JPEG or PNG", () => {
    expect(
      validateAsk({
        deviceId: "margaret-phone",
        image: { mimeType: "image/gif", data: TINY_JPEG_BASE64 },
      }),
    ).toEqual({ ok: false, error: "unsupported_image" });
  });

  it("rejects a picture whose bytes do not match the stated type", () => {
    expect(
      validateAsk({
        deviceId: "margaret-phone",
        image: { mimeType: "image/png", data: TINY_JPEG_BASE64 },
      }),
    ).toEqual({ ok: false, error: "bad_image" });
  });

  it("rejects a picture that is not valid base64", () => {
    expect(
      validateAsk({
        deviceId: "margaret-phone",
        image: { mimeType: "image/jpeg", data: "not-base64" },
      }),
    ).toEqual({ ok: false, error: "bad_image" });
  });

  it("rejects a picture that is too large", () => {
    const huge = jpegBase64OfSize(MAX_IMAGE_BYTES + 1);
    expect(
      validateAsk({
        deviceId: "margaret-phone",
        image: { mimeType: "image/jpeg", data: huge },
      }),
    ).toEqual({ ok: false, error: "image_too_large" });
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
