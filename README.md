# Quinn

Quinn is a small app for adults in the UK, aged 55 and over. Margaret is 74 and lives in Surrey. David is 61 and lives in Yorkshire. Sarah is 42. She is the daughter who sets it up.

This is the first working helper. There is no sign-in, and the phone app does not talk to the worker yet.

## What is here

- `apps/ios` — SwiftUI app for iOS 26. Speak turns speech into the question, Camera can take or choose a photo, replies can be read aloud in British English, and Settings has Theme and Text Size. Past conversations stay on the phone.
- `apps/api` — Cloudflare Worker stub. `POST /v1/ask` checks the question or photo, counts it against 35 a day for each device, and returns a stand-in spoken reply. It does not call out to another service.
- `packages/design-tokens` — the colours and sizes, and the script that writes the Swift constants.
- `packages/prompts` — wording for a later scam page. Forward suspicious texts to 7726. Call 159 for your bank.
- `docs/models-and-pricing.md` — prices checked on 17 December 2026. Nothing uses them yet.

## Checks

```bash
npm install
npm test
npm run typecheck
npm run generate
```

On a Mac with Xcode 26 and [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```bash
cd apps/ios
xcodegen generate
xcodebuild -scheme Quinn -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
```

There is no Xcode project in the repo. `project.yml` is the source.

Do not deploy the worker from this skeleton. The KV id in `apps/api/wrangler.jsonc` is a placeholder.

## Licence

Apache-2.0 or MIT, at your option. See `LICENSE`.
