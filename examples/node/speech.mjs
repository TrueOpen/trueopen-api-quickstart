// Text-to-speech: turn text into speech and save it as an MP3 file.
//
//   node speech.mjs [text] [output file]
//
// Needs Node.js 18 or later (built-in fetch). Set TRUEOPEN_API_KEY first.
import { writeFile } from "node:fs/promises";

const BASE_URL = "https://llm.trueopen.ai/v1";
const text = process.argv[2] ?? "Welcome back. Your order is ready for pickup.";
const output = process.argv[3] ?? "speech.mp3";

const res = await fetch(`${BASE_URL}/audio/speech`, {
  method: "POST",
  headers: {
    Authorization: `Bearer ${process.env.TRUEOPEN_API_KEY}`,
    "Content-Type": "application/json",
  },
  body: JSON.stringify({
    model: "qwen/qwen3-tts-1.7b",
    input: text,
    voice: "alloy",
    response_format: "mp3",
  }),
  signal: AbortSignal.timeout(180_000),
});
if (!res.ok) {
  console.error(`HTTP ${res.status}: ${await res.text()}`);
  process.exit(1);
}

// The response body is the audio itself. Read all of it before writing, so an
// interrupted download never leaves a broken file.
await writeFile(output, Buffer.from(await res.arrayBuffer()));
console.log(`Saved ${output}`);
