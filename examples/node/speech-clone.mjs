// Voice cloning: speak a text in the voice of a short reference recording.
//
//   node speech-clone.mjs --consent reference.wav ref_text.txt [text] [output file]
//
// reference.wav: 5 to 20 seconds of one speaker, WAV (16 or 24-bit PCM) or FLAC,
// 16 to 48 kHz, mono or stereo, at most 2 MB. ref_text.txt: exactly what is said
// in it, at most 500 characters. Pass --consent only if the speaker has agreed to
// have their voice cloned.
//
// Needs Node.js 18 or later (built-in fetch). Set TRUEOPEN_API_KEY first.
import { readFile, writeFile } from "node:fs/promises";

const BASE_URL = "https://llm.trueopen.ai/v1";
const consent = process.argv.includes("--consent");
const [audioFile, textFile, text = "Welcome back. Your order is ready for pickup.", output = "speech-clone.mp3"] =
  process.argv.slice(2).filter((arg) => arg !== "--consent");
if (!consent || !audioFile || !textFile) {
  console.error("Usage: node speech-clone.mjs --consent reference.wav ref_text.txt [text] [output file]");
  console.error("--consent states that you have the speaker's permission to clone this voice.");
  process.exit(1);
}

const res = await fetch(`${BASE_URL}/audio/speech`, {
  method: "POST",
  headers: {
    Authorization: `Bearer ${process.env.TRUEOPEN_API_KEY}`,
    "Content-Type": "application/json",
  },
  body: JSON.stringify({
    model: "qwen/qwen3-tts-1.7b-clone",
    input: text,
    voice: "clone",
    ref_audio: (await readFile(audioFile)).toString("base64"),
    ref_text: await readFile(textFile, "utf8"),
    // States that you have the speaker's permission to clone this voice.
    consent,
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
