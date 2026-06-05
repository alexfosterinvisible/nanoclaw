#!/usr/bin/env bash
# ---------------------------------------------------------------
# IronClaw GCP Deployment Smoke Tests
#
# Purpose: Validate that the IronClaw deployment on GCP
#          (34.70.93.18) has not regressed. Runs from the local
#          machine via SSH. Each test prints a clear pass/fail
#          message describing what is broken if the check fails.
#
# Usage:   ./tests/test_ironclaw_gcp.sh
# Requires: SSH access to dev3@34.70.93.18 with key auth
# ---------------------------------------------------------------
set -uo pipefail

GCP_HOST="dev3@34.70.93.18"
PASS=0
FAIL=0

run_test() {
    local description="$1"
    local cmd="$2"

    if eval "$cmd" > /dev/null 2>&1; then
        echo "[PASS] $description"
        PASS=$((PASS + 1))
    else
        echo "[FAIL] $description"
        FAIL=$((FAIL + 1))
    fi
}

echo "============================================"
echo "IronClaw GCP Smoke Tests"
echo "Host: $GCP_HOST"
echo "Date: $(date -u '+%Y-%m-%dT%H:%M:%SZ')"
echo "============================================"
echo ""

# 1. PG17 running on GCP
run_test \
    "if pg_isready fails then PG17 is down on GCP" \
    "ssh $GCP_HOST 'pg_isready'"

# 2. pgvector extension available
run_test \
    "if vector extension not found then pgvector not installed" \
    "ssh $GCP_HOST \"psql -d ironclaw -t -c \\\"SELECT extname FROM pg_extension WHERE extname='vector'\\\"\" | grep -q vector"

# 3. IronClaw binary exists
run_test \
    "if ironclaw binary missing or not executable then build is broken" \
    "ssh $GCP_HOST 'test -x ~/ironclaw/target/release/ironclaw'"

# 4. IronClaw version check
run_test \
    "if version command fails then binary is corrupted" \
    "ssh $GCP_HOST '~/ironclaw/target/release/ironclaw --version'"

# 5. IronClaw DB connection via doctor
run_test \
    "if doctor shows DB not connected then DATABASE_URL or PG config is broken" \
    "ssh $GCP_HOST '~/ironclaw/target/release/ironclaw doctor --no-onboard 2>&1 | grep -q \"Database backend.*connected\"'"

# 6. PG auth is trust for localhost
run_test \
    "if localhost connection fails then pg_hba.conf trust auth was reverted" \
    "ssh $GCP_HOST 'psql \"postgres://dev3@localhost/ironclaw?sslmode=disable\" -c \"SELECT 1\"'"

# 7. Rust toolchain present
run_test \
    "if rustc not found then Rust toolchain missing for rebuilds" \
    "ssh $GCP_HOST 'source ~/.cargo/env && rustc --version'"

echo ""
echo "============================================"
echo "Results: $PASS passed, $FAIL failed ($(( PASS + FAIL )) total)"
echo "============================================"

if [ "$FAIL" -gt 0 ]; then
    exit 1
fi
