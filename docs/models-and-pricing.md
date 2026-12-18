# Gemini models and prices

This note is for people building Quinn. It is not shown in the app. Nothing in the app or the worker calls these services.

Checked on 17 December 2026. The tables below were read from Google's public pages:

- Models: https://ai.google.dev/gemini-api/docs/models (markdown mirror: https://ai.google.dev/gemini-api/docs/models.md)
- Prices: https://ai.google.dev/gemini-api/docs/pricing (markdown mirror: https://ai.google.dev/gemini-api/docs/pricing.md)

Prices are US dollars per 1 million tokens on the paid Standard tier, unless a row says otherwise. "Listed" means the id appears on that public models page. No request was sent to the API, so a new project key was not tried.

| Name in the brief | On the public list? | API id | Input, per 1M | Output, per 1M | Audio | Free tier |
| --- | --- | --- | --- | --- | --- | --- |
| gemini-3.5-flash-lite | Yes. Marked Stable. | `gemini-3.5-flash-lite` | $0.30 for text, image, video and audio | $2.50, including thinking | Same $0.30 input. No separate audio output price. | Input and output free of charge |
| gemini-3.8-flash | Yes. Marked Stable. | `gemini-3.8-flash` | $0.75 until 31 December 2026, then $1.50 from 1 January 2027 | $3.75 until 31 December 2026, then $7.50 from 1 January 2027, including thinking | No separate audio price on the Standard table | Input and output free of charge |
| gemini-4-carbon | Yes. Listed under Gemini 4. The index line does not add a Stable or Preview label. | `gemini-4-carbon` | $4.00 | $20.00, including thinking | The models page lists audio as an input. The price table has one input rate and no audio split. | Not available |
| gemini-4-live | Yes. Live API over WebSocket only. The models page says it does not support `generateContent` or the Interactions API. | `gemini-4-live` | $0.75 text. $3.00 or $0.005 per minute audio. $1.00 or $0.002 per minute image or video. | $4.50 text. $12.00 or $0.018 per minute audio. Including thinking. | Published on the same row, as above. Google prints the per-million and per-minute figures with "or" and does not show a tokens-per-second sum on this model's section. | Input and output free of charge |

Today, 17 December 2026, the current `gemini-3.8-flash` Standard rates are the ones that run through 31 December 2026.

## Also on the same pricing page

Batch, paid, per 1M tokens:

| API id | Batch input | Batch output |
| --- | --- | --- |
| `gemini-3.5-flash-lite` | $0.15 (text, image, video and audio) | $1.25 |
| `gemini-3.8-flash` | $0.375 until 31 December 2026, then $0.75 | $1.875 until 31 December 2026, then $3.75 |
| `gemini-4-carbon` | $2.00 | $10.00 |
| `gemini-4-live` | Not listed on its section | Not listed on its section |

`gemini-4-carbon` Flex is also listed, at $2.00 input and $10.00 output per 1M tokens.

## Not confirmed

- Whether a new API key can call each id. The pages list them. No live call was made.
- Flex and Priority rates for `gemini-3.5-flash-lite`, `gemini-3.8-flash` and `gemini-4-live`. They were not copied. Carbon Flex is confirmed above. Carbon Priority was on the page and was not copied.
- A separate audio price for `gemini-3.8-flash` and `gemini-4-carbon`. Not published as its own line.
- A tokens-per-second figure behind the `gemini-4-live` per-minute audio prices. Not published on that model's section.
- Batch rates for `gemini-4-live`. Not on its pricing section.
