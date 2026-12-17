// SPDX-License-Identifier: Apache-2.0 OR MIT

import { describe, expect, it } from "vitest";
import { MAX_QUESTION_CHARS, validateAsk } from "../src/validate";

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
});
