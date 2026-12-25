#!/usr/bin/env python3
"""Rank every 4-char alphanumeric Discord candidate by probability of being TAKEN.

Why this exists
---------------
The authoritative way to know if a Discord username is free is to ask Discord's
API. That requires network access to discord.com (blocked in some sandboxes) and
ideally proxies (≈1 req/s proxyless). This script does NOT check availability.

Instead it performs a *statistical ranking*: candidates whose shape makes them
unlikely to already be registered (rare letter combinations, no dictionary word,
no "pretty" pattern) are sorted to the front. Checking the top of this list
first means you usually find unused names in a handful of API calls instead of
1.68M. It is an heuristic, NOT a verification.

Inputs : data/names_to_check.txt   (generate with: python3 generate_4char.py)
         data/english_4letter.txt  (4-letter words, vendored from
                                    https://github.com/dwyl/english-words, MIT)
Outputs: data/likely_free.txt      (all remaining candidates, rarest/most-quirky
                                    first — i.e. lowest probability of being
                                    taken)
         data/top_1000_likely_free.txt
         data/likely_taken.txt     (dictionary words & patterns most likely to
                                    be taken — useful to skip)

Heuristics used (all deterministic, all offline):
  * 4-letter English dictionary words                -> likely TAKEN
  * all-same-character names (aaaa, 1111)            -> likely TAKEN
  * sequential runs (abcd, 1234, dcba, 9876)         -> likely TAKEN
  * keyboard-row patterns (qwer, asdf, zxcv)         -> likely TAKEN
  * numbers that are years (1900-2100) or end in 00  -> likely TAKEN
  * everything else is ranked with digit-containing names FIRST (letters-only
    handles are far more likely to already be registered), then by character
    rarity (English letter frequencies) within each group
"""

from __future__ import annotations

import math
from pathlib import Path

ROOT = Path(__file__).resolve().parent
NAMES = ROOT / "data" / "names_to_check.txt"
WORDS = ROOT / "data" / "english_4letter.txt"
OUT_FREE = ROOT / "data" / "likely_free.txt"
OUT_TOP = ROOT / "data" / "top_1000_likely_free.txt"
OUT_TAKEN = ROOT / "data" / "likely_taken.txt"

# Standard English letter frequencies (percent). Anything absent = 0.
LETTER_FREQ = {
    "e": 12.70, "t": 9.06, "a": 8.17, "o": 7.51, "i": 6.97, "n": 6.75,
    "s": 6.33, "h": 6.09, "r": 5.99, "d": 4.25, "l": 4.03, "c": 2.78,
    "u": 2.76, "m": 2.41, "w": 2.36, "f": 2.23, "g": 2.02, "y": 1.97,
    "p": 1.93, "b": 1.49, "v": 0.98, "k": 0.77, "j": 0.15, "x": 0.15,
    "q": 0.095, "z": 0.074,
}
DIGIT_FREQ = 0.6  # digits treated as mildly rare: digit-heavy names push to front
LOG_FREQ = {**{c: math.log10(f) for c, f in LETTER_FREQ.items()},
            **{str(d): math.log10(DIGIT_FREQ) for d in range(10)}}

KEYBOARD_ROWS = ("qwer", "asdf", "zxcv", "1234", "qaz", "1qaz")


def is_sequential(s: str) -> bool:
    """True if s contains a run of >=3 consecutive +1/-1 steps (abcd, 1234, dcba)."""
    steps = [ord(s[i + 1]) - ord(s[i]) for i in range(len(s) - 1)]
    for i in range(len(steps) - 1):
        if steps[i] == steps[i + 1] and steps[i] in (1, -1):
            return True
    return False


def is_likely_taken(name: str, words: set[str]) -> bool:
    if name.isalpha() and name in words:          # dictionary word
        return True
    if len(set(name)) == 1:                       # all same char
        return True
    if is_sequential(name):                       # abcd / 1234 / dcba ...
        return True
    for row in KEYBOARD_ROWS:
        if row in name:                           # keyboard rows / 1qaz style
            return True
    if name.isdigit():
        if name == "".join(sorted(name)) and is_sequential(name):
            return True
        if 1900 <= int(name) <= 2100:             # years are almost surely taken
            return True
        if name.endswith("00"):                   # round hundreds (100, 200, ...)
            return True
    return False


def unusualness(name: str) -> float:
    """Higher score = rarer combination = less likely to be pre-registered."""
    return -sum(LOG_FREQ[c] for c in name)


def main() -> None:
    if not NAMES.exists():
        raise SystemExit(
            f"Missing {NAMES}. Generate it first: python3 generate_4char.py")

    words = {w.strip().lower() for w in WORDS.read_text().splitlines() if w.strip()}
    print(f"Loaded {len(words):,} 4-letter dictionary words")

    taken: list[str] = []
    letter_only: list[tuple[float, str]] = []   # ranked group 2 (letters only)
    with_digits: list[tuple[float, str]] = []   # ranked group 1 (has >=1 digit)
    total = 0
    with NAMES.open("r", encoding="utf-8") as fh:
        for line in fh:
            name = line.strip()
            if len(name) != 4:
                continue
            total += 1
            if is_likely_taken(name, words):
                taken.append(name)
            elif any(ch.isdigit() for ch in name):
                with_digits.append((unusualness(name), name))
            else:
                letter_only.append((unusualness(name), name))

    # Letter-only 4-char handles are far more likely to already be taken, so
    # digit-containing names always come first; each group is sorted by rarity.
    with_digits.sort(key=lambda t: t[0], reverse=True)
    letter_only.sort(key=lambda t: t[0], reverse=True)
    free = with_digits + letter_only  # group 1 first, group 2 after

    OUT_TAKEN.write_text("\n".join(taken) + ("\n" if taken else ""), encoding="utf-8")
    with OUT_FREE.open("w", encoding="utf-8") as fh:
        for _, name in free:
            fh.write(name + "\n")
    with OUT_TOP.open("w", encoding="utf-8") as fh:
        for _, name in free[:1000]:
            fh.write(name + "\n")

    print(f"Total candidates     : {total:,}")
    print(f"Likely taken (skip)  : {len(taken):,}  -> {OUT_TAKEN.name}")
    print(f"With digits (first)  : {len(with_digits):,}")
    print(f"Letter-only (after)  : {len(letter_only):,}")
    print(f"Likely free (ranked) : {len(free):,}  -> {OUT_FREE.name}")
    print(f"Top 1000 likely free : {OUT_TOP.name}")
    print("Sample (top of likely_free):")
    for _, name in free[:20]:
        print(f"    {name}")


if __name__ == "__main__":
    main()
