# Quinn

Quinn is a small app for adults in the UK, aged 55 and over. Margaret is 74 and lives in Surrey. David is 61 and lives in Yorkshire. Sarah is 42. She is the daughter who sets it up.

There is no sign-in. The phone asks questions, including photos, and Quinn answers in plain UK English.

## What is here

- `apps/ios` — SwiftUI app for iOS 26. Speak turns speech into the question, Camera can take or choose a photo, replies can be read aloud in British English, and Settings has Style, Theme, and Text Size. Clear Print is the default look. Past conversations stay on the phone. The app sends each question to the Quinn service.
- `apps/api` — Bun server for Railway. `GET /health` reports that the service is up. `POST /ask` checks the question or photo, counts it against 35 a day for each device, and asks OpenRouter for the answer.
- `packages/design-tokens` — the colours and sizes, and the script that writes the Swift constants.
- `packages/prompts` — wording for a later scam page. Forward suspicious texts to 7726. Call 159 for your bank.
- `docs/models-and-pricing.md` — earlier price notes. The live service uses OpenRouter.

## Checks

```bash
npm install
npm run generate
cd apps/api
bun install
bun test
bunx tsc --noEmit
```

Copy `apps/api/.env.example` to `apps/api/.env` for a local server. Put the OpenRouter key in `OPENROUTER_API_KEY`. Do not commit that file.

```bash
cd apps/api
bun run start
```

The server listens on `0.0.0.0` and `PORT`, or `8787` when `PORT` is unset. Railway should set `OPENROUTER_API_KEY`. `OPENROUTER_MODEL` is optional and defaults to `google/gemini-2.5-flash`.

On a Mac with Xcode 26 and [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```bash
cd apps/ios
xcodegen generate
xcodebuild -scheme Quinn -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
```

`project.yml` is the source for the Xcode project. The checked-in `Quinn.xcodeproj` is kept in step so Xcode Cloud can build from the commit.

## Licence

Apache-2.0 or MIT, at your option. See `LICENSE`.
