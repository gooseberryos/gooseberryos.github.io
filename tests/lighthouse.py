#!/usr/bin/env python3
"""Check Lighthouse reports: every category at least 95.

Usage: lighthouse.py NAME REPORT.json...

With several reports of the same page, the one with the middle performance
score counts. A missing or broken report fails the check.
"""
import json
import sys

LIMIT = 95


def score(report, category):
    return round((report["categories"][category]["score"] or 0) * 100)


def main():
    name, paths = sys.argv[1], sys.argv[2:]
    reports = []
    for path in paths:
        try:
            with open(path, encoding="utf-8") as f:
                r = json.load(f)
            score(r, "performance")
            reports.append(r)
        except (OSError, ValueError, KeyError) as e:
            print(f"FAIL  {name}: no usable report {path} ({e!r})")
            return 1
    reports.sort(key=lambda r: score(r, "performance"))
    if len(reports) > 1:
        print(f"      {name} performance, all runs:", *(score(r, "performance") for r in reports))
    middle = reports[len(reports) // 2]
    bad = False
    for key, cat in middle["categories"].items():
        s = score(middle, key)
        bad |= s < LIMIT
        print("PASS " if s >= LIMIT else "FAIL ", f"{name} {cat['title']}: {s}")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
