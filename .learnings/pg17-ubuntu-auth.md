---
project: ironclaw
category: gotcha
date: 2026-03-22
source: session c563d798
---

PostgreSQL 17 installed via apt on Ubuntu 22.04 defaults to scram-sha-256 for host (TCP) connections in pg_hba.conf. For local-only dev, change to `trust` for 127.0.0.1/32 and ::1/128 lines, then `sudo systemctl reload postgresql`. Also, PG17 on Ubuntu has SSL on by default with snakeoil certs - IronClaw needs `?sslmode=disable` in DATABASE_URL for localhost connections.
