---
title: NanoClaw skill branch merges - --theirs on package.json drops other skill deps
date: 2026-03-23
tags: [nanoclaw, git, merge, npm]
severity: high
---

## Problem
When merging NanoClaw skill branches (e.g. whatsapp, telegram), package.json/package-lock.json often conflict. Using `git checkout --theirs package.json` resolves the conflict but drops dependencies added by previously merged skill branches.

## Example
Merged WhatsApp branch first (adds @whiskeysockets/baileys, qrcode). Then merged Telegram branch - `--theirs` on package.json took Telegram's version which doesn't have the WhatsApp deps. Build fails with missing module errors.

## Solution
After merging any skill branch with `--theirs` on package.json, always run `npm install <missing-packages>` to re-add dependencies from previously merged skills. Check build output for `Cannot find module` errors.

## How to Apply
After every skill branch merge in NanoClaw, run `npm run build` immediately and install any missing deps before proceeding.
