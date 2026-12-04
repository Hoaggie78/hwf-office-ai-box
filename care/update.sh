#!/bin/bash
# Weekly safe update: record versions, update the tools and the model, then a smoke test. If the smoke test fails,
# the log says so and the daily health check flags it for Hoagie Work Force; nothing else is changed.
set -u
BOX_HOME="${BOX_HOME:-$HOME/OfficeAI}"; CARE="$BOX_HOME/care"; LOG="$CARE/updates.log"
MODEL="$(sed -n 's/^MODEL=//p' "$CARE/box.env" 2>/dev/null)"; MODEL="${MODEL:-qwen3:8b}"
stamp() { date '+%Y-%m-%d %H:%M'; }
before="$(brew list --versions ollama whisper-cpp ffmpeg 2>/dev/null | tr '\n' ' ')"
brew update >/dev/null 2>&1; brew upgrade ollama whisper-cpp ffmpeg >/dev/null 2>&1
brew services restart ollama >/dev/null 2>&1; sleep 10
ollama pull "$MODEL" >/dev/null 2>&1
after="$(brew list --versions ollama whisper-cpp ffmpeg 2>/dev/null | tr '\n' ' ')"
# Smoke test: the model must sort an obvious emergency as P1.
answer="$(curl -s -m 300 http://127.0.0.1:11434/v1/chat/completions -H 'Content-Type: application/json' \
  -d "{\"model\":\"$MODEL\",\"temperature\":0,\"max_tokens\":200,\"messages\":[{\"role\":\"user\",\"content\":\"Priority P1 (today) to P4 (junk)? Email: The walk-in cooler is at 52F and food is spoiling. Answer only P1, P2, P3 or P4.\"}]}" \
  | python3 -c 'import json,sys;print(json.load(sys.stdin)["choices"][0]["message"]["content"].split("</think>")[-1].strip()[:20])' 2>/dev/null)"
webui="$(curl -s -o /dev/null -w '%{http_code}' -m 10 http://127.0.0.1:8080/health)"
if echo "$answer" | grep -q "P1" && [ "$webui" = "200" ]; then result="smoke test passed"; else result="SMOKE TEST FAILED (model said: '$answer', chat: $webui)"; fi
echo "$(stamp) update: $before-> $after; model $MODEL; $result" >> "$LOG"
echo "$result"
