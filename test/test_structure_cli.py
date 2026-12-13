"""Exercise the structural validator as users run it from the shell."""
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

VALIDATOR = Path(__file__).resolve().parents[1] / "tooling/as3_parser.py"


class StructureCliTest(unittest.TestCase):
    def run_source(self, source):
        with tempfile.TemporaryDirectory() as tmp:
            source_file = Path(tmp) / "Example.as"
            source_file.write_text(source, encoding="utf-8")
            return subprocess.run(
                [sys.executable, str(VALIDATOR), str(source_file)],
                capture_output=True,
                text=True,
                timeout=10,
            )

    def test_truncated_source_is_not_reported_as_valid(self):
        fixtures = (
            ('package demo { public class Example {}', "closing package brace"),
            ('package demo { public class Example {', "closing class brace"),
            ('package demo { public class Example {} } /* cut off', "unterminated block comment"),
            ('package demo { public class Example { var text:String = "cut off', "unterminated string"),
        )
        for source, explanation in fixtures:
            with self.subTest(explanation=explanation):
                result = self.run_source(source)
                self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
                self.assertIn(explanation, result.stderr)
                self.assertNotIn("Validated", result.stdout)

    def test_braces_in_literals_do_not_change_structure(self):
        result = self.run_source(
            'package demo { public class Example { var text:String = "{"; } } // }'
        )
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("'classes': 1", result.stdout)


    def test_regex_literals_and_division_can_share_a_class(self):
        result = self.run_source(
            r'''package demo { public class Example {
                public function f():void {
                    var rx:RegExp = /['"{}\/]/g;
                    var half:Number = 4 / 2;
                }
            } }'''
        )
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("'classes': 1", result.stdout)


if __name__ == "__main__":
    unittest.main()
