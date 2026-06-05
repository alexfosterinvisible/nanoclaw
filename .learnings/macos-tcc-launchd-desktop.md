---
title: macOS TCC blocks launchd services from ~/Desktop
date: 2026-03-23
tags: [macos, launchd, tcc, security, nanoclaw]
severity: high
---

## Problem
LaunchAgent services on macOS cannot access `~/Desktop`, `~/Documents`, `~/Downloads` or other TCC-protected directories. The process runs but produces zero stdout/stderr and silently fails to read files.

## Symptoms
- launchctl shows process running (PID present, exit 0)
- Log files (StandardOutPath/StandardErrorPath) remain empty
- Running the same command directly via SSH works fine
- Error when using bash wrapper: `Operation not permitted`

## Root Cause
macOS TCC (Transparency, Consent, and Control) restricts access to user directories for processes spawned by launchd. Unlike interactive terminal sessions, launchd agents don't inherit Full Disk Access.

## Solution
Move the project out of `~/Desktop` to `~/` or another non-TCC-protected path (e.g. `~/nanoclaw` instead of `~/Desktop/nanoclaw`).

Alternative: Grant Full Disk Access to `/bin/bash` and the node binary in System Settings > Privacy & Security > Full Disk Access. Requires GUI access.

## How to Apply
When setting up launchd services, always place working directories outside TCC-protected paths. If a user's project is in ~/Desktop, recommend moving it before configuring the service.
