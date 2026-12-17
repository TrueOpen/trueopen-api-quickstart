#!/usr/bin/env bash
# Text-to-image: generate one image and save it as a PNG file.
# Requires: curl, jq and base64. Set TRUEOPEN_API_KEY first.
# Usage: ./image.sh [prompt] [output file]
set -euo pipefail

AUTH="Authorization: Bearer ${TRUEOPEN_API_KEY:?Set TRUEOPEN_API_KEY first}"
PROMPT="${1:-A quiet alpine lake at sunrise, detailed digital illustration}"
OUTPUT="${2:-image.png}"
PART=$(mktemp "$OUTPUT.part.XXXXXX")
trap 'rm -f "$PART"' EXIT

# jq builds the JSON body, so any prompt text is escaped correctly. The body
# is sent on stdin so that non-ASCII text arrives intact on every platform.
BODY=$(jq -n --arg prompt "$PROMPT" '{
  model: "onomaai/illustrious-xl-2.0",
  prompt: $prompt,
  size: "1024x1024"
}')

RESPONSE=$(curl -sS --fail-with-body https://llm.trueopen.ai/v1/images/generations \
  -H "$AUTH" \
  -H "Content-Type: application/json" \
  --data-binary @- <<<"$BODY") || {
  status=$?
  # curl exits with 22 on an HTTP error; then the response is the JSON error.
  [ "$status" -eq 22 ] && printf '%s\n' "$RESPONSE" >&2
  exit 1
}

# The image comes back only as base64 in data[0].b64_json (never as a URL).
# Decode it next to the output file first, so a failure never leaves a broken image.
jq -ej '.data[0].b64_json' <<<"$RESPONSE" | base64 --decode > "$PART"
mv "$PART" "$OUTPUT"
echo "Saved $OUTPUT"
