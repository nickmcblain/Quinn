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
  "holdToTalkSkirt",
  "showMeSomethingSkirt",
  "typeAQuestionSkirt",
  "holdToTalkHighlight",
  "showMeSomethingHighlight",
  "typeAQuestionHighlight",
  "listeningLight",
  "shadow",
];

const sizeKeys = [
  "holdToTalkHeightFraction",
  "showMeSomethingHeightFraction",
  "typeAQuestionHeightFraction",
  "spacingPt",
  "minTouchTargetPt",
  "bodyTextMinPt",
  "bodyTextMaxPt",
  "cornerRadiusPt",
  "skirtDepthPt",
  "pressTravelPt",
  "shadowOffsetYPt",
  "shadowBlurPt",
  "shadowOpacity",
  "pressedShadowOffsetYPt",
  "pressedShadowBlurPt",
  "pressedShadowOpacity",
  "listeningLightPt",
  "listeningGlowPt",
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

function keyMarkup({ label, role, fill, skirt, highlight, fraction, pressed = false }) {
  const height = Math.max(844 * fraction, sizes.minTouchTargetPt);
  const pressedClass = pressed ? " is-pressed" : "";
  const lamp =
    role === "talk"
      ? `<span class="lamp"></span><span class="label-down">Listening</span>`
      : "";
  const restClass = "label-rest";
  return `        <div class="key ${role}${pressedClass}" style="height:${height}px;--fill:#${fill};--skirt:#${skirt};--highlight:#${highlight}">
          <div class="skirt"></div>
          <div class="face">
            ${lamp}
            <span class="${restClass}">${label}</span>
          </div>
        </div>`;
}

function previewHtml(mode) {
  const dark = mode === "dark";
  const background = `#${dark ? colors.backgroundDark : colors.backgroundLight}`;
  const text = `#${dark ? colors.textDark : colors.textLight}`;
  const resting = [
    keyMarkup({
      label: "Hold to Talk",
      role: "talk",
      fill: colors.holdToTalk,
      skirt: colors.holdToTalkSkirt,
      highlight: colors.holdToTalkHighlight,
      fraction: sizes.holdToTalkHeightFraction,
    }),
    keyMarkup({
      label: "Show Me Something",
      role: "plain",
      fill: colors.showMeSomething,
      skirt: colors.showMeSomethingSkirt,
      highlight: colors.showMeSomethingHighlight,
      fraction: sizes.showMeSomethingHeightFraction,
    }),
    keyMarkup({
      label: "Type a Question",
      role: "plain",
      fill: colors.typeAQuestion,
      skirt: colors.typeAQuestionSkirt,
      highlight: colors.typeAQuestionHighlight,
      fraction: sizes.typeAQuestionHeightFraction,
    }),
  ].join("\n");
  const pressed = keyMarkup({
    label: "Hold to Talk",
    role: "talk",
    fill: colors.holdToTalk,
    skirt: colors.holdToTalkSkirt,
    highlight: colors.holdToTalkHighlight,
    fraction: sizes.holdToTalkHeightFraction,
    pressed: true,
  });
  const shadow = rgba(colors.shadow, sizes.shadowOpacity);
  const pressedShadow = rgba(colors.shadow, sizes.pressedShadowOpacity);
  const remainingLip = Math.max(0, sizes.skirtDepthPt - sizes.pressTravelPt);

  return `<!DOCTYPE html>
<html lang="en-GB">
<head>
  <meta charset="utf-8">
  <title>Token preview, not the iOS app (${mode})</title>
  <style>
    :root {
      --radius: ${sizes.cornerRadiusPt}px;
      --skirt-depth: ${sizes.skirtDepthPt}px;
      --pressed-lip: ${remainingLip}px;
      --shadow: 0 ${sizes.shadowOffsetYPt}px ${sizes.shadowBlurPt}px ${shadow};
      --shadow-pressed: 0 ${sizes.pressedShadowOffsetYPt}px ${sizes.pressedShadowBlurPt}px ${pressedShadow};
      --label: #${colors.buttonLabel};
      --type: ${sizes.bodyTextMinPt}px;
      --gap: ${sizes.spacingPt}px;
      --lamp: #${colors.listeningLight};
      --lamp-size: ${sizes.listeningLightPt}px;
      --lamp-glow: ${sizes.listeningGlowPt}px;
    }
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
    .phone, .stage {
      width: 390px;
      background: ${background};
      color: ${text};
      box-sizing: border-box;
      padding: var(--gap);
      outline: 1px solid #111827;
    }
    .phone { height: 844px; }
    .stack {
      display: flex;
      flex-direction: column;
      gap: var(--gap);
    }
    .key {
      position: relative;
      border-radius: var(--radius);
      box-shadow: var(--shadow);
      user-select: none;
    }
    .skirt, .face {
      position: absolute;
      left: 0;
      right: 0;
      border-radius: var(--radius);
    }
    .skirt {
      top: 0;
      bottom: 0;
      background: var(--skirt);
    }
    .face {
      top: 0;
      bottom: var(--skirt-depth);
      display: flex;
      flex-direction: column;
      align-items: center;
      justify-content: center;
      gap: 10px;
      padding: 0 var(--gap);
      text-align: center;
      color: var(--label);
      font-size: var(--type);
      font-weight: 600;
      background: linear-gradient(180deg, var(--highlight) 0%, var(--fill) 42%);
      transition: bottom 160ms ease, background 160ms ease;
    }
    .lamp, .label-down { display: none; }
    .lamp {
      width: var(--lamp-size);
      height: var(--lamp-size);
      border-radius: 50%;
      background: var(--lamp);
      box-shadow: 0 0 var(--lamp-glow) var(--lamp);
    }
    .key:active, .key.is-pressed { box-shadow: var(--shadow-pressed); }
    .key:active .face, .key.is-pressed .face { bottom: var(--pressed-lip); }
    .key.talk:active .lamp, .key.talk.is-pressed .lamp,
    .key.talk:active .label-down, .key.talk.is-pressed .label-down { display: block; }
    .key.talk:active .label-rest, .key.talk.is-pressed .label-rest { display: none; }
    @media (prefers-reduced-motion: reduce) {
      .face { transition: none; }
      .key:active .face, .key.is-pressed .face {
        bottom: var(--skirt-depth);
        background: var(--skirt);
      }
    }
  </style>
</head>
<body>
  <p class="banner">Token preview — not the iOS app (${mode})</p>
  <p class="note">Raised keys from packages/design-tokens/tokens.json. This is not the SwiftUI app. Click a resting key to sink it. Body text is ${sizes.bodyTextMinPt}px here. The app scales that size with the system setting, up to ${sizes.bodyTextMaxPt}pt.</p>
  <div class="columns">
    <section>
      <h2>Resting</h2>
      <div class="phone">
        <div class="stack">
${resting}
        </div>
      </div>
    </section>
    <section>
      <h2>Pressed Hold to Talk — token preview, not the iOS app</h2>
      <div class="stage">
        <div class="stack">
${pressed}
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
