#!/bin/bash
# Office AI Box: set up a Mac (Apple silicon) as a private AI computer for a small office.
#
#   bash install/install.sh            # show every step, change nothing (the default)
#   bash install/install.sh --apply    # do it
#
# What it sets up: Ollama (the model server) with models sized to this Mac's memory, Open WebUI (the chat with staff
# logins), whisper.cpp + Private Minutes (meeting notes), and the care-plan checks. All of it listens only on this
# computer and the office network; nothing is exposed to the internet. Steps that need a person (FileVault, the
# backup drive, Tailscale sign-in, staff accounts) are printed as a checklist at the end.
set -euo pipefail

APPLY=0; [ "${1:-}" = "--apply" ] && APPLY=1
HERE="$(cd "$(dirname "$0")/.." && pwd)"
BOX_HOME="${BOX_HOME:-$HOME/OfficeAI}"
LOG="$BOX_HOME/install.log"

step() { printf '\n== %s\n' "$1"; }
run() {
  printf '   $ %s\n' "$*"
  if [ $APPLY -eq 1 ]; then mkdir -p "$BOX_HOME"; echo "$(date '+%F %T') $*" >> "$LOG"; eval "$@"; fi
}

step "Check this computer"
[ "$(uname -s)" = "Darwin" ] || { echo "This script is for macOS. For Windows or Linux PCs see docs (Ollama or Kindi tier)."; exit 1; }
[ "$(uname -m)" = "arm64" ] || { echo "Needs an Apple silicon Mac (M1 or later)."; exit 1; }
MEM_GB=$(( $(sysctl -n hw.memsize) / 1073741824 ))
CHIP=$(sysctl -n machdep.cpu.brand_string)
echo "   $CHIP, ${MEM_GB} GB memory, macOS $(sw_vers -productVersion)"
if   [ "$MEM_GB" -ge 48 ]; then MODEL="${MODEL:-qwen3:32b}";  SIZE="large (32B)"
elif [ "$MEM_GB" -ge 24 ]; then MODEL="${MODEL:-qwen3:14b}";  SIZE="medium (14B)"
elif [ "$MEM_GB" -ge 16 ]; then MODEL="${MODEL:-qwen3:8b}";   SIZE="standard (8B)"
else echo "   Under 16 GB: fine for one person, not for an office box. Stopping."; exit 1; fi
EMBED="${EMBED:-nomic-embed-text}"
echo "   Model: $MODEL, $SIZE. Override with MODEL=... after checking hwf-local-ai-bench results."
fdesetup status | grep -q "On" && echo "   FileVault: on" || echo "   FileVault: OFF (turn it on; see checklist)"

step "Install the tools (Homebrew)"
command -v brew >/dev/null || { echo "   Install Homebrew first: https://brew.sh"; exit 1; }
run brew install ollama whisper-cpp ffmpeg uv
run brew services start ollama

step "Download the AI models (stay on this Mac)"
run ollama pull "$MODEL"
run ollama pull "$EMBED"
run mkdir -p "$BOX_HOME/models"
run "[ -f '$BOX_HOME/models/ggml-large-v3-turbo-q5_0.bin' ] || curl -fL -o '$BOX_HOME/models/ggml-large-v3-turbo-q5_0.bin' https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-large-v3-turbo-q5_0.bin"

step "Open WebUI: the chat window with staff logins"
# Listens on the office network (port 8080) so staff can use it from their own computers; sign-up is off after the
# admin account is made, and web search / outside model providers stay off.
run mkdir -p "$BOX_HOME/open-webui"
run "sed -e 's#__BOX_HOME__#$BOX_HOME#g' -e 's#__UV__#$(command -v uv || echo /opt/homebrew/bin/uv)#g' '$HERE/install/com.hoagieworkforce.openwebui.plist' > '$HOME/Library/LaunchAgents/com.hoagieworkforce.openwebui.plist'"
run launchctl load -w "$HOME/Library/LaunchAgents/com.hoagieworkforce.openwebui.plist"

step "Private Minutes: meeting notes from a folder"
run "[ -d '$BOX_HOME/private-minutes' ] || git clone https://github.com/Hoaggie78/hwf-private-minutes '$BOX_HOME/private-minutes'"
run "printf '{\"llm_base\": \"http://127.0.0.1:11434/v1\", \"model\": \"%s\", \"whisper_model\": \"%s\"}\n' '$MODEL' '$BOX_HOME/models/ggml-large-v3-turbo-q5_0.bin' > '$BOX_HOME/private-minutes/config.local.json'"
run "sed -e 's#__BOX_HOME__#$BOX_HOME#g' '$HERE/install/com.hoagieworkforce.minutes.plist' > '$HOME/Library/LaunchAgents/com.hoagieworkforce.minutes.plist'"
run launchctl load -w "$HOME/Library/LaunchAgents/com.hoagieworkforce.minutes.plist"

step "Care plan: daily health check, monthly report"
run mkdir -p "$BOX_HOME/care"
run cp "$HERE"/care/*.sh "$HERE"/care/*.py "$BOX_HOME/care/"
run "sed -e 's#__BOX_HOME__#$BOX_HOME#g' '$HERE/install/com.hoagieworkforce.care.plist' > '$HOME/Library/LaunchAgents/com.hoagieworkforce.care.plist'"
run launchctl load -w "$HOME/Library/LaunchAgents/com.hoagieworkforce.care.plist"
run "echo 'MODEL=$MODEL' > '$BOX_HOME/care/box.env'"

step "Done by script. Now the checklist (a person does these)"
cat <<EOF
   [ ] FileVault on (System Settings > Privacy & Security > FileVault). Write the recovery key on paper for the owner.
   [ ] Firewall on (System Settings > Network > Firewall). Allow only Open WebUI (port 8080).
   [ ] Backup: plug in the owner's drive; System Settings > General > Time Machine > Add Backup Disk; encrypt it.
   [ ] UPS: plug the Mac into it; System Settings > Energy: start up automatically after a power failure.
   [ ] Tailscale (remote care): install from tailscale.com, sign in with the OWNER's account, share this Mac with
       Hoagie Work Force. The owner can switch it off any time.
   [ ] Open WebUI: open http://<this-mac>.local:8080, make the admin account (owner), then Admin > Settings:
       turn off new sign-ups, turn off web search and outside connections, add staff accounts.
   [ ] Handbook: Workspace > Knowledge > add the office handbook folder; test three questions with the owner.
   [ ] Meeting notes: put a test recording in $BOX_HOME/private-minutes/inbox; check the draft minutes appear.
   [ ] House rules: print "How we use AI here" (AI Starter Kit) and run the AI Team Rollout quiz with staff.
   [ ] Paperwork signed: scope, data-handling page, care-plan terms (paperwork/ folder).
EOF
[ $APPLY -eq 1 ] && echo "   Log: $LOG" || echo "   (Nothing was changed. Run with --apply to do it.)"
