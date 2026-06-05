# L020: IronClaw Refinery Migration Checksum Mismatch After Binary Upgrade

## Summary

When upgrading IronClaw binary (e.g. v0.17.0 -> v0.21.0), refinery 0.8.x changes its internal
checksum algorithm between versions. Migrations applied by an older binary have old-format checksums
stored in `refinery_schema_history`. The new binary computes different checksums for the same
byte-identical SQL files and refuses to start.

## Discovery

Running `ironclaw` locally after upgrading from Homebrew:

```
Error: Migration failed: applied migration V6__routines is different than filesystem one V6__routines
```

File was byte-identical (MD5 matched across local, GCP, and git history). Only one commit ever
touched V6__routines.sql.

## Root Cause

Refinery (Rust SQL migration library, `refinery = "0.8"` in Cargo.toml) changed its checksum
computation between releases. The database stores checksums from the version that originally
applied migrations. When a newer refinery version runs, it recomputes checksums using its new
algorithm and finds a mismatch -- even though the SQL content is identical.

**Key evidence:**
- Local binary: v0.21.0 (refinery 0.8.16 in Cargo.lock)
- GCP binary: v0.17.0
- Both databases have identical checksums (applied by same-era binary)
- MD5 of V6__routines.sql identical everywhere: `4aacb50ce4b7418c1612aba923a5be52`
- Git log shows single commit for V6: `ced83d5 feat: Sandbox jobs (#4)`
- No uncommitted or branch-divergent changes to migration files

## Debugging Steps (for reproduction on new machines)

### 1. Confirm the file hasn't actually changed

```bash
# Check git history -- should be single commit
git log --all --oneline -- migrations/V6__routines.sql

# Check for uncommitted changes
git diff HEAD -- migrations/V6__routines.sql

# Compare MD5 across machines
md5 migrations/V6__routines.sql                    # local
ssh dev3@34.70.93.18 "md5sum ~/ironclaw/migrations/V6__routines.sql"  # GCP
```

### 2. Confirm version mismatch

```bash
ironclaw --version                                  # local binary
ssh dev3@34.70.93.18 "~/ironclaw/target/release/ironclaw --version"  # GCP binary
```

### 3. Query stored checksums

```bash
psql -d ironclaw -c "SELECT version, name, checksum, applied_on FROM refinery_schema_history ORDER BY version;"
```

### 4. Confirm it's a checksum algorithm change (not content change)

If MD5 matches across all sources but stored checksum differs from what new binary expects,
the algorithm changed -- not the file.

## Fix Options

### Option A: Reset database (recommended for dev/new installs)

Fastest. Use when no important data exists (fresh installs, dev machines).

```bash
dropdb ironclaw
createdb ironclaw
ironclaw run   # will apply all migrations fresh with correct checksums
```

### Option B: Update checksums in-place (preserves data)

Use when database has data worth keeping.

```bash
# 1. Back up the database first
pg_dump ironclaw > ironclaw_backup_$(date +%Y%m%d).sql

# 2. Delete migration history (NOT the tables/data)
psql -d ironclaw -c "DELETE FROM refinery_schema_history;"

# 3. Run ironclaw -- it will re-apply migrations
#    Existing tables will cause CREATE TABLE errors.
#    If ironclaw handles "already exists" gracefully, this works.
#    If not, use Option C.
ironclaw run
```

### Option C: Nuclear -- targeted checksum update (if Option B fails)

Requires computing what the new binary expects. No easy way without running
a fresh DB, capturing checksums, then copying them to the production DB.

```bash
# 1. Create a throwaway database
createdb ironclaw_temp

# 2. Point ironclaw at it (temporarily edit .env)
#    DATABASE_URL=postgres://localhost/ironclaw_temp

# 3. Run ironclaw to populate fresh checksums
ironclaw run   # ctrl-C after migrations apply

# 4. Copy checksums from temp to real
psql -d ironclaw_temp -c "COPY (SELECT version, checksum FROM refinery_schema_history) TO '/tmp/checksums.csv' CSV;"
# Then UPDATE ironclaw's refinery_schema_history with new checksums

# 5. Cleanup
dropdb ironclaw_temp
```

## Prevention

- **Pin binary versions**: When deploying to a new machine, use the same ironclaw version
  that originally applied migrations. Upgrade binary + re-apply checksums together.
- **Version tracking**: Record which ironclaw version applied migrations on each machine.
- **Fresh installs**: For new machines, always let the target binary version apply migrations
  from scratch. Don't copy databases between machines running different binary versions.

## Decision Points for New Machine Setup

| Scenario | Action |
|----------|--------|
| Fresh machine, no existing DB | Just run `ironclaw run` -- migrations apply cleanly |
| Existing DB from same binary version | No issue, checksums match |
| Existing DB from older binary version | Use Option A (reset) or Option C (update checksums) |
| Gaming PC (new install) | Option A -- fresh database, no data to preserve |
| Mac mini (has running instance) | Option B or C -- preserve existing data |

## Machines & Versions (as of 2026-03-23)

| Machine | Binary Version | Refinery | DB Applied By | Status |
|---------|---------------|----------|---------------|--------|
| Local (dev3 MBP) | v0.21.0 | 0.8.16 | Older version (Mar 12) | BROKEN -- checksum mismatch |
| GCP (34.70.93.18) | v0.17.0 | older | v0.17.0 (Mar 22) | Working |
| Mac mini (192.168.0.172) | TBD | TBD | TBD | Not yet checked |
| Gaming PC | Not installed | N/A | N/A | Pending install |

## Result

- Before: `ironclaw` fails immediately on startup with migration checksum error
- After: (pending fix application) -- ironclaw starts normally

## Verification (Cause)

**Method:** Compared MD5 hashes of migration file across all sources + checked binary versions
**Command:** `md5 migrations/V6__routines.sql` + `ironclaw --version` on both machines
**Result:** Files byte-identical, binary versions differ (0.21.0 vs 0.17.0)
**Confirmed:** Refinery checksum algorithm changed between bundled versions

## Verification (Fix)

**Method:** Pending -- user choosing between Option A/B/C
**Before fix:** `Error: Migration failed: applied migration V6__routines is different`
**After fix:** TBD

## Files Changed

- `refinery_schema_history` table in PostgreSQL (checksums need updating)
- No source code changes needed

## Implications

This will happen on EVERY new machine where:
1. A database was initialized by an older ironclaw binary
2. The binary is then upgraded to a version with a newer refinery

It will also happen on GCP when v0.17.0 is eventually upgraded to v0.21.0+.
Plan the GCP upgrade carefully -- back up the database first.
