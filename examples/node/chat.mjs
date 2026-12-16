// Stream a chat completion from the TrueOpen API with the OpenAI SDK.
//
//   npm install
//   node chat.mjs
//
// Set TRUEOPEN_API_KEY first.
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
process.stdout.write("\n");
