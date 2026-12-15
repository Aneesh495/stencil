#!/usr/bin/env python3
"""Inventory ActionScript 3 test declarations without an ActionScript runtime."""
import os

from as3_parser import AS3Lexer, AS3Parser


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
                parsed = AS3Parser(AS3Lexer(source.read()).tokenize()).parse_file()
            suite_class = name.rsplit(".", 1)[-1]
            methods = sorted({
                method["name"]
                for cls in parsed["classes"] if cls["name"] == suite_class
                for method in cls["methods"]
                if method["name"].startswith("test") and len(method["name"]) > 4
                and "public" in method["modifiers"] and "static" not in method["modifiers"]
                and not method["isGetter"] and not method["isSetter"]
                and method["hasNoArguments"]
            })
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
