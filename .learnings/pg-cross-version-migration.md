---
project: ironclaw
category: convention
date: 2026-03-22
source: session c563d798
---

To migrate PostgreSQL data across major versions (e.g., 14 to 17): `pg_dump -Fc dbname > backup.dump` (custom format, compressed), create new DB on target version, `pg_restore -d dbname backup.dump`. Custom format (-Fc) handles schema differences between versions automatically and supports parallel restore.
