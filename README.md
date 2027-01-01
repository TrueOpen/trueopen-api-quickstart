# TrueOpen API Quickstart

The TrueOpen API is an OpenAI-compatible API for open-weight text, image, speech and video models. Point any OpenAI SDK at `https://llm.trueopen.ai/v1`, add your API key, and send your first request in a few minutes. Prompts and generated media are never retained (Zero Data Retention).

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
4. [Generate an image](#4-generate-an-image)
5. [Generate speech](#5-generate-speech)
6. [Generate a video](#6-generate-a-video)
7. [Check usage and top up](#7-check-usage-and-top-up)

Reference: [Free trial credit](#free-trial-credit) · [Models](#models) · [Errors](#errors) · [Limits and timeouts](#limits-and-timeouts) · [Privacy](#privacy) · [Integrations](#integrations) · [Support](#support)

## 1. Create an account

Sign up at <https://platform.trueopen.ai/register> with Google or with an email address. Email sign-ups get a verification link; verify your email before you create API keys. Google sign-ups skip this step.

Eligible new accounts get **$0.50 of free trial credit** when the email is verified (Google sign-ups get it right away). You can use it on all the [models](#models) listed below except voice cloning. If you get no credit, [top up](#7-check-usage-and-top-up) before your first request. See [Free trial credit](#free-trial-credit).

<img src="images/sign-up.png" alt="Sign-up page" width="360">

## 2. Create an API key

In the console, open **API Keys** and click **Create key**. The full key is shown only once, so copy it right away.

<img src="images/api-keys.png" alt="API Keys page" width="720">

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
(cd examples/node && npm install && node chat.mjs)
```

## 4. Generate an image

Image models turn a text prompt into an image (text-to-image). The request is synchronous: the response is JSON with the finished image as base64 in `data[0].b64_json`. Images are never stored or hosted at a URL (Zero Data Retention), so decode the string and save it to a file.

```bash
curl --fail https://llm.trueopen.ai/v1/images/generations \
  -H "Authorization: Bearer $TRUEOPEN_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "onomaai/illustrious-xl-2.0",
    "prompt": "A quiet alpine lake at sunrise, detailed digital illustration",
    "size": "1024x1024"
  }' \
  --output response.json \
  && jq -j '.data[0].b64_json' response.json | base64 --decode > image.png
```

The response looks like `{"created": 1797400000, "data": [{"b64_json": "iVBORw0KGgo..."}]}`. The command above saves the response to `response.json` and decodes the image to `image.png` (it needs jq). If the request fails, `--fail` makes curl print the HTTP status and stop before decoding; the scripts below also print the error message.

Complete scripts that save the image as a PNG file. Each takes an optional prompt and output file, for example `python examples/python/image.py "A red fox in fresh snow" fox.png`:

```bash
./examples/curl/image.sh            # needs jq
python examples/python/image.py     # needs httpx (in requirements.txt)
node examples/node/image.mjs        # Node.js 18 or later
```

Request fields:

| Field | Required | Notes |
|---|---|---|
| `model` | yes | An image model, for example `onomaai/illustrious-xl-2.0` |
| `prompt` | yes | 1 to 4000 characters |
| `negative_prompt` | no | What to keep out of the image, up to 2000 characters |
| `size` | no | `WIDTHxHEIGHT`, each side a multiple of 64 from 256 to 1024, for example `1024x1024`, `768x1024` or `1024x768`. Default `1024x1024` |
| `steps` | no | Sampling steps, an integer from 1 to 28. Default 20 |
| `seed` | no | An integer. Omit it for a random seed |
| `n` | no | Number of images. Only `1` (the default) |
| `response_format` | no | Only `b64_json` (the default); `url` is not supported |

The maximums above are for `onomaai/illustrious-xl-2.0`. Each image model lists its own in the `limits` object of `GET /v1/models?modality=image` (`max_width`, `max_height`, `max_steps`, `max_n`).

Images are billed per generated image; see [pricing](https://platform.trueopen.ai/pricing). Requests that fail are not charged, including images refused by the content policy.

## 5. Generate speech

Speech models turn text into spoken audio (text-to-speech). The request is synchronous, and the response body is the audio itself, not JSON. Write it straight to a file.

```bash
curl https://llm.trueopen.ai/v1/audio/speech \
  -H "Authorization: Bearer $TRUEOPEN_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "qwen/qwen3-tts-1.7b",
    "input": "Welcome back. Your order is ready for pickup.",
    "voice": "alloy"
  }' \
  --fail --output speech.mp3
```

`--fail` keeps an error response out of `speech.mp3`. The scripts below also print the error message.

Complete scripts that save the audio as an MP3 file. Each takes optional text and an output file, for example `node examples/node/speech.mjs "See you tomorrow." bye.mp3`:

```bash
./examples/curl/speech.sh           # needs jq
python examples/python/speech.py    # needs httpx (in requirements.txt)
node examples/node/speech.mjs       # Node.js 18 or later
```

Request fields:

| Field | Required | Notes |
|---|---|---|
| `model` | yes | A speech model, for example `qwen/qwen3-tts-1.7b` |
| `input` | yes | The text to speak: up to 200 characters and 600 UTF-8 bytes |
| `voice` | yes | A voice from the table below. Not case-sensitive |
| `response_format` | no | `mp3` (the default), `opus`, `aac`, `flac`, `wav` or `pcm` |
| `speed` | no | 0.25 to 4.0. Default 1.0 |

Voices of `qwen/qwen3-tts-1.7b`. Each voice can speak any language the model supports, and sounds most natural in its native language:

| `voice` | Also available as | Description | Native language |
|---|---|---|---|
| `vivian` | `alloy` | Bright young female voice | Chinese |
| `serena` | `nova`, `sage` | Warm, gentle young female voice | Chinese |
| `uncle_fu` | `onyx`, `ballad` | Mature male voice, low and mellow | Chinese |
| `dylan` | | Young male voice from Beijing | Chinese (Beijing dialect) |
| `eric` | | Lively male voice from Chengdu | Chinese (Sichuan dialect) |
| `ryan` | `echo`, `verse` | Dynamic male voice with strong rhythm | English |
| `aiden` | `fable`, `ash` | Sunny American male voice | English |
| `ono_anna` | `shimmer` | Playful female voice | Japanese |
| `sohee` | `coral` | Warm female voice | Korean |

The input limits above are for `qwen/qwen3-tts-1.7b`; its voice cloning model takes up to 200 characters and 800 UTF-8 bytes. Each speech model lists its own in the `limits` object of `GET /v1/models?modality=audio_tts` (`max_input_chars`, `max_input_bytes`). To speak a longer text, split it into parts and send one request per part.

Speech is billed by the UTF-8 bytes of `input` (an English letter is 1 byte; most Chinese, Japanese and Korean characters are 3); see [pricing](https://platform.trueopen.ai/pricing). Requests that fail before any audio is returned are not charged.

### Clone a voice

`qwen/qwen3-tts-1.7b-clone` has no preset voices. It speaks `input` in the voice of a short recording that you send with the request. That recording and its transcript are used for that request only and are not stored. To send them only once, [save the voice](#save-a-voice).

**Only clone a voice with the speaker's permission.** Every request that sends a recording has to state it with `"consent": true`.

This model does not accept [free trial credit](#free-trial-credit): [top up](#7-check-usage-and-top-up) first.

```bash
./examples/curl/speech-clone.sh --consent reference.wav ref_text.txt           # needs jq
python examples/python/speech_clone.py --consent reference.wav ref_text.txt    # needs httpx (in requirements.txt)
node examples/node/speech-clone.mjs --consent reference.wav ref_text.txt       # Node.js 18 or later
```

With the OpenAI SDK, put the extra fields in `extra_body`:

```python
import base64
from pathlib import Path

# client as in "Send your first request"
with client.audio.speech.with_streaming_response.create(
    model="qwen/qwen3-tts-1.7b-clone",
    input="Welcome back. Your order is ready for pickup.",
    voice="clone",
    extra_body={
        "ref_audio": base64.b64encode(Path("reference.wav").read_bytes()).decode("ascii"),
        "ref_text": Path("ref_text.txt").read_text(encoding="utf-8"),
        "consent": True,
    },
) as response:
    response.stream_to_file("speech-clone.mp3")
```

`response_format` and `speed` work as above, and `input` can have up to 200 characters and 800 UTF-8 bytes. These fields are different:

| Field | Required | Notes |
|---|---|---|
| `voice` | yes | `clone`, or the ID of a [saved voice](#save-a-voice) |
| `ref_audio` | yes | The recording as standard base64, without line breaks or a `data:` prefix. URLs are not accepted |
| `ref_text` | yes | Exactly what is said in the recording, up to 500 characters |
| `consent` | yes | Must be the boolean `true` |
| `instructions` | no | Not supported by this model |

The recording:

- WAV (16 or 24-bit PCM) or FLAC (16 or 24-bit), at most 2 MB
- 5 to 20 seconds, 16 to 48 kHz, mono or stereo
- One speaker, close to the microphone, without music or background noise

If your file has another format, convert it first. This also fixes most 24-bit WAV files, which are often written in a variant that is not accepted:

```bash
ffmpeg -i input.m4a -t 20 -ac 1 -ar 24000 -c:a pcm_s16le reference.wav
```

If `-t 20` cuts the recording, `ref_text` must end where the audio ends.

This model is billed by the UTF-8 bytes of `input`, like other speech. The recording and `ref_text` are not billed.

### Save a voice

Save a recording once, then speak with the voice's ID. Saving is free, but needs paid balance. `consent` here also covers storing the voice and every later use of it.

```bash
# Save the voice and keep its ID (needs jq)
VOICE_ID=$(base64 <reference.wav | tr -d '\r\n' |
  jq -Rs --rawfile ref_text ref_text.txt \
    '{name: "Narrator", ref_audio: ., ref_text: $ref_text, consent: true}' |
  curl -sS --fail-with-body https://llm.trueopen.ai/v1/audio/voices \
    -H "Authorization: Bearer $TRUEOPEN_API_KEY" \
    -H "Content-Type: application/json" \
    --data-binary @- | jq -r '.id // error(.error.message)')

# Speak with it, without ref_audio and ref_text
curl https://llm.trueopen.ai/v1/audio/speech \
  -H "Authorization: Bearer $TRUEOPEN_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "qwen/qwen3-tts-1.7b-clone",
    "input": "Welcome back. Your order is ready for pickup.",
    "voice": "'"$VOICE_ID"'"
  }' \
  --fail --output speech-saved-voice.mp3

# List your saved voices
curl https://llm.trueopen.ai/v1/audio/voices \
  -H "Authorization: Bearer $TRUEOPEN_API_KEY"

# Delete the voice
curl -X DELETE "https://llm.trueopen.ai/v1/audio/voices/$VOICE_ID" \
  -H "Authorization: Bearer $TRUEOPEN_API_KEY"
```

`ref_audio`, `ref_text` and `consent` follow the rules above. The other fields:

| Field | Required | Notes |
|---|---|---|
| `name` | yes | 1 to 64 characters |
| `external_id` | no | Your own ID for the end user the voice belongs to: up to 128 letters, digits and `. _ : @ -`. Do not use a name or an email address |
| `expires_after_days` | no | 1 to 365. The voice is deleted this many days after its last use, or after it was saved if it is never used. By default it does not expire |

- Voices belong to your account: all its API keys can use, list and delete them. An account can keep 100 voices by default.
- The list returns 20 voices per page, newest first. Set `limit` (up to 100), and pass the `last_id` of a page as `after` to get the next one.
- To list or delete all voices of one end user, add `?external_id=...` to `GET` or `DELETE /v1/audio/voices`.
- A silent or damaged recording can still be saved; the error then comes with the first speech request.

## 6. Generate a video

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

Video is billed per generated second, rounded up; see [pricing](https://platform.trueopen.ai/pricing). Creating a job holds its estimated cost; if your balance cannot cover it, `POST /v1/videos` returns `402 insufficient_quota`. A completed job is charged its actual cost and the rest of the hold is returned. Jobs that fail, time out or are cancelled are not charged. To stop a job, call `POST /v1/videos/{id}/cancel`.

Free trial accounts (before their first top-up) have video limits; see [Free trial credit](#free-trial-credit).

## 7. Check usage and top up

- **Usage**: the console's **Usage** page shows requests, usage (tokens, images, bytes or seconds) and cost by day, key or model, and exports CSV. Only metadata (usage, timing, status) is recorded, never prompts or outputs.
- **Billing**: the **Billing** page shows your balance and history. Use **Top up with crypto** to send USDT or USDC to your own deposit address; it is credited 1:1 once confirmed on-chain. You can also **Request top-up** for a bank transfer or USDT payment.
- **Low balance**: in **Account settings**, you can get an email when your balance drops below an amount you choose.

<img src="images/usage.png" alt="Usage page" width="720">

<img src="images/billing.png" alt="Billing page" width="720">

When the balance runs out, or cannot cover the maximum cost of a request (for text, the prompt plus `max_tokens`, counting your other requests in progress), requests return `402 insufficient_quota`. Lower `max_tokens` or top up, then retry with the same key.

## Free trial credit

Eligible new accounts get $0.50 of free trial credit when the email is verified; Google sign-ups get it right away. It pays for requests like paid balance, video included. A model that does not accept trial credit returns `402 trial_credit_not_allowed` unless your paid balance covers the request.

- **Who gets it**: one per email address, checked once when the email is verified. Disposable email addresses are not eligible, and none is given when trial credit was recently claimed too many times from the same network (IP address or range), when that day's trial budget (UTC) has run out, or when the offer is paused or temporarily unavailable. Credit that was not added at that point is not added later. The **Billing** page shows the credit you received, or why none was added.
- **Video limits**: until the first top-up, a free trial account has these limits on `POST /v1/videos`. Over a limit, it returns `429 trial_video_limit_exceeded`; `param` names the limit and the `Retry-After` header gives the wait in seconds.
  - `concurrency`: one video job in progress (`queued` or `processing`) at a time.
  - `daily`: up to three video jobs per day (UTC), counting jobs still in progress. Jobs that fail or time out, and jobs cancelled while still `queued`, do not count. A job stopped after it reached `processing`, by cancelling it or by revoking its API key, still counts, although its cost is returned. `Retry-After` runs to the next 00:00 UTC.
  - `queue`: free trial video jobs share limited capacity, and new ones are refused while it is full.
- **Paid requests go first**: when a model is busy, requests and video jobs from paid accounts are served before free trial ones. A running job is never interrupted, so a paid video job waits for at most one free trial video to finish (about a minute).
- **Topping up**: once any top-up is credited, the free trial limits end for good: the video limits no longer apply to new video jobs, and your requests are no longer served after paid ones. You do not need to use up the trial credit first.

## Models

List the available models (no API key needed):

```bash
curl https://llm.trueopen.ai/v1/models                    # text models
curl "https://llm.trueopen.ai/v1/models?modality=all"     # all models: text, image, speech and video
```

To list one type only, use `?modality=image`, `?modality=audio_tts` (speech) or `?modality=video`. Image, speech and video models include a `limits` object with their maximums, such as `max_width`, `max_steps` or `max_input_chars`.

At the time of writing:

| Model | Type |
|---|---|
| `huihui-ai/huihui-qwen3.8-27b-abliterated` | Text: reasoning, tool calling, structured outputs |
| `onomaai/illustrious-xl-2.0` | Image: text-to-image, up to 1024x1024 |
| `qwen/qwen3-tts-1.7b` | Speech: text-to-speech, nine preset voices |
| `qwen/qwen3-tts-1.7b-clone` | Speech: text-to-speech in the voice of [your recording](#clone-a-voice) |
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
| 400 | `invalid_voice` | The speech model does not have the requested `voice` | Use a voice listed in [Generate speech](#5-generate-speech) |
| 400 | `invalid_ref_audio` | The reference recording is not accepted: format, length, size or encoding | See [Clone a voice](#clone-a-voice) |
| 400 | `ref_audio_silent` | The reference recording is silent or too quiet | Use a louder recording |
| 400 | `invalid_ref_text` | The transcript is empty, longer than 500 characters or contains control characters | Fix `ref_text` |
| 400 | `consent_required` | `consent` is not `true` | Get the speaker's permission, then send `"consent": true` |
| 400 | `invalid_name` | The name of a saved voice is missing, longer than 64 characters or contains control characters | Fix `name` |
| 400 | `invalid_request` | The model rejected the request without a more specific code | Fix the request |
| 400 | `context_length_exceeded` | The prompt is longer than the model's context window | Shorten the input |
| 400 | `content_policy` | The input (prompt, text or image) or the generated image was refused by the content policy | Change the input |
| 401 | `invalid_api_key` | The key is missing, wrong, disabled or deleted | Check the key |
| 402 | `insufficient_quota` | The balance is used up, or cannot cover the maximum cost of this request, counting your other requests in progress (for text, the prompt plus `max_tokens`, or the model's output limit when `max_tokens` is not set; for speech, the input; for an image or a video job, its estimated cost) | Lower `max_tokens` (text) or shorten the input (speech), or top up; then retry with the same key |
| 402 | `trial_credit_not_allowed` | The model does not accept trial or promotional credit, and the paid balance cannot cover the request | Top up, then retry with the same key |
| 403 | `account_disabled` | The account is disabled | Contact support |
| 404 | `model_not_found` | Unknown model, or not enabled for your account | Check `/v1/models` |
| 404 | `voice_not_found` | The saved voice does not exist, was deleted or has expired | Check the ID, or save the voice again |
| 404 | `video_not_found` | Unknown video job ID | Check the ID and the key's account |
| 409 | `voice_limit_reached` | The account has reached its limit of saved voices | Delete a voice, or contact support to raise the limit |
| 409 | `video_not_ready` | Download requested before the job completed | Keep polling |
| 410 | `video_content_gone` | The clip was already downloaded or has expired | Create a new job |
| 413 | `request_too_large` | The request body is too large | Use a smaller image or recording |
| 429 | `rate_limit_exceeded` | Request rate or concurrency limit reached | Retry after `Retry-After` seconds |
| 429 | `capacity_exceeded` | The model is at capacity | Retry after `Retry-After` seconds |
| 429 | `trial_video_limit_exceeded` | A [free trial video limit](#free-trial-credit) was reached; `param` is `concurrency`, `daily` or `queue` | Retry after `Retry-After` seconds, or top up to lift the limit |
| 502 | `upstream_error` | The model failed to produce a result | Retry later with backoff |
| 503 | `voice_storage_full` | Saving voices is temporarily unavailable; nothing was saved | Retry later |
| 503 | `service_unavailable` | Temporarily unavailable | Retry later with backoff |
| 504 | `upstream_timeout` | The model did not finish in time | Retry later |

Speech and image requests can also return a more specific code that is not in this table, with status 400, 413 or 422. Handle such a code like `invalid_parameter`: read `message` and `param` (when set), fix the request, and do not retry it unchanged.

Every response has an `x-request-id` header. Include it when you report a problem.

## Limits and timeouts

- Each API key and each account has a request-per-minute limit and a concurrency limit. You can see them on the **API Keys** page. When a limit is reached, the API returns `429` with a `Retry-After` header.
- Video jobs also have a per-account concurrency limit; extra jobs get `429 rate_limit_exceeded`. Free trial accounts have additional video limits, which return `429 trial_video_limit_exceeded`; see [Free trial credit](#free-trial-credit).
- A text request can take up to 900 seconds. Set client timeouts to at least 600 seconds.
- Image requests stop after at most 90 seconds and speech requests after at most 60 seconds. A timeout before the response starts returns a `504` error; a speech response that has already started streaming may end early.
- Each image and speech model has its own size, step and input-length limits, listed in the `limits` object of `GET /v1/models?modality=all`.

## Privacy

TrueOpen runs with Zero Data Retention: prompts, input text, images, audio and other outputs are not stored. The one exception is a [voice you choose to save](#save-a-voice): its recording and transcript are stored encrypted until you delete the voice or it expires, and encrypted backups of them expire within 30 days after that. Otherwise, only request metadata (usage, timing, status) is kept for billing and usage reports. Generated images are returned only as base64 in the response, never as hosted URLs; speech audio is streamed back in the response; generated videos stay in memory until you download them once or they expire. See the [API privacy policy](https://platform.trueopen.ai/privacy-api).

## Integrations

- [ComfyUI-TrueOpen](https://github.com/TrueOpen/ComfyUI-TrueOpen): ComfyUI nodes for TrueOpen video and image generation.
- [sillytavern-trueopen](https://github.com/TrueOpen/sillytavern-trueopen): TrueOpen as a SillyTavern chat provider.
- More client setups (Open WebUI and others) are in the [integration guides](https://platform.trueopen.ai/guides).

## Support

Email <support@trueopen.ai> and include the `x-request-id` of the failing request.

## License

The examples in this repository are released under the [MIT License](LICENSE).
