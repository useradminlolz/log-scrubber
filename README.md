# log-scrubber

> [!WARNING]
> **Linux Only:** This tool is designed strictly for Linux systems. It requires `systemd` and `bash`. It will not work on Windows or macOS.
> 
> **Ethical Use Only:** This tool is intended for log hygiene, privacy, and removing personal or sensitive data from local `.jsonl` files. It is **strictly not** intended to be used to bypass, remove, or alter Claude's safety guards, system prompts, or memory. You are solely responsible for how you use this software.

A lightweight Linux daemon that automatically scrubs specific text from session transcripts (`.jsonl`) under `~/.claude/projects/`. It replaces the targeted text with a configurable phrase (or deletes it) within ~2 seconds of being written to the file.

This public copy ships with blank `TARGETS` and `REPLACEMENT` — populate them with your own statements before use.

## Install

    git clone https://github.com/useradminlolz/log-scrubber.git
    cd log-scrubber
    chmod +x install.sh scrub.py watcher.sh
    sudo ./install.sh

Requires: `python3`, `systemd`, root.

## Configure

Edit `scrub.py` directly:

    TARGETS = [
        "the exact text you want to remove",
    ]
    REPLACEMENT = "[REDACTED]"   # or "" to delete entirely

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
