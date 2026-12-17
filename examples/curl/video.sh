#!/usr/bin/env bash
# Image-to-video: create a job, wait until it finishes, then download the clip.
# Requires: curl and jq. Set TRUEOPEN_API_KEY first.
# Usage: ./video.sh [start frame (PNG)] [output file]
set -euo pipefail

BASE_URL="https://llm.trueopen.ai/v1"
AUTH="Authorization: Bearer ${TRUEOPEN_API_KEY:?Set TRUEOPEN_API_KEY first}"
IMAGE="${1:-$(dirname "$0")/../start_frame.png}"
OUTPUT="${2:-video.mp4}"

# 1. Create the job. For a JPEG or WebP start frame, change the type below.
JOB=$(curl -sS --fail-with-body "$BASE_URL/videos" \
  -H "$AUTH" \
  -F "model=wan-ai/wan2.2-i2v-a14b" \
  -F "prompt=Slow aerial pan over a misty mountain ridge at dawn" \
  -F "image=@${IMAGE};type=image/png" \
  -F "duration_seconds=5") || { echo "$JOB" >&2; exit 1; }
JOB_ID=$(jq -er '.id' <<<"$JOB")
echo "Created job $JOB_ID"

# 2. Poll until the job reaches a final state.
while true; do
  JOB=$(curl -sS --fail-with-body "$BASE_URL/videos/$JOB_ID" -H "$AUTH") || { echo "$JOB" >&2; exit 1; }
  STATUS=$(jq -er '.status' <<<"$JOB")
  case "$STATUS" in
    completed) break ;;
    failed|cancelled|expired) echo "Job $JOB_ID ended with status $STATUS: $JOB" >&2; exit 1 ;;
  esac
  echo "Status: $STATUS"
  sleep 3
done

# 3. Download once. The server deletes the clip as soon as it is downloaded.
# An HTTP error response is JSON (curl exits with 22): print it and keep it
# out of the output file.
PART=$(mktemp "$OUTPUT.part.XXXXXX")
trap 'rm -f "$PART"' EXIT
curl -sS --fail-with-body "$BASE_URL/videos/$JOB_ID/content" -H "$AUTH" --output "$PART" || {
  status=$?
  [ "$status" -eq 22 ] && [ -s "$PART" ] && cat "$PART" >&2 && echo >&2
  exit 1
}
# The clip is gone from the server now, so keep the file even if the rename fails.
trap - EXIT
mv "$PART" "$OUTPUT" || { echo "The video was saved as $PART" >&2; exit 1; }
echo "Saved $OUTPUT"
