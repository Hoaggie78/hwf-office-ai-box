#!/bin/bash
# Monthly backup restore test: restore one known file from the latest Time Machine backup to a temporary folder and
# compare it with the original. Needs Full Disk Access for the terminal/launchd job; if it can't run, it says so.
set -u
BOX_HOME="${BOX_HOME:-$HOME/OfficeAI}"; CARE="$BOX_HOME/care"; LOG="$CARE/restore.log"
stamp() { date '+%Y-%m-%d %H:%M'; }
latest="$(tmutil latestbackup 2>/dev/null)"
if [ -z "$latest" ]; then echo "$(stamp) restore test: could not run (no backup found or no permission)" >> "$LOG"; exit 0; fi
src="$CARE/box.env"
inbackup="$(find "$latest" -path "*${src#/}" -maxdepth 8 2>/dev/null | head -1)"
tmp="$(mktemp -d)"
if [ -n "$inbackup" ] && tmutil restore "$inbackup" "$tmp/box.env" >/dev/null 2>&1 && cmp -s "$src" "$tmp/box.env"; then
  echo "$(stamp) restore test: passed (restored a file from $(basename "$latest") and it matched)" >> "$LOG"
else
  echo "$(stamp) restore test: FAILED or not possible; Hoagie Work Force to check by hand" >> "$LOG"
fi
rm -rf "$tmp"
