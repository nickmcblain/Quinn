// SPDX-License-Identifier: Apache-2.0 OR MIT

export const MAX_QUESTION_CHARS = 500;
export const MAX_DEVICE_ID_CHARS = 128;
export const MAX_IMAGE_BYTES = 1_500_000;
export const MAX_IMAGE_BASE64_CHARS = Math.ceil(MAX_IMAGE_BYTES / 3) * 4 + 4;
export const MAX_HISTORY_TURNS = 16;
export const MAX_HISTORY_CHARS = 2_000;

const DEVICE_ID = /^[A-Za-z0-9._-]{1,128}$/;
const BASE64 = /^[A-Za-z0-9+/]+={0,2}$/;
const ALLOWED_IMAGE_MIME = new Set(["image/jpeg", "image/png"]);

export type AskPhoto = {
  mimeType: "image/jpeg" | "image/png";
  base64: string;
};

export type HistoryTurn = {
  role: "user" | "assistant";
  text: string;
};

export type AskInput = {
  deviceId: string;
  question: string;
  photo?: AskPhoto;
  history: HistoryTurn[];
};

export type ValidationFailure =
  | "invalid_json"
  | "missing_device"
  | "bad_device"
  | "missing_question"
  | "question_too_long"
  | "bad_history"
  | "bad_photo"
  | "unsupported_photo"
  | "photo_too_large";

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

  const { deviceId, question, photo, history } = body;

  if (typeof deviceId !== "string" || deviceId.trim() === "") {
    return { ok: false, error: "missing_device" };
  }
  if (deviceId.length > MAX_DEVICE_ID_CHARS || !DEVICE_ID.test(deviceId)) {
    return { ok: false, error: "bad_device" };
  }

  const parsedPhoto = parsePhoto(photo);
  if (!parsedPhoto.ok) {
    return parsedPhoto;
  }

  const parsedQuestion = parseQuestion(question, parsedPhoto.value !== undefined);
  if (!parsedQuestion.ok) {
    return parsedQuestion;
  }

  const parsedHistory = parseHistory(history);
  if (!parsedHistory.ok) {
    return parsedHistory;
  }

  return {
    ok: true,
    value: {
      deviceId,
      question: parsedQuestion.value,
      history: parsedHistory.value,
      ...(parsedPhoto.value !== undefined ? { photo: parsedPhoto.value } : {}),
    },
  };
}

function parseQuestion(
  question: unknown,
  hasPhoto: boolean,
): { ok: true; value: string } | { ok: false; error: ValidationFailure } {
  if (question === undefined || question === null) {
    if (hasPhoto) {
      return { ok: true, value: "" };
    }
    return { ok: false, error: "missing_question" };
  }
  if (typeof question !== "string") {
    return { ok: false, error: "missing_question" };
  }
  const trimmed = question.trim();
  if (trimmed === "") {
    if (hasPhoto) {
      return { ok: true, value: "" };
    }
    return { ok: false, error: "missing_question" };
  }
  if (trimmed.length > MAX_QUESTION_CHARS) {
    return { ok: false, error: "question_too_long" };
  }
  return { ok: true, value: trimmed };
}

function parseHistory(
  history: unknown,
): { ok: true; value: HistoryTurn[] } | { ok: false; error: ValidationFailure } {
  if (history === undefined || history === null) {
    return { ok: true, value: [] };
  }
  if (!Array.isArray(history) || history.length > MAX_HISTORY_TURNS) {
    return { ok: false, error: "bad_history" };
  }

  const turns: HistoryTurn[] = [];
  for (const item of history) {
    if (!isRecord(item) || typeof item.text !== "string") {
      return { ok: false, error: "bad_history" };
    }
    const role = normaliseRole(item.role);
    if (role === undefined) {
      return { ok: false, error: "bad_history" };
    }
    const text = item.text.trim();
    if (text === "" || text.length > MAX_HISTORY_CHARS) {
      return { ok: false, error: "bad_history" };
    }
    turns.push({ role, text });
  }
  return { ok: true, value: turns };
}

function normaliseRole(role: unknown): HistoryTurn["role"] | undefined {
  if (role === "user") {
    return "user";
  }
  if (role === "assistant" || role === "quinn") {
    return "assistant";
  }
  return undefined;
}

function parsePhoto(
  photo: unknown,
): { ok: true; value: AskPhoto | undefined } | { ok: false; error: ValidationFailure } {
  if (photo === undefined || photo === null) {
    return { ok: true, value: undefined };
  }
  if (!isRecord(photo)) {
    return { ok: false, error: "bad_photo" };
  }

  const mimeType = typeof photo.mimeType === "string" ? photo.mimeType.trim().toLowerCase() : "";
  if (mimeType === "" || typeof photo.base64 !== "string") {
    return { ok: false, error: "bad_photo" };
  }
  if (!ALLOWED_IMAGE_MIME.has(mimeType)) {
    return { ok: false, error: "unsupported_photo" };
  }

  const base64 = photo.base64.replace(/\s+/g, "");
  if (
    base64 === "" ||
    base64.length > MAX_IMAGE_BASE64_CHARS ||
    base64.length % 4 !== 0 ||
    !BASE64.test(base64)
  ) {
    return { ok: false, error: base64.length > MAX_IMAGE_BASE64_CHARS ? "photo_too_large" : "bad_photo" };
  }

  const bytes = decodeBase64(base64);
  if (bytes === null || bytes.byteLength === 0) {
    return { ok: false, error: "bad_photo" };
  }
  if (bytes.byteLength > MAX_IMAGE_BYTES) {
    return { ok: false, error: "photo_too_large" };
  }
  if (!matchesMime(bytes, mimeType)) {
    return { ok: false, error: "bad_photo" };
  }

  return {
    ok: true,
    value: {
      mimeType: mimeType as AskPhoto["mimeType"],
      base64,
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
