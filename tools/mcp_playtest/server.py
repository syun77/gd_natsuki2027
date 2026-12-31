"""Project-local MCP stdio entry point."""
import asyncio

from mcp import types
from mcp.server import Server
from mcp.server.stdio import stdio_server

from routes import ROUTES
from metrics import PROFILES, launch_options
from runner import ARTIFACTS, RENDER_ARTIFACTS, Manager, artifact

server = Server("natsuki-playtest")
RUN = {"run_id": {"type": "string", "pattern": "^[0-9a-f]{32}$"}}
DEFAULTS = {"repeat": 1, "seed": 42}


def tool(name, description, fields, required=None):
    return types.Tool(name="playtest_" + name, description=description,
        inputSchema={"type": "object", "properties": fields,
                     "required": list(fields) if required is None else required,
                     "additionalProperties": False},
        outputSchema={"type": "object", "properties": {"run_id": RUN["run_id"]},
                      "required": [] if name == "catalog" else ["run_id"]})


TOOLS = [
    tool("catalog", "Godotのバージョンと実行できる自動プレイを取得します。", {}),
    tool("start", "本編の最初の足場まで（sprint_opening）またはゴールとクリア結果まで（sprint_clear）を自動プレイします。実画面の負荷計測はrender_60またはrender_open、画面なしはlogic。", {
        "scenario": {"type": "string", "enum": list(ROUTES)},
        "profile": {"type": "string", "enum": PROFILES},
        "request_id": {"type": "string", "pattern": "^[A-Za-z0-9_-]{1,64}$"},
        "repeat": {"type": "integer", "minimum": 1, "maximum": 10, "default": 1},
        "seed": {"type": "integer", "minimum": 0, "maximum": 4294967295, "default": 42},
        "fixed_fps": {"type": "integer", "enum": [30, 60, 144], "description": "logic専用。省略時は60。"},
    }, ["scenario", "profile", "request_id"]),
    tool("status", "実行状態、試行番号と直近のイベントを確認します。", RUN),
    tool("report", "各試行の接着、解除、着地、合否、警告を取得します。", RUN),
    tool("artifact", "試行番号は1始まり。入力、観測値、結果、ログ、試験条件を分割取得します。", {
        **RUN, "trial": {"type": "integer", "minimum": 1, "maximum": 10},
        "artifact_id": {"type": "string", "enum": list(ARTIFACTS | RENDER_ARTIFACTS)},
        "cursor": {"type": "integer", "minimum": 0, "maximum": 2147483647, "default": 0}
    }, ["run_id", "trial", "artifact_id"]),
    tool("cancel", "このサーバーで開始した試験を停止します。", RUN),
]


@server.list_tools()
async def list_tools():
    return TOOLS


@server.call_tool()
async def call_tool(name, arguments):
    if name == "playtest_catalog":
        return {"engine": manager.version, "available": manager.version.startswith("4.8."),
                "scenarios": list(ROUTES), "profiles": PROFILES, "physics_hz": 60,
                "fixed_fps": [30, 60, 144], "max_repeat": 10, "max_waiting": 4}
    if name == "playtest_start":
        options = {**DEFAULTS, **arguments}
        for key in DEFAULTS:
            options[key] = int(options[key])
        if options["profile"] == "logic":
            options["fixed_fps"] = int(options.get("fixed_fps", 60))
        launch_options(options["profile"], options.get("fixed_fps"))
        return manager.start(options)
    run_id = arguments["run_id"]
    report = manager.get(run_id)
    if name == "playtest_status":
        return {k: v for k, v in report.items() if k != "trials"}
    if name == "playtest_report":
        return report
    if name == "playtest_cancel":
        return manager.cancel(run_id)
    if name == "playtest_artifact":
        return {"run_id": run_id, **artifact(**{"cursor": 0, **arguments})}
    raise ValueError("Unknown tool")


async def main():
    global manager
    manager = Manager()
    try:
        async with stdio_server() as (reader, writer):
            await server.run(reader, writer, server.create_initialization_options())
    finally:
        manager.close()


if __name__ == "__main__":
    asyncio.run(main())
