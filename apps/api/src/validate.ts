// SPDX-License-Identifier: Apache-2.0 OR MIT

export const MAX_QUESTION_CHARS = 500;
export const MAX_DEVICE_ID_CHARS = 128;

const MAX_ATTEST_CHARS = 4096;
const DEVICE_ID = /^[A-Za-z0-9._-]{1,128}$/;

export type AskInput = {
  deviceId: string;
  question: string;
  attestToken?: string;
};

export type ValidationFailure =
  | "invalid_json"
  | "missing_device"
  | "bad_device"
  | "missing_question"
  | "question_too_long"
  | "bad_attest";

export type ValidationResult =
  | { ok: true; value: AskInput }
  | { ok: false; error: ValidationFailure };

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

export function validateAsk(body: unknown): ValidationResult {
  if (!isRecord(body)) {
    return { ok: false, error: "invalid_json" };
  }

  const { deviceId, question, attestToken } = body;

  if (typeof deviceId !== "string" || deviceId.trim() === "") {
    return { ok: false, error: "missing_device" };
  }
  if (deviceId.length > MAX_DEVICE_ID_CHARS || !DEVICE_ID.test(deviceId)) {
    return { ok: false, error: "bad_device" };
  }

  if (typeof question !== "string" || question.trim() === "") {
    return { ok: false, error: "missing_question" };
  }
  const trimmed = question.trim();
  if (trimmed.length > MAX_QUESTION_CHARS) {
    return { ok: false, error: "question_too_long" };
  }

  if (attestToken !== undefined && (typeof attestToken !== "string" || attestToken.length > MAX_ATTEST_CHARS)) {
    return { ok: false, error: "bad_attest" };
  }

  return {
    ok: true,
    value: {
      deviceId,
      question: trimmed,
      ...(typeof attestToken === "string" ? { attestToken } : {}),
    },
  };
}
