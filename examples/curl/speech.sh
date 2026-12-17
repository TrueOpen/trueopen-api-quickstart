#!/usr/bin/env bash
# Text-to-speech: turn text into speech and save it as an MP3 file.
# Requires: curl and jq. Set TRUEOPEN_API_KEY first.
# Usage: ./speech.sh [text] [output file]
set -euo pipefail

AUTH="Authorization: Bearer ${TRUEOPEN_API_KEY:?Set TRUEOPEN_API_KEY first}"
TEXT="${1:-Welcome back. Your order is ready for pickup.}"
OUTPUT="${2:-speech.mp3}"
PART=$(mktemp "$OUTPUT.part.XXXXXX")
trap 'rm -f "$PART"' EXIT

# jq builds the JSON body, so any text is escaped correctly. The body is
# sent on stdin so that non-ASCII text arrives intact on every platform.
BODY=$(jq -n --arg input "$TEXT" '{
  model: "qwen/qwen3-tts-1.7b",
  input: $input,
  voice: "alloy",
  response_format: "mp3"
}')

# The response body is the audio itself. An HTTP error response is JSON
# instead (curl exits with 22): print it and keep it out of the output file.
curl -sS --fail-with-body https://llm.trueopen.ai/v1/audio/speech \
  -H "$AUTH" \
  -H "Content-Type: application/json" \
  --data-binary @- \
  --output "$PART" <<<"$BODY" || {
  status=$?
  [ "$status" -eq 22 ] && [ -s "$PART" ] && cat "$PART" >&2 && echo >&2
  exit 1
}
mv "$PART" "$OUTPUT"
echo "Saved $OUTPUT"
