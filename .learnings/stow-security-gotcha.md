---
title: Stow symlinks inherit repo permissions, not original file permissions
date: 2026-03-23
tags: [stow, security, dotfiles, permissions]
---

## Problem

GNU Stow creates symlinks, and the symlinked files inherit the **dotfiles repo's** file permissions (typically 755 from git default), NOT the original file's permissions.

This means `~/.ssh/config` and `~/.gitconfig` end up world-readable (755) after stow, even though they should be 600.

## Fix

Add a mandatory post-stow chmod step:
```bash
chmod 600 ~/.ssh/config ~/.gitconfig ~/.ssh/known_hosts*
```

## Also

- Hardcoded `/Users/<username>/` paths in dotfiles break on machines with different usernames. Always use `$HOME`.
- Private GitHub repos can't be cloned on fresh machines without auth. Use `rsync` over SSH instead.
- `cli.claude.ai` DNS may not resolve on some networks. Fall back to `npm install -g @anthropic-ai/claude-code`.
- oh-my-zsh is not a brew formula -- must be installed separately, and KEEP_ZSHRC=yes is critical to preserve the stow symlink.
