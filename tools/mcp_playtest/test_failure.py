"""Negative controls for the opening, without adding any test-only MCP arguments."""
import time
from unittest.mock import patch
from uuid import uuid4

import runner


def verify():
    options = dict(scenario="sprint_opening", profile="logic", request_id=uuid4().hex,
                   repeat=1, seed=42, fixed_fps=30)
    missing_shot = runner.input_tape(42, [(n, keys.replace("gum_action", "")) for n, keys in runner.OPENING])
    manager = runner.Manager()
    try:
        with patch.object(runner, "input_tape", return_value=missing_shot):
            key = manager.start(options)["run_id"]
            deadline = time.monotonic() + 60
            while (report := manager.get(key))["state"] not in runner.TERMINAL:
                assert time.monotonic() < deadline
                time.sleep(0.1)
            assert report["state"] == "completed" and report["gameplay"] == "fail", report
            assert report["trials"][0]["reason"] == "missed_ring"
            print("PASS missing X detected at tick", report["trials"][0]["tick"])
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
