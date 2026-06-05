---
title: Dotfiles + Stow + Bootstrap for multi-machine setup
date: 2026-03-23
tags: [dotfiles, stow, bootstrap, macOS, ssh]
---

## Pattern: Reusable machine bootstrap via dotfiles repo + stow

### Key facts
- af's dotfiles repo: `~/.dotfiles` (github.com/alexfosterinvisible/claude-config.git, **private**)
- Stow packages: `claude/`, `zsh/`, `git/`, `ssh/`, `brew/`
- Active symlinks: `~/.claude`, `~/.zshrc`, `~/.gitconfig`, `~/.ssh/config` all -> `.dotfiles/`
- Bootstrap script: `~/.dotfiles/bootstrap.sh`
- Mac mini: `ssh macmini` (192.168.0.172, user=alex, hostname=demon-llama.local, arm64)
- MacBook Pro SSH alias is `mm` (not `macmini` - af already had this)

### Gotchas
- Private repo can't be cloned on new machine without auth. Use `rsync` or `git bundle` over SSH instead.
- `~/.dotfiles/claude/.claude/` contains ~12GB of runtime dirs (projects/, debug/, backups/, plugins/). Must exclude these from rsync and .gitignore.
- `stow --adopt` is essential when target already has files - it adopts them into the package, then `git checkout -- .` resets to repo version.
- `cli.claude.ai` DNS may not resolve on some networks. Fall back to `npm install -g @anthropic-ai/claude-code`.
- `NONINTERACTIVE=1` env var makes Homebrew install non-interactive over SSH.

### Post-deploy manual steps (interactive auth)
1. `gh auth login`
2. `doppler login`
3. `claude` (first run triggers auth)
