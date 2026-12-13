#!/usr/bin/env python3
"""List ActionScript test declarations; this command does not execute them."""
import json
from pathlib import Path
import sys

from as3_vm import StencilVM


def main():
    root = Path(__file__).resolve().parents[1]
    inventory = StencilVM()
    inventory.load_as3_codebase(root / "test")
    report = inventory.discover_tests()
    for suite in report["suites"]:
        print(f"{suite['suite']}: {', '.join(suite['methods'])}")
    print(f"Discovered {report['discovered']} test declarations; no ActionScript test bodies executed.")

    output = root / "test-results"
    output.mkdir(exist_ok=True)
    (output / "summary.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    if not report["discovered"]:
        print("No Stencil tests discovered.", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
