# Quinn

Quinn is a small app for adults in the UK, aged 55 and over. Margaret is 74 and lives in Surrey. David is 61 and lives in Yorkshire. Sarah is 42. She is the daughter who sets it up.

This is the first skeleton. There is no sign-in, and the phone app does not talk to the worker yet.

## What is here

- `apps/ios` — SwiftUI shell. Three raised keys on the home screen. Hold to Talk stays down while a finger is on it. The other two open a placeholder page.
- `apps/api` — Cloudflare Worker stub. `POST /v1/ask` checks the question, counts it against 35 a day for each device, and returns a stand-in spoken reply. It does not call out to another service.
- `packages/design-tokens` — the colours and sizes, and the script that writes the Swift constants.
- `packages/prompts` — wording for a later scam page. Forward suspicious texts to 7726. Call 159 for your bank.
- `docs/models-and-pricing.md` — prices checked on 17 December 2026. Nothing uses them yet.

Button labels are white. The three fills are dark, so the main text colour would be hard to read on them.

## Checks

```bash
npm install
npm test
npm run typecheck
npm run generate
```

On a Mac, with [XcodeGen](https://github.com/yonaskolb/XcodeGen) installed:

```bash
cd apps/ios
xcodegen generate
open Quinn.xcodeproj
```

There is no Xcode project in the repo. `project.yml` is the source.

Do not deploy the worker from this skeleton. The KV id in `apps/api/wrangler.jsonc` is a placeholder.

## Previews

`docs/token-preview-light.html` and `docs/token-preview-dark.html` show the raised keys at rest, and Hold to Talk held down. They are not the iOS app. Regenerate them with `npm run generate`.

## Licence

Apache-2.0 or MIT, at your option. See `LICENSE`.
