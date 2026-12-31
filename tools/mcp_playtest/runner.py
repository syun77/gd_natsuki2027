"""Isolated Godot 4.8 Time Attack runs. No game file is modified in place."""
import base64
import fcntl
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from threading import Event
from uuid import uuid4

from metrics import analyze, combine, launch_options
from routes import ACTIONS, ROUTES, input_tape

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1] / "natsuki2027"
STEAM = Path.home() / "Library/Application Support/Steam/steamapps/common/Godot Engine/Godot.app/Contents/MacOS/Godot"
GODOT = os.environ.get("GODOT_BIN") or (str(STEAM) if STEAM.is_file() else "godot")
ROOT = Path(tempfile.gettempdir()).resolve() / f"natsuki-playtest-{os.getuid()}"
TERMINAL = {"failed", "completed", "timed_out", "canceled"}
ARTIFACTS = {"inputs": "inputs.bin", "events": "events.jsonl", "summary": "summary.json",
             "engine_log": "console.txt", "manifest": "manifest.json"}


RENDER_ARTIFACTS = {"frames": "frames.csv", "metrics": "metrics.json"}


def fingerprint(source, destination=None):
    digest = hashlib.sha256()
    for path in sorted(source.rglob("*")):
        relative = path.relative_to(source)
        if ".godot" in relative.parts:
            continue
        if path.is_symlink():
            raise ValueError(f"Symlink in project: {relative}")
        if path.is_file():
            data = path.read_bytes()
            digest.update(relative.as_posix().encode() + b"\0" + hashlib.sha256(data).digest())
            if destination:
                target = destination / relative
                target.parent.mkdir(parents=True, exist_ok=True)
                target.write_bytes(data)
    return digest.hexdigest()


def save(path, value):
    temporary = path.with_suffix(".tmp")
    temporary.write_text(json.dumps(value, ensure_ascii=False, indent=2))
    temporary.replace(path)


def check_log(log):
    warnings = []
    for line in log.splitlines():
        if line.startswith("WARNING:") or re.fullmatch(r"ERROR: \d+ resources still in use at exit.*", line):
            warnings.append(line)
        elif line.startswith('ERROR: Condition "ret != noErr"') and "get_system_ca_certificates" in log:
            warnings.append("macOS certificate store unavailable")
        elif "SCRIPT ERROR:" in line or "ERROR:" in line or "Assertion failed" in line:
            raise RuntimeError(line[:400])
    return warnings[:10]


class Canceled(Exception):
    pass


class Run:
    def __init__(self, options):
        self.id = uuid4().hex
        self.directory = ROOT / self.id
        self.directory.mkdir(mode=0o700)
        self.stop = Event()
        self.details = {"run_id": self.id, "state": "queued", "options": options,
                        "performance": "unmeasured", "trials": [], "trial": 0}
        self.created = time.monotonic()
        self.update()

    def update(self, **values):
        self.details = {**self.details, **values, "elapsed_seconds": round(time.monotonic() - self.created, 3)}
        save(self.directory / "report.json", self.details)

    def check_stop(self):
        if self.stop.is_set():
            raise Canceled

    def launch(self, home, project, folder, *args, rss=None):
        self.check_stop()
        home.mkdir()
        env = dict(os.environ, HOME=str(home), XDG_DATA_HOME=str(home / ".local/share"),
                   XDG_CONFIG_HOME=str(home / ".config"), XDG_CACHE_HOME=str(home / ".cache"))
        command = [GODOT, "--path", str(project), "--log-file", str(folder / "engine.log"), *args]
        capture = folder / "console.txt"
        with capture.open("w") as stream:
            proc = subprocess.Popen(command, stdin=subprocess.DEVNULL, stdout=stream,
                                    stderr=subprocess.STDOUT, env=env)
            deadline = time.monotonic() + 300
            next_sample = time.monotonic() + 1
            try:
                with capture.open(errors="replace") as reader:
                    while proc.poll() is None:
                        if self.stop.wait(0.05):
                            raise Canceled
                        if time.monotonic() > deadline:
                            raise TimeoutError("Godot exceeded 300s")
                        if rss is not None and time.monotonic() >= next_sample:
                            next_sample += 1
                            try:
                                rss.append(int(subprocess.check_output(
                                    ["ps", "-o", "rss=", "-p", str(proc.pid)], stderr=subprocess.DEVNULL, timeout=1)))
                            except (OSError, ValueError, subprocess.SubprocessError):
                                pass
                        for line in reader:
                            if line.startswith("PLAYTEST "):
                                self.update(progress=json.loads(line[9:]))
            finally:
                if proc.poll() is None:
                    proc.terminate()
                    try:
                        proc.wait(5)
                    except subprocess.TimeoutExpired:
                        proc.kill()
                        proc.wait()
        self.check_stop()
        warnings = check_log(capture.read_text(errors="replace"))
        if proc.returncode:
            raise RuntimeError(f"Godot exit {proc.returncode}")
        return warnings

    def execute(self, version):
        try:
            with (ROOT / "runner.lock").open("a") as lock:
                while True:
                    self.check_stop()
                    try:
                        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
                        break
                    except BlockingIOError:
                        self.stop.wait(0.1)
                self.update(state="preparing")
                with tempfile.TemporaryDirectory(dir=ROOT) as work:
                    self.play(Path(work), version)
                self.check_stop()
                passed = all(trial["gameplay"] == "pass" for trial in self.details["trials"])
                self.update(state="completed", gameplay="pass" if passed else "fail", **combine(self.details["trials"]))
        except Canceled:
            self.update(state="canceled")
        except TimeoutError as error:
            self.update(state="timed_out", reason=str(error))
        except Exception as error:
            self.update(state="failed", reason=str(error)[:500])

    def play(self, work, version):
        options = self.details["options"]
        project = work / "game"
        source_hash = fingerprint(PROJECT, project)
        if fingerprint(PROJECT) != source_hash:
            raise RuntimeError("Project changed while copying")
        scripts = ("playtest.gd", "frame_meter.gd")
        for script in scripts:
            shutil.copyfile(HERE / script, project / script)
        runner_hash = hashlib.sha256(b"".join((project / name).read_bytes() for name in scripts)).hexdigest()
        config = project / "project.godot"
        original = config.read_text()
        # Import before loading the custom theme, whose font cache isn't copied.
        theme = 'theme/custom="res://resources/debug_theme.tres"'
        config.write_text(original.replace(theme, ""))
        warnings = self.launch(work / "import", project, self.directory, "--headless", "--import")
        self.update(import_warnings=warnings)
        scenario = options["scenario"]
        profile = options["profile"]
        flags = launch_options(profile, options.get("fixed_fps"))
        tape = input_tape(options["seed"], ROUTES[scenario])
        for trial in range(1, options["repeat"] + 1):
            self.check_stop()
            folder = self.directory / str(trial)
            folder.mkdir()
            home = work / f"home-{trial}"
            user_name = f"natsuki-{self.id}-{trial}"
            user = home / ("Library/Application Support" if sys.platform == "darwin" else ".local/share") / user_name
            settings = f'[application]\nconfig/use_custom_user_dir=true\nconfig/custom_user_dir_name="{user_name}"'
            config.write_text(original.replace("[application]", settings, 1))
            (folder / "inputs.bin").write_bytes(tape)
            save(folder / "manifest.json", {**options, "engine": version, "project_sha256": source_hash,
                 "input_sha256": hashlib.sha256(tape).hexdigest(), "actions": ACTIONS,
                 "runner_sha256": runner_hash,
                 "physics_hz": 60, "route": scenario + "-v1", "trial": trial})
            self.update(state="running", trial=trial, progress=None)
            rss = [] if profile != "logic" else None
            notices = self.launch(home, project, folder, *flags, "--script", "res://playtest.gd",
                                  "--", str(user), str(folder), scenario, profile, rss=rss)
            result = json.loads((folder / "summary.json").read_text())
            if result["gameplay"] not in ("pass", "fail") or not (folder / "events.jsonl").stat().st_size:
                raise RuntimeError("Missing trial observations")
            files = list(ARTIFACTS)
            if rss is not None:
                stats = analyze(folder, result, profile, rss)
                save(folder / "metrics.json", stats)
                result["metrics"] = {k: v for k, v in stats.items() if k != "sections"}
                files.extend(RENDER_ARTIFACTS)
            result.update(trial=trial, warnings=notices, artifacts=files)
            self.update(trials=[*self.details["trials"], result], progress=result["events"][-1] if result["events"] else None)
        self.update(state="finalizing")


class Manager:
    def __init__(self):
        ROOT.mkdir(mode=0o700, exist_ok=True)
        if ROOT.is_symlink() or ROOT.stat().st_uid != os.getuid() or ROOT.stat().st_mode & 0o077:
            raise RuntimeError("Unsafe result directory")
        self.pool = ThreadPoolExecutor(max_workers=1)
        self.runs = {}
        self.requests = {}
        try:
            self.version = subprocess.check_output([GODOT, "--version"], timeout=5, text=True,
                                                   stdin=subprocess.DEVNULL).strip()
        except (OSError, subprocess.SubprocessError):
            self.version = "unavailable"

    def start(self, options):
        key = options["request_id"]
        if key in self.requests:
            run = self.requests[key]
            if run.details["options"] != options:
                raise ValueError("request_id already used with different options")
            return run.details
        if not self.version.startswith("4.8."):
            raise ValueError("Godot 4.8 required. Set GODOT_BIN when starting the server.")
        if sum(r.details["state"] not in TERMINAL for r in self.runs.values()) >= 5:
            raise ValueError("Queue full")
        if shutil.disk_usage(ROOT).free < 256 * 1024 * 1024:
            raise ValueError("Insufficient space")
        run = Run(options)
        self.runs[run.id] = self.requests[key] = run
        run.future = self.pool.submit(run.execute, self.version)
        return run.details

    def get(self, run_id):
        if run_id in self.runs:
            return self.runs[run_id].details
        if not re.fullmatch("[0-9a-f]{32}", run_id):
            raise ValueError("Invalid run_id")
        path = ROOT / run_id / "report.json"
        if not path.is_file():
            raise ValueError("Unknown run_id")
        report = json.loads(path.read_text())
        if report["state"] not in TERMINAL:
            raise ValueError("Run belongs to another session or was interrupted")
        return report

    def cancel(self, run_id):
        report = self.get(run_id)
        if report["state"] not in TERMINAL:
            run = self.runs[run_id]
            run.stop.set()
            if run.future.cancel():
                run.update(state="canceled")
                return {"run_id": run_id, "state": "canceled"}
            return {"run_id": run_id, "state": "cancel_requested"}
        return {"run_id": run_id, "state": report["state"]}

    def close(self):
        for run in self.runs.values():
            run.stop.set()
        self.pool.shutdown()


def artifact(run_id, trial, artifact_id, cursor):
    if not re.fullmatch("[0-9a-f]{32}", run_id) or not 1 <= trial <= 10:
        raise ValueError("Invalid run or trial")
    path = ROOT / run_id / str(int(trial)) / (ARTIFACTS | RENDER_ARTIFACTS)[artifact_id]
    with path.open("rb") as stream:
        stream.seek(int(cursor))
        data = stream.read(49152)
        end = stream.tell()
    binary = artifact_id == "inputs"
    if not binary:
        # A UTF-8 code point may straddle a page boundary.
        try:
            data = data.decode()
        except UnicodeDecodeError as error:
            if error.reason == "unexpected end of data" and end < path.stat().st_size:
                end -= len(data) - error.start
                data = data[:error.start].decode()
            else:
                data = data.decode(errors="replace")
    return {"encoding": "base64" if binary else "utf-8", "data": base64.b64encode(data).decode() if binary else data,
            "next_cursor": end if end < path.stat().st_size else None}
