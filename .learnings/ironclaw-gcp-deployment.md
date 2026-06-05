---
project: ironclaw
category: deployment
date: 2026-03-22
source: session c563d798
---

IronClaw (Rust, v0.17.0) lives at ~/Desktop/ironclaw, requires Rust 1.92+ (edition 2024). To deploy on GCP (34.70.93.18): rsync source (exclude target/, .git/), install libssl-dev pkg-config libpq-dev build-essential, install Rust 1.92 via rustup, cargo build --release (~21min). Binary at target/release/ironclaw. Config at ~/.ironclaw/.env and ~/.ironclaw/config.toml. CLI uses `onboard` not `setup` for the wizard.
