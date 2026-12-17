// Text-to-image: generate one image and save it as a PNG file.
//
//   node image.mjs [prompt] [output file]
//
// Needs Node.js 18 or later (built-in fetch). Set TRUEOPEN_API_KEY first.
import { writeFile } from "node:fs/promises";

const BASE_URL = "https://llm.trueopen.ai/v1";
const prompt = process.argv[2] ?? "A quiet alpine lake at sunrise, detailed digital illustration";
const output = process.argv[3] ?? "image.png";

const res = await fetch(`${BASE_URL}/images/generations`, {
  method: "POST",
  headers: {
    Authorization: `Bearer ${process.env.TRUEOPEN_API_KEY}`,
    "Content-Type": "application/json",
  },
  body: JSON.stringify({
    model: "onomaai/illustrious-xl-2.0",
    prompt,
    size: "1024x1024",
  }),
  signal: AbortSignal.timeout(180_000),
});
if (!res.ok) {
  console.error(`HTTP ${res.status}: ${await res.text()}`);
  process.exit(1);
}

// The image comes back only as base64 in data[0].b64_json (never as a URL).
const { data } = await res.json();
// atob throws on malformed base64, so a bad response never becomes an empty file.
await writeFile(output, Buffer.from(atob(data[0].b64_json), "latin1"));
console.log(`Saved ${output}`);
