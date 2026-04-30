# Bridge Protocol

The Python process hosts a local WebSocket bridge. Godot connects as role
`godot`; controllers connect as role `controller`.

Default URL:

```text
ws://127.0.0.1:8765
```

## Hello

Every connection starts with a hello payload:

```json
{
  "type": "hello",
  "protocol_version": 1,
  "role": "controller",
  "client": {
    "name": "example-client",
    "version": "0.1.0"
  }
}
```

Supported roles:

- `godot`: The editor plugin session that registers and executes tools.
- `controller`: A client that lists or calls tools.

## List Tools

Controller request:

```json
{
  "type": "list_tools"
}
```

Bridge response:

```json
{
  "type": "tool_list",
  "tool_count": 1,
  "tools": []
}
```

## Call Tool

Controller request:

```json
{
  "type": "call_tool",
  "id": "request-id",
  "tool": "system.ping",
  "arguments": {}
}
```

Tool result:

```json
{
  "type": "call_tool_result",
  "id": "request-id",
  "tool": "system.ping",
  "ok": true,
  "result": {}
}
```

If no Godot editor is connected, the bridge returns a failed
`call_tool_result`.
