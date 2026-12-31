"""Aggregate wall-clock frame intervals only after the timed part of the run."""
import csv
from collections import defaultdict
from math import ceil
from statistics import median

CAPS = {"render_60": 60, "render_open": 0}
PROFILES = ["logic", *CAPS]


def launch_options(profile, fixed_fps=None):
    if profile == "logic":
        return ["--headless", "--fixed-fps", str(fixed_fps or 60)]
    if fixed_fps is not None:
        raise ValueError("fixed_fps is only valid for logic")
    return ["--windowed", "--resolution", "1280x768", "--rendering-method", "gl_compatibility",
            "--disable-vsync", "--max-fps", str(CAPS[profile])]


def aggregate(rows):
    intervals = sorted(row[0] for row in rows)
    count = len(rows)
    seconds = sum(intervals) / 1_000_000
    ticks = rows[-1][2] - rows[0][1]
    worst = max(rows, key=lambda row: row[0])
    return {
        "frames": count, "seconds": round(seconds, 4), "fps": round(count / seconds, 2),
        **{f"p{p}_ms": intervals[ceil(count * p / 100) - 1] / 1000 for p in (50, 95, 99)},
        "p99_provisional": count < 1000, "max_ms": worst[0] / 1000,
        "worst_tick_range": list(worst[1:3]),
        "physics_ratio": round(ticks / (60 * seconds), 5),
        "max_ticks_per_frame": max(row[2] - row[1] for row in rows),
        "peak_draw_calls": max(row[4] for row in rows),
        "peak_step_ms": max(row[5] for row in rows) / 1000,
        "peak_active_objects": max(row[6] for row in rows),
        "peak_collision_pairs": max(row[7] for row in rows),
        "peak_nodes": max(row[8] for row in rows),
        **{f"over_{ms}ms": sum(t > ms * 1000 for t in intervals) for ms in (25, 50)},
    }


def analyze(folder, summary, profile, rss):
    groups = defaultdict(list)
    with (folder / "frames.csv").open() as file:
        reader = csv.reader(file)
        next(reader)
        rows = [tuple(map(int, row)) for row in reader]
    if not rows:
        if summary["gameplay"] == "pass":
            raise ValueError("No rendered frames recorded")
        return {"status": "incomparable", "reasons": ["no_frames"]}
    for row in rows:
        groups[summary["sections"][row[3]]].append(row)
    total = aggregate(rows)
    for ms in (25, 50):
        total[f"over_{ms}ms_pct"] = round(total[f"over_{ms}ms"] * 100 / len(rows), 3)
    display = summary["display"]
    reasons = list(display["flags"])
    if display["max_fps"] != CAPS[profile] or display["renderer"] != "gl_compatibility":
        reasons.append("render_settings_changed")
    if display["window"] != [1280, 768]:
        reasons.append("unexpected_window_size")
    if summary["gameplay"] != "pass":
        reasons.append("route_failed")
    if reasons:
        status = "incomparable"
    else:
        if total["physics_ratio"] < 0.99:
            reasons.append("physics_behind")
        if profile == "render_60" and total["over_25ms"] / len(rows) > 0.01:
            reasons.append("slow_frames")
        status = "warn" if reasons else "pass"
    return {"status": status, "reasons": reasons, "overall": total,
            "peak_rss_mib": round(max(rss) / 1024, 1) if rss else None,
            "sections": {name: aggregate(samples) for name, samples in groups.items()}}


def combine(trials):
    measured = [trial["metrics"] for trial in trials if "metrics" in trial]
    if not measured:
        return {"performance": "unmeasured"}
    valid = [item["overall"] for item in measured if item["status"] != "incomparable"]
    status = "incomparable" if len(valid) != len(measured) else (
        "warn" if any(item["status"] == "warn" for item in measured) else "pass")
    return {"performance": status, "valid_trials": len(valid),
            "median": {key: median(row[key] for row in valid) for key in ("fps", "p95_ms", "p99_ms")} if valid else None}
