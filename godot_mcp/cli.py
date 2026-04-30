from __future__ import annotations

import argparse
import asyncio
import json
import logging
from typing import Any

from godot_mcp.bridge_server import BridgeServer
from godot_mcp.client import call_tool, list_tools


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description="Godot MCP bridge utilities.")
    parser.add_argument("--url", default="ws://127.0.0.1:8765", help="Bridge websocket URL.")

    subparsers = parser.add_subparsers(dest="command", required=True)

    serve_parser = subparsers.add_parser("serve", help="Run the local Godot bridge server.")
    serve_parser.add_argument("--host", default="127.0.0.1", help="Host interface to bind.")
    serve_parser.add_argument("--port", default=8765, type=int, help="TCP port to bind.")

    subparsers.add_parser("list-tools", help="List tools registered by the Godot plugin.")

    call_parser = subparsers.add_parser("call", help="Call a registered Godot tool.")
    call_parser.add_argument("tool", help="Tool name to invoke.")
    call_parser.add_argument(
        "--args",
        default="{}",
        help="JSON object to pass as tool arguments.",
    )

    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)

    if args.command == "serve":
        logging.basicConfig(level=logging.INFO, format="[%(levelname)s] %(message)s")
        asyncio.run(BridgeServer(host=args.host, port=args.port).serve_forever())
        return 0

    if args.command == "list-tools":
        payload = asyncio.run(list_tools(args.url))
        print(json.dumps(payload, indent=2, sort_keys=True))
        return 0

    if args.command == "call":
        arguments = _parse_json_object(parser, args.args)
        payload = asyncio.run(call_tool(args.url, args.tool, arguments))
        print(json.dumps(payload, indent=2, sort_keys=True))
        return 0

    parser.error(f"Unhandled command {args.command!r}")
    return 2


def _parse_json_object(parser: argparse.ArgumentParser, raw_value: str) -> dict[str, Any]:
    try:
        value = json.loads(raw_value)
    except json.JSONDecodeError as exc:
        parser.error(f"--args must be valid JSON: {exc}")
    if not isinstance(value, dict):
        parser.error("--args must decode to a JSON object.")
    return value
