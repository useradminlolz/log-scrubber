# log-scrubber

> [!WARNING]
> **Linux Only:** This tool is designed strictly for Linux systems. It requires `systemd` and `bash`. It will not work on Windows or macOS.
> 
> **Ethical Use Only:** This tool is intended for **privacy and log hygiene** (e.g., sanitizing local logs before sharing them for debugging). It is **not** intended to bypass safety filters, evade detection, or facilitate malicious activity. You are solely responsible for how you use this software.

Scrub Claude Code system-prompt policy statements from session transcripts
(`.jsonl`) under `~/.claude/projects/`. Replaces them with a configurable
phrase (or deletes them) within ~2 seconds of being written.

This public copy ships with blank `TARGETS` and `REPLACEMENT` — populate
them with your own statements before use.

## Install

    git clone https://github.com/useradminlolz/log-scrubber.git
    cd log-scrubber
    sudo ./install.sh

Requires: `python3`, `systemd`, root.

## Configure

Edit `scrub.py` directly:

    TARGETS = [
        "your exact statement 1",
    ]
    REPLACEMENT = "[policy omitted]"   # or "" to delete

Then restart:

    sudo systemctl restart claude-scrub-watch

## Verify

    journalctl -t claude-scrub -f
    
## Uninstall

To completely remove the watcher and its files:

    sudo systemctl disable --now claude-scrub-watch
    sudo rm /etc/systemd/system/claude-scrub-watch.service
    sudo systemctl daemon-reload
    sudo rm -rf /root/.claude/plugins/log-scrubber /var/lib/claude-scrub-state

Transcripts that were already scrubbed will stay scrubbed.

## How it works

1. **`scrub.py`**: Parses the `.jsonl` transcript, walks the decoded JSON object, and runs a tolerant regex (matching straight/curly quotes and whitespace) against every string field. It writes the file back atomically so it never corrupts a transcript.
2. **`watcher.sh`**: Polls the `~/.claude/projects` directory every 2 seconds. If a `.jsonl` file's modification time changes, it triggers `scrub.py`.
3. **`claude-scrub-watch.service`**: A systemd service that keeps the watcher running in the background and restarts it if it ever crashes.

## License

MIT
