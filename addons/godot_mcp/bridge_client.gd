@tool
extends RefCounted

signal connection_state_changed(state: String)
signal message_logged(level: String, message: String)
signal tools_registered(tool_count: int)

const PROTOCOL_VERSION := 1

var _bridge_url := "ws://127.0.0.1:8765"
var _registry: RefCounted
var _socket := WebSocketPeer.new()
var _last_state := WebSocketPeer.STATE_CLOSED
var _retry_in_seconds := 0.0
var _manual_disconnect := false


func setup(registry: RefCounted, bridge_url: String) -> void:
    _registry = registry
    _bridge_url = bridge_url


func set_bridge_url(new_url: String) -> void:
    if new_url.is_empty():
        return
    _bridge_url = new_url


func get_bridge_url() -> String:
    return _bridge_url


func connect_to_bridge() -> void:
    _manual_disconnect = false
    _retry_in_seconds = 0.0

    var current_state := _socket.get_ready_state()
    if current_state == WebSocketPeer.STATE_OPEN or current_state == WebSocketPeer.STATE_CONNECTING:
        _socket.close()

    _socket = WebSocketPeer.new()
    var error := _socket.connect_to_url(_bridge_url)
    if error != OK:
        _log("error", "WebSocket connect failed with error %d." % error)
        _schedule_retry()
        return

    _emit_state("connecting")


func disconnect_from_bridge() -> void:
    _manual_disconnect = true
    _retry_in_seconds = 0.0
    if _socket.get_ready_state() != WebSocketPeer.STATE_CLOSED:
        _socket.close()
    _emit_state("disconnected")


func register_tools() -> void:
    if _socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
        _log("warn", "Cannot register tools while bridge is disconnected.")
        return
    if _registry == null:
        _log("error", "Command registry is not configured.")
        return
    if not _registry.has_method("describe_commands") or not _registry.has_method("command_count"):
        _log("error", "Command registry instance is stale or invalid. Reload the plugin and reconnect.")
        return

    _send({
        "type": "register_tools",
        "protocol_version": PROTOCOL_VERSION,
        "tools": _registry.describe_commands(),
    })
    tools_registered.emit(_registry.command_count())


func tick(delta: float) -> void:
    if _socket.get_ready_state() != WebSocketPeer.STATE_CLOSED:
        _socket.poll()
        _handle_state_transition(_socket.get_ready_state())
        _drain_packets()
        return

    if _last_state != WebSocketPeer.STATE_CLOSED:
        _handle_state_transition(WebSocketPeer.STATE_CLOSED)

    if _manual_disconnect:
        return

    _retry_in_seconds -= delta
    if _retry_in_seconds <= 0.0:
        connect_to_bridge()


func _handle_state_transition(next_state: int) -> void:
    if next_state == _last_state:
        return

    _last_state = next_state
    match next_state:
        WebSocketPeer.STATE_CONNECTING:
            _emit_state("connecting")
        WebSocketPeer.STATE_OPEN:
            _emit_state("connected")
            _send_hello()
        WebSocketPeer.STATE_CLOSING:
            _emit_state("closing")
        WebSocketPeer.STATE_CLOSED:
            _emit_state("disconnected")
            if not _manual_disconnect:
                _schedule_retry()


func _drain_packets() -> void:
    if _socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
        return

    while _socket.get_available_packet_count() > 0:
        var packet := _socket.get_packet()
        var text := packet.get_string_from_utf8()
        var message = JSON.parse_string(text)
        if typeof(message) != TYPE_DICTIONARY:
            _log("warn", "Ignoring non-dictionary payload from bridge.")
            continue
        _handle_message(message)


func _handle_message(message: Dictionary) -> void:
    var message_type := String(message.get("type", ""))
    match message_type:
        "welcome":
            _log("info", "Bridge accepted plugin session.")
            register_tools()
        "registered":
            _log("info", "Bridge registered %d tools." % int(message.get("tool_count", 0)))
        "call_tool":
            _handle_call_tool(message)
        "error":
            _log("error", String(message.get("message", "Bridge returned an error.")))
        _:
            _log("debug", "Unhandled bridge message type '%s'." % message_type)


func _handle_call_tool(message: Dictionary) -> void:
    var call_id := String(message.get("id", ""))
    var tool_name := String(message.get("tool", ""))
    var arguments = message.get("arguments", {})
    if typeof(arguments) != TYPE_DICTIONARY:
        arguments = {}
    if _registry == null or not _registry.has_method("execute_command"):
        _send({
            "type": "call_tool_result",
            "id": call_id,
            "tool": tool_name,
            "ok": false,
            "result": {},
            "error": "Command registry instance is stale or invalid. Reload the plugin and reconnect.",
        })
        return

    var response: Dictionary = _registry.execute_command(tool_name, arguments)
    _send({
        "type": "call_tool_result",
        "id": call_id,
        "tool": tool_name,
        "ok": bool(response.get("ok", false)),
        "result": response.get("result", {}),
        "error": response.get("error", ""),
    })


func _send_hello() -> void:
    _send({
        "type": "hello",
        "protocol_version": PROTOCOL_VERSION,
        "role": "godot",
        "client": {
            "name": "godot-mcp-plugin",
            "version": "0.1.0",
        },
    })


func _send(message: Dictionary) -> void:
    if _socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
        return
    _socket.send_text(JSON.stringify(message))


func _schedule_retry() -> void:
    _retry_in_seconds = 2.0
    _log("warn", "Bridge unavailable. Retrying in %.1f seconds." % _retry_in_seconds)


func _emit_state(state: String) -> void:
    connection_state_changed.emit(state)


func _log(level: String, message: String) -> void:
    print("[Godot MCP][" + level.to_upper() + "] " + message)
    message_logged.emit(level, message)
