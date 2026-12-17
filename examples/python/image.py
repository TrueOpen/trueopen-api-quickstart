"""Text-to-image: generate one image and save it as a PNG file.

    pip install -r requirements.txt
    python image.py [prompt] [output file]

Set TRUEOPEN_API_KEY first.
"""

import base64
import os
import sys
from pathlib import Path

import httpx

BASE_URL = "https://llm.trueopen.ai/v1"
prompt = sys.argv[1] if len(sys.argv) > 1 else "A quiet alpine lake at sunrise, detailed digital illustration"
output = Path(sys.argv[2]) if len(sys.argv) > 2 else Path("image.png")
headers = {"Authorization": f"Bearer {os.environ['TRUEOPEN_API_KEY']}"}

response = httpx.post(
    f"{BASE_URL}/images/generations",
    headers=headers,
    json={
        "model": "onomaai/illustrious-xl-2.0",
        "prompt": prompt,
        "size": "1024x1024",
    },
    timeout=180,
)
if not response.is_success:
    sys.exit(f"HTTP {response.status_code}: {response.text}")

# The image comes back only as base64 in data[0].b64_json (never as a URL).
output.write_bytes(base64.b64decode(response.json()["data"][0]["b64_json"], validate=True))
print(f"Saved {output}")
