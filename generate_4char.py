#!/usr/bin/env python3
"""Generate 4-character Discord username candidates using ONLY letters and numbers.

The CloudChecker repo's wizard only ever *samples* 50k random names for length 4.
This script produces the FULL, exhaustive set so the checker can actually discover
every unused 4-char username.

Charset: lowercase a-z + digits 0-9  (NO underscores, NO dots)
Length : 4  (configurable with --length)
Output : data/names_to_check.txt  (or split into chunks with --chunk)

All generated names pass Discord's client-side validity rules because a name made
only of letters/digits can never start/end with '.', contain '..', or violate the
2-32 char length range.

Usage:
    python generate_4char.py                 # full 4-char alphanumeric list
    python generate_4char.py --chunk 100000  # split into 100k-line files
    python generate_4char.py --length 3      # 3-char variant
"""

from __future__ import annotations

import argparse
import itertools
import string
from pathlib import Path

# Default charset: letters + numbers ONLY, per requirement.
DEFAULT_CHARSET = string.ascii_lowercase + string.digits  # "abcdefghijklmnopqrstuvwxyz0123456789"


def build_names(charset: str, length: int):
    """Yield every `length`-char combination from `charset` (streaming)."""
    for combo in itertools.product(charset, repeat=length):
        yield "".join(combo)


def main() -> None:
    ap = argparse.ArgumentParser(
        description="Generate 4-char Discord usernames (letters + numbers only)."
    )
    ap.add_argument("-l", "--length", type=int, default=4, help="Username length (default 4)")
    ap.add_argument(
        "-o", "--output", default="data/names_to_check.txt",
        help="Output file (ignored when --chunk is set)",
    )
    ap.add_argument(
        "--charset", default=DEFAULT_CHARSET,
        help="Character set to use (default: a-z0-9)",
    )
    ap.add_argument(
        "--chunk", type=int, default=0,
        help="Split output into files of N lines each (0 = single file). "
             "Useful for batching huge runs.",
    )
    args = ap.parse_args()

    charset = args.charset
    length = args.length
    total = len(charset) ** length

    print(f"Charset : {charset!r} ({len(charset)} chars)")
    print(f"Length  : {length}")
    print(f"Total   : {total:,} candidates")

    if args.chunk and args.chunk > 0:
        out_dir = Path("data/names")
        out_dir.mkdir(parents=True, exist_ok=True)
        chunk = args.chunk
        written = 0
        file_idx = 0
        fh = None
        try:
            for name in build_names(charset, length):
                if written % chunk == 0:
                    if fh:
                        fh.close()
                    file_idx += 1
                    fh = open(out_dir / f"names_{file_idx:03d}.txt", "w", encoding="utf-8")
                fh.write(name + "\n")
                written += 1
                if written % 250_000 == 0:
                    print(f"  ... {written:,}/{total:,}")
        finally:
            if fh:
                fh.close()
        print(f"Wrote {written:,} usernames across {file_idx} files in {out_dir}/")
    else:
        out_path = Path(args.output)
        out_path.parent.mkdir(parents=True, exist_ok=True)
        written = 0
        with out_path.open("w", encoding="utf-8") as fh:
            for name in build_names(charset, length):
                fh.write(name + "\n")
                written += 1
                if written % 250_000 == 0:
                    print(f"  ... {written:,}/{total:,}")
        print(f"Wrote {written:,} usernames to {out_path}")


if __name__ == "__main__":
    main()
