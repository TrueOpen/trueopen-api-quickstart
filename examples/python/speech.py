"""Text-to-speech: turn text into speech and save it as an MP3 file.

    pip install -r requirements.txt
    python speech.py [text] [output file]

Set TRUEOPEN_API_KEY first.
"""

import os
import sys
from pathlib import Path

import httpx

BASE_URL = "https://llm.trueopen.ai/v1"
text = sys.argv[1] if len(sys.argv) > 1 else "Welcome back. Your order is ready for pickup."
output = Path(sys.argv[2]) if len(sys.argv) > 2 else Path("speech.mp3")
headers = {"Authorization": f"Bearer {os.environ['TRUEOPEN_API_KEY']}"}

response = httpx.post(
    f"{BASE_URL}/audio/speech",
    headers=headers,
    json={
        "model": "qwen/qwen3-tts-1.7b",
        "input": text,
        "voice": "alloy",
        "response_format": "mp3",
    },
    timeout=180,
)
if not response.is_success:
    sys.exit(f"HTTP {response.status_code}: {response.text}")

# The response body is the audio itself.
output.write_bytes(response.content)
print(f"Saved {output}")
