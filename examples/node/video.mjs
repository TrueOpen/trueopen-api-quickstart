// Image-to-video: create a job, wait until it finishes, then download the clip.
//
//   node video.mjs [start frame (PNG)] [output file]
//
// Needs Node.js 18 or later (built-in fetch). Set TRUEOPEN_API_KEY first.
import { createWriteStream } from "node:fs";
import { readFile } from "node:fs/promises";
import { basename } from "node:path";
import { Readable } from "node:stream";
import { pipeline } from "node:stream/promises";
import { fileURLToPath } from "node:url";

const BASE_URL = "https://llm.trueopen.ai/v1";
const image = process.argv[2] ?? fileURLToPath(new URL("../start_frame.png", import.meta.url));
const output = process.argv[3] ?? "video.mp4";
const headers = { Authorization: `Bearer ${process.env.TRUEOPEN_API_KEY}` };

async function check(res) {
  if (!res.ok) throw new Error(`HTTP ${res.status}: ${await res.text()}`);
  return res;
}

// 1. Create the job.
const form = new FormData();
form.append("model", "wan-ai/wan2.2-i2v-a14b");
form.append("prompt", "Slow aerial pan over a misty mountain ridge at dawn");
form.append("duration_seconds", "5");
form.append("image", new Blob([await readFile(image)], { type: "image/png" }), basename(image));

let job = await (await check(await fetch(`${BASE_URL}/videos`, { method: "POST", headers, body: form }))).json();
const jobId = job.id;
console.log(`Created job ${jobId}`);

// 2. Poll until the job reaches a final state.
while (true) {
  job = await (await check(await fetch(`${BASE_URL}/videos/${encodeURIComponent(jobId)}`, { headers }))).json();
  if (job.status === "completed") break;
  if (["failed", "cancelled", "expired"].includes(job.status)) {
    throw new Error(`Job ${jobId} ended with status ${job.status}: ${JSON.stringify(job)}`);
  }
  console.log(`Status: ${job.status}`);
  await new Promise((resolve) => setTimeout(resolve, 3000));
}

// 3. Download once. The server deletes the clip as soon as it is downloaded.
const content = await check(await fetch(`${BASE_URL}/videos/${encodeURIComponent(jobId)}/content`, { headers }));
await pipeline(Readable.fromWeb(content.body), createWriteStream(output));
console.log(`Saved ${output}`);
