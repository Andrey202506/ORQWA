"""Run every Godot smoke check with bounded execution and useful failure output."""

import os
from pathlib import Path
import re
import signal
import subprocess
import sys
import time


ROOT = Path(__file__).resolve().parents[2]
ERROR = re.compile(r"SCRIPT ERROR|SHADER ERROR|^ERROR:", re.MULTILINE)
## Upstream Godot 4.7 reports its own headless leftovers at process exit (TextServerAdvanced
## shaped text and fonts, RendererDummy textures): "… leaked at exit", "… still in use at
## exit". They are not this app's doing, and the Linux smoke in ci.yml filters the same lines
## (3b8bf27). Here they are dropped from the error scan only: SCRIPT/SHADER errors and every
## other "^ERROR:" line stay fatal, and the full text is printed on any real failure.
AT_EXIT = re.compile(r"^ERROR:.*at exit.*\n?", re.MULTILINE)
## Godot's embedded-window check calls a popup in a tiny headless test window an invalid
## position (24, 80) and moves it to the centre, which logs one ERROR line; with a real display
## the dialogs fit the window (dialog_smoke checks that). Only that engine line is dropped.
HEADLESS_POPUP = re.compile(r"^ERROR: Window \d+ spawned at invalid position: .*\n?", re.MULTILINE)
HEADLESS = """
ride ui group_ui seasons touch summary workouts devices window dialog settings settings_window
benchmark camera
ride_menu ride_dock
home
tree_lod building_detail hud course course_loading rider profile analysis upload error moment
ride_clock picked_file world_file world_pieces authored_detail authored_texture performance
licence_key
 """.split()


def run_check(name, command, marker=None, seconds=180):
    """Run one check and say what is wrong with it; an empty answer means it passed.

    Crashes, Godot errors, a missing completion line and a hung process tree are all answered
    here, and the whole log of the check is printed when it goes wrong. The caller decides
    whether a broken check stops the run: the import and the main scene do (nothing later can
    say anything true), a smoke suite only marks the run, so that one pass names every suite
    that fell instead of only the first.
    """
    print(f"Starting {name} (limit {seconds}s)", flush=True)
    started = time.monotonic()
    with subprocess.Popen(
        command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, start_new_session=True
    ) as process:
        try:
            output, _ = process.communicate(timeout=seconds)
        except subprocess.TimeoutExpired:
            # Xvfb and Godot must both stop; killing only xvfb-run leaves Godot behind.
            try:
                os.killpg(process.pid, signal.SIGKILL)
            except ProcessLookupError:
                pass  # The process group exited just as its deadline expired.
            output, _ = process.communicate()
            print(output.decode(errors="replace"), flush=True)
            return f"{name} timed out after {seconds}s"
    text = output.decode(errors="replace")
    completed = marker is None or re.search(marker, text, re.MULTILINE)
    cleaned = HEADLESS_POPUP.sub("", AT_EXIT.sub("", text))
    if process.returncode or ERROR.search(cleaned) or not completed:
        print(text, flush=True)
        return f"{name} failed (exit {process.returncode}, expected {marker!r})"
    print(f"Passed {name} ({time.monotonic() - started:.1f}s)", flush=True)
    return ""


def run_must(name, command, marker=None, seconds=180):
    """Run a check the rest of the run rests on, and stop the run when it falls."""
    problem = run_check(name, command, marker, seconds)
    if problem:
        raise RuntimeError(problem) from None


def main():
    """Import once, then run the main scene, headless suites and display checks in order.

    Every suite is run, and the ones that fell are named together at the end. A red run stays
    red and its exit code stays 1; what changes is that one pass tells the whole story, and not
    the first line of it.
    """
    godot = ["godot", "--path", str(ROOT / "app")]
    run_must("Godot import", [*godot, "--headless", "--import"])
    run_must("Main scene", [*godot, "--headless", "--quit-after", "10"], r"^RideBack ")
    failed = []
    for name in HEADLESS:
        failed.append(
            run_check(
                name,
                [*godot, "--headless", "-s", f"res://tests/{name}_smoke.gd"],
                f"{name.upper().replace('_', ' ')} SMOKE TEST PASSED",
            )
        )
    for name, seconds, options in (
        ("authored_reload", 120, ["--rendering-driver", "vulkan", "--resolution", "800x450"]),
        ("surface", 120, ["--rendering-driver", "vulkan", "--resolution", "800x240"]),
        ("nameplate_render", 90, ["--rendering-driver", "vulkan", "--resolution", "800x450"]),
        ("path_card_render", 90, ["--rendering-driver", "vulkan", "--resolution", "320x240"]),
        ("sky_render", 120, ["--rendering-driver", "vulkan", "--resolution", "320x240"]),
        ("shadow_render", 120, ["--rendering-driver", "vulkan", "--resolution", "640x360"]),
        ("idle_pointer", 90, []),
    ):
        failed.append(
            run_check(
                name,
                [
                    "xvfb-run", "-a", *godot, "--audio-driver", "Dummy", *options,
                    "-s", f"res://tests/{name}_smoke.gd",
                ],
                f"{name.upper().replace('_', ' ')} SMOKE TEST PASSED",
                seconds,
            )
        )
    fell = [problem for problem in failed if problem]
    if fell:
        print(f"FAILED CHECKS ({len(fell)} of {len(failed)}):", flush=True)
        for problem in fell:
            print(f"  - {problem}", flush=True)
        names = ", ".join(problem.split()[0] for problem in fell)
        raise RuntimeError(f"{len(fell)} checks failed: {names}")


if __name__ == "__main__":
    try:
        main()
    except RuntimeError as error:
        print(error, file=sys.stderr)
        sys.exit(1)
