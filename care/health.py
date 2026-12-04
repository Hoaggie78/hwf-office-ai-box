#!/usr/bin/env python3
"""Office AI Box daily health check. Read-only: it looks, it never changes anything.

Appends one line of JSON to $BOX_HOME/care/health.jsonl and prints anything that needs attention.
"""
import datetime as dt
import json
import os
import re
import shutil
import subprocess
import urllib.request
from pathlib import Path

BOX = Path(os.environ.get("BOX_HOME", Path.home() / "OfficeAI"))


def sh(*cmd, timeout=20):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=timeout).stdout.strip()
    except Exception:
        return ""


def http_ok(url):
    try:
        with urllib.request.urlopen(url, timeout=5) as r:
            return r.status == 200
    except Exception:
        return False


def backup_age_days():
    out = sh("tmutil", "latestbackup")
    m = re.search(r"(\d{4}-\d{2}-\d{2})-(\d{6})", out)
    if not m:
        return None
    when = dt.datetime.strptime(m.group(1) + m.group(2), "%Y-%m-%d%H%M%S")
    return round((dt.datetime.now() - when).total_seconds() / 86400, 1)


def minutes_status():
    p = BOX / "private-minutes" / "minutes-out" / "state.json"
    if not p.exists():
        return {"processed_total": 0, "errors": 0}
    s = json.loads(p.read_text())
    month = dt.date.today().strftime("%Y-%m")
    return {"processed_total": sum(1 for v in s.values() if "done" in v),
            "processed_this_month": sum(1 for v in s.values() if v.get("done", "").startswith(month)),
            "errors": sum(1 for v in s.values() if "error" in v),
            "consent_not_confirmed": sum(1 for v in s.values() if v.get("consent") not in (None, "confirmed"))}


def check():
    total, used, free = shutil.disk_usage("/")
    batt = sh("pmset", "-g", "batt")
    r = {
        "time": dt.datetime.now().isoformat(timespec="seconds"),
        "disk_free_pct": round(free / total * 100, 1),
        "uptime": sh("uptime"),
        "memory_free_pct": (lambda m: int(m.group(1)) if m else None)(re.search(r"free percentage: (\d+)%", sh("memory_pressure", "-Q"))),
        "filevault_on": "On" in sh("fdesetup", "status"),
        "backup_age_days": backup_age_days(),
        "on_ups_or_battery": "Battery Power" in batt or "UPS" in batt,
        "ollama_up": http_ok("http://127.0.0.1:11434/api/tags"),
        "openwebui_up": http_ok("http://127.0.0.1:8080/health"),
        "minutes": minutes_status(),
    }
    problems = []
    if r["disk_free_pct"] < 15: problems.append(f"Disk nearly full ({r['disk_free_pct']}% free)")
    if r["memory_free_pct"] is not None and r["memory_free_pct"] < 10: problems.append("Memory under pressure")
    if not r["filevault_on"]: problems.append("FileVault (disk encryption) is off")
    if r["backup_age_days"] is None: problems.append("No Time Machine backup found")
    elif r["backup_age_days"] > 2: problems.append(f"Last backup is {r['backup_age_days']} days old")
    if not r["ollama_up"]: problems.append("The AI model server (Ollama) isn't answering")
    if not r["openwebui_up"]: problems.append("The chat (Open WebUI) isn't answering")
    if r["minutes"].get("errors"): problems.append(f"{r['minutes']['errors']} meeting recording(s) failed to process")
    r["problems"] = problems
    return r


if __name__ == "__main__":
    r = check()
    (BOX / "care").mkdir(parents=True, exist_ok=True)
    with (BOX / "care" / "health.jsonl").open("a") as f:
        f.write(json.dumps(r) + "\n")
    print("OK: nothing needs attention." if not r["problems"] else "NEEDS ATTENTION:\n- " + "\n- ".join(r["problems"]))
