// SPDX-License-Identifier: Apache-2.0 OR MIT
// Reads tokens.json and writes the Swift constants plus the HTML previews.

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
  "holdToTalk",
  "showMeSomething",
  "typeAQuestion",
  "buttonLabel",
];

const sizeKeys = [
  "holdToTalkHeightFraction",
  "showMeSomethingHeightFraction",
  "typeAQuestionHeightFraction",
  "spacingPt",
  "minTouchTargetPt",
  "bodyTextMinPt",
  "bodyTextMaxPt",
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

function previewHtml(mode) {
  const dark = mode === "dark";
  const background = `#${dark ? colors.backgroundDark : colors.backgroundLight}`;
  const text = `#${dark ? colors.textDark : colors.textLight}`;
  const screenHeight = 844;
  const spacing = sizes.spacingPt;
  const buttons = [
    ["Hold to Talk", colors.holdToTalk, sizes.holdToTalkHeightFraction],
    ["Show Me Something", colors.showMeSomething, sizes.showMeSomethingHeightFraction],
    ["Type a Question", colors.typeAQuestion, sizes.typeAQuestionHeightFraction],
  ];
  const buttonMarkup = buttons
    .map(([label, fill, fraction]) => {
      const height = Math.max(screenHeight * fraction, sizes.minTouchTargetPt);
      return `      <div class="action" style="height:${height}px;background:#${fill}">${label}</div>`;
    })
    .join("\n");

  return `<!DOCTYPE html>
<html lang="en-GB">
<head>
  <meta charset="utf-8">
  <title>Token preview, not the iOS app (${mode})</title>
  <style>
    body {
      margin: 0;
      background: #d6d3d1;
      color: #111827;
      font-family: -apple-system, "Segoe UI", sans-serif;
    }
    .banner {
      padding: 20px 24px 8px;
      font-size: 22px;
      font-weight: 700;
    }
    .note {
      padding: 0 24px 16px;
      font-size: 16px;
      max-width: 640px;
    }
    .phone {
      width: 390px;
      height: ${screenHeight}px;
      margin: 0 24px 24px;
      background: ${background};
      color: ${text};
      box-sizing: border-box;
      padding: ${spacing}px;
      outline: 1px solid #111827;
    }
    .stack {
      display: flex;
      flex-direction: column;
      gap: ${spacing}px;
    }
    .action {
      display: flex;
      align-items: center;
      justify-content: center;
      text-align: center;
      color: #${colors.buttonLabel};
      font-size: ${sizes.bodyTextMinPt}px;
      font-weight: 600;
      padding: 0 ${spacing}px;
    }
  </style>
</head>
<body>
  <p class="banner">Token preview — not the iOS app (${mode})</p>
  <p class="note">Colours, type size and spacing are read from packages/design-tokens/tokens.json. This is a static picture of the home screen. It is not the SwiftUI app. Body text is ${sizes.bodyTextMinPt}px here. The app scales that size with the system setting, up to ${sizes.bodyTextMaxPt}pt.</p>
  <div class="phone">
    <div class="stack">
${buttonMarkup}
    </div>
  </div>
</body>
</html>
`;
}

const docsDir = resolve(repoRoot, "docs");
mkdirSync(docsDir, { recursive: true });
const lightPath = resolve(docsDir, "token-preview-light.html");
const darkPath = resolve(docsDir, "token-preview-dark.html");
writeFileSync(lightPath, previewHtml("light"));
writeFileSync(darkPath, previewHtml("dark"));

console.log(`Wrote ${swiftPath}`);
console.log(swiftLines.join("\n"));
console.log(`Wrote ${lightPath}`);
console.log(`Wrote ${darkPath}`);
