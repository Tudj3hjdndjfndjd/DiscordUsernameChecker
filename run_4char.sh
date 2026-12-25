#!/usr/bin/env bash
# Sweep for unused 4-character usernames using ONLY letters and numbers (a-z, 0-9).
#
# What it does:
#   1. (Re)generates the exhaustive candidate list -> data/names_to_check.txt
#      (1,679,616 names = 36^4, all valid per Discord's rules).
#   2. Launches CloudChecker. Pick your proxies in the wizard, then choose
#      (f)ile and point at data/names_to_check.txt. Found usernames are
#      written to results/hits.txt as they're discovered.
#
# NOTE: The actual availability check hits Discord's API, so you must run this
# on a machine with internet access (and proxies are strongly recommended —
# proxyless mode is ~1 req/s and would take ~19 days for the full list).

set -e
cd "$(dirname "$0")"

echo "==> Generating 4-char alphanumeric candidate list..."
python3 generate_4char.py

echo "==> Launching CloudChecker..."
python3 checker.py "$@"
