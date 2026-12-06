#!/bin/sh
# Let Obsidian's Git find Homebrew tools when launched from Finder or the Dock.
export PATH="/opt/homebrew/bin:/usr/local/bin:${PATH:-/usr/bin:/bin:/usr/sbin:/sbin}"
exec /usr/bin/git "$@"
