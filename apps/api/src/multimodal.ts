// SPDX-License-Identifier: Apache-2.0 OR MIT

import { PHOTO_ONLY_QUESTION, SYSTEM_INSTRUCTION } from "./prompt";
import type { AskImage, AskInput } from "./validate";

export type TextPart = { text: string };
export type ImagePart = { inlineData: { mimeType: string; data: string } };
export type UpstreamPart = TextPart | ImagePart;

export type UpstreamRequest = {
  systemInstruction: string;
  contents: Array<{
    role: "user";
    parts: UpstreamPart[];
  }>;
};

export function questionForAsk(input: Pick<AskInput, "question" | "image">): string {
  const trimmed = input.question.trim();
  if (trimmed !== "") {
    return trimmed;
  }
  if (input.image !== undefined) {
    return PHOTO_ONLY_QUESTION;
  }
  return "";
}

export function buildUpstreamRequest(input: Pick<AskInput, "question" | "image">): UpstreamRequest {
  const parts: UpstreamPart[] = [];
  if (input.image !== undefined) {
    parts.push(imagePart(input.image));
  }
  parts.push({ text: questionForAsk(input) });
  return {
    systemInstruction: SYSTEM_INSTRUCTION,
    contents: [{ role: "user", parts }],
  };
}

function imagePart(image: AskImage): ImagePart {
  return {
    inlineData: {
      mimeType: image.mimeType,
      data: image.data,
    },
  };
}
