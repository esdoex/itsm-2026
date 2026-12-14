#!/usr/bin/env bash
# ai-generated: 90% - Copilot SDK in VS Code adapted the published Lab 7 Alternator replay helper.
set -euo pipefail
url=${1:-http://127.0.0.1:8000/}
while IFS= read -r line || [[ -n $line ]]; do
  [[ -z ${line//[[:space:]]/} ]] && continue
  target=$(jq -r .target <<<"$line")
  body=$(jq -c .body <<<"$line")
  curl -sS "$url" -H "X-Amz-Target: $target" -H 'Content-Type: application/x-amz-json-1.0' -d "$body"
  echo
done
