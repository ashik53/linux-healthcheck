# linux-healthcheck

A small Bash script that asks three boring but important questions about a Linux box:

1. Is the service actually running?
2. Is something listening on the port?
3. Is the disk about to fill up?

If everything looks fine, it prints green-ish good news and exits `0`. If anything is wrong, it tells you what failed and exits `1` — because **monitoring tools don't read your feelings, they read exit codes**.

I built this while working through a Linux/DevOps learning path. It's not fancy. It's the kind of script you'd wire into cron, a deploy pipeline, or a "is this server worth sending traffic to?" check. That simplicity is the point.

---

## Why this exists

At some point every junior DevOps engineer hits the same wall: you know `systemctl`, `ss`, and `df` separately, but nobody showed you how they fit together in one script that a **machine** can trust.

This is that script.

The printed `[PASS]` / `[FAIL]` lines are for you (or whoever is on call at 2am). The exit code is for Nagios, your CI job, a load balancer health probe, or whatever automation runs this on a schedule and decides whether to wake someone up.

Same idea as Kubernetes liveness probes or an AWS ALB hitting `/health` — just in plain Bash on a single server.

---

## What it checks

| Check | Command under the hood | What "fail" usually means |
|---|---|---|
| Service | `systemctl is-active` | Process crashed, failed to start, or was stopped |
| Port | `ss -tuln` + grep | Service is "active" but not actually bound to the port |
| Disk | `df /` | Root filesystem is above your threshold (default 90%) |

---

## Quick start

**Requirements:** Ubuntu (or similar), Bash, `systemctl`, `ss`, `df`, `awk`

```bash
git clone https://github.com/YOUR_USERNAME/linux-healthcheck.git
cd linux-healthcheck
chmod +x healthcheck.sh
./healthcheck.sh
```

Defaults: check `nginx` on port `80`, alert if disk is ≥ 90%.

### Check something else

```bash
./healthcheck.sh ssh 22 90          # SSH on port 22, 90% disk threshold
./healthcheck.sh nginx 80 85        # stricter disk limit
./healthcheck.sh myapp 8080 95      # your app on 8080
```

Arguments: `./healthcheck.sh [service] [port] [disk_threshold_percent]`

### Verify the exit code (the part that actually matters)

```bash
./healthcheck.sh ; echo "Exit: $?"
```

Don't forget `echo` — I learned that the hard way. `"Exit: $?"` alone tries to run a command called `Exit: 0`. Bash is literal like that.

---

## Example output

**Everything healthy:**

```
========================================
   System Health Check — 2026-06-18 08:04
========================================
[PASS]  Service 'ssh' is active
[PASS]  Port 22 is listening
[PASS]  Disk usage is 28% (threshold 90%)
========================================
RESULT: PASS (all checks passed)
```

```bash
echo $?   # 0
```

**Something broken:**

```
========================================
   System Health Check — 2026-06-18 08:10
========================================
[FAIL]  Service 'nginx' is NOT active
[FAIL]  Port 80 is NOT listening
[PASS]  Disk usage is 47% (threshold 90%)
========================================
RESULT: FAIL (2 check(s) failed)
```

```bash
echo $?   # 1
```

---

## How you'd use this in the real world

I'm not going to pretend this script alone runs Netflix. But the **pattern** is everywhere:

- **Cron / monitoring** — run every minute; exit `1` triggers PagerDuty
- **After a deploy** — smoke test before you tell the team "we're good"
- **Behind a load balancer** — unhealthy box stops getting traffic until checks pass again

Humans read the output. Machines read `$?`. Both need to agree.

---

## Script habits worth stealing

This script uses a few things interviewers actually ask about:

```bash
set -euo pipefail
```

| Flag | Plain English |
|---|---|
| `-e` | Bail out if something unexpected breaks |
| `-u` | Scream if you typo a variable name |
| `-o pipefail` | A pipeline fails if *any* step fails, not just the last one |

Also: functions, a `report()` helper, quoted variables, and `"${1:-nginx}"` so args have sensible defaults.

---

## Testing checklist

Run these before you put it on your resume:

```bash
# 1. Healthy → all PASS, exit 0
sudo systemctl start nginx
./healthcheck.sh ; echo "Exit: $?"

# 2. Service down → FAIL, exit 1
sudo systemctl stop nginx
./healthcheck.sh ; echo "Exit: $?"

# 3. A service you know exists (no nginx needed)
./healthcheck.sh ssh 22 90 ; echo "Exit: $?"

# 4. Fake service → should FAIL gracefully, not crash
./healthcheck.sh fakeservice 9999 90 ; echo "Exit: $?"
```

If case 4 blows up instead of printing `[FAIL]`, that's a bug — health checks should handle "thing not found" without drama.

---

## Limitations (on purpose)

This is a learning/portfolio script, not production battle armour:

- Checks localhost only — no remote hosts, no HTTP `/health` endpoint
- Disk check is root (`/`) only
- Port matching uses `grep` on `ss` output — good enough here, but real tools often use dedicated parsers
- No JSON output, no Slack webhook, no retry logic

Those are fine next steps if you want to extend it.

---

## License

MIT — use it, fork it, learn from it.

---

Built as part of a hands-on Linux/DevOps curriculum. If you're learning the same stuff: the printed output is for you, the exit code is for everything else. Get both right.
