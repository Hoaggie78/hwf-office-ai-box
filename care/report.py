#!/usr/bin/env python3
"""Office AI Box monthly report: last month's health checks and meeting notes, written up in plain English by the
box's own model (nothing leaves the computer). Saved to the owner's Desktop and to $BOX_HOME/care/reports/.

    python3 report.py            # last month
    python3 report.py 2026-11    # a given month
"""
import datetime as dt
import json
import os
import sys
import urllib.request
from pathlib import Path

BOX = Path(os.environ.get("BOX_HOME", Path.home() / "OfficeAI"))


def month_arg():
    if len(sys.argv) > 1:
        return sys.argv[1]
    first = dt.date.today().replace(day=1)
    return (first - dt.timedelta(days=1)).strftime("%Y-%m")


def facts(month):
    rows = []
    p = BOX / "care" / "health.jsonl"
    if p.exists():
        rows = [json.loads(l) for l in p.read_text().splitlines() if l.strip() and l.startswith('{"time": "' + month)]
    problems = {}
    for r in rows:
        for x in r.get("problems", []):
            problems[x.split("(")[0].strip()] = problems.get(x.split("(")[0].strip(), 0) + 1
    last = rows[-1] if rows else {}
    updates = []
    u = BOX / "care" / "updates.log"
    if u.exists():
        updates = [l for l in u.read_text().splitlines() if l.startswith(month)]
    restore = [l for l in (BOX / "care" / "restore.log").read_text().splitlines() if l.startswith(month)] \
        if (BOX / "care" / "restore.log").exists() else []
    minutes = {}
    s = BOX / "private-minutes" / "minutes-out" / "state.json"
    if s.exists():
        st = json.loads(s.read_text())
        done = [v for v in st.values() if v.get("done", "").startswith(month)]
        minutes = {"meetings": len(done), "hours_of_audio": round(sum(v.get("audio_min", 0) for v in done) / 60, 1),
                   "consent_not_confirmed": sum(1 for v in done if v.get("consent") != "confirmed")}
    return {"month": month, "days_checked": len(rows), "problem_days": problems,
            "disk_free_pct_now": last.get("disk_free_pct"), "backup_age_days_now": last.get("backup_age_days"),
            "updates": updates, "restore_tests": restore, "meeting_notes": minutes}


def write(f):
    model = os.environ.get("MODEL") or (BOX / "care" / "box.env").read_text().split("=", 1)[1].strip() \
        if (BOX / "care" / "box.env").exists() else "qwen3:8b"
    prompt = ("Write a one-page monthly report for the owner of a small office about their private AI computer. Plain "
              "English, no jargon, short sections: What it did, Health, Updates and backups, Anything you need to do. "
              "Use only these facts; if a fact is missing, say it wasn't recorded.\n\nFACTS:\n" + json.dumps(f, indent=1))
    body = json.dumps({"model": model, "temperature": 0.2, "max_tokens": 1200,
                       "messages": [{"role": "user", "content": prompt}]}).encode()
    try:
        req = urllib.request.Request("http://127.0.0.1:11434/v1/chat/completions", data=body,
                                     headers={"Content-Type": "application/json"})
        with urllib.request.urlopen(req, timeout=600) as r:
            return json.loads(r.read())["choices"][0]["message"]["content"].split("</think>")[-1].strip()
    except Exception as e:
        return f"(The AI model wasn't available to write this up: {e}.)\n\n```\n{json.dumps(f, indent=1)}\n```"


if __name__ == "__main__":
    m = month_arg()
    f = facts(m)
    text = f"# Office AI report: {m}\n\n" + write(f) + "\n\n---\n*Written on this computer by its own AI model from the care-plan logs. Questions: Hoagie Work Force, (707) 502-2302.*\n"
    out = BOX / "care" / "reports"; out.mkdir(parents=True, exist_ok=True)
    (out / f"{m}.md").write_text(text)
    desk = Path.home() / "Desktop"
    if desk.exists():
        (desk / f"Office AI report {m}.md").write_text(text)
    print(f"report written: {out / (m + '.md')}")
