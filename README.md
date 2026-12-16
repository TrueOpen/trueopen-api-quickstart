# TrueOpen API Quickstart

The TrueOpen API is an OpenAI-compatible API for open-weight text and video models. Point any OpenAI SDK at `https://llm.trueopen.ai/v1`, add your API key, and send your first request in a few minutes. Prompts and generated media are never retained (Zero Data Retention).

| | |
|---|---|
| API base URL | `https://llm.trueopen.ai/v1` |
| Console | <https://platform.trueopen.ai> |
| Models and prices | <https://platform.trueopen.ai/pricing> |
| Integration guides | <https://platform.trueopen.ai/guides> |

## Contents

1. [Create an account](#1-create-an-account)
2. [Create an API key](#2-create-an-api-key)
3. [Send your first request](#3-send-your-first-request)
4. [Generate a video](#4-generate-a-video)
5. [Check usage and top up](#5-check-usage-and-top-up)

Reference: [Models](#models) · [Errors](#errors) · [Limits and timeouts](#limits-and-timeouts) · [Privacy](#privacy) · [Integrations](#integrations) · [Support](#support)

## 1. Create an account

Sign up at <https://platform.trueopen.ai/register> with Google or with an email address. Email sign-ups get a verification link; verify your email before you create API keys. Google sign-ups skip this step.

<img src="images/sign-up.png" alt="Sign-up page" width="360">

## 2. Create an API key

In the console, open **API Keys** and click **Create key**. The full key is shown only once, so copy it right away.

The examples read the key from the `TRUEOPEN_API_KEY` environment variable:

```bash
export TRUEOPEN_API_KEY="your key"   # macOS, Linux
setx TRUEOPEN_API_KEY "your key"     # Windows (then open a new terminal)
```

Keep your key secret: do not commit it to a repository or ship it in browser or mobile code.

## 3. Send your first request

Text models use the Chat Completions API, so any OpenAI SDK works once you change the base URL.

**cURL**

```bash
curl https://llm.trueopen.ai/v1/chat/completions \
  -H "Authorization: Bearer $TRUEOPEN_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "huihui-ai/huihui-qwen3.8-27b-abliterated",
    "messages": [{"role": "user", "content": "Say hello in one sentence."}]
  }'
```

**Python** (`pip install openai`)

```python
import os
from openai import OpenAI

client = OpenAI(
    base_url="https://llm.trueopen.ai/v1",
    api_key=os.environ["TRUEOPEN_API_KEY"],
    timeout=600,
)

stream = client.chat.completions.create(
    model="huihui-ai/huihui-qwen3.8-27b-abliterated",
    messages=[{"role": "user", "content": "Say hello in one sentence."}],
    stream=True,
)
for chunk in stream:
    if chunk.choices and chunk.choices[0].delta.content:
        print(chunk.choices[0].delta.content, end="", flush=True)
print()
```

**Node.js** (`npm install openai`)

```js
import OpenAI from "openai";

const client = new OpenAI({
  baseURL: "https://llm.trueopen.ai/v1",
  apiKey: process.env.TRUEOPEN_API_KEY,
  timeout: 600_000,
});

const stream = await client.chat.completions.create({
  model: "huihui-ai/huihui-qwen3.8-27b-abliterated",
  messages: [{ role: "user", content: "Say hello in one sentence." }],
  stream: true,
});

for await (const chunk of stream) {
  process.stdout.write(chunk.choices[0]?.delta?.content ?? "");
}
```

This model is a reasoning model, so the answer can take a few seconds to start. It also supports tool calling and structured outputs. Ready-made setups for chat apps are in the [integration guides](https://platform.trueopen.ai/guides).

Runnable copies are in [`examples/`](examples):

```bash
# cURL (bash)
./examples/curl/chat.sh

# Python
pip install -r examples/python/requirements.txt
python examples/python/chat.py

# Node.js
cd examples/node && npm install && node chat.mjs
```

## 4. Generate a video

Video models turn a start-frame image and a prompt into a short clip (image-to-video). Jobs are asynchronous:

1. `POST /v1/videos` with the image and a prompt. The response contains the job `id`.
2. Poll `GET /v1/videos/{id}` until `status` is `completed`. A job moves from `queued` to `processing` to `completed`; it can also end as `failed`, `cancelled` or `expired`.
3. Download the clip from `GET /v1/videos/{id}/content`.

**The download works once.** The clip is held in memory only and is deleted as soon as you download it, or when `content_expires_at` passes (a few minutes after the job completes). Download it right away and save it to a file.

```bash
# 1. Create the job (multipart/form-data)
curl https://llm.trueopen.ai/v1/videos \
  -H "Authorization: Bearer $TRUEOPEN_API_KEY" \
  -F "model=wan-ai/wan2.2-i2v-a14b" \
  -F "prompt=Slow aerial pan over a misty mountain ridge at dawn" \
  -F "image=@examples/start_frame.png;type=image/png" \
  -F "duration_seconds=5"

# 2. Check the job (repeat until "status" is "completed")
curl https://llm.trueopen.ai/v1/videos/JOB_ID \
  -H "Authorization: Bearer $TRUEOPEN_API_KEY"

# 3. Download once
curl https://llm.trueopen.ai/v1/videos/JOB_ID/content \
  -H "Authorization: Bearer $TRUEOPEN_API_KEY" \
  --output video.mp4
```

Complete scripts that do all three steps (the sample start frame is [`examples/start_frame.png`](examples/start_frame.png)):

```bash
./examples/curl/video.sh            # needs jq
python examples/python/video.py     # needs httpx (in requirements.txt)
node examples/node/video.mjs        # Node.js 18 or later
```

Request fields:

| Field | Required | Notes |
|---|---|---|
| `model` | yes | A video model, for example `wan-ai/wan2.2-i2v-a14b` (480p) or `wan-ai/wan2.2-i2v-a14b-720p` |
| `image` | yes | Start frame: PNG, JPEG or WebP, up to 10 MB, longest side up to 2048 px |
| `prompt` | yes | 1 to 4000 characters |
| `negative_prompt` | no | Up to 2000 characters |
| `duration_seconds` | no | Up to 5 seconds |

When the GPU is free, a 5-second clip is usually ready in under a minute.

Video is billed per generated second, rounded up; see [pricing](https://platform.trueopen.ai/pricing). Jobs that fail or are cancelled are not charged. To stop a job, call `POST /v1/videos/{id}/cancel`.

## 5. Check usage and top up

- **Usage**: the console's **Usage** page shows requests, tokens and cost by day, key or model, and exports CSV. Only metadata (tokens, timing, status) is recorded, never prompts or outputs.
- **Billing**: the **Billing** page shows your balance and history. Use **Top up with crypto** to send USDT or USDC to your own deposit address; it is credited 1:1 once confirmed on-chain. You can also **Request top-up** for a bank transfer or USDT payment.
- **Low balance**: in **Account settings**, you can get an email when your balance drops below an amount you choose.

When the balance runs out, requests return `402 insufficient_quota`. Top up and retry with the same key.

## Models

List the available models (no API key needed):

```bash
curl https://llm.trueopen.ai/v1/models                    # text models
curl "https://llm.trueopen.ai/v1/models?modality=all"     # all models, including video
```

At the time of writing:

| Model | Type |
|---|---|
| `huihui-ai/huihui-qwen3.8-27b-abliterated` | Text: reasoning, tool calling, structured outputs |
| `wan-ai/wan2.2-i2v-a14b` | Video: image-to-video, 480p |
| `wan-ai/wan2.2-i2v-a14b-720p` | Video: image-to-video, 720p |

The list changes over time. Check the endpoint or the [pricing page](https://platform.trueopen.ai/pricing) for the current models and prices.

## Errors

Errors use the OpenAI format:

```json
{
  "error": {
    "message": "Incorrect API key provided, or the key has been disabled or deleted.",
    "type": "invalid_request_error",
    "param": null,
    "code": "invalid_api_key"
  }
}
```

| Status | `code` | Meaning | What to do |
|---|---|---|---|
| 400 | `invalid_parameter` | A parameter is missing or out of range; `param` names it | Fix the request |
| 400 | `context_length_exceeded` | The prompt is longer than the model's context window | Shorten the input |
| 400 | `content_policy` | The prompt or image was refused by the content policy | Change the input |
| 401 | `invalid_api_key` | The key is missing, wrong, disabled or deleted | Check the key |
| 402 | `insufficient_quota` | The balance is used up | Top up, then retry with the same key |
| 403 | `account_disabled` | The account is disabled | Contact support |
| 404 | `model_not_found` | Unknown model, or not enabled for your account | Check `/v1/models` |
| 404 | `video_not_found` | Unknown video job ID | Check the ID and the key's account |
| 409 | `video_not_ready` | Download requested before the job completed | Keep polling |
| 410 | `video_content_gone` | The clip was already downloaded or has expired | Create a new job |
| 413 | `request_too_large` | The request body is too large | Use a smaller image |
| 429 | `rate_limit_exceeded` | Request rate or concurrency limit reached | Retry after `Retry-After` seconds |
| 429 | `capacity_exceeded` | The model is at capacity | Retry after `Retry-After` seconds |
| 503 | `service_unavailable` | Temporarily unavailable | Retry later with backoff |

Every response has an `x-request-id` header. Include it when you report a problem.

## Limits and timeouts

- Each API key and each account has a request-per-minute limit and a concurrency limit. You can see them on the **API Keys** page. When a limit is reached, the API returns `429` with a `Retry-After` header.
- Video jobs also have a per-account concurrency limit; extra jobs get `429 rate_limit_exceeded`.
- A single request can take up to 900 seconds. Set client timeouts to at least 600 seconds.

## Privacy

TrueOpen runs with Zero Data Retention: prompts, images and outputs are not stored. Only request metadata (tokens, timing, status) is kept for billing and usage reports. Generated videos stay in memory until you download them once. See the [API privacy policy](https://platform.trueopen.ai/privacy-api).

## Integrations

- [ComfyUI-TrueOpen](https://github.com/TrueOpen/ComfyUI-TrueOpen): ComfyUI nodes for TrueOpen video and image generation.
- [sillytavern-trueopen](https://github.com/TrueOpen/sillytavern-trueopen): TrueOpen as a SillyTavern chat provider.
- More client setups (Open WebUI and others) are in the [integration guides](https://platform.trueopen.ai/guides).

## Support

Email <support@trueopen.ai> and include the `x-request-id` of the failing request.

## License

The examples in this repository are released under the [MIT License](LICENSE).
