"""Synthetic frame timings verify units, thresholds, exclusions and launch flags."""
import tempfile
import unittest
from pathlib import Path

from metrics import aggregate, analyze, combine, launch_options


class FrameTests(unittest.TestCase):
    def test_launch(self):
        self.assertEqual(launch_options("logic", 144), ["--headless", "--fixed-fps", "144"])
        for profile, cap in [("render_60", "60"), ("render_open", "0")]:
            flags = launch_options(profile)
            self.assertNotIn("--headless", flags)
            self.assertNotIn("--fixed-fps", flags)
            self.assertEqual(flags[flags.index("--max-fps") + 1], cap)
            with self.assertRaises(ValueError):
                launch_options(profile, 60)

    def test_statistics(self):
        rows = [(16667, i, i + 1, 0, 40, 930, 4, 3, 200) for i in range(98)]
        rows.extend([(25000, 98, 99, 1, 35, 941, 5, 3, 201), (51000, 99, 102, 1, 37, 990, 6, 5, 211)])
        total = aggregate(rows)
        self.assertEqual(total["p95_ms"], 16.667)
        self.assertEqual(total["p99_ms"], 25)
        self.assertEqual(total["max_ms"], 51)
        self.assertEqual(total["over_25ms"], 1)
        self.assertEqual(total["over_50ms"], 1)
        self.assertEqual(total["worst_tick_range"], [99, 102])
        self.assertEqual(total["max_ticks_per_frame"], 3)
        self.assertEqual(total["peak_step_ms"], 0.99)

    def test_invalid_trials_do_not_improve_median(self):
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            (folder / "frames.csv").write_text("header\n16667,0,1,0,12,42,2,4,222\n50001,1,4,1,15,43,2,5,234\n")
            sample = {"gameplay": "pass", "sections": ["opening", "later"],
                      "display": {"flags": {}, "window": [1280, 768], "max_fps": 60, "renderer": "gl_compatibility"}}
            measured = analyze(folder, sample, "render_60", [4096])
            self.assertEqual(measured["status"], "warn")
            self.assertEqual(measured["peak_rss_mib"], 4)
            self.assertEqual(measured["sections"]["later"]["frames"], 1)
            sample["display"]["flags"]["focus_lost"] = 2
            invalid = analyze(folder, sample, "render_60", [])
            result = combine([{"metrics": measured}, {"metrics": invalid}])
            self.assertEqual(result["valid_trials"], 1)
            self.assertEqual(result["performance"], "incomparable")
            self.assertEqual(combine([{}])["performance"], "unmeasured")


if __name__ == "__main__":
    unittest.main()
