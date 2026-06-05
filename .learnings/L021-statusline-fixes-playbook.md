# L021: Statusline Fixes Playbook (Multi-Machine Deployment)

## Summary

Comprehensive guide for auditing and fixing `af-statusline.js` on a new machine. Covers the five issues found during the 2026-03-23 session on the dev3 Mac mini, with root causes, decisions made, and gotchas.

## Pre-Flight Checklist

Before starting on a new machine, verify these exist:
- `~/.claude/hooks/af-statusline.js` (the statusline script)
- `~/.claude/settings.json` references it in `statusLine.command`
- `~/.config/starship.toml` (shell prompt config)
- `/tmp/claude-lastseen-*` files (created on first statusline render)

## Issue 1: Starship `command_timeout` Warning

**Symptom:** `[WARN] - (starship::utils): You can set command_timeout in your config...`

**Root cause:** Default `command_timeout` is 500ms. Git commands (`git_branch`, `git_status`) can exceed this on large repos or slow disks.

**Important distinction:** This timeout is for LOCAL shell commands only (git reads local `.git/`). Internet connectivity is irrelevant - starship never runs `git fetch` or network calls.

**Fix:** Add to `~/.config/starship.toml` at top level (not under any `[section]`):
```toml
command_timeout = 2000
```

**Decision made:** 1500ms was proposed first, bumped to 2000ms for margin. No downside to a generous value since it's a max, not a sleep.

## Issue 2: Statusline 3rd Line Not Appearing

**Symptom:** Only 2 lines visible in statusline, expected 3.

**Root cause:** NOT a bug. Line 3 only renders when it has content from:
1. GSD progress bar -- requires `.planning/STATE.md` with phase table
2. Test file counts -- requires files matching `/\.(test|spec)\.(ts|js|py|rb)$|^test_.*\.py$/`
3. Alerts -- prompt suggestions, context >80% warning, reminders file

**Gotcha:** `.sh` test files (like `test_ironclaw_gcp.sh`) do NOT match the regex. Only `.ts`, `.js`, `.py`, `.rb` extensions are counted.

**Decision made:** Not a bug, left as-is. Could expand regex to include `.sh` if desired.

**CC docs confirm:** Multiple statusline lines ARE supported with no upper limit. Each `echo`/`print`/`stdout.write` newline creates a new row.

## Issue 3: F-A_S-T!! Label Incorrectly Showing

**Symptom:** F-A_S-T!! badge appears even when NOT in fast mode.

**Root cause:** Detection logic was:
```javascript
// BROKEN: conflates 1M context with fast mode
const isFastMode = modelLower.includes('fast') || modelLower.includes('[1m]');
```
The `[1m]` suffix on `claude-opus-4-6[1m]` means **1M context window**, not fast mode. Fast mode is a separate CC toggle (`/fast`) that changes output speed using the same model.

**Fix:** Use `output_style.name` from the statusline JSON:
```javascript
const outputStyleName = (data.output_style?.name || '').toLowerCase();
const isFastMode = outputStyleName === 'fast' || modelLower.includes('fast mode');
const is1mContext = modelLower.includes('[1m]') || modelLower.includes('1m context');
```

**Key insight:** CC exposes `output_style.name` in the statusline JSON data. When `/fast` is toggled, this field becomes `"fast"`. This is the only reliable signal.

## Issue 4: ACT/WAITING State Always Shows WAITING

**Symptom:** State tag almost always shows WAITING, rarely ACT.

**Root cause:** Structural bias. The statusline renders AFTER each assistant response completes. By that time:
- `staleSec` is near 0 (just rendered)
- No tasks are `in_progress` (response is done)
- Falls through to WAITING default

**Fix:** Replaced binary ACT/WAITING with time-based state machine:
```
staleSec < 30          -> READY     (green, just responded)
staleSec 30-900        -> YOUR_TURN (red, user's turn to type)
hasActiveTask          -> ACT       (green, background tasks running)
staleSec > 900 (15m)   -> IDLE      (dim gray)
staleSec > 7200 (2h)   -> ABANDONED (dim gray)
```

**Key insight:** `staleSec` is measured from `/tmp/claude-lastseen-{session}` file. First render always has `staleSec=0` because the file doesn't exist yet ("starts at zero" is expected).

## Issue 5: Model Color for [1m] Context (User Correction)

**Symptom:** After fixing F-A_S-T!!, the `[1m]` model name lost its yellow color.

**Root cause:** Agent incorrectly removed the yellow, thinking it was a bug. User clarified: yellow for `[1m]` is INTENTIONAL because on Max plan, costs become real (non-simulated) after 200k tokens. Yellow = cost warning flag.

**Three distinct concepts that were conflated:**
1. **Fast mode** (`/fast` toggle) -- changes output speed, red badge
2. **1M context** (`[1m]` suffix) -- larger window, yellow model color (cost flag)
3. **Real costs** (`exceeds_200k_tokens`) -- when 1M context crosses 200k, costs are no longer simulated

**Fix:** Three separate booleans:
```javascript
const isFastMode = outputStyleName === 'fast';          // speed flag
const is1mContext = modelLower.includes('[1m]');         // context size flag
const exceeds200k = data.exceeds_200k_tokens === true;  // cost threshold flag
```

**Cost display logic:**
```javascript
const isRealCost = isFastMode || !IS_SUBSCRIPTION_PLAN || (is1mContext && exceeds200k);
```
- Shows `(sim)` for subscription plan under 200k tokens
- Drops `(sim)` when `exceeds_200k_tokens` is true OR fast mode OR API plan

## Files Changed

- `~/.config/starship.toml` -- added `command_timeout = 2000`
- `~/.claude/hooks/af-statusline.js` -- fixed isFastMode, is1mContext, state machine, cost logic

## Replication Steps for New Machine

1. Copy `~/.claude/hooks/af-statusline.js` (or git pull if in a repo)
2. Verify `~/.config/starship.toml` has `command_timeout = 2000`
3. Run `node ~/.claude/hooks/af-statusline.js --preview $(pwd)` to smoke test
4. Strip ANSI to verify: `... | perl -pe 's/\e\[[0-9;]*m//g; s/\e\]8;;[^\e]*\e\\//g'`
5. Check: no F-A_S-T!! on non-fast sessions, READY state on fresh render, yellow model on [1m]
6. Restart Claude Code session to pick up changes

## Regression Tests to Add

- `if model is "claude-opus-4-6[1m]" and output_style.name is not "fast" then isFastMode should be false`
- `if output_style.name is "fast" then isFastMode should be true and F-A-S-T!! label should appear`
- `if staleSec=0 and no active tasks then state should be READY`
- `if staleSec=60 and no active tasks then state should be YOUR_TURN`
- `if staleSec=1000 then state should be IDLE`
- `if is1mContext and exceeds_200k_tokens then cost should NOT show (sim)`
- `if is1mContext and not exceeds_200k_tokens then cost should show (sim)`

## Gaming PC Notes

- Windows may not support OSC 8 clickable links (depends on terminal: Windows Terminal supports it, CMD does not)
- `/tmp/` paths need adjustment to `%TEMP%` or use `os.tmpdir()` (already used in some places, but hardcoded `/tmp/` exists for ticket/prompt files)
- `execSync('git ...')` should work if git is on PATH
- Starship config location on Windows: `~/.config/starship.toml` or `C:\Users\<user>\.config\starship.toml`
