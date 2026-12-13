#!/usr/bin/env python3
"""Inventory ActionScript 3 test declarations without an ActionScript runtime."""
import os
import re


class StencilVM:
    def __init__(self):
        self.classes = {}

    def load_as3_codebase(self, root_dir):
        for root, dirs, files in os.walk(root_dir):
            dirs.sort()
            for name in sorted(files):
                if name.endswith(".as"):
                    filepath = os.path.join(root, name)
                    relative = os.path.splitext(os.path.relpath(filepath, root_dir))[0]
                    self.classes[relative.replace(os.sep, ".")] = filepath

    def discover_tests(self):
        suites = []
        for name, filepath in sorted(self.classes.items()):
            if not name.endswith("Test"):
                continue
            with open(filepath, encoding="utf-8") as source:
                methods = sorted(set(re.findall(r"public function (test\w+)\(\)", source.read())))
            if methods:
                suites.append({"suite": name, "methods": methods})
        return {
            "mode": "discovery-only",
            "executed": 0,
            "discovered": sum(len(suite["methods"]) for suite in suites),
            "suites": suites,
        }


if __name__ == "__main__":
    inventory = StencilVM()
    inventory.load_as3_codebase("test")
    report = inventory.discover_tests()
    print(f"Discovered {report['discovered']} test declarations; no ActionScript test bodies executed.")
    raise SystemExit(0 if report["discovered"] else 1)
