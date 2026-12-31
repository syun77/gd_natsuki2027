"""Start a real, visible auto-play run over stdio and validate the frame artifacts."""
import asyncio
import json
import sys
from uuid import uuid4
from mcp import ClientSession, StdioServerParameters
from mcp.client.stdio import stdio_client
from runner import HERE


async def run(profile, scenario):
    params = StdioServerParameters(command="/bin/sh", args=["tools/mcp_playtest/run.sh"], cwd=HERE.parents[1])
    async with stdio_client(params) as (reader, writer), ClientSession(reader, writer) as client:
        await client.initialize()

        async def call(name, **args):
            result = await client.call_tool("playtest_" + name, args)
            assert not result.isError, result.content
            return result.structuredContent

        assert profile in (await call("catalog"))["profiles"]
        args = dict(profile=profile, scenario=scenario, request_id=uuid4().hex)
        assert (await client.call_tool("playtest_start", {**args, "fixed_fps": 60})).isError
        key = {"run_id": (await call("start", **args))["run_id"]}
        print(key, flush=True)
        async with asyncio.timeout(150):
            while (status := await call("status", **key))["state"] in ("queued", "preparing", "running", "finalizing"):
                await asyncio.sleep(0.5)
        report = await call("report", **key)
        print(json.dumps(report, ensure_ascii=False), flush=True)
        assert report["state"] == "completed" and report["gameplay"] == "pass"
        trial = report["trials"][0]
        assert trial["display"]["display"] != "headless"
        if scenario == "sprint_clear":
            assert trial["result"]["cleared"] and not trial["result"]["debug"]
        metrics = json.loads((await call("artifact", **key, trial=1, artifact_id="metrics"))["data"])
        assert metrics["overall"]["frames"] > 0 and metrics["overall"]["peak_draw_calls"] > 0
        assert metrics["overall"] == trial["metrics"]["overall"]
        assert (await call("artifact", **key, trial=1, artifact_id="frames"))["data"].startswith("interval_us,")


if __name__ == "__main__":
    asyncio.run(run(*sys.argv[1:]))
