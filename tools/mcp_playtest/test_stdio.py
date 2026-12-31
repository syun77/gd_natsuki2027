"""Exercise the actual stdio protocol and Godot processes, including rejection and cancellation."""
import asyncio
import base64
import json
from uuid import uuid4

from mcp import ClientSession, StdioServerParameters
from mcp.client.stdio import stdio_client

from runner import HERE, PROJECT, fingerprint, input_tape


async def verify():
    before = fingerprint(PROJECT)
    params = StdioServerParameters(command="/bin/sh", args=["tools/mcp_playtest/run.sh"], cwd=HERE.parents[1])
    async with stdio_client(params) as (reader, writer), ClientSession(reader, writer) as client:
        init = await client.initialize()
        assert init.protocolVersion == "2025-11-25"
        assert len((await client.list_tools()).tools) == 6

        async def call(name, **args):
            result = await client.call_tool("playtest_" + name, args)
            assert not result.isError, result.content
            return result.structuredContent

        assert (await call("catalog"))["available"]
        args = dict(request_id=uuid4().hex, scenario="sprint_opening", profile="logic", repeat=3)
        for invalid in ({"repeat": 11}, {"script": "x"}, {"scenario": "unknown"}):
            assert (await client.call_tool("playtest_start", {**args, **invalid})).isError
        job = await call("start", **args)
        key = {"run_id": job["run_id"]}
        print("run", job["run_id"], flush=True)
        assert (await call("start", **args))["run_id"] == job["run_id"]
        assert (await client.call_tool("playtest_start", {**args, "repeat": 2})).isError
        other = await call("start", **{**args, "request_id": uuid4().hex})
        await call("cancel", run_id=other["run_id"])
        async with asyncio.timeout(100):
            while (await call("status", **key))["state"] in ("queued", "preparing", "running", "finalizing"):
                await asyncio.sleep(0.2)
        report = await call("report", **key)
        assert report["state"] == "completed" and report["gameplay"] == "pass", report
        assert len(report["trials"]) == 3
        assert (await call("status", run_id=other["run_id"]))["state"] == "canceled"
        reference = report["trials"][0]["events"]
        for trial in report["trials"]:
            assert trial["events"] == reference and trial["stable_ticks"] >= 12
            assert [e["event"] for e in reference] == ["start", "ring_attached", "jump_detached", "upper_landing"]
            tape = await call("artifact", **key, trial=trial["trial"], artifact_id="inputs")
            assert base64.b64decode(tape["data"]) == input_tape(42)
        text = ""
        cursor = 0
        while cursor is not None:
            part = await call("artifact", **key, trial=1, artifact_id="events", cursor=cursor)
            text += part["data"]
            cursor = part["next_cursor"]
        samples = [json.loads(line) for line in text.splitlines()]
        assert [row["tick"] for row in samples] == list(range(162))
        assert samples[reference[1]["tick"]]["endpoint"] == [304, 528]
        assert samples[-1]["floor"] and abs(samples[-1]["position"][1] - 576) < 1
        assert (await call("cancel", **key))["state"] == "completed"
        running = await call("start", **{**args, "request_id": uuid4().hex})
        stop_key = {"run_id": running["run_id"]}
        async with asyncio.timeout(60):
            while (state := (await call("status", **stop_key))["state"]) != "running":
                assert state in ("queued", "preparing"), state
                await asyncio.sleep(0.05)
            await call("cancel", **stop_key)
            while (state := (await call("status", **stop_key))["state"]) != "canceled":
                assert state in ("running", "finalizing"), state
                await asyncio.sleep(0.05)
        print("PASS", init.protocolVersion, reference, "3 trials", samples[-1]["position"])
    assert before == fingerprint(PROJECT)


if __name__ == "__main__":
    asyncio.run(verify())
