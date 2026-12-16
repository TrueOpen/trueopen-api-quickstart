"""Stream a chat completion from the TrueOpen API with the OpenAI SDK.

    pip install -r requirements.txt
    python chat.py

Set TRUEOPEN_API_KEY first.
"""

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
