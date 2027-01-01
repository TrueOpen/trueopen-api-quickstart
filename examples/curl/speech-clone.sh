#!/usr/bin/env bash
# Voice cloning: speak a text in the voice of a short reference recording.
# Requires: curl, jq and base64. Set TRUEOPEN_API_KEY first.
# Usage: ./speech-clone.sh --consent reference.wav ref_text.txt [text] [output file]
#
# reference.wav: 5 to 20 seconds of one speaker, WAV (16 or 24-bit PCM) or FLAC,
# 16 to 48 kHz, mono or stereo, at most 2 MB. ref_text.txt: exactly what is said
# in it, at most 500 characters. Pass --consent only if the speaker has agreed to
# have their voice cloned.
set -euo pipefail

AUTH="Authorization: Bearer ${TRUEOPEN_API_KEY:?Set TRUEOPEN_API_KEY first}"
if [ "${1:-}" != "--consent" ] || [ $# -lt 3 ]; then
  sed -n '2,10s/^# \{0,1\}//p' "$0" >&2
  exit 1
fi
AUDIO="$2"
TEXT_FILE="$3"
TEXT="${4:-Welcome back. Your order is ready for pickup.}"
OUTPUT="${5:-speech-clone.mp3}"
PART=$(mktemp "$OUTPUT.part.XXXXXX")
trap 'rm -f "$PART"' EXIT

# The recording is too long for a command line, so it goes through pipes from
# start to end. The transcript is read from its file and stays out of the shell
# history.
base64 <"$AUDIO" | tr -d '\r\n' |
  jq -Rs --rawfile ref_text "$TEXT_FILE" --arg input "$TEXT" '{
    model: "qwen/qwen3-tts-1.7b-clone",
    input: $input,
    voice: "clone",
    ref_audio: .,
    ref_text: $ref_text,
    consent: true,
    response_format: "mp3"
  }' |
  curl -sS --fail-with-body https://llm.trueopen.ai/v1/audio/speech \
    -H "$AUTH" \
    -H "Content-Type: application/json" \
    --data-binary @- \
    --output "$PART" || {
  # An HTTP error response is JSON: print it and keep it out of the output file.
  [ -s "$PART" ] && cat "$PART" >&2 && echo >&2
  exit 1
}
mv "$PART" "$OUTPUT"
echo "Saved $OUTPUT"
