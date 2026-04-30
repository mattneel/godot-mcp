from __future__ import annotations

import json
import uuid
from typing import Any

import websockets


PROTOCOL_VERSION = 1


async def list_tools(url: str) -> dict[str, Any]:
    async with websockets.connect(url) as websocket:
        await _send_json(
            websocket,
            {
                "type": "hello",
                "protocol_version": PROTOCOL_VERSION,
                "role": "controller",
                "client": {
                    "name": "godot-mcp-cli",
                    "version": "0.1.0",
                },
            },
        )
        await _recv_json(websocket)
        await _send_json(websocket, {"type": "list_tools"})
        return await _recv_json(websocket)


async def call_tool(url: str, tool: str, arguments: dict[str, Any]) -> dict[str, Any]:
    async with websockets.connect(url) as websocket:
        await _send_json(
            websocket,
            {
                "type": "hello",
                "protocol_version": PROTOCOL_VERSION,
                "role": "controller",
                "client": {
                    "name": "godot-mcp-cli",
                    "version": "0.1.0",
                },
            },
        )
        await _recv_json(websocket)
        await _send_json(
            websocket,
            {
                "type": "call_tool",
                "id": str(uuid.uuid4()),
                "tool": tool,
                "arguments": arguments,
            },
        )
        return await _recv_json(websocket)


async def _recv_json(websocket: Any) -> dict[str, Any]:
    raw_message = await websocket.recv()
    if isinstance(raw_message, bytes):
        raw_message = raw_message.decode("utf-8")
    return json.loads(raw_message)


async def _send_json(websocket: Any, message: dict[str, Any]) -> None:
    await websocket.send(json.dumps(message, separators=(",", ":")))
