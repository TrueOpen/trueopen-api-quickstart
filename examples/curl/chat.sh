#!/usr/bin/env bash
# Send one chat message and print the JSON response.
# Requires: curl. Set TRUEOPEN_API_KEY first.
set -euo pipefail

curl -sS https://llm.trueopen.ai/v1/chat/completions \
  -H "Authorization: Bearer ${TRUEOPEN_API_KEY:?Set TRUEOPEN_API_KEY first}" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "huihui-ai/huihui-qwen3.8-27b-abliterated",
    "messages": [{"role": "user", "content": "Say hello in one sentence."}]
  }'
echo
