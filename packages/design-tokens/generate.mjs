// SPDX-License-Identifier: Apache-2.0 OR MIT
// Reads tokens.json and writes the Swift constants the iOS app uses.

import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const repoRoot = resolve(here, "../..");
const tokens = JSON.parse(readFileSync(resolve(here, "tokens.json"), "utf8"));

const colorKeys = [
  "backgroundLight",
  "backgroundDark",
  "textLight",
  "textDark",
  "secondaryTextLight",
  "secondaryTextDark",
  "mutedTextLight",
  "mutedTextDark",
  "pillSolidLight",
  "pillSolidDark",
  "chatLight",
  "chatDark",
  "onChatLight",
  "onChatDark",
  "chromeSolidLight",
  "chromeSolidDark",
  "strokeLight",
  "strokeDark",
  "sendFillDisabledLight",
  "sendFillDisabledDark",
  "sendArrowDisabledLight",
  "sendArrowDisabledDark",
];

const sizeKeys = [
  "marginPt",
  "minTouchTargetPt",
  "glassButtonPt",
  "greetingPt",
  "titlePt",
  "bodyPt",
  "sectionPt",
  "rowPitchPt",
  "iconPt",
  "composerHeightPt",
];

function hexDigits(value, key) {
  if (typeof value !== "string" || !/^#[0-9A-Fa-f]{6}$/.test(value)) {
    throw new Error(`${key} must be a #RRGGBB colour`);
  }
  return value.slice(1).toUpperCase();
}

function numberValue(value, key) {
  if (typeof value !== "number" || !Number.isFinite(value)) {
    throw new Error(`${key} must be a number`);
  }
  return value;
}

const colors = Object.fromEntries(
  colorKeys.map((key) => [key, hexDigits(tokens.color?.[key], key)]),
);
const sizes = Object.fromEntries(
  sizeKeys.map((key) => [key, numberValue(tokens.size?.[key], key)]),
);

const swiftLines = [
  "// Generated from packages/design-tokens/tokens.json. Do not edit.",
  "// SPDX-License-Identifier: Apache-2.0 OR MIT",
  "",
  "enum QuinnTokens {",
  ...colorKeys.map((key) => `    static let ${key}: UInt32 = 0x${colors[key]}`),
  ...sizeKeys.map((key) => `    static let ${key}: Double = ${sizes[key]}`),
  "}",
  "",
];

const swiftPath = resolve(repoRoot, "apps/ios/Quinn/GeneratedTokens.swift");
mkdirSync(dirname(swiftPath), { recursive: true });
writeFileSync(swiftPath, swiftLines.join("\n"));
console.log(`Wrote ${swiftPath}`);
