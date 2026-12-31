"""Negative controls for both routes, without adding any test-only MCP arguments."""
import time
from unittest.mock import patch
from uuid import uuid4

import runner
from routes import OPENING, ROUTES


def verify():
    manager = runner.Manager()
    try:
        missing_shot = [(n, keys.replace("gum_action", "")) for n, keys in OPENING]
        # Omit the upward shot after passing below the final spike wall.
        missing_swing = ROUTES["sprint_clear"].copy()
        tick = 0
        for index, (duration, keys) in enumerate(missing_swing):
            if tick == 1838:
                assert "gum_action" in keys
                missing_swing[index] = (duration, "move_right")
                break
            tick += duration
        for scenario, spans, reason in [("sprint_opening", missing_shot, "missed_ring"),
                                        ("sprint_clear", missing_swing, "death")]:
            options = dict(scenario=scenario, profile="logic", request_id=uuid4().hex,
                           repeat=1, seed=42, fixed_fps=30)
            with patch.dict(ROUTES, {scenario: spans}):
                key = manager.start(options)["run_id"]
                deadline = time.monotonic() + 60
                while (report := manager.get(key))["state"] not in runner.TERMINAL:
                    assert time.monotonic() < deadline
                    time.sleep(0.1)
                assert report["state"] == "completed" and report["gameplay"] == "fail", report
                trial = report["trials"][0]
                assert trial["reason"] == reason, trial
                if scenario == "sprint_clear":
                    assert trial["exit_tick"] == -1 and trial["next_section"] == "goal_ledge"
                print("PASS", scenario, reason, trial["tick"])
    finally:
        manager.close()
    for message in ["SCRIPT ERROR: Assertion failed.", "ERROR: Failed loading resource"]:
        try:
            runner.check_log(message)
        except RuntimeError:
            continue
        raise AssertionError("Log failure was ignored")


if __name__ == "__main__":
    verify()
