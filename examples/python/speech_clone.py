"""Voice cloning: speak a text in the voice of a short reference recording.

    pip install -r requirements.txt
    python speech_clone.py --consent reference.wav ref_text.txt [text] [output file]

reference.wav: 5 to 20 seconds of one speaker, WAV (16 or 24-bit PCM) or FLAC,
16 to 48 kHz, mono or stereo, at most 2 MB. ref_text.txt: exactly what is said
in it, at most 500 characters. Pass --consent only if the speaker has agreed to
have their voice cloned.

Set TRUEOPEN_API_KEY first.
"""

import base64
import os
import sys
from pathlib import Path

import httpx

BASE_URL = "https://llm.trueopen.ai/v1"
args = sys.argv[1:]
consent = "--consent" in args
args = [arg for arg in args if arg != "--consent"]
if not consent or len(args) < 2:
    sys.exit(__doc__)
text = args[2] if len(args) > 2 else "Welcome back. Your order is ready for pickup."
output = Path(args[3]) if len(args) > 3 else Path("speech-clone.mp3")
headers = {"Authorization": f"Bearer {os.environ['TRUEOPEN_API_KEY']}"}

response = httpx.post(
    f"{BASE_URL}/audio/speech",
    headers=headers,
    json={
        "model": "qwen/qwen3-tts-1.7b-clone",
        "input": text,
        "voice": "clone",
        "ref_audio": base64.b64encode(Path(args[0]).read_bytes()).decode("ascii"),
        "ref_text": Path(args[1]).read_text(encoding="utf-8"),
        # States that you have the speaker's permission to clone this voice.
        "consent": consent,
        "response_format": "mp3",
    },
    timeout=180,
)
if not response.is_success:
    sys.exit(f"HTTP {response.status_code}: {response.text}")

# The response body is the audio itself.
output.write_bytes(response.content)
print(f"Saved {output}")
