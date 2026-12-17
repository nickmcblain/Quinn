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
  "secondaryTextLight",
  "secondaryTextDark",
  "glowLight",
  "glowDark",
  "pillFillLight",
  "pillFillDark",
  "pillStrokeLight",
  "pillStrokeDark",
];

const sizeKeys = [
  "spacingPt",
  "minTouchTargetPt",
  "bodyTextMinPt",
  "bodyTextMaxPt",
  "pillRadiusPt",
  "iconPt",
  "pillFillOpacity",
  "glowOpacity",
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

function rgba(hex, alpha) {
  const n = Number.parseInt(hex, 16);
  const red = (n >> 16) & 255;
  const green = (n >> 8) & 255;
  const blue = n & 255;
  return `rgba(${red}, ${green}, ${blue}, ${alpha})`;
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

function icon(name) {
  const common = `viewBox="0 0 24 24" width="${sizes.iconPt}" height="${sizes.iconPt}" aria-hidden="true"`;
  if (name === "menu") {
    return `<svg ${common}><path d="M4 7h16M4 12h16M4 17h16" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"/></svg>`;
  }
  if (name === "camera") {
    return `<svg ${common}><path d="M4 8h3l1.5-2h7L17 8h3a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2v-8a2 2 0 0 1 2-2z" fill="none" stroke="currentColor" stroke-width="1.7"/><circle cx="12" cy="13" r="3" fill="none" stroke="currentColor" stroke-width="1.7"/></svg>`;
  }
  if (name === "mic") {
    return `<svg ${common}><rect x="9" y="3" width="6" height="10" rx="3" fill="none" stroke="currentColor" stroke-width="1.7"/><path d="M6 11a6 6 0 0 0 12 0M12 17v3M8 20h8" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"/></svg>`;
  }
  return `<svg ${common}><path d="M6 6l12 12M18 6L6 18" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"/></svg>`;
}

function previewHtml(mode) {
  const dark = mode === "dark";
  const background = `#${dark ? colors.backgroundDark : colors.backgroundLight}`;
  const text = `#${dark ? colors.textDark : colors.textLight}`;
  const secondary = `#${dark ? colors.secondaryTextDark : colors.secondaryTextLight}`;
  const glow = rgba(dark ? colors.glowDark : colors.glowLight, sizes.glowOpacity);
  const glowClear = rgba(dark ? colors.glowDark : colors.glowLight, 0);
  const pill = rgba(dark ? colors.pillFillDark : colors.pillFillLight, sizes.pillFillOpacity);
  const stroke = `#${dark ? colors.pillStrokeDark : colors.pillStrokeLight}`;
  const target = sizes.minTouchTargetPt;
  const type = sizes.bodyTextMinPt;
  const gap = sizes.spacingPt;
  const radius = sizes.pillRadiusPt;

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
      margin: 0;
      padding: 20px 24px 8px;
      font-size: 22px;
      font-weight: 700;
    }
    .note {
      margin: 0;
      padding: 0 24px 16px;
      font-size: 16px;
      max-width: 860px;
    }
    .columns {
      display: flex;
      align-items: flex-start;
      gap: 28px;
      padding: 0 24px 32px;
    }
    .columns section { width: 390px; }
    h2 {
      margin: 0 0 8px;
      font-size: 18px;
      line-height: 24px;
    }
    .phone {
      position: relative;
      width: 390px;
      height: 844px;
      box-sizing: border-box;
      overflow: hidden;
      color: ${text};
      background: ${background};
      outline: 1px solid #111827;
    }
    .phone.home {
      background:
        radial-gradient(90% 46% at 50% 100%, ${glow} 0%, ${glowClear} 72%),
        ${background};
    }
    .icon {
      width: ${target}px;
      height: ${target}px;
      display: flex;
      align-items: center;
      justify-content: center;
      padding: 0;
      border: 0;
      background: transparent;
      color: inherit;
    }
    .menu { position: absolute; top: 8px; left: 4px; }
    .close { position: absolute; top: 8px; right: 4px; }
    .greeting {
      position: absolute;
      left: ${gap}px;
      right: ${gap}px;
      top: 50%;
      margin: 0;
      transform: translateY(-50%);
      text-align: center;
      font-size: ${type}px;
      line-height: 1.25;
    }
    .pill {
      position: absolute;
      left: ${gap}px;
      right: ${gap}px;
      bottom: ${gap}px;
      height: ${target}px;
      box-sizing: border-box;
      display: flex;
      align-items: center;
      overflow: hidden;
      border-radius: ${radius}px;
      box-shadow: inset 0 0 0 1px ${stroke};
      background: ${pill};
    }
    .placeholder {
      flex: 1;
      font-size: ${type}px;
      color: ${secondary};
    }
    .rows {
      position: absolute;
      top: ${8 + target}px;
      left: 0;
      right: 0;
      bottom: 0;
    }
    .row {
      display: flex;
      align-items: center;
      width: 100%;
      min-height: ${target}px;
      box-sizing: border-box;
      padding: 0 24px;
      border: 0;
      background: transparent;
      color: ${text};
      font-size: ${type}px;
      text-align: left;
    }
  </style>
</head>
<body>
  <p class="banner">Token preview — not the iOS app (${mode})</p>
  <p class="note">Home screen and past conversations from packages/design-tokens/tokens.json. This is not the SwiftUI app. Body text is ${type}px here. The app scales that size with the system setting, up to ${sizes.bodyTextMaxPt}pt. Menu, camera, mic and each past conversation are ${target}px targets. The greeting follows the clock in the app.</p>
  <div class="columns">
    <section>
      <h2>Home — token preview, not the iOS app</h2>
      <div class="phone home">
        <button class="icon menu" type="button" aria-label="Menu">${icon("menu")}</button>
        <p class="greeting">Good afternoon</p>
        <div class="pill">
          <button class="icon" type="button" aria-label="Take a photo to check">${icon("camera")}</button>
          <span class="placeholder">Ask Quinn</span>
          <button class="icon" type="button" aria-label="Speak your question">${icon("mic")}</button>
        </div>
      </div>
    </section>
    <section>
      <h2>Past conversations — token preview, not the iOS app</h2>
      <div class="phone">
        <button class="icon close" type="button" aria-label="Close">${icon("close")}</button>
        <div class="rows">
          <button class="row" type="button">New chat</button>
          <button class="row" type="button">Is this text a scam</button>
          <button class="row" type="button">Photo to check</button>
          <button class="row" type="button">A call about my bank</button>
        </div>
      </div>
    </section>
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
