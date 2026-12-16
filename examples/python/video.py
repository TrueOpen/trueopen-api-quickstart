"""Image-to-video: create a job, wait until it finishes, then download the clip.

    pip install -r requirements.txt
    python video.py [start frame] [output file]

Set TRUEOPEN_API_KEY first.
"""

import mimetypes
import os
import sys
import time
from pathlib import Path

import httpx

BASE_URL = "https://llm.trueopen.ai/v1"
image = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).parent.parent / "start_frame.png"
output = Path(sys.argv[2]) if len(sys.argv) > 2 else Path("video.mp4")
headers = {"Authorization": f"Bearer {os.environ['TRUEOPEN_API_KEY']}"}


def check(response: httpx.Response) -> httpx.Response:
    if response.is_error:
        sys.exit(f"HTTP {response.status_code}: {response.text}")
    return response


with httpx.Client(headers=headers, timeout=180) as client:
    # 1. Create the job.
    with image.open("rb") as f:
        job = check(
            client.post(
                f"{BASE_URL}/videos",
                data={
                    "model": "wan-ai/wan2.2-i2v-a14b",
                    "prompt": "Slow aerial pan over a misty mountain ridge at dawn",
                    "duration_seconds": "5",
                },
                files={"image": (image.name, f, mimetypes.guess_type(image.name)[0] or "image/png")},
            )
        ).json()
    job_id = job["id"]
    print(f"Created job {job_id}")

    # 2. Poll until the job reaches a final state.
    while True:
        job = check(client.get(f"{BASE_URL}/videos/{job_id}")).json()
        if job["status"] == "completed":
            break
        if job["status"] in ("failed", "cancelled", "expired"):
            sys.exit(f"Job {job_id} ended with status {job['status']}: {job}")
        print(f"Status: {job['status']}")
        time.sleep(3)

    # 3. Download once. The server deletes the clip as soon as it is downloaded.
    with client.stream("GET", f"{BASE_URL}/videos/{job_id}/content") as content:
        if content.is_error:
            content.read()
            check(content)
        with output.open("wb") as out:
            for chunk in content.iter_bytes():
                out.write(chunk)
    print(f"Saved {output}")
