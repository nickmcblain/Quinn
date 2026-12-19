// SPDX-License-Identifier: Apache-2.0 OR MIT

import { PHOTO_ONLY_QUESTION, SYSTEM_INSTRUCTION } from "./prompt.js";
import type { AskInput, AskPhoto, HistoryTurn } from "./validate.js";

export type TextPart = { type: "text"; text: string };
export type ImagePart = { type: "image_url"; image_url: { url: string } };
export type ContentPart = TextPart | ImagePart;

export type ChatMessage = {
  role: "system" | "user" | "assistant";
  content: string | ContentPart[];
};

export type OpenRouterRequest = {
  model: string;
  messages: ChatMessage[];
};

export function questionForAsk(input: Pick<AskInput, "question" | "photo">): string {
  const trimmed = input.question.trim();
  if (trimmed !== "") {
    return trimmed;
  }
  if (input.photo !== undefined) {
    return PHOTO_ONLY_QUESTION;
  }
  return "";
}

export function buildOpenRouterRequest(
  input: Pick<AskInput, "question" | "photo" | "history">,
  model: string,
): OpenRouterRequest {
  const messages: ChatMessage[] = [{ role: "system", content: SYSTEM_INSTRUCTION }];
  for (const turn of input.history) {
    messages.push(historyMessage(turn));
  }
  messages.push({
    role: "user",
    content: userContent(input),
  });
  return { model, messages };
}

function historyMessage(turn: HistoryTurn): ChatMessage {
  return { role: turn.role, content: turn.text };
}

function userContent(input: Pick<AskInput, "question" | "photo">): string | ContentPart[] {
  const text = questionForAsk(input);
  if (input.photo === undefined) {
    return text;
  }
  return [{ type: "text", text }, imagePart(input.photo)];
}

function imagePart(photo: AskPhoto): ImagePart {
  return {
    type: "image_url",
    image_url: {
      url: `data:${photo.mimeType};base64,${photo.base64}`,
    },
  };
}
