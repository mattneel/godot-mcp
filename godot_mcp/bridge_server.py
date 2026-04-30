from __future__ import annotations

import asyncio
import json
import logging
import uuid
from dataclasses import dataclass, field
from typing import Any

import websockets


LOGGER = logging.getLogger("godot_mcp.bridge")


@dataclass
class GodotSession:
    connection_id: str
    websocket: Any
    client: dict[str, Any]
    tools: dict[str, dict[str, Any]] = field(default_factory=dict)


class BridgeServer:
    def __init__(self, host: str = "127.0.0.1", port: int = 8765) -> None:
        self.host = host
        self.port = port
        self._godot_session: GodotSession | None = None
        self._pending_calls: dict[str, Any] = {}
        self._controllers: set[Any] = set()

    async def serve_forever(self) -> None:
        LOGGER.info("Starting Godot MCP bridge on ws://%s:%s", self.host, self.port)
        async with websockets.serve(self._handle_connection, self.host, self.port):
            await asyncio.Future()

    async def _handle_connection(self, websocket: Any) -> None:
        try:
            hello = await self._recv_json(websocket)
        except Exception as exc:
            LOGGER.warning("Dropping connection before hello: %s", exc)
            await self._safe_close(websocket, 1002, "Expected hello message")
            return

        if hello.get("type") != "hello":
            await self._send_json(
                websocket,
                {
                    "type": "error",
                    "message": "First message must be a hello payload.",
                },
            )
            await self._safe_close(websocket, 1002, "Expected hello payload")
            return

        role = hello.get("role")
        connection_id = str(uuid.uuid4())

        if role == "godot":
            await self._handle_godot(websocket, connection_id, hello)
            return

        if role == "controller":
            await self._handle_controller(websocket, connection_id, hello)
            return

        await self._send_json(
            websocket,
            {
                "type": "error",
                "message": f"Unsupported role {role!r}.",
            },
        )
        await self._safe_close(websocket, 1002, "Unsupported role")

    async def _handle_godot(self, websocket: Any, connection_id: str, hello: dict[str, Any]) -> None:
        if self._godot_session is not None:
            LOGGER.info("Replacing existing Godot session %s", self._godot_session.connection_id)
            await self._safe_close(self._godot_session.websocket, 1012, "Superseded by new Godot session")

        self._godot_session = GodotSession(
            connection_id=connection_id,
            websocket=websocket,
            client=dict(hello.get("client", {})),
        )
        LOGGER.info("Godot session connected: %s", connection_id)
        await self._send_json(
            websocket,
            {
                "type": "welcome",
                "connection_id": connection_id,
                "protocol_version": hello.get("protocol_version", 1),
                "role": "godot",
            },
        )

        try:
            async for raw_message in websocket:
                await self._handle_godot_message(self._godot_session, raw_message)
        finally:
            if self._godot_session and self._godot_session.connection_id == connection_id:
                LOGGER.info("Godot session disconnected: %s", connection_id)
                self._godot_session = None
                await self._fail_pending_calls("Godot session disconnected.")
                await self._broadcast(
                    {
                        "type": "tools_changed",
                        "tool_count": 0,
                        "tools": [],
                    }
                )

    async def _handle_godot_message(self, session: GodotSession, raw_message: Any) -> None:
        message = self._decode_json(raw_message)
        message_type = message.get("type")

        if message_type == "register_tools":
            tools = message.get("tools", [])
            session.tools = {
                str(tool["name"]): dict(tool)
                for tool in tools
                if isinstance(tool, dict) and "name" in tool
            }
            LOGGER.info("Registered %d Godot tools", len(session.tools))
            response = {
                "type": "registered",
                "tool_count": len(session.tools),
                "tools": list(session.tools.values()),
            }
            await self._send_json(session.websocket, response)
            await self._broadcast(
                {
                    "type": "tools_changed",
                    "tool_count": len(session.tools),
                    "tools": list(session.tools.values()),
                }
            )
            return

        if message_type == "call_tool_result":
            call_id = str(message.get("id", ""))
            controller = self._pending_calls.pop(call_id, None)
            if controller is None:
                LOGGER.warning("Dropping unmatched tool result for call %s", call_id)
                return
            await self._send_json(controller, message)
            return

        if message_type == "log":
            LOGGER.info("Godot log: %s", message.get("message", ""))
            return

        LOGGER.debug("Unhandled Godot message: %s", message)

    async def _handle_controller(self, websocket: Any, connection_id: str, hello: dict[str, Any]) -> None:
        self._controllers.add(websocket)
        LOGGER.info("Controller connected: %s", connection_id)
        await self._send_json(
            websocket,
            {
                "type": "welcome",
                "connection_id": connection_id,
                "protocol_version": hello.get("protocol_version", 1),
                "role": "controller",
                "godot_connected": self._godot_session is not None,
            },
        )

        try:
            async for raw_message in websocket:
                await self._handle_controller_message(websocket, raw_message)
        finally:
            self._controllers.discard(websocket)
            self._prune_pending_calls_for(websocket)
            LOGGER.info("Controller disconnected: %s", connection_id)

    async def _handle_controller_message(self, websocket: Any, raw_message: Any) -> None:
        message = self._decode_json(raw_message)
        message_type = message.get("type")

        if message_type == "list_tools":
            tools = list(self._godot_session.tools.values()) if self._godot_session else []
            await self._send_json(
                websocket,
                {
                    "type": "tool_list",
                    "tools": tools,
                    "tool_count": len(tools),
                },
            )
            return

        if message_type == "call_tool":
            if self._godot_session is None:
                await self._send_json(
                    websocket,
                    {
                        "type": "call_tool_result",
                        "id": message.get("id", ""),
                        "tool": message.get("tool", ""),
                        "ok": False,
                        "error": "No Godot session is currently connected.",
                        "result": {},
                    },
                )
                return

            call_id = str(message.get("id") or uuid.uuid4())
            forwarded = {
                "type": "call_tool",
                "id": call_id,
                "tool": message.get("tool", ""),
                "arguments": message.get("arguments", {}),
            }
            self._pending_calls[call_id] = websocket
            await self._send_json(self._godot_session.websocket, forwarded)
            return

        await self._send_json(
            websocket,
            {
                "type": "error",
                "message": f"Unhandled controller message type {message_type!r}.",
            },
        )

    async def _broadcast(self, message: dict[str, Any]) -> None:
        if not self._controllers:
            return

        stale: list[Any] = []
        for controller in self._controllers:
            try:
                await self._send_json(controller, message)
            except Exception:
                stale.append(controller)

        for controller in stale:
            self._controllers.discard(controller)
            self._prune_pending_calls_for(controller)

    async def _fail_pending_calls(self, reason: str) -> None:
        pending = list(self._pending_calls.items())
        self._pending_calls.clear()
        for call_id, controller in pending:
            await self._send_json(
                controller,
                {
                    "type": "call_tool_result",
                    "id": call_id,
                    "tool": "",
                    "ok": False,
                    "error": reason,
                    "result": {},
                },
            )

    def _prune_pending_calls_for(self, websocket: Any) -> None:
        call_ids = [call_id for call_id, owner in self._pending_calls.items() if owner == websocket]
        for call_id in call_ids:
            self._pending_calls.pop(call_id, None)

    async def _recv_json(self, websocket: Any) -> dict[str, Any]:
        raw_message = await websocket.recv()
        return self._decode_json(raw_message)

    def _decode_json(self, raw_message: Any) -> dict[str, Any]:
        if isinstance(raw_message, bytes):
            raw_message = raw_message.decode("utf-8")
        message = json.loads(raw_message)
        if not isinstance(message, dict):
            raise ValueError("Expected a JSON object.")
        return message

    async def _send_json(self, websocket: Any, message: dict[str, Any]) -> None:
        await websocket.send(json.dumps(message, separators=(",", ":")))

    async def _safe_close(self, websocket: Any, code: int, reason: str) -> None:
        try:
            await websocket.close(code=code, reason=reason)
        except Exception:
            return
