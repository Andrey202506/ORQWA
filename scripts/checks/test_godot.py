"""Failures in a smoke script must fail CI, and one run must name every one of them."""

import contextlib
import io
import sys
import unittest

import godot
from godot import run_check, run_must


class SmokeRunnerTests(unittest.TestCase):
    def setUp(self):
        self.output = io.StringIO()
        redirect = contextlib.redirect_stdout(self.output)
        redirect.__enter__()
        self.addCleanup(redirect.__exit__, None, None, None)

    def run_script(self, script, **options):
        return run_check("fixture", [sys.executable, "-u", "-c", script], "PASSED", **options)

    def test_completion_marker_is_required(self):
        self.assertEqual(self.run_script('print("PASSED")'), "")
        self.assertIn("failed", self.run_script('print("stopped before assertions")'))

    def test_script_and_shader_errors_fail_even_after_a_success_marker(self):
        for error in ("SCRIPT ERROR", "SHADER ERROR", "ERROR:"):
            with self.subTest(error=error):
                problem = self.run_script(f'print("PASSED\\n{error} original diagnostic")')
                self.assertIn("failed", problem)

    def test_upstream_at_exit_leaks_pass_the_check(self):
        # Godot 4.7's own headless leaks, as ci.yml's Linux smoke already filters (3b8bf27).
        self.assertEqual(
            self.run_script(
                'print("PASSED\\nERROR: 2 resources still in use at exit (run with --verbose for '
                'details).\\nERROR: 3 RID allocations of type X were leaked at exit.")'
            ),
            "",
        )

    def test_real_errors_next_to_at_exit_leaks_still_fail(self):
        self.assertIn(
            "failed",
            self.run_script(
                'print("PASSED\\nERROR: 3 RID allocations of type X were leaked at exit'
                '\\nSCRIPT ERROR original diagnostic")'
            ),
        )

    def test_headless_popup_position_note_passes_the_check(self):
        # Embedded dialogs in a tiny headless test window: Godot moves them and logs this line.
        self.assertEqual(
            self.run_script(
                'print("PASSED\\nERROR: Window 0 spawned at invalid position: (24, 80).")'
            ),
            "",
        )

    def test_nonzero_exit_preserves_output(self):
        output = io.StringIO()
        with contextlib.redirect_stdout(output):
            problem = self.run_script('print("original diagnostic"); raise SystemExit(7)')
        self.assertIn("exit 7", problem)
        self.assertIn("original diagnostic", output.getvalue())

    def test_hung_script_preserves_output_and_fails(self):
        output = io.StringIO()
        with contextlib.redirect_stdout(output):
            problem = self.run_script('import time; print("before hang"); time.sleep(60)', seconds=0.2)
        self.assertIn("timed out", problem)
        self.assertIn("before hang", output.getvalue())

    def test_timeout_also_stops_children_holding_the_output_pipe(self):
        # Like xvfb-run, the parent leaves a long-running child on the same output pipe.
        self.assertIn(
            "timed out",
            self.run_script(
                'import subprocess, sys, time; '
                'subprocess.Popen([sys.executable, "-c", "import time; time.sleep(60)"]); '
                'time.sleep(60)',
                seconds=0.2,
            ),
        )

    def test_a_check_the_run_rests_on_stops_it_at_once(self):
        with self.assertRaisesRegex(RuntimeError, "failed"):
            run_must("fixture", [sys.executable, "-u", "-c", 'print("stopped")'], "PASSED")
        run_must("fixture", [sys.executable, "-u", "-c", 'print("PASSED")'], "PASSED")

    def test_the_run_names_every_fallen_suite_together(self):
        answers = {
            "home": "",
            "ride_menu": "ride_menu failed (exit 1, expected 'RIDE MENU SMOKE TEST PASSED')",
            "settings_window": "settings_window timed out after 180s",
        }
        real_check, real_must, real_headless = godot.run_check, godot.run_must, godot.HEADLESS
        self.addCleanup(setattr, godot, "run_check", real_check)
        self.addCleanup(setattr, godot, "run_must", real_must)
        self.addCleanup(setattr, godot, "HEADLESS", real_headless)
        godot.run_must = lambda *args, **options: ""
        godot.run_check = lambda name, *args, **options: answers.get(name, "")
        godot.HEADLESS = ["home", "ride_menu", "settings_window"]
        with contextlib.redirect_stdout(self.output):
            with self.assertRaisesRegex(RuntimeError, "2 checks failed") as caught:
                godot.main()
        report = str(caught.exception)
        self.assertIn("ride_menu", report)
        self.assertIn("settings_window", report)
        self.assertNotIn("home", report.split("failed:")[1])
        printed = self.output.getvalue()
        self.assertIn("FAILED CHECKS (2 of", printed)


if __name__ == "__main__":
    unittest.main()
