// SPDX-License-Identifier: Apache-2.0 OR MIT

export const MAX_QUESTION_CHARS = 500;
export const MAX_DEVICE_ID_CHARS = 128;
export const MAX_IMAGE_BYTES = 1_500_000;
export const MAX_IMAGE_BASE64_CHARS = Math.ceil(MAX_IMAGE_BYTES / 3) * 4 + 4;

const MAX_ATTEST_CHARS = 4096;
const DEVICE_ID = /^[A-Za-z0-9._-]{1,128}$/;
const BASE64 = /^[A-Za-z0-9+/]+={0,2}$/;
const ALLOWED_IMAGE_MIME = new Set(["image/jpeg", "image/png"]);

export type AskImage = {
  mimeType: "image/jpeg" | "image/png";
  data: string;
};

export type AskInput = {
  deviceId: string;
  question: string;
  image?: AskImage;
  attestToken?: string;
};

export type ValidationFailure =
  | "invalid_json"
  | "missing_device"
  | "bad_device"
  | "missing_question"
  | "question_too_long"
  | "bad_attest"
  | "bad_image"
  | "unsupported_image"
  | "image_too_large";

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

  const { deviceId, question, attestToken, image } = body;

  if (typeof deviceId !== "string" || deviceId.trim() === "") {
    return { ok: false, error: "missing_device" };
  }
  if (deviceId.length > MAX_DEVICE_ID_CHARS || !DEVICE_ID.test(deviceId)) {
    return { ok: false, error: "bad_device" };
  }

  const parsedImage = parseImage(image);
  if (!parsedImage.ok) {
    return parsedImage;
  }

  const parsedQuestion = parseQuestion(question, parsedImage.value !== undefined);
  if (!parsedQuestion.ok) {
    return parsedQuestion;
  }

  if (attestToken !== undefined && (typeof attestToken !== "string" || attestToken.length > MAX_ATTEST_CHARS)) {
    return { ok: false, error: "bad_attest" };
  }

  return {
    ok: true,
    value: {
      deviceId,
      question: parsedQuestion.value,
      ...(parsedImage.value !== undefined ? { image: parsedImage.value } : {}),
      ...(typeof attestToken === "string" ? { attestToken } : {}),
    },
  };
}

function parseQuestion(
  question: unknown,
  hasImage: boolean,
): { ok: true; value: string } | { ok: false; error: ValidationFailure } {
  if (question === undefined || question === null) {
    if (hasImage) {
      return { ok: true, value: "" };
    }
    return { ok: false, error: "missing_question" };
  }
  if (typeof question !== "string") {
    return { ok: false, error: "missing_question" };
  }
  const trimmed = question.trim();
  if (trimmed === "") {
    if (hasImage) {
      return { ok: true, value: "" };
    }
    return { ok: false, error: "missing_question" };
  }
  if (trimmed.length > MAX_QUESTION_CHARS) {
    return { ok: false, error: "question_too_long" };
  }
  return { ok: true, value: trimmed };
}

function parseImage(
  image: unknown,
): { ok: true; value: AskImage | undefined } | { ok: false; error: ValidationFailure } {
  if (image === undefined || image === null) {
    return { ok: true, value: undefined };
  }
  if (!isRecord(image)) {
    return { ok: false, error: "bad_image" };
  }

  const mimeType = typeof image.mimeType === "string" ? image.mimeType.trim().toLowerCase() : "";
  if (mimeType === "" || typeof image.data !== "string") {
    return { ok: false, error: "bad_image" };
  }
  if (!ALLOWED_IMAGE_MIME.has(mimeType)) {
    return { ok: false, error: "unsupported_image" };
  }

  const data = image.data.replace(/\s+/g, "");
  if (data === "" || data.length > MAX_IMAGE_BASE64_CHARS || data.length % 4 !== 0 || !BASE64.test(data)) {
    return { ok: false, error: data.length > MAX_IMAGE_BASE64_CHARS ? "image_too_large" : "bad_image" };
  }

  const bytes = decodeBase64(data);
  if (bytes === null) {
    return { ok: false, error: "bad_image" };
  }
  if (bytes.byteLength === 0) {
    return { ok: false, error: "bad_image" };
  }
  if (bytes.byteLength > MAX_IMAGE_BYTES) {
    return { ok: false, error: "image_too_large" };
  }
  if (!matchesMime(bytes, mimeType)) {
    return { ok: false, error: "bad_image" };
  }

  return {
    ok: true,
    value: {
      mimeType: mimeType as AskImage["mimeType"],
      data,
    },
  };
}

function decodeBase64(data: string): Uint8Array | null {
  try {
    const binary = atob(data);
    const bytes = new Uint8Array(binary.length);
    for (let i = 0; i < binary.length; i += 1) {
      bytes[i] = binary.charCodeAt(i);
    }
    return bytes;
  } catch {
    return null;
  }
}

function matchesMime(bytes: Uint8Array, mimeType: string): boolean {
  if (mimeType === "image/jpeg") {
    return bytes.length >= 3 && bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff;
  }
  if (mimeType === "image/png") {
    return (
      bytes.length >= 8 &&
      bytes[0] === 0x89 &&
      bytes[1] === 0x50 &&
      bytes[2] === 0x4e &&
      bytes[3] === 0x47 &&
      bytes[4] === 0x0d &&
      bytes[5] === 0x0a &&
      bytes[6] === 0x1a &&
      bytes[7] === 0x0a
    );
  }
  return false;
}
