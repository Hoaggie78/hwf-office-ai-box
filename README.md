# Office AI Box

**A private AI computer for a small office: a chat with staff logins, answers from your own handbook, and meeting
notes, all running on a small Mac in your building. Nothing goes online.**

This repo is how Hoagie Work Force sets one up and looks after it: the install script, the care-plan scripts and the
paperwork. It's free and open (MIT) so you can see exactly what runs, or do it yourself.

*Made by [Hoagie Work Force](https://hoagieworkforce.com), hands-on AI help for small businesses in Humboldt County,
California.*

---

## Contents

1. [The problem this fixes](#1-the-problem-this-fixes)
2. [What it does (and doesn't do)](#2-what-it-does-and-doesnt-do)
3. [What you need](#3-what-you-need)
4. [Set it up, step by step](#4-set-it-up-step-by-step)
5. [The care plan](#5-the-care-plan)
6. [If something goes wrong](#6-if-something-goes-wrong)
7. [Questions people ask](#7-questions-people-ask)
8. [Safety and privacy](#8-safety-and-privacy)
9. [Want it done for you?](#9-want-it-done-for-you)
10. [For builders](#10-for-builders)

---

## 1. The problem this fixes

Offices that hold sensitive information (client files, employee records, donor lists, contracts) want AI's help but
can't send that information to online AI tools. Worry about private data is one of the main reasons small businesses
hold back from AI ([ICIC](https://icic.org/ai-in-business-report)). Setting up private AI yourself is a project most
offices don't have time for.

---

## 2. What it does (and doesn't do)

**It does:**
- **Chat** like ChatGPT, in a browser on any office computer, with a login per person ([Open WebUI](https://openwebui.com)).
- **Answer from your own documents**: your handbook, policies, procedures, price lists.
- **Meeting notes:** drop a recording in a folder and draft minutes appear
  ([Private Minutes](https://github.com/Hoaggie78/hwf-private-minutes)), with a consent check.
- **Look after itself:** a daily health check, weekly updates with a test, a monthly backup test and a plain-English
  monthly report.

**It doesn't:**
- Send anything online. The AI model ([Ollama](https://ollama.com)) runs on the Mac itself.
- Match the newest online AI models on long, open-ended work. It's very good at everyday office jobs; you'll see
  a demo on your own task first.
- Handle patient health information. That needs HIPAA systems we don't take on.

---

## 3. What you need

| Item | Notes |
|---|---|
| A Mac mini with an Apple M-series chip, **24–32 GB** memory | 16 GB works for a few people and smaller models. Check [Local AI Bench](https://github.com/Hoaggie78/hwf-local-ai-bench) results first. |
| A UPS (battery backup) | Rides through short outages and shuts down cleanly in power shutoffs. |
| An external drive for backups | Encrypted Time Machine; the owner can take it home. |
| Your office network | Staff reach the chat at `http://<mac-name>.local:8080`. |

Windows or Linux PCs you already own can run local AI too (Ollama, or [Kindi](https://github.com/ahtx/kindi) for older
NVIDIA cards and plain processors). This repo's script covers the Mac setup.

---

## 4. Set it up, step by step

1. Set up the Mac with an **admin account for the owner** and install [Homebrew](https://brew.sh).
2. Download this repo (green **Code** button → **Download ZIP**) and open Terminal in its folder.
3. **See what it will do:** `bash install/install.sh`. This changes nothing; it prints every step.
4. **Do it:** `bash install/install.sh --apply`. It installs the tools, downloads a model sized to the Mac's
   memory, and starts the chat, meeting notes and care checks.
5. **Finish the printed checklist** (a person has to do these):
   - turn on FileVault
   - turn on the firewall
   - set up the encrypted Time Machine drive
   - connect the UPS
   - sign in to Tailscale with the owner's account
   - create the admin and staff accounts in Open WebUI and turn off sign-ups
   - add the handbook
   - test meeting notes
   - print the house rules
6. Sign the paperwork in [`paperwork/`](paperwork/): scope, data handling, care plan.

---

## 5. The care plan

| When | What runs | File |
|---|---|---|
| Every morning | Health check: disk, memory, encryption, backup age, AI services, meeting-notes errors | `care/health.py` |
| Sundays | Update the tools and the model, then a smoke test (the AI must sort an obvious emergency email correctly) | `care/update.sh` |
| The 1st | Restore one file from the backup and compare it; write the monthly report with the box's own model | `care/restore_test.sh`, `care/report.py` |

Results are in `~/OfficeAI/care/` (`health.jsonl`, `updates.log`, `restore.log`, `reports/`), and the report is
copied to the owner's Desktop.

---

## 6. If something goes wrong

| What you see | What to do |
|---|---|
| The chat page doesn't load | Check the Mac is on. Open Terminal: `launchctl list | grep hoagieworkforce`. |
| Answers are slow | Too many people at once, or the model is too big for the memory. Use a smaller model (`MODEL=qwen3:8b`). |
| No minutes appeared | Look at `~/OfficeAI/private-minutes/watch.log`. |
| The report says "SMOKE TEST FAILED" | An update broke something. Call Hoagie Work Force. |
| The report says backups are old | Plug the backup drive back in. |

Still stuck? Email **contact@hoagieworkforce.com** or call or text **(707) 502-2302**.

---

## 7. Questions people ask

**Does it cost anything?** The software is free. You buy the Mac, UPS and drive. Setup and the care plan are paid
services if you want us to do them.

**Is it as smart as ChatGPT?** For office jobs like answering from your handbook, drafting replies and meeting notes,
it's good. For long, open-ended work the big online models are stronger. We demo on your own task before you buy.

**Can you see our documents?** No. Remote care checks health only (see `paperwork/DATA-HANDLING.md`), and you can
switch our access off any time.

---

## 8. Safety and privacy

- The AI model and all your documents stay on the Mac. The chat is reachable only on your office network.
- Disk encryption (FileVault) and an encrypted backup drive are part of the checklist.
- Open WebUI is set up with outside connections, web search and telemetry turned off, and new sign-ups need approval.
- Meeting recordings are deleted after 30 days; California requires everyone's consent to record, and the minutes
  tool checks for the announcement.
- Open WebUI's licence limits removing its branding for deployments over 50 users; this setup doesn't change its
  branding.

---

## 9. Want it done for you?

Hoagie Work Force sets it up in one visit, trains your staff, and looks after it monthly.

**[Book a free session](https://hoagieworkforce.com/#contact)** · call or text **(707) 502-2302** · **contact@hoagieworkforce.com**

---

## 10. For builders

| Path | What it is |
|---|---|
| `install/install.sh` | The installer: dry run by default, `--apply` to make changes; picks the model from memory size |
| `install/*.plist` | launchd services: Open WebUI, Private Minutes watcher, daily care job |
| `care/` | Health check, weekly update + smoke test, restore test, monthly report |
| `paperwork/` | Scope, data-handling page and care-plan templates |

## License

[MIT](LICENSE): free for anyone to use, change and share, including in a business.
