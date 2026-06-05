# AF Learnings Index

This file indexes all verified learnings extracted from project transcripts.

========================================
CODE PROJECT (project-name)
========================================

# SUBSECTION

---

## L001: Example Learning Title

**Problem:** One-line description of what went wrong
**Cause:** One-line root cause
**Verified cause:** How you confirmed the cause
**Fix:** One-line solution
**Verified fix:** How you confirmed it works
**Detail:** [L001-example-slug.md](./L001-example-slug.md)

========================================
INFRASTRUCTURE / CONFIG
========================================

# IRONCLAW

---

## L020: IronClaw Refinery Migration Checksum Mismatch After Binary Upgrade

**Problem:** `ironclaw` fails on startup with "applied migration V6__routines is different than filesystem one"
**Cause:** Refinery 0.8.x changed its checksum algorithm between versions; DB has old-format checksums
**Verified cause:** MD5 identical across all sources, binary versions differ (0.21.0 vs 0.17.0), only difference is checksum computation
**Fix:** Reset DB for fresh installs (`dropdb/createdb`), or update checksums via temp DB for data-preserving upgrades
**Verified fix:** Pending -- root cause confirmed, fix awaiting user choice
**Detail:** [L020-ironclaw-refinery-checksum-mismatch.md](./L020-ironclaw-refinery-checksum-mismatch.md)

---

========================================
IDE / TOOLING (personal)
========================================

## L021: Statusline Fixes Playbook (Multi-Machine Deployment)

**Problem:** Five interconnected statusline issues: F-A_S-T!! showing on non-fast sessions, ACT/WAITING always WAITING, starship timeout warning, missing line 3, wrong model color
**Cause:** `[1m]` (1M context) conflated with fast mode; state logic structurally biased; starship default timeout too low; line 3 data sources empty
**Verified cause:** Code review of af-statusline.js lines 153, 233-243; starship docs confirm 500ms default; CC docs confirm output_style.name field
**Fix:** Three separate booleans (isFastMode/is1mContext/exceeds200k), time-based state machine, starship command_timeout=2000
**Verified fix:** `node af-statusline.js --preview` renders correctly, ANSI-stripped output confirmed no F-A_S-T!!, correct READY state
**Detail:** [L021-statusline-fixes-playbook.md](./L021-statusline-fixes-playbook.md)

---
