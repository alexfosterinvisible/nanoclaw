---
project: ironclaw
category: gotcha
date: 2026-03-22
source: session c563d798
---

When a PostgreSQL cluster has no matching role for your OS user, use single-user mode to bootstrap: stop the service, run `echo "CREATE ROLE dev3 WITH SUPERUSER LOGIN CREATEDB;" | postgres --single -D /path/to/data postgres`, then restart. This bypasses auth entirely. Useful when initdb was run by a different user or the cluster was pre-initialized by Homebrew/apt without matching roles.
