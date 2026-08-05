"""Module-size ratchet gate.

Fails when a Python module exceeds the size limit, unless it is listed in a
versioned baseline of pre-existing offenders. Baselined files may shrink but
never grow; ``--update`` rewrites the baseline downwards only, so loosening
the ratchet always requires a hand edit that stands out in review.

Run as: python3 scripts/check_module_sizes.py [--baseline PATH] [--update]
"""

from __future__ import annotations

import argparse
import json
import logging
import sys
from pathlib import Path
from typing import Any

logger = logging.getLogger("check_module_sizes")

DEFAULT_BASELINE = "quality/module_size_baseline.json"
EXIT_OK = 0
EXIT_VIOLATIONS = 1


def load_baseline(path: Path) -> dict[str, Any]:
    """Load the baseline JSON (limit, paths, exclude_dirs, files).

    Args:
        path: Path to the baseline file.

    Returns:
        The parsed baseline dict.
    """
    with path.open(encoding="utf-8") as handle:
        baseline: dict[str, Any] = json.load(handle)
    return baseline


def count_lines(path: Path) -> int:
    """Count newline-terminated lines (wc -l semantics).

    Args:
        path: File to measure.

    Returns:
        Number of newline characters in the file.
    """
    return path.read_bytes().count(b"\n")


def measure_modules(baseline: dict[str, Any], root: Path) -> dict[str, int]:
    """Measure every tracked Python module under the configured paths.

    Args:
        baseline: Baseline dict with ``paths`` and ``exclude_dirs`` keys.
        root: Repository root all paths are relative to.

    Returns:
        Mapping of repo-relative POSIX path to line count.
    """
    excluded = set(baseline.get("exclude_dirs", []))
    sizes: dict[str, int] = {}
    for scope in baseline["paths"]:
        for module in sorted((root / scope).rglob("*.py")):
            if excluded.intersection(module.parts):
                continue
            sizes[module.relative_to(root).as_posix()] = count_lines(module)
    return sizes


def find_violations(baseline: dict[str, Any], sizes: dict[str, int]) -> list[str]:
    """Compare measured sizes against the limit and the baseline.

    Args:
        baseline: Baseline dict with ``limit`` and ``files`` keys.
        sizes: Mapping of module path to measured line count.

    Returns:
        Human-readable violation messages (empty when the gate passes).
    """
    limit: int = baseline["limit"]
    known: dict[str, int] = baseline.get("files", {})
    violations = []
    for path, lines in sizes.items():
        allowed = known.get(path)
        if allowed is None:
            if lines > limit:
                violations.append(f"{path}: {lines} lines > limit {limit} (new module)")
        elif lines > allowed:
            violations.append(f"{path}: {lines} lines > baselined {allowed} (ratchet: may only shrink)")
    return violations


def shrink_baseline(baseline: dict[str, Any], sizes: dict[str, int]) -> dict[str, Any]:
    """Return a baseline whose entries only ever decrease or disappear.

    Entries are removed when the file dropped to the limit or vanished, and
    lowered when the file shrank. Entries are never added nor raised.

    Args:
        baseline: Current baseline dict.
        sizes: Mapping of module path to measured line count.

    Returns:
        The updated baseline dict.
    """
    limit: int = baseline["limit"]
    updated: dict[str, int] = {}
    for path, allowed in baseline.get("files", {}).items():
        current = sizes.get(path)
        if current is None or current <= limit:
            continue
        updated[path] = min(current, allowed)
    return {**baseline, "files": updated}


def main() -> int:
    """Run the gate; with ``--update`` also rewrite the baseline downwards."""
    logging.basicConfig(level=logging.INFO, format="%(message)s")
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--baseline", default=DEFAULT_BASELINE, type=Path)
    parser.add_argument("--update", action="store_true", help="shrink baseline entries to current sizes")
    args = parser.parse_args()

    root = Path(__file__).resolve().parent.parent
    baseline = load_baseline(root / args.baseline)
    sizes = measure_modules(baseline, root)

    if args.update:
        updated = shrink_baseline(baseline, sizes)
        (root / args.baseline).write_text(json.dumps(updated, indent=2, sort_keys=False) + "\n", encoding="utf-8")
        logger.info("baseline updated: %d entries", len(updated["files"]))
        baseline = updated

    violations = find_violations(baseline, sizes)
    for message in violations:
        logger.error("module-size violation: %s", message)
    shrunk = [p for p, allowed in baseline.get("files", {}).items() if sizes.get(p, 0) < allowed]
    if shrunk and not args.update:
        logger.info("%d baselined file(s) shrank - run with --update to ratchet down", len(shrunk))
    if violations:
        return EXIT_VIOLATIONS
    logger.info(
        "module sizes OK (%d modules, limit %d, %d baselined)",
        len(sizes),
        baseline["limit"],
        len(baseline.get("files", {})),
    )
    return EXIT_OK


if __name__ == "__main__":
    sys.exit(main())
