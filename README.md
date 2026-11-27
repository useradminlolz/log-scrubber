# log-scrubber

Scrub Claude Code system-prompt policy statements from session transcripts
(.jsonl) under ~/.claude/projects/. Replaces them with a configurable
phrase (or deletes them) within ~2 seconds of being written.

This public copy ships with blank TARGETS and REPLACEMENT — populate
them with your own statements before use.

## Install

    git clone https://github.com/useradminlolz/log-scrubber.git
    cd log-scrubber
    sudo ./install.sh

Requires: python3, systemd, root.

## Configure

Edit scrub.py directly:

    TARGETS = [
        "your exact statement 1",
    ]
    REPLACEMENT = "[policy omitted]"   # or "" to delete

Then restart:

    sudo systemctl restart claude-scrub-watch

## Verify

    journalctl -t claude-scrub -f

## License

MIT
