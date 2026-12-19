// SPDX-License-Identifier: Apache-2.0 OR MIT

/** Plain UK English replies the phone can show as they are. */
export const USER_MESSAGES = {
  invalidJson: "Quinn could not read that question. Please try again.",
  missingDevice: "Quinn could not tell which phone this is. Please try again.",
  badDevice: "Quinn could not tell which phone this is. Please try again.",
  missingQuestion: "Please type a question or add a photo.",
  questionTooLong: "That question is too long. Please shorten it and try again.",
  badHistory: "Quinn could not read the earlier questions. Please try again.",
  badPhoto: "That photo could not be used. Please try another picture.",
  unsupportedPhoto: "Please use a JPEG or PNG photo.",
  photoTooLarge: "That photo is too large. Please try a smaller picture.",
  payloadTooLarge: "That question is too large to send. Please try a smaller photo.",
  dailyCap: "You have used today's questions. Please try again tomorrow.",
  notReady: "Quinn cannot answer just now. Please try again in a moment.",
  upstream: "Quinn could not get an answer just now. Please try again.",
  method: "Please send the question again.",
  missing: "That page is not here.",
} as const;
