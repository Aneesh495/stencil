"""Exercise the structural validator as users run it from the shell."""
import json
from pathlib import Path
import shutil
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

    def test_truncated_package_and_import_headers_report_expected_delimiters(self):
        for source, explanation in (
            ("package demo", "expected opening package brace"),
            ("package demo { import demo.Widget", "expected import semicolon"),
            ("package demo { import demo.Widget }", "expected import semicolon"),
        ):
            with self.subTest(source=source):
                result = self.run_source(source)
                self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
                self.assertIn(explanation, result.stderr)
                self.assertNotIn("list index out of range", result.stderr)
        valid = self.run_source("package demo { import demo.Widget; public class Example {} }")
        self.assertEqual(valid.returncode, 0, valid.stdout + valid.stderr)
        self.assertIn("'imports': 1", valid.stdout)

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


    def test_numeric_lexing_preserves_exponents_and_rejects_incomplete_numbers(self):
        sys.path.insert(0, str(VALIDATOR.parent))
        try:
            from as3_parser import AS3Lexer
            values = [token.value for token in AS3Lexer("1e-3 0Xff .5E+2 4.0").tokenize()
                      if token.type == "NUMBER"]
            self.assertEqual(values, ["1e-3", "0Xff", ".5E+2", "4.0"])
        finally:
            sys.path.pop(0)
        for number in ("0x", "1e+", "1.2.3"):
            with self.subTest(number=number):
                result=self.run_source("package demo { public class Example { var x:Number = "+number+"; } }")
                self.assertEqual(result.returncode,1,result.stdout+result.stderr)
                self.assertIn("numeric literal",result.stderr)

    def test_discovery_does_not_claim_a_throwing_method_passed(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            shutil.copytree(VALIDATOR.parent, root / "tooling")
            (root / "test").mkdir()
            fixture = root / "test" / "ContraryTest.as"
            fixture.write_text(
                'package { public class ContraryTest { public function testAlwaysFails():void '
                '{ throw new Error("fixture was executed"); } } }', encoding="utf-8"
            )
            result = subprocess.run(
                [sys.executable, str(root / "tooling/run_tests.py")],
                capture_output=True, text=True, timeout=10,
            )
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertIn("no ActionScript test bodies executed", result.stdout)
            self.assertNotIn("passed", result.stdout.lower())
            report = json.loads((root / "test-results/summary.json").read_text())
            self.assertEqual(report["mode"], "discovery-only")
            self.assertEqual(report["executed"], 0)
            self.assertEqual(report["suites"][0]["methods"], ["testAlwaysFails"])
            self.assertNotIn("passed", report)
            standalone = subprocess.run(
                [sys.executable, str(root / "tooling/as3_vm.py")], cwd=root,
                capture_output=True, text=True, timeout=10,
            )
            self.assertEqual(standalone.returncode, 0, standalone.stderr)
            self.assertIn("no ActionScript test bodies executed", standalone.stdout)
            self.assertNotIn("passed", standalone.stdout.lower())



    def test_discovery_shell_entrypoint_from_another_directory(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory) / "stencil copy"
            shutil.copytree(VALIDATOR.parent, root / "tooling")
            (root / "scripts").mkdir()
            source = VALIDATOR.parents[1] / "scripts/test.sh"
            shutil.copyfile(source, root / "scripts/test.sh")
            (root / "test").mkdir()
            (root / "test" / "ProbeTest.as").write_text(
                "package { public class ProbeTest { public function testProbe():void {} } }",
                encoding="utf-8",
            )
            result = subprocess.run(
                ["bash", str(root / "scripts/test.sh")], cwd=directory,
                capture_output=True, text=True, timeout=10,
            )
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            self.assertNotIn("Running", result.stdout)
            self.assertIn("no ActionScript test bodies executed", result.stdout)
            self.assertTrue((root / "test-results/summary.json").is_file())

    def test_inventory_counts_only_real_zero_argument_suite_methods(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            shutil.copytree(VALIDATOR.parent, root / "tooling")
            (root / "test").mkdir()
            (root / "test" / "EchoTest.as").write_text(
                """package demo {
                    public class EchoTest {
                        // public function testComment():void {}
                        /* public function testBlock():void {} */
                        private var example:String = "public function testString()";
                        public function testParam(input:int):void {}
                        public function testSpaced ( ):void {}
                        public static function testStatic():void {}
                        public function get testAccessor():int { return 0; }
                        public function testLiteral():void {
                            var text:String = "public function testNested()";
                        }
                    }
                    internal class Helper { public function testWrongClass():void {} }
                }""", encoding="utf-8",
            )
            result = subprocess.run(
                [sys.executable, str(root / "tooling/run_tests.py")],
                capture_output=True, text=True, timeout=10,
            )
            self.assertEqual(result.returncode, 0, result.stderr)
            report = json.loads((root / "test-results/summary.json").read_text())
            self.assertEqual(report["suites"], [
                {"suite": "EchoTest", "methods": ["testLiteral", "testSpaced"]},
            ])
            self.assertEqual(report["executed"], 0)


if __name__ == "__main__":
    unittest.main()
