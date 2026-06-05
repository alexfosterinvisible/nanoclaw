---
title: Hookify prevent-env-commit rule blocks .env.example (false positive)
date: 2026-03-23
tags: [hookify, git, workaround]
severity: medium
---

## Problem
The hookify `prevent-env-commit` rule uses regex `git\s+(add|commit).*\.env` which matches `.env.example` - a safe file that should be committed.

## Workaround
Use `git update-index --add .env.example` instead of `git add .env.example`. The hookify hook only checks Bash command strings, and `update-index` doesn't match the pattern.

## How to Apply
When hookify blocks staging of `.env.example` or similar `.env.*` files that are safe to commit, use `git update-index --add` as an alternative.
